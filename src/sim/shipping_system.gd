class_name ShippingSystem
extends SimSystem
## Ships and shipyards. A shipyard stands on a shore facing water a ship can
## use (sea, river or lake; not a stream). It has a store that belts, chutes,
## inserters and the farmer fill like a contract board: it asks only for what
## it needs (`PlacedBuilding.wanted`).
##
## First it asks for SHIP_PLANKS planks and builds its ship (BUILD_SECONDS
## once it has them all). Then it asks for what the open sea contract still
## needs, beyond what ships already carry, and loads that aboard. The ship
## sails when its hold is full, DOCK_SECONDS after loading starts, or at once
## when it carries all the contract still needs. It finds a way over the water
## to the berth of the contract town's quay (`find_route`), tile by tile, at
## SPEED; the buyer takes the cargo, and the ship sails home the same way.
## No way over water (a landlocked lake, no quay on this map) leaves the ship
## at home with a status saying why.

## Emitted when a shipyard finishes building its ship.
signal launched(yard: PlacedBuilding)
## Emitted when a ship casts off for a town.
signal sailed(yard: PlacedBuilding, to: TownDef)
## Emitted when a ship reaches a town's quay, with how many items the buyer took.
signal arrived(to: TownDef, delivered: int)

## What a ship is doing.
enum State { BUILDING, DOCKED, OUTBOUND, RETURNING }

## Items a ship carries on one voyage.
const CAPACITY := 250
## How long a loaded ship waits at its shipyard before sailing.
const DOCK_SECONDS := 30.0
## Planks it takes to build a ship.
const SHIP_PLANKS := 60
## How long building a ship takes once the planks are in.
const BUILD_SECONDS := 20.0
## Sailing speed, in tiles per second.
const SPEED := 6.0
## The route search gives up after looking at this many water tiles.
const MAX_SEARCH := 200_000


## One shipyard's ship.
class Ship:
	## The shipyard's uid.
	var yard_uid: int
	var state := State.BUILDING
	## Ticks in the current state (building: since the planks were all in;
	## docked: since cargo first came aboard).
	var ticks := 0
	## Planks built into the hull so far.
	var planks := 0
	## Cargo aboard: item id -> count.
	var hold: Dictionary[StringName, int] = {}
	## Where it is bound (a town id) while away.
	var bound_for: StringName = &""
	## Water tiles from the shipyard's berth to the quay's berth (empty until
	## a route is found).
	var route: Array[Vector2i] = []
	## How far along `route` it is, in tiles.
	var along := 0.0
	## Why it can't sail, or "" (shown in the shipyard's card).
	var problem := ""

	## Items aboard.
	func aboard() -> int:
		var n := 0
		for k in hold:
			n += hold[k]
		return n

	## Where the ship is, in tiles (fractional), or null when it's at home.
	func position() -> Variant:
		if route.is_empty() or state not in [State.OUTBOUND, State.RETURNING]:
			return null
		var d := along if state == State.OUTBOUND else float(route.size() - 1) - along
		d = clampf(d, 0.0, float(route.size() - 1))
		var i := floori(d)
		var j := mini(i + 1, route.size() - 1)
		return Vector2(route[i]).lerp(Vector2(route[j]), d - i)

	## The way the ship is pointing (a unit vector).
	func heading() -> Vector2:
		if route.size() < 2:
			return Vector2.RIGHT
		var d := clampf(along, 0.0, float(route.size() - 2))
		var i := floori(d)
		var v := Vector2(route[mini(i + 3, route.size() - 1)] - route[i])
		if state == State.RETURNING:
			var k := route.size() - 1 - i
			v = Vector2(route[maxi(k - 3, 0)] - route[k])
		return v.normalized() if v.length() > 0.0 else Vector2.RIGHT


var _data: GameData
var _grid: BuildingGrid
var _terrain: Terrain
var _towns: TownSystem
var _contracts: ContractSystem
## Shipyard uid -> its Ship.
var _ships: Dictionary[int, Ship] = {}


func _init(data: GameData, grid: BuildingGrid, terrain: Terrain, towns: TownSystem, contracts: ContractSystem) -> void:
	_data = data
	_grid = grid
	_terrain = terrain
	_towns = towns
	_contracts = contracts


## The ship of shipyard `yard`, or null if it isn't a shipyard.
func ship_of(yard: PlacedBuilding) -> Ship:
	if yard == null or not yard.def.shipyard:
		return null
	if not _ships.has(yard.uid):
		var s := Ship.new()
		s.yard_uid = yard.uid
		_ships[yard.uid] = s
	return _ships[yard.uid]


## Every shipyard with its ship, as [PlacedBuilding, Ship] pairs, in build order.
func fleet() -> Array:
	var out: Array = []
	var uids := _ships.keys()
	uids.sort()
	for uid: int in uids:
		var b: PlacedBuilding = _grid.buildings.get(uid)
		if b:
			out.append([b, _ships[uid]])
	return out


## The sea contract ships carry cargo for: the active contract if it ships by
## sea, else the first open one that does; null if none.
func contract() -> ContractDef:
	var c := _contracts.active()
	if c and c.route == &"sea":
		return c
	for o in _contracts.open_contracts():
		if o.route == &"sea":
			return o
	return null


## How many of `item` are aboard ships right now.
func in_ships(item: ItemDef) -> int:
	var n := 0
	for uid in _ships:
		n += _ships[uid].hold.get(item.id, 0)
	return n


## What shipyard `yard` asks for: planks while its ship is being built, then
## what the sea contract still needs beyond what ships carry, up to a hold's worth.
func wants(yard: PlacedBuilding) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	var s := ship_of(yard)
	if s == null:
		return out
	if s.state == State.BUILDING:
		if s.planks < SHIP_PLANKS:
			out[&"plank"] = SHIP_PLANKS - s.planks
		return out
	var c := contract()
	if c == null:
		return out
	for a in c.requirements:
		var n := mini(_contracts.still_needed(a.item, c) - in_ships(a.item), CAPACITY)
		if n > 0:
			out[a.item.id] = n
	return out


## The quay where contract `c`'s buyer takes ship cargo, or null.
func quay_for(c: ContractDef) -> PlacedBuilding:
	if c == null or c.town == null:
		return null
	return _towns.quay_of(c.town as TownDef)


## A way over water a ship can use from `from` to `to` (both included), or
## [] if there is none within reach. Moves straight and diagonally, never
## cutting a corner of land.
func find_route(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var none: Array[Vector2i] = []
	if not _terrain.is_navigable(from) or not _terrain.is_navigable(to):
		return none
	# Weighted A*: a little greedy, so open sea is crossed without searching it all.
	var open := _Heap.new()
	var came: Dictionary[Vector2i, Vector2i] = {from: from}
	var cost: Dictionary[Vector2i, float] = {from: 0.0}
	open.push(from, _guess(from, to))
	var seen := 0
	while not open.is_empty():
		var at: Vector2i = open.pop()
		if at == to:
			var path: Array[Vector2i] = [at]
			while at != from:
				at = came[at]
				path.append(at)
			path.reverse()
			return path
		seen += 1
		if seen > MAX_SEARCH:
			return none
		var here: float = cost[at]
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dy == 0:
					continue
				var nb := at + Vector2i(dx, dy)
				if not _terrain.is_navigable(nb):
					continue
				if dx != 0 and dy != 0 and not (_terrain.is_navigable(at + Vector2i(dx, 0)) and _terrain.is_navigable(at + Vector2i(0, dy))):
					continue
				var c := here + (1.4142 if dx != 0 and dy != 0 else 1.0)
				if c < cost.get(nb, INF):
					cost[nb] = c
					came[nb] = at
					open.push(nb, c + _guess(nb, to))
	return none


static func _guess(a: Vector2i, b: Vector2i) -> float:
	var d := (b - a).abs()
	return (maxi(d.x, d.y) + 0.4142 * mini(d.x, d.y)) * 1.3


## What shipyard `yard`'s ship is doing, in words.
func status(yard: PlacedBuilding) -> String:
	var s := ship_of(yard)
	if s == null:
		return ""
	var to := _towns.town(s.bound_for)
	var where := to.display_name if to else "the quay"
	match s.state:
		State.BUILDING:
			if not _terrain.is_navigable(TownSystem.berth_of(yard)):
				return "Its front must face water a ship can sail on"
			if s.planks < SHIP_PLANKS:
				return "Building a ship: needs planks (%d / %d)" % [s.planks, SHIP_PLANKS]
			return "Building a ship: launches in %d s" % ceili(BUILD_SECONDS - s.ticks * SimClock.TICK_SECONDS)
		State.OUTBOUND:
			return "Sailing to %s (%d s to go)" % [where, ceili(_seconds_left(s))]
		State.RETURNING:
			return "Sailing home from %s (%d s to go)" % [where, ceili(_seconds_left(s))]
	if s.problem != "":
		return s.problem
	if s.aboard() == 0:
		return "Ship tied up, waiting for cargo"
	return "Loading: sails in %d s, or when full" % ceili(maxf(0.0, DOCK_SECONDS - s.ticks * SimClock.TICK_SECONDS))


func _seconds_left(s: Ship) -> float:
	return maxf(0.0, (float(s.route.size() - 1) - s.along) / SPEED)


func tick(_world: World) -> void:
	# Ships of shipyards that were removed go with them.
	for uid: int in _ships.keys():
		var b: PlacedBuilding = _grid.buildings.get(uid)
		if b == null or not b.def.shipyard:
			_ships.erase(uid)
	for b: PlacedBuilding in _grid.buildings.values():
		if b.def.shipyard:
			_run(b, ship_of(b))


func _run(yard: PlacedBuilding, s: Ship) -> void:
	match s.state:
		State.BUILDING:
			var n := mini(yard.inventory.count(_plank()), SHIP_PLANKS - s.planks)
			if n > 0:
				yard.inventory.remove(_plank(), n)
				s.planks += n
			if s.planks >= SHIP_PLANKS:
				s.ticks += 1
				if s.ticks * SimClock.TICK_SECONDS >= BUILD_SECONDS:
					s.state = State.DOCKED
					s.ticks = 0
					launched.emit(yard)
		State.DOCKED:
			_load(yard, s)
			if s.aboard() == 0:
				s.ticks = 0
				s.problem = ""
			else:
				s.ticks += 1
				var c := contract()
				if s.aboard() >= CAPACITY or s.ticks * SimClock.TICK_SECONDS >= DOCK_SECONDS or (c and _all_aboard(s, c)):
					_try_sail(yard, s, c)
		State.OUTBOUND:
			if s.route.is_empty():
				_reroute(yard, s)
				return
			s.along += SPEED * SimClock.TICK_SECONDS
			if s.along >= s.route.size() - 1:
				_arrive(s)
		State.RETURNING:
			if s.route.is_empty():
				_reroute(yard, s)
				return
			s.along += SPEED * SimClock.TICK_SECONDS
			if s.along >= s.route.size() - 1:
				s.state = State.DOCKED
				s.ticks = 0
				s.along = 0.0
	yard.wanted = wants(yard)


func _plank() -> ItemDef:
	return _data.item(&"plank")


## Moves what the contract needs from the shipyard's store into the hold.
func _load(yard: PlacedBuilding, s: Ship) -> void:
	var c := contract()
	if c == null:
		return
	for a in c.requirements:
		var room := CAPACITY - s.aboard()
		if room <= 0:
			return
		var n := mini(mini(yard.inventory.count(a.item), room), _contracts.still_needed(a.item, c) - in_ships(a.item))
		if n > 0:
			yard.inventory.remove(a.item, n)
			s.hold[a.item.id] = s.hold.get(a.item.id, 0) + n


## True if `s` carries all that contract `c` still needs.
func _all_aboard(s: Ship, c: ContractDef) -> bool:
	for a in c.requirements:
		if _contracts.still_needed(a.item, c) > s.hold.get(a.item.id, 0):
			return false
	return true


func _try_sail(yard: PlacedBuilding, s: Ship, c: ContractDef) -> void:
	var quay := quay_for(c)
	if quay == null:
		s.problem = "Nowhere to sail: no sea contract, or its town has no quay on this map"
		return
	var to := c.town as TownDef
	if s.bound_for != to.id or s.route.is_empty():
		s.route = find_route(TownSystem.berth_of(yard), TownSystem.berth_of(quay))
	if s.route.is_empty():
		s.problem = "No way over water from here to %s's quay" % to.display_name
		s.ticks = 0
		return
	s.problem = ""
	s.state = State.OUTBOUND
	s.bound_for = to.id
	s.along = 0.0
	s.ticks = 0
	sailed.emit(yard, to)


## Finds the route again for a ship that is away (after loading a save).
func _reroute(yard: PlacedBuilding, s: Ship) -> void:
	var to := _towns.town(s.bound_for)
	var quay := _towns.quay_of(to) if to else null
	if quay:
		s.route = find_route(TownSystem.berth_of(yard), TownSystem.berth_of(quay))
	if s.route.is_empty():
		# Lost its way: it's home again, cargo and all.
		s.state = State.DOCKED
		s.along = 0.0
		s.ticks = 0


func _arrive(s: Ship) -> void:
	var n := 0
	for id in s.hold:
		var item := _data.item(id)
		if item:
			n += _contracts.deliver(item, s.hold[id], &"sea", s.bound_for)
	# Anything the buyer no longer wants is sold off at the quay, unpaid.
	s.hold.clear()
	s.state = State.RETURNING
	s.along = 0.0
	arrived.emit(_towns.town(s.bound_for), n)


## The ships as plain data for saving (routes are found again on load).
func to_data() -> Array:
	var out: Array = []
	for pair: Array in fleet():
		var b: PlacedBuilding = pair[0]
		var s: Ship = pair[1]
		var hold := {}
		for k in s.hold:
			hold[String(k)] = s.hold[k]
		out.append({"yard": b.uid, "state": s.state, "ticks": s.ticks, "planks": s.planks,
				"to": String(s.bound_for), "along": snappedf(s.along, 0.001), "hold": hold})
	return out


## Restores ships saved by `to_data()`. Ships of missing shipyards, and items
## that no longer exist, are dropped.
func load_data(raw: Variant) -> void:
	_ships.clear()
	if not raw is Array:
		return
	for e: Variant in raw:
		if not e is Dictionary or not (e as Dictionary).has("yard"):
			continue
		var d: Dictionary = e
		var s := ship_of(_grid.buildings.get(int(d.get("yard", -1))))
		if s == null:
			continue
		s.state = clampi(int(d.get("state", 0)), 0, State.size() - 1) as State
		s.ticks = maxi(0, int(d.get("ticks", 0)))
		s.planks = clampi(int(d.get("planks", 0)), 0, SHIP_PLANKS)
		s.bound_for = StringName(str(d.get("to", "")))
		var along: Variant = d.get("along", 0.0)
		s.along = maxf(0.0, float(along)) if along is float or along is int else 0.0
		var hold: Variant = d.get("hold")
		if hold is Dictionary:
			for k: Variant in hold:
				var n: Variant = hold[k]
				if _data.item(StringName(str(k))) and (n is int or n is float) and int(n) > 0:
					s.hold[StringName(str(k))] = int(n)


## A small binary min-heap of tiles by priority, for the route search.
class _Heap:
	var _keys: Array[Vector2i] = []
	var _pri: PackedFloat32Array = PackedFloat32Array()

	func is_empty() -> bool:
		return _keys.is_empty()

	func push(key: Vector2i, p: float) -> void:
		_keys.append(key)
		_pri.append(p)
		var i := _keys.size() - 1
		while i > 0:
			var up := (i - 1) >> 1
			if _pri[up] <= _pri[i]:
				break
			_swap(i, up)
			i = up

	func pop() -> Vector2i:
		var top := _keys[0]
		var last := _keys.size() - 1
		_swap(0, last)
		_keys.remove_at(last)
		_pri.remove_at(last)
		var i := 0
		var n := _keys.size()
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var m := i
			if l < n and _pri[l] < _pri[m]:
				m = l
			if r < n and _pri[r] < _pri[m]:
				m = r
			if m == i:
				break
			_swap(i, m)
			i = m
		return top

	func _swap(a: int, b: int) -> void:
		var k := _keys[a]
		_keys[a] = _keys[b]
		_keys[b] = k
		var p := _pri[a]
		_pri[a] = _pri[b]
		_pri[b] = p
