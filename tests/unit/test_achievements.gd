extends GutTest
## Achievements: data, unlocking from world stats, and keeping unlocks.

const PATH := "user://test_achievements.cfg"

var w: World
var got: Array[StringName] = []


func before_each() -> void:
	w = World.new(null, 1)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	got.clear()
	w.achievements.earned.connect(_on_earned)


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _on_earned(a: AchievementDef) -> void:
	got.append(a.id)


func test_data_is_sound():
	var ids := {}
	var goals := [&"fields", &"crops", &"item", &"harvested", &"building", &"contracts", &"research", &"planes", &"ships"]
	assert_gt(w.achievements.all.size(), 8)
	for a in w.achievements.all:
		assert_false(ids.has(a.id), "unique id %s" % a.id)
		ids[a.id] = true
		assert_has(goals, a.goal, "%s has a known goal" % a.id)
		assert_gt(a.amount, 0)
		if a.goal == &"building":
			assert_not_null(w.data.building(a.target), "%s names a real building" % a.id)
	# "Every contract" / "every technology" must match the content.
	for a in w.achievements.all:
		if a.id == &"pillar_of_the_village":
			assert_eq(a.amount, w.data.contracts.size())
		if a.id == &"know_how":
			assert_eq(a.amount, w.data.research.size())


func test_unlocks_once_when_met():
	w.achievements.check(w)
	assert_false(got.has(&"green_thumb"))
	w.crops.harvested = 3
	w.achievements.check(w)
	w.achievements.check(w)
	assert_eq(got.count(&"green_thumb"), 1, "earned exactly once")
	assert_true(w.achievements.unlocked.has(&"green_thumb"))


func test_building_goal():
	var ins := w.data.building(&"inserter")
	for x in 9:
		assert_not_null(w.place(ins, Vector2i(x, 4), 0))
	w.achievements.check(w)
	assert_false(got.has(&"hands_off"))
	w.place(ins, Vector2i(9, 4), 0)
	w.achievements.check(w)
	assert_true(got.has(&"hands_off"), "10 inserters")


func test_unlocks_kept_on_this_computer():
	w.crops.harvested = 1
	w.achievements.check(w)
	AchievementStore.record(w.data.achievements.achievements[0], null, PATH)
	var w2 := World.new(null, 2)
	AchievementStore.load_into(w2.achievements, null, PATH)
	assert_true(w2.achievements.unlocked.has(w.data.achievements.achievements[0].id))
	assert_eq(w2.achievements.unlocked.size(), 1)


func test_harvest_count_is_saved():
	w.crops.harvested = 42
	var w2 := World.new(null, 1)
	assert_true(SaveGame.load_into(w2, SaveGame.to_dict(w)).ok)
	assert_eq(w2.crops.harvested, 42)


func test_steam_bridge_is_quiet_without_steam():
	var s := SteamBridge.new()
	add_child_autofree(s)
	assert_false(s.available)
	assert_false(s.is_unlocked(&"green_thumb"))
	s.unlock(&"green_thumb")  # no error, no effect


func test_planes_and_ships_count_once_built():
	var wd := World.new(GameData.load_default(), 42)
	wd.research.unlock_everything()
	wd.economy.money = 1_000_000
	assert_eq(WorldStats.measure(wd, &"planes"), 0)
	var def := wd.data.building(&"airstrip")
	var strip: PlacedBuilding = null
	for r in range(8, 60):
		if wd.can_place(def, Vector2i(r, 4), Facing.NORTH):
			strip = wd.place(def, Vector2i(r, 4), Facing.NORTH)
			break
	wd.step()
	assert_eq(WorldStats.measure(wd, &"planes"), 0, "still being built")
	var p := wd.air.building_at(strip)
	p.state = AirSystem.State.PARKED
	assert_eq(WorldStats.measure(wd, &"planes"), 1)
	assert_eq(WorldStats.measure(wd, &"ships"), 0)
