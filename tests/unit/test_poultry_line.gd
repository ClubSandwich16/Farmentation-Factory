extends GutTest
## The poultry line (M12): a crate of broilers is stunned and bled, scalded and
## picked (feathers off), eviscerated (giblets and offal off), chilled in an
## immersion chiller and cut up into breasts, legs and wings, with the frames
## going on to chicken franks.

const RECIPES := [&"stun_broilers", &"scald_broilers", &"eviscerate_broilers", &"chill_broilers",
	&"cut_up_broilers", &"make_franks"]

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


func _count(b: PlacedBuilding, id: StringName) -> int:
	return b.machine.output.count(data.item(id))


## A water tank whose top-left tile is `at`, full and never running dry.
func _water(at: Vector2i) -> void:
	assert_not_null(w.buildings.place(data.building(&"tank"), at, Facing.NORTH), "tank placed")
	var net := w.fluids.network_at(at)
	net.budget = 1e9
	net.add(data.fluid(&"water"), 2000.0)


## Places `id` facing east at `at`, switched to `recipe` when given.
func _station(id: StringName, at: Vector2i, recipe: StringName = &"") -> PlacedBuilding:
	var b := w.buildings.place(data.building(id), at, Facing.EAST)
	assert_not_null(b, "%s placed" % id)
	if b and recipe != &"":
		w.machines.set_recipe(b, data.recipe(recipe))
	return b


func test_every_station_does_its_broiler_step():
	var stun := _station(&"stun_box", Vector2i(0, 0), &"stun_broilers")
	w.buildings.place(data.building(&"oil_buyer"), Vector2i(2, 0), Facing.NORTH)
	stun.machine.input.insert(data.item(&"broilers"), 1)
	_run(data.recipe(&"stun_broilers").time + 1.0)
	assert_eq(_count(stun, &"bled_broilers"), 1)
	assert_eq(stun.machine.fluid_out, 0.0, "the blood went into the buyer")

	_water(Vector2i(8, 0))
	var scald := _station(&"scalder_dehairer", Vector2i(10, 0), &"scald_broilers")
	scald.machine.input.insert(data.item(&"bled_broilers"), 1)
	_run(data.recipe(&"scald_broilers").time + 1.0)
	assert_eq(_count(scald, &"picked_broilers"), 1, "scalded and picked")
	assert_eq(_count(scald, &"feathers"), 2)

	var evis := _station(&"eviscerator", Vector2i(20, 0), &"eviscerate_broilers")
	evis.machine.input.insert(data.item(&"picked_broilers"), 1)
	_run(data.recipe(&"eviscerate_broilers").time + 1.0)
	assert_eq(_count(evis, &"broiler_carcasses"), 1)
	assert_eq(_count(evis, &"giblets"), 1)
	assert_eq(_count(evis, &"offal"), 1)

	_water(Vector2i(24, 0))
	var chill := _station(&"immersion_chiller", Vector2i(26, 0))
	chill.machine.input.insert(data.item(&"broiler_carcasses"), 1)
	_run(data.recipe(&"chill_broilers").time + 1.0)
	assert_eq(_count(chill, &"chilled_broilers"), 1, "chilled in ice water")

	var fab := _station(&"fabrication_room", Vector2i(32, 0), &"cut_up_broilers")
	fab.machine.input.insert(data.item(&"chilled_broilers"), 1)
	_run(data.recipe(&"cut_up_broilers").time + 1.0)
	assert_eq(_count(fab, &"chicken_breast"), 2)
	assert_eq(_count(fab, &"chicken_legs"), 2)
	assert_eq(_count(fab, &"chicken_wings"), 2)
	assert_eq(_count(fab, &"chicken_frames"), 1)


func test_the_immersion_chiller_waits_for_water():
	var chill := _station(&"immersion_chiller", Vector2i(0, 0))
	assert_eq(w.machines.recipe_for(chill), data.recipe(&"chill_broilers"))
	chill.machine.input.insert(data.item(&"broiler_carcasses"), 1)
	_run(15.0)
	assert_eq(_count(chill, &"chilled_broilers"), 0, "no water, no chilling")
	assert_string_contains(w.machines.idle_reason(chill), "Water")


func test_a_crate_goes_down_the_whole_line():
	# Stun box one row up so its blood buyer sits clear of the scalder's water tank.
	var stun := _station(&"stun_box", Vector2i(0, -1), &"stun_broilers")
	assert_not_null(w.buildings.place(data.building(&"oil_buyer"), Vector2i(2, -2), Facing.NORTH))
	for x in [2, 3, 4]:
		w.buildings.place(data.building(&"belt"), Vector2i(x, 0), Facing.EAST)
	w.buildings.place(data.building(&"chute"), Vector2i(5, 0), Facing.EAST)
	_water(Vector2i(4, 1))
	var scald := _station(&"scalder_dehairer", Vector2i(6, 0), &"scald_broilers")
	var line: Array[PlacedBuilding] = [stun, scald]
	var at := 9
	for n: Array in [[&"eviscerator", &"eviscerate_broilers"], [&"immersion_chiller", &""],
			[&"fabrication_room", &"cut_up_broilers"]]:
		w.buildings.place(data.building(&"belt"), Vector2i(at, 0), Facing.EAST)
		w.buildings.place(data.building(&"chute"), Vector2i(at + 1, 0), Facing.EAST)
		var b := _station(n[0], Vector2i(at + 2, 0), n[1])
		line.append(b)
		if n[0] == &"immersion_chiller":
			# Water for the chiller from a tank behind it, under its chute (its back edge faces west).
			_water(Vector2i(at, 1))
		at += 2 + b.size().x
	stun.machine.input.insert(data.item(&"broilers"), 1)
	_run(60.0)
	var fab := line[4]
	assert_eq(_count(fab, &"chicken_breast"), 2, "the crate came out as breasts")
	assert_eq(_count(fab, &"chicken_legs"), 2)
	assert_eq(_count(fab, &"chicken_wings"), 2)
	assert_eq(_count(fab, &"chicken_frames"), 1)
	assert_eq(_count(scald, &"feathers"), 2, "feathers stayed in the scalder (no belt at its back)")
	assert_eq(_count(line[2], &"giblets"), 1)


func test_franks_from_frames_and_casings():
	var kitchen := _station(&"sausage_kitchen", Vector2i(0, 0), &"make_franks")
	kitchen.machine.input.insert(data.item(&"chicken_frames"), 4)
	_run(data.recipe(&"make_franks").time + 1.0)
	assert_eq(_count(kitchen, &"chicken_franks"), 0, "no casings yet")
	kitchen.machine.input.insert(data.item(&"casings"), 1)
	_run(data.recipe(&"make_franks").time + 1.0)
	assert_eq(_count(kitchen, &"chicken_franks"), 4)


func test_existing_defaults_stay_first():
	# Broiler recipes come after the beef and hog ones, so fresh stations keep their old default.
	for pair in [[&"stun_box", &"stun_steer"], [&"scalder_dehairer", &"scald_dehair"],
			[&"eviscerator", &"eviscerate"], [&"fabrication_room", &"fabricate_beef"],
			[&"sausage_kitchen", &"make_sausage"]]:
		var options := data.recipes_for(data.building(pair[0]))
		assert_eq(options[0].id, pair[1], "%s keeps its default" % pair[0])
		assert_eq(options[-1].category, options[0].category)


func test_the_line_beats_the_packing_plant():
	var value := 0.0
	for id in [&"stun_broilers", &"scald_broilers", &"eviscerate_broilers", &"chill_broilers", &"cut_up_broilers"]:
		var r := data.recipe(id)
		for a in r.outputs:
			if not a.item.id in [&"bled_broilers", &"picked_broilers", &"broiler_carcasses", &"chilled_broilers"]:
				value += a.item.value * a.amount
		if r.fluid_out():
			value += r.fluid_out().fluid.value * r.fluid_out().amount
	var pack: ItemAmount = data.recipe(&"pack_broilers").outputs[0]
	assert_gt(value, float(pack.item.value * pack.amount) * 1.2, "the poultry line beats the packing plant")
	var franks := data.recipe(&"make_franks")
	var cost := 0.0
	for a in franks.inputs:
		cost += a.item.value * a.amount
	assert_gt(float(franks.outputs[0].item.value * franks.outputs[0].amount), cost * 1.3, "franks add value")


func test_poultry_line_research_and_the_meat_tab():
	var r := data.research_def(&"poultry_line")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"pork_line")), "after the pork line (it uses the scalder)")
	assert_true(r.unlocks_buildings.has(data.building(&"immersion_chiller")))
	assert_eq(data.building(&"immersion_chiller").category, &"meat")
	assert_true(data.building(&"immersion_chiller").fluid_ports, "ice water in by pipe")
	for id: StringName in RECIPES:
		assert_true(r.unlocks_recipes.has(data.recipe(id)), id)
	assert_eq(data.buildings_in(&"meat").size(), 10, "the Meat tab is full: keys 1–0")
	assert_eq(data.problems(), PackedStringArray())


func test_broiler_recipes_stay_locked_until_researched():
	var fresh := World.new(data, 7)
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"cut_up_broilers")))
	assert_false(fresh.research.is_building_unlocked(data.building(&"immersion_chiller")))
