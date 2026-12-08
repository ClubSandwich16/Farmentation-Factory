extends GutTest
## Animals: barns and coops turn feed and water into products and manure;
## manure spreaders put it back on the fields.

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


func test_cows_turn_feed_and_water_into_milk_and_manure():
	_water(Vector2i(-2, 0))
	var barn := w.buildings.place(data.building(&"cattle_barn"), Vector2i(0, 0), Facing.EAST)
	w.buildings.place(data.building(&"tank"), Vector2i(4, 0), Facing.NORTH)
	barn.machine.input.insert(data.item(&"gluten_feed"), 12)
	_run(data.recipe(&"cows_gluten_feed").time * 2 + 0.5)
	var milk := w.fluids.network_at(Vector2i(4, 0))
	assert_eq(milk.fluid, data.fluid(&"milk"))
	assert_almost_eq(milk.amount, 40.0, 0.01)
	assert_eq(barn.machine.output.count(data.item(&"manure")), 4)
	assert_gt(data.fluid(&"milk").value, 0.0, "milk sells at the liquids buyer")


func test_pigs_and_hens():
	_water(Vector2i(-2, 0))
	var pigs := w.buildings.place(data.building(&"pig_barn"), Vector2i(0, 0), Facing.EAST)
	pigs.machine.input.insert(data.item(&"corn"), 4)
	pigs.machine.input.insert(data.item(&"soy_meal"), 4)
	_run(data.recipe(&"pigs_soy_meal").time + 0.5)
	assert_eq(pigs.machine.output.count(data.item(&"market_hog")), 1, "pigs grow into hogs for the packing plant")
	assert_eq(pigs.machine.output.count(data.item(&"manure")), 2)
	_water(Vector2i(-2, 6))
	var hens := w.buildings.place(data.building(&"chicken_coop"), Vector2i(0, 6), Facing.EAST)
	hens.machine.input.insert(data.item(&"corn"), 4)
	_run(data.recipe(&"hens_corn").time + 0.5)
	assert_eq(hens.machine.output.count(data.item(&"egg")), 4)


func test_a_manure_spreader_feeds_the_poorest_field_nearby():
	var spreader := w.buildings.place(data.building(&"manure_spreader"), Vector2i(0, 0), Facing.NORTH)
	var rich := Vector2i(3, 0)
	var poor := Vector2i(4, 0)
	var far := Vector2i(20, 0)
	for t in [rich, poor, far]:
		w.fields.till(t)
	w.fields.set_soil(rich, 0.8, 0.5)
	w.fields.set_soil(poor, 0.2, 0.5)
	w.fields.set_soil(far, 0.1, 0.5)
	w.step()
	assert_true(Storage.accepts(spreader, data.item(&"manure")), "it asks for manure")
	assert_false(Storage.accepts(spreader, data.item(&"corn")))
	spreader.inventory.insert(data.item(&"manure"), 3)
	_run(LivestockSystem.SPREAD_SECONDS * 3 + 0.1)
	assert_gt(w.fields.fertility(poor), 0.4, "the poor tile got it")
	assert_almost_eq(w.fields.fertility(far), 0.1, 0.05, "out of reach")
	assert_eq(spreader.inventory.count(data.item(&"manure")), 0)


func test_livestock_research_and_the_farm_shop():
	var r := data.research_def(&"livestock")
	for id in [&"cattle_barn", &"pig_barn", &"chicken_coop", &"manure_spreader"]:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
	var c := w.contracts.contract(&"farm_shop")
	assert_eq(c.requirements.map(func(a: ItemAmount) -> StringName: return a.item.id), [&"pork", &"egg"])
	assert_eq(data.problems(), PackedStringArray())
