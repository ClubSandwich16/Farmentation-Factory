extends GutTest


func test_world_to_tile_origin():
	assert_eq(TileGrid.world_to_tile(Vector2(0, 0)), Vector2i(0, 0))
	assert_eq(TileGrid.world_to_tile(Vector2(31.9, 31.9)), Vector2i(0, 0))
	assert_eq(TileGrid.world_to_tile(Vector2(32, 0)), Vector2i(1, 0))


func test_world_to_tile_negative_rounds_down():
	assert_eq(TileGrid.world_to_tile(Vector2(-0.1, -0.1)), Vector2i(-1, -1))
	assert_eq(TileGrid.world_to_tile(Vector2(-32, -33)), Vector2i(-1, -2))


func test_tile_to_world_round_trip():
	for tile in [Vector2i(0, 0), Vector2i(5, -3), Vector2i(-40, 17)]:
		assert_eq(TileGrid.world_to_tile(TileGrid.tile_to_world(tile)), tile)
		assert_eq(TileGrid.world_to_tile(TileGrid.tile_center(tile)), tile)


func test_tiles_in_rect_excludes_far_edge():
	var bounds := TileGrid.tiles_in_rect(Rect2(0, 0, 64, 32))
	assert_eq(bounds[0], Vector2i(0, 0))
	assert_eq(bounds[1], Vector2i(1, 0))


func test_tile_to_chunk():
	assert_eq(TileGrid.tile_to_chunk(Vector2i(0, 0)), Vector2i(0, 0))
	assert_eq(TileGrid.tile_to_chunk(Vector2i(31, 31)), Vector2i(0, 0))
	assert_eq(TileGrid.tile_to_chunk(Vector2i(32, -1)), Vector2i(1, -1))
	assert_eq(TileGrid.tile_to_chunk(Vector2i(-32, -33)), Vector2i(-1, -2))


func test_tile_noise_is_deterministic_and_in_range():
	var a := TileGrid.tile_noise(Vector2i(12, -7), 42)
	assert_eq(a, TileGrid.tile_noise(Vector2i(12, -7), 42))
	assert_between(a, 0.0, 1.0)
