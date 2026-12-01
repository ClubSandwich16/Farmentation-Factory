class_name BuildingGrid
extends RefCounted
## Which buildings stand where. Owns the placement rules: a building may only
## go where every tile of its footprint is free.
##
## Plain data, no nodes: views read `buildings` and `building_at()` to draw.

## Emitted after a building is placed or removed.
signal changed

## Every building, keyed by uid.
var buildings: Dictionary[int, PlacedBuilding] = {}

var _occupied: Dictionary[Vector2i, PlacedBuilding] = {}
var _next_uid := 1


## Tiles covered by a footprint of `size` whose top-left tile is `origin`.
static func footprint_tiles(origin: Vector2i, size: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			out.append(origin + Vector2i(x, y))
	return out


## Top-left tile that puts a footprint of `size` roughly centred on `cursor`.
## For even sizes the extra tile goes right/down of the cursor.
@warning_ignore("integer_division")
static func origin_for_cursor(cursor: Vector2i, size: Vector2i) -> Vector2i:
	return cursor - Vector2i((size.x - 1) / 2, (size.y - 1) / 2)


## True if `def` facing `facing` fits with its top-left at `origin`.
func can_place(def: BuildingDef, origin: Vector2i, facing: int) -> bool:
	for tile in footprint_tiles(origin, def.footprint(facing)):
		if _occupied.has(tile):
			return false
	return true


## Places a building and returns it, or returns null if the space is taken.
func place(def: BuildingDef, origin: Vector2i, facing: int) -> PlacedBuilding:
	if not def.rotatable:
		facing = Facing.NORTH
	if not can_place(def, origin, facing):
		return null
	var b := PlacedBuilding.new(_next_uid, def, origin, facing)
	_next_uid += 1
	buildings[b.uid] = b
	for tile in b.tiles():
		_occupied[tile] = b
	changed.emit()
	return b


## Puts back a building from a save, keeping its uid. Returns null if the
## space is taken or the uid is already used.
func restore(def: BuildingDef, origin: Vector2i, facing: int, uid: int) -> PlacedBuilding:
	if not def.rotatable:
		facing = Facing.NORTH
	if uid < 1 or buildings.has(uid) or not can_place(def, origin, facing):
		return null
	var b := PlacedBuilding.new(uid, def, origin, facing)
	_next_uid = maxi(_next_uid, uid + 1)
	buildings[uid] = b
	for tile in b.tiles():
		_occupied[tile] = b
	changed.emit()
	return b


## Turns a placed building to face `facing`, if its new footprint fits.
func set_facing(b: PlacedBuilding, facing: int) -> bool:
	if not b.def.rotatable or not buildings.has(b.uid):
		return false
	if b.facing == facing:
		return true
	for tile in footprint_tiles(b.origin, b.def.footprint(facing)):
		var other: PlacedBuilding = _occupied.get(tile)
		if other != null and other != b:
			return false
	for tile in b.tiles():
		_occupied.erase(tile)
	b.facing = facing
	for tile in b.tiles():
		_occupied[tile] = b
	changed.emit()
	return true


## Changes a building's setting (e.g. what an item source makes).
func set_setting(b: PlacedBuilding, value: StringName) -> void:
	b.setting = value
	changed.emit()


## Removes every building.
func clear() -> void:
	buildings.clear()
	_occupied.clear()
	_next_uid = 1
	changed.emit()


## The uid the next placed building will get (saved so uids never repeat).
func next_uid() -> int:
	return _next_uid


## Raises the next uid to at least `uid` (used when loading).
func raise_next_uid(uid: int) -> void:
	_next_uid = maxi(_next_uid, uid)


## The building covering `tile`, or null.
func building_at(tile: Vector2i) -> PlacedBuilding:
	return _occupied.get(tile)


## Removes whatever building covers `tile` and returns it, or null if none.
func remove_at(tile: Vector2i) -> PlacedBuilding:
	var b := building_at(tile)
	if b == null:
		return null
	for t in b.tiles():
		_occupied.erase(t)
	buildings.erase(b.uid)
	changed.emit()
	return b


## Number of buildings in the world.
func count() -> int:
	return buildings.size()
