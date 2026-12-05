class_name TownSystem
extends SimSystem
## Towns: the places that buy by truck or train (TownDef). A town appears when
## one of its contracts opens or is done. It gets a terminal for each way its
## contracts ship: a freight depot for trucks, a goods yard for trains. The
## first is placed on buildable land about `distance` tiles from the farm, in a
## direction picked from the world seed (the same seed always puts it in the
## same place); a second stands near the first. A goods yard comes with a loop
## of track around it, so trains can come in, stop and turn back. A terminal
## belongs to its town through its setting (the town id); the player can't
## build or remove terminals. A town that buys by ship gets a quay on the
## coast instead, facing the sea, where your ships tie up (ShippingSystem); on
## land without a sea (older saves) it can't appear. A town that buys by air
## gets an airfield inland, away from the sea, where your planes land
## (AirSystem).

## Emitted when a town's depot is placed, with that town.
signal town_appeared(town: TownDef)

## How far (in tiles) the site search may stray from the ideal spot.
const SEARCH := 24
## Which building each delivery route needs in a town.
const TERMINALS: Dictionary[StringName, StringName] = {&"truck": &"freight_depot", &"train": &"goods_yard", &"sea": &"quay", &"air": &"airfield"}
## How far (in tiles) the search for a quay site may stray along the coast.
const SHORE_SEARCH := 40
## Ticks between checks for towns to reveal.
const CHECK_EVERY := 30

var _data: GameData
var _grid: BuildingGrid
var _terrain: Terrain
var _fields: FieldGrid
var _contracts: ContractSystem


func _init(data: GameData, grid: BuildingGrid, terrain: Terrain, fields: FieldGrid, contracts: ContractSystem) -> void:
	_data = data
	_grid = grid
	_terrain = terrain
	_fields = fields
	_contracts = contracts


## The town with this id, or null.
func town(id: StringName) -> TownDef:
	for t in _data.towns:
		if t.id == id:
			return t
	return null


## True if `b` is a town terminal (a freight depot, goods yard, quay or airfield).
static func is_terminal(b: PlacedBuilding) -> bool:
	return b != null and (b.def.freight_depot or b.def.goods_yard or b.def.quay or b.def.airfield)


## The town a freight depot, goods yard, quay or airfield belongs to, or null.
func town_of(terminal: PlacedBuilding) -> TownDef:
	return town(terminal.setting) if is_terminal(terminal) else null


## The depot standing in `t`, or null if it has none (yet).
func depot_of(t: TownDef) -> PlacedBuilding:
	return _terminal(t, &"freight_depot")


## The goods yard standing in `t`, or null if it has none (yet).
func yard_of(t: TownDef) -> PlacedBuilding:
	return _terminal(t, &"goods_yard")


## The quay standing in `t` (a town that buys by ship), or null if it has none (yet).
func quay_of(t: TownDef) -> PlacedBuilding:
	return _terminal(t, &"quay")


## The airfield standing in `t` (a town that buys by air), or null if it has none (yet).
func airfield_of(t: TownDef) -> PlacedBuilding:
	return _terminal(t, &"airfield")


## Where `t` is on the map: its depot, else its goods yard, else its quay,
## else its airfield; null if it hasn't appeared yet.
func anchor_of(t: TownDef) -> PlacedBuilding:
	var d := depot_of(t)
	if d:
		return d
	var y := yard_of(t)
	if y:
		return y
	var q := quay_of(t)
	return q if q else airfield_of(t)


## What the town's buyers are reached by, in words ("freight depot", "goods
## yard", "quay", "airfield").
func terminal_word(t: TownDef) -> String:
	var routes := routes_of(t)
	if routes.has(&"truck"):
		return "freight depot"
	if routes.has(&"train"):
		return "goods yard"
	return "quay" if routes.has(&"sea") else "airfield"


## The routes `t`'s contracts ship by (&"truck", &"train", &"sea", &"air"), in data order.
func routes_of(t: TownDef) -> Array[StringName]:
	var out: Array[StringName] = []
	for c in _data.contracts:
		if c.town == t and TERMINALS.has(c.route) and not out.has(c.route):
			out.append(c.route)
	return out


func _terminal(t: TownDef, building: StringName) -> PlacedBuilding:
	for b: PlacedBuilding in _grid.buildings.values():
		if b.def.id == building and b.setting == t.id:
			return b
	return null


## True once any contract for `t` is open or done.
func is_revealed(t: TownDef) -> bool:
	for c in _data.contracts:
		if c.town == t and (_contracts.is_open(c) or _contracts.finished.has(c.id)):
			return true
	return false


## Where a terminal of `def` (default: a freight depot) goes in `t`: the
## buildable spot nearest `near` (default: the ideal spot, its distance from
## the farm at an angle from the seed), or null if none is found nearby.
func find_site(t: TownDef, def: BuildingDef = null, near: Variant = null) -> Variant:
	if def == null:
		def = depot_def()
	var ideal: Vector2i = near if near != null else ideal_tile(t)
	for r in SEARCH + 1:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var at := ideal + Vector2i(dx, dy)
				if _site_ok(def, at):
					return at
	return null


## The ideal spot for `t`, before looking for free land.
func ideal_tile(t: TownDef) -> Vector2i:
	var h := hash("%d:%s" % [_terrain.world_seed, t.id])
	var angle := float(posmod(h, 3600)) / 3600.0 * TAU
	return Vector2i((Vector2.RIGHT.rotated(angle) * t.distance).round())


## The freight depot building.
func depot_def() -> BuildingDef:
	return _data.building(&"freight_depot")


## Places the terminals of every town that should have appeared but hasn't.
func ensure() -> void:
	for t in _data.towns:
		if not is_revealed(t):
			continue
		var was_there := anchor_of(t) != null
		for route in routes_of(t):
			var id: StringName = TERMINALS[route]
			if _terminal(t, id) != null:
				continue
			var def := _data.building(id)
			var anchor := anchor_of(t)
			var site: Variant = null
			var facing := Facing.NORTH
			if def.quay:
				var shore: Variant = find_shore_site(t, def)
				if shore != null:
					site = shore[0]
					facing = shore[1]
			elif def.airfield and anchor == null:
				site = find_inland_site(t, def)
			else:
				# A second terminal stands a little way off the first.
				var near: Variant = anchor.origin + Vector2i(0, 7) if anchor else null
				site = find_site(t, def, near)
			if site == null:
				continue
			var b := _grid.place(def, site, facing)
			if b == null:
				continue
			_grid.set_setting(b, t.id)
			if def.goods_yard:
				_lay_loop(b)
		if not was_there and anchor_of(t) != null:
			town_appeared.emit(t)


## Where an airfield goes in `t`: buildable land about `t.distance` tiles
## from the farm, turned away from the sea (any way on land without one), so
## it stands inland. Tries other bearings if the first is all water or rock.
## Null if none is found.
func find_inland_site(t: TownDef, def: BuildingDef) -> Variant:
	var h := hash("%d:%s:inland" % [_terrain.world_seed, t.id])
	var base := Vector2(ideal_tile(t)).normalized()
	if _terrain.has_sea():
		# Somewhere in the half of the compass facing away from the sea.
		var swing := deg_to_rad(float(posmod(h, 1200)) / 10.0 - 60.0)
		base = (-_terrain.sea_direction()).rotated(swing)
	for k in 12:
		# 0, +30, -30, +60, -60 ... degrees off the first bearing.
		var off := deg_to_rad(30.0 * ceili(k / 2.0) * (1.0 if k % 2 == 1 else -1.0))
		var dir := base.rotated(off)
		var at := Vector2i((dir * t.distance).round())
		if _terrain.is_sea(at):
			continue
		var site: Variant = find_site(t, def, at)
		if site != null:
			return site
	return null


## The sea tile in front of a 3x3 building facing the water (a quay or a
## shipyard): where a ship ties up.
static func berth_of(b: PlacedBuilding) -> Vector2i:
	return berth_at(b.origin, b.facing)


## The berth of a 3x3 building at `origin` facing `facing` (see berth_of).
static func berth_at(origin: Vector2i, facing: int) -> Vector2i:
	return origin + Vector2i(1, 1) + Facing.to_vector(facing) * 2


## Where a quay goes in `t`: [origin, facing] on the coast nearest a point
## about `t.distance` tiles out, off to one side of the way to the sea, with
## its berth on open sea; null if the land has no sea or no spot is found.
func find_shore_site(t: TownDef, def: BuildingDef) -> Variant:
	if not _terrain.has_sea():
		return null
	var h := hash("%d:%s:shore" % [_terrain.world_seed, t.id])
	var side := 1.0 if h % 2 == 0 else -1.0
	var angle := deg_to_rad(40.0 + float(posmod(h, 200)) / 10.0) * side
	var dir := _terrain.sea_direction().rotated(angle)
	# March out from the farm toward the sea until the coast.
	var coast := Vector2i.ZERO
	var found := false
	for r in range(int(t.distance * 0.5), t.distance * 3):
		var tile := Vector2i((dir * r).round())
		if _terrain.is_sea(tile):
			coast = tile
			found = true
			break
	if not found:
		return null
	for r in SHORE_SEARCH + 1:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var at := coast + Vector2i(dx, dy)
				for f in 4:
					if _shore_ok(def, at, f):
						return [at, f]
	return null


## A quay fits at `at` facing `f`: free land under it and round its sides,
## and open sea at its berth and either side of it.
func _shore_ok(def: BuildingDef, at: Vector2i, f: int) -> bool:
	var berth := berth_at(at, f)
	var across := Vector2i(absi(Facing.to_vector(f).y), absi(Facing.to_vector(f).x))
	for t in [berth, berth + across, berth - across]:
		if not _terrain.is_sea(t):
			return false
	if not _grid.can_place(def, at, f):
		return false
	for t in BuildingGrid.footprint_tiles(at, def.footprint(f)):
		if not _terrain.can_build(t) or _fields.has(t):
			return false
	return true


## The rail tiles of the loop around a goods yard: a ring one tile out from
## its footprint, so a train can run round the yard and leave the way it came.
static func loop_tiles(yard: PlacedBuilding) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var sz := yard.size()
	for y in range(-1, sz.y + 1):
		for x in range(-1, sz.x + 1):
			if x == -1 or y == -1 or x == sz.x or y == sz.y:
				out.append(yard.origin + Vector2i(x, y))
	return out


## Lays the loop of track around a goods yard.
func _lay_loop(yard: PlacedBuilding) -> void:
	var rail := _data.building(&"rail")
	for tile in loop_tiles(yard):
		if _grid.building_at(tile) == null:
			_grid.place(rail, tile, Facing.NORTH)


## Removes freight depots, goods yards, quays and airfields that belong to no town, or
## to a town that doesn't buy that way. Returns how many went.
func remove_orphans() -> int:
	var n := 0
	for b: PlacedBuilding in _grid.buildings.values().duplicate():
		if not is_terminal(b):
			continue
		var t := town(b.setting)
		var used := false
		if t:
			for route in routes_of(t):
				used = used or TERMINALS[route] == b.def.id
		if not used:
			_grid.remove_at(b.origin)
			n += 1
	return n


## Which way `tile` lies from the farm, as a compass word ("north-east").
static func direction_word(tile: Vector2i) -> String:
	if tile == Vector2i.ZERO:
		return "here"
	# Screen y grows downward, so north is -y.
	var a := Vector2(tile).angle()
	var names: Array[String] = ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	return names[posmod(roundi(a / (TAU / 8.0)), 8)]


func tick(world: World) -> void:
	if world.tick % CHECK_EVERY == 0:
		ensure()


## A terminal fits at `at` with land around it: one tile for a depot's road,
## two for a goods yard's loop of track and a way in to it.
func _site_ok(def: BuildingDef, at: Vector2i) -> bool:
	if not _grid.can_place(def, at, Facing.NORTH):
		return false
	var m := 2 if def.goods_yard else 1
	for y in range(-m, def.size.y + m):
		for x in range(-m, def.size.x + m):
			var t := at + Vector2i(x, y)
			if not _terrain.can_build(t) or _fields.has(t) or _grid.building_at(t) != null:
				return false
	return true
