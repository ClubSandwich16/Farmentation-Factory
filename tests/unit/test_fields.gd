extends GutTest

var data: GameData


func before_all() -> void:
	data = GameData.load_default()


func test_natural_soil_is_deterministic_and_in_range():
	var land := Terrain.new(7)
	for t in [Vector2i(0, 0), Vector2i(-50, 31), Vector2i(1000, -999)]:
		var f := land.natural_fertility(t)
		var m := land.natural_moisture(t)
		assert_between(f, 0.2, 0.95)
		assert_between(m, 0.15, 0.85)
		assert_eq(f, Terrain.new(7).natural_fertility(t))


func test_natural_soil_varies_across_the_map():
	var land := Terrain.new(7)
	var lo := 1.0
	var hi := 0.0
	for x in range(0, 400, 7):
		var f := land.natural_fertility(Vector2i(x, x / 2))
		lo = minf(lo, f)
		hi = maxf(hi, f)
	assert_gt(hi - lo, 0.25, "there are richer and poorer patches")


func test_till_starts_from_natural_soil():
	var w := World.new(data)
	var t := Vector2i(3, -4)
	assert_true(w.till(t))
	assert_false(w.till(t), "already a field")
	assert_almost_eq(w.fields.fertility(t), w.terrain.natural_fertility(t), 0.0001)
	assert_almost_eq(w.fields.moisture(t), w.terrain.natural_moisture(t), 0.0001)


func test_cannot_till_under_a_building_or_build_on_a_field():
	var w := World.new(data)
	w.place(data.building(&"chest"), Vector2i(0, 0), Facing.NORTH)
	assert_false(w.till(Vector2i(0, 0)))
	w.till(Vector2i(2, 2))
	assert_false(w.can_place(data.building(&"hand_mill"), Vector2i(1, 1), Facing.NORTH), "2x2 overlaps the field")
	assert_null(w.place(data.building(&"belt"), Vector2i(2, 2), Facing.NORTH))
	assert_true(w.can_place(data.building(&"belt"), Vector2i(3, 3), Facing.NORTH))


func test_untill():
	var w := World.new(data)
	w.till(Vector2i(1, 1))
	assert_true(w.fields.untill(Vector2i(1, 1)))
	assert_false(w.fields.has(Vector2i(1, 1)))
	assert_false(w.fields.untill(Vector2i(1, 1)))


func test_moisture_drifts_back_to_natural():
	var w := World.new(data)
	var t := Vector2i(10, 10)
	w.till(t)
	w.fields.set_soil(t, 0.5, 1.0)  # Soaked.
	var natural := w.fields.target_moisture(t, Calendar.Season.SPRING)
	for i in FieldGrid.UPDATE_EVERY * 200:
		w.step()
	assert_lt(w.fields.moisture(t), 1.0)
	assert_almost_eq(w.fields.moisture(t), natural, (1.0 - natural) * 0.2)
	assert_almost_eq(w.fields.fertility(t), 0.5, 0.0001, "fertility holds without crops")


func test_soil_values_are_clamped():
	var w := World.new(data)
	w.till(Vector2i(0, 0))
	w.fields.set_soil(Vector2i(0, 0), 2.0, -1.0)
	assert_eq(w.fields.fertility(Vector2i(0, 0)), 1.0)
	assert_eq(w.fields.moisture(Vector2i(0, 0)), 0.0)


func test_fields_survive_save_and_load():
	var w := World.new(data)
	for x in 5:
		w.till(Vector2i(x, 7))
	w.fields.set_soil(Vector2i(2, 7), 0.31, 0.77)
	var w2 := World.new(data)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	assert_eq(w2.fields.fields.size(), 5)
	assert_almost_eq(w2.fields.fertility(Vector2i(2, 7)), 0.31, 0.0002)
	assert_almost_eq(w2.fields.moisture(Vector2i(2, 7)), 0.77, 0.0002)


func test_format_4_save_migrates():
	var v4 := {"game": SaveGame.GAME_ID, "format": 4, "tick": 0, "next_uid": 1, "buildings": [], "belt_items": []}
	var w := World.new(data)
	w.till(Vector2i(0, 0))
	var report := SaveGame.load_into(w, v4)
	assert_true(report.ok, report.error)
	assert_eq(w.fields.fields.size(), 0, "loading replaces fields too")
