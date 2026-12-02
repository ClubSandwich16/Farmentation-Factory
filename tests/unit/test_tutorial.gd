extends GutTest
## The new-player tutorial: data, step goals, skipping and saving.

var w: World


func before_each() -> void:
	w = World.new(null, 1)


func _run(ticks: int) -> void:
	for i in ticks:
		w.step()


func test_tutorial_data_is_sound():
	var t := w.data.tutorial
	assert_not_null(t)
	assert_gt(t.steps.size(), 8)
	var goals := [&"walk", &"fields", &"crops", &"item", &"harvest", &"building", &"contracts", &"end"]
	for s in t.steps:
		assert_has(goals, s.goal, "%s has a known goal" % s.id)
		assert_false(s.text.is_empty())
		if s.goal == &"item":
			assert_not_null(w.data.item(s.target), "%s names a real item" % s.id)
		if s.goal == &"building":
			assert_not_null(w.data.building(s.target), "%s names a real building" % s.id)
	assert_eq(t.steps[-1].goal, &"end", "ends on a card the player closes")


func test_starts_active_and_walking_advances():
	assert_true(w.tutorial.active)
	assert_eq(w.tutorial.current().goal, &"walk")
	_run(TutorialSystem.CHECK_EVERY)
	assert_eq(w.tutorial.index, 0, "standing still doesn't count")
	w.player.move_input = Vector2.RIGHT
	_run(120)  # 2 s at 5.5 tiles/s
	assert_eq(w.tutorial.index, 1, "walked far enough")


func test_tilling_goal_counts_fields():
	w.tutorial.restore(1, true)
	assert_eq(w.tutorial.current().goal, &"fields")
	var n := 0
	var x := 0
	while n < w.tutorial.current().amount and x < 200:
		if w.till(Vector2i(x, 3)):
			n += 1
		x += 1
	assert_eq(w.tutorial.progress(w), n)
	_run(TutorialSystem.CHECK_EVERY)
	assert_eq(w.tutorial.current().goal, &"crops", "moved on to planting")


func test_harvest_counts_from_step_start():
	var i := 0
	while w.tutorial.steps[i].goal != &"harvest":
		i += 1
	w.crops.harvested = 50
	w.tutorial.restore(i, true)
	assert_eq(w.tutorial.progress(w), 0, "earlier harvests don't count")
	w.crops.harvested = 57
	assert_eq(w.tutorial.progress(w), 7)


func test_end_card_waits_for_the_player():
	w.tutorial.restore(w.tutorial.steps.size() - 1, true)
	_run(TutorialSystem.CHECK_EVERY * 3)
	assert_true(w.tutorial.active)
	w.tutorial.advance()
	assert_false(w.tutorial.active)
	assert_null(w.tutorial.current())


func test_skip_and_restart():
	w.tutorial.skip()
	assert_false(w.tutorial.active)
	w.tutorial.restart()
	assert_true(w.tutorial.active)
	assert_eq(w.tutorial.index, 0)


func test_saved_and_migrated():
	w.tutorial.restore(4, true)
	var d := SaveGame.to_dict(w)
	var w2 := World.new(null, 1)
	assert_true(SaveGame.load_into(w2, d).ok)
	assert_eq(w2.tutorial.index, 4)
	assert_true(w2.tutorial.active)
	d["format"] = 19
	d.erase("tutorial")
	var w3 := World.new(null, 1)
	assert_true(SaveGame.load_into(w3, d).ok)
	assert_false(w3.tutorial.active, "older saves skip the tutorial")


func test_hand_feeding_a_machine():
	var mill := w.place(w.data.building(&"hand_mill"), Vector2i(10, 10), 0)
	_run(1)
	var wheat := w.data.item(&"wheat")
	var have := w.pockets.count(wheat)
	var moved := Storage.fill_from(mill, w.pockets)
	assert_gt(moved, 0)
	assert_eq(w.pockets.count(wheat), have - moved)
	assert_eq(mill.machine.input.count(wheat), moved)
	mill.machine.output.insert(w.data.item(&"flour"), 3)
	assert_eq(Storage.empty_into(mill, w.pockets), 3)
	assert_eq(w.pockets.count(w.data.item(&"flour")), 3)
