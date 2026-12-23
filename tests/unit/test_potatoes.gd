extends GutTest
## Potatoes (M13, first part): a new crop and the front of a potato plant. A
## steam peeler takes potatoes and piped steam and sends peeled potatoes out
## the front and peel out the back; a strip cutter cuts peeled potatoes in a
## jet of water into strips (belt) and starchy cutting water (pipe); a starch
## cyclone settles potato starch out of the cutting water and sends clean water
## back out, so it can go round to the cutter again. Pigs eat the peel.

const BUILDINGS := [&"steam_peeler", &"strip_cutter", &"starch_cyclone"]
const RECIPES := [&"peel_potatoes", &"cut_strips", &"recover_starch", &"pigs_potato_peel"]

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


## An empty 2x2 tank to catch a machine's fluid; returns its tile.
func _catch(at: Vector2i) -> Vector2i:
	assert_not_null(w.buildings.place(data.building(&"tank"), at, Facing.NORTH), "catch tank placed at %s" % at)
	return at


func _amount(at: Vector2i, fid: StringName) -> float:
	var net := w.fluids.network_at(at)
	return net.amount if net and net.fluid == data.fluid(fid) else 0.0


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


func test_potatoes_are_a_crop_you_can_plant():
	var crop := data.crop(&"potato")
	assert_not_null(crop)
	assert_eq(crop.item, data.item(&"potato"), "potatoes are planted and harvested as potatoes")
	assert_eq(crop.stage_colors.size(), CropSystem.STAGES)
	var corn := data.crop(&"corn")
	assert_gt(crop.base_yield, corn.base_yield, "more per tile than corn")
	assert_gt(crop.growth_time, corn.growth_time, "but slower")
	assert_gt(crop.season_growth[0], crop.season_growth[2], "a spring crop")
	assert_eq(crop.season_growth[3], 0.0, "dormant in winter")
	assert_true(w.fields.till(Vector2i(0, 0)), "a field")
	w.pockets.insert(data.item(&"potato"), 1)
	assert_true(w.crops.plant(Vector2i(0, 0), crop, w.pockets))
	assert_eq(w.crops.crop_at(Vector2i(0, 0)), crop)


func test_steam_peeler_needs_steam():
	var pe := _station(&"steam_peeler", Vector2i(0, 0))
	var r := data.recipe(&"peel_potatoes")
	_give(pe, &"potato", 10)
	_run(r.time + 1.0)
	assert_eq(_count(pe, &"peeled_potato"), 0, "no steam, no peeling")
	assert_string_contains(w.machines.idle_reason(pe), "Steam")
	_tank(Vector2i(-2, 0), &"steam", 400.0)
	_run(r.time + 1.0)
	assert_eq(_count(pe, &"peeled_potato"), 8)
	assert_eq(_count(pe, &"potato_peel"), 2)


func test_peeler_sends_peel_out_the_back():
	# Facing east the 2x2 peeler's back edge is x = -1: steam pipes into the
	# upper back tile (a tank above-left), the peel leaves on a belt from the lower one.
	var pe := _station(&"steam_peeler", Vector2i(0, 0))
	_tank(Vector2i(-2, -1), &"steam", 400.0)
	_place(&"belt", Vector2i(-1, 1), Facing.WEST)
	_place(&"belt", Vector2i(-2, 1), Facing.WEST)
	_place(&"belt", Vector2i(2, 0))
	_place(&"belt", Vector2i(3, 0))
	_give(pe, &"potato", 10)
	_run(data.recipe(&"peel_potatoes").time + 3.0)
	assert_eq(_on_belts(&"potato_peel", -10, -1), 2, "peel out the back")
	assert_eq(_on_belts(&"peeled_potato", -10, -1), 0, "and nothing else")
	assert_gt(_on_belts(&"peeled_potato", 2, 10), 0, "peeled potatoes out the front")
	assert_eq(_on_belts(&"potato_peel", 2, 10), 0)


func test_strip_cutter_makes_strips_and_cutting_water():
	var cu := _station(&"strip_cutter", Vector2i(0, 0))
	var r := data.recipe(&"cut_strips")
	_give(cu, &"peeled_potato", 8)
	_run(r.time + 1.0)
	assert_eq(_count(cu, &"potato_strips"), 0, "no water, no cutting")
	assert_string_contains(w.machines.idle_reason(cu), "Water")
	_tank(Vector2i(-2, 0), &"water", 400.0)
	_place(&"belt", Vector2i(2, 0))
	_place(&"belt", Vector2i(3, 0))
	var out := _catch(Vector2i(2, 1))
	_run(r.time + 3.0)
	assert_eq(_on_belts(&"potato_strips") + _count(cu, &"potato_strips"), 8)
	assert_gt(_on_belts(&"potato_strips"), 0, "strips out the front on a belt")
	assert_almost_eq(_amount(out, &"cutting_water"), 8.0, 0.5, "cutting water out the front by pipe")


func test_starch_cyclone_settles_starch_and_returns_water():
	var cy := _station(&"starch_cyclone", Vector2i(0, 0))
	var r := data.recipe(&"recover_starch")
	_tank(Vector2i(-2, 0), &"cutting_water", 1000.0)
	var out := _catch(Vector2i(2, 0))
	_run(r.time + 1.0)
	assert_eq(_count(cy, &"potato_starch"), 1)
	assert_almost_eq(_amount(out, &"water"), 14.0, 0.5, "clean water out the front")


func test_cutting_water_goes_round():
	# The cyclone's water is plain water, so it can feed the cutter again:
	# with recovery, a cutter needs only a little fresh water.
	var cut := data.recipe(&"cut_strips")
	var rec := data.recipe(&"recover_starch")
	assert_eq(rec.fluid_inputs[0].fluid, cut.fluid_outputs[0].fluid, "the cyclone takes the cutter's water")
	assert_eq(rec.fluid_outputs[0].fluid, cut.fluid_inputs[0].fluid, "and gives back what the cutter drinks")
	var returned := cut.fluid_outputs[0].amount * rec.fluid_outputs[0].amount / rec.fluid_inputs[0].amount
	assert_gt(returned / cut.fluid_inputs[0].amount, 0.8, "most of the water goes round")
	assert_lt(returned, cut.fluid_inputs[0].amount, "but some leaves with the starch")


func test_a_cutter_and_cyclone_run_in_a_loop():
	# Cutter (fed from a small tank) -> cutting water -> cyclone -> water back into the same tank.
	var cu := _station(&"strip_cutter", Vector2i(0, 0))
	_give(cu, &"peeled_potato", 32)
	_place(&"belt", Vector2i(2, 0))
	_place(&"belt", Vector2i(3, 0))
	_place(&"belt", Vector2i(4, 0))
	# Cutting water: front pipe (2,1) east to the cyclone's back (4,1).
	_place(&"pipe", Vector2i(2, 1))
	_place(&"pipe", Vector2i(3, 1))
	var cy := _station(&"starch_cyclone", Vector2i(4, 1))
	# Water back: cyclone front (6,1) up and round to the cutter's back (-1,0).
	for t: Vector2i in [Vector2i(6, 1), Vector2i(6, 0), Vector2i(6, -1), Vector2i(5, -1), Vector2i(4, -1), Vector2i(3, -1),
			Vector2i(2, -1), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(-1, 0)]:
		_place(&"pipe", t)
	var net := w.fluids.network_at(Vector2i(-1, 0))
	assert_not_null(net)
	net.budget = 1e9
	net.add(data.fluid(&"water"), 20.0)
	_run(30.0)
	var strips := _on_belts(&"potato_strips") + _count(cu, &"potato_strips")
	assert_gt(strips, 16, "the cutter keeps going on recycled water (20 fresh water is enough for only two cuts)")
	assert_gt(_count(cy, &"potato_starch"), 0, "and the cyclone makes starch")


func test_the_line_beats_selling_potatoes_and_feeds_pigs():
	# 10 potatoes: 8 strips + 2 peel, and 8 cutting water -> half a starch.
	var per_10 := 8.0 * data.item(&"potato_strips").value + 2.0 * data.item(&"potato_peel").value \
			+ 0.5 * data.item(&"potato_starch").value
	assert_gt(per_10, 10.0 * data.item(&"potato").value * 1.5, "well worth more than the potatoes")
	assert_eq(data.fluid(&"cutting_water").value, 0.0, "cutting water is for the cyclone, not for sale")
	var barn := _station(&"pig_barn", Vector2i(0, 0))
	var r := data.recipe(&"pigs_potato_peel")
	assert_true(data.recipes_for(data.building(&"pig_barn")).has(r), "the pig barn can pick potato peel")
	assert_ne(data.recipes_for(data.building(&"pig_barn"))[0], r, "the old recipe stays the default")
	w.machines.set_recipe(barn, r)
	_give(barn, &"corn", 4)
	_give(barn, &"potato_peel", 8)
	_tank(Vector2i(-2, 0), &"water", 400.0)
	_run(r.time + 1.0)
	assert_eq(_count(barn, &"market_hog"), 1, "a hog raised on peel")


func test_potatoes_research_and_tab():
	var r := data.research_def(&"potatoes")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"refining")), "after Refining (the peeler needs steam)")
	assert_eq(r.grants.size(), 1)
	assert_eq(r.grants[0].item, data.item(&"potato"), "comes with potatoes to plant")
	for id: StringName in BUILDINGS:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
		assert_eq(data.building(id).category, &"potato")
		assert_true(data.building(id).fluid_ports, "%s takes a pipe" % id)
	for id: StringName in RECIPES:
		assert_true(r.unlocks_recipes.has(data.recipe(id)), id)
	assert_true(data.building(&"steam_peeler").back_output, "peel out the back")
	assert_eq(data.buildings_in(&"potato").map(func(b: BuildingDef) -> StringName: return b.id).slice(0, 3), BUILDINGS, "the front of the plant comes first")
	var titles := []
	for t in GameData.CATEGORIES:
		titles.append(t[1])
	assert_true(titles.has("Potatoes"))
	assert_eq(data.problems(), PackedStringArray())


func test_potatoes_stay_locked_until_researched():
	var fresh := World.new(data, 7)
	assert_false(fresh.research.is_building_unlocked(data.building(&"steam_peeler")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"cut_strips")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"pigs_potato_peel")))


func test_potato_machines_and_fields_survive_a_save():
	var pe := _station(&"steam_peeler", Vector2i(0, 0))
	_give(pe, &"potato", 10)
	assert_true(w.fields.till(Vector2i(0, 4)), "a field")
	w.pockets.insert(data.item(&"potato"), 1)
	assert_true(w.crops.plant(Vector2i(0, 4), data.crop(&"potato"), w.pockets))
	var loaded := World.new(data, 42)
	var report := SaveGame.load_into(loaded, SaveGame.to_dict(w))
	assert_true(report.ok, report.error)
	var b: PlacedBuilding = loaded.buildings.building_at(Vector2i(0, 0))
	assert_not_null(b)
	assert_eq(b.def, data.building(&"steam_peeler"))
	assert_eq(b.machine.input.count(data.item(&"potato")), 10)
	assert_eq(loaded.crops.crop_at(Vector2i(0, 4)), data.crop(&"potato"), "potato fields survive too")


func test_planner_keeps_water_raw_though_the_cyclone_returns_some():
	var p := ProductionPlanner.new(data)
	assert_true(p.makers(&"water").has(data.recipe(&"recover_starch")), "the cyclone does give water back")
	assert_null(p.recipe_for(&"water"), "but water still comes from a pump")
	assert_eq(p.recipe_for(&"potato_starch"), data.recipe(&"recover_starch"))
	assert_eq(p.recipe_for(&"potato_strips"), data.recipe(&"cut_strips"))
