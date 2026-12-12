extends GutTest
## Rendering (M12): the meat line's leftovers become products. A rendering
## cooker cooks offal, or fat trim and bone, with steam into greaves and tallow;
## a crackling press squeezes more tallow out and grinds meat and bone meal; a
## blood dryer turns piped blood into blood meal; a feather hydrolyzer
## pressure-cooks feathers or hog hair into feather meal.

const RECIPES := [&"cook_offal", &"cook_fat_and_bone", &"press_greaves", &"dry_blood",
	&"hydrolyze_feathers", &"hydrolyze_hog_hair"]
const BUILDINGS := [&"rendering_cooker", &"crackling_press", &"blood_dryer", &"feather_hydrolyzer"]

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


## A 2x2 tank whose top-left tile is `at`; filled with `fid` (never running dry) when given.
func _tank(at: Vector2i, fid: StringName = &"", amount := 0.0) -> void:
	assert_not_null(w.buildings.place(data.building(&"tank"), at, Facing.NORTH), "tank placed")
	if fid != &"":
		var net := w.fluids.network_at(at)
		net.budget = 1e9
		net.add(data.fluid(fid), amount)


## Places `id` facing east at `at`, switched to `recipe` when given.
func _station(id: StringName, at: Vector2i, recipe: StringName = &"") -> PlacedBuilding:
	var b := w.buildings.place(data.building(id), at, Facing.EAST)
	assert_not_null(b, "%s placed" % id)
	if b and recipe != &"":
		w.machines.set_recipe(b, data.recipe(recipe))
	return b


func _count(b: PlacedBuilding, id: StringName) -> int:
	return b.machine.output.count(data.item(id))


func test_the_cooker_renders_offal_into_greaves_and_tallow():
	_tank(Vector2i(-2, 0), &"steam", 500.0)  # steam at the back
	var cooker := _station(&"rendering_cooker", Vector2i(0, 0))
	assert_eq(w.machines.recipe_for(cooker), data.recipe(&"cook_offal"), "offal is the default")
	_tank(Vector2i(3, 0))  # tallow out the front
	cooker.machine.input.insert(data.item(&"offal"), 4)
	_run(data.recipe(&"cook_offal").time + 1.0)
	assert_eq(_count(cooker, &"greaves"), 2)
	var tallow := w.fluids.network_at(Vector2i(3, 0))
	assert_eq(tallow.fluid, data.fluid(&"tallow"))
	assert_almost_eq(tallow.amount, 4.0, 0.01)


func test_fat_trim_and_bone_give_more_tallow():
	_tank(Vector2i(-2, 0), &"steam", 500.0)
	var cooker := _station(&"rendering_cooker", Vector2i(0, 0), &"cook_fat_and_bone")
	_tank(Vector2i(3, 0))
	cooker.machine.input.insert(data.item(&"fat_trim"), 2)
	cooker.machine.input.insert(data.item(&"bone"), 2)
	_run(data.recipe(&"cook_fat_and_bone").time + 1.0)
	assert_eq(_count(cooker, &"greaves"), 2)
	assert_almost_eq(w.fluids.network_at(Vector2i(3, 0)).amount, 8.0, 0.01)
	assert_gt(data.recipe(&"cook_fat_and_bone").fluid_out().amount, data.recipe(&"cook_offal").fluid_out().amount,
		"fat renders more tallow than offal")


func test_the_cooker_waits_for_steam():
	var cooker := _station(&"rendering_cooker", Vector2i(0, 0))
	cooker.machine.input.insert(data.item(&"offal"), 4)
	_run(15.0)
	assert_eq(_count(cooker, &"greaves"), 0, "no steam, no cooking")
	assert_string_contains(w.machines.idle_reason(cooker), "Steam")


func test_the_press_makes_meat_and_bone_meal():
	var press := _station(&"crackling_press", Vector2i(0, 0))
	_tank(Vector2i(2, 0))
	press.machine.input.insert(data.item(&"greaves"), 2)
	_run(data.recipe(&"press_greaves").time + 1.0)
	assert_eq(_count(press, &"meat_and_bone_meal"), 2)
	assert_eq(w.fluids.network_at(Vector2i(2, 0)).fluid, data.fluid(&"tallow"))
	assert_almost_eq(w.fluids.network_at(Vector2i(2, 0)).amount, 3.0, 0.01)


func test_the_blood_dryer_takes_blood_at_the_back_and_steam_on_the_right():
	_tank(Vector2i(-2, 0), &"blood", 100.0)
	var dryer := _station(&"blood_dryer", Vector2i(0, 0))  # 3x2 facing east
	_run(data.recipe(&"dry_blood").time + 1.0)
	assert_eq(_count(dryer, &"blood_meal"), 0, "no steam yet")
	assert_string_contains(w.machines.idle_reason(dryer), "right side")
	_tank(Vector2i(0, 2), &"steam", 100.0)  # right side (south)
	_run(data.recipe(&"dry_blood").time + 1.0)
	assert_eq(_count(dryer, &"blood_meal"), 2)


func test_feathers_and_hog_hair_hydrolyze_into_feather_meal():
	_tank(Vector2i(-2, 0), &"steam", 500.0)
	var hyd := _station(&"feather_hydrolyzer", Vector2i(0, 0))
	hyd.machine.input.insert(data.item(&"feathers"), 6)
	_run(data.recipe(&"hydrolyze_feathers").time + 1.0)
	assert_eq(_count(hyd, &"feather_meal"), 3)
	w.machines.set_recipe(hyd, data.recipe(&"hydrolyze_hog_hair"))
	hyd.machine.input.insert(data.item(&"hog_hair"), 6)
	_run(data.recipe(&"hydrolyze_hog_hair").time + 1.0)
	assert_eq(_count(hyd, &"feather_meal"), 6, "hair works too")


func test_offal_goes_from_cooker_to_press_by_belt():
	_tank(Vector2i(-2, 0), &"steam", 500.0)
	var cooker := _station(&"rendering_cooker", Vector2i(0, 0))
	_tank(Vector2i(3, 0))  # cooker tallow, front top
	for x in [3, 4]:
		w.buildings.place(data.building(&"belt"), Vector2i(x, 2), Facing.EAST)
	w.buildings.place(data.building(&"chute"), Vector2i(5, 2), Facing.EAST)
	var press := _station(&"crackling_press", Vector2i(6, 1))
	_tank(Vector2i(8, 1))  # press tallow
	cooker.machine.input.insert(data.item(&"offal"), 4)
	_run(30.0)
	assert_eq(_count(press, &"meat_and_bone_meal"), 2, "the greaves rode the belt into the press")
	assert_almost_eq(w.fluids.network_at(Vector2i(3, 0)).amount + w.fluids.network_at(Vector2i(8, 1)).amount, 7.0, 0.01,
		"4 tallow from cooking and 3 from pressing")


func test_tallow_sells_and_rendering_adds_value():
	assert_gt(data.fluid(&"tallow").value, 0.0, "the Liquids buyer takes tallow")
	# Offal: 4 offal -> 2 greaves + 4 tallow -> 2 meal + 3 more tallow.
	var offal := data.item(&"offal").value * 4.0
	var made := data.item(&"meat_and_bone_meal").value * 2.0 + data.fluid(&"tallow").value * 7.0
	assert_gt(made, offal * 1.3, "rendering offal beats selling it")
	var blood := data.fluid(&"blood").value * 20.0
	assert_gt(data.item(&"blood_meal").value * 2.0, blood * 1.5, "blood meal beats selling blood")
	assert_gt(data.item(&"feather_meal").value * 3.0, data.item(&"feathers").value * 6.0, "feather meal beats feathers")


func test_rendering_research_and_its_tab():
	var r := data.research_def(&"rendering")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"beef_line")), "after the beef line (offal, fat, bone, blood)")
	for id: StringName in BUILDINGS:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
		assert_eq(data.building(id).category, &"rendering")
		assert_true(data.building(id).fluid_ports, "%s takes steam by pipe" % id)
	for id: StringName in RECIPES:
		assert_true(r.unlocks_recipes.has(data.recipe(id)), id)
	assert_eq(data.buildings_in(&"rendering").size(), 4)
	var tabs: Array = []
	for t in GameData.CATEGORIES:
		tabs.append(t[0])
	assert_eq(tabs.find(&"rendering"), tabs.find(&"meat") + 1, "the Rendering tab sits after Meat")
	assert_eq(data.problems(), PackedStringArray())


func test_rendering_stays_locked_until_researched():
	var fresh := World.new(data, 7)
	assert_false(fresh.research.is_building_unlocked(data.building(&"rendering_cooker")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"dry_blood")))
