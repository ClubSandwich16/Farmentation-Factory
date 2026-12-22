extends GutTest

var data: GameData
var wheat_crop: CropDef
var corn_crop: CropDef
var wheat: ItemDef


func before_all() -> void:
	data = GameData.load_default()
	wheat_crop = data.crop(&"wheat")
	corn_crop = data.crop(&"corn")
	wheat = data.item(&"wheat")


func _field(w: World, tile: Vector2i, fertility := 0.5, moisture := 0.5) -> void:
	w.till(tile)
	w.fields.set_soil(tile, fertility, moisture)


func _grow(w: World, seconds: float) -> void:
	for i in ceili(seconds * SimClock.TICK_RATE):
		w.step()


func test_player_starts_with_seeds():
	var w := World.new(data)
	assert_eq(w.pockets.count(wheat), 12)
	assert_eq(w.pockets.count(data.item(&"corn")), 8)


func test_planting_needs_an_empty_field_and_a_seed():
	var w := World.new(data)
	var pockets := Inventory.new(4)
	assert_false(w.crops.plant(Vector2i(0, 0), wheat_crop, w.pockets), "not a field")
	_field(w, Vector2i(0, 0))
	assert_false(w.crops.plant(Vector2i(0, 0), wheat_crop, pockets), "no seeds")
	assert_true(w.crops.plant(Vector2i(0, 0), wheat_crop, w.pockets))
	assert_eq(w.pockets.count(wheat), 11, "one seed used")
	assert_false(w.crops.plant(Vector2i(0, 0), corn_crop, w.pockets), "already planted")


func test_crop_grows_through_stages_to_ripe_in_its_growth_time():
	var w := World.new(data)
	_field(w, Vector2i(0, 0), 0.5, 0.5)  # Ideal moisture for wheat.
	w.crops.plant(Vector2i(0, 0), wheat_crop, w.pockets)
	var stages := {}
	for s in 12:
		_grow(w, wheat_crop.growth_time / 12.0)
		stages[CropSystem.stage_of(w.crops.growth_at(Vector2i(0, 0)))] = true
	assert_true(w.crops.is_ripe(Vector2i(0, 0)))
	assert_eq(stages.size(), CropSystem.STAGES, "passed through every stage: %s" % str(stages.keys()))


func test_dry_soil_grows_slower():
	assert_eq(CropSystem.speed_for(wheat_crop, 0.45), 1.0)
	assert_lt(CropSystem.speed_for(wheat_crop, 0.05), 0.6)
	assert_lt(CropSystem.speed_for(wheat_crop, 0.95), 0.6)
	var w := World.new(data)
	_field(w, Vector2i(0, 0), 0.5, 0.05)
	w.fields.set_soil(Vector2i(0, 0), 0.5, 0.05)
	w.crops.plant(Vector2i(0, 0), wheat_crop, w.pockets)
	# Hold the soil dry while it grows (moisture otherwise drifts to natural).
	for i in 60:
		_grow(w, wheat_crop.growth_time / 60.0)
		w.fields.set_soil(Vector2i(0, 0), 0.5, 0.05)
	assert_false(w.crops.is_ripe(Vector2i(0, 0)))


func test_yield_rises_with_fertility():
	var poor := CropSystem.yield_for(wheat_crop, 0.1, 0.5)
	var rich := CropSystem.yield_for(wheat_crop, 0.9, 0.5)
	assert_gt(rich, poor)
	assert_eq(CropSystem.yield_for(wheat_crop, 0.5, 0.5), wheat_crop.base_yield)
	assert_gte(CropSystem.yield_for(wheat_crop, 0.0, 0.0), 1)


func test_harvest_gives_items_and_uses_fertility():
	var w := World.new(data)
	_field(w, Vector2i(0, 0), 0.5, 0.5)
	w.crops.plant(Vector2i(0, 0), wheat_crop, w.pockets)
	assert_eq(w.crops.harvest(Vector2i(0, 0), w.pockets), 0, "not ripe yet")
	_grow(w, wheat_crop.growth_time + 1.0)
	var before := w.pockets.count(wheat)
	var moisture := w.fields.moisture(Vector2i(0, 0))
	var n := w.crops.harvest(Vector2i(0, 0), w.pockets)
	assert_eq(n, CropSystem.yield_for(wheat_crop, 0.5, moisture))
	assert_eq(w.pockets.count(wheat), before + n)
	assert_null(w.crops.crop_at(Vector2i(0, 0)), "field is empty again")
	assert_almost_eq(w.fields.fertility(Vector2i(0, 0)), 0.5 - wheat_crop.fertility_use, 0.0001)


func test_harvest_waits_if_pockets_are_full():
	var w := World.new(data)
	_field(w, Vector2i(0, 0))
	w.crops.plant(Vector2i(0, 0), wheat_crop, w.pockets)
	_grow(w, wheat_crop.growth_time + 1.0)
	var full := Inventory.new(1)
	full.insert(data.item(&"stone"), 50)
	assert_eq(w.crops.harvest(Vector2i(0, 0), full), 0)
	assert_true(w.crops.is_ripe(Vector2i(0, 0)), "still there to harvest later")


func test_untilling_removes_the_crop():
	var w := World.new(data)
	_field(w, Vector2i(0, 0))
	w.crops.plant(Vector2i(0, 0), corn_crop, w.pockets)
	w.fields.untill(Vector2i(0, 0))
	assert_null(w.crops.crop_at(Vector2i(0, 0)))


func test_crops_and_pockets_survive_save_and_load():
	var w := World.new(data)
	_field(w, Vector2i(1, 1))
	_field(w, Vector2i(2, 1))
	w.crops.plant(Vector2i(1, 1), wheat_crop, w.pockets)
	w.crops.plant(Vector2i(2, 1), corn_crop, w.pockets)
	_grow(w, 20.0)
	var w2 := World.new(data)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	assert_eq(w2.crops.crop_at(Vector2i(2, 1)), corn_crop)
	assert_almost_eq(w2.crops.growth_at(Vector2i(1, 1)), w.crops.growth_at(Vector2i(1, 1)), 0.0002)
	assert_eq(w2.pockets.count(wheat), w.pockets.count(wheat))


func test_format_5_save_gets_starting_seeds():
	var v5 := {"game": SaveGame.GAME_ID, "format": 5, "tick": 0, "next_uid": 1, "buildings": [], "belt_items": [], "fields": []}
	var w := World.new(data)
	w.pockets.clear()
	var report := SaveGame.load_into(w, v5)
	assert_true(report.ok, report.error)
	assert_eq(w.pockets.count(wheat), 12)


func test_crop_data_is_valid():
	assert_eq(data.problems().size(), 0, "\n".join(data.problems()))
	assert_eq(data.crops.size(), 7, "wheat, corn, soybeans, canola, sunflowers, sugar beets and potatoes")
