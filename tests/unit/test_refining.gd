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
