class_name BeltSystem
extends SimSystem
## Moves items along every belt. Groups placed belts into BeltLines (straight
## runs facing one way) and rebuilds them when belts are placed or removed,
## keeping the items that are still on a belt.

## A belt tile's place in its line: which line and how far along.
class Spot:
	extends RefCounted
	var line: BeltLine
	var index: int

	func _init(p_line: BeltLine, p_index: int) -> void:
		line = p_line
		index = p_index


var _grid: BuildingGrid
var _lines: Array[BeltLine] = []
var _spots: Dictionary[Vector2i, Spot] = {}
var _dirty := true


func _init(grid: BuildingGrid) -> void:
	_grid = grid
	_grid.changed.connect(_mark_dirty)


func _mark_dirty() -> void:
	_dirty = true


## All belt lines (rebuilt first if belts changed).
func lines() -> Array[BeltLine]:
	_refresh()
	return _lines


## The line and index for a belt tile, or null if `tile` isn't a belt.
func spot_at(tile: Vector2i) -> Spot:
	_refresh()
	return _spots.get(tile)


## Puts `item` on a belt tile's lane, `offset` units into the tile (0..255
## from where items enter it). Returns false if there's no belt or no room.
func add_item(tile: Vector2i, lane: int, item: ItemDef, offset: int = 128) -> bool:
	var spot := spot_at(tile)
	if spot == null:
		return false
	return spot.line.lanes[lane].insert(item, spot.index * BeltLane.UNITS_PER_TILE + offset)


## Every item on belts as [tile, lane, offset_in_tile, ItemDef], for saving.
func all_items() -> Array:
	return all_items_from(lines())


## Total items on all belts.
func item_count() -> int:
	var n := 0
	for line in lines():
		n += line.item_count()
	return n


## Removes every item from every belt.
func clear_items() -> void:
	for line in lines():
		for lane in line.lanes:
			lane.clear()


func tick(_world: World) -> void:
	_refresh()
	for line in _lines:
		line.tick()


func _refresh() -> void:
	if not _dirty:
		return
	_dirty = false
	var carried := all_items_from(_lines)
	_rebuild_lines()
	for c: Array in carried:
		var spot: Spot = _spots.get(c[0])
		if spot:
			spot.line.lanes[c[1]].insert(c[3], spot.index * BeltLane.UNITS_PER_TILE + c[2])


## Like all_items() but for a given set of (possibly stale) lines.
static func all_items_from(lines: Array[BeltLine]) -> Array:
	var out := []
	for line in lines:
		for lane_idx in 2:
			var lane := line.lanes[lane_idx]
			var p := lane.positions()
			for i in p.size():
				@warning_ignore("integer_division")
				var tile_idx := mini(p[i] / BeltLane.UNITS_PER_TILE, line.tiles.size() - 1)
				out.append([line.tiles[tile_idx], lane_idx, p[i] - tile_idx * BeltLane.UNITS_PER_TILE, lane.items[i]])
	return out


func _rebuild_lines() -> void:
	_lines.clear()
	_spots.clear()
	var belts: Dictionary[Vector2i, PlacedBuilding] = {}
	for b: PlacedBuilding in _grid.buildings.values():
		if b.def.is_belt():
			belts[b.origin] = b
	# Sort start tiles so lines always come out in the same order (determinism).
	var starts: Array[Vector2i] = []
	for tile: Vector2i in belts:
		if not _feeds_into(belts, tile - Facing.to_vector(belts[tile].facing), tile):
			starts.append(tile)
	starts.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	for start in starts:
		var b := belts[start]
		var step := Facing.to_vector(b.facing)
		var run: Array[Vector2i] = [start]
		var t := start
		while _feeds_into(belts, t, t + step):
			t += step
			run.append(t)
		var line := BeltLine.new(run, b.facing, b.def.belt_units_per_tick())
		_lines.append(line)
		for i in run.size():
			_spots[run[i]] = Spot.new(line, i)


## True if the belt at `from` carries straight on into the belt at `to`.
static func _feeds_into(belts: Dictionary[Vector2i, PlacedBuilding], from: Vector2i, to: Vector2i) -> bool:
	if not belts.has(from) or not belts.has(to):
		return false
	var a := belts[from]
	var b := belts[to]
	return a.facing == b.facing and a.def == b.def and from + Facing.to_vector(a.facing) == to
