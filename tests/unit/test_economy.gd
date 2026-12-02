extends GutTest
## Money and research points: building costs, contract pay, market stalls,
## buying research.

var w: World


func before_each() -> void:
	w = World.new(null, 1)


func _run(ticks: int) -> void:
	for i in ticks:
		w.step()


func test_every_building_has_a_price_and_every_item_a_value():
	for b in w.data.buildings:
		if b.id != &"item_source":
			assert_gt(b.price, 0, "%s has a price" % b.id)
	for i in w.data.items:
		assert_gt(i.value, 0, "%s has a value" % i.id)
	for c in w.data.contracts:
		assert_gt(c.reward_money, 0, "%s pays" % c.id)


func test_building_costs_money_and_removing_refunds_it():
	var start := w.economy.money
	assert_eq(start, w.data.starting_money)
	var mill_def := w.data.building(&"hand_mill")
	assert_not_null(w.place(mill_def, Vector2i(2, 2), 0))
	assert_eq(w.economy.money, start - mill_def.price)
	w.deconstruct(Vector2i(2, 2), w.pockets)
	assert_eq(w.economy.money, start, "full refund")


func test_cannot_build_without_the_money():
	w.economy.money = 5
	assert_null(w.place(w.data.building(&"hand_mill"), Vector2i(2, 2), 0))
	assert_eq(w.economy.money, 5, "nothing spent")
	assert_not_null(w.place(w.data.building(&"belt"), Vector2i(0, 0), 0), "a belt is affordable")


func test_contracts_pay_money_and_points():
	var c := w.contracts.active()
	var money := w.economy.money
	for a in c.requirements:
		w.pockets.insert(a.item, a.amount)
	w.contracts.deliver_from(w.pockets)
	assert_eq(w.economy.money, money + c.reward_money)
	assert_eq(w.economy.points, c.reward_points)


func test_market_stall_sells_goods():
	var stall := w.place(w.data.building(&"market_stall"), Vector2i(4, 4), 0)
	assert_not_null(stall)
	var money := w.economy.money
	var flour := w.data.item(&"flour")
	w.pockets.insert(flour, 10)
	assert_eq(Storage.move_into(stall, w.pockets, flour, 10), 10)
	_run(MarketSystem.SELL_EVERY * 2)
	assert_eq(w.economy.money, money + 10 * flour.value)
	assert_eq(stall.inventory.total(), 0)


func test_buying_research_with_points():
	for c in w.data.contracts:
		w.contracts.finished[c.id] = true
	var pipes := w.data.research_def(&"pipes")
	w.economy.points = pipes.points - 1
	assert_false(w.research.buy(pipes, w.economy), "not enough points")
	w.economy.points = pipes.points + 5
	assert_true(w.research.buy(pipes, w.economy))
	assert_true(w.research.done.has(&"pipes"))
	assert_eq(w.economy.points, 5)


func test_money_is_saved_and_old_saves_get_paid():
	w.economy.money = 777
	w.economy.points = 12
	var d := SaveGame.to_dict(w)
	var w2 := World.new(null, 1)
	assert_true(SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(d))).ok)
	assert_eq([w2.economy.money, w2.economy.points], [777, 12])
	d["format"] = 24
	d.erase("economy")
	d["contracts"] = {"finished": ["first_harvest"], "progress": {}, "chosen": ""}
	var w3 := World.new(null, 1)
	assert_true(SaveGame.load_into(w3, d).ok)
	var c := w3.contracts.contract(&"first_harvest")
	assert_eq(w3.economy.money, w3.data.starting_money + c.reward_money)
	assert_eq(w3.economy.points, c.reward_points)
