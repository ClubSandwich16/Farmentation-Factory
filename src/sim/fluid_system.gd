class_name FluidSystem
extends SimSystem
## Pipes, tanks and pumps.
##
## Fluid buildings that connect to each other (pipes, tanks, water pumps,
## sprinklers) form a **network**. A network holds one fluid at a time,
## shared evenly by everything in it, so it has one level, like a set of
## connected tanks. Fluid flows in from water pumps and inline pumps and out
## to pumps and sprinklers, but a network can only pass so much per second
## (its throughput), and very long networks pass less, so long pipelines
## need pumps along the way: a pump splits networks and pushes fluid from
## the one behind it into the one in front at its own rate.
##
## Networks are rebuilt when buildings change. Each building remembers its
## share of the fluid so nothing is lost when networks join or split (fluid
## in a removed building is lost).

## Most a short network passes per second.
const BASE_THROUGHPUT := 1200.0
## A network this many buildings long passes half of BASE_THROUGHPUT.
const HALF_THROUGHPUT_LENGTH := 200.0
## Sprinklers water their fields this often, in ticks.
const IRRIGATE_EVERY := 30
## Moisture a sprinkler adds to each field in reach per watering.
const IRRIGATE_STEP := 0.01
## Sprinklers keep fields at most this wet.
const IRRIGATE_MAX := 0.85

## Emitted after networks are rebuilt.
signal networks_changed


## One connected set of fluid buildings sharing one fluid and one level.
class Network:
	extends RefCounted
	## Buildings in it, in no particular order.
	var members: Array[PlacedBuilding] = []
	## The fluid it holds, or null when empty.
	var fluid: FluidDef
	var amount := 0.0
	var capacity := 0.0
	## Fluid still allowed through this tick (refilled every tick).
	var budget := 0.0
	## Units moved in and out during the last second, for the HUD.
	var rate_in := 0.0
	var rate_out := 0.0
	var _in_tick := 0.0
	var _out_tick := 0.0

	## Units per second this network can pass.
	func throughput() -> float:
		return FluidSystem.BASE_THROUGHPUT / (1.0 + members.size() / FluidSystem.HALF_THROUGHPUT_LENGTH)

	## How full it is, 0..1.
	func fill() -> float:
		return amount / capacity if capacity > 0.0 else 0.0

	## Room left.
	func free_space() -> float:
		return maxf(0.0, capacity - amount)

	## True if `f` may flow in (same fluid, or empty).
	func accepts(f: FluidDef) -> bool:
		return fluid == null or fluid == f or amount <= 0.0001

	## Adds up to `n` of `f`; returns how much went in.
	func add(f: FluidDef, n: float) -> float:
		if not accepts(f):
			return 0.0
		n = minf(minf(n, free_space()), budget)
		if n <= 0.0:
			return 0.0
		fluid = f
		amount += n
		budget -= n
		_in_tick += n
		return n

	## Takes up to `n`; returns how much came out.
	func take(n: float) -> float:
		n = minf(minf(n, amount), budget)
		if n <= 0.0:
			return 0.0
		amount -= n
		budget -= n
		_out_tick += n
		if amount <= 0.0001:
			amount = 0.0
			fluid = null
		return n


var networks: Array[Network] = []

var _grid: BuildingGrid
var _terrain: Terrain
var _fields: FieldGrid
var _by_uid: Dictionary[int, Network] = {}
## Pumps, water pumps and sprinklers: the buildings that do something each tick.
var _actors: Array[PlacedBuilding] = []
var _dirty := true


func _init(grid: BuildingGrid, terrain: Terrain, fields: FieldGrid) -> void:
	_grid = grid
	_terrain = terrain
	_fields = fields
	_grid.changed.connect(mark_dirty)


## Asks for the networks to be rebuilt before the next tick or query.
func mark_dirty() -> void:
	if not _dirty:
		_save_shares()
	_dirty = true


## The network a building belongs to, or null (pumps belong to none).
func network_of(b: PlacedBuilding) -> Network:
	_rebuild_if_dirty()
	return _by_uid.get(b.uid)


## The network at a tile, or null.
func network_at(tile: Vector2i) -> Network:
	var b := _grid.building_at(tile)
	return network_of(b) if b else null


## Pumps, water pumps and sprinklers (the buildings that act each tick).
func actors() -> Array[PlacedBuilding]:
	_rebuild_if_dirty()
	return _actors


## This building's share of its network's fluid: [FluidDef or null, amount].
func share_of(b: PlacedBuilding) -> Array:
	var net := network_of(b)
	if net == null or net.capacity <= 0.0 or net.fluid == null:
		return [null, 0.0]
	return [net.fluid, net.amount * b.def.fluid_capacity / net.capacity]


## True if `b` has a pipe connection on the edge of `tile` facing `dir`.
## Pipes, tanks and sprinklers connect on every outer edge; a water pump
## only at its front; a pump at its front and back.
static func has_connection(b: PlacedBuilding, tile: Vector2i, dir: Vector2i) -> bool:
	if b.def.fluid_ports:
		# Machines: in along the back edge, out along the front edge, and a
		# co-product out along the left edge if it has a side port.
		var fwd := Facing.to_vector(b.facing)
		var ok := dir == fwd or dir == -fwd or (b.def.side_fluid_port and dir == BuildingDef.left_of(b.facing)) \
				or (b.def.side_fluid_in and dir == BuildingDef.right_of(b.facing))
		return ok and not b.tiles().has(tile + dir)
	if not b.def.is_fluid():
		return false
	match b.def.fluid_role:
		&"water_pump":
			return dir == Facing.to_vector(b.facing)
		&"pump":
			return dir == Facing.to_vector(b.facing) or dir == -Facing.to_vector(b.facing)
	# Only edges on the outside of the footprint.
	return not b.tiles().has(tile + dir)


## The building whose connection meets `b`'s connection at `tile` + `dir`,
## or null if nothing connects there.
func neighbour(b: PlacedBuilding, tile: Vector2i, dir: Vector2i) -> PlacedBuilding:
	if not has_connection(b, tile, dir):
		return null
	var other := _grid.building_at(tile + dir)
	if other == null or other == b or not has_connection(other, tile + dir, -dir):
		return null
	return other


## The network piped into a machine's back edge (its fluid input), or null.
func input_network(b: PlacedBuilding) -> Network:
	return _port_network(b, -Facing.to_vector(b.facing))


## The network piped to a machine's front edge (its fluid output), or null.
func output_network(b: PlacedBuilding) -> Network:
	return _port_network(b, Facing.to_vector(b.facing))


## The network piped to a machine's left edge (its liquid co-product), or
## null (also when it has no side port).
func side_network(b: PlacedBuilding) -> Network:
	if not b.def.side_fluid_port:
		return null
	return _port_network(b, BuildingDef.left_of(b.facing))


## The network piped to a machine's right edge (its second fluid ingredient),
## or null (also when it has no right-side inlet).
func side_input_network(b: PlacedBuilding) -> Network:
	if not b.def.side_fluid_in:
		return null
	return _port_network(b, BuildingDef.right_of(b.facing))


func _port_network(b: PlacedBuilding, dir: Vector2i) -> Network:
	_rebuild_if_dirty()
	for t in b.tiles():
		var other := neighbour(b, t, dir)
		if other and other.def.fluid_capacity > 0.0:
			return _by_uid.get(other.uid)
	return null


## Which sides of a 1x1 fluid building connect to something: a bit per
## Facing (1 << Facing.NORTH ...). Used to draw pipes.
func connection_mask(b: PlacedBuilding) -> int:
	var mask := 0
	for f in 4:
		if neighbour(b, b.origin, Facing.to_vector(f)) != null:
			mask |= 1 << f
	return mask


## Puts fluid into a building's share directly (loading a save).
func restore_share(b: PlacedBuilding, fluid: FluidDef, amount: float) -> void:
	b.fluid = fluid
	b.fluid_amount = clampf(amount, 0.0, b.def.fluid_capacity)
	_dirty = true


func tick(_world: World) -> void:
	_rebuild_if_dirty()
	for net in networks:
		net.budget = net.throughput() * SimClock.TICK_SECONDS
	for b in _actors:
		match b.def.fluid_role:
			&"water_pump":
				_run_water_pump(b)
			&"pump":
				_run_pump(b)
			&"sprinkler":
				_run_sprinkler(b, _world)
			&"sprayer":
				_run_sprayer(b)
	for net in networks:
		# Smooth over about a second for the readouts.
		net.rate_in = lerpf(net.rate_in, net._in_tick * SimClock.TICK_RATE, 0.05)
		net.rate_out = lerpf(net.rate_out, net._out_tick * SimClock.TICK_RATE, 0.05)
		net._in_tick = 0.0
		net._out_tick = 0.0


func _run_water_pump(b: PlacedBuilding) -> void:
	var net: Network = _by_uid.get(b.uid)
	b.phase = 0
	if net and b.def.fluid_output and _terrain.ground_at(b.origin - Facing.to_vector(b.facing)) == Terrain.Ground.WATER:
		if net.add(b.def.fluid_output, b.def.fluid_rate * SimClock.TICK_SECONDS) > 0.0:
			b.phase = 1  # Working (for the view).


func _run_pump(b: PlacedBuilding) -> void:
	b.phase = 0
	var fwd := Facing.to_vector(b.facing)
	var back_b := neighbour(b, b.origin, -fwd)
	var front_b := neighbour(b, b.origin, fwd)
	if back_b == null or front_b == null:
		return
	var src: Network = _by_uid.get(back_b.uid)
	var dst: Network = _by_uid.get(front_b.uid)
	if src == null or dst == null or src == dst or src.fluid == null or not dst.accepts(src.fluid):
		return
	var spare := src.amount
	if b.def.overflow_level > 0.0:
		# An overflow valve: only what is above its level behind it.
		spare = src.amount - b.def.overflow_level * src.capacity
	var n := minf(b.def.fluid_rate * SimClock.TICK_SECONDS, minf(spare, minf(src.budget, minf(dst.free_space(), dst.budget))))
	if n <= 0.0:
		return
	var f := src.fluid
	dst.add(f, src.take(n))
	b.phase = 1


func _run_sprinkler(b: PlacedBuilding, world: World) -> void:
	var net: Network = _by_uid.get(b.uid)
	var need := b.def.fluid_rate * SimClock.TICK_SECONDS
	if net == null or net.fluid == null or net.fluid.id != &"water" or net.amount < need:
		b.phase = 0
		return
	net.take(need)
	b.phase = 1
	if world.tick % IRRIGATE_EVERY != 0:
		return
	var r := b.def.irrigation_radius
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var t := b.origin + Vector2i(x, y)
			if _fields.has(t):
				var m := _fields.moisture(t)
				if m < IRRIGATE_MAX:
					_fields.set_soil(t, _fields.fertility(t), minf(IRRIGATE_MAX, m + IRRIGATE_STEP))


## Sprayers just need water flowing; ThreatSystem does the spraying.
func _run_sprayer(b: PlacedBuilding) -> void:
	var net: Network = _by_uid.get(b.uid)
	var need := b.def.fluid_rate * SimClock.TICK_SECONDS
	if net == null or net.fluid == null or net.fluid.id != &"water" or net.amount < need:
		b.phase = 0
		return
	net.take(need)
	b.phase = 1


## Before a rebuild: every building keeps its share of its old network.
func _save_shares() -> void:
	for net in networks:
		for b in net.members:
			b.fluid = net.fluid
			b.fluid_amount = net.amount * b.def.fluid_capacity / net.capacity if net.capacity > 0.0 else 0.0


func _rebuild_if_dirty() -> void:
	if not _dirty:
		return
	_dirty = false
	networks.clear()
	_by_uid.clear()
	_actors.clear()
	for b: PlacedBuilding in _grid.buildings.values():
		if b.def.fluid_role in [&"water_pump", &"pump", &"sprinkler", &"sprayer"]:
			_actors.append(b)
		if b.def.fluid_capacity <= 0.0 or _by_uid.has(b.uid):
			continue
		var net := Network.new()
		# Flood fill through connections.
		var stack: Array[PlacedBuilding] = [b]
		_by_uid[b.uid] = net
		while not stack.is_empty():
			var cur: PlacedBuilding = stack.pop_back()
			net.members.append(cur)
			for t in cur.tiles():
				for f in 4:
					var other := neighbour(cur, t, Facing.to_vector(f))
					if other and other.def.fluid_capacity > 0.0 and not _by_uid.has(other.uid):
						_by_uid[other.uid] = net
						stack.append(other)
		# Pool the members' shares; if fluids were mixed, the biggest wins.
		var totals := {}
		for m in net.members:
			net.capacity += m.def.fluid_capacity
			if m.fluid and m.fluid_amount > 0.0:
				totals[m.fluid] = totals.get(m.fluid, 0.0) + m.fluid_amount
		for f: FluidDef in totals:
			if totals[f] > net.amount:
				net.fluid = f
				net.amount = totals[f]
		net.amount = minf(net.amount, net.capacity)
		networks.append(net)
	networks_changed.emit()


## Forgets all fluid (loading a save starts from the saved shares).
func clear() -> void:
	networks.clear()
	_by_uid.clear()
	_actors.clear()
	_dirty = true
