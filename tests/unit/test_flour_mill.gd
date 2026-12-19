extends GutTest
## Flour mill (M13): a tempering bin dampens wheat with water from a back pipe;
## break rolls crack it; a plansifter sends middlings out the front and bran
## out the back; reduction rolls grind the middlings; a second plansifter sifts
## them into flour (front) and millfeed (back). Millfeed feeds the cows.

const BUILDINGS := [&"tempering_bin", &"break_rolls", &"plansifter", &"reduction_rolls"]

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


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


func test_tempering_needs_water_at_the_back():
	var bin := _station(&"tempering_bin", Vector2i(0, 0))
	_give(bin, &"wheat", 10)
	_run(data.recipe(&"temper_wheat").time + 1.0)
	assert_eq(_count(bin, &"tempered_wheat"), 0, "no water, no tempering")
	assert_string_contains(w.machines.idle_reason(bin), "Water")
	_tank(Vector2i(-2, 0), &"water", 400.0)
	_run(data.recipe(&"temper_wheat").time + 1.0)
	assert_eq(_count(bin, &"tempered_wheat"), 10)


func test_rolls_and_sifters_take_wheat_to_flour():
	var brk := _station(&"break_rolls", Vector2i(0, 0))
	_give(brk, &"tempered_wheat", 10)
	_run(data.recipe(&"break_wheat").time * 2.0 + 0.5)
	assert_eq(_count(brk, &"break_stock"), 10)

	var sifter := _station(&"plansifter", Vector2i(0, 4))
	assert_eq(w.machines.recipe_for(sifter), data.recipe(&"sift_break_stock"), "break sifting is the default")
	_give(sifter, &"break_stock", 10)
	_run(data.recipe(&"sift_break_stock").time + 0.5)
	assert_eq(_count(sifter, &"middlings"), 9)
	assert_eq(_count(sifter, &"bran"), 1)

	var red := _station(&"reduction_rolls", Vector2i(4, 0))
	_give(red, &"middlings", 9)
	_run(data.recipe(&"reduce_middlings").time + 0.5)
	assert_eq(_count(red, &"reduced_stock"), 9)

	var sifter2 := _station(&"plansifter", Vector2i(4, 4))
	w.machines.set_recipe(sifter2, data.recipe(&"sift_reduced_stock"))
	_give(sifter2, &"reduced_stock", 9)
	_run(data.recipe(&"sift_reduced_stock").time + 0.5)
	assert_eq(_count(sifter2, &"flour"), 8)
	assert_eq(_count(sifter2, &"millfeed"), 1)


func test_the_mill_beats_the_grinder_and_loses_nothing():
	# Follow 10 wheat through the whole mill: 8 flour + 1 bran + 1 millfeed.
	var temper := data.recipe(&"temper_wheat")
	var sift1 := data.recipe(&"sift_break_stock")
	var sift2 := data.recipe(&"sift_reduced_stock")
	assert_eq(temper.inputs[0].amount, temper.outputs[0].amount, "tempering keeps every kernel")
	assert_eq(sift1.outputs[0].amount + sift1.outputs[1].amount, sift1.inputs[0].amount, "break sifting loses nothing")
	assert_eq(sift2.outputs[0].amount + sift2.outputs[1].amount, sift2.inputs[0].amount, "flour sifting loses nothing")
	var flour_per_wheat := float(sift1.outputs[0].amount) / sift1.inputs[0].amount * sift2.outputs[0].amount / sift2.inputs[0].amount
	var grinder := data.recipe(&"mill_wheat")
	assert_gt(flour_per_wheat, float(grinder.outputs[0].amount) / grinder.inputs[0].amount, "more flour per wheat than the grinder")
	assert_almost_eq(flour_per_wheat, 0.8, 0.001)
	assert_lt(_value(temper.inputs), _value(sift2.outputs) * 10.0 / 9.0, "worth milling")


func test_sifters_send_bran_and_millfeed_out_the_back():
	for pick: Array in [[&"sift_break_stock", &"break_stock", 10, &"middlings", &"bran"], [&"sift_reduced_stock", &"reduced_stock", 9, &"flour", &"millfeed"]]:
		w = World.new(data, 42)
		w.research.unlock_everything()
		w.economy.money = 1_000_000
		var s := _station(&"plansifter", Vector2i(0, 0))
		_place(&"belt", Vector2i(-1, 0), Facing.NORTH)
		_place(&"belt", Vector2i(2, 0))
		_place(&"belt", Vector2i(3, 0))
		w.machines.set_recipe(s, data.recipe(pick[0]))
		_give(s, pick[1], pick[2])
		_run(data.recipe(pick[0]).time + 3.0)
		assert_gt(_on_belts(pick[3]), 0, "%s goes out the front" % pick[3])
		assert_gt(_on_belts(pick[4]), 0, "%s goes out the back" % pick[4])
		for e: Array in w.belts.all_items():
			var item := e[3] as ItemDef
			var tile: Vector2i = e[0]
			if item.id == pick[4]:
				assert_eq(tile.x, -1, "%s only on the back belt" % pick[4])
			elif item.id == pick[3]:
				assert_gt(tile.x, 1, "%s only on the front belt" % pick[3])


func test_wheat_runs_from_tempering_bin_to_break_sifter_by_belt():
	# Tempering bin (water behind) -> belt -> chute -> break rolls -> belt -> chute -> plansifter -> belt.
	var bin := _station(&"tempering_bin", Vector2i(0, 0))
	_tank(Vector2i(-2, 0), &"water", 1000.0)
	_give(bin, &"wheat", 10)
	_place(&"belt", Vector2i(2, 0))
	_place(&"chute", Vector2i(3, 0))
	var brk := _station(&"break_rolls", Vector2i(4, 0))
	_place(&"belt", Vector2i(6, 0))
	_place(&"chute", Vector2i(7, 0))
	var sifter := _station(&"plansifter", Vector2i(8, 0))
	_place(&"belt", Vector2i(10, 0))
	_place(&"belt", Vector2i(11, 0))
	_run(30.0)
	assert_eq(_count(bin, &"tempered_wheat") + _count(brk, &"break_stock"), 0, "nothing left waiting")
	assert_eq(_on_belts(&"middlings") + _count(sifter, &"middlings"), 9, "10 wheat became 9 middlings")
	assert_eq(_count(sifter, &"bran"), 1, "and 1 bran (no back belt here)")


func test_cows_eat_millfeed():
	var barn := _station(&"cattle_barn", Vector2i(0, 0))
	var r := data.recipe(&"cows_millfeed")
	assert_true(data.recipes_for(data.building(&"cattle_barn")).has(r), "the cattle barn can pick millfeed")
	assert_ne(data.recipes_for(data.building(&"cattle_barn"))[0], r, "the grain recipe stays the default")
	w.machines.set_recipe(barn, r)
	_give(barn, &"millfeed", 8)
	_tank(Vector2i(-2, 0), &"water", 400.0)
	_run(r.time + 1.0)
	assert_eq(_count(barn, &"manure"), 2, "the cows ate")
	var milk := 0.0
	for f in r.fluid_outputs:
		milk += f.amount * f.fluid.value
	assert_gt(milk, _value(r.inputs), "millfeed turns into more milk value than it costs")


func test_flour_mill_research_and_tab():
	var r := data.research_def(&"flour_mill")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"pipes")), "after Pipes (the bin needs water by pipe)")
	for id: StringName in BUILDINGS:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
		assert_eq(data.building(id).category, &"mills")
	assert_eq(r.unlocks_recipes.size(), 6)
	assert_true(data.building(&"tempering_bin").fluid_ports, "water by pipe")
	assert_true(data.building(&"plansifter").back_output, "bran and millfeed out the back")
	for id: StringName in BUILDINGS:
		assert_true(data.buildings_in(&"mills").has(data.building(id)), "%s on the Mills tab" % id)
	var titles := []
	for t in GameData.CATEGORIES:
		titles.append(t[1])
	assert_true(titles.has("Mills"))
	assert_eq(data.problems(), PackedStringArray())


func test_flour_mill_stays_locked_until_researched():
	var fresh := World.new(data, 7)
	assert_false(fresh.research.is_building_unlocked(data.building(&"plansifter")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"cows_millfeed")))


func test_plansifter_saves_its_recipe():
	var s := _station(&"plansifter", Vector2i(0, 0))
	w.machines.set_recipe(s, data.recipe(&"sift_reduced_stock"))
	_run(1.0)
	var loaded := World.new(data, 42)
	var report := SaveGame.load_into(loaded, SaveGame.to_dict(w))
	assert_true(report.ok, report.error)
	var b: PlacedBuilding = loaded.buildings.building_at(Vector2i(0, 0))
	assert_not_null(b)
	assert_eq(b.def, data.building(&"plansifter"))
	assert_eq(loaded.machines.recipe_for(b), data.recipe(&"sift_reduced_stock"))
