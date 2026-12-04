class_name TrainSystem
extends SimSystem
## Trains: locomotives and wagons running on rail.
##
## A train is a line of cars, each CAR_LENGTH tiles long, head first. Its
## position is the list of rail tiles it covers (`trail`, head tile first)
## plus how far the head has got through the head tile (`offset`, 0..1 from
## the tile's entry edge to its exit edge). Cars follow the trail, so they
## bend round curves. A train moves only if it has a locomotive and is set
## running; it stops at the end of the line or right behind another train.
## A train with no schedule runs straight on at junctions where it can.
##
## Schedules: a list of stations, each with a wait rule. A scheduled train
## finds its way along the track to the next station (never reversing),
## brakes to stop with its head at the station, waits until the rule is met,
## then sets off for the one after, round and round.
##
## Signals: a train may only move onto a signal's tile if the block beyond
## is free (no other train in it or heading into it); it then claims that
## block. At a chain signal it must also be able to get out again: the block
## after the next signal on its way must be free too.
##
## Wagons carry cargo. Each wagon has a PlacedBuilding (not on the grid) that
## holds its inventory, so inserters load and unload it like a chest while
## the train stands still.
##
## Goods yards (in towns, see TownSystem) are stations where a buyer collects:
## while a train stands there, the buyer takes from its wagons whatever that
## town's open train contract still needs (ContractSystem.target_for), and the
## train leaves once there is nothing more it wants, whatever its wait rule.

## Emitted when trains are added, removed or coupled.
signal trains_changed

## Tiles per car.
const CAR_LENGTH := 2
## Top speed and acceleration, tiles per second (per second).
const MAX_SPEED := 7.0
const ACCELERATION := 2.5
const BRAKING := 6.0
## Furthest a chain signal looks along the track for the next signal.
const MAX_LOOKAHEAD := 300


## How long a train waits at a station.
enum Wait {
	FULL, ## Until every wagon is full.
	EMPTY, ## Until every wagon is empty.
	IDLE, ## Until nothing has been loaded or unloaded for IDLE_SECONDS.
	TIME, ## For a set number of seconds.
}
const WAIT_NAMES: Array[String] = ["until full", "until empty", "until idle 5 s", "for %d s"]
## Seconds without loading or unloading that count as idle.
const IDLE_SECONDS := 5.0
## Times a TIME wait can be set to, cycled in the panel.
const WAIT_TIMES: Array[int] = [5, 10, 30, 60]
## Ticks between items the buyer at a goods yard takes off a train.
const UNLOAD_EVERY := 3


## One line of a schedule.
class Stop:
	extends RefCounted
	## Uid of the station building.
	var station_uid: int
	var wait := TrainSystem.Wait.IDLE
	## Seconds, for Wait.TIME.
	var seconds := 10

	## Readable wait rule, e.g. "until full".
	func wait_text() -> String:
		return TrainSystem.WAIT_NAMES[wait] % seconds if wait == TrainSystem.Wait.TIME else TrainSystem.WAIT_NAMES[wait]


## One car: a locomotive or a wagon.
class Car:
	extends RefCounted
	var def: BuildingDef
	## Wagons: storage the inserters see. Null for locomotives.
	var cargo: PlacedBuilding


## One train.
class Train:
	extends RefCounted
	var cars: Array[Car] = []
	## Rail tiles covered, head first. Always cars * CAR_LENGTH + 1 long.
	var trail: Array[Vector2i] = []
	## Fraction of the head tile the head has crossed.
	var offset := 0.5
	## The tile the head will enter next, or null if it hasn't chosen (or can't).
	var next: Variant = null
	var speed := 0.0
	## True while set to run.
	var running := false
	## Stations to visit in turn (empty: no schedule).
	var schedule: Array[TrainSystem.Stop] = []
	## Index of the schedule line the train is heading for or waiting at.
	var current := 0
	## True while stopped at a station waiting for its rule.
	var waiting := false
	## Ticks waited at this station, and ticks since cargo last changed.
	var wait_ticks := 0
	var idle_ticks := 0
	var last_cargo := 0
	## The way to the next station: rail tiles from the head tile on.
	var route: Array[Vector2i] = []
	## True if there's no way along the track to the next station.
	var no_path := false

	## Everything in the wagons.
	func cargo_total() -> int:
		var n := 0
		for c in cars:
			if c.cargo:
				n += c.cargo.inventory.total()
		return n

	## The heading of the head: from the tile behind into the head tile.
	func heading() -> Vector2i:
		return trail[0] - trail[1]

	func has_locomotive() -> bool:
		for c in cars:
			if c.def.train_part == &"locomotive":
				return true
		return false


var trains: Array[Train] = []
## Where goods yard deliveries go (set by World).
var contracts: ContractSystem
## Towns, for naming goods yards (set by World).
var towns: TownSystem
## Harbour ships: trains at a harbour's goods yard hand over their cargo.
var shipping: ShippingSystem

var _grid: BuildingGrid
var _rails: RailSystem
## Tile -> the train covering it (rebuilt every tick).
var _occupied: Dictionary[Vector2i, Train] = {}
## Block -> the train in it or let into it (rebuilt every tick).
var _claims: Dictionary[int, Train] = {}


func _init(grid: BuildingGrid, rails: RailSystem) -> void:
	_grid = grid
	_rails = rails


## The train covering `tile`, or null.
func train_at(tile: Vector2i) -> Train:
	_index()
	return _occupied.get(tile)


## True if a car of `def` could be put on `tile` facing `facing`: rail
## there and along the track behind it, and no train in the way (or, for a
## wagon, right behind the end of a train it would couple to).
func can_place(def: BuildingDef, tile: Vector2i, facing: int) -> bool:
	if _couple_target(tile) != null:
		return true
	return _new_trail(tile, Facing.to_vector(facing), CAR_LENGTH + 1).size() == CAR_LENGTH + 1


## Puts a car of `def` on `tile`. Right behind the last car of a train it
## couples on; otherwise it starts a new train facing `facing`. Returns the
## train, or null if it doesn't fit.
func place(def: BuildingDef, tile: Vector2i, facing: int) -> Train:
	var car := Car.new()
	car.def = def
	if def.inventory_slots > 0:
		car.cargo = PlacedBuilding.new(0, def, tile, facing)
	var target := _couple_target(tile)
	if target:
		var extra := _extend_back(target, CAR_LENGTH)
		if extra.is_empty():
			return null
		target.trail.append_array(extra)
		target.cars.append(car)
		trains_changed.emit()
		return target
	var trail := _new_trail(tile, Facing.to_vector(facing), CAR_LENGTH + 1)
	if trail.size() != CAR_LENGTH + 1:
		return null
	var t := Train.new()
	t.cars.append(car)
	t.trail = trail
	trains.append(t)
	trains_changed.emit()
	return t


## Removes a whole train (its cargo is lost).
func remove(t: Train) -> void:
	trains.erase(t)
	trains_changed.emit()


## Removes every train.
func clear() -> void:
	trains.clear()
	trains_changed.emit()


## Sets a train running or stopped.
func set_running(t: Train, on: bool) -> void:
	t.running = on


## The cargo of the stopped wagon covering `tile` (for inserters), or null.
func storage_at(tile: Vector2i) -> PlacedBuilding:
	var t := train_at(tile)
	if t == null or t.speed > 0.0:
		return null
	var i := t.trail.find(tile)
	# Tile i of the trail belongs to car (i - 1) / CAR_LENGTH (tile 0 is the
	# head's own tile, shared with the first car's front).
	@warning_ignore("integer_division")
	var car := clampi((maxi(i, 1) - 1) / CAR_LENGTH, 0, t.cars.size() - 1)
	return t.cars[car].cargo


## A point `dist` tiles behind the head, and the heading there, as
## [position (world px), direction (unit Vector2)]. Follows curves.
func point_at(t: Train, dist: float) -> Array:
	var frac := t.offset - dist
	var k := 0
	while frac < 0.0 and k < t.trail.size() - 1:
		frac += 1.0
		k += 1
	frac = clampf(frac, 0.0, 1.0)
	var tile := t.trail[k]
	var entry := (t.trail[k + 1] - tile) if k + 1 < t.trail.size() else -(t.trail[k - 1] - tile)
	var exit_d: Vector2i
	if k == 0:
		exit_d = (t.next - tile) if t.next != null else -entry
	else:
		exit_d = t.trail[k - 1] - tile
	return TrainSystem.tile_path_point(tile, entry, exit_d, frac)


## Where a train is `frac` (0..1) of the way through `tile`, entering from
## side `entry` and leaving by side `exit_d`: [world position, direction].
static func tile_path_point(tile: Vector2i, entry: Vector2i, exit_d: Vector2i, frac: float) -> Array:
	var ts := float(TileGrid.TILE_SIZE)
	var c := TileGrid.tile_center(tile)
	var a := c + Vector2(entry) * ts * 0.5
	var b := c + Vector2(exit_d) * ts * 0.5
	if entry == -exit_d:
		return [a.lerp(b, frac), Vector2(exit_d)]
	# A curve: a quarter circle round the tile corner between the two sides.
	var corner := c + Vector2(entry + exit_d) * ts * 0.5
	var a0 := (a - corner).angle()
	var turn := angle_difference(a0, (b - corner).angle())
	var ang := a0 + turn * frac
	var p := corner + Vector2.from_angle(ang) * ts * 0.5
	var dir := Vector2.from_angle(ang + signf(turn) * PI * 0.5)
	return [p, dir]


## Every train station, in build order.
func stations() -> Array[PlacedBuilding]:
	var out: Array[PlacedBuilding] = []
	var uids := _grid.buildings.keys()
	uids.sort()
	for uid: int in uids:
		var b: PlacedBuilding = _grid.buildings[uid]
		if b.def.train_station:
			out.append(b)
	return out


## A station's name: "Station 2" (numbered in build order, goods yards left
## out), or "Kingsport goods yard".
func station_name(st: PlacedBuilding) -> String:
	if st.def.goods_yard:
		var town := towns.town_of(st) if towns else null
		return "%s goods yard" % town.display_name if town else "Goods yard"
	var own := stations().filter(func(b: PlacedBuilding) -> bool: return not b.def.goods_yard)
	return "Station %d" % (own.find(st) + 1)


## The station building for a schedule line, or null if it was removed.
func station_of(stop: Stop) -> PlacedBuilding:
	var b: PlacedBuilding = _grid.buildings.get(stop.station_uid)
	return b if b and b.def.train_station else null


## The rail tile a station serves: the first rail beside it (for each of its
## tiles in turn: north, east, south, west), or null.
func station_rail(st: PlacedBuilding) -> Variant:
	var own := st.tiles()
	for tile in own:
		for f in 4:
			var t := tile + Facing.to_vector(f)
			if not own.has(t) and _rails.is_rail(t):
				return t
	return null


## The contract whose buyer collects at goods yard `yard`, or null.
func buyer_at(yard: PlacedBuilding) -> ContractDef:
	if contracts == null or yard == null or not yard.def.goods_yard:
		return null
	return contracts.target_for(&"train", yard.setting)


## The goods yard train `t` is standing at, or null.
func yard_at(t: Train) -> PlacedBuilding:
	if not t.waiting or t.schedule.is_empty():
		return null
	var st := station_of(t.schedule[t.current])
	return st if st and st.def.goods_yard else null


## Hands the buyer at `yard` one item from `t`'s wagons that its contract
## still needs, or else one the harbour ship there still wants (for a sea
## contract). Returns false if there was nothing either wanted.
func _unload_one(t: Train, yard: PlacedBuilding) -> bool:
	var c := buyer_at(yard)
	for car in t.cars:
		if car.cargo == null:
			continue
		for pair: Array in car.cargo.inventory.summary():
			var item: ItemDef = pair[0]
			if c and contracts.still_needed(item, c) > 0:
				car.cargo.inventory.remove(item, 1)
				contracts.deliver(item, 1, &"train", yard.setting)
				return true
			if shipping and shipping.wanted(yard.setting, item) > 0:
				car.cargo.inventory.remove(item, 1)
				shipping.load(yard.setting, item, 1)
				return true
	return false


## Adds `st` to the end of a train's schedule.
func add_stop(t: Train, st: PlacedBuilding, wait: Wait = Wait.IDLE) -> Stop:
	var s := Stop.new()
	s.station_uid = st.uid
	s.wait = wait
	t.schedule.append(s)
	return s


## Removes schedule line `i`.
func remove_stop(t: Train, i: int) -> void:
	if i < 0 or i >= t.schedule.size():
		return
	t.schedule.remove_at(i)
	if t.current >= t.schedule.size():
		t.current = 0
	t.route.clear()
	t.waiting = false


## Moves a train on to the next line of its schedule now.
func skip_stop(t: Train) -> void:
	if t.schedule.is_empty():
		return
	t.current = (t.current + 1) % t.schedule.size()
	t.route.clear()
	t.waiting = false


## Readable state of a train, e.g. "Heading to Station 2".
func status(t: Train) -> String:
	if not t.has_locomotive():
		return "No locomotive: it can't move"
	if not t.running:
		return "Stopped"
	if t.schedule.is_empty():
		return "Moving at %.1f tiles/s" % t.speed if t.speed > 0.0 else "Stopped: end of the line or a train ahead"
	var st := station_of(t.schedule[t.current])
	var name := station_name(st) if st else "a removed station"
	if t.waiting:
		if st and st.def.goods_yard:
			return "At %s, the buyer is unloading" % name
		return "At %s, waiting %s" % [name, t.schedule[t.current].wait_text()]
	if t.no_path:
		return "No way along the track to %s" % name
	if t.speed <= 0.0:
		return "Waiting at a signal or behind a train (to %s)" % name
	return "Heading to %s" % name


func tick(_world: World) -> void:
	_index()
	for t in trains:
		if t.running and t.has_locomotive() and not t.schedule.is_empty():
			_run_schedule(t, _world.tick)
		else:
			_move(t)


func _run_schedule(t: Train, now: int) -> void:
	if t.waiting:
		t.speed = 0.0
		t.wait_ticks += 1
		var yard := yard_at(t)
		if yard:
			# The buyer unloads; the train leaves once it wants nothing more.
			if t.wait_ticks % UNLOAD_EVERY == 0 and not _unload_one(t, yard) and t.wait_ticks > 30:
				skip_stop(t)
			return
		var total := t.cargo_total()
		t.idle_ticks = 0 if total != t.last_cargo else t.idle_ticks + 1
		t.last_cargo = total
		if _wait_done(t):
			skip_stop(t)
		return
	var st := station_of(t.schedule[t.current])
	var goal: Variant = station_rail(st) if st else null
	if goal == null:
		# Station gone or not beside rail: try the next line.
		t.no_path = true
		t.speed = 0.0
		if now % 60 == 0:
			skip_stop(t)
		return
	if t.route.is_empty() or t.route[0] != t.trail[0] or t.route[-1] != goal:
		if t.no_path and now % 60 != 0:
			t.speed = 0.0
			return
		t.route = _rails.find_route(t.trail[0], t.heading(), goal)
		t.no_path = t.route.is_empty()
		if t.no_path:
			t.speed = 0.0
			return
	# Brake so the head stops in the middle of the station's tile.
	var to_go := (t.route.size() - 1) + 0.5 - t.offset
	if t.route.size() == 1 and t.offset >= 0.5 - 0.02:
		t.offset = minf(t.offset, 0.5)
		t.speed = 0.0
		t.waiting = true
		t.wait_ticks = 0
		t.idle_ticks = 0
		t.last_cargo = t.cargo_total()
		return
	t.next = t.route[1] if t.route.size() > 1 else null
	if t.next != null and not _may_enter(t, t.next, _after(t, t.next)):
		t.speed = 0.0
		return
	var limit := sqrt(2.0 * BRAKING * 0.6 * maxf(to_go, 0.0)) + 0.3
	t.speed = minf(minf(MAX_SPEED, t.speed + ACCELERATION * SimClock.TICK_SECONDS), limit)
	t.offset += t.speed * SimClock.TICK_SECONDS
	if t.route.size() == 1:
		t.offset = minf(t.offset, 0.5)
	while t.offset >= 1.0 and t.route.size() > 1:
		t.offset -= 1.0
		t.trail.push_front(t.route[1])
		t.trail.pop_back()
		t.route.pop_front()
		_occupied[t.trail[0]] = t
		t.next = t.route[1] if t.route.size() > 1 else null
		if t.next != null and not _may_enter(t, t.next, _after(t, t.next)):
			t.speed = 0.0
			break
	if t.route.size() == 1:
		t.offset = minf(t.offset, 0.5)


## True if the wait rule of the current schedule line is met.
func _wait_done(t: Train) -> bool:
	var stop := t.schedule[t.current]
	match stop.wait:
		Wait.FULL:
			for c in t.cars:
				if c.cargo and not _full(c.cargo.inventory):
					return false
			return t.wait_ticks > 30
		Wait.EMPTY:
			return t.cargo_total() == 0 and t.wait_ticks > 30
		Wait.IDLE:
			return t.idle_ticks >= roundi(IDLE_SECONDS * SimClock.TICK_RATE)
		Wait.TIME:
			return t.wait_ticks >= stop.seconds * SimClock.TICK_RATE
	return true


static func _full(inv: Inventory) -> bool:
	if inv.used_slots() < inv.size():
		return false
	for pair: Array in inv.summary():
		if inv.space_for(pair[0]) > 0:
			return false
	return true


func _move(t: Train) -> void:
	if not (t.running and t.has_locomotive()):
		t.speed = maxf(0.0, t.speed - BRAKING * SimClock.TICK_SECONDS)
		if t.speed <= 0.0:
			return
	if t.next == null or not _rails.is_rail(t.next):
		t.next = _choose_exit(t)
	var blocked := not _may_enter(t, t.next, _after(t, t.next))
	if blocked:
		# The way on is the end of the line or another train: stop here.
		t.speed = 0.0
		return
	if t.running:
		t.speed = minf(MAX_SPEED, t.speed + ACCELERATION * SimClock.TICK_SECONDS)
	t.offset += t.speed * SimClock.TICK_SECONDS
	while t.offset >= 1.0:
		t.offset -= 1.0
		t.trail.push_front(t.next)
		t.trail.pop_back()
		_occupied[t.trail[0]] = t
		t.next = _choose_exit(t)
		if not _may_enter(t, t.next, _after(t, t.next)):
			t.speed = 0.0
			break


## Which way a train goes on from its head tile: straight on if it can,
## otherwise the first turn (clockwise from its heading).
func _choose_exit(t: Train) -> Variant:
	var head := t.trail[0]
	var exits := _rails.exits(head, t.heading())
	if exits.is_empty():
		return null
	if exits.has(t.heading()):
		return head + t.heading()
	return head + exits[0]


func _index() -> void:
	_occupied.clear()
	_claims.clear()
	for t in trains:
		for tile in t.trail:
			_occupied[tile] = t
			var b := _rails.block_of(tile)
			if b >= 0:
				_claims[b] = t
		# A train standing on a signal tile has been let into the block ahead.
		if t.next != null and _rails.signal_at(t.trail[0]) != &"":
			var nb := _rails.block_of(t.next)
			if nb >= 0:
				_claims[nb] = t


## True if a train is in, or has been let into, block `b`.
func block_claimed(b: int) -> bool:
	return _claims.has(b)


## True if train `t` may move its head onto `nxt`; `after` is the tile it
## means to go to after that (or null). At a signal this checks the block
## ahead (and, for a chain signal, the way out of it) and claims it.
func _may_enter(t: Train, nxt: Variant, after: Variant) -> bool:
	if nxt == null:
		return false
	if _occupied.has(nxt) and _occupied[nxt] != t:
		return false
	var kind := _rails.signal_at(nxt)
	if kind == &"" or after == null:
		return true
	var b := _rails.block_of(after)
	if b < 0:
		return true
	if _claims.has(b) and _claims[b] != t:
		return false
	if kind == &"chain" and not _way_out_clear(t, nxt, after, 4):
		return false
	_claims[b] = t
	return true


## For a chain signal: follow the train's way from `after` through the block
## to the next signal; true if the block beyond that is free (looking
## further on through more chain signals, up to `depth`). Walks only as far
## as that next signal.
func _way_out_clear(t: Train, from_tile: Vector2i, after: Vector2i, depth: int) -> bool:
	var ri := t.route.find(after)
	var on_route := ri > 0 and t.route[ri - 1] == from_tile
	var prev := from_tile
	var cur := after
	for i in MAX_LOOKAHEAD:
		var nxt: Variant
		if on_route:
			ri += 1
			nxt = t.route[ri] if ri < t.route.size() else null
		else:
			var heading := cur - prev
			var exits := _rails.exits(cur, heading)
			nxt = null if exits.is_empty() else cur + (heading if exits.has(heading) else exits[0])
		if nxt == null:
			return true  # The end of its way: nothing more to wait for.
		var kind := _rails.signal_at(nxt)
		if kind != &"":
			var beyond: Variant = _next_after(t, cur, nxt, on_route, ri)
			if beyond == null:
				return true
			var b := _rails.block_of(beyond)
			if b >= 0 and _claims.has(b) and _claims[b] != t:
				return false
			if kind == &"chain" and depth > 0:
				return _way_out_clear(t, nxt, beyond, depth - 1)
			return true
		prev = cur
		cur = nxt
	return true


## The tile after `sig` on a train's way (`ri` is `sig`'s index in the route
## when following the route).
func _next_after(t: Train, before: Vector2i, sig: Vector2i, on_route: bool, ri: int) -> Variant:
	if on_route:
		return t.route[ri + 1] if ri + 1 < t.route.size() else null
	var heading := sig - before
	var exits := _rails.exits(sig, heading)
	return null if exits.is_empty() else sig + (heading if exits.has(heading) else exits[0])


## The tile a train will go to after `nxt` (its route, or straight on).
func _after(t: Train, nxt: Variant) -> Variant:
	if nxt == null:
		return null
	var i := t.route.find(nxt)
	if i >= 0 and i + 1 < t.route.size():
		return t.route[i + 1]
	var heading: Vector2i = nxt - t.trail[0]
	var exits := _rails.exits(nxt, heading)
	if exits.is_empty():
		return null
	return nxt + (heading if exits.has(heading) else exits[0])


## The train whose last tile is right next to `tile` along the track, so a
## car put there would couple on behind it.
func _couple_target(tile: Vector2i) -> Train:
	_index()
	if not _rails.is_rail(tile) or _occupied.has(tile):
		return null
	for t in trains:
		var tail := t.trail[-1]
		var before := t.trail[-2]
		if tile - tail != Vector2i.ZERO and absi(tile.x - tail.x) + absi(tile.y - tail.y) == 1 \
				and _rails.exits(tail, tail - before).has(tile - tail):
			return t
	return null


## `n` more tiles of track behind a train's tail, or [] if there's no room.
func _extend_back(t: Train, n: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var cur := t.trail[-1]
	var going := cur - t.trail[-2]  # Walking backwards along the train.
	for i in n:
		var options := _rails.exits(cur, going)
		var step := going if options.has(going) else (options[0] if not options.is_empty() else Vector2i.ZERO)
		if step == Vector2i.ZERO or _occupied.has(cur + step) or out.has(cur + step):
			return []
		cur += step
		going = step
		out.append(cur)
	return out


## A trail of `n` rail tiles starting at `head` and running back against
## `forward`, following the track; [] if there's no room or no rail.
func _new_trail(head: Vector2i, forward: Vector2i, n: int) -> Array[Vector2i]:
	_index()
	if not _rails.is_rail(head) or _occupied.has(head):
		return []
	# The car must face along the track: rail ahead or behind it.
	if not (_rails.is_rail(head - forward) or _rails.is_rail(head + forward)):
		return []
	var out: Array[Vector2i] = [head]
	var going := -forward
	var cur := head
	while out.size() < n:
		var options := _rails.exits(cur, going) if out.size() > 1 else _rails.exits(cur, Vector2i.ZERO)
		var step := going if options.has(going) else Vector2i.ZERO
		if step == Vector2i.ZERO and out.size() > 1:
			for o in options:
				if o != -going:
					step = o
					break
		if step == Vector2i.ZERO or _occupied.has(cur + step) or out.has(cur + step):
			return []
		cur += step
		going = step
		out.append(cur)
	return out
