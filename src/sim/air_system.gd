class_name AirSystem
extends SimSystem
## Planes and airstrips. An airstrip has a store that belts, chutes, inserters
## and the farmer fill like a contract board: it asks only for what it needs
## (`PlacedBuilding.wanted`).
##
## First it asks for the parts of a plane (BUILD_COST: planks for the frame,
## fiber for the canvas) and builds it (BUILD_SECONDS once they are all in).
## Then it asks for what the open air contract still needs, beyond what planes
## already carry, and loads that aboard. A plane is small (CAPACITY) but fast
## (SPEED) and flies straight over anything: land, water, hills. It takes off
## when full, WAIT_SECONDS after loading starts, or at once when it carries all
## the contract still needs; it lands at the contract town's airfield, the
## buyer takes the cargo, and it flies home.

## Emitted when an airstrip finishes building its plane.
signal rolled_out(strip: PlacedBuilding)
## Emitted when a plane takes off for a town.
signal took_off(strip: PlacedBuilding, to: TownDef)
## Emitted when a plane lands at a town's airfield, with how many items the buyer took.
signal landed(to: TownDef, delivered: int)

## What a plane is doing.
enum State { BUILDING, PARKED, OUTBOUND, RETURNING }

## Items a plane carries on one flight.
const CAPACITY := 60
## How long a loaded plane waits on its airstrip before taking off.
const WAIT_SECONDS := 20.0
## What it takes to build a plane: item id -> count.
const BUILD_COST: Dictionary[StringName, int] = {&"plank": 40, &"fiber": 20}
## How long building a plane takes once the parts are in.
const BUILD_SECONDS := 15.0
## Flying speed, in tiles per second.
const SPEED := 20.0
## How far (tiles) a plane flies while climbing after take-off, or descending
## before landing.
const CLIMB := 14.0


## One airstrip's plane.
class Aircraft:
	## The airstrip's uid.
	var strip_uid: int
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
	## Where the flight starts and ends, in tiles (fractional; the centres of
	## the airstrip and the airfield). Both zero until it first takes off.
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	## How far along the flight it is, in tiles.
	var along := 0.0
	## Why it can't take off, or "" (shown in the airstrip's card).
	var problem := ""

	## Items aboard.
	func aboard() -> int:
		var n := 0
		for k in hold:
			n += hold[k]
		return n

	## True once every part is in.
	func built_parts() -> bool:
		for id in BUILD_COST:
			if parts.get(id, 0) < BUILD_COST[id]:
				return false
		return true

	## Length of the flight, in tiles.
	func distance() -> float:
		return from.distance_to(to)

	## Where the plane is, in tiles (fractional), or null when it's at home.
	func position() -> Variant:
		if state not in [State.OUTBOUND, State.RETURNING]:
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
		if state not in [State.OUTBOUND, State.RETURNING]:
			return 0.0
		var d := distance()
		return clampf(minf(along, d - along) / CLIMB, 0.0, 1.0)


var _data: GameData
var _grid: BuildingGrid
var _towns: TownSystem
var _contracts: ContractSystem
## Airstrip uid -> its Aircraft.
var _planes: Dictionary[int, Aircraft] = {}


func _init(data: GameData, grid: BuildingGrid, towns: TownSystem, contracts: ContractSystem) -> void:
	_data = data
	_grid = grid
	_towns = towns
	_contracts = contracts


## The plane of airstrip `strip`, or null if it isn't an airstrip.
func plane_of(strip: PlacedBuilding) -> Aircraft:
	if strip == null or not strip.def.airstrip:
		return null
	if not _planes.has(strip.uid):
		var p := Aircraft.new()
		p.strip_uid = strip.uid
		_planes[strip.uid] = p
	return _planes[strip.uid]


## Every airstrip with its plane, as [PlacedBuilding, Aircraft] pairs, in build order.
func fleet() -> Array:
	var out: Array = []
	var uids := _planes.keys()
	uids.sort()
	for uid: int in uids:
		var b: PlacedBuilding = _grid.buildings.get(uid)
		if b:
			out.append([b, _planes[uid]])
	return out


## The air contract planes carry cargo for: the active contract if it ships
## by air, else the first open one that does; null if none.
func contract() -> ContractDef:
	var c := _contracts.active()
	if c and c.route == &"air":
		return c
	for o in _contracts.open_contracts():
		if o.route == &"air":
			return o
	return null


## How many of `item` are aboard planes right now.
func in_planes(item: ItemDef) -> int:
	var n := 0
	for uid in _planes:
		n += _planes[uid].hold.get(item.id, 0)
	return n


## What airstrip `strip` asks for: the parts its plane still lacks while it is
## being built, then what the air contract still needs beyond what planes
## carry, up to a plane's load.
func wants(strip: PlacedBuilding) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	var p := plane_of(strip)
	if p == null:
		return out
	if p.state == State.BUILDING:
		for id in BUILD_COST:
			var n: int = BUILD_COST[id] - p.parts.get(id, 0)
			if n > 0:
				out[id] = n
		return out
	var c := contract()
	if c == null:
		return out
	for a in c.requirements:
		var n := mini(_contracts.still_needed(a.item, c) - in_planes(a.item), CAPACITY)
		if n > 0:
			out[a.item.id] = n
	return out


## The airfield where contract `c`'s buyer takes plane cargo, or null.
func airfield_for(c: ContractDef) -> PlacedBuilding:
	if c == null or c.town == null:
		return null
	return _towns.airfield_of(c.town as TownDef)


## The middle of building `b`, in tiles (fractional).
static func centre_of(b: PlacedBuilding) -> Vector2:
	return Vector2(b.origin) + Vector2(b.size()) * 0.5 - Vector2(0.5, 0.5)


## What airstrip `strip`'s plane is doing, in words.
func status(strip: PlacedBuilding) -> String:
	var p := plane_of(strip)
	if p == null:
		return ""
	var town := _towns.town(p.bound_for)
	var where := town.display_name if town else "the airfield"
	match p.state:
		State.BUILDING:
			if not p.built_parts():
				var lack := PackedStringArray()
				for id in BUILD_COST:
					var item := _data.item(id)
					lack.append("%s %d / %d" % [item.display_name if item else String(id), p.parts.get(id, 0), BUILD_COST[id]])
				return "Building a plane: needs " + ", ".join(lack)
			return "Building a plane: rolls out in %d s" % ceili(BUILD_SECONDS - p.ticks * SimClock.TICK_SECONDS)
		State.OUTBOUND:
			return "Flying to %s (%d s to go)" % [where, ceili(_seconds_left(p))]
		State.RETURNING:
			return "Flying home from %s (%d s to go)" % [where, ceili(_seconds_left(p))]
	if p.problem != "":
		return p.problem
	if p.aboard() == 0:
		return "Aircraft on the strip, waiting for cargo"
	return "Loading: takes off in %d s, or when full" % ceili(maxf(0.0, WAIT_SECONDS - p.ticks * SimClock.TICK_SECONDS))


func _seconds_left(p: Aircraft) -> float:
	return maxf(0.0, (p.distance() - p.along) / SPEED)


func tick(_world: World) -> void:
	# Planes of airstrips that were removed go with them.
	for uid: int in _planes.keys():
		var b: PlacedBuilding = _grid.buildings.get(uid)
		if b == null or not b.def.airstrip:
			_planes.erase(uid)
	for b: PlacedBuilding in _grid.buildings.values():
		if b.def.airstrip:
			_run(b, plane_of(b))


func _run(strip: PlacedBuilding, p: Aircraft) -> void:
	match p.state:
		State.BUILDING:
			for id in BUILD_COST:
				var item := _data.item(id)
				if item == null:
					continue
				var n := mini(strip.inventory.count(item), BUILD_COST[id] - p.parts.get(id, 0))
				if n > 0:
					strip.inventory.remove(item, n)
					p.parts[id] = p.parts.get(id, 0) + n
			if p.built_parts():
				p.ticks += 1
				if p.ticks * SimClock.TICK_SECONDS >= BUILD_SECONDS:
					p.state = State.PARKED
					p.ticks = 0
					rolled_out.emit(strip)
		State.PARKED:
			_load(strip, p)
			if p.aboard() == 0:
				p.ticks = 0
				p.problem = ""
			else:
				p.ticks += 1
				var c := contract()
				if p.aboard() >= CAPACITY or p.ticks * SimClock.TICK_SECONDS >= WAIT_SECONDS or (c and _all_aboard(p, c)):
					_try_take_off(strip, p, c)
		State.OUTBOUND:
			p.along += SPEED * SimClock.TICK_SECONDS
			if p.along >= p.distance():
				_land(p)
		State.RETURNING:
			p.along += SPEED * SimClock.TICK_SECONDS
			if p.along >= p.distance():
				p.state = State.PARKED
				p.ticks = 0
				p.along = 0.0
	strip.wanted = wants(strip)


## Moves what the contract needs from the airstrip's store into the plane.
func _load(strip: PlacedBuilding, p: Aircraft) -> void:
	var c := contract()
	if c == null:
		return
	for a in c.requirements:
		var room := CAPACITY - p.aboard()
		if room <= 0:
			return
		var n := mini(mini(strip.inventory.count(a.item), room), _contracts.still_needed(a.item, c) - in_planes(a.item))
		if n > 0:
			strip.inventory.remove(a.item, n)
			p.hold[a.item.id] = p.hold.get(a.item.id, 0) + n


## True if `p` carries all that contract `c` still needs.
func _all_aboard(p: Aircraft, c: ContractDef) -> bool:
	for a in c.requirements:
		if _contracts.still_needed(a.item, c) > p.hold.get(a.item.id, 0):
			return false
	return true


func _try_take_off(strip: PlacedBuilding, p: Aircraft, c: ContractDef) -> void:
	var field := airfield_for(c)
	if field == null:
		p.problem = "Nowhere to fly: no air contract, or its town has no airfield yet"
		return
	p.problem = ""
	p.state = State.OUTBOUND
	p.bound_for = (c.town as TownDef).id
	p.from = centre_of(strip)
	p.to = centre_of(field)
	p.along = 0.0
	p.ticks = 0
	took_off.emit(strip, c.town as TownDef)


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
		out.append({"strip": b.uid, "state": p.state, "ticks": p.ticks, "parts": parts,
				"to": String(p.bound_for), "along": snappedf(p.along, 0.001), "hold": hold,
				"path": [snappedf(p.from.x, 0.01), snappedf(p.from.y, 0.01), snappedf(p.to.x, 0.01), snappedf(p.to.y, 0.01)]})
	return out


## Restores planes saved by `to_data()`. Planes of missing airstrips, and
## items that no longer exist, are dropped. A plane that was in the air with
## no flight path comes back to its strip, cargo and all.
func load_data(raw: Variant) -> void:
	_planes.clear()
	if not raw is Array:
		return
	for e: Variant in raw:
		if not e is Dictionary:
			continue
		var d: Dictionary = e
		var p := plane_of(_grid.buildings.get(int(d.get("strip", -1))))
		if p == null:
			continue
		p.state = clampi(int(d.get("state", 0)), 0, State.size() - 1) as State
		p.ticks = maxi(0, int(d.get("ticks", 0)))
		p.bound_for = StringName(str(d.get("to", "")))
		var along: Variant = d.get("along", 0.0)
		p.along = maxf(0.0, float(along)) if along is float or along is int else 0.0
		var parts: Variant = d.get("parts")
		if parts is Dictionary:
			for k: Variant in parts:
				var id := StringName(str(k))
				var n: Variant = parts[k]
				if BUILD_COST.has(id) and (n is int or n is float):
					p.parts[id] = clampi(int(n), 0, BUILD_COST[id])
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
		if p.state in [State.OUTBOUND, State.RETURNING] and p.distance() <= 0.0:
			p.state = State.PARKED
			p.along = 0.0
			p.ticks = 0
