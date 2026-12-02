extends GutTest
## Shaft power: hand mills need cranking or a water wheel.

var w: World
var shore := Vector2i.ZERO   # A land tile with water to its west.
var wheat: ItemDef


func before_each() -> void:
	w = World.new(null, 7)
	wheat = w.data.item(&"wheat")
	shore = _find_shore()


## A buildable land tile whose west neighbour is water, with 8 free land tiles east of it.
func _find_shore() -> Vector2i:
	for r in range(5, 400):
		for y in range(-r, r + 1):
			for x in [-r, r]:
				var t := Vector2i(x, y)
				if w.terrain.ground_at(t + Vector2i.LEFT) == Terrain.Ground.WATER and _clear_row(t, 8):
					return t
	return Vector2i(1 << 20, 0)


func _clear_row(t: Vector2i, n: int) -> bool:
	for k in n:
		for dy in 2:
			if not w.terrain.can_build(t + Vector2i(k, dy)):
				return false
	return true


func _mill(at: Vector2i) -> PlacedBuilding:
	var m := w.place(w.data.building(&"hand_mill"), at, Facing.NORTH)
	assert_not_null(m, "mill placed")
	w.step()
	m.machine.input.insert(wheat, 8)
	return m


func _run(ticks: int) -> void:
	for i in ticks:
		w.step()


func test_hand_mill_does_nothing_on_its_own():
	var m := _mill(Vector2i(3, 3))
	_run(SimClock.TICK_RATE * 20)
	assert_eq(m.machine.output.count(w.data.item(&"flour")), 0)
	assert_eq(w.power.factor(m), 0.0)


func test_cranking_turns_it():
	var m := _mill(Vector2i(3, 3))
	for i in SimClock.TICK_RATE * 20:
		w.power.crank(m)
		w.step()
	assert_gt(m.machine.output.count(w.data.item(&"flour")), 0, "flour made while cranked")
	_run(3)
	assert_false(w.power.is_cranked(m), "stops when you let go")


func test_water_wheel_and_shafts_run_it():
	assert_lt(shore.x, 1 << 19, "found a shore")
	var wheel_def := w.data.building(&"water_wheel")
	assert_false(w.can_place(wheel_def, shore + Vector2i(3, 0), Facing.EAST) and w.terrain.ground_at(shore + Vector2i(2, 0)) != Terrain.Ground.WATER, "needs water behind it")
	var wheel := w.place(wheel_def, shore, Facing.EAST)
	assert_not_null(wheel)
	w.place(w.data.building(&"drive_shaft"), shore + Vector2i(1, 0), Facing.NORTH)
	w.place(w.data.building(&"drive_shaft"), shore + Vector2i(2, 0), Facing.NORTH)
	var m := _mill(shore + Vector2i(3, 0))
	_run(SimClock.TICK_RATE * 20)
	assert_true(w.power.wheel_turns(wheel))
	assert_eq(w.power.factor(m), 1.0, "one wheel runs a hand mill at full speed")
	assert_gt(m.machine.output.count(w.data.item(&"flour")), 0)


func test_too_many_machines_slow_down():
	var wheel := w.place(w.data.building(&"water_wheel"), shore, Facing.EAST)
	assert_not_null(wheel)
	w.place(w.data.building(&"drive_shaft"), shore + Vector2i(1, 0), Facing.NORTH)
	var mills: Array[PlacedBuilding] = []
	for k in 3:
		mills.append(_mill(shore + Vector2i(2 + k * 2, 0)))
	# Mills side by side don't pass power on: only the first is joined.
	_run(10)
	assert_eq(w.power.factor(mills[1]), 0.0, "machines don't drive each other")
	# Join all three along a shaft line underneath.
	for k in 6:
		w.place(w.data.building(&"drive_shaft"), shore + Vector2i(2 + k, 2), Facing.NORTH)
	w.place(w.data.building(&"drive_shaft"), shore + Vector2i(1, 1), Facing.NORTH)
	w.place(w.data.building(&"drive_shaft"), shore + Vector2i(1, 2), Facing.NORTH)
	_run(10)
	var net := w.power.network_of(mills[2])
	assert_not_null(net)
	assert_eq(net, w.power.network_of(wheel))
	assert_almost_eq(w.power.factor(mills[0]), 2.0 / 3.0, 0.01, "3 mills want 3, the wheel gives 2")
