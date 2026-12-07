extends GutTest
## M11 crush orders: meal by truck to Millbrook's feed mills, and salad oil
## drums plus lecithin by train to Kingsport.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func _filled_tank(at: Vector2i, fid: StringName, amount: float) -> void:
	w.buildings.place(data.building(&"tank"), at, Facing.NORTH)
	var net := w.fluids.network_at(at)
	net.budget = 1e9
	net.add(data.fluid(fid), amount)


## Finishes contract `id` straight from the pockets (whatever its route).
func _finish(id: StringName) -> void:
	var c := w.contracts.contract(id)
	for p: ContractDef in c.prerequisites:
		if not w.contracts.finished.has(p.id):
			_finish(p.id)
	assert_true(w.contracts.is_open(c), "%s open" % id)
	w.contracts.set_active(c)
	for a in c.requirements:
		w.contracts.deliver(a.item, a.amount, c.route, (c.town as TownDef).id if c.town else &"")
	assert_true(w.contracts.finished.has(id), "%s done" % id)


func _ids(c: ContractDef) -> Array:
	return c.requirements.map(func(a: ItemAmount) -> StringName: return a.item.id)


func test_rbd_oil_fills_salad_oil_drums():
	_filled_tank(Vector2i(-2, 0), &"rbd_oil", 100.0)
	var filler := w.buildings.place(data.building(&"drum_filler"), Vector2i(0, 0), Facing.EAST)
	w.machines.set_recipe(filler, data.recipe(&"fill_oil_drum"))
	for i in roundi((data.recipe(&"fill_oil_drum").time * 3 + 0.5) * SimClock.TICK_RATE):
		w.step()
	assert_eq(filler.machine.output.count(data.item(&"oil_drum")), 3)
	assert_true(data.research_def(&"edible_oil").unlocks_recipes.has(data.recipe(&"fill_oil_drum")))
	assert_gt(data.item(&"oil_drum").value, roundi(20.0 * data.fluid(&"rbd_oil").value), "a drum is worth a bit more than its oil loose")
	assert_eq(data.problems(), PackedStringArray())


func test_meal_order_goes_by_truck_to_millbrook():
	var c := w.contracts.contract(&"crush_meal")
	assert_eq(c.route, &"truck")
	assert_eq((c.town as TownDef).id, &"millbrook")
	assert_eq(_ids(c), [&"soy_meal", &"canola_meal", &"sunflower_meal"])
	assert_true(c.prerequisites.has(w.contracts.contract(&"farm_shop")))
	_finish(&"farm_shop")
	assert_true(w.contracts.is_open(c))
	# Meal in your pockets doesn't count: it must come by truck.
	w.contracts.set_active(c)
	w.pockets.insert(data.item(&"soy_meal"), 50)
	assert_eq(w.contracts.deliver_from(w.pockets), 0)
	assert_eq(w.contracts.deliver(data.item(&"soy_meal"), 50, &"truck", &"millbrook"), 50)
	assert_eq(w.contracts.still_needed(data.item(&"soy_meal"), c), 70)


func test_oil_order_takes_drums_and_lecithin_by_train_to_kingsport():
	var c := w.contracts.contract(&"kingsport_oil")
	assert_eq(c.route, &"train")
	assert_eq((c.town as TownDef).id, &"kingsport")
	assert_eq(_ids(c), [&"oil_drum", &"lecithin"])
	assert_true(c.prerequisites.has(w.contracts.contract(&"crush_meal")))
	assert_true(c.prerequisites.has(w.contracts.contract(&"kingsport_ethanol")), "the Kingsport line is already laid")
	var money := w.economy.money
	_finish(&"kingsport_oil")
	assert_gt(w.economy.money, money)
	assert_eq(w.pockets.count(data.item(&"canola_seed")), 40)
	assert_eq(w.pockets.count(data.item(&"sunflower_seed")), 40)


func test_every_contract_finishes_and_earns_the_achievement():
	for c in data.contracts:
		if not w.contracts.finished.has(c.id):
			_finish(c.id)
	assert_eq(w.contracts.done, data.contracts.size())
	w.achievements.check(w)
	assert_true(w.achievements.unlocked.has(&"pillar_of_the_village"))


func test_first_contract_earns_open_for_business():
	_finish(&"first_harvest")
	w.achievements.check(w)
	assert_true(w.achievements.unlocked.has(&"open_for_business"), "after one contract, not all of them")
	assert_false(w.achievements.unlocked.has(&"pillar_of_the_village"))
