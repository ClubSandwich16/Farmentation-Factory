extends GutTest


class CountingSystem:
	extends SimSystem
	var calls := 0
	var seen_ticks: Array[int] = []

	func tick(world: World) -> void:
		calls += 1
		seen_ticks.append(world.tick)


class RecordingSystem:
	extends SimSystem
	var log: Array[String]
	var name: String

	func _init(p_log: Array[String], p_name: String) -> void:
		log = p_log
		name = p_name

	func tick(_world: World) -> void:
		log.append(name)


func test_one_second_is_sixty_ticks_at_any_frame_rate():
	for fps in [30, 60, 144, 240]:
		var clock := SimClock.new()
		var total := 0
		for i in fps:
			total += clock.advance(1.0 / fps)
		# Float rounding may leave the very last tick in the accumulator.
		assert_almost_eq(total, SimClock.TICK_RATE, 1, "%d fps" % fps)


func test_leftover_time_carries_over():
	var clock := SimClock.new()
	assert_eq(clock.advance(SimClock.TICK_SECONDS * 0.6), 0)
	assert_eq(clock.advance(SimClock.TICK_SECONDS * 0.6), 1)
	assert_almost_eq(clock.alpha(), 0.2, 0.001)


func test_pause_runs_no_ticks_and_keeps_no_backlog():
	var clock := SimClock.new()
	clock.paused = true
	assert_eq(clock.advance(1.0), 0)
	clock.paused = false
	assert_eq(clock.advance(SimClock.TICK_SECONDS * 1.01), 1)


func test_speed_scales_ticks():
	var clock := SimClock.new()
	clock.change_speed(1)
	assert_eq(clock.speed(), 2.0)
	assert_eq(clock.advance(SimClock.TICK_SECONDS * 2.01), 4)


func test_speed_clamps_at_ends():
	var clock := SimClock.new()
	clock.change_speed(-10)
	assert_eq(clock.speed(), SimClock.SPEEDS[0])
	clock.change_speed(10)
	assert_eq(clock.speed(), SimClock.SPEEDS[-1])


func test_long_frame_is_capped_and_backlog_dropped():
	var clock := SimClock.new()
	assert_eq(clock.advance(5.0), SimClock.MAX_TICKS_PER_FRAME)
	assert_eq(clock.advance(0.0), 0, "no catch-up storm afterwards")


func test_negative_delta_is_ignored():
	var clock := SimClock.new()
	assert_eq(clock.advance(-1.0), 0)


func test_world_step_counts_ticks_and_runs_systems():
	var world := World.new()
	var sys := CountingSystem.new()
	world.add_system(sys)
	for i in 3:
		world.step()
	assert_eq(world.tick, 3)
	assert_eq(sys.calls, 3)
	assert_eq(sys.seen_ticks, [1, 2, 3] as Array[int])
	assert_almost_eq(world.seconds(), 3.0 / 60.0, 0.0001)


func test_systems_run_in_order_added():
	var world := World.new()
	var log: Array[String] = []
	world.add_system(RecordingSystem.new(log, "a"))
	world.add_system(RecordingSystem.new(log, "b"))
	world.step()
	world.step()
	assert_eq(log, ["a", "b", "a", "b"] as Array[String])


func test_ticked_signal():
	var world := World.new()
	watch_signals(world)
	world.step()
	assert_signal_emitted_with_parameters(world, "ticked", [1])
