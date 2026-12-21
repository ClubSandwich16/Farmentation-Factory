extends GutTest
## Sugar beets (M13, first part): a new crop, and the front half of a beet
## sugar factory. A washer-slicer cuts beets into cossettes with piped water; a
## diffuser leaches them with water into raw juice (pipe, front) and wet pulp
## (belt, front), optionally with press water recycled into its right side; a
## pulp press squeezes wet pulp into pressed pulp and press water; a pulp dryer
## dries pressed pulp with steam into beet pulp pellets for the cows.

const BUILDINGS := [&"beet_slicer", &"diffuser", &"pulp_press", &"pulp_dryer"]
const RECIPES := [&"slice_beets", &"diffuse_cossettes", &"diffuse_with_press_water", &"press_pulp", &"dry_beet_pulp", &"cows_beet_pulp"]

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


func _on_belts(id: StringName) -> int:
	var n := 0
	for e: Array in w.belts.all_items():
		if (e[3] as ItemDef).id == id:
			n += 1
	return n


func test_sugar_beets_are_a_crop_you_can_plant():
	var crop := data.crop(&"sugar_beet")
	assert_not_null(crop)
	assert_eq(crop.item, data.item(&"sugar_beet"), "beets are planted and harvested as beets")
	assert_eq(crop.stage_colors.size(), CropSystem.STAGES)
	var corn := data.crop(&"corn")
	assert_gt(crop.base_yield, corn.base_yield, "beets give more per tile than corn")
	assert_gt(crop.growth_time, corn.growth_time, "but take longer to grow")
	assert_eq(crop.season_growth[3], 0.0, "dormant in winter")
	assert_true(w.fields.till(Vector2i(0, 0)), "a field")
	w.pockets.insert(data.item(&"sugar_beet"), 1)
	assert_true(w.crops.plant(Vector2i(0, 0), crop, w.pockets))
	assert_eq(w.crops.crop_at(Vector2i(0, 0)), crop)


func test_washer_slicer_needs_water_and_makes_cossettes():
	var sl := _station(&"beet_slicer", Vector2i(0, 0))
	var r := data.recipe(&"slice_beets")
	_give(sl, &"sugar_beet", 10)
	_run(r.time + 1.0)
	assert_eq(_count(sl, &"cossettes"), 0, "no water, no washing")
	assert_string_contains(w.machines.idle_reason(sl), "Water")
	_tank(Vector2i(-2, 0), &"water", 400.0)
	_run(r.time + 1.0)
	assert_eq(_count(sl, &"cossettes"), 10)


func test_diffuser_makes_raw_juice_and_wet_pulp():
	# Facing east the 2x4 diffuser lies 4 wide and 2 tall: back edge x = -1, front x = 4.
	var df := _station(&"diffuser", Vector2i(0, 0))
	var r := data.recipe(&"diffuse_cossettes")
	assert_eq(w.machines.recipe_for(df), r, "fresh water is the default")
	_give(df, &"cossettes", 10)
	_tank(Vector2i(-2, 0), &"water", 1000.0)
	_place(&"belt", Vector2i(4, 0))
	_place(&"belt", Vector2i(5, 0))
	var out := _catch(Vector2i(4, 1))
	_run(r.time + 4.0)
	assert_almost_eq(_amount(out, &"raw_juice"), 16.0, 0.5, "16 raw juice out the front by pipe")
	assert_eq(_on_belts(&"wet_pulp") + _count(df, &"wet_pulp"), 6, "6 wet pulp")
	assert_gt(_on_belts(&"wet_pulp"), 0, "wet pulp out the front on a belt")


func test_diffuser_can_take_press_water_on_its_right():
	var df := _station(&"diffuser", Vector2i(0, 0))
	var r := data.recipe(&"diffuse_with_press_water")
	w.machines.set_recipe(df, r)
	_give(df, &"cossettes", 10)
	_tank(Vector2i(-2, 0), &"water", 1000.0)
	_run(r.time + 1.0)
	assert_string_contains(w.machines.idle_reason(df), "press water", "waits for press water")
	# Facing east, the right side is south: below the 2-tall diffuser.
	_tank(Vector2i(0, df.size().y), &"press_water", 1000.0)
	var out := _catch(Vector2i(4, 0))
	_run(r.time + 2.0)
	assert_almost_eq(_amount(out, &"raw_juice"), 18.0, 0.5)


func test_recycling_press_water_pays():
	var fresh := data.recipe(&"diffuse_cossettes")
	var back := data.recipe(&"diffuse_with_press_water")
	assert_lt(back.fluid_inputs[0].amount, fresh.fluid_inputs[0].amount, "less fresh water")
	assert_gt(back.fluid_outputs[0].amount, fresh.fluid_outputs[0].amount, "more juice: press water still holds sugar")
	var press := data.recipe(&"press_pulp")
	var press_water_per_10_cossettes := press.fluid_outputs[0].amount * fresh.outputs[0].amount / press.inputs[0].amount
	assert_true(press_water_per_10_cossettes >= back.fluid_inputs[1].amount, "one line's own press water is enough to recycle")


func test_pulp_press_and_dryer():
	var pr := _station(&"pulp_press", Vector2i(0, 0))
	_give(pr, &"wet_pulp", 6)
	var out := _catch(Vector2i(2, 0))
	_run(data.recipe(&"press_pulp").time + 2.0)
	assert_eq(_count(pr, &"pressed_pulp"), 3)
	assert_almost_eq(_amount(out, &"press_water"), 6.0, 0.5, "press water out the front by pipe")

	var dr := _station(&"pulp_dryer", Vector2i(0, 5))
	var r := data.recipe(&"dry_beet_pulp")
	_give(dr, &"pressed_pulp", 3)
	_run(r.time + 1.0)
	assert_eq(_count(dr, &"beet_pulp"), 0, "no steam, no drying")
	assert_string_contains(w.machines.idle_reason(dr), "Steam")
	_tank(Vector2i(-2, 5), &"steam", 400.0)
	_run(r.time + 1.0)
	assert_eq(_count(dr, &"beet_pulp"), 2)


func test_beets_run_from_slicer_to_diffuser_by_belt():
	# Slicer (water behind) -> belt -> chute -> diffuser (water behind) -> belt.
	var sl := _station(&"beet_slicer", Vector2i(0, 0))
	_tank(Vector2i(-2, 0), &"water", 1000.0)
	_give(sl, &"sugar_beet", 10)
	_place(&"belt", Vector2i(2, 0))
	_place(&"chute", Vector2i(3, 0))
	var df := _station(&"diffuser", Vector2i(4, 0))
	_tank(Vector2i(2, 1), &"water", 1000.0)  # Right behind the diffuser's lower back tile.
	_place(&"belt", Vector2i(8, 0))
	_place(&"belt", Vector2i(9, 0))
	var out := _catch(Vector2i(8, 1))
	_run(30.0)
	assert_eq(_count(sl, &"cossettes"), 0, "every cossette went on")
	assert_eq(_on_belts(&"wet_pulp") + _count(df, &"wet_pulp"), 6, "10 beets became 6 wet pulp")
	assert_almost_eq(_amount(out, &"raw_juice"), 16.0, 0.5, "and 16 raw juice")


func test_the_line_beats_selling_beets_and_feeds_cows():
	var raw_juice := data.fluid(&"raw_juice")
	assert_gt(raw_juice.value, 0.0, "raw juice sells at a Liquids buyer for now")
	assert_eq(data.fluid(&"press_water").value, 0.0, "press water is for recycling, not for sale")
	# 10 beets with press water recycled: 18 juice + 6 wet pulp -> 3 pressed -> 2 pellets.
	var per_10 := 18.0 * raw_juice.value + 2.0 * data.item(&"beet_pulp").value
	assert_gt(per_10, 10.0 * data.item(&"sugar_beet").value, "worth more than the beets")
	var barn := _station(&"cattle_barn", Vector2i(0, 0))
	var r := data.recipe(&"cows_beet_pulp")
	assert_true(data.recipes_for(data.building(&"cattle_barn")).has(r), "the cattle barn can pick beet pulp")
	assert_ne(data.recipes_for(data.building(&"cattle_barn"))[0], r, "the grain recipe stays the default")
	w.machines.set_recipe(barn, r)
	_give(barn, &"beet_pulp", 8)
	_tank(Vector2i(-2, 0), &"water", 400.0)
	_run(r.time + 1.0)
	assert_eq(_count(barn, &"manure"), 2, "the cows ate")


func test_sugar_beets_research_and_tab():
	var r := data.research_def(&"sugar_beets")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"refining")), "after Refining (the pulp dryer needs steam)")
	assert_eq(r.grants.size(), 1)
	assert_eq(r.grants[0].item, data.item(&"sugar_beet"), "comes with beets to plant")
	for id: StringName in BUILDINGS:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
		assert_eq(data.building(id).category, &"sugar")
		assert_true(data.building(id).fluid_ports, "%s takes a pipe" % id)
	for id: StringName in RECIPES:
		assert_true(r.unlocks_recipes.has(data.recipe(id)), id)
	assert_true(data.building(&"diffuser").side_fluid_in, "press water on the right")
	assert_eq(data.buildings_in(&"sugar").slice(0, 4).map(func(b: BuildingDef) -> StringName: return b.id), BUILDINGS, "the beet front end comes first on the tab")
	var titles := []
	for t in GameData.CATEGORIES:
		titles.append(t[1])
	assert_true(titles.has("Sugar"))
	assert_eq(data.problems(), PackedStringArray())


func test_sugar_beets_stay_locked_until_researched():
	var fresh := World.new(data, 7)
	assert_false(fresh.research.is_building_unlocked(data.building(&"diffuser")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"slice_beets")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"cows_beet_pulp")))


func test_diffuser_and_its_recipe_survive_a_save():
	var df := _station(&"diffuser", Vector2i(0, 0))
	w.machines.set_recipe(df, data.recipe(&"diffuse_with_press_water"))
	_give(df, &"cossettes", 10)
	assert_true(w.fields.till(Vector2i(0, 4)), "a field")
	w.pockets.insert(data.item(&"sugar_beet"), 1)
	assert_true(w.crops.plant(Vector2i(0, 4), data.crop(&"sugar_beet"), w.pockets))
	var loaded := World.new(data, 42)
	var report := SaveGame.load_into(loaded, SaveGame.to_dict(w))
	assert_true(report.ok, report.error)
	var b: PlacedBuilding = loaded.buildings.building_at(Vector2i(0, 0))
	assert_not_null(b)
	assert_eq(b.def, data.building(&"diffuser"))
	assert_eq(loaded.machines.recipe_for(b), data.recipe(&"diffuse_with_press_water"))
	assert_eq(b.machine.input.count(data.item(&"cossettes")), 10)
	assert_eq(loaded.crops.crop_at(Vector2i(0, 4)), data.crop(&"sugar_beet"), "beet fields survive too")
