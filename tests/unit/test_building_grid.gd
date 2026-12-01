extends GutTest

var grid: BuildingGrid
var chest: BuildingDef
var bench: BuildingDef
var mill: BuildingDef


func _def(id: StringName, size: Vector2i, rotatable := true) -> BuildingDef:
	var d := BuildingDef.new()
	d.id = id
	d.size = size
	d.rotatable = rotatable
	return d


func before_each() -> void:
	grid = BuildingGrid.new()
	chest = _def(&"chest", Vector2i(1, 1), false)
	bench = _def(&"bench", Vector2i(2, 1))
	mill = _def(&"mill", Vector2i(2, 2))


func test_facing_turn_wraps():
	assert_eq(Facing.turn(Facing.NORTH), Facing.EAST)
	assert_eq(Facing.turn(Facing.WEST), Facing.NORTH)
	assert_eq(Facing.turn(Facing.NORTH, -1), Facing.WEST)
	assert_eq(Facing.to_vector(Facing.NORTH), Vector2i(0, -1))
	assert_eq(Facing.to_vector(Facing.EAST), Vector2i(1, 0))


func test_footprint_swaps_on_east_and_west():
	assert_eq(bench.footprint(Facing.NORTH), Vector2i(2, 1))
	assert_eq(bench.footprint(Facing.EAST), Vector2i(1, 2))
	assert_eq(bench.footprint(Facing.SOUTH), Vector2i(2, 1))
	assert_eq(bench.footprint(Facing.WEST), Vector2i(1, 2))


func test_origin_for_cursor_centres_footprint():
	assert_eq(BuildingGrid.origin_for_cursor(Vector2i(5, 5), Vector2i(1, 1)), Vector2i(5, 5))
	assert_eq(BuildingGrid.origin_for_cursor(Vector2i(5, 5), Vector2i(2, 2)), Vector2i(5, 5))
	assert_eq(BuildingGrid.origin_for_cursor(Vector2i(5, 5), Vector2i(3, 3)), Vector2i(4, 4))
	assert_eq(BuildingGrid.origin_for_cursor(Vector2i(-1, -1), Vector2i(3, 1)), Vector2i(-2, -1))


func test_place_occupies_every_footprint_tile():
	var b := grid.place(mill, Vector2i(-1, -1), Facing.NORTH)
	assert_not_null(b)
	assert_eq(grid.count(), 1)
	for tile in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		assert_eq(grid.building_at(tile), b, "tile %s" % tile)
	assert_null(grid.building_at(Vector2i(1, 0)))


func test_cannot_place_on_overlap():
	assert_not_null(grid.place(mill, Vector2i(0, 0), Facing.NORTH))
	assert_false(grid.can_place(chest, Vector2i(1, 1), Facing.NORTH))
	assert_null(grid.place(bench, Vector2i(-1, 1), Facing.NORTH), "bench's right tile hits the mill")
	assert_true(grid.can_place(bench, Vector2i(-2, 1), Facing.NORTH))
	assert_eq(grid.count(), 1)


func test_rotated_footprint_is_used_for_placement():
	var b := grid.place(bench, Vector2i(0, 0), Facing.EAST)
	assert_eq(b.size(), Vector2i(1, 2))
	assert_eq(grid.building_at(Vector2i(0, 1)), b)
	assert_null(grid.building_at(Vector2i(1, 0)))


func test_non_rotatable_building_always_faces_north():
	var b := grid.place(chest, Vector2i(3, 3), Facing.SOUTH)
	assert_eq(b.facing, Facing.NORTH)


func test_remove_frees_all_tiles_from_any_tile():
	grid.place(mill, Vector2i(0, 0), Facing.NORTH)
	var removed := grid.remove_at(Vector2i(1, 1))
	assert_not_null(removed)
	assert_eq(grid.count(), 0)
	assert_null(grid.building_at(Vector2i(0, 0)))
	assert_true(grid.can_place(mill, Vector2i(0, 0), Facing.NORTH))


func test_remove_on_empty_tile_returns_null():
	assert_null(grid.remove_at(Vector2i(9, 9)))


func test_uids_are_unique():
	var a := grid.place(chest, Vector2i(0, 0), Facing.NORTH)
	var b := grid.place(chest, Vector2i(1, 0), Facing.NORTH)
	assert_ne(a.uid, b.uid)


func test_changed_signal_fires_on_place_and_remove():
	watch_signals(grid)
	grid.place(chest, Vector2i(0, 0), Facing.NORTH)
	grid.place(chest, Vector2i(0, 0), Facing.NORTH)  # Blocked: no signal.
	grid.remove_at(Vector2i(0, 0))
	assert_signal_emit_count(grid, "changed", 2)


func test_default_catalog_is_valid():
	var cat := BuildingCatalog.load_default()
	assert_not_null(cat)
	assert_gt(cat.buildings.size(), 0)
	var ids := {}
	for def in cat.buildings:
		assert_ne(def.id, &"", "every building needs an id")
		assert_false(ids.has(def.id), "duplicate id %s" % def.id)
		ids[def.id] = true
		assert_true(def.size.x >= 1 and def.size.y >= 1, "%s has a positive size" % def.id)
		assert_ne(def.display_name, "", "%s has a display name" % def.id)
	assert_not_null(cat.find(&"chest"))
	assert_null(cat.find(&"nope"))
