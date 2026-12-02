extends GutTest
## Early logistics: machines output onto belts, chutes feed belts into machines.

var w: World
var wheat: ItemDef
var flour: ItemDef


func before_each() -> void:
	w = World.new(null, 1)
	wheat = w.data.item(&"wheat")
	flour = w.data.item(&"flour")


func _run(ticks: int) -> void:
	for i in ticks:
		w.step()


func test_front_edge_of_a_2x2_facing_east():
	var mill := w.place(w.data.building(&"hand_mill"), Vector2i(0, 0), Facing.EAST)
	var e := PortSystem.front_edge(mill)
	assert_eq(e, [[Vector2i(1, 0), Vector2i(2, 0)], [Vector2i(1, 1), Vector2i(2, 1)]])


func test_machine_pushes_products_onto_a_belt_at_its_front():
	var mill := w.place(w.data.building(&"hand_mill"), Vector2i(0, 0), Facing.EAST)
	for y in range(-1, 4):
		w.place(w.data.building(&"belt"), Vector2i(2, y), Facing.SOUTH)
	w.step()
	mill.machine.output.insert(flour, 3)
	_run(PortSystem.OUT_EVERY * 4)
	assert_eq(mill.machine.output.count(flour), 0, "all pushed out")
	assert_eq(w.belts.item_count(), 3)


func test_no_belt_no_push():
	var mill := w.place(w.data.building(&"hand_mill"), Vector2i(0, 0), Facing.EAST)
	w.place(w.data.building(&"belt"), Vector2i(-1, 0), Facing.SOUTH)  # Behind it, not in front.
	w.step()
	mill.machine.output.insert(flour, 3)
	_run(PortSystem.OUT_EVERY * 4)
	assert_eq(mill.machine.output.count(flour), 3)


func test_chute_feeds_a_belt_into_a_machine():
	# Belt runs east into a chute at (3, 0), which drops into the mill at (4, 0).
	for x in 3:
		w.place(w.data.building(&"belt"), Vector2i(x, 0), Facing.EAST)
	assert_not_null(w.place(w.data.building(&"chute"), Vector2i(3, 0), Facing.EAST), "chutes are available from the start")
	var mill := w.place(w.data.building(&"hand_mill"), Vector2i(4, 0), Facing.EAST)
	w.step()
	for k in 3:
		assert_true(w.belts.add_item(Vector2i(k, 0), 0, wheat, 128))
	w.belts.add_item(Vector2i(0, 0), 1, w.data.item(&"corn"), 128)
	_run(SimClock.TICK_RATE * 4)
	assert_eq(mill.machine.input.count(wheat), 3, "wheat went in")
	assert_eq(w.belts.item_count(), 1, "corn isn't an ingredient: it waits on the belt")


func test_inserters_need_research():
	var w2 := World.new(null, 1)
	assert_false(w2.research.is_building_unlocked(w2.data.building(&"inserter")))
	assert_null(w2.place(w2.data.building(&"inserter"), Vector2i(0, 0), 0))


func test_co_products_leave_by_the_back():
	var mill := w.place(w.data.building(&"hand_mill"), Vector2i(0, 0), Facing.EAST)
	for y in range(-1, 4):
		w.place(w.data.building(&"belt"), Vector2i(2, y), Facing.SOUTH)
		w.place(w.data.building(&"belt"), Vector2i(-1, y), Facing.SOUTH)
	w.step()
	var bran := w.data.item(&"bran")
	mill.machine.output.insert(flour, 3)
	mill.machine.output.insert(bran, 2)
	_run(PortSystem.OUT_EVERY * 6)
	assert_eq(mill.machine.output.total(), 0)
	var front := 0
	var back := 0
	for e: Array in w.belts.all_items():
		if e[0].x == 2:
			assert_eq(e[3], flour, "only flour out the front")
			front += 1
		else:
			assert_eq(e[3], bran, "only bran out the back")
			back += 1
	assert_eq([front, back], [3, 2])


func test_without_a_back_belt_co_products_wait():
	var mill := w.place(w.data.building(&"hand_mill"), Vector2i(0, 0), Facing.EAST)
	for y in range(-1, 4):
		w.place(w.data.building(&"belt"), Vector2i(2, y), Facing.SOUTH)
	w.step()
	mill.machine.output.insert(w.data.item(&"bran"), 2)
	_run(PortSystem.OUT_EVERY * 6)
	assert_eq(mill.machine.output.total(), 2, "bran backs up: the co-product needs its own way out")
