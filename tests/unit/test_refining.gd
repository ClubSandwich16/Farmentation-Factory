extends GutTest
## The first refinery step: enzyme reactors turn starch slurry into glucose syrup.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func test_refining_unlocks_the_enzyme_reactor_after_coproducts():
	var r := data.research_def(&"refining")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"coproducts")))
	assert_true(r.unlocks_buildings.has(data.building(&"enzyme_reactor")))
	assert_true(r.unlocks_recipes.has(data.recipe(&"saccharify_starch")))
	assert_false(World.new(data, 1).research.is_building_unlocked(data.building(&"enzyme_reactor")))


func test_starch_slurry_becomes_glucose_syrup_and_sells():
	var tank := w.buildings.place(data.building(&"tank"), Vector2i(-2, 0), Facing.NORTH)
	var net := w.fluids.network_at(tank.origin)
	net.budget = 1e9
	net.add(data.fluid(&"starch_slurry"), 200.0)
	assert_gt(15.0 * data.fluid(&"glucose_syrup").value, 3.0 * data.item(&"starch").value, "syrup pays a bit more than drying the same slurry")
	w.buildings.place(data.building(&"enzyme_reactor"), Vector2i(0, 0), Facing.EAST)
	var buyer := w.buildings.place(data.building(&"oil_buyer"), Vector2i(2, 0), Facing.NORTH)
	var money := w.economy.money
	for i in roundi(data.recipe(&"saccharify_starch").time * 4 * SimClock.TICK_RATE):
		w.step()
	assert_gt(w.markets.paid.get(buyer.uid, 0), 0, "syrup sold")
	assert_gt(w.economy.money, money)
	assert_gt(w.stats.per_minute(&"glucose_syrup", 60), 0.0, "shows in the production panel")
	assert_eq(data.problems(), PackedStringArray())


func test_spare_steepwater_sells_cheaply_so_steeping_never_stalls():
	var sw := data.fluid(&"steepwater")
	assert_gt(sw.value, 0.0, "the buyer takes it")
	assert_lt(sw.value, data.fluid(&"corn_oil").value, "but it's worth less than oil")


# --- Fermentation and distillation ---

func _filled_tank(at: Vector2i, fid: StringName, amount: float) -> PlacedBuilding:
	var t := w.buildings.place(data.building(&"tank"), at, Facing.NORTH)
	var net := w.fluids.network_at(at)
	net.budget = 1e9
	net.add(data.fluid(fid), amount)
	return t


func test_fermentation_comes_after_refining_and_unlocks_the_ethanol_line():
	var r := data.research_def(&"fermentation")
	assert_true(r.prerequisites.has(data.research_def(&"refining")))
	for id in [&"fermenter", &"distillation_column"]:
		assert_true(r.unlocks_buildings.has(data.building(id)), "%s unlocked" % id)
	for id in [&"ferment_glucose", &"distill_beer", &"dry_stillage"]:
		assert_true(r.unlocks_recipes.has(data.recipe(id)), "%s unlocked" % id)
	assert_gt(data.building(&"fermenter").contamination_risk, data.building(&"steep_tank").contamination_risk, "fermenters are the riskiest")


func test_glucose_ferments_into_beer():
	_filled_tank(Vector2i(-2, 0), &"glucose_syrup", 200.0)
	w.buildings.place(data.building(&"fermenter"), Vector2i(0, 0), Facing.EAST)
	w.buildings.place(data.building(&"tank"), Vector2i(3, 0), Facing.NORTH)
	for i in roundi((data.recipe(&"ferment_glucose").time * 2 + 0.5) * SimClock.TICK_RATE):
		w.step()
	var beer := w.fluids.network_at(Vector2i(3, 0))
	assert_eq(beer.fluid, data.fluid(&"beer"))
	assert_almost_eq(beer.amount, 40.0, 0.01)


func test_the_column_splits_beer_into_ethanol_and_stillage_and_stillage_dries_to_feed():
	_filled_tank(Vector2i(-2, 0), &"beer", 200.0)
	var col := w.buildings.place(data.building(&"distillation_column"), Vector2i(0, 0), Facing.EAST)
	var buyer := w.buildings.place(data.building(&"oil_buyer"), Vector2i(2, 0), Facing.NORTH)
	w.buildings.place(data.building(&"pipe"), Vector2i(0, -1), Facing.NORTH)  # left side: stillage
	var dryer := w.buildings.place(data.building(&"dryer"), Vector2i(-1, -4), Facing.NORTH)  # 2x3 facing north, back edge at y = -1
	w.machines.set_recipe(dryer, data.recipe(&"dry_stillage"))
	var money := w.economy.money
	for i in 20 * SimClock.TICK_RATE:
		w.step()
	assert_eq(w.machines.idle_reason(col).contains("can't get out"), false, "both outlets piped")
	assert_gt(w.markets.paid.get(buyer.uid, 0), 0, "ethanol sold")
	assert_gt(w.economy.money, money)
	assert_gt(dryer.machine.output.count(data.item(&"ddgs")), 0, "distillers grains")


func test_ethanol_and_ddgs_pay_more_than_selling_the_syrup():
	var syrup := 20.0 * data.fluid(&"glucose_syrup").value
	var after := 6.0 * data.fluid(&"ethanol").value + 14.0 / 20.0 * 2.0 * data.item(&"ddgs").value
	assert_gt(after, syrup, "fermenting adds value")


func test_the_dairy_order_wants_distillers_grains():
	var c := w.contracts.contract(&"dairy_ddgs")
	assert_eq(c.requirements[0].item.id, &"ddgs")
	assert_eq(data.problems(), PackedStringArray())


func test_ethanol_fills_into_drums_for_kingsport_by_train():
	_filled_tank(Vector2i(-2, 0), &"ethanol", 100.0)
	var filler := w.buildings.place(data.building(&"drum_filler"), Vector2i(0, 0), Facing.EAST)
	for i in roundi((data.recipe(&"fill_ethanol_drum").time * 3 + 0.5) * SimClock.TICK_RATE):
		w.step()
	assert_eq(filler.machine.output.count(data.item(&"ethanol_drum")), 3)
	var c := w.contracts.contract(&"kingsport_ethanol")
	assert_eq(c.route, &"train")
	assert_eq((c.town as TownDef).id, &"kingsport")
	assert_eq(c.requirements[0].item.id, &"ethanol_drum")
	assert_true(data.research_def(&"fermentation").unlocks_buildings.has(data.building(&"drum_filler")))
	assert_gt(data.item(&"ethanol_drum").value, roundi(20.0 * data.fluid(&"ethanol").value), "a drum is worth a bit more than its ethanol loose")


# --- Lactic acid (M10) ---

func test_lactic_acid_ferments_purifies_and_sells():
	var r := data.research_def(&"lactic_acid")
	assert_true(r.prerequisites.has(data.research_def(&"fermentation")))
	_filled_tank(Vector2i(-2, 0), &"glucose_syrup", 400.0)
	var ferm := w.buildings.place(data.building(&"fermenter"), Vector2i(0, 0), Facing.EAST)
	w.machines.set_recipe(ferm, data.recipe(&"ferment_lactic"))
	w.buildings.place(data.building(&"pipe"), Vector2i(3, 0), Facing.NORTH)
	w.buildings.place(data.building(&"purifier"), Vector2i(4, 0), Facing.EAST)
	var buyer := w.buildings.place(data.building(&"oil_buyer"), Vector2i(6, 0), Facing.NORTH)
	for i in 60 * SimClock.TICK_RATE:
		w.step()
	assert_gt(w.markets.paid.get(buyer.uid, 0), 0, "lactic acid sold")
	assert_gt(w.stats.per_minute(&"lactic_acid", 60), 0.0)


func test_lactic_acid_pays_more_than_ethanol_from_the_same_syrup():
	var lactic := 8.0 * data.fluid(&"lactic_acid").value
	var ethanol := 6.0 * data.fluid(&"ethanol").value + 1.4 * data.item(&"ddgs").value
	assert_gt(lactic, ethanol, "the higher tier pays more")
