extends GutTest
## The pork line (M12): a market hog is stunned and bled, scalded and dehaired,
## eviscerated (casings and offal off), chilled and cut into pork; then the
## smokehouse makes hams or bacon and the sausage kitchen makes sausage.

const NEW_BUILDINGS := [&"scalder_dehairer", &"smokehouse", &"sausage_kitchen"]
const RECIPES := [&"stun_hog", &"scald_dehair", &"eviscerate_hog", &"chill_hog", &"cut_hog",
	&"smoke_ham", &"smoke_bacon", &"make_sausage"]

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


func test_every_station_does_its_hog_step():
	# Stun box with a liquids buyer on its front edge for the blood.
	var stun := _station(&"stun_box", Vector2i(0, 0), &"stun_hog")
	w.buildings.place(data.building(&"oil_buyer"), Vector2i(2, 0), Facing.NORTH)
	stun.machine.input.insert(data.item(&"market_hog"), 1)
	_run(data.recipe(&"stun_hog").time + 1.0)
	assert_eq(_count(stun, &"bled_hog"), 1)
	assert_eq(stun.machine.fluid_out, 0.0, "the blood went into the buyer")

	_water(Vector2i(8, 0))
	var scald := _station(&"scalder_dehairer", Vector2i(10, 0))
	scald.machine.input.insert(data.item(&"bled_hog"), 1)
	_run(data.recipe(&"scald_dehair").time + 1.0)
	assert_eq(_count(scald, &"scalded_hog"), 1, "scalded and dehaired")
	assert_eq(_count(scald, &"hog_hair"), 2)

	var cases := [
		[&"eviscerator", &"eviscerate_hog", &"scalded_hog", {&"hog_carcass": 1, &"casings": 1, &"offal": 1}],
		[&"chill_cooler", &"chill_hog", &"hog_carcass", {&"chilled_hog": 1}],
		[&"fabrication_room", &"cut_hog", &"chilled_hog", {&"pork": 4, &"fat_trim": 1, &"bone": 1}],
	]
	var x := 20
	for c: Array in cases:
		var b := _station(c[0], Vector2i(x, 0), c[1])
		x += 5
		b.machine.input.insert(data.item(c[2]), 1)
		_run(data.recipe(c[1]).time + 1.0)
		var expected: Dictionary = c[3]
		for id: StringName in expected:
			assert_eq(_count(b, id), expected[id], "%s makes %s" % [c[1], id])


func test_the_scalder_waits_for_hot_water():
	var scald := _station(&"scalder_dehairer", Vector2i(0, 0))
	scald.machine.input.insert(data.item(&"bled_hog"), 1)
	_run(10.0)
	assert_eq(_count(scald, &"scalded_hog"), 0, "no water, no scalding")
	assert_string_contains(w.machines.idle_reason(scald), "Water")


func test_a_hog_goes_down_the_whole_line_to_pork():
	# Stun box one row up so its blood buyer sits clear of the scalder's water tank.
	var stun := _station(&"stun_box", Vector2i(0, -1), &"stun_hog")
	assert_not_null(w.buildings.place(data.building(&"oil_buyer"), Vector2i(2, -2), Facing.NORTH))
	for x in [2, 3, 4]:
		w.buildings.place(data.building(&"belt"), Vector2i(x, 0), Facing.EAST)
	w.buildings.place(data.building(&"chute"), Vector2i(5, 0), Facing.EAST)
	_water(Vector2i(4, 1))
	var scald := _station(&"scalder_dehairer", Vector2i(6, 0))
	var next := [[&"eviscerator", &"eviscerate_hog"], [&"chill_cooler", &"chill_hog"], [&"fabrication_room", &"cut_hog"]]
	var at := 9
	var line: Array[PlacedBuilding] = [stun, scald]
	for n: Array in next:
		w.buildings.place(data.building(&"belt"), Vector2i(at, 0), Facing.EAST)
		w.buildings.place(data.building(&"chute"), Vector2i(at + 1, 0), Facing.EAST)
		var b := _station(n[0], Vector2i(at + 2, 0), n[1])
		line.append(b)
		at += 2 + b.def.size.x
	stun.machine.input.insert(data.item(&"market_hog"), 1)
	_run(70.0)
	var fab := line[4]
	assert_eq(_count(fab, &"pork"), 4, "the hog came out as pork")
	assert_eq(_count(fab, &"fat_trim"), 1)
	assert_eq(_count(fab, &"bone"), 1)
	assert_eq(_count(scald, &"hog_hair"), 2, "the hair stayed in the scalder (no belt at its back)")
	assert_eq(_count(line[2], &"casings"), 1)
	assert_eq(_count(line[2], &"offal"), 1)


func test_the_smokehouse_makes_hams_or_bacon():
	var smoke := _station(&"smokehouse", Vector2i(0, 0))
	assert_eq(w.machines.recipe_for(smoke), data.recipe(&"smoke_ham"), "hams by default")
	smoke.machine.input.insert(data.item(&"pork"), 4)
	smoke.machine.input.insert(data.item(&"log"), 1)
	_run(data.recipe(&"smoke_ham").time + 1.0)
	assert_eq(_count(smoke, &"smoked_ham"), 3)
	var bacon := _station(&"smokehouse", Vector2i(4, 0), &"smoke_bacon")
	bacon.machine.input.insert(data.item(&"pork"), 3)
	bacon.machine.input.insert(data.item(&"log"), 1)
	_run(data.recipe(&"smoke_bacon").time + 1.0)
	assert_eq(_count(bacon, &"bacon"), 4)


func test_the_sausage_kitchen_uses_trim_and_casings():
	var kitchen := _station(&"sausage_kitchen", Vector2i(0, 0))
	kitchen.machine.input.insert(data.item(&"pork"), 2)
	kitchen.machine.input.insert(data.item(&"fat_trim"), 1)
	_run(data.recipe(&"make_sausage").time + 1.0)
	assert_eq(_count(kitchen, &"sausage"), 0, "no casings yet")
	assert_string_contains(w.machines.idle_reason(kitchen), "Casings")
	kitchen.machine.input.insert(data.item(&"casings"), 1)
	_run(data.recipe(&"make_sausage").time + 1.0)
	assert_eq(_count(kitchen, &"sausage"), 5)


func test_beef_stays_the_default_on_shared_stations():
	# The hog recipes come after the beef ones, so a fresh station still does beef.
	for pair in [[&"stun_box", &"stun_steer"], [&"eviscerator", &"eviscerate"],
			[&"chill_cooler", &"chill_sides"], [&"fabrication_room", &"fabricate_beef"]]:
		var options := data.recipes_for(data.building(pair[0]))
		assert_eq(options[0].id, pair[1], "%s starts on beef" % pair[0])
		assert_gte(options.size(), 2, "%s has a beef and a hog recipe" % pair[0])
		assert_eq(options[1].id.ends_with("hog"), true, "%s: hog recipe second" % pair[0])


func test_the_line_and_further_processing_pay():
	var line_value := 0.0
	for id in [&"stun_hog", &"scald_dehair", &"eviscerate_hog", &"chill_hog", &"cut_hog"]:
		var r := data.recipe(id)
		for a in r.outputs:
			if a.item.id in [&"pork", &"hog_hair", &"casings", &"offal", &"fat_trim", &"bone"]:
				line_value += a.item.value * a.amount
		if r.fluid_out():
			line_value += r.fluid_out().fluid.value * r.fluid_out().amount
	var pack: ItemAmount = data.recipe(&"pack_hog").outputs[0]
	assert_gt(line_value, float(pack.item.value * pack.amount), "the pork line beats the packing plant")
	for id in [&"smoke_ham", &"smoke_bacon", &"make_sausage"]:
		var r := data.recipe(id)
		var cost := 0.0
		for a in r.inputs:
			cost += a.item.value * a.amount
		var worth := 0.0
		for a in r.outputs:
			worth += a.item.value * a.amount
		assert_gt(worth, cost * 1.3, "%s adds value" % id)


func test_pork_line_research_and_the_meat_tab():
	var r := data.research_def(&"pork_line")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"beef_line")), "after the beef line")
	for id: StringName in NEW_BUILDINGS:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
		assert_eq(data.building(id).category, &"meat", "%s is on the Meat tab" % id)
	for id: StringName in RECIPES:
		assert_true(r.unlocks_recipes.has(data.recipe(id)), id)
	assert_lte(data.buildings_in(&"meat").size(), 10, "the Meat tab fits keys 1–0")
	assert_true(data.building(&"scalder_dehairer").fluid_ports, "water in by pipe")
	assert_true(data.building(&"scalder_dehairer").back_output, "hair out the back")
	assert_eq(data.problems(), PackedStringArray())


func test_hog_recipes_stay_locked_until_researched():
	var fresh := World.new(data, 7)
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"stun_hog")))
	assert_false(fresh.research.is_building_unlocked(data.building(&"smokehouse")))
