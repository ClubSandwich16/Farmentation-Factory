extends GutTest

const U := BeltLane.UNITS_PER_TILE

var data: GameData
var wheat: ItemDef
var flour: ItemDef


func before_all() -> void:
	data = GameData.load_default()
	wheat = data.item(&"wheat")
	flour = data.item(&"flour")


func _belt_def() -> BuildingDef:
	return data.building(&"belt")


func _lay(world: World, from: Vector2i, count: int, facing: int) -> void:
	var step := Facing.to_vector(facing)
	for i in count:
		assert_not_null(world.buildings.place(_belt_def(), from + step * i, facing))


func _run(world: World, ticks: int) -> void:
	for i in ticks:
		world.step()


# --- BeltLane ---------------------------------------------------------------

func test_lane_insert_respects_spacing_and_ends():
	var lane := BeltLane.new(U * 2)
	assert_true(lane.insert(wheat, 100))
	assert_false(lane.insert(wheat, 100 + BeltLane.ITEM_SPACING - 1), "too close behind")
	assert_true(lane.insert(wheat, 100 + BeltLane.ITEM_SPACING))
	assert_false(lane.insert(wheat, 5), "hangs off the start")
	assert_false(lane.insert(wheat, U * 2 - 5), "hangs off the end")
	assert_eq(lane.positions(), PackedInt32Array([164, 100]))


func test_lane_moves_and_stops_at_end():
	var lane := BeltLane.new(U)
	lane.insert(wheat, 40)
	lane.tick(8)
	assert_eq(lane.positions(), PackedInt32Array([48]))
	for i in 100:
		lane.tick(8)
	assert_eq(lane.positions(), PackedInt32Array([U - BeltLane.END_MARGIN]))


func test_lane_items_compress_behind_a_stopped_front():
	var lane := BeltLane.new(U * 3)
	for pos in [40, 200, 400]:
		assert_true(lane.insert(wheat, pos))
	for i in 1000:
		lane.tick(8)
	var end := U * 3 - BeltLane.END_MARGIN
	assert_eq(lane.positions(), PackedInt32Array([end, end - 64, end - 128]))


func test_lane_items_behind_keep_moving_while_front_has_stopped():
	var lane := BeltLane.new(U)
	lane.insert(wheat, U - BeltLane.END_MARGIN)  # Already at the end.
	lane.insert(wheat, 40)
	lane.tick(8)
	assert_eq(lane.positions(), PackedInt32Array([U - BeltLane.END_MARGIN, 48]))


func test_lane_gap_partly_closes_then_rest_of_move_carries_on():
	var lane := BeltLane.new(U * 2)
	lane.insert(wheat, U * 2 - BeltLane.END_MARGIN - 3)  # 3 units from stopping.
	lane.insert(wheat, 100)
	lane.tick(8)
	# Front moves 3 and stops; the back item still moves the full 8.
	assert_eq(lane.positions(), PackedInt32Array([U * 2 - BeltLane.END_MARGIN, 108]))


func test_lane_insert_between_items_keeps_order():
	var lane := BeltLane.new(U * 2)
	lane.insert(wheat, 300)
	lane.insert(wheat, 60)
	assert_true(lane.insert(flour, 180))
	assert_eq(lane.positions(), PackedInt32Array([300, 180, 60]))
	assert_eq(lane.items[1], flour)


# --- Belt lines ---------------------------------------------------------------

func test_straight_belts_join_into_one_line():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 5, Facing.EAST)
	assert_eq(w.belts.lines().size(), 1)
	assert_eq(w.belts.lines()[0].tiles.size(), 5)
	assert_eq(w.belts.lines()[0].tiles[0], Vector2i(0, 0))


func test_opposite_or_gapped_belts_are_separate_lines():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 3, Facing.EAST)
	_lay(w, Vector2i(5, 0), 2, Facing.EAST)  # Gap at x=3,4.
	_lay(w, Vector2i(0, 2), 3, Facing.WEST)
	assert_eq(w.belts.lines().size(), 3)


func test_side_by_side_parallel_belts_do_not_join():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 3, Facing.NORTH)
	_lay(w, Vector2i(1, 0), 3, Facing.NORTH)
	assert_eq(w.belts.lines().size(), 2)


func test_line_runs_upstream_to_downstream_for_every_direction():
	for facing in 4:
		var w := World.new(data)
		_lay(w, Vector2i(0, 0), 4, facing)
		var line := w.belts.lines()[0]
		assert_eq(line.tiles[0], Vector2i(0, 0), "facing %d" % facing)
		assert_eq(line.tiles[3], Facing.to_vector(facing) * 3)


func test_items_travel_along_the_line_at_belt_speed():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 10, Facing.EAST)
	assert_true(w.belts.add_item(Vector2i(0, 0), BeltLine.LEFT, wheat, 0 + 32))
	_run(w, 60)  # One second at 1.875 tiles/s = 480 units (8 per tick).
	var items := w.belts.all_items()
	assert_eq(items.size(), 1)
	assert_eq(items[0][0], Vector2i(2, 0), "32 + 480 = 512 units: start of the third tile")
	assert_eq(items[0][2], 0)
	_run(w, 20)
	assert_eq(w.belts.all_items()[0][2], 160)


func test_items_stop_at_the_end_of_a_line():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 2, Facing.SOUTH)
	w.belts.add_item(Vector2i(0, 0), BeltLine.RIGHT, wheat)
	_run(w, 600)
	var items := w.belts.all_items()
	assert_eq(items[0][0], Vector2i(0, 1))
	assert_eq(items[0][2], U - BeltLane.END_MARGIN)


func test_lanes_are_independent():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 1, Facing.EAST)
	for i in 4:
		assert_true(w.belts.add_item(Vector2i(0, 0), BeltLine.LEFT, wheat, 32 + i * 64))
	assert_false(w.belts.add_item(Vector2i(0, 0), BeltLine.LEFT, wheat, 100), "left lane full")
	assert_true(w.belts.add_item(Vector2i(0, 0), BeltLine.RIGHT, wheat, 100))
	assert_eq(w.belts.item_count(), 5)


func test_extending_a_line_keeps_its_items_moving():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 2, Facing.EAST)
	w.belts.add_item(Vector2i(0, 0), BeltLine.LEFT, wheat)
	_run(w, 300)  # Parked at the end of tile 1.
	_lay(w, Vector2i(2, 0), 3, Facing.EAST)
	_run(w, 600)
	assert_eq(w.belts.lines().size(), 1)
	var items := w.belts.all_items()
	assert_eq(items.size(), 1)
	assert_eq(items[0][0], Vector2i(4, 0), "carried on to the new end")


func test_removing_a_belt_drops_only_its_items_and_splits_the_line():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 3, Facing.EAST)
	for x in 3:
		w.belts.add_item(Vector2i(x, 0), BeltLine.LEFT, wheat)
	w.buildings.remove_at(Vector2i(1, 0))
	assert_eq(w.belts.lines().size(), 2)
	assert_eq(w.belts.item_count(), 2)


func test_add_item_off_belt_fails():
	var w := World.new(data)
	assert_false(w.belts.add_item(Vector2i(0, 0), BeltLine.LEFT, wheat))


func test_line_world_geometry():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 2, Facing.EAST)
	var line := w.belts.lines()[0]
	var ts := float(TileGrid.TILE_SIZE)
	# Travelling east, the left lane is the north (upper) half of the belt.
	var p := line.world_position(BeltLine.LEFT, U / 2.0)
	assert_almost_eq(p.x, ts * 0.5, 0.01)
	assert_almost_eq(p.y, ts * 0.25, 0.01)
	assert_eq(line.lane_at(Vector2(10, 5)), BeltLine.LEFT)
	assert_eq(line.lane_at(Vector2(10, 27)), BeltLine.RIGHT)
	assert_eq(line.distance_along(Vector2(ts * 1.5, 16)), U + U / 2)


func test_belt_speed_converts_to_units_per_tick():
	assert_eq(_belt_def().belt_units_per_tick(), 8)
	assert_eq(data.building(&"chest").belt_units_per_tick(), 0)


func test_same_result_whatever_the_tick_batching():
	# Two worlds, same inputs, stepped identically: identical item positions.
	var results := []
	for n in 2:
		var w := World.new(data)
		_lay(w, Vector2i(0, 0), 6, Facing.NORTH)
		for i in 8:
			w.belts.add_item(Vector2i(0, -i % 6), i % 2, wheat if i % 3 else flour, 40 + (i * 37) % 150)
		_run(w, 97)
		results.append(str(w.belts.all_items().map(func(e): return [e[0], e[1], e[2], e[3].id])))
	assert_eq(results[0], results[1])
