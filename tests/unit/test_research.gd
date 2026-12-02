extends GutTest
## Research: locked buildings and recipes, labs working through costs,
## prerequisites and saving.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	# Some research waits for contracts (see test_contracts); open it all here.
	for c in data.contracts:
		w.contracts.finished[c.id] = true


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


func test_new_systems_start_locked_and_basics_do_not():
	var rs := w.research
	assert_true(rs.is_building_unlocked(data.building(&"belt")))
	assert_true(rs.is_building_unlocked(data.building(&"lab")))
	assert_true(rs.is_building_unlocked(data.building(&"grinder")))
	assert_false(rs.is_building_unlocked(data.building(&"pipe")))
	assert_false(rs.is_building_unlocked(data.building(&"locomotive")))
	assert_false(rs.is_recipe_unlocked(data.recipe(&"steep_corn")))
	assert_true(rs.is_recipe_unlocked(data.recipe(&"bake_bread")))
	assert_null(w.place(data.building(&"pipe"), Vector2i(3, 3), Facing.NORTH), "can't build it yet")


func test_every_new_building_is_unlocked_by_some_research():
	for id in [&"pipe", &"pump", &"water_pump", &"tank", &"sprinkler", &"road", &"truck_stop", &"steep_tank",
			&"wet_grinder", &"centrifuge", &"dryer", &"oil_press", &"feed_mixer", &"rail", &"locomotive",
			&"cargo_wagon", &"train_station", &"rail_signal", &"chain_signal"]:
		assert_not_null(w.research.gate_of_building(data.building(id)), String(id))


func test_prerequisites():
	var rs := w.research
	var wet := data.research_def(&"wet_milling")
	assert_false(rs.is_available(wet), "needs pipes first")
	assert_false(rs.set_current(wet))
	rs.done[&"pipes"] = true
	assert_true(rs.is_available(wet))


func test_a_lab_researches_from_what_it_is_fed():
	var rs := w.research
	var pipes := data.research_def(&"pipes")
	assert_true(rs.set_current(pipes))
	var lab := w.buildings.place(data.building(&"lab"), Vector2i(0, 0), Facing.NORTH)
	w.step()
	# It only takes what the research needs.
	assert_false(Storage.accepts(lab, data.item(&"corn")))
	assert_true(Storage.accepts(lab, data.item(&"plank")))
	for a in pipes.cost:
		lab.inventory.insert(a.item, mini(a.amount, ResearchSystem.LAB_BUFFER))
	_run(3.0)
	assert_gt(rs.progress(pipes), 0.0)
	assert_lt(rs.progress(pipes), 1.0)
	# Feed the rest and let it finish.
	for i in 10:
		for a in pipes.cost:
			var want: int = lab.wanted.get(a.item.id, 0) - lab.inventory.count(a.item)
			if want > 0:
				lab.inventory.insert(a.item, want)
		_run(pipes.time / 8.0)
	watch_signals(rs)
	_run(pipes.time)
	assert_true(rs.done.has(&"pipes"))
	assert_null(rs.current)
	assert_not_null(w.place(data.building(&"pipe"), Vector2i(5, 5), Facing.NORTH), "unlocked")


func test_two_labs_are_faster_than_one():
	var times := []
	for labs in [1, 2]:
		var world := World.new(data, 42)
		world.contracts.finished[&"pig_feed"] = true  # Roads wait for that contract.
		var r := data.research_def(&"roads")
		world.research.set_current(r)
		var placed := []
		for k in labs:
			placed.append(world.buildings.place(data.building(&"lab"), Vector2i(k * 3, 0), Facing.NORTH))
		var ticks := 0
		while not world.research.done.has(r.id) and ticks < 60 * 200:
			for lab: PlacedBuilding in placed:
				for a in r.cost:
					var want: int = lab.wanted.get(a.item.id, 0) - lab.inventory.count(a.item)
					if want > 0:
						lab.inventory.insert(a.item, want)
			world.step()
			ticks += 1
		times.append(ticks)
	assert_lt(times[1], times[0] * 0.7)


func test_inserters_cannot_take_from_labs():
	var lab := w.buildings.place(data.building(&"lab"), Vector2i(0, 0), Facing.NORTH)
	lab.inventory.insert(data.item(&"plank"), 5)
	assert_null(Storage.next_out(lab))


func test_research_survives_save_and_load():
	var rs := w.research
	rs.done[&"pipes"] = true
	rs.set_current(data.research_def(&"wet_milling"))
	rs.used[&"wet_milling"] = {&"brick": 7}
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	assert_true(w2.research.done.has(&"pipes"))
	assert_eq(w2.research.current, data.research_def(&"wet_milling"))
	assert_eq(w2.research.remaining(data.research_def(&"wet_milling"), data.item(&"brick")), 13)


func test_older_saves_have_everything_researched():
	var d := SaveGame.to_dict(w)
	d["format"] = 17
	d.erase("research")
	var w2 := World.new(data, 1)
	assert_true(SaveGame.load_into(w2, d).ok)
	for r in data.research:
		assert_true(w2.research.done.has(r.id))
