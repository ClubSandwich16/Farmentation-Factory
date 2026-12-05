class_name AirSystem
extends SimSystem
## Planes and their bases (airstrips and airports: `BuildingDef.airstrip`).
## A base has a store that belts, chutes, inserters and the farmer fill like a
## contract board: it asks only for what it needs (`PlacedBuilding.wanted`).
##
## A base has parking stands (`BuildingDef.stands`) and keeps one plane per
## stand, of the kind it builds (`BuildingDef.aircraft`, an AircraftDef).
## While a stand is empty it asks for that plane's parts and builds it, one at
## a time (`AircraftDef.build_seconds` once the parts are in). Planes on the
## ground load what the open air contract still needs, beyond what planes
## already carry, one plane at a time. Each plane flies straight over
## anything: it takes off when full, `wait_seconds` after loading starts, or
## at once when it carries all the contract still needs; it lands at the
## contract town's airfield, the buyer takes the cargo, and it flies home to
## its stand.

## Emitted when a base finishes building a plane.
signal rolled_out(base: PlacedBuilding, plane: Aircraft)
## Emitted when a plane takes off for a town.
signal took_off(base: PlacedBuilding, to: TownDef)
## Emitted when a plane lands at a town's airfield, with how many items the buyer took.
signal landed(to: TownDef, delivered: int)

## What a plane is doing.
enum State { BUILDING, PARKED, OUTBOUND, RETURNING }

## How far (tiles) a plane flies while climbing after take-off, or descending
## before landing.
const CLIMB := 14.0


## One plane, at home on one stand of its base.
class Aircraft:
	## What kind of plane it is.
	var def: AircraftDef
	## The base's uid, and which of its stands is home.
	var base_uid: int
	var stand := 0
	var state := State.BUILDING
	## Ticks in the current state (building: since the parts were all in;
	## parked: since cargo first came aboard).
	var ticks := 0
	## Parts built in so far: item id -> count.
	var parts: Dictionary[StringName, int] = {}
	## Cargo aboard: item id -> count.
	var hold: Dictionary[StringName, int] = {}
	## Where it is bound (a town id) while away.
	var bound_for: StringName = &""
	## Where the flight starts and ends, in tiles (fractional; its stand and
	## the middle of the airfield). Both zero until it first takes off.
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	## How far along the flight it is, in tiles.
	var along := 0.0
	## Why it can't take off, or "" (shown in the base's card).
	var problem := ""

	## Items aboard.
	func aboard() -> int:
		var n := 0
		for k in hold:
			n += hold[k]
		return n

	## Room left in the hold.
	func room() -> int:
		return def.capacity - aboard()

	## True once every part is in.
	func built_parts() -> bool:
		for a in def.build_cost:
			if parts.get(a.item.id, 0) < a.amount:
				return false
		return true

	## Length of the flight, in tiles.
	func distance() -> float:
		return from.distance_to(to)

	## True while it is in the air.
	func flying() -> bool:
		return state == State.OUTBOUND or state == State.RETURNING

	## Where the plane is, in tiles (fractional), or null when it's at home.
	func position() -> Variant:
		if not flying():
			return null
		var d := distance()
		var t := clampf(along / d, 0.0, 1.0) if d > 0.0 else 1.0
		return from.lerp(to, t) if state == State.OUTBOUND else to.lerp(from, t)

	## The way the plane is pointing (a unit vector).
	func heading() -> Vector2:
		var v := to - from if state != State.RETURNING else from - to
		return v.normalized() if v.length() > 0.0 else Vector2.RIGHT

	## How high it is: 0 on the ground, 1 at cruising height.
	func altitude() -> float:
		if not flying():
			return 0.0
		var d := distance()
		return clampf(minf(along, d - along) / CLIMB, 0.0, 1.0)


var _data: GameData
var _grid: BuildingGrid
var _towns: TownSystem
var _contracts: ContractSystem
## Base uid -> its planes, in stand order of building (the one being built last).
var _planes: Dictionary[int, Array] = {}


func _init(data: GameData, grid: BuildingGrid, towns: TownSystem, contracts: ContractSystem) -> void:
	_data = data
	_grid = grid
	_towns = towns
	_contracts = contracts


## True if `b` is an airstrip or airport.
static func is_base(b: PlacedBuilding) -> bool:
	return b != null and b.def.airstrip and b.def.aircraft != null


## The planes of base `base` (built, flying, or the one being built), or [].
func planes_of(base: PlacedBuilding) -> Array[Aircraft]:
	var out: Array[Aircraft] = []
	if not is_base(base):
		return out
	if not _planes.has(base.uid):
		_planes[base.uid] = []
	_top_up(base)
	out.assign(_planes[base.uid])
	return out


## The first plane of base `base`, or null if it isn't a base.
func plane_of(base: PlacedBuilding) -> Aircraft:
	var list := planes_of(base)
	return list[0] if not list.is_empty() else null


## The plane being built at `base`, or null if every stand is taken.
func building_at(base: PlacedBuilding) -> Aircraft:
	for p in planes_of(base):
		if p.state == State.BUILDING:
			return p
	return null


## Starts building a plane on the first free stand when no plane is being
## built and a stand is free.
func _top_up(base: PlacedBuilding) -> void:
	var list: Array = _planes[base.uid]
	if list.size() >= base.def.stands.size():
		return
	for p: Aircraft in list:
		if p.state == State.BUILDING:
			return
	var taken := {}
	for p: Aircraft in list:
		taken[p.stand] = true
	var p := Aircraft.new()
	p.def = base.def.aircraft as AircraftDef
	p.base_uid = base.uid
	while taken.has(p.stand):
		p.stand += 1
	list.append(p)


## Every plane with its base, as [PlacedBuilding, Aircraft] pairs, in build order.
func fleet() -> Array:
	var out: Array = []
	var uids := _planes.keys()
	uids.sort()
	for uid: int in uids:
		var b: PlacedBuilding = _grid.buildings.get(uid)
		if b:
			for p: Aircraft in _planes[uid]:
				out.append([b, p])
	return out


## How many planes are built (on the ground or flying), across all bases.
func built_count() -> int:
	var n := 0
	for pair: Array in fleet():
		if (pair[1] as Aircraft).state != State.BUILDING:
			n += 1
	return n


## The town base `base` sends its planes to, or null for "any open air order".
func destination_of(base: PlacedBuilding) -> TownDef:
	return _towns.town(base.setting) if base and base.setting != &"" else null


## Sends base `base`'s planes to `town`'s air orders only (null: any).
func set_destination(base: PlacedBuilding, town: TownDef) -> void:
	_grid.set_setting(base, town.id if town else &"")


## Towns that buy by air and have shown up, in data order.
func air_towns() -> Array[TownDef]:
	var out: Array[TownDef] = []
	for t in _data.towns:
		if _towns.routes_of(t).has(&"air") and _towns.is_revealed(t):
			out.append(t)
	return out


## The air contract base `base`'s planes carry cargo for: its destination
## town's open air order if it has one set, else any (see `contract`).
func contract_for(base: PlacedBuilding) -> ContractDef:
	var t := destination_of(base)
	return _contracts.target_for(&"air", t.id) if t else contract()


## The air contract planes carry cargo for by default: the active contract if
## it ships by air, else the first open one that does; null if none.
func contract() -> ContractDef:
	var c := _contracts.active()
	if c and c.route == &"air":
		return c
	for o in _contracts.open_contracts():
		if o.route == &"air":
			return o
	return null


## How many of `item` are aboard planes right now (with `c` set, only planes
## carrying for contract `c`: flying to its town, or loading for it).
func in_planes(item: ItemDef, c: ContractDef = null) -> int:
	var n := 0
	for uid in _planes:
		var base: PlacedBuilding = _grid.buildings.get(uid)
		for p: Aircraft in _planes[uid]:
			if c == null or _carries_for(base, p, c):
				n += p.hold.get(item.id, 0)
	return n


func _carries_for(base: PlacedBuilding, p: Aircraft, c: ContractDef) -> bool:
	if p.flying():
		return p.bound_for == (c.town as TownDef).id
	return base != null and contract_for(base) == c


## What base `base` asks for: the parts the plane being built still lacks,
## and what the air contract still needs beyond what planes carry, up to what
## its built planes can hold.
func wants(base: PlacedBuilding) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	if not is_base(base):
		return out
	var b := building_at(base)
	if b:
		for a in b.def.build_cost:
			var n: int = a.amount - b.parts.get(a.item.id, 0)
			if n > 0:
				out[a.item.id] = n
	var c := contract_for(base)
	var hold := 0
	for p in planes_of(base):
		if p.state != State.BUILDING:
			hold += p.def.capacity
	if c == null or hold == 0:
		return out
	for a in c.requirements:
		var n := mini(_contracts.still_needed(a.item, c) - in_planes(a.item, c), hold)
		if n > 0:
			out[a.item.id] = out.get(a.item.id, 0) + n
	return out


## The airfield where contract `c`'s buyer takes plane cargo, or null.
func airfield_for(c: ContractDef) -> PlacedBuilding:
	if c == null or c.town == null:
		return null
	return _towns.airfield_of(c.town as TownDef)


## The middle of building `b`, in tiles (fractional).
static func centre_of(b: PlacedBuilding) -> Vector2:
	return Vector2(b.origin) + Vector2(b.size()) * 0.5 - Vector2(0.5, 0.5)


## Where stand `i` of `base` is, in tiles (fractional, like a plane's position).
static func stand_pos(base: PlacedBuilding, i: int) -> Vector2:
	var s: Vector2 = base.def.stands[clampi(i, 0, base.def.stands.size() - 1)] if not base.def.stands.is_empty() else Vector2(base.size()) * 0.5
	return Vector2(base.origin) + s - Vector2(0.5, 0.5)


## What plane `p` is doing, in words.
func plane_status(p: Aircraft) -> String:
	var town := _towns.town(p.bound_for)
	var where := town.display_name if town else "the airfield"
	match p.state:
		State.BUILDING:
			if not p.built_parts():
				var lack := PackedStringArray()
				for a in p.def.build_cost:
					lack.append("%s %d / %d" % [a.item.display_name, p.parts.get(a.item.id, 0), a.amount])
				return "Building a %s: needs %s" % [p.def.display_name.to_lower(), ", ".join(lack)]
			return "Building a %s: rolls out in %d s" % [p.def.display_name.to_lower(), ceili(p.def.build_seconds - p.ticks * SimClock.TICK_SECONDS)]
		State.OUTBOUND:
			return "Flying to %s (%d s to go)" % [where, ceili(_seconds_left(p))]
		State.RETURNING:
			return "Flying home from %s (%d s to go)" % [where, ceili(_seconds_left(p))]
	if p.problem != "":
		return p.problem
	if p.aboard() == 0:
		return "On its stand, waiting for cargo"
	return "Loading %d / %d: takes off in %d s, or when full" % [p.aboard(), p.def.capacity, ceili(maxf(0.0, p.def.wait_seconds - p.ticks * SimClock.TICK_SECONDS))]


## What base `base`'s first plane is doing, in words (see `plane_status`).
func status(base: PlacedBuilding) -> String:
	var p := plane_of(base)
	return plane_status(p) if p else ""


func _seconds_left(p: Aircraft) -> float:
	return maxf(0.0, (p.distance() - p.along) / p.def.speed)


func tick(_world: World) -> void:
	# Planes of bases that were removed go with them.
	for uid: int in _planes.keys():
		if not is_base(_grid.buildings.get(uid)):
			_planes.erase(uid)
	for b: PlacedBuilding in _grid.buildings.values():
		if is_base(b):
			_run(b)


func _run(base: PlacedBuilding) -> void:
	var c := contract_for(base)
	var loading := true  # Only one plane at a base loads at a time.
	for p in planes_of(base):
		match p.state:
			State.BUILDING:
				_build(base, p)
			State.PARKED:
				_unload_unwanted(base, p, c)
				if loading:
					_load(base, p, c)
					if p.room() > 0 and p.aboard() > 0:
						loading = false
				if p.aboard() == 0:
					p.ticks = 0
					p.problem = ""
				else:
					p.ticks += 1
					if p.room() <= 0 or p.ticks * SimClock.TICK_SECONDS >= p.def.wait_seconds or (c and _all_aboard(p, c)):
						_try_take_off(base, p, c)
			State.OUTBOUND:
				p.along += p.def.speed * SimClock.TICK_SECONDS
				if p.along >= p.distance():
					_land(p)
			State.RETURNING:
				p.along += p.def.speed * SimClock.TICK_SECONDS
				if p.along >= p.distance():
					p.state = State.PARKED
					p.ticks = 0
					p.along = 0.0
	base.wanted = wants(base)


func _build(base: PlacedBuilding, p: Aircraft) -> void:
	for a in p.def.build_cost:
		var n := mini(base.inventory.count(a.item), a.amount - p.parts.get(a.item.id, 0))
		if n > 0:
			base.inventory.remove(a.item, n)
			p.parts[a.item.id] = p.parts.get(a.item.id, 0) + n
	if p.built_parts():
		p.ticks += 1
		if p.ticks * SimClock.TICK_SECONDS >= p.def.build_seconds:
			p.state = State.PARKED
			p.ticks = 0
			rolled_out.emit(base, p)


## Moves what the contract needs from the base's store into plane `p`.
func _load(base: PlacedBuilding, p: Aircraft, c: ContractDef) -> void:
	if c == null:
		return
	for a in c.requirements:
		var room := p.room()
		if room <= 0:
			return
		var n := mini(mini(base.inventory.count(a.item), room), _contracts.still_needed(a.item, c) - in_planes(a.item, c))
		if n > 0:
			base.inventory.remove(a.item, n)
			p.hold[a.item.id] = p.hold.get(a.item.id, 0) + n


## Puts cargo the open air contract `c` doesn't take back in the base's store
## (the order it was loaded for was finished another way, or a new one
## opened), as far as there is room. With no air contract open, the plane
## keeps its cargo.
func _unload_unwanted(base: PlacedBuilding, p: Aircraft, c: ContractDef) -> void:
	if c == null or p.hold.is_empty():
		return
	for id: StringName in p.hold.keys():
		var item := _data.item(id)
		if item == null:
			p.hold.erase(id)
			continue
		var keep := mini(p.hold[id], maxi(0, _contracts.still_needed(item, c) - (in_planes(item, c) - p.hold[id])))
		var extra: int = p.hold[id] - keep
		if extra <= 0:
			continue
		var moved := base.inventory.insert(item, extra)
		p.hold[id] = p.hold[id] - moved
		if p.hold[id] <= 0:
			p.hold.erase(id)


## True if `p` carries all that contract `c` still needs.
func _all_aboard(p: Aircraft, c: ContractDef) -> bool:
	for a in c.requirements:
		if _contracts.still_needed(a.item, c) > p.hold.get(a.item.id, 0):
			return false
	return true


func _try_take_off(base: PlacedBuilding, p: Aircraft, c: ContractDef) -> void:
	var field := airfield_for(c)
	if field == null:
		var t := destination_of(base)
		p.problem = "Nowhere to fly: %s has no open air order" % t.display_name if t else "Nowhere to fly: no air contract, or its town has no airfield yet"
		return
	p.problem = ""
	p.state = State.OUTBOUND
	p.bound_for = (c.town as TownDef).id
	p.from = stand_pos(base, p.stand)
	p.to = centre_of(field)
	p.along = 0.0
	p.ticks = 0
	took_off.emit(base, c.town as TownDef)


func _land(p: Aircraft) -> void:
	var n := 0
	for id in p.hold:
		var item := _data.item(id)
		if item:
			n += _contracts.deliver(item, p.hold[id], &"air", p.bound_for)
	# Anything the buyer no longer wants is sold off at the airfield, unpaid.
	p.hold.clear()
	p.state = State.RETURNING
	p.along = 0.0
	landed.emit(_towns.town(p.bound_for), n)


## The planes as plain data for saving.
func to_data() -> Array:
	var out: Array = []
	for pair: Array in fleet():
		var b: PlacedBuilding = pair[0]
		var p: Aircraft = pair[1]
		var hold := {}
		for k in p.hold:
			hold[String(k)] = p.hold[k]
		var parts := {}
		for k in p.parts:
			parts[String(k)] = p.parts[k]
		out.append({"strip": b.uid, "craft": String(p.def.id), "stand": p.stand, "state": p.state,
				"ticks": p.ticks, "parts": parts, "to": String(p.bound_for), "along": snappedf(p.along, 0.001), "hold": hold,
				"path": [snappedf(p.from.x, 0.01), snappedf(p.from.y, 0.01), snappedf(p.to.x, 0.01), snappedf(p.to.y, 0.01)]})
	return out


## Restores planes saved by `to_data()`. Planes of missing bases, planes that
## don't fit a free stand, and items that no longer exist, are dropped. A
## plane that was in the air with no flight path comes back to its stand,
## cargo and all. A base builds its own kind of plane, whatever the save says.
func load_data(raw: Variant) -> void:
	_planes.clear()
	if not raw is Array:
		return
	for e: Variant in raw:
		if not e is Dictionary:
			continue
		var d: Dictionary = e
		var base: PlacedBuilding = _grid.buildings.get(int(d.get("strip", -1)))
		if not is_base(base):
			continue
		if not _planes.has(base.uid):
			_planes[base.uid] = []
		var list: Array = _planes[base.uid]
		var stand := clampi(int(d.get("stand", list.size())), 0, base.def.stands.size() - 1)
		if list.size() >= base.def.stands.size() or list.any(func(q: Aircraft) -> bool: return q.stand == stand):
			continue
		var p := Aircraft.new()
		p.def = base.def.aircraft as AircraftDef
		p.base_uid = base.uid
		p.stand = stand
		p.state = clampi(int(d.get("state", 0)), 0, State.size() - 1) as State
		if p.state == State.BUILDING and list.any(func(q: Aircraft) -> bool: return q.state == State.BUILDING):
			continue  # Only one plane is built at a time.
		p.ticks = maxi(0, int(d.get("ticks", 0)))
		p.bound_for = StringName(str(d.get("to", "")))
		var along: Variant = d.get("along", 0.0)
		p.along = maxf(0.0, float(along)) if along is float or along is int else 0.0
		var parts: Variant = d.get("parts")
		if parts is Dictionary:
			for k: Variant in parts:
				var id := StringName(str(k))
				var n: Variant = parts[k]
				if p.def.parts_of(id) > 0 and (n is int or n is float):
					p.parts[id] = clampi(int(n), 0, p.def.parts_of(id))
		var hold: Variant = d.get("hold")
		if hold is Dictionary:
			for k: Variant in hold:
				var n: Variant = hold[k]
				if _data.item(StringName(str(k))) and (n is int or n is float) and int(n) > 0:
					p.hold[StringName(str(k))] = int(n)
		var path: Variant = d.get("path")
		if path is Array and (path as Array).size() == 4 and (path as Array).all(func(v: Variant) -> bool: return v is float or v is int):
			p.from = Vector2(float(path[0]), float(path[1]))
			p.to = Vector2(float(path[2]), float(path[3]))
		if p.flying() and p.distance() <= 0.0:
			p.state = State.PARKED
			p.along = 0.0
			p.ticks = 0
		list.append(p)
