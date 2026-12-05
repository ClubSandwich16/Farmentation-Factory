extends GutTest
## Soybeans: a third crop, crushed in the oil press into meal and oil.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func test_soybeans_are_a_crop_with_their_own_seed():
	var crop: CropDef = null
	for c in data.crops:
		if c.id == &"soybean":
			crop = c
	assert_not_null(crop)
	assert_eq(crop.item, data.item(&"soybean"))
	assert_lt(crop.fertility_use, 0.06, "beans are easy on the soil")
	assert_eq(data.problems(), PackedStringArray())


func test_soybeans_grow_and_harvest():
	var tile := Vector2i(3, 3)
	assert_true(w.till(tile))
	var crop: CropDef = data.crops.filter(func(c: CropDef) -> bool: return c.id == &"soybean")[0]
	w.pockets.insert(crop.item, 1)
	assert_true(w.crops.plant(tile, crop, w.pockets), "planted")
	for i in roundi(crop.growth_time * 4 * SimClock.TICK_RATE):
		w.step()
		if w.crops.is_ripe(tile):
			break
	assert_true(w.crops.is_ripe(tile), "ripened")
	var n := w.crops.harvest(tile, w.pockets)
	assert_gt(n, 0)
	assert_gte(w.pockets.count(data.item(&"soybean")), n)


func test_the_oil_press_crushes_soybeans_into_meal_and_oil():
	var press := w.buildings.place(data.building(&"oil_press"), Vector2i(0, 0), Facing.EAST)
	w.buildings.place(data.building(&"tank"), Vector2i(2, 0), Facing.NORTH)
	w.machines.set_recipe(press, data.recipe(&"crush_soy"))
	press.machine.input.insert(data.item(&"soybean"), 8)
	for i in roundi((data.recipe(&"crush_soy").time * 2 + 0.5) * SimClock.TICK_RATE):
		w.step()
	assert_eq(press.machine.output.count(data.item(&"soy_meal")), 6)
	var oil := w.fluids.network_at(Vector2i(2, 0))
	assert_eq(oil.fluid, data.fluid(&"soy_oil"))
	assert_almost_eq(oil.amount, 16.0, 0.01)


func test_first_seeds_come_from_feed_and_oil_then_the_soy_order_opens():
	var c := w.contracts.contract(&"feed_and_oil")
	assert_true(c.rewards.any(func(a: ItemAmount) -> bool: return a.item.id == &"soybean"), "gives the first seeds")
	var soy := w.contracts.contract(&"soy_meal")
	assert_not_null(soy)
	assert_true(soy.prerequisites.has(c))
	assert_eq(soy.route, &"local")
	assert_true(data.research_def(&"coproducts").unlocks_recipes.has(data.recipe(&"crush_soy")))


# --- Oil buyers ---

func test_an_oil_buyer_sells_piped_oil_for_money():
	var buyer := w.buildings.place(data.building(&"oil_buyer"), Vector2i(0, 0), Facing.NORTH)
	var net := w.fluids.network_of(buyer)
	net.budget = 1e9
	net.add(data.fluid(&"soy_oil"), 100.0)
	var money := w.economy.money
	for i in 3 * SimClock.TICK_RATE:
		w.step()
	assert_gt(w.economy.money, money, "paid for the oil")
	assert_lt(w.fluids.network_of(buyer).amount, 100.0, "the oil went")
	assert_eq(w.markets.paid.get(buyer.uid, 0), w.economy.money - money)
	for i in 10 * SimClock.TICK_RATE:
		w.step()
	assert_eq(w.fluids.network_of(buyer).amount, 0.0, "all sold")
	assert_eq(w.economy.money - money, roundi(100.0 * data.fluid(&"soy_oil").value), "a quarter a unit")


func test_an_oil_buyer_wont_buy_water():
	var buyer := w.buildings.place(data.building(&"oil_buyer"), Vector2i(0, 0), Facing.NORTH)
	var net := w.fluids.network_of(buyer)
	net.budget = 1e9
	net.add(data.fluid(&"water"), 100.0)
	var money := w.economy.money
	for i in 3 * SimClock.TICK_RATE:
		w.step()
	assert_eq(w.economy.money, money)
	assert_almost_eq(w.fluids.network_of(buyer).amount, 100.0, 0.01)


func test_an_oil_press_piped_into_a_buyer_keeps_running():
	var press := w.buildings.place(data.building(&"oil_press"), Vector2i(0, 0), Facing.EAST)
	w.buildings.place(data.building(&"oil_buyer"), Vector2i(2, 0), Facing.NORTH)
	press.machine.input.insert(data.item(&"germ"), 48)
	for i in roundi(data.recipe(&"press_germ").time * 13 * SimClock.TICK_RATE):
		w.step()
	assert_eq(press.machine.input.count(data.item(&"germ")), 0, "pressed it all: the oil never backed up")
	assert_gt(w.markets.paid.get(w.buildings.building_at(Vector2i(2, 0)).uid, 0), 0)
