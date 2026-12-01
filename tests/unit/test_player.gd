extends GutTest
## The farmer: walking, what stops them, reach, hand crafting and saving.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)


func _walk(dir: Vector2, ticks: int) -> void:
	w.player.move_input = dir
	for i in ticks:
		w.step()
	w.player.move_input = Vector2.ZERO


func test_starts_at_the_origin_and_walks_at_its_speed():
	var start := w.player.position
	assert_eq(w.player.tile(), Vector2i.ZERO)
	_walk(Vector2.RIGHT, SimClock.TICK_RATE)  # One game second.
	assert_almost_eq(w.player.position.x - start.x, Player.SPEED * TileGrid.TILE_SIZE, 0.5)
	assert_eq(w.player.position.y, start.y)
	assert_eq(w.player.facing, Vector2.RIGHT)


func test_diagonal_walking_is_not_faster():
	var start := w.player.position
	_walk(Vector2(1, 1), SimClock.TICK_RATE)
	assert_almost_eq(start.distance_to(w.player.position), Player.SPEED * TileGrid.TILE_SIZE, 1.0)


func test_solid_buildings_block_but_belts_do_not():
	w.buildings.place(data.building(&"chest"), Vector2i(3, 0), Facing.NORTH)
	_walk(Vector2.RIGHT, SimClock.TICK_RATE)
	assert_lt(w.player.position.x, 3 * TileGrid.TILE_SIZE, "stopped at the chest")
	w.buildings.remove_at(Vector2i(3, 0))
	w.buildings.place(data.building(&"belt"), Vector2i(3, 0), Facing.EAST)
	_walk(Vector2.RIGHT, SimClock.TICK_RATE)
	assert_gt(w.player.position.x, 4 * TileGrid.TILE_SIZE, "walked over the belt")


func test_slides_along_walls():
	w.buildings.place(data.building(&"chest"), Vector2i(1, 0), Facing.NORTH)
	_walk(Vector2(1, 1), 30)
	assert_gt(w.player.position.y, TileGrid.TILE_SIZE, "kept going down while the wall blocked going right")


func test_can_walk_out_of_a_building_put_on_top_of_them():
	w.buildings.place(data.building(&"chest"), Vector2i(0, 0), Facing.NORTH)
	_walk(Vector2.LEFT, 30)
	assert_lt(w.player.position.x, 0.0)


func test_water_blocks_walking():
	var water := Vector2i.ZERO
	for x in range(20, 400):
		if w.terrain.ground_at(Vector2i(x, 0)) == Terrain.Ground.WATER:
			water = Vector2i(x, 0)
			break
	assert_ne(water, Vector2i.ZERO, "found water east of the start")
	w.player.teleport(TileGrid.tile_center(water - Vector2i(3, 0)))
	_walk(Vector2.RIGHT, SimClock.TICK_RATE * 3)
	assert_lt(w.player.position.x, water.x * TileGrid.TILE_SIZE, "stopped at the shore")


func test_reach():
	assert_true(w.player.can_reach(Vector2i(5, 5)))
	assert_false(w.player.can_reach(Vector2i(20, 0)))
	w.player.teleport(TileGrid.tile_center(Vector2i(20, 0)))
	assert_true(w.player.can_reach(Vector2i(20, 0)))


func test_gathering_out_of_reach_does_nothing():
	var tree := Vector2i.ZERO
	for r in range(20, 400):
		if w.terrain.deposit_at(Vector2i(r, r)) == Terrain.Deposit.TREES:
			tree = Vector2i(r, r)
			break
	assert_false(w.gathering.start(w, tree), "too far")
	w.player.teleport(TileGrid.tile_center(tree))
	assert_true(w.gathering.start(w, tree))
	w.player.teleport(Vector2.ZERO)  # Walked away mid-chop.
	w.step()
	assert_null(w.gathering.target)


func test_hand_crafting_takes_ingredients_and_makes_products():
	var logs := data.item(&"log")
	var planks := data.recipe(&"saw_planks")
	assert_true(planks.by_hand)
	assert_true(data.hand_recipes().has(planks))
	w.pockets.insert(logs, 3)
	assert_eq(w.player.can_craft_count(planks), 3)
	assert_eq(w.player.queue_craft(planks, 2), 2)
	assert_eq(w.pockets.count(logs), 1, "ingredients taken when queued")
	var out := planks.outputs[0]
	for i in Player.craft_ticks(planks) - 1:
		w.step()
	assert_eq(w.pockets.count(out.item), 0, "not done yet")
	w.step()
	assert_eq(w.pockets.count(out.item), out.amount)
	for i in Player.craft_ticks(planks):
		w.step()
	assert_eq(w.pockets.count(out.item), out.amount * 2)
	assert_true(w.player.queue.is_empty())


func test_hand_crafting_is_slower_than_a_workbench():
	var r := data.recipe(&"saw_planks")
	assert_gt(Player.craft_ticks(r), r.ticks())


func test_cannot_queue_without_ingredients():
	assert_eq(w.player.queue_craft(data.recipe(&"saw_planks"), 5), 0)
	assert_true(w.player.queue.is_empty())


func test_cancelling_gives_ingredients_back():
	var logs := data.item(&"log")
	w.pockets.insert(logs, 2)
	w.player.queue_craft(data.recipe(&"saw_planks"), 2)
	for i in 10:
		w.step()
	assert_true(w.player.cancel_craft(0))
	assert_eq(w.player.craft_progress, 0, "next one starts fresh")
	assert_eq(w.pockets.count(logs), 1)
	assert_eq(w.player.queue.size(), 1)


func test_finished_craft_waits_for_room():
	var r := data.recipe(&"saw_planks")
	w.pockets.insert(data.item(&"log"), 1)
	w.player.queue_craft(r, 1)
	w.pockets.clear()
	var bread := data.item(&"bread")
	w.pockets.insert(bread, bread.stack_size * w.pockets.size())
	for i in Player.craft_ticks(r) + 5:
		w.step()
	assert_eq(w.player.queue.size(), 1, "stalled, products kept")
	w.pockets.remove(bread, bread.stack_size)
	w.step()
	assert_true(w.player.queue.is_empty())
	assert_gt(w.pockets.count(r.outputs[0].item), 0)


func test_player_survives_save_and_load():
	w.pockets.insert(data.item(&"log"), 2)
	w.player.queue_craft(data.recipe(&"saw_planks"), 2)
	for i in 7:
		w.step()
	w.player.teleport(Vector2(123.5, -456.25))
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	assert_eq(w2.player.position, Vector2(123.5, -456.25))
	assert_eq(w2.player.queue.size(), 2)
	assert_eq(w2.player.craft_progress, 7)


func test_format_11_saves_put_the_farmer_at_the_start():
	var d := SaveGame.to_dict(w)
	d["format"] = 11
	d.erase("player")
	var w2 := World.new(data, 1)
	w2.player.teleport(Vector2(999, 999))
	var report := SaveGame.load_into(w2, d)
	assert_true(report.ok, report.error)
	assert_eq(w2.player.tile(), Vector2i.ZERO)
	assert_true(w2.player.queue.is_empty())
