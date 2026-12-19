extends GutTest
## Corn dry mill (M13): the tempering bin dampens corn; a degerminator sends
## tail stock (clean endosperm) out the front and through stock (germ and hull)
## out the back; a gravity table splits through stock into germ (front) and
## hominy feed (back); a plansifter sorts tail stock into corn grits (front) and
## corn flour (back); reduction rolls can grind grits into flour.

const BUILDINGS := [&"degerminator", &"gravity_table"]
const RECIPES := [&"temper_corn", &"degerminate_corn", &"table_through_stock", &"sift_tail_stock", &"grind_grits", &"cows_hominy_feed"]

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = _fresh_world()


func _fresh_world() -> World:
	var world := World.new(data, 42)
	world.research.unlock_everything()
	world.economy.money = 1_000_000
	return world


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


## A 2x2 tank whose top-left tile is `at`, filled with `fid` (never running dry).
func _tank(at: Vector2i, fid: StringName, amount: float) -> void:
	assert_not_null(w.buildings.place(data.building(&"tank"), at, Facing.NORTH), "tank placed")
	var net := w.fluids.network_at(at)
	net.budget = 1e9
	net.add(data.fluid(fid), amount)


func _station(id: StringName, at: Vector2i, facing := Facing.EAST) -> PlacedBuilding:
	var b := w.buildings.place(data.building(id), at, facing)
	assert_not_null(b, "%s placed" % id)
	return b


func _place(id: StringName, at: Vector2i, facing := Facing.EAST) -> void:
	assert_not_null(w.buildings.place(data.building(id), at, facing), "%s placed at %s" % [id, at])


func _count(b: PlacedBuilding, id: StringName) -> int:
	return b.machine.output.count(data.item(id))


func _give(b: PlacedBuilding, id: StringName, n: int) -> void:
	b.machine.input.insert(data.item(id), n)


func _on_belts(id: StringName) -> int:
	var n := 0
	for e: Array in w.belts.all_items():
		if (e[3] as ItemDef).id == id:
			n += 1
	return n


func _value(amounts: Array[ItemAmount]) -> float:
	var v := 0.0
	for a in amounts:
		v += a.amount * a.item.value
	return v


func _total(amounts: Array[ItemAmount]) -> int:
	var n := 0
	for a in amounts:
		n += a.amount
	return n


func test_tempering_bin_can_pick_corn_with_water_at_the_back():
	var bin := _station(&"tempering_bin", Vector2i(0, 0))
	var r := data.recipe(&"temper_corn")
	assert_true(data.recipes_for(data.building(&"tempering_bin")).has(r), "the bin can pick corn")
	assert_eq(w.machines.recipe_for(bin), data.recipe(&"temper_wheat"), "wheat stays the default")
	w.machines.set_recipe(bin, r)
	_give(bin, &"corn", 10)
	_run(r.time + 1.0)
	assert_eq(_count(bin, &"tempered_corn"), 0, "no water, no tempering")
	assert_string_contains(w.machines.idle_reason(bin), "Water")
	_tank(Vector2i(-2, 0), &"water", 400.0)
	_run(r.time + 1.0)
	assert_eq(_count(bin, &"tempered_corn"), 10)


func test_each_machine_makes_what_it_should():
	var deg := _station(&"degerminator", Vector2i(0, 0))
	_give(deg, &"tempered_corn", 10)
	_run(data.recipe(&"degerminate_corn").time + 0.5)
	assert_eq(_count(deg, &"tail_stock"), 7)
	assert_eq(_count(deg, &"through_stock"), 3)

	var table := _station(&"gravity_table", Vector2i(0, 4))
	_give(table, &"through_stock", 6)
	_run(data.recipe(&"table_through_stock").time + 0.5)
	assert_eq(_count(table, &"germ"), 2)
	assert_eq(_count(table, &"hominy_feed"), 4)

	var sifter := _station(&"plansifter", Vector2i(5, 0))
	w.machines.set_recipe(sifter, data.recipe(&"sift_tail_stock"))
	_give(sifter, &"tail_stock", 7)
	_run(data.recipe(&"sift_tail_stock").time + 0.5)
	assert_eq(_count(sifter, &"corn_grits"), 5)
	assert_eq(_count(sifter, &"corn_flour"), 2)

	var red := _station(&"reduction_rolls", Vector2i(5, 4))
	assert_eq(w.machines.recipe_for(red), data.recipe(&"reduce_middlings"), "middlings stay the default")
	w.machines.set_recipe(red, data.recipe(&"grind_grits"))
	_give(red, &"corn_grits", 5)
	_run(data.recipe(&"grind_grits").time + 0.5)
	assert_eq(_count(red, &"corn_flour"), 5)


func test_the_dry_mill_loses_nothing_and_beats_the_grinder():
	for id: StringName in [&"temper_corn", &"degerminate_corn", &"table_through_stock", &"sift_tail_stock", &"grind_grits"]:
		var r := data.recipe(id)
		assert_eq(_total(r.outputs), _total(r.inputs), "%s keeps every piece" % id)
	# Follow 10 corn through: 5 grits + 2 corn flour + 1 germ + 2 hominy feed.
	var deg := data.recipe(&"degerminate_corn")
	var table := data.recipe(&"table_through_stock")
	var sift := data.recipe(&"sift_tail_stock")
	var per_10_corn := _value(sift.outputs) + _value(table.outputs) * deg.outputs[1].amount / table.inputs[0].amount
	assert_almost_eq(per_10_corn, 25.0 + 6.0 + 3.0 + 4.0, 0.01)
	var hammer := data.recipe(&"hammer_corn")
	assert_gt(per_10_corn, _value(hammer.outputs) * 10.0 / hammer.inputs[0].amount, "and worth more than hammermilling it")
	var grinder := data.recipe(&"mill_corn")
	var grinder_per_10 := _value(grinder.outputs) * 10.0 / grinder.inputs[0].amount
	assert_gt(per_10_corn, grinder_per_10, "worth more than grinding the corn into meal")
	assert_gt(data.item(&"corn_grits").value, data.item(&"corn_flour").value, "grits are the prize")


func test_degerminator_sends_through_stock_out_the_back():
	# Facing east, the 2x3 degerminator becomes 3 wide and 2 tall.
	var deg := _station(&"degerminator", Vector2i(0, 0))
	_place(&"belt", Vector2i(-1, 0), Facing.NORTH)
	_place(&"belt", Vector2i(3, 0))
	_place(&"belt", Vector2i(4, 0))
	_give(deg, &"tempered_corn", 10)
	_run(data.recipe(&"degerminate_corn").time + 4.0)
	assert_gt(_on_belts(&"tail_stock"), 0, "tail stock out the front")
	assert_gt(_on_belts(&"through_stock"), 0, "through stock out the back")
	for e: Array in w.belts.all_items():
		var tile: Vector2i = e[0]
		match (e[3] as ItemDef).id:
			&"through_stock":
				assert_eq(tile.x, -1, "through stock only on the back belt")
			&"tail_stock":
				assert_gt(tile.x, 2, "tail stock only on the front belt")


func test_gravity_table_sends_hominy_feed_out_the_back():
	var table := _station(&"gravity_table", Vector2i(0, 0))
	_place(&"belt", Vector2i(-1, 0), Facing.NORTH)
	_place(&"belt", Vector2i(2, 0))
	_place(&"belt", Vector2i(3, 0))
	_give(table, &"through_stock", 6)
	_run(data.recipe(&"table_through_stock").time + 4.0)
	assert_gt(_on_belts(&"germ"), 0, "germ out the front")
	assert_gt(_on_belts(&"hominy_feed"), 0, "hominy feed out the back")
	for e: Array in w.belts.all_items():
		var tile: Vector2i = e[0]
		if (e[3] as ItemDef).id == &"hominy_feed":
			assert_eq(tile.x, -1, "hominy feed only on the back belt")


func test_corn_runs_from_tempering_bin_to_sifter_by_belt():
	# Bin (water behind) -> belt -> chute -> degerminator -> belt -> chute -> plansifter -> belt.
	var bin := _station(&"tempering_bin", Vector2i(0, 0))
	w.machines.set_recipe(bin, data.recipe(&"temper_corn"))
	_tank(Vector2i(-2, 0), &"water", 1000.0)
	_give(bin, &"corn", 10)
	_place(&"belt", Vector2i(2, 0))
	_place(&"chute", Vector2i(3, 0))
	var deg := _station(&"degerminator", Vector2i(4, 0))
	_place(&"belt", Vector2i(7, 0))
	_place(&"chute", Vector2i(8, 0))
	var sifter := _station(&"plansifter", Vector2i(9, 0))
	w.machines.set_recipe(sifter, data.recipe(&"sift_tail_stock"))
	_place(&"belt", Vector2i(11, 0))
	_place(&"belt", Vector2i(12, 0))
	_run(40.0)
	assert_eq(_count(bin, &"tempered_corn") + _count(deg, &"tail_stock"), 0, "nothing left waiting")
	assert_eq(_count(deg, &"through_stock"), 3, "through stock waits in the degerminator (no back belt here)")
	assert_eq(_on_belts(&"corn_grits") + _count(sifter, &"corn_grits"), 5, "10 corn became 5 grits")
	assert_eq(_count(sifter, &"corn_flour"), 2, "and 2 corn flour (no back belt here)")


func test_dry_mill_germ_goes_to_the_dryer_and_oil_line():
	assert_true(data.recipe(&"dry_germ").inputs[0].item == data.item(&"germ"), "the Dryer dries germ")
	assert_true(data.recipe(&"press_dried_germ").inputs[0].item == data.item(&"dried_germ"), "and the screw press presses it")


func test_cows_eat_hominy_feed():
	var barn := _station(&"cattle_barn", Vector2i(0, 0))
	var r := data.recipe(&"cows_hominy_feed")
	assert_true(data.recipes_for(data.building(&"cattle_barn")).has(r), "the cattle barn can pick hominy feed")
	assert_ne(data.recipes_for(data.building(&"cattle_barn"))[0], r, "the grain recipe stays the default")
	w.machines.set_recipe(barn, r)
	_give(barn, &"hominy_feed", 8)
	_tank(Vector2i(-2, 0), &"water", 400.0)
	_run(r.time + 1.0)
	assert_eq(_count(barn, &"manure"), 2, "the cows ate")
	var milk := 0.0
	for f in r.fluid_outputs:
		milk += f.amount * f.fluid.value
	assert_gt(milk, _value(r.inputs), "hominy feed turns into more milk value than it costs")


func test_corn_dry_mill_research_and_tab():
	var r := data.research_def(&"corn_dry_mill")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"flour_mill")), "after Flour mill (it reuses the bin, sifter and rolls)")
	for id: StringName in BUILDINGS:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
		assert_eq(data.building(id).category, &"mills")
		assert_true(data.building(id).back_output, "%s sends its co-product out the back" % id)
	for id: StringName in RECIPES:
		assert_true(r.unlocks_recipes.has(data.recipe(id)), id)
	assert_eq(data.buildings_in(&"mills").size(), 6)
	assert_eq(data.problems(), PackedStringArray())


func test_corn_dry_mill_stays_locked_until_researched():
	var fresh := World.new(data, 7)
	assert_false(fresh.research.is_building_unlocked(data.building(&"degerminator")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"temper_corn")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"sift_tail_stock")))


func test_degerminator_and_its_contents_survive_a_save():
	var deg := _station(&"degerminator", Vector2i(0, 0))
	_give(deg, &"tempered_corn", 10)
	var bin := _station(&"tempering_bin", Vector2i(0, 4))
	w.machines.set_recipe(bin, data.recipe(&"temper_corn"))
	_run(data.recipe(&"degerminate_corn").time + 0.5)
	var loaded := World.new(data, 42)
	var report := SaveGame.load_into(loaded, SaveGame.to_dict(w))
	assert_true(report.ok, report.error)
	var b: PlacedBuilding = loaded.buildings.building_at(Vector2i(0, 0))
	assert_not_null(b)
	assert_eq(b.def, data.building(&"degerminator"))
	assert_eq(b.machine.output.count(data.item(&"tail_stock")), 7)
	var b2: PlacedBuilding = loaded.buildings.building_at(Vector2i(0, 4))
	assert_eq(loaded.machines.recipe_for(b2), data.recipe(&"temper_corn"))
