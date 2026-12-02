extends GutTest

var data: GameData
var wheat: ItemDef


func before_all() -> void:
	data = GameData.load_default()
	wheat = data.item(&"wheat")


func test_contracts_start_at_the_first():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	assert_eq(w.contracts.active().id, &"first_harvest")
	assert_eq(w.contracts.still_needed(wheat), 20)
	assert_eq(w.contracts.still_needed(data.item(&"flour")), 0)


func test_delivering_from_pockets_finishes_and_rewards():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	watch_signals(w.contracts)
	w.pockets.insert(wheat, 30)  # 12 starting + 30.
	var corn_before := w.pockets.count(data.item(&"corn"))
	assert_eq(w.contracts.deliver_from(w.pockets), 20)
	assert_signal_emitted(w.contracts, "completed")
	assert_eq(w.contracts.active().id, &"flour", "next contract")
	assert_eq(w.pockets.count(wheat), 42 - 20 + 10, "reward wheat added")
	assert_eq(w.pockets.count(data.item(&"corn")), corn_before + 10)


func test_partial_delivery_counts():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	w.pockets.clear()
	w.pockets.insert(wheat, 7)
	assert_eq(w.contracts.deliver_from(w.pockets), 7)
	assert_eq(w.contracts.still_needed(wheat), 13)
	assert_eq(w.pockets.count(wheat), 0)


func test_board_fed_by_inserter_only_takes_what_is_needed():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var chest := w.place(data.building(&"chest"), Vector2i(0, 0), Facing.NORTH)
	w.place(data.building(&"inserter"), Vector2i(1, 0), Facing.EAST)
	w.place(data.building(&"contract_board"), Vector2i(2, 0), Facing.NORTH)
	chest.inventory.insert(data.item(&"stone"), 5)
	chest.inventory.insert(wheat, 25)
	for i in 60 * 40:
		w.step()
	assert_eq(w.contracts.done, 1)
	assert_eq(chest.inventory.count(data.item(&"stone")), 5, "stone isn't wanted")
	# The next contract wants flour, so leftover wheat stays in the chest.
	assert_eq(chest.inventory.count(wheat), 5)


func test_contract_progress_survives_save_and_load():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	w.pockets.insert(wheat, 30)
	w.contracts.deliver_from(w.pockets)
	w.pockets.insert(data.item(&"flour"), 4)
	w.contracts.deliver_from(w.pockets)
	var w2 := World.new(data)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	assert_eq(w2.contracts.done, 1)
	assert_eq(w2.contracts.still_needed(data.item(&"flour")), 26)


func test_all_contracts_done():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	for c in data.contracts:
		for a in c.requirements:
			w.pockets.insert(a.item, a.amount)
		w.contracts.deliver_from(w.pockets)
	assert_null(w.contracts.active())
	assert_eq(w.contracts.deliver(wheat, 5), 0)


func _finish(w: World, id: StringName) -> void:
	var c := w.contracts.contract(id)
	assert_true(w.contracts.set_active(c), "%s is open" % id)
	for a in c.requirements:
		w.pockets.insert(a.item, a.amount)
	w.contracts.deliver_from(w.pockets)
	assert_true(w.contracts.finished.has(id))


func test_contracts_open_as_a_tree():
	var w := World.new(data)
	var cs := w.contracts
	assert_eq(cs.open_contracts().map(func(c: ContractDef) -> StringName: return c.id), [&"first_harvest"])
	_finish(w, &"first_harvest")
	var open := cs.open_contracts().map(func(c: ContractDef) -> StringName: return c.id)
	assert_true(open.has(&"flour") and open.has(&"corn_meal"), "two branches open")
	assert_false(cs.is_open(cs.contract(&"bakery")), "bakery waits for flour")
	assert_false(cs.set_active(cs.contract(&"bakery")))


func test_switching_keeps_progress():
	var w := World.new(data)
	_finish(w, &"first_harvest")
	var cs := w.contracts
	cs.set_active(cs.contract(&"flour"))
	w.pockets.insert(data.item(&"flour"), 5)
	cs.deliver_from(w.pockets)
	cs.set_active(cs.contract(&"corn_meal"))
	assert_eq(cs.active().id, &"corn_meal")
	cs.set_active(cs.contract(&"flour"))
	assert_eq(cs.still_needed(data.item(&"flour")), 25, "flour progress kept")


func test_upgrades_and_research_gates():
	var w := World.new(data)
	var reach := w.player.reach
	_finish(w, &"first_harvest")
	assert_eq(w.player.reach, reach + ContractSystem.REACH_PER, "first harvest: longer reach")
	var pipes := data.research_def(&"pipes")
	assert_false(w.research.is_available(pipes), "pipes wait for the bakery contract")
	_finish(w, &"flour")
	assert_gt(w.player.speed, Player.SPEED)
	_finish(w, &"bakery")
	assert_true(w.research.is_available(pipes))
	var w2 := World.new(data)
	assert_true(SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w)))).ok)
	assert_eq(w2.player.reach, w.player.reach, "upgrades come back with the save")
	assert_true(w2.contracts.finished.has(&"bakery"))


func test_old_linear_saves_load():
	var w := World.new(data)
	var d := SaveGame.to_dict(w)
	d["format"] = 23
	d["contracts"] = {"done": 2, "delivered": {"bran": 4}}
	var w2 := World.new(data)
	assert_true(SaveGame.load_into(w2, d).ok)
	assert_true(w2.contracts.finished.has(&"first_harvest") and w2.contracts.finished.has(&"flour"))
	assert_eq(w2.contracts.active().id, &"pig_feed", "the third contract, with its progress")
	assert_eq(w2.contracts.delivered_to(w2.contracts.active()).get(&"bran"), 4)
