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


# --- Corners, joins and side-loading -------------------------------------------

func _items_on(w: World, tile: Vector2i) -> int:
	var n := 0
	for e in w.belts.all_items():
		if e[0] == tile:
			n += 1
	return n


func test_belt_fed_from_one_side_becomes_a_curve():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 3, Facing.EAST)   # (0..2, 0) east
	_lay(w, Vector2i(3, 0), 3, Facing.NORTH)  # (3, 0) turns north
	var spot := w.belts.spot_at(Vector2i(3, 0))
	assert_eq(spot.index, 0)
	assert_true(spot.line.is_curve())
	assert_eq(spot.line.curve_from, Facing.EAST)
	var feeder := w.belts.spot_at(Vector2i(0, 0)).line
	assert_eq(feeder.next, spot.line)
	assert_eq(feeder.next_lane, -1, "a curve keeps lanes")


func test_items_go_round_a_corner_keeping_their_lane():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 2, Facing.EAST)
	_lay(w, Vector2i(2, 0), 4, Facing.SOUTH)
	w.belts.add_item(Vector2i(0, 0), BeltLine.LEFT, wheat)
	w.belts.add_item(Vector2i(0, 0), BeltLine.RIGHT, flour)
	_run(w, 600)
	var items := w.belts.all_items()
	assert_eq(items.size(), 2)
	for e in items:
		assert_eq(e[0], Vector2i(2, 3), "reached the end of the south run (south is +y)")
		assert_eq(e[3], wheat if e[1] == BeltLine.LEFT else flour)


func test_a_belt_running_into_the_side_of_a_line_side_loads():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 5, Facing.EAST)    # Main line along y=0.
	_lay(w, Vector2i(2, 2), 2, Facing.NORTH)   # (2,2),(2,1) run north into (2,0) from below.
	var feeder := w.belts.spot_at(Vector2i(2, 2)).line
	var main := w.belts.spot_at(Vector2i(0, 0)).line
	assert_false(main.is_curve())
	assert_eq(feeder.next, main)
	# Coming from below (south) into an east belt = its right-hand lane.
	assert_eq(feeder.next_lane, BeltLine.RIGHT)
	w.belts.add_item(Vector2i(2, 2), BeltLine.LEFT, wheat)
	w.belts.add_item(Vector2i(2, 2), BeltLine.RIGHT, flour, 60)
	_run(w, 600)
	assert_eq(main.lanes[BeltLine.RIGHT].count(), 2, "both feeder lanes merge onto one lane")
	assert_eq(main.lanes[BeltLine.LEFT].count(), 0)
	assert_eq(_items_on(w, Vector2i(4, 0)), 2)


func test_two_side_feeders_make_a_straight_start_with_side_loading():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 3, Facing.EAST)
	w.buildings.place(_belt_def(), Vector2i(0, -1), Facing.SOUTH)
	w.buildings.place(_belt_def(), Vector2i(0, 1), Facing.NORTH)
	var main := w.belts.spot_at(Vector2i(0, 0)).line
	assert_false(main.is_curve())
	assert_eq(w.belts.spot_at(Vector2i(0, -1)).line.next_lane, BeltLine.LEFT)
	assert_eq(w.belts.spot_at(Vector2i(0, 1)).line.next_lane, BeltLine.RIGHT)


func test_head_on_belts_do_not_connect():
	var w := World.new(data)
	w.buildings.place(_belt_def(), Vector2i(0, 0), Facing.EAST)
	w.buildings.place(_belt_def(), Vector2i(1, 0), Facing.WEST)
	for line in w.belts.lines():
		assert_null(line.next)


func test_belts_stay_packed_across_a_corner():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 4, Facing.EAST)
	_lay(w, Vector2i(4, 0), 6, Facing.SOUTH)
	# Keep feeding the left lane at the start for a while.
	for t in 900:
		w.belts.add_item(Vector2i(0, 0), BeltLine.LEFT, wheat, 32)
		w.step()
	# 10 tiles x 4 items per tile, all full once the end has backed up.
	var south := w.belts.spot_at(Vector2i(4, 0)).line
	var east := w.belts.spot_at(Vector2i(0, 0)).line
	assert_eq(south.lanes[BeltLine.LEFT].count(), 6 * 4)
	assert_gte(east.lanes[BeltLine.LEFT].count(), 4 * 4 - 1)


func test_a_closed_loop_keeps_items_circulating():
	var w := World.new(data)
	# A 3x3 ring, clockwise: top row east, right column south, bottom west, left north.
	_lay(w, Vector2i(0, 0), 2, Facing.EAST)
	_lay(w, Vector2i(2, 0), 2, Facing.SOUTH)
	_lay(w, Vector2i(2, 2), 2, Facing.WEST)
	_lay(w, Vector2i(0, 2), 2, Facing.NORTH)
	assert_eq(w.belts.lines().size(), 4)
	for line in w.belts.lines():
		assert_not_null(line.next, "every side of the ring feeds the next")
		assert_true(line.is_curve())
	w.belts.add_item(Vector2i(0, 0), BeltLine.RIGHT, wheat, 40)
	var seen := {}
	for t in 600:
		w.step()
		seen[w.belts.all_items()[0][0]] = true
	assert_eq(w.belts.item_count(), 1)
	assert_eq(seen.size(), 8, "visited every tile of the ring")


func test_curve_geometry_inner_lane_is_tighter():
	var w := World.new(data)
	w.buildings.place(_belt_def(), Vector2i(0, 0), Facing.EAST)
	w.buildings.place(_belt_def(), Vector2i(1, 0), Facing.NORTH)  # Left turn.
	var curve := w.belts.spot_at(Vector2i(1, 0)).line
	var ts := float(TileGrid.TILE_SIZE)
	# Entry is on the curve tile's west edge, exit on its north edge.
	var left_in := curve.world_position(BeltLine.LEFT, 0)
	var left_out := curve.world_position(BeltLine.LEFT, U)
	assert_almost_eq(left_in, Vector2(ts, ts * 0.25), Vector2(0.01, 0.01))
	assert_almost_eq(left_out, Vector2(ts * 1.25, 0), Vector2(0.01, 0.01))
	assert_almost_eq(curve.direction_at(0), Vector2(1, 0), Vector2(0.01, 0.01))
	assert_almost_eq(curve.direction_at(U), Vector2(0, -1), Vector2(0.01, 0.01))


func test_removing_the_downstream_belt_keeps_waiting_items():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 2, Facing.EAST)
	_lay(w, Vector2i(2, 0), 1, Facing.SOUTH)
	w.belts.add_item(Vector2i(0, 0), BeltLine.LEFT, wheat)
	w.buildings.place(_belt_def(), Vector2i(2, 1), Facing.WEST)  # Head-on: south end is blocked.
	_run(w, 600)
	w.buildings.remove_at(Vector2i(2, 1))
	w.buildings.remove_at(Vector2i(2, 0))
	assert_eq(w.belts.item_count(), 0, "the item was on the removed tile")
	w.buildings.place(_belt_def(), Vector2i(2, 0), Facing.EAST)
	w.belts.add_item(Vector2i(0, 0), BeltLine.LEFT, wheat)
	_run(w, 30)
	w.buildings.remove_at(Vector2i(2, 0))
	assert_eq(w.belts.item_count(), 1)


# --- Underpasses ------------------------------------------------------------

func _under() -> BuildingDef:
	return data.building(&"underpass")


func test_underpasses_pair_entrance_then_exit_within_reach():
	var w := World.new(data)
	w.buildings.place(_under(), Vector2i(0, 0), Facing.EAST)
	w.buildings.place(_under(), Vector2i(5, 0), Facing.EAST)   # 4 tiles between: in reach.
	w.buildings.place(_under(), Vector2i(7, 0), Facing.EAST)   # Next entrance...
	w.buildings.place(_under(), Vector2i(13, 0), Facing.EAST)  # ...too far: also an entrance.
	assert_eq(w.belts.underpass_role(Vector2i(0, 0)), 1)
	assert_eq(w.belts.underpass_role(Vector2i(5, 0)), 2)
	assert_eq(w.belts.underpass_role(Vector2i(7, 0)), 1)
	assert_eq(w.belts.underpass_role(Vector2i(13, 0)), 1)
	assert_eq(w.belts.tunnels(), [[Vector2i(0, 0), Vector2i(5, 0)]])


func test_pairing_follows_direction_of_travel():
	var w := World.new(data)
	w.buildings.place(_under(), Vector2i(0, 0), Facing.WEST)
	w.buildings.place(_under(), Vector2i(3, 0), Facing.WEST)
	# Travelling west, (3,0) comes first: it's the entrance.
	assert_eq(w.belts.underpass_role(Vector2i(3, 0)), 1)
	assert_eq(w.belts.underpass_role(Vector2i(0, 0)), 2)


func test_items_travel_through_a_tunnel_under_other_belts():
	var w := World.new(data)
	_lay(w, Vector2i(-2, 0), 2, Facing.EAST)
	w.buildings.place(_under(), Vector2i(0, 0), Facing.EAST)
	_lay(w, Vector2i(2, -2), 5, Facing.SOUTH)  # A belt crossing over the tunnel at (2,0).
	w.buildings.place(_under(), Vector2i(4, 0), Facing.EAST)
	_lay(w, Vector2i(5, 0), 2, Facing.EAST)
	var line := w.belts.spot_at(Vector2i(-2, 0)).line
	assert_eq(line.tiles.size(), 9, "one line from (-2,0) to (6,0) through the tunnel")
	assert_eq(w.belts.spot_at(Vector2i(2, 0)).line.facing, Facing.SOUTH, "the crossing belt keeps its own tile")
	w.belts.add_item(Vector2i(-2, 0), BeltLine.LEFT, wheat)
	w.belts.add_item(Vector2i(2, -2), BeltLine.LEFT, flour)
	_run(w, 900)
	var ends := {}
	for e in w.belts.all_items():
		ends[e[3].id] = e[0]
	assert_eq(ends[&"wheat"], Vector2i(6, 0))
	assert_eq(ends[&"flour"], Vector2i(2, 2))


func test_unpaired_entrance_is_a_dead_end():
	var w := World.new(data)
	_lay(w, Vector2i(0, 0), 2, Facing.EAST)
	w.buildings.place(_under(), Vector2i(2, 0), Facing.EAST)
	w.buildings.place(_belt_def(), Vector2i(3, 0), Facing.EAST)
	w.belts.add_item(Vector2i(0, 0), BeltLine.LEFT, wheat)
	_run(w, 600)
	assert_eq(w.belts.all_items()[0][0], Vector2i(2, 0), "waits in the entrance, doesn't pop out in front")


func test_exit_does_not_take_items_from_behind():
	var w := World.new(data)
	w.buildings.place(_under(), Vector2i(0, 0), Facing.EAST)
	w.buildings.place(_under(), Vector2i(3, 0), Facing.EAST)
	w.buildings.place(_belt_def(), Vector2i(2, 0), Facing.EAST)  # Sits over the tunnel, behind the exit.
	var over := w.belts.spot_at(Vector2i(2, 0)).line
	assert_null(over.next)


func test_items_underground_survive_save_and_load():
	var w := World.new(data)
	w.buildings.place(_under(), Vector2i(0, 0), Facing.SOUTH)
	w.buildings.place(_under(), Vector2i(0, 4), Facing.SOUTH)
	w.belts.add_item(Vector2i(0, 0), BeltLine.RIGHT, wheat, 40)
	_run(w, 60)  # 480 units in: underground.
	var line := w.belts.spot_at(Vector2i(0, 0)).line
	assert_true(line.is_hidden_at(line.lanes[BeltLine.RIGHT].positions()[0]))
	var w2 := World.new(data)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok)
	assert_eq(report.warnings.size(), 0)
	assert_eq(str(w2.belts.all_items()), str(w.belts.all_items()))


func test_would_exit_from_predicts_pairing():
	var w := World.new(data)
	w.buildings.place(_under(), Vector2i(0, 0), Facing.NORTH)
	assert_eq(w.belts.would_exit_from(Vector2i(0, -3), Facing.NORTH, _under()), Vector2i(0, 0))
	assert_null(w.belts.would_exit_from(Vector2i(0, -9), Facing.NORTH, _under()), "out of reach")
	assert_null(w.belts.would_exit_from(Vector2i(0, 3), Facing.NORTH, _under()), "behind: it'd be the entrance")


# --- Splitters --------------------------------------------------------------

func _splitter() -> BuildingDef:
	return data.building(&"splitter")


## A north-facing splitter at (0,0)-(1,0), input belts below, output belts above.
func _splitter_world(inputs: Array, outputs: Array) -> World:
	var w := World.new(data)
	w.buildings.place(_splitter(), Vector2i(0, 0), Facing.NORTH)
	for x in inputs:
		_lay(w, Vector2i(x, 3), 3, Facing.NORTH)
	for x in outputs:
		_lay(w, Vector2i(x, -1), 6, Facing.NORTH)
	return w


func test_splitter_shares_one_input_between_two_outputs():
	var w := _splitter_world([0], [0, 1])
	for i in 8:
		w.belts.add_item(Vector2i(0, 3), BeltLine.LEFT, wheat, 32)
		_run(w, 8)
	_run(w, 600)
	var left := w.belts.spot_at(Vector2i(0, -1)).line
	var right := w.belts.spot_at(Vector2i(1, -1)).line
	assert_eq(left.item_count(), 4)
	assert_eq(right.item_count(), 4)
	assert_eq(left.lanes[BeltLine.RIGHT].count(), 0, "items keep their lane")


func test_splitter_with_one_output_merges_two_inputs():
	var w := _splitter_world([0, 1], [1])
	for i in 5:
		w.belts.add_item(Vector2i(0, 3), BeltLine.LEFT, wheat, 32)
		w.belts.add_item(Vector2i(1, 3), BeltLine.LEFT, flour, 32)
		_run(w, 8)
	_run(w, 1200)
	var out := w.belts.spot_at(Vector2i(1, -1)).line
	assert_eq(out.item_count(), 10)
	var kinds := {}
	for it in out.lanes[BeltLine.LEFT].items:
		kinds[it.id] = true
	assert_eq(kinds.size(), 2, "both inputs got through")


func test_splitter_sends_everything_to_the_free_output_when_one_is_full():
	var w := _splitter_world([0], [0, 1])
	# Block the right output by making it very short and dead-ended.
	w.buildings.remove_at(Vector2i(1, -2))
	for i in 30:
		w.belts.add_item(Vector2i(0, 3), i % 2, wheat, 32)
		_run(w, 8)
	_run(w, 900)
	var right := w.belts.spot_at(Vector2i(1, -1)).line
	var left := w.belts.spot_at(Vector2i(0, -1)).line
	assert_eq(right.item_count(), 8, "one tile: 4 per lane")
	assert_eq(left.item_count() + right.item_count() + w.belts.spot_at(Vector2i(0, 3)).line.item_count() \
			+ w.belts.spot_at(Vector2i(0, 0)).line.item_count(), 30, "nothing lost")
	assert_gt(left.item_count(), 8)


func test_splitter_ignores_side_input():
	var w := _splitter_world([], [0])
	w.buildings.place(_belt_def(), Vector2i(-1, 0), Facing.EAST)
	var side := w.belts.spot_at(Vector2i(-1, 0)).line
	assert_null(side.next)


func test_merging_two_full_inputs_alternates_evenly():
	var w := _splitter_world([0, 1], [1])
	var out := w.belts.spot_at(Vector2i(1, -1)).line
	for t in 1200:
		w.belts.add_item(Vector2i(0, 3), BeltLine.LEFT, wheat, 32)
		w.belts.add_item(Vector2i(1, 3), BeltLine.LEFT, flour, 32)
		w.step()
	var counts := {wheat: 0, flour: 0}
	for it in out.lanes[BeltLine.LEFT].items:
		counts[it] += 1
	assert_almost_eq(counts[wheat], counts[flour], 1)
