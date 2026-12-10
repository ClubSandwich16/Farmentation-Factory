extends GutTest
## Animals as products: barns raise live steers, hogs and broilers, and a
## packing plant turns them into beef, pork and chicken.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func _water(at: Vector2i) -> void:
	w.buildings.place(data.building(&"tank"), at, Facing.NORTH)
	var net := w.fluids.network_at(at)
	net.budget = 1e9
	net.add(data.fluid(&"water"), 2000.0)


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


func test_a_cattle_barn_finishes_a_steer_on_distillers_grains():
	_water(Vector2i(-2, 0))
	var barn := w.buildings.place(data.building(&"cattle_barn"), Vector2i(0, 0), Facing.EAST)
	w.machines.set_recipe(barn, data.recipe(&"steer_ddgs"))
	barn.machine.input.insert(data.item(&"ddgs"), 10)
	_run(data.recipe(&"steer_ddgs").time + 0.5)
	assert_eq(barn.machine.output.count(data.item(&"steer")), 1)
	assert_eq(barn.machine.output.count(data.item(&"manure")), 6)
	assert_eq(barn.machine.input.count(data.item(&"ddgs")), 0)


func test_a_chicken_coop_raises_broilers():
	_water(Vector2i(-2, 0))
	var coop := w.buildings.place(data.building(&"chicken_coop"), Vector2i(0, 0), Facing.EAST)
	w.step()
	assert_eq(coop.machine.recipe, data.recipe(&"hens_corn"), "layers stay the default")
	w.machines.set_recipe(coop, data.recipe(&"broilers_corn"))
	coop.machine.input.insert(data.item(&"corn"), 4)
	coop.machine.input.insert(data.item(&"soy_meal"), 2)
	_run(data.recipe(&"broilers_corn").time + 0.5)
	assert_eq(coop.machine.output.count(data.item(&"broilers")), 1)


func test_the_packing_plant_turns_each_animal_into_meat():
	var plant := w.buildings.place(data.building(&"packing_plant"), Vector2i(0, 0), Facing.EAST)
	assert_not_null(plant)
	w.step()
	assert_eq(plant.machine.recipe, data.recipe(&"pack_hog"), "hogs first: the Farm shop wants pork")
	var cases := [[&"pack_hog", &"market_hog", &"pork", 2], [&"pack_steer", &"steer", &"beef", 6],
		[&"pack_broilers", &"broilers", &"chicken", 6]]
	for c: Array in cases:
		var recipe := data.recipe(c[0])
		w.machines.set_recipe(plant, recipe)
		plant.machine.input.insert(data.item(c[1]), 1)
		_run(recipe.time + 0.5)
		assert_eq(plant.machine.output.count(data.item(c[2])), c[3], c[0])
		plant.machine.output.remove(data.item(c[2]), c[3])


func test_meat_is_worth_more_than_the_live_animal():
	for c: Array in [[&"pack_hog", &"market_hog"], [&"pack_steer", &"steer"], [&"pack_broilers", &"broilers"]]:
		var out: ItemAmount = data.recipe(c[0]).outputs[0]
		assert_gt(out.item.value * out.amount, data.item(c[1]).value, "%s pays to process" % c[0])


func test_hogs_ride_a_belt_from_the_barn_to_the_packing_plant():
	# Pig barn at (0,0)-(2,2) facing east puts hogs on a belt at x=3; the belt
	# runs east into a chute at (6,1) that drops into the plant at (7,0). Manure
	# goes out the back (no belt there), so it never jams the chute.
	_water(Vector2i(-2, 0))
	var pigs := w.buildings.place(data.building(&"pig_barn"), Vector2i(0, 0), Facing.EAST)
	for x in range(3, 6):
		w.buildings.place(data.building(&"belt"), Vector2i(x, 1), Facing.EAST)
	w.buildings.place(data.building(&"chute"), Vector2i(6, 1), Facing.EAST)
	var plant := w.buildings.place(data.building(&"packing_plant"), Vector2i(7, 0), Facing.EAST)
	pigs.machine.input.insert(data.item(&"corn"), 8)
	pigs.machine.input.insert(data.item(&"soy_meal"), 8)
	_run(data.recipe(&"pigs_soy_meal").time * 2 + 15.0)
	assert_eq(plant.machine.output.count(data.item(&"pork")), 4, "both hogs reached the plant and were processed")
	assert_eq(pigs.machine.output.count(data.item(&"market_hog")), 0)
	assert_eq(pigs.machine.output.count(data.item(&"manure")), 4, "manure leaves by the back, not on the hog belt")


func test_livestock_research_unlocks_the_packing_plant():
	var r := data.research_def(&"livestock")
	assert_true(r.unlocks_buildings.has(data.building(&"packing_plant")))
	for id in [&"steer_ddgs", &"steer_corn", &"broilers_corn", &"pack_hog", &"pack_steer", &"pack_broilers"]:
		assert_true(r.unlocks_recipes.has(data.recipe(id)), id)
	for id in [&"cattle_barn", &"pig_barn", &"chicken_coop", &"manure_spreader"]:
		assert_eq(data.building(id).category, &"animals", "%s is on the Animals tab" % id)
	assert_eq(data.building(&"packing_plant").category, &"meat", "the packing plant is on the Meat tab")
	assert_eq(data.problems(), PackedStringArray())
