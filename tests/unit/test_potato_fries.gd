extends GutTest
## Potato fries (M13, second part of the potato line): a blancher cooks potato
## strips in piped steam, a fryer par-fries the blanched strips in piped fat
## (refined vegetable oil, or beef tallow), and a spiral freezer freezes the
## par-fries, on its own or three times faster with liquid CO2.

const BUILDINGS := [&"blancher", &"fryer", &"spiral_freezer"]
const RECIPES := [&"blanch_strips", &"fry_strips", &"fry_strips_tallow", &"freeze_fries", &"freeze_fries_co2"]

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
	assert_not_null(w.buildings.place(data.building(&"tank"), at, Facing.NORTH), "tank placed at %s" % at)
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


## Items of `id` on belts at tiles with x in [x_from, x_to].
func _on_belts(id: StringName, x_from := -1000, x_to := 1000) -> int:
	var n := 0
	for e: Array in w.belts.all_items():
		var tile: Vector2i = e[0]
		if (e[3] as ItemDef).id == id and tile.x >= x_from and tile.x <= x_to:
			n += 1
	return n


func test_blancher_cooks_strips_in_steam():
	# Facing east the 2x3 blancher is 3 tiles long (x 0..2) and 2 deep (y 0..1).
	var bl := _station(&"blancher", Vector2i(0, 0))
	var r := data.recipe(&"blanch_strips")
	_give(bl, &"potato_strips", 8)
	_run(r.time + 1.0)
	assert_eq(_count(bl, &"blanched_strips"), 0, "no steam, no blanching")
	assert_string_contains(w.machines.idle_reason(bl), "Steam")
	_tank(Vector2i(-2, 0), &"steam", 400.0)
	_place(&"belt", Vector2i(3, 0))
	_place(&"belt", Vector2i(4, 0))
	_run(r.time + 3.0)
	assert_eq(_on_belts(&"blanched_strips") + _count(bl, &"blanched_strips"), 8)
	assert_gt(_on_belts(&"blanched_strips", 3, 10), 0, "blanched strips out the front on a belt")


func test_fryer_par_fries_in_vegetable_oil_by_default():
	var fr := _station(&"fryer", Vector2i(0, 0))
	var r := data.recipe(&"fry_strips")
	assert_eq(data.recipes_for(data.building(&"fryer"))[0], r, "vegetable oil is the default")
	_give(fr, &"blanched_strips", 8)
	_run(r.time + 1.0)
	assert_eq(_count(fr, &"par_fries"), 0, "no oil, no frying")
	assert_string_contains(w.machines.idle_reason(fr), "oil")
	_tank(Vector2i(-2, 0), &"rbd_oil", 400.0)
	_run(r.time + 1.0)
	assert_eq(_count(fr, &"par_fries"), 8)
	var net := w.fluids.network_at(Vector2i(-2, 0))
	assert_lt(net.amount, 400.0, "the strips soak up some oil")
	assert_gt(net.amount, 400.0 - r.fluid_inputs[0].amount * 4.0, "only a little (the fryer keeps a few batches of oil in hand)")


func test_fryer_can_fry_in_beef_tallow():
	var fr := _station(&"fryer", Vector2i(0, 0))
	var r := data.recipe(&"fry_strips_tallow")
	assert_true(data.recipes_for(data.building(&"fryer")).has(r), "click the fryer to pick tallow")
	w.machines.set_recipe(fr, r)
	_give(fr, &"blanched_strips", 8)
	_tank(Vector2i(-2, 0), &"tallow", 400.0)
	_run(r.time + 1.0)
	assert_eq(_count(fr, &"par_fries"), 8, "fries cooked in tallow")
	var veg := _station(&"fryer", Vector2i(0, 6))
	_give(veg, &"blanched_strips", 8)
	_tank(Vector2i(-2, 6), &"tallow", 400.0)
	_run(r.time + 1.0)
	assert_eq(_count(veg, &"par_fries"), 0, "a fryer set for vegetable oil won't take tallow")


func test_both_fats_come_from_the_plant():
	var p := ProductionPlanner.new(data)
	assert_false(p.makers(&"rbd_oil").is_empty(), "the oil refinery makes vegetable oil")
	assert_false(p.makers(&"tallow").is_empty(), "the rendering cooker makes tallow")


func test_spiral_freezer_runs_on_its_own():
	var fz := _station(&"spiral_freezer", Vector2i(0, 0))
	var r := data.recipe(&"freeze_fries")
	assert_eq(data.recipes_for(data.building(&"spiral_freezer"))[0], r, "no CO2 needed by default")
	assert_true(r.fluid_inputs.is_empty())
	_give(fz, &"par_fries", 8)
	_run(r.time * 0.5)
	assert_eq(_count(fz, &"frozen_fries"), 0, "freezing takes a while")
	_run(r.time * 0.5 + 1.0)
	assert_eq(_count(fz, &"frozen_fries"), 8)


func test_liquid_co2_freezes_three_times_faster():
	var slow := data.recipe(&"freeze_fries")
	var fast := data.recipe(&"freeze_fries_co2")
	assert_almost_eq(slow.time / fast.time, 3.0, 0.4, "about three times faster")
	assert_eq(fast.fluid_inputs[0].fluid, data.fluid(&"liquid_co2"))
	var fz := _station(&"spiral_freezer", Vector2i(0, 0))
	w.machines.set_recipe(fz, fast)
	_give(fz, &"par_fries", 8)
	_run(fast.time + 1.0)
	assert_eq(_count(fz, &"frozen_fries"), 0, "no CO2, no quick freeze")
	assert_string_contains(w.machines.idle_reason(fz), "CO2")
	_tank(Vector2i(-2, 0), &"liquid_co2", 400.0)
	_run(fast.time + 1.0)
	assert_eq(_count(fz, &"frozen_fries"), 8, "frozen in a few seconds with CO2")
	assert_false(data.recipe(&"compress_co2") == null, "liquid CO2 comes from the CO2 compressor")


func test_the_whole_line_by_belt():
	# Blancher -> belt -> fryer -> belt -> freezer, fed by chutes. Each 2x3
	# machine faces east (3 long, 2 deep); the freezer is 3x3.
	var bl := _station(&"blancher", Vector2i(0, 0))
	_tank(Vector2i(-2, 0), &"steam", 400.0)
	_give(bl, &"potato_strips", 16)
	_place(&"belt", Vector2i(3, 0))
	_place(&"belt", Vector2i(4, 0))
	_place(&"chute", Vector2i(5, 0))
	var fr := _station(&"fryer", Vector2i(6, 0))
	_tank(Vector2i(6, 2), &"rbd_oil", 400.0)
	_place(&"pipe", Vector2i(5, 1))
	_place(&"pipe", Vector2i(5, 2))
	_place(&"belt", Vector2i(9, 0))
	_place(&"belt", Vector2i(10, 0))
	_place(&"chute", Vector2i(11, 0))
	var fz := _station(&"spiral_freezer", Vector2i(12, 0))
	_run(40.0)
	assert_gt(_count(fz, &"frozen_fries"), 0, "strips in, frozen fries out")
	assert_eq(_count(bl, &"potato_strips"), 0)
	assert_not_null(fr)


func test_fries_are_worth_the_trouble():
	var strips := data.item(&"potato_strips").value
	var blanched := data.item(&"blanched_strips").value
	var par := data.item(&"par_fries").value
	var frozen := data.item(&"frozen_fries").value
	assert_true(strips <= blanched and blanched < par and par < frozen, "each step adds value")
	# 8 frozen fries against 8 strips, after paying for the oil (steam is cheap).
	var oil := data.recipe(&"fry_strips").fluid_inputs[0]
	var gain := 8 * (frozen - strips) - oil.amount * oil.fluid.value
	assert_gt(gain, 8.0 * strips * 0.5, "the fry line adds at least half again")
	assert_eq(data.item(&"frozen_fries").icon, &"fries_bag")
	assert_true(ItemIcons.SHAPES.has(&"fries_bag"))


func test_potato_fries_research_and_tab():
	var r := data.research_def(&"potato_fries")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"potatoes")), "after Potatoes")
	var cost_items := r.cost.map(func(a: ItemAmount) -> StringName: return a.item.id)
	assert_true(cost_items.has(&"potato_strips"), "paid for in strips")
	for id: StringName in BUILDINGS:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
		assert_eq(data.building(id).category, &"potato")
		assert_true(data.building(id).fluid_ports, "%s takes a pipe" % id)
	for id: StringName in RECIPES:
		assert_true(r.unlocks_recipes.has(data.recipe(id)), id)
	assert_eq(data.buildings_in(&"potato").map(func(b: BuildingDef) -> StringName: return b.id).slice(3), BUILDINGS,
			"the back of the plant follows the front (keys 4 to 6)")
	assert_eq(data.problems(), PackedStringArray())


func test_fries_stay_locked_until_researched():
	var fresh := World.new(data, 7)
	for id: StringName in BUILDINGS:
		assert_false(fresh.research.is_building_unlocked(data.building(id)), id)
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"fry_strips_tallow")))


func test_fry_machines_survive_a_save():
	var fr := _station(&"fryer", Vector2i(0, 0))
	w.machines.set_recipe(fr, data.recipe(&"fry_strips_tallow"))
	_give(fr, &"blanched_strips", 5)
	var fz := _station(&"spiral_freezer", Vector2i(0, 4))
	_give(fz, &"par_fries", 3)
	var loaded := World.new(data, 42)
	var report := SaveGame.load_into(loaded, SaveGame.to_dict(w))
	assert_true(report.ok, report.error)
	var b: PlacedBuilding = loaded.buildings.building_at(Vector2i(0, 0))
	assert_eq(b.def, data.building(&"fryer"))
	assert_eq(b.machine.recipe, data.recipe(&"fry_strips_tallow"), "the picked fat is kept")
	assert_eq(b.machine.input.count(data.item(&"blanched_strips")), 5)
	var f: PlacedBuilding = loaded.buildings.building_at(Vector2i(0, 4))
	assert_eq(f.machine.input.count(data.item(&"par_fries")), 3)


func test_planner_finds_the_fry_line():
	var p := ProductionPlanner.new(data)
	assert_eq(p.recipe_for(&"frozen_fries"), data.recipe(&"freeze_fries"))
	assert_eq(p.recipe_for(&"par_fries"), data.recipe(&"fry_strips"))
	assert_eq(p.recipe_for(&"blanched_strips"), data.recipe(&"blanch_strips"))
