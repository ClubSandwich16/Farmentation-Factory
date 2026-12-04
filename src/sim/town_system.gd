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
## build or remove terminals. A town across the sea has no terminal of its
## own: once it is revealed, its port gets a quay beside the goods yard, where
## the harbour ship ties up (ShippingSystem).

## Emitted when a town's depot is placed, with that town.
signal town_appeared(town: TownDef)
## Emitted when a harbour town gets its quay, with the town across the sea
## that ships from it will sail to.
signal quay_opened(port: TownDef, overseas: TownDef)

## How far (in tiles) the site search may stray from the ideal spot.
const SEARCH := 24
## Which building each delivery route needs in a town.
const TERMINALS: Dictionary[StringName, StringName] = {&"truck": &"freight_depot", &"train": &"goods_yard"}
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


## True if `b` is a town terminal (a freight depot, goods yard or quay).
static func is_terminal(b: PlacedBuilding) -> bool:
	return b != null and (b.def.freight_depot or b.def.goods_yard or b.def.quay)


## The town a freight depot, goods yard or quay belongs to, or null.
func town_of(terminal: PlacedBuilding) -> TownDef:
	return town(terminal.setting) if is_terminal(terminal) else null


## The depot standing in `t`, or null if it has none (yet).
func depot_of(t: TownDef) -> PlacedBuilding:
	return _terminal(t, &"freight_depot")


## The goods yard standing in `t`, or null if it has none (yet).
func yard_of(t: TownDef) -> PlacedBuilding:
	return _terminal(t, &"goods_yard")


## The quay standing in harbour town `t`, or null if it has none (yet).
func quay_of(t: TownDef) -> PlacedBuilding:
	return _terminal(t, &"quay")


## The towns across the sea that ships from `port`'s quay sail to.
func overseas_from(port: TownDef) -> Array[TownDef]:
	var out: Array[TownDef] = []
	for t in _data.towns:
		if t.port == port:
			out.append(t)
	return out


## Where `t` is on the map: its depot, else its goods yard; null if it hasn't
## appeared yet.
func anchor_of(t: TownDef) -> PlacedBuilding:
	var d := depot_of(t)
	return d if d else yard_of(t)


## What the town's buyers are reached by, in words ("freight depot", "goods yard").
func terminal_word(t: TownDef) -> String:
	return "freight depot" if routes_of(t).has(&"truck") else "goods yard"


## The routes `t`'s contracts ship by (&"truck", &"train"), in data order.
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
			# A second terminal stands a little way off the first.
			var near: Variant = anchor.origin + Vector2i(0, 7) if anchor else null
			var site: Variant = find_site(t, def, near)
			if site == null:
				continue
			var b := _grid.place(def, site, Facing.NORTH)
			if b == null:
				continue
			_grid.set_setting(b, t.id)
			if def.goods_yard:
				_lay_loop(b)
		if not was_there and anchor_of(t) != null:
			town_appeared.emit(t)
		if t.is_overseas():
			_ensure_quay(t)


## Places the quay of overseas town `t`'s port beside the port's goods yard
## (or depot), once the port has appeared.
func _ensure_quay(t: TownDef) -> void:
	var port := t.port as TownDef
	var anchor := anchor_of(port)
	if anchor == null or quay_of(port) != null:
		return
	var def := _data.building(&"quay")
	# East of the loop of track round the yard, clear of its way in.
	var site: Variant = find_site(port, def, anchor.origin + Vector2i(5, -1))
	if site == null:
		return
	var b := _grid.place(def, site, Facing.NORTH)
	if b == null:
		return
	_grid.set_setting(b, port.id)
	quay_opened.emit(port, t)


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


## Removes freight depots and goods yards that belong to no town. Returns how many went.
func remove_orphans() -> int:
	var n := 0
	for b: PlacedBuilding in _grid.buildings.values().duplicate():
		if is_terminal(b) and town(b.setting) == null:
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
