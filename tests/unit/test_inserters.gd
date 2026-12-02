extends GutTest

var data: GameData
var wheat: ItemDef
var flour: ItemDef


func before_all() -> void:
	data = GameData.load_default()
	wheat = data.item(&"wheat")
	flour = data.item(&"flour")


func _place(w: World, id: StringName, tile: Vector2i, facing := Facing.NORTH) -> PlacedBuilding:
	var b := w.buildings.place(data.building(id), tile, facing)
	assert_not_null(b, "%s at %s" % [id, tile])
	return b


func _run(w: World, ticks: int) -> void:
	for i in ticks:
		w.step()


func test_chest_to_chest():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var a := _place(w, &"chest", Vector2i(0, 0))
	_place(w, &"inserter", Vector2i(1, 0), Facing.EAST)
	var b := _place(w, &"chest", Vector2i(2, 0))
	a.inventory.insert(wheat, 5)
	_run(w, 600)
	assert_eq(a.inventory.total(), 0)
	assert_eq(b.inventory.count(wheat), 5)


func test_one_item_per_cycle():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var a := _place(w, &"chest", Vector2i(0, 0))
	var ins := _place(w, &"inserter", Vector2i(1, 0), Facing.EAST)
	var b := _place(w, &"chest", Vector2i(2, 0))
	a.inventory.insert(wheat, 50)
	var swing := ins.def.swing_ticks()
	# Pick (1 tick) + out (swing) + drop (1) + back (swing) per item.
	_run(w, 10 * (2 * swing + 2))
	assert_eq(b.inventory.count(wheat), 10)


func test_does_not_pick_without_somewhere_to_drop():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var a := _place(w, &"chest", Vector2i(0, 0))
	var ins := _place(w, &"inserter", Vector2i(1, 0), Facing.EAST)
	a.inventory.insert(wheat, 5)
	_run(w, 120)
	assert_eq(a.inventory.total(), 5)
	assert_null(ins.hand)


func test_waits_when_target_chest_is_full():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var a := _place(w, &"chest", Vector2i(0, 0))
	var ins := _place(w, &"inserter", Vector2i(1, 0), Facing.EAST)
	var b := _place(w, &"chest", Vector2i(2, 0))
	b.inventory.insert(flour, 16 * flour.stack_size)  # Full.
	a.inventory.insert(wheat, 5)
	_run(w, 300)
	assert_eq(a.inventory.total(), 5, "nothing taken while there's no room")
	assert_null(ins.hand)


func test_belt_to_chest():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	# The belt ends at the pick-up tile, so items wait there for the arm.
	for x in 2:
		_place(w, &"belt", Vector2i(x, 0), Facing.EAST)
	_place(w, &"inserter", Vector2i(1, 1), Facing.SOUTH)  # Takes from (1,0), drops to (1,2).
	var chest := _place(w, &"chest", Vector2i(1, 2))
	for i in 3:
		w.belts.add_item(Vector2i(0, 0), i % 2, wheat, 40 + i * 64)
	_run(w, 900)
	assert_eq(chest.inventory.count(wheat), 3)
	assert_eq(w.belts.item_count(), 0)


func test_chest_to_belt_drops_on_the_far_lane():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var chest := _place(w, &"chest", Vector2i(1, 2))
	_place(w, &"inserter", Vector2i(1, 1), Facing.NORTH)  # Takes from (1,2), drops on (1,0).
	for x in 6:
		_place(w, &"belt", Vector2i(x, 0), Facing.EAST)
	chest.inventory.insert(flour, 3)
	_run(w, 300)
	var line := w.belts.spot_at(Vector2i(0, 0)).line
	# Inserter is south of an east belt; the far lane is the north one = left.
	assert_eq(line.lanes[BeltLine.LEFT].count(), 3)
	assert_eq(line.lanes[BeltLine.RIGHT].count(), 0)


func test_belt_to_belt():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	for x in 3:
		_place(w, &"belt", Vector2i(x, 0), Facing.EAST)
	_place(w, &"inserter", Vector2i(1, 1), Facing.SOUTH)
	for x in 3:
		_place(w, &"belt", Vector2i(x, 2), Facing.WEST)
	w.belts.add_item(Vector2i(0, 0), BeltLine.LEFT, wheat)
	_run(w, 600)
	var lower := w.belts.spot_at(Vector2i(0, 2)).line
	assert_eq(lower.item_count(), 1)
	assert_eq(w.belts.all_items()[0][0], Vector2i(0, 2))


func test_inserter_mid_swing_survives_save_and_load():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var a := _place(w, &"chest", Vector2i(0, 0))
	var ins := _place(w, &"inserter", Vector2i(1, 0), Facing.EAST)
	var b := _place(w, &"chest", Vector2i(2, 0))
	a.inventory.insert(wheat, 4)
	_run(w, 10)
	assert_eq(ins.phase, InserterSystem.OUT)
	var w2 := World.new(data)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	var ins2 := w2.buildings.building_at(Vector2i(1, 0))
	assert_eq(ins2.phase, ins.phase)
	assert_eq(ins2.progress, ins.progress)
	assert_eq(ins2.hand, wheat)
	_run(w, 400)
	_run(w2, 400)
	assert_eq(w2.buildings.building_at(Vector2i(2, 0)).inventory.count(wheat), b.inventory.count(wheat))


func test_arm_position_runs_zero_to_one_and_back():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var ins := _place(w, &"inserter", Vector2i(0, 0))
	assert_eq(InserterSystem.arm_position(ins), 0.0)
	ins.phase = InserterSystem.OUT
	ins.progress = ins.def.swing_ticks() / 2
	assert_almost_eq(InserterSystem.arm_position(ins), 0.5, 0.05)
	ins.phase = InserterSystem.DROPPING
	assert_eq(InserterSystem.arm_position(ins), 1.0)


func test_belt_take_and_peek():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	for x in 2:
		_place(w, &"belt", Vector2i(x, 0), Facing.EAST)
	w.belts.add_item(Vector2i(0, 0), BeltLine.RIGHT, wheat, 200)
	w.belts.add_item(Vector2i(0, 0), BeltLine.LEFT, flour, 100)
	w.belts.add_item(Vector2i(1, 0), BeltLine.LEFT, flour, 100)
	assert_eq(w.belts.peek(Vector2i(0, 0)), wheat, "the one furthest along")
	assert_eq(w.belts.take(Vector2i(0, 0)), wheat)
	assert_eq(w.belts.take(Vector2i(0, 0)), flour)
	assert_null(w.belts.take(Vector2i(0, 0)))
	assert_eq(w.belts.item_count(), 1)
