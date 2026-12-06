extends GutTest
## M11 oilseeds: canola and sunflowers as crops, prepress then solvent
## extraction, and corn germ through the same line.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func _tank(at: Vector2i, fid: StringName = &"", amount := 0.0) -> void:
	w.buildings.place(data.building(&"tank"), at, Facing.NORTH)
	if fid != &"":
		var net := w.fluids.network_at(at)
		net.budget = 1e9
		net.add(data.fluid(fid), amount)


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


func _machine(id: StringName, recipe: StringName) -> PlacedBuilding:
	var m := w.buildings.place(data.building(id), Vector2i(0, 0), Facing.EAST)
	w.machines.set_recipe(m, data.recipe(recipe))
	return m


func test_canola_and_sunflowers_are_crops_with_their_own_seed():
	for pair in [[&"canola", &"canola_seed"], [&"sunflower", &"sunflower_seed"]]:
		var crop := _crop(pair[0])
		assert_not_null(crop, "%s is a crop" % pair[0])
		assert_eq(crop.item, data.item(pair[1]))
		assert_eq(crop.stage_colors.size(), CropSystem.STAGES)
	assert_lt(_crop(&"sunflower").ideal_moisture.x, _crop(&"canola").ideal_moisture.x, "sunflowers take drier ground")
	assert_gt(_crop(&"canola").season_growth[0], _crop(&"canola").season_growth[1], "canola is a cool-season crop")
	assert_gt(_crop(&"sunflower").season_growth[1], _crop(&"sunflower").season_growth[0], "sunflowers like summer")
	assert_eq(data.problems(), PackedStringArray())


func test_both_grow_and_harvest():
	for id in [&"canola", &"sunflower"]:
		var tile := Vector2i(3, 3) if id == &"canola" else Vector2i(6, 3)
		assert_true(w.till(tile))
		var crop := _crop(id)
		w.pockets.insert(crop.item, 1)
		assert_true(w.crops.plant(tile, crop, w.pockets), "planted %s" % id)
		for i in roundi(crop.growth_time * 4 * SimClock.TICK_RATE):
			w.step()
			if w.crops.is_ripe(tile):
				break
		assert_true(w.crops.is_ripe(tile), "%s ripened" % id)
		assert_gt(w.crops.harvest(tile, w.pockets), 0)


func test_the_oilseeds_research_gives_the_first_seeds():
	var fresh := World.new(data, 3)
	var r := data.research_def(&"oilseeds")
	assert_true(r.prerequisites.has(data.research_def(&"crushing")))
	assert_true(r.unlocks_recipes.has(data.recipe(&"prepress_canola")))
	assert_true(r.unlocks_recipes.has(data.recipe(&"prepress_germ_flakes")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"prepress_canola")), "locked until researched")
	assert_eq(fresh.pockets.count(data.item(&"canola_seed")), 0)
	for p: ResearchDef in [data.research_def(&"crushing")] + data.research_def(&"crushing").prerequisites:
		fresh.research.done[p.id] = true
	for p: ResearchDef in data.research_def(&"refining").prerequisites + data.research_def(&"oil_refining").prerequisites:
		fresh.research.done[p.id] = true
	fresh.economy.points = 10_000
	assert_true(fresh.research.buy(r, fresh.economy), "bought with points")
	assert_eq(fresh.pockets.count(data.item(&"canola_seed")), 20)
	assert_eq(fresh.pockets.count(data.item(&"sunflower_seed")), 20)
	assert_true(fresh.research.is_recipe_unlocked(data.recipe(&"prepress_canola")))


func test_canola_is_flaked_then_prepressed_into_oil_and_cake():
	var fl := _machine(&"conditioner_flaker", &"flake_canola")
	_tank(Vector2i(-2, 0), &"steam", 100.0)
	fl.machine.input.insert(data.item(&"canola_seed"), 10)
	_run(data.recipe(&"flake_canola").time + 0.5)
	assert_eq(fl.machine.output.count(data.item(&"canola_flakes")), 10)
	w = World.new(data, 7)
	w.research.unlock_everything()
	var pr := _machine(&"screw_press", &"prepress_canola")
	_tank(Vector2i(2, 0))
	pr.machine.input.insert(data.item(&"canola_flakes"), 10)
	_run(data.recipe(&"prepress_canola").time + 0.5)
	assert_eq(pr.machine.output.count(data.item(&"canola_cake")), 6)
	var oil := w.fluids.network_at(Vector2i(2, 0))
	assert_eq(oil.fluid, data.fluid(&"canola_oil"))
	assert_almost_eq(oil.amount, 24.0, 0.01)


func test_press_cake_is_extracted_with_hexane():
	_tank(Vector2i(-2, 0), &"hexane", 100.0)
	var ex := _machine(&"solvent_extractor", &"extract_sunflower_cake")
	_tank(Vector2i(3, 0))
	ex.machine.input.insert(data.item(&"sunflower_cake"), 7)
	_run(data.recipe(&"extract_sunflower_cake").time + 0.5)
	assert_eq(ex.machine.output.count(data.item(&"sunflower_marc")), 7)
	assert_eq(w.fluids.network_at(Vector2i(3, 0)).fluid, data.fluid(&"sunflower_miscella"))


func test_each_miscella_strips_back_to_its_own_crude_oil():
	for pair in [[&"strip_canola_miscella", &"canola_oil"], [&"strip_sunflower_miscella", &"sunflower_oil"], [&"strip_germ_miscella", &"corn_oil"]]:
		w = World.new(data, 7)
		w.research.unlock_everything()
		var r := data.recipe(pair[0])
		_tank(Vector2i(-2, 0), r.fluid_in().fluid.id, 80.0)
		_machine(&"miscella_stripper", pair[0])
		_tank(Vector2i(0, 2), &"steam", 100.0)  # right side
		_tank(Vector2i(0, -2))  # left side: hexane back
		_tank(Vector2i(2, 0))  # front: oil
		_run(r.time + 0.5)
		assert_eq(w.fluids.network_at(Vector2i(2, 0)).fluid, data.fluid(pair[1]), "%s gives %s" % [pair[0], pair[1]])
		assert_eq(w.fluids.network_at(Vector2i(0, -2)).fluid, data.fluid(&"hexane"))


func test_every_extraction_loses_a_little_hexane():
	for c in [&"canola", &"sunflower", &"germ"]:
		var ex := data.recipe(StringName("extract_%s_cake" % c))
		var used := ex.fluid_in().amount
		var back := data.recipe(StringName("strip_%s_miscella" % c)).fluid_side_out().amount \
			+ data.recipe(StringName("desolventize_%s" % c)).fluid_out().amount
		assert_lt(back, used, "%s: a small loss" % c)
		assert_gt(back, used * 0.9, "%s: but most comes back" % c)


func test_prepress_then_solvent_gets_more_germ_oil_than_pressing_alone():
	var full := data.recipe(&"press_germ_flakes").fluid_out().amount
	var prepress := data.recipe(&"prepress_germ_flakes").fluid_out().amount \
		+ data.recipe(&"strip_germ_miscella").fluid_out().amount
	assert_eq(data.recipe(&"press_germ_flakes").inputs[0].amount, data.recipe(&"prepress_germ_flakes").inputs[0].amount, "same flakes")
	assert_gt(prepress, full)


func test_canola_and_sunflower_oil_join_the_shared_refinery():
	for f in [&"canola_oil", &"sunflower_oil"]:
		var r := data.recipe(StringName("degum_" + f))
		assert_not_null(r)
		assert_eq(r.fluid_in().fluid, data.fluid(f))
		assert_eq(r.fluid_out().fluid, data.fluid(&"degummed_oil"))
		assert_gt(data.fluid(f).value, 0.0, "crude oil sells at the Liquids buyer")


func test_a_seed_crushes_to_mostly_oil_by_value():
	# 10 seeds -> prepress oil + stripped oil, and meal.
	for c in [&"canola", &"sunflower"]:
		var oil := data.recipe(StringName("prepress_%s" % c)).fluid_out().amount \
			+ data.recipe(StringName("strip_%s_miscella" % c)).fluid_out().amount
		var meal := data.recipe(StringName("desolventize_%s" % c)).outputs[0].amount
		assert_gt(oil, data.recipe(&"strip_miscella").fluid_out().amount, "%s gives more oil than soybeans" % c)
		assert_lt(meal, data.recipe(&"desolventize").outputs[0].amount, "%s gives less meal than soybeans" % c)


func test_the_planner_can_go_back_to_canola():
	var p := ProductionPlanner.new(data)
	p.choose(&"degummed_oil", data.recipe(&"degum_canola_oil"))
	var steps := p.plan(&"rbd_oil", 60.0)
	assert_true(steps.any(func(s: ProductionPlanner.Step) -> bool: return s.id == &"canola_seed" and s.tiles > 0.0), "planned back to canola fields")


func _crop(id: StringName) -> CropDef:
	for c in data.crops:
		if c.id == id:
			return c
	return null
