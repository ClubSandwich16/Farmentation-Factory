extends GutTest

var data: GameData
var wheat: ItemDef
var log_item: ItemDef


func before_all() -> void:
	data = GameData.load_default()
	wheat = data.item(&"wheat")
	log_item = data.item(&"log")  # Stack size 20.


func test_inventory_fills_stacks_then_new_slots():
	var inv := Inventory.new(3)
	assert_eq(inv.insert(log_item, 25), 25)
	assert_eq(inv.counts, PackedInt32Array([20, 5, 0]))
	assert_eq(inv.insert(log_item, 10), 10)
	assert_eq(inv.counts, PackedInt32Array([20, 15, 0]))
	assert_eq(inv.count(log_item), 35)
	assert_eq(inv.used_slots(), 2)


func test_inventory_stops_when_full():
	var inv := Inventory.new(2)
	assert_eq(inv.insert(log_item, 100), 40)
	assert_eq(inv.space_for(log_item), 0)
	assert_eq(inv.insert(wheat, 1), 0)


func test_inventory_remove_from_last_slots_first():
	var inv := Inventory.new(3)
	inv.insert(log_item, 30)
	inv.insert(wheat, 5)
	assert_eq(inv.remove(log_item, 12), 12)
	assert_eq(inv.counts, PackedInt32Array([18, 0, 5]))
	assert_null(inv.items[1])
	assert_eq(inv.remove(log_item, 100), 18)
	assert_eq(inv.first_item(), wheat)


func test_inventory_summary_groups_items():
	var inv := Inventory.new(4)
	inv.insert(log_item, 25)
	inv.insert(wheat, 3)
	assert_eq(inv.summary(), [[log_item, 25], [wheat, 3]])


func test_chest_has_an_inventory():
	var w := World.new(data)
	var c := w.buildings.place(data.building(&"chest"), Vector2i(0, 0), Facing.NORTH)
	assert_not_null(c.inventory)
	assert_eq(c.inventory.size(), 16)
	var belt := w.buildings.place(data.building(&"belt"), Vector2i(1, 0), Facing.NORTH)
	assert_null(belt.inventory)


func test_source_fills_a_belt_on_both_lanes():
	var w := World.new(data)
	var src := w.buildings.place(data.building(&"item_source"), Vector2i(0, 0), Facing.EAST)
	w.buildings.set_setting(src, &"flour")
	for x in range(1, 6):
		w.buildings.place(data.building(&"belt"), Vector2i(x, 0), Facing.EAST)
	for i in 1200:
		w.step()
	var line := w.belts.spot_at(Vector2i(1, 0)).line
	# A backed-up belt is full: 4 per lane per tile.
	assert_eq(line.lanes[BeltLine.LEFT].count(), 20)
	assert_eq(line.lanes[BeltLine.RIGHT].count(), 20)
	assert_eq(line.lanes[0].items[0], data.item(&"flour"))


func test_source_side_loads_a_crossing_belt():
	var w := World.new(data)
	w.buildings.place(data.building(&"item_source"), Vector2i(0, 1), Facing.NORTH)
	for x in range(-1, 3):
		w.buildings.place(data.building(&"belt"), Vector2i(x, 0), Facing.EAST)
	for i in 120:
		w.step()
	var line := w.belts.spot_at(Vector2i(0, 0)).line
	# From below an east belt = its right lane only.
	assert_gt(line.lanes[BeltLine.RIGHT].count(), 0)
	assert_eq(line.lanes[BeltLine.LEFT].count(), 0)


func test_source_does_not_push_into_a_belt_facing_it():
	var w := World.new(data)
	w.buildings.place(data.building(&"item_source"), Vector2i(0, 0), Facing.EAST)
	w.buildings.place(data.building(&"belt"), Vector2i(1, 0), Facing.WEST)
	for i in 60:
		w.step()
	assert_eq(w.belts.item_count(), 0)


func test_source_fills_a_chest():
	var w := World.new(data)
	w.buildings.place(data.building(&"item_source"), Vector2i(0, 0), Facing.SOUTH)
	var chest := w.buildings.place(data.building(&"chest"), Vector2i(0, 1), Facing.NORTH)
	for i in 30:
		w.step()
	assert_eq(chest.inventory.count(wheat), 30, "defaults to the first item")


func test_chest_contents_and_source_setting_survive_save_and_load():
	var w := World.new(data)
	var src := w.buildings.place(data.building(&"item_source"), Vector2i(0, 0), Facing.SOUTH)
	w.buildings.set_setting(src, &"brick")
	var chest := w.buildings.place(data.building(&"chest"), Vector2i(0, 1), Facing.NORTH)
	chest.inventory.insert(log_item, 33)
	var w2 := World.new(data)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	assert_eq(report.warnings.size(), 0)
	assert_eq(w2.buildings.building_at(Vector2i(0, 0)).setting, &"brick")
	var chest2 := w2.buildings.building_at(Vector2i(0, 1))
	assert_eq(chest2.inventory.count(log_item), 33)
	assert_eq(chest2.inventory.counts, chest.inventory.counts)


func test_format_2_save_migrates_to_3():
	var v2 := {
		"game": SaveGame.GAME_ID, "format": 2, "tick": 0, "next_uid": 2,
		"buildings": [{"uid": 1, "id": "chest", "x": 0, "y": 0, "facing": 0}],
		"belt_items": [],
	}
	var w := World.new(data)
	var report := SaveGame.load_into(w, v2)
	assert_true(report.ok, report.error)
	assert_eq(w.buildings.building_at(Vector2i(0, 0)).inventory.total(), 0)
