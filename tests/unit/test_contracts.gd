extends GutTest

var data: GameData
var wheat: ItemDef


func before_all() -> void:
	data = GameData.load_default()
	wheat = data.item(&"wheat")


func test_contracts_start_at_the_first():
	var w := World.new(data)
	w.research.unlock_everything()
	assert_eq(w.contracts.active().id, &"first_harvest")
	assert_eq(w.contracts.still_needed(wheat), 20)
	assert_eq(w.contracts.still_needed(data.item(&"flour")), 0)


func test_delivering_from_pockets_finishes_and_rewards():
	var w := World.new(data)
	w.research.unlock_everything()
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
	w.pockets.clear()
	w.pockets.insert(wheat, 7)
	assert_eq(w.contracts.deliver_from(w.pockets), 7)
	assert_eq(w.contracts.still_needed(wheat), 13)
	assert_eq(w.pockets.count(wheat), 0)


func test_board_fed_by_inserter_only_takes_what_is_needed():
	var w := World.new(data)
	w.research.unlock_everything()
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
	for c in data.contracts:
		for a in c.requirements:
			w.pockets.insert(a.item, a.amount)
		w.contracts.deliver_from(w.pockets)
	assert_null(w.contracts.active())
	assert_eq(w.contracts.deliver(wheat, 5), 0)
