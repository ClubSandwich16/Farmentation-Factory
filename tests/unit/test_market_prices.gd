extends GutTest
## MarketPrices: sale and supply prices, recipe margins, plan value, the
## losing-recipe report.

var data: GameData
var m: MarketPrices


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	m = MarketPrices.new(data)


func test_item_and_fluid_sale_prices():
	assert_eq(m.sell_price(&"blanched_strips"), float(data.item(&"blanched_strips").value))
	assert_almost_eq(m.sell_price(&"rbd_oil"), data.fluid(&"rbd_oil").value, 0.0001)
	assert_gt(m.sell_price(&"rbd_oil"), 0.0, "the Liquids buyer takes refined oil")
	assert_eq(m.sell_price(&"steam"), 0.0, "nobody buys steam")
	assert_eq(m.sell_price(&"no_such_thing"), 0.0)
	assert_true(m.is_fluid(&"steam"))
	assert_false(m.is_fluid(&"blanched_strips"))


func test_supply_tank_price():
	assert_almost_eq(m.buy_price(&"hexane"), 0.5, 0.0001, "the solvent tank sells hexane")
	assert_eq(m.buy_price(&"steam"), -1.0, "no tank sells steam")
	assert_almost_eq(m.input_price(&"hexane"), 0.5, 0.0001, "unsellable but bought: priced at cost")
	assert_eq(m.input_price(&"water"), 0.0, "pumped water is free")


func test_fryer_margin():
	var r := data.recipe(&"fry_strips")
	var strips := float(data.item(&"blanched_strips").value)
	var fries := float(data.item(&"par_fries").value)
	var oil := data.fluid(&"rbd_oil").value
	assert_almost_eq(m.inputs_value(r), 8 * strips + 2 * oil, 0.0001)
	assert_almost_eq(m.outputs_value(r), 8 * fries, 0.0001)
	assert_almost_eq(m.margin(r), 8 * fries - 8 * strips - 2 * oil, 0.0001)
	assert_gt(m.margin(r), 0.0, "frying pays")


func test_free_fluids_cost_nothing():
	var r := data.recipe(&"blanch_strips")
	assert_almost_eq(m.inputs_value(r), 8.0 * data.item(&"potato_strips").value, 0.0001, "steam counts as free")


func test_plan_value_adds_up():
	var p := ProductionPlanner.new(data)
	var steps := p.plan(&"frozen_fries", 60.0)
	var v := m.plan_value(p, steps)
	assert_almost_eq(v.product, 60.0 * data.item(&"frozen_fries").value, 0.0001)
	assert_gt(v.inputs, 0.0, "potatoes and oil cost something")
	assert_almost_eq(v.net, v.product + v.byproducts - v.inputs, 0.0001)
	assert_gt(v.net, 0.0, "the fry line adds value")


func test_empty_plan_is_zero():
	var p := ProductionPlanner.new(data)
	var steps: Array[ProductionPlanner.Step] = []
	assert_eq(m.plan_value(p, steps).net, 0.0)


func test_losing_recipes_report():
	var lost := m.losing_recipes()
	var last := -INF
	for e: Array in lost:
		var r: RecipeDef = e[0]
		assert_lt(e[1], 0.0, "%s is listed because it loses" % r.id)
		assert_almost_eq(e[1], m.margin(r), 0.0001)
		assert_gte(e[1], last, "worst first")
		last = e[1]
	var ids := lost.map(func(e: Array) -> StringName: return (e[0] as RecipeDef).id)
	assert_false(ids.has(&"boil_water"), "steam sells for nothing, so a boiler isn't 'losing'")
	assert_false(ids.has(&"fry_strips"))


func test_money_text():
	assert_eq(RecipeBrowser.money(12.0), "$12")
	assert_eq(RecipeBrowser.money(1.8), "$1.80")
	assert_eq(RecipeBrowser.money(6.2, true), "+$6.20")
	assert_eq(RecipeBrowser.money(-10.0, true), "−$10")
	assert_eq(RecipeBrowser.money(0.0, true), "±$0")
	assert_eq(RecipeBrowser.money(190.04), "$190")


func test_margin_per_minute():
	var r := data.recipe(&"fry_strips")
	assert_almost_eq(m.margin_per_minute(r), m.margin(r) * 60.0 / r.time, 0.0001)
	assert_almost_eq(m.margin_per_minute(r, 2.0), 2.0 * m.margin_per_minute(r), 0.0001, "twice the speed, twice the money")


func test_machine_card_margin_line():
	var line := BuildingInfo.margin_line(m, data.recipe(&"fry_strips"), 1.0)
	assert_string_starts_with(line, "At market prices: +$")
	assert_eq(BuildingInfo.margin_line(m, data.recipe(&"boil_water"), 1.0).contains("−$1 a craft"), true, "a boiler burns a $1 log for unsold steam")
