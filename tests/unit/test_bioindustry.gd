extends GutTest
## M9 Refinery and M10 Bio-industry: the germ line, CO2, enzymes,
## high-fructose syrup and the refinery town.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func _tank(at: Vector2i, fid: StringName = &"", amount := 0.0) -> FluidSystem.Network:
	w.buildings.place(data.building(&"tank"), at, Facing.NORTH)
	var net := w.fluids.network_at(at)
	if fid != &"":
		net.budget = 1e9
		net.add(data.fluid(fid), amount)
	return net


## A machine at (0, 0) facing east set to `recipe`, fed `fluid_in` from a tank
## behind it, with a tank in front (and on its left side if it has a port).
func _machine(id: StringName, recipe: StringName, fluid_in: StringName = &"", amount := 0.0) -> PlacedBuilding:
	if fluid_in != &"":
		_tank(Vector2i(-2, 0), fluid_in, amount)
	var m := w.buildings.place(data.building(id), Vector2i(0, 0), Facing.EAST)
	w.machines.set_recipe(m, data.recipe(recipe))
	_tank(Vector2i(m.size().x, 0))
	return m


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


func _front(m: PlacedBuilding) -> FluidSystem.Network:
	return w.fluids.network_at(Vector2i(m.size().x, 0))


func test_all_the_content_fits_together():
	assert_eq(data.problems(), PackedStringArray())
	for id in [&"oil_refining", &"co2_capture", &"enzymes", &"isomerization"]:
		assert_not_null(data.research_def(id), "%s research" % id)


# --- Germ line ---

func test_dried_germ_presses_out_more_oil_than_wet_germ():
	var wet := data.recipe(&"press_germ").fluid_out().amount
	var dried := data.recipe(&"press_dried_germ").fluid_out().amount
	assert_gt(dried, wet)
	var dryer := w.buildings.place(data.building(&"dryer"), Vector2i(0, 0), Facing.EAST)
	w.machines.set_recipe(dryer, data.recipe(&"dry_germ"))
	dryer.machine.input.insert(data.item(&"germ"), 8)
	_run(data.recipe(&"dry_germ").time * 2 + 0.5)
	assert_eq(dryer.machine.output.count(data.item(&"dried_germ")), 8)


func test_crude_oil_refines_into_edible_oil_worth_more():
	var m := _machine(&"oil_refiner", &"refine_corn_oil", &"corn_oil", 100.0)
	_run(data.recipe(&"refine_corn_oil").time * 2 + 0.5)
	assert_eq(_front(m).fluid, data.fluid(&"refined_corn_oil"))
	assert_almost_eq(_front(m).amount, 36.0, 0.01)
	assert_gt(18.0 * data.fluid(&"refined_corn_oil").value, 20.0 * data.fluid(&"corn_oil").value)


# --- CO2 ---

func test_a_fermenter_lets_co2_off_when_its_side_isnt_piped():
	var m := _machine(&"fermenter", &"ferment_glucose", &"glucose_liquor", 200.0)
	_run(data.recipe(&"ferment_glucose").time * 3 + 0.5)
	assert_eq(w.machines.idle_reason(m).contains("Carbon dioxide"), false, "never stuck on CO2")
	assert_almost_eq(_front(m).amount, 60.0, 0.01, "three batches of beer")
	assert_eq(m.machine.fluid_side, 0.0, "vented")


func test_piped_co2_is_captured_and_compressed():
	var m := _machine(&"fermenter", &"ferment_glucose", &"glucose_liquor", 200.0)
	_tank(Vector2i(0, -2))  # its left side
	_run(data.recipe(&"ferment_glucose").time * 2 + 0.5)
	var co2 := w.fluids.network_at(Vector2i(0, -2))
	assert_eq(co2.fluid, data.fluid(&"co2"))
	assert_almost_eq(co2.amount, 20.0, 0.01)
	assert_true(data.fluid(&"co2").vents)
	assert_gt(data.fluid(&"liquid_co2").value, 0.0, "liquid CO2 sells")


# --- Enzymes and high-fructose syrup ---

func test_enzymes_grow_in_a_fermenter_and_come_out_of_a_purifier():
	var ferm := _machine(&"fermenter", &"ferment_enzymes", &"glucose_liquor", 100.0)
	_run(data.recipe(&"ferment_enzymes").time + 0.5)
	assert_eq(_front(ferm).fluid, data.fluid(&"enzyme_broth"))
	var w2 := World.new(data, 1)
	w2.research.unlock_everything()
	w = w2
	var pur := _machine(&"purifier", &"recover_enzymes", &"enzyme_broth", 100.0)
	_run(data.recipe(&"recover_enzymes").time * 2 + 0.5)
	assert_eq(pur.machine.output.count(data.item(&"enzyme")), 4)


func test_the_isomerizer_needs_enzymes_to_make_hfcs():
	var m := _machine(&"isomerizer", &"isomerize", &"glucose_syrup", 400.0)
	_run(8.0)
	assert_string_contains(w.machines.idle_reason(m), "Enzymes")
	m.machine.input.insert(data.item(&"enzyme"), 2)
	_run(data.recipe(&"isomerize").time * 2 + 0.5)
	assert_eq(_front(m).fluid, data.fluid(&"hfcs"))
	assert_almost_eq(_front(m).amount, 80.0, 0.01)
	var gain := 40.0 * (data.fluid(&"hfcs").value - data.fluid(&"glucose_syrup").value)
	assert_gt(gain, data.item(&"enzyme").value, "worth the enzyme")


func test_brightwater_buys_syrup_drums_and_ddgs_by_train():
	var c := w.contracts.contract(&"brightwater_refinery")
	assert_eq(c.route, &"train")
	assert_eq((c.town as TownDef).id, &"brightwater")
	var ids := c.requirements.map(func(a: ItemAmount) -> StringName: return a.item.id)
	assert_eq(ids, [&"syrup_drum", &"ddgs"])
	assert_true(c.prerequisites.has(w.contracts.contract(&"kingsport_ethanol")))


# --- M10: plastics, acids, amino acids, sweeteners, yeast ---

func test_lactic_acid_polymerizes_into_pla_worth_more():
	var m := _machine(&"polymerizer", &"polymerize_pla", &"lactic_acid", 100.0)
	_run(data.recipe(&"polymerize_pla").time * 2 + 0.5)
	assert_eq(m.machine.output.count(data.item(&"pla")), 8)
	assert_gt(4 * data.item(&"pla").value, 20.0 * data.fluid(&"lactic_acid").value)


func test_citric_broth_crystallizes():
	var m := _machine(&"crystallizer", &"crystallize_citric", &"citric_broth", 100.0)
	_run(data.recipe(&"crystallize_citric").time * 2 + 0.5)
	assert_eq(m.machine.output.count(data.item(&"citric_acid")), 6)


func test_lysine_makes_premium_feed():
	var mixer := w.buildings.place(data.building(&"feed_mixer"), Vector2i(0, 0), Facing.EAST)
	w.machines.set_recipe(mixer, data.recipe(&"mix_premium_feed"))
	mixer.machine.input.insert(data.item(&"gluten_feed"), 8)
	mixer.machine.input.insert(data.item(&"lysine"), 2)
	_run(data.recipe(&"mix_premium_feed").time * 2 + 0.5)
	assert_eq(mixer.machine.output.count(data.item(&"premium_feed")), 10)
	assert_gt(5 * data.item(&"premium_feed").value, 4 * data.item(&"gluten_feed").value + data.item(&"lysine").value)


func test_sorbitol_and_allulose():
	var h := _machine(&"hydrogenator", &"hydrogenate_glucose", &"glucose_syrup", 100.0)
	_run(data.recipe(&"hydrogenate_glucose").time * 2 + 0.5)
	assert_eq(_front(h).fluid, data.fluid(&"sorbitol"))
	var w2 := World.new(data, 1)
	w2.research.unlock_everything()
	w = w2
	var iso := _machine(&"isomerizer", &"make_allulose", &"hfcs", 200.0)
	iso.machine.input.insert(data.item(&"enzyme"), 2)
	_run(data.recipe(&"make_allulose").time + 0.5)
	assert_eq(_front(iso).fluid, data.fluid(&"allulose_syrup"))


func test_yeast_speeds_up_ethanol():
	var plain := data.recipe(&"ferment_glucose")
	var boosted := data.recipe(&"ferment_with_yeast")
	assert_lt(boosted.time, plain.time)
	assert_gt(boosted.fluid_out().amount, plain.fluid_out().amount)


func test_ironbridge_wants_the_bio_industry_products_by_train():
	var a := w.contracts.contract(&"ironbridge_plastics")
	var b := w.contracts.contract(&"ironbridge_food")
	assert_eq((a.town as TownDef).id, &"ironbridge")
	assert_true(b.prerequisites.has(a))
	for c in [a, b]:
		assert_eq(c.route, &"train")
		for r in c.requirements:
			var made := data.recipes.any(func(x: RecipeDef) -> bool: return x.outputs.any(func(o: ItemAmount) -> bool: return o.item == r.item))
			assert_true(made, "%s can be made" % r.item.id)
