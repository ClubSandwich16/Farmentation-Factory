extends GutTest

var data: GameData
var wheat: ItemDef


func before_all() -> void:
	data = GameData.load_default()
	wheat = data.item(&"wheat")


func _run(w: World, ticks: int) -> void:
	for i in ticks:
		w.step()


## A row of `n` fields east of x=1 at y=0, with soil good for wheat.
func _row(w: World, n: int) -> void:
	for x in range(1, n + 1):
		w.till(Vector2i(x, 0))
		w.fields.set_soil(Vector2i(x, 0), 0.5, 0.45)


func test_row_stops_at_the_first_non_field():
	var w := World.new(data)
	_row(w, 5)
	w.fields.untill(Vector2i(4, 0))
	var d := w.place(data.building(&"seed_drill"), Vector2i(0, 0), Facing.EAST)
	assert_eq(w.field_tools.row(d), [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)] as Array[Vector2i])


func test_seed_drill_plants_the_row_from_its_seeds():
	var w := World.new(data)
	_row(w, 6)
	var d := w.place(data.building(&"seed_drill"), Vector2i(0, 0), Facing.EAST)
	w.step()
	assert_eq(d.setting, &"wheat", "defaults to the first crop")
	assert_true(Storage.put(d, wheat))
	assert_false(Storage.put(d, data.item(&"corn")), "only its own seeds")
	d.inventory.insert(wheat, 10)
	_run(w, 60 * 8)
	for x in range(1, 7):
		assert_eq(w.crops.crop_at(Vector2i(x, 0)), data.crop(&"wheat"), "tile %d" % x)
	assert_eq(d.inventory.count(wheat), 11 - 6)
	assert_eq(d.phase, FieldToolSystem.IDLE, "cart came home")


func test_seed_drill_without_seeds_stays_home():
	var w := World.new(data)
	_row(w, 3)
	var d := w.place(data.building(&"seed_drill"), Vector2i(0, 0), Facing.EAST)
	_run(w, 120)
	assert_eq(d.phase, FieldToolSystem.IDLE)
	assert_eq(w.crops.crops.size(), 0)


func test_harvester_collects_ripe_crops_onto_a_belt():
	var w := World.new(data)
	_row(w, 5)
	for x in range(1, 6):
		w.crops.restore(Vector2i(x, 0), data.crop(&"wheat"), 1.0)
	var h := w.place(data.building(&"harvester"), Vector2i(0, 0), Facing.EAST)
	for y in range(-2, 3):
		w.place(data.building(&"belt"), Vector2i(-1, y), Facing.SOUTH)
	_run(w, 60 * 10)
	assert_eq(w.crops.crops.size(), 0, "whole row harvested")
	var expected := 5 * CropSystem.yield_for(data.crop(&"wheat"), 0.5, 0.45)
	# A side-loaded dead-end belt only fills its near lane; the rest waits in the hopper.
	assert_gt(w.belts.item_count(), 5, "harvest went onto the belt")
	assert_eq(w.belts.item_count() + h.inventory.total(), expected, "nothing lost")


func test_harvester_into_a_chest_and_skips_unripe():
	var w := World.new(data)
	_row(w, 3)
	w.crops.restore(Vector2i(1, 0), data.crop(&"wheat"), 1.0)
	w.crops.restore(Vector2i(2, 0), data.crop(&"wheat"), 0.3)
	w.place(data.building(&"harvester"), Vector2i(0, 0), Facing.EAST)
	var chest := w.place(data.building(&"chest"), Vector2i(-1, 0), Facing.NORTH)
	_run(w, 60 * 5)
	assert_gt(chest.inventory.count(wheat), 0)
	assert_not_null(w.crops.crop_at(Vector2i(2, 0)), "unripe crop left alone")


func test_cart_trip_survives_save_and_load():
	var w := World.new(data)
	_row(w, 8)
	var d := w.place(data.building(&"seed_drill"), Vector2i(0, 0), Facing.EAST)
	d.inventory.insert(wheat, 8)
	_run(w, 100)
	assert_eq(d.phase, FieldToolSystem.OUT)
	var w2 := World.new(data)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	var d2 := w2.buildings.building_at(Vector2i(0, 0))
	assert_eq(d2.phase, d.phase)
	assert_eq(d2.progress, d.progress)
	_run(w, 600)
	_run(w2, 600)
	assert_eq(w2.crops.crops.size(), w.crops.crops.size())
