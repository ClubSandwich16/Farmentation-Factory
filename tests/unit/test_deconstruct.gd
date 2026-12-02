extends GutTest
## Removing buildings gives back what they held; placed buildings can be turned.

var w: World


func before_each() -> void:
	w = World.new(null, 1)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func test_removing_a_belt_returns_its_items():
	var belt := w.data.building(&"belt")
	for x in 3:
		w.place(belt, Vector2i(x, 2), Facing.EAST)
	w.step()
	var wheat := w.data.item(&"wheat")
	assert_true(w.belts.add_item(Vector2i(1, 2), 0, wheat, 64))
	assert_true(w.belts.add_item(Vector2i(1, 2), 1, wheat, 64))
	var have := w.pockets.count(wheat)
	assert_not_null(w.deconstruct(Vector2i(1, 2), w.pockets))
	assert_eq(w.pockets.count(wheat), have + 2, "both items came back")
	assert_null(w.buildings.building_at(Vector2i(1, 2)))


func test_removing_a_machine_returns_ingredients_and_products():
	var mill := w.place(w.data.building(&"hand_mill"), Vector2i(5, 5), 0)
	w.step()
	var wheat := w.data.item(&"wheat")
	var flour := w.data.item(&"flour")
	mill.machine.input.insert(wheat, 3)
	mill.machine.output.insert(flour, 2)
	var have := w.pockets.count(wheat)
	w.deconstruct(Vector2i(5, 5), w.pockets)
	assert_eq(w.pockets.count(wheat), have + 3)
	assert_eq(w.pockets.count(flour), 2)


func test_removing_an_inserter_returns_its_hand():
	var ins := w.place(w.data.building(&"inserter"), Vector2i(8, 8), Facing.EAST)
	ins.hand = w.data.item(&"corn")
	var have := w.pockets.count(ins.hand)
	w.deconstruct(Vector2i(8, 8), w.pockets)
	assert_eq(w.pockets.count(w.data.item(&"corn")), have + 1)


func test_turning_a_placed_inserter():
	var ins := w.place(w.data.building(&"inserter"), Vector2i(8, 8), Facing.EAST)
	assert_true(w.buildings.set_facing(ins, Facing.turn(ins.facing, 1)))
	assert_eq(ins.facing, Facing.SOUTH)
	assert_eq(ins.front_tile(), Vector2i(8, 9), "now drops to the south")


func test_moving_stacks_by_hand():
	var mill := w.place(w.data.building(&"hand_mill"), Vector2i(5, 5), 0)
	w.step()
	var wheat := w.data.item(&"wheat")
	var corn := w.data.item(&"corn")
	assert_false(Storage.hand_accepts(mill, corn), "only the recipe's ingredients")
	assert_eq(Storage.move_into(mill, w.pockets, corn, 5), 0)
	var have := w.pockets.count(wheat)
	assert_eq(Storage.move_into(mill, w.pockets, wheat, 5), 5)
	assert_eq(w.pockets.count(wheat), have - 5)
	assert_eq(Storage.move_out(mill, &"input", wheat, 99, w.pockets), 5, "and back out again")
	var chest := w.place(w.data.building(&"chest"), Vector2i(9, 5), 0)
	assert_eq(Storage.move_into(chest, w.pockets, corn, 3), 3, "chests take anything")
	assert_eq(chest.inventory.count(corn), 3)
	var board := w.place(w.data.building(&"contract_board"), Vector2i(12, 5), 0)
	w.step()
	assert_eq(Storage.move_out(board, &"store", wheat, 1, w.pockets), 0, "boards keep what they're given")
