extends GutTest

const TEST_PATH := "user://test_saves/save_test.json"

var data: GameData


func before_all() -> void:
	data = GameData.load_default()


func after_each() -> void:
	DirAccess.remove_absolute(TEST_PATH)


func _sample_world() -> World:
	var w := World.new(data)
	w.buildings.place(data.building(&"hand_mill"), Vector2i(0, 0), Facing.EAST)
	w.buildings.place(data.building(&"chest"), Vector2i(-3, 5), Facing.NORTH)
	var bench := w.buildings.place(data.building(&"workbench"), Vector2i(4, -2), Facing.WEST)
	w.buildings.remove_at(bench.origin)  # Leaves a gap in the uids.
	w.buildings.place(data.building(&"kiln"), Vector2i(10, 10), Facing.SOUTH)
	for i in 125:
		w.step()
	return w


func _snapshot(w: World) -> Array:
	var out := []
	var uids := w.buildings.buildings.keys()
	uids.sort()
	for uid in uids:
		var b: PlacedBuilding = w.buildings.buildings[uid]
		out.append([b.uid, b.def.id, b.origin, b.facing])
	return out


func test_round_trip_through_dict():
	var w := _sample_world()
	var w2 := World.new(data)
	var report := SaveGame.load_into(w2, SaveGame.to_dict(w))
	assert_true(report.ok, report.error)
	assert_eq(_snapshot(w2), _snapshot(w))
	assert_eq(w2.tick, 125)
	assert_eq(w2.buildings.building_at(Vector2i(0, 1)).def.id, &"hand_mill", "rotated footprint restored")


func test_round_trip_through_json_file():
	var w := _sample_world()
	assert_eq(SaveGame.save_file(w, TEST_PATH), OK)
	var w2 := World.new(data)
	var report := SaveGame.load_file(w2, TEST_PATH)
	assert_true(report.ok, report.error)
	assert_eq(_snapshot(w2), _snapshot(w))


func test_save_has_format_version():
	var d := SaveGame.to_dict(World.new(data))
	assert_eq(d["format"], SaveGame.FORMAT_VERSION)
	assert_eq(d["game"], SaveGame.GAME_ID)


func test_uids_keep_counting_after_load():
	var w := _sample_world()
	var w2 := World.new(data)
	SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	var fresh := w2.buildings.place(data.building(&"chest"), Vector2i(50, 50), Facing.NORTH)
	assert_eq(fresh.uid, w.buildings.next_uid(), "no uid is ever reused")


func test_load_replaces_existing_buildings():
	var w2 := World.new(data)
	w2.buildings.place(data.building(&"chest"), Vector2i(99, 99), Facing.NORTH)
	SaveGame.load_into(w2, SaveGame.to_dict(_sample_world()))
	assert_null(w2.buildings.building_at(Vector2i(99, 99)))


func test_newer_format_is_refused_and_world_untouched():
	var w2 := World.new(data)
	w2.buildings.place(data.building(&"chest"), Vector2i(1, 1), Facing.NORTH)
	var d := SaveGame.to_dict(_sample_world())
	d["format"] = SaveGame.FORMAT_VERSION + 1
	var report := SaveGame.load_into(w2, d)
	assert_false(report.ok)
	assert_string_contains(report.error, "newer version")
	assert_eq(w2.buildings.count(), 1)


func test_not_a_save_is_refused():
	var report := SaveGame.load_into(World.new(data), {"hello": 1})
	assert_false(report.ok)


func test_missing_format_is_refused():
	var report := SaveGame.load_into(World.new(data), {"game": SaveGame.GAME_ID})
	assert_false(report.ok)


func test_unknown_building_is_skipped_with_warning():
	var d := SaveGame.to_dict(_sample_world())
	d["buildings"].append({"uid": 77, "id": "time_machine", "x": 0, "y": 40, "facing": 0})
	var w2 := World.new(data)
	var report := SaveGame.load_into(w2, d)
	assert_true(report.ok)
	assert_eq(w2.buildings.count(), 3)
	assert_string_contains("\n".join(report.warnings), "time_machine")


func test_overlapping_entry_is_skipped():
	var d := SaveGame.to_dict(World.new(data))
	d["buildings"] = [
		{"uid": 1, "id": "chest", "x": 0, "y": 0, "facing": 0},
		{"uid": 2, "id": "chest", "x": 0, "y": 0, "facing": 0},
	]
	var w2 := World.new(data)
	var report := SaveGame.load_into(w2, d)
	assert_true(report.ok)
	assert_eq(w2.buildings.count(), 1)
	assert_eq(report.warnings.size(), 1)


func test_damaged_json_file_is_refused():
	DirAccess.make_dir_recursive_absolute(TEST_PATH.get_base_dir())
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	var report := SaveGame.load_file(World.new(data), TEST_PATH)
	assert_false(report.ok)
	assert_string_contains(report.error, "damaged")


func test_missing_file():
	var report := SaveGame.load_file(World.new(data), "user://test_saves/nope.json")
	assert_false(report.ok)


func test_belt_items_round_trip():
	var w := World.new(data)
	for x in 4:
		w.buildings.place(data.building(&"belt"), Vector2i(x, 0), Facing.EAST)
	w.belts.add_item(Vector2i(0, 0), BeltLine.LEFT, data.item(&"wheat"))
	w.belts.add_item(Vector2i(1, 0), BeltLine.RIGHT, data.item(&"flour"), 40)
	for i in 30:
		w.step()
	var w2 := World.new(data)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	assert_eq(report.warnings.size(), 0)
	assert_eq(str(w2.belts.all_items()), str(w.belts.all_items()))
	# And they keep moving identically afterwards.
	for i in 50:
		w.step()
		w2.step()
	assert_eq(str(w2.belts.all_items()), str(w.belts.all_items()))


func test_format_1_save_migrates():
	var v1 := {
		"game": SaveGame.GAME_ID,
		"format": 1,
		"tick": 10,
		"next_uid": 3,
		"buildings": [{"uid": 2, "id": "belt", "x": 0, "y": 0, "facing": 1}],
	}
	var w := World.new(data)
	var report := SaveGame.load_into(w, v1)
	assert_true(report.ok, report.error)
	assert_eq(report.loaded_from_version, 1)
	assert_eq(w.buildings.count(), 1)
	assert_eq(w.belts.item_count(), 0)
	assert_eq(SaveGame.to_dict(w)["format"], SaveGame.FORMAT_VERSION)


func test_unknown_belt_item_is_skipped_with_warning():
	var w := World.new(data)
	w.buildings.place(data.building(&"belt"), Vector2i(0, 0), Facing.EAST)
	var d := SaveGame.to_dict(w)
	d["belt_items"] = [{"x": 0, "y": 0, "lane": 0, "offset": 128, "item": "moon_rock"}]
	var w2 := World.new(data)
	var report := SaveGame.load_into(w2, d)
	assert_true(report.ok)
	assert_eq(report.warnings.size(), 1)
