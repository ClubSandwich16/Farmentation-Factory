extends GutTest
## Block and chain signals.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func _line(from: Vector2i, to: Vector2i) -> void:
	var step := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
	var t := from
	while true:
		w.buildings.place(data.building(&"rail"), t, Facing.NORTH)
		if t == to:
			break
		t += step


func _signal(at: Vector2i, chain := false) -> void:
	w.buildings.place(data.building(&"chain_signal" if chain else &"rail_signal"), at, Facing.NORTH)


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


func _train(head: Vector2i, facing: int) -> TrainSystem.Train:
	var t := w.place_car(data.building(&"locomotive"), head, facing)
	w.trains.set_running(t, true)
	return t


func test_signals_split_track_into_blocks():
	_line(Vector2i(0, 0), Vector2i(20, 0))
	assert_eq(w.rails.block_count(), 1)
	_signal(Vector2i(10, -1))  # Guards rail (10, 0).
	assert_eq(w.rails.signal_at(Vector2i(10, 0)), &"block")
	assert_eq(w.rails.block_count(), 2)
	assert_eq(w.rails.block_of(Vector2i(10, 0)), -1)
	assert_ne(w.rails.block_of(Vector2i(9, 0)), w.rails.block_of(Vector2i(11, 0)))


func test_train_waits_at_a_red_signal():
	_line(Vector2i(0, 0), Vector2i(30, 0))
	_signal(Vector2i(10, -1))
	w.place_car(data.building(&"locomotive"), Vector2i(20, 0), Facing.EAST)  # Parked in the block ahead.
	var t := _train(Vector2i(3, 0), Facing.EAST)
	_run(6.0)
	assert_eq(t.trail[0], Vector2i(9, 0), "stopped before the signal, not behind the other train")


func test_train_passes_a_green_signal():
	_line(Vector2i(0, 0), Vector2i(30, 0))
	_signal(Vector2i(10, -1))
	var t := _train(Vector2i(3, 0), Facing.EAST)
	_run(8.0)
	assert_eq(t.trail[0], Vector2i(30, 0), "ran through to the end")


## A loop 0..24 by 0..12 split into blocks by four signals.
func _signalled_loop() -> void:
	_line(Vector2i(0, 0), Vector2i(24, 0))
	_line(Vector2i(24, 1), Vector2i(24, 12))
	_line(Vector2i(23, 12), Vector2i(0, 12))
	_line(Vector2i(0, 11), Vector2i(0, 1))
	_signal(Vector2i(12, -1))
	_signal(Vector2i(25, 6))
	_signal(Vector2i(12, 13))
	_signal(Vector2i(-1, 6))


func test_two_trains_share_a_loop_without_touching():
	_signalled_loop()
	var a := _train(Vector2i(5, 0), Facing.EAST)
	var b := _train(Vector2i(19, 12), Facing.WEST)
	for i in 40:
		_run(1.0)
		for tile in a.trail:
			assert_false(b.trail.has(tile), "never on the same tile")
		var ba := w.rails.block_of(a.trail[0])
		var bb := w.rails.block_of(b.trail[0])
		if ba >= 0 and bb >= 0:
			assert_ne(ba, bb, "never in the same block")
	assert_ne(a.trail[0], Vector2i(5, 0), "a kept moving")
	assert_ne(b.trail[0], Vector2i(19, 12), "b kept moving")


func test_chain_signal_holds_a_train_until_it_can_leave_the_next_block():
	# Main line with a short block between a chain signal at (8, 0) and a
	# block signal at (12, 0). A train parked beyond (12, 0) blocks the exit.
	_line(Vector2i(0, 0), Vector2i(30, 0))
	_signal(Vector2i(8, -1), true)
	_signal(Vector2i(12, -1))
	var parked := w.place_car(data.building(&"locomotive"), Vector2i(18, 0), Facing.EAST)
	var t := _train(Vector2i(3, 0), Facing.EAST)
	_run(6.0)
	assert_eq(t.trail[0], Vector2i(7, 0), "held at the chain signal, not in the junction block")
	w.trains.remove(parked)
	_run(4.0)
	assert_gt(t.trail[0].x, 12, "let through once the way out cleared")


func test_block_signal_would_have_let_it_in():
	_line(Vector2i(0, 0), Vector2i(30, 0))
	_signal(Vector2i(8, -1))
	_signal(Vector2i(12, -1))
	w.place_car(data.building(&"locomotive"), Vector2i(18, 0), Facing.EAST)
	var t := _train(Vector2i(3, 0), Facing.EAST)
	_run(6.0)
	assert_eq(t.trail[0], Vector2i(11, 0), "a plain signal lets it into the short block")
