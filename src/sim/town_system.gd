class_name TownSystem
extends SimSystem
## Towns: the places that buy by truck (TownDef). A town appears when one of
## its contracts opens or is done: its freight depot is placed on buildable
## land about `distance` tiles from the farm, in a direction picked from the
## world seed (the same seed always puts it in the same place). A depot
## belongs to its town through its setting (the town id); the player can't
## build or remove depots.

## Emitted when a town's depot is placed, with that town.
signal town_appeared(town: TownDef)

## How far (in tiles) the site search may stray from the ideal spot.
const SEARCH := 24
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


## The town a freight depot belongs to, or null.
func town_of(depot: PlacedBuilding) -> TownDef:
	return town(depot.setting) if depot and depot.def.freight_depot else null


## The depot standing in `t`, or null if the town hasn't appeared yet.
func depot_of(t: TownDef) -> PlacedBuilding:
	for b: PlacedBuilding in _grid.buildings.values():
		if b.def.freight_depot and b.setting == t.id:
			return b
	return null


## True once any contract for `t` is open or done.
func is_revealed(t: TownDef) -> bool:
	for c in _data.contracts:
		if c.town == t and (_contracts.is_open(c) or _contracts.finished.has(c.id)):
			return true
	return false


## Where `t`'s depot goes: the buildable spot nearest the ideal one (its
## distance from the farm, at an angle from the seed), or null if none is
## found nearby.
func find_site(t: TownDef) -> Variant:
	var def := depot_def()
	var ideal := ideal_tile(t)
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


## Places the depot of every town that should have appeared but hasn't.
func ensure() -> void:
	for t in _data.towns:
		if depot_of(t) != null or not is_revealed(t):
			continue
		var site: Variant = find_site(t)
		if site == null:
			continue
		var b := _grid.place(depot_def(), site, Facing.NORTH)
		if b:
			_grid.set_setting(b, t.id)
			town_appeared.emit(t)


## Removes freight depots that belong to no town. Returns how many went.
func remove_orphans() -> int:
	var n := 0
	for b: PlacedBuilding in _grid.buildings.values().duplicate():
		if b.def.freight_depot and town(b.setting) == null:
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


## A 2x2 depot fits at `at` with land around it for a road.
func _site_ok(def: BuildingDef, at: Vector2i) -> bool:
	if not _grid.can_place(def, at, Facing.NORTH):
		return false
	for y in range(-1, def.size.y + 1):
		for x in range(-1, def.size.x + 1):
			var t := at + Vector2i(x, y)
			if not _terrain.can_build(t) or _fields.has(t):
				return false
	return true
