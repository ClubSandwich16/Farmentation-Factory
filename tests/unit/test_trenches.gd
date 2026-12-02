extends GutTest
## Irrigation trenches carry water from the shore to fields.

var w: World
var shore := Vector2i.ZERO


func before_each() -> void:
	w = World.new(null, 7)
	shore = _find_shore()


## A land tile with water to its west and 12x6 tiles of tillable land east of it.
func _find_shore() -> Vector2i:
	for r in range(5, 400):
		for y in range(-r, r + 1):
			for x in [-r, r]:
				var t := Vector2i(x, y)
				if w.terrain.ground_at(t + Vector2i.LEFT) == Terrain.Ground.WATER and _clear(t):
					return t
	return Vector2i(1 << 20, 0)


func _clear(t: Vector2i) -> bool:
	for x in 12:
		for y in 6:
			if not w.terrain.can_till(t + Vector2i(x, y)):
				return false
	return true


func _run(ticks: int) -> void:
	for i in ticks:
		w.step()


func test_trench_from_water_waters_fields():
	assert_lt(shore.x, 1 << 19, "found a shore")
	var trench := w.data.building(&"trench")
	for x in 6:
		assert_not_null(w.place(trench, shore + Vector2i(x, 0), 0))
	var near := shore + Vector2i(5, 2)
	var far := shore + Vector2i(10, 5)
	w.till(near)
	w.till(far)
	w.fields.set_soil(near, 0.5, 0.1)
	w.fields.set_soil(far, 0.5, 0.1)
	w.step()
	assert_true(w.trenches.is_wet(shore + Vector2i(5, 0)), "water ran along the trench")
	_run(TrenchSystem.WATER_EVERY * 40)
	assert_gt(w.fields.moisture(near), w.fields.moisture(far) + 0.1, "fields by the trench get wetter")


func test_trench_away_from_water_stays_dry():
	var trench := w.data.building(&"trench")
	w.place(trench, shore + Vector2i(3, 3), 0)
	w.step()
	assert_false(w.trenches.is_wet(shore + Vector2i(3, 3)))


func test_water_only_runs_so_far():
	var trench := w.data.building(&"trench")
	var tiles: Array[Vector2i] = []
	# A snake: east along row 0, back west along row 2, east again along row 4.
	for x in 12:
		tiles.append(Vector2i(x, 0))
	tiles.append(Vector2i(11, 1))
	for x in range(11, 0, -1):
		tiles.append(Vector2i(x, 2))
	tiles.append(Vector2i(1, 3))
	for x in range(1, 12):
		tiles.append(Vector2i(x, 4))
	for t in tiles:
		assert_not_null(w.place(trench, shore + t, 0))
	w.step()
	assert_eq(w.trenches.wet.get(shore + Vector2i(11, 1)), 12)
	assert_true(w.trenches.is_wet(shore + Vector2i(1, 3)), "24 steps along: still wet")
	assert_false(w.trenches.is_wet(shore + Vector2i(11, 4)), "beyond REACH the trench is dry")


func test_farmer_walks_over_trenches():
	w.place(w.data.building(&"trench"), shore + Vector2i(2, 2), 0)
	assert_false(w.blocks_walking(shore + Vector2i(2, 2)))
