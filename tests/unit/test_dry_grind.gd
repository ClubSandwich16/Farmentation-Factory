extends GutTest
## Dry-grind ethanol (M13): a slurry tank mixes corn meal with water (and
## backset); the jet cooker cooks the mash and the fermenter ferments it to
## beer; after the column a decanter splits whole stillage into wet cake and
## thin stillage; a stillage evaporator makes syrup; a corn oil centrifuge
## spins out crude corn oil; and the dryer dries wet cake with the syrup.

const BUILDINGS := [&"slurry_tank", &"decanter", &"stillage_evaporator", &"oil_skimmer"]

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


## A 2x2 tank whose top-left tile is `at`, filled with `fid` (never running dry).
func _tank(at: Vector2i, fid: StringName, amount: float) -> void:
	assert_not_null(w.buildings.place(data.building(&"tank"), at, Facing.NORTH), "tank placed at %s" % at)
	var net := w.fluids.network_at(at)
	net.budget = 1e9
	net.add(data.fluid(fid), amount)


## An empty 2x2 tank to catch a machine's fluid; returns its tile (networks
## are rebuilt whenever the grid changes, so look them up after running).
func _catch(at: Vector2i) -> Vector2i:
	assert_not_null(w.buildings.place(data.building(&"tank"), at, Facing.NORTH), "catch tank placed at %s" % at)
	return at


func _station(id: StringName, at: Vector2i, facing := Facing.EAST) -> PlacedBuilding:
	var b := w.buildings.place(data.building(id), at, facing)
	assert_not_null(b, "%s placed" % id)
	return b


func _count(b: PlacedBuilding, id: StringName) -> int:
	return b.machine.output.count(data.item(id))


func _give(b: PlacedBuilding, id: StringName, n: int) -> void:
	b.machine.input.insert(data.item(id), n)


func _amount(at: Vector2i, fid: StringName) -> float:
	var net := w.fluids.network_at(at)
	return net.amount if net and net.fluid == data.fluid(fid) else 0.0


func test_slurry_tank_mixes_meal_and_water():
	# Slurry tank facing east, 3 wide (x) by 2 deep: back edge is x = -1.
	var tank := _station(&"slurry_tank", Vector2i(0, 0))
	assert_eq(w.machines.recipe_for(tank), data.recipe(&"slurry_meal"), "fresh water is the default")
	_give(tank, &"corn_meal", 10)
	_tank(Vector2i(-2, 0), &"water", 1000.0)
	var out := _catch(Vector2i(tank.size().x, 0))
	_run(data.recipe(&"slurry_meal").time + 2.0)
	assert_almost_eq(_amount(out, &"corn_mash"), 20.0, 0.5, "20 corn mash out the front")


func test_backset_slurry_takes_thin_stillage_on_the_right():
	var tank := _station(&"slurry_tank", Vector2i(0, 0))
	var r := data.recipe(&"slurry_meal_backset")
	w.machines.set_recipe(tank, r)
	_give(tank, &"corn_meal", 10)
	_tank(Vector2i(-2, 0), &"water", 1000.0)
	_run(r.time + 1.0)
	assert_string_contains(w.machines.idle_reason(tank), "Thin stillage", "waits for backset")
	# Facing east, the right side is south: below the 2-deep tank.
	_tank(Vector2i(0, tank.size().y), &"thin_stillage", 1000.0)
	var out := _catch(Vector2i(tank.size().x, 0))
	_run(r.time + 2.0)
	assert_almost_eq(_amount(out, &"corn_mash"), 20.0, 0.5)


func test_backset_saves_fresh_water():
	var fresh := data.recipe(&"slurry_meal")
	var back := data.recipe(&"slurry_meal_backset")
	assert_lt(back.fluid_inputs[0].amount, fresh.fluid_inputs[0].amount, "less fresh water with backset")
	assert_eq(back.fluid_outputs[0].amount, fresh.fluid_outputs[0].amount, "same mash either way")


func test_jet_cooker_and_fermenter_learn_corn_mash():
	var cooker := data.building(&"jet_cooker")
	var ferm := data.building(&"fermenter")
	assert_true(data.recipes_for(cooker).has(data.recipe(&"cook_mash")))
	assert_true(data.recipes_for(ferm).has(data.recipe(&"ferment_mash")))
	assert_eq(data.recipes_for(cooker)[0], data.recipe(&"jet_cook"), "starch cooking stays the default")
	assert_eq(data.recipes_for(ferm)[0], data.recipe(&"ferment_glucose"), "glucose stays the default")
	assert_eq(data.recipe(&"ferment_mash").fluid_outputs[0].fluid, data.fluid(&"beer"), "the same beer the column already distils")


func test_cooker_turns_mash_into_liquefied_mash():
	var jc := _station(&"jet_cooker", Vector2i(0, 0))
	var r := data.recipe(&"cook_mash")
	w.machines.set_recipe(jc, r)
	# Facing east the cooker is 2x1. Keep the three tanks from touching.
	_tank(Vector2i(-2, -1), &"corn_mash", 1000.0)
	_tank(Vector2i(0, 1), &"steam", 1000.0)
	var out := _catch(Vector2i(2, -1))
	_run(r.time * 3.0 + 1.0)
	assert_gt(_amount(out, &"liquefied_mash"), 39.0, "cooking runs on mash and steam")


func test_decanter_splits_whole_stillage():
	var dec := _station(&"decanter", Vector2i(0, 0))
	var r := data.recipe(&"decant_stillage")
	_tank(Vector2i(-2, 0), &"whole_stillage", 1000.0)
	_run(r.time + 1.0)
	assert_eq(_count(dec, &"wet_cake"), 3, "wet cake waits for a belt")
	assert_gt(dec.machine.fluid_out, 0.0, "thin stillage waits in its buffer for a pipe")


func test_decanter_puts_cake_on_a_belt_and_stillage_in_a_pipe():
	# Facing east the decanter is 2x3, so its front edge is x = 2: a belt on
	# the top tile, a tank on the lower two.
	_station(&"decanter", Vector2i(0, 0))
	_tank(Vector2i(-2, 0), &"whole_stillage", 1000.0)
	assert_not_null(w.buildings.place(data.building(&"belt"), Vector2i(2, 0), Facing.EAST))
	assert_not_null(w.buildings.place(data.building(&"belt"), Vector2i(3, 0), Facing.EAST))
	var out := _catch(Vector2i(2, 1))
	_run(data.recipe(&"decant_stillage").time * 2.0 + 2.0)
	var cake := 0
	for e: Array in w.belts.all_items():
		if (e[3] as ItemDef).id == &"wet_cake":
			cake += 1
	assert_gt(cake, 0, "wet cake on the belt")
	assert_gt(_amount(out, &"thin_stillage"), 0.0, "thin stillage in the pipe")


func test_evaporator_and_oil_centrifuge():
	var ev := _station(&"stillage_evaporator", Vector2i(0, 0))
	var r := data.recipe(&"evaporate_stillage")
	_tank(Vector2i(-2, 0), &"thin_stillage", 1000.0)
	_run(r.time + 1.0)
	assert_string_contains(w.machines.idle_reason(ev), "Steam", "needs steam on its right side")
	_tank(Vector2i(0, ev.size().y), &"steam", 1000.0)
	var syrup := _catch(Vector2i(ev.size().x, 0))
	_run(r.time * 2.0 + 1.0)
	assert_gt(_amount(syrup, &"stillage_syrup"), 5.0, "syrup out the front")

	var sk := _station(&"oil_skimmer", Vector2i(10, 0))
	var rs := data.recipe(&"skim_corn_oil")
	_tank(Vector2i(8, 0), &"stillage_syrup", 1000.0)
	var front := _catch(Vector2i(12, 0))
	# Facing east, the left side is north: above the skimmer.
	var left := _catch(Vector2i(10, -2))
	_run(rs.time * 3.0 + 1.0)
	assert_gt(_amount(front, &"deoiled_syrup"), 8.0, "de-oiled syrup out the front")
	assert_gt(_amount(left, &"corn_oil"), 0.9, "corn oil out the left side")


func test_dryer_dries_wet_cake_with_syrup():
	var dryer := _station(&"dryer", Vector2i(0, 0))
	var r := data.recipe(&"dry_wet_cake")
	assert_true(data.recipes_for(data.building(&"dryer")).has(r))
	w.machines.set_recipe(dryer, r)
	_give(dryer, &"wet_cake", 3)
	_tank(Vector2i(-2, 0), &"deoiled_syrup", 1000.0)
	_run(r.time + 1.0)
	assert_eq(_count(dryer, &"ddgs"), 4)


func test_the_full_stillage_loop_beats_plain_drying():
	# Whole stillage straight into a dryer (Fermentation) vs. the decanter line.
	var plain := data.recipe(&"dry_stillage")
	var plain_per := float(plain.outputs[0].amount) / plain.fluid_inputs[0].amount
	var dec := data.recipe(&"decant_stillage")
	var ev := data.recipe(&"evaporate_stillage")
	var sk := data.recipe(&"skim_corn_oil")
	var dry := data.recipe(&"dry_wet_cake")
	var ws := dec.fluid_inputs[0].amount
	var cake := float(dec.outputs[0].amount)
	var thin := dec.fluid_outputs[0].amount
	var syrup := thin / ev.fluid_inputs[0].amount * ev.fluid_outputs[0].amount
	var deoiled := syrup / sk.fluid_inputs[0].amount * sk.fluid_outputs[0].amount
	var oil := syrup / sk.fluid_inputs[0].amount * sk.fluid_outputs[1].amount
	var batches := minf(cake / dry.inputs[0].amount, deoiled / dry.fluid_inputs[0].amount)
	var ddgs := batches * dry.outputs[0].amount
	assert_gt(ddgs / ws, plain_per * 1.5, "at least half as much again DDGS from the same stillage")
	assert_gt(oil, 0.0, "plus corn oil")
	assert_almost_eq(batches * dry.inputs[0].amount, cake, 0.001, "enough syrup to dry all the cake when nothing goes to backset")


func test_dry_grind_research_and_tab():
	var r := data.research_def(&"dry_grind")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"fermentation")), "after Fermentation")
	for id: StringName in BUILDINGS:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
		assert_eq(data.building(id).category, &"fermentation")
	assert_eq(r.unlocks_recipes.size(), 8)
	assert_lte(data.buildings_in(&"fermentation").size(), 10, "fits keys 1 to 0")
	assert_true(data.building(&"slurry_tank").side_fluid_in, "backset on the right")
	assert_true(data.building(&"stillage_evaporator").side_fluid_in, "steam on the right")
	assert_true(data.building(&"oil_skimmer").side_fluid_port, "corn oil on the left")
	assert_eq(data.problems(), PackedStringArray())


func test_dry_grind_stays_locked_until_researched():
	var fresh := World.new(data, 7)
	assert_false(fresh.research.is_building_unlocked(data.building(&"decanter")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"ferment_mash")))


func test_planner_makes_ethanol_from_glucose_by_default_and_mash_on_request():
	var p := ProductionPlanner.new(data)
	assert_eq(p.recipe_for(&"beer"), data.recipe(&"ferment_glucose"))
	p.choose(&"beer", data.recipe(&"ferment_mash"))
	var steps := p.plan(&"ethanol", 60.0)
	var ids := []
	for s in steps:
		ids.append(s.id)
	assert_true(ids.has(&"liquefied_mash"))
	assert_true(ids.has(&"corn_mash"))


func test_slurry_tank_saves_its_recipe():
	var t := _station(&"slurry_tank", Vector2i(0, 0))
	w.machines.set_recipe(t, data.recipe(&"slurry_meal_backset"))
	_run(1.0)
	var loaded := World.new(data, 42)
	var report := SaveGame.load_into(loaded, SaveGame.to_dict(w))
	assert_true(report.ok, report.error)
	var b: PlacedBuilding = loaded.buildings.building_at(Vector2i(0, 0))
	assert_not_null(b)
	assert_eq(b.def, data.building(&"slurry_tank"))
	assert_eq(loaded.machines.recipe_for(b), data.recipe(&"slurry_meal_backset"))
