extends GutTest
## Locomotives and wagons: placing, coupling, running, following curves,
## stopping, loading by inserter and saving.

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


## A loop of track: 0..10 by 0..6.
func _loop() -> void:
	_line(Vector2i(0, 0), Vector2i(10, 0))
	_line(Vector2i(10, 1), Vector2i(10, 6))
	_line(Vector2i(9, 6), Vector2i(0, 6))
	_line(Vector2i(0, 5), Vector2i(0, 1))


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


func test_locomotive_goes_on_rail_facing_along_it():
	_line(Vector2i(0, 0), Vector2i(10, 0))
	var loco := data.building(&"locomotive")
	assert_false(w.can_place(loco, Vector2i(5, 3), Facing.EAST), "no rail")
	assert_false(w.can_place(loco, Vector2i(5, 0), Facing.NORTH), "across the track")
	assert_true(w.can_place(loco, Vector2i(5, 0), Facing.EAST))
	var t := w.place_car(loco, Vector2i(5, 0), Facing.EAST)
	assert_not_null(t)
	assert_eq(t.trail, [Vector2i(5, 0), Vector2i(4, 0), Vector2i(3, 0)] as Array[Vector2i])
	assert_same(w.trains.train_at(Vector2i(4, 0)), t)
	assert_false(w.can_place(loco, Vector2i(4, 0), Facing.EAST), "taken")


func test_wagons_couple_on_behind():
	_line(Vector2i(0, 0), Vector2i(12, 0))
	var t := w.place_car(data.building(&"locomotive"), Vector2i(10, 0), Facing.EAST)
	var t2 := w.place_car(data.building(&"cargo_wagon"), Vector2i(7, 0), Facing.EAST)
	assert_same(t2, t, "coupled to the same train")
	assert_eq(t.cars.size(), 2)
	assert_eq(t.trail.size(), 5)
	assert_eq(t.trail[-1], Vector2i(6, 0))
	assert_eq(w.trains.trains.size(), 1)


func test_train_runs_round_a_loop_and_follows_curves():
	_loop()
	var t := w.place_car(data.building(&"locomotive"), Vector2i(5, 0), Facing.EAST)
	w.place_car(data.building(&"cargo_wagon"), Vector2i(2, 0), Facing.EAST)
	w.trains.set_running(t, true)
	_run(3.0)
	assert_gt(t.speed, 0.0)
	assert_ne(t.trail[0], Vector2i(5, 0), "moved")
	_run(20.0)
	# Still on the loop, cars in a connected line.
	for i in t.trail.size() - 1:
		var d := t.trail[i] - t.trail[i + 1]
		assert_eq(absi(d.x) + absi(d.y), 1, "cars stay coupled along the track")
	# A point on a curve tile lies on the curve, not the tile centre.
	var p: Array = TrainSystem.tile_path_point(Vector2i(10, 0), Vector2i(-1, 0), Vector2i(0, 1), 0.5)
	assert_gt(TileGrid.tile_center(Vector2i(10, 0)).distance_to(p[0]), 4.0)


func test_train_without_locomotive_stays_put():
	_line(Vector2i(0, 0), Vector2i(10, 0))
	var t := w.place_car(data.building(&"cargo_wagon"), Vector2i(5, 0), Facing.EAST)
	w.trains.set_running(t, true)
	_run(2.0)
	assert_eq(t.trail[0], Vector2i(5, 0))


func test_train_stops_at_the_end_of_the_line():
	_line(Vector2i(0, 0), Vector2i(10, 0))
	var t := w.place_car(data.building(&"locomotive"), Vector2i(3, 0), Facing.EAST)
	w.trains.set_running(t, true)
	_run(10.0)
	assert_eq(t.trail[0], Vector2i(10, 0))
	assert_eq(t.speed, 0.0)


func test_train_stops_behind_another_train():
	_line(Vector2i(0, 0), Vector2i(20, 0))
	var a := w.place_car(data.building(&"locomotive"), Vector2i(3, 0), Facing.EAST)
	w.place_car(data.building(&"locomotive"), Vector2i(12, 0), Facing.EAST)  # Stopped.
	w.trains.set_running(a, true)
	_run(10.0)
	assert_eq(a.trail[0], Vector2i(9, 0), "head right behind the other train's tail (10)")


func test_inserters_load_a_stopped_wagon():
	_line(Vector2i(0, 0), Vector2i(10, 0))
	var t := w.place_car(data.building(&"locomotive"), Vector2i(8, 0), Facing.EAST)
	w.place_car(data.building(&"cargo_wagon"), Vector2i(5, 0), Facing.EAST)
	var chest := w.buildings.place(data.building(&"chest"), Vector2i(4, 2), Facing.NORTH)
	chest.inventory.insert(data.item(&"corn"), 6)
	w.buildings.place(data.building(&"inserter"), Vector2i(4, 1), Facing.NORTH)  # Drops onto (4, 0).
	_run(8.0)
	assert_eq(t.cars[1].cargo.inventory.count(data.item(&"corn")), 6)
	assert_same(w.trains.storage_at(Vector2i(4, 0)), t.cars[1].cargo)


func test_trains_survive_save_and_load():
	_loop()
	var t := w.place_car(data.building(&"locomotive"), Vector2i(5, 0), Facing.EAST)
	w.place_car(data.building(&"cargo_wagon"), Vector2i(2, 0), Facing.EAST)
	t.cars[1].cargo.inventory.insert(data.item(&"starch"), 30)
	w.trains.set_running(t, true)
	_run(4.0)
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	assert_eq(w2.trains.trains.size(), 1)
	var t2 := w2.trains.trains[0]
	assert_eq(t2.trail, t.trail)
	assert_true(t2.running)
	assert_eq(t2.cars[1].cargo.inventory.count(data.item(&"starch")), 30)
	for i in 60:
		w2.step()
	assert_ne(t2.trail[0], t.trail[0], "keeps going")
