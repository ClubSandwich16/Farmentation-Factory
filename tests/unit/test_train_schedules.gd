extends GutTest
## Train stations and schedules.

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


## A loop 0..20 by 0..8 with station A by (5, 0) and station B by (15, 8).
func _setup() -> Array:
	_line(Vector2i(0, 0), Vector2i(20, 0))
	_line(Vector2i(20, 1), Vector2i(20, 8))
	_line(Vector2i(19, 8), Vector2i(0, 8))
	_line(Vector2i(0, 7), Vector2i(0, 1))
	var a := w.buildings.place(data.building(&"train_station"), Vector2i(5, -1), Facing.NORTH)
	var b := w.buildings.place(data.building(&"train_station"), Vector2i(15, 9), Facing.NORTH)
	var t := w.place_car(data.building(&"locomotive"), Vector2i(10, 8), Facing.WEST)
	w.place_car(data.building(&"cargo_wagon"), Vector2i(13, 8), Facing.WEST)
	return [a, b, t]


## Steps until `cond` holds (or `max_seconds` pass). Returns whether it held.
func _until(cond: Callable, max_seconds: float = 60.0) -> bool:
	for i in roundi(max_seconds * SimClock.TICK_RATE):
		if cond.call():
			return true
		w.step()
	return cond.call()


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


func test_stations_are_named_and_find_their_rail():
	var s := _setup()
	assert_eq(w.trains.station_name(s[0]), "Station 1")
	assert_eq(w.trains.station_name(s[1]), "Station 2")
	assert_eq(w.trains.station_rail(s[0]), Vector2i(5, 0))
	assert_eq(w.trains.station_rail(s[1]), Vector2i(15, 8))
	var lonely := w.buildings.place(data.building(&"train_station"), Vector2i(40, 40), Facing.NORTH)
	assert_null(w.trains.station_rail(lonely))


func test_train_drives_to_the_station_and_stops_there():
	var s := _setup()
	var t: TrainSystem.Train = s[2]
	w.trains.add_stop(t, s[0], TrainSystem.Wait.TIME).seconds = 60
	w.trains.set_running(t, true)
	_run(25.0)
	assert_true(t.waiting, "arrived and waiting")
	assert_eq(t.trail[0], Vector2i(5, 0), "head at the station")
	assert_eq(t.speed, 0.0)
	assert_string_contains(w.trains.status(t), "Station 1")


func test_train_shuttles_loading_and_unloading():
	var s := _setup()
	var t: TrainSystem.Train = s[2]
	w.trains.add_stop(t, s[0], TrainSystem.Wait.FULL)
	w.trains.add_stop(t, s[1], TrainSystem.Wait.EMPTY)
	# The train reaches A heading east, so its wagon covers (2, 0)-(1, 0);
	# it reaches B heading west, wagon over (18, 8)-(19, 8).
	var src := w.buildings.place(data.building(&"chest"), Vector2i(2, -2), Facing.NORTH)
	src.inventory.insert(data.item(&"corn"), 1000)
	w.buildings.place(data.building(&"inserter"), Vector2i(2, -1), Facing.SOUTH)
	var dst := w.buildings.place(data.building(&"chest"), Vector2i(18, 10), Facing.NORTH)
	w.buildings.place(data.building(&"inserter"), Vector2i(18, 9), Facing.SOUTH)
	w.trains.set_running(t, true)
	assert_true(_until(func() -> bool: return t.waiting and t.current == 0), "reached A")
	_run(3.0)
	assert_gt(t.cargo_total(), 0, "the inserter is loading it")
	# Fill the wagon faster than one inserter can, then watch it go.
	t.cars[1].cargo.inventory.insert(data.item(&"corn"), 1000)
	assert_true(_until(func() -> bool: return t.waiting and t.current == 1), "reached B")
	_run(3.0)
	assert_gt(dst.inventory.count(data.item(&"corn")), 0, "unloading at B")


func test_idle_and_time_waits():
	var s := _setup()
	var t: TrainSystem.Train = s[2]
	w.trains.add_stop(t, s[0], TrainSystem.Wait.IDLE)
	w.trains.add_stop(t, s[1], TrainSystem.Wait.TIME).seconds = 5
	w.trains.set_running(t, true)
	assert_true(_until(func() -> bool: return t.waiting and t.current == 0))
	_run(TrainSystem.IDLE_SECONDS - 0.5)
	assert_true(t.waiting, "still idling")
	_run(1.0)
	assert_eq(t.current, 1, "left A after 5 s idle")
	assert_true(_until(func() -> bool: return t.waiting and t.current == 1))
	_run(4.5)
	assert_eq(t.current, 1, "5 s wait not up yet")
	_run(1.0)
	assert_eq(t.current, 0, "and off again")


func test_no_route_is_reported():
	var s := _setup()
	var t: TrainSystem.Train = s[2]
	w.buildings.remove_at(Vector2i(3, 8))  # Cut the loop ahead of the train.
	w.trains.add_stop(t, s[0])
	w.trains.set_running(t, true)
	_run(2.0)
	assert_true(t.no_path)
	assert_string_contains(w.trains.status(t), "No way")


func test_removed_station_is_skipped():
	var s := _setup()
	var t: TrainSystem.Train = s[2]
	w.trains.add_stop(t, s[0])
	w.trains.add_stop(t, s[1], TrainSystem.Wait.TIME)
	w.buildings.remove_at(Vector2i(5, -1))
	w.trains.set_running(t, true)
	_run(3.0)
	assert_eq(t.current, 1, "moved on to the station that still exists")


func test_schedule_survives_save_and_load():
	var s := _setup()
	var t: TrainSystem.Train = s[2]
	w.trains.add_stop(t, s[0], TrainSystem.Wait.FULL)
	w.trains.add_stop(t, s[1], TrainSystem.Wait.TIME).seconds = 30
	w.trains.set_running(t, true)
	_run(25.0)
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	var t2 := w2.trains.trains[0]
	assert_eq(t2.schedule.size(), 2)
	assert_eq(t2.schedule[0].wait, TrainSystem.Wait.FULL)
	assert_eq(t2.schedule[1].seconds, 30)
	assert_eq(t2.waiting, t.waiting)
	assert_eq(t2.current, t.current)
