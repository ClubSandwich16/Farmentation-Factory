extends GutTest
## Egg products (M12, eggs): a washer-candler grades the coop's eggs with piped
## water (cartons out the front, cracked eggs out the back); an egg breaker
## cracks eggs into liquid egg (front pipe) and eggshells (front belt); an egg
## pasteurizer heats liquid egg with steam (right side); the spray dryer dries
## it into egg powder; and the hens can eat the shells as grit with their corn.

const RECIPES := [&"grade_eggs", &"break_cracked_eggs", &"break_eggs", &"pasteurize_egg", &"dry_liquid_egg", &"hens_shell_grit"]
const BUILDINGS := [&"washer_candler", &"egg_breaker", &"egg_pasteurizer"]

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


func _station(id: StringName, at: Vector2i, facing := Facing.EAST) -> PlacedBuilding:
	var b := w.buildings.place(data.building(id), at, facing)
	assert_not_null(b, "%s placed" % id)
	return b


func _count(b: PlacedBuilding, id: StringName) -> int:
	return b.machine.output.count(data.item(id))


## How many of item `id` ride on belts anywhere.
func _on_belts(id: StringName) -> int:
	var n := 0
	for e: Array in w.belts.all_items():
		if (e[3] as ItemDef).id == id:
			n += 1
	return n


func test_the_washer_candler_grades_eggs_with_water():
	var washer := _station(&"washer_candler", Vector2i(0, 0))  # 2x2 facing east
	washer.machine.input.insert(data.item(&"egg"), 12)
	_run(data.recipe(&"grade_eggs").time + 1.0)
	assert_eq(_count(washer, &"graded_eggs"), 0, "no water, no washing")
	assert_string_contains(w.machines.idle_reason(washer), "Water")
	_tank(Vector2i(-2, 0), &"water", 400.0)  # water at the back (west)
	_run(data.recipe(&"grade_eggs").time + 1.0)
	assert_eq(_count(washer, &"graded_eggs"), 10)
	assert_eq(_count(washer, &"cracked_eggs"), 2)


func test_cracked_eggs_leave_by_the_back_and_cartons_by_the_front():
	var washer := _station(&"washer_candler", Vector2i(0, 0))
	_tank(Vector2i(-2, 1), &"water", 400.0)  # touches the lower back tile only
	assert_not_null(w.buildings.place(data.building(&"belt"), Vector2i(-1, 0), Facing.NORTH), "back belt")
	assert_not_null(w.buildings.place(data.building(&"belt"), Vector2i(2, 0), Facing.EAST), "front belt")
	assert_not_null(w.buildings.place(data.building(&"belt"), Vector2i(3, 0), Facing.EAST), "front belt")
	washer.machine.input.insert(data.item(&"egg"), 12)
	_run(data.recipe(&"grade_eggs").time + 1.5)
	assert_gt(_on_belts(&"graded_eggs"), 0, "cartons go out the front")
	assert_gt(_on_belts(&"cracked_eggs"), 0, "cracked eggs go out the back")
	for e: Array in w.belts.all_items():
		var item := e[3] as ItemDef
		var tile: Vector2i = e[0]
		if item.id == &"cracked_eggs":
			assert_eq(tile.x, -1, "cracked eggs only on the back belt")
		elif item.id == &"graded_eggs":
			assert_gt(tile.x, 1, "cartons only on the front belt")


func test_the_breaker_cracks_eggs_into_liquid_egg_and_shells():
	var breaker := _station(&"egg_breaker", Vector2i(0, 0))  # 2x2 facing east
	_tank(Vector2i(2, 0))  # liquid egg out the front
	assert_eq(w.machines.recipe_for(breaker), data.recipe(&"break_cracked_eggs"), "cracked eggs are the default")
	breaker.machine.input.insert(data.item(&"cracked_eggs"), 6)
	_run(data.recipe(&"break_cracked_eggs").time + 1.0)
	var net := w.fluids.network_at(Vector2i(2, 0))
	assert_eq(net.fluid, data.fluid(&"liquid_egg"))
	assert_almost_eq(net.amount, 12.0, 0.01)
	assert_eq(_count(breaker, &"eggshells"), 1)


func test_the_breaker_can_break_whole_eggs():
	var breaker := _station(&"egg_breaker", Vector2i(0, 0))
	_tank(Vector2i(2, 0))
	w.machines.set_recipe(breaker, data.recipe(&"break_eggs"))
	breaker.machine.input.insert(data.item(&"egg"), 6)
	_run(data.recipe(&"break_eggs").time + 1.0)
	assert_almost_eq(w.fluids.network_at(Vector2i(2, 0)).amount, 12.0, 0.01)
	assert_eq(_count(breaker, &"eggshells"), 1)


func test_the_egg_pasteurizer_needs_steam_on_its_right_side():
	_tank(Vector2i(-2, 0), &"liquid_egg", 400.0)
	var past := _station(&"egg_pasteurizer", Vector2i(0, 0))  # 3x2 facing east
	_tank(Vector2i(3, 0))  # pasteurized egg out the front
	_run(data.recipe(&"pasteurize_egg").time + 1.0)
	assert_almost_eq(w.fluids.network_at(Vector2i(3, 0)).amount, 0.0, 0.01, "no steam, no heating")
	assert_string_contains(w.machines.idle_reason(past), "right side")
	_tank(Vector2i(0, 2), &"steam", 400.0)  # right side (south)
	_run(data.recipe(&"pasteurize_egg").time + 1.0)
	var out := w.fluids.network_at(Vector2i(3, 0))
	assert_eq(out.fluid, data.fluid(&"pasteurized_egg"))
	assert_almost_eq(out.amount, 20.0, 0.01)


func test_the_spray_dryer_makes_egg_powder():
	_tank(Vector2i(-2, 0), &"pasteurized_egg", 400.0)
	var dryer := _station(&"spray_dryer", Vector2i(0, 0))
	_tank(Vector2i(0, 3), &"steam", 400.0)
	w.machines.set_recipe(dryer, data.recipe(&"dry_liquid_egg"))
	_run(data.recipe(&"dry_liquid_egg").time + 1.0)
	assert_eq(_count(dryer, &"egg_powder"), 4)


func test_cracked_eggs_go_from_breaker_through_pasteurizer_to_dryer():
	# Breaker (2x2, east) -> pipe -> egg pasteurizer (3x2, east) -> pipe -> spray dryer (3x3, east).
	var breaker := _station(&"egg_breaker", Vector2i(0, 0))
	breaker.machine.input.insert(data.item(&"cracked_eggs"), 30)
	assert_not_null(w.buildings.place(data.building(&"pipe"), Vector2i(2, 0), Facing.EAST), "pipe placed")
	_station(&"egg_pasteurizer", Vector2i(3, 0))
	_tank(Vector2i(3, 2), &"steam", 1000.0)  # pasteurizer's right side
	assert_not_null(w.buildings.place(data.building(&"pipe"), Vector2i(6, 0), Facing.EAST), "pipe placed")
	var dryer := _station(&"spray_dryer", Vector2i(7, 0))
	_tank(Vector2i(7, 3), &"steam", 1000.0)  # dryer's right side
	w.machines.set_recipe(dryer, data.recipe(&"dry_liquid_egg"))
	# 30 cracked eggs -> 5 breaks -> 60 liquid egg -> 3 pasteurizings -> 60 pasteurized -> one drying (40).
	_run(data.recipe(&"break_cracked_eggs").time * 5.0 + data.recipe(&"pasteurize_egg").time * 3.0 + data.recipe(&"dry_liquid_egg").time + 6.0)
	assert_eq(_count(breaker, &"eggshells"), 5)
	assert_eq(_count(dryer, &"egg_powder"), 4, "the breaker's liquid egg reached the dryer pasteurized")


func test_hens_lay_more_with_shell_grit():
	var coop := _station(&"chicken_coop", Vector2i(0, 0))
	_tank(Vector2i(-2, 0), &"water", 400.0)
	w.machines.set_recipe(coop, data.recipe(&"hens_shell_grit"))
	coop.machine.input.insert(data.item(&"corn"), 4)
	coop.machine.input.insert(data.item(&"eggshells"), 1)
	_run(data.recipe(&"hens_shell_grit").time + 1.0)
	assert_eq(_count(coop, &"egg"), 5)
	var plain := data.recipe(&"hens_corn")
	var grit := data.recipe(&"hens_shell_grit")
	assert_gt(grit.outputs[0].amount, plain.outputs[0].amount, "grit makes more eggs from the same corn")
	assert_eq(data.recipes_for(data.building(&"chicken_coop"))[0], plain, "plain corn stays the coop's default")


func test_egg_products_sell_and_add_value():
	for id: StringName in [&"liquid_egg", &"pasteurized_egg"]:
		assert_gt(data.fluid(id).value, 0.0, "%s sells at the Liquids buyer" % id)
	var egg := data.item(&"egg").value
	var g := data.recipe(&"grade_eggs")
	assert_gt(g.outputs[0].amount * data.item(&"graded_eggs").value + g.outputs[1].amount * data.item(&"cracked_eggs").value,
		g.inputs[0].amount * egg, "grading beats selling loose eggs")
	var b := data.recipe(&"break_cracked_eggs")
	assert_gt(b.fluid_out().amount * data.fluid(&"liquid_egg").value + b.outputs[0].amount * data.item(&"eggshells").value,
		float(b.inputs[0].amount * data.item(&"cracked_eggs").value), "breaking beats selling cracked eggs")
	var p := data.recipe(&"pasteurize_egg")
	assert_gt(p.fluid_out().amount * data.fluid(&"pasteurized_egg").value, p.fluid_in().amount * data.fluid(&"liquid_egg").value)
	var d := data.recipe(&"dry_liquid_egg")
	assert_gt(float(d.outputs[0].amount * data.item(&"egg_powder").value), d.fluid_in().amount * data.fluid(&"pasteurized_egg").value)


func test_egg_products_research_and_tab():
	var r := data.research_def(&"egg_products")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"milk_powders")), "after Milk powders (it uses the spray dryer)")
	for id: StringName in BUILDINGS:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
		assert_eq(data.building(id).category, &"dairy")
		assert_true(data.building(id).fluid_ports, "%s connects to pipes" % id)
	for id: StringName in RECIPES:
		assert_true(r.unlocks_recipes.has(data.recipe(id)), id)
	assert_eq(data.buildings_in(&"dairy").size(), 9, "six dairy buildings and three for eggs")
	for t in GameData.CATEGORIES:
		if t[0] == &"dairy":
			assert_eq(t[1], "Dairy & eggs")
	assert_eq(data.item(&"egg").icon, &"egg", "eggs have their own icon now")
	assert_eq(data.problems(), PackedStringArray())


func test_egg_products_stay_locked_until_researched():
	var fresh := World.new(data, 7)
	assert_false(fresh.research.is_building_unlocked(data.building(&"washer_candler")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"hens_shell_grit")))


func test_egg_breaker_saves_its_recipe():
	var breaker := _station(&"egg_breaker", Vector2i(0, 0))
	w.machines.set_recipe(breaker, data.recipe(&"break_eggs"))
	_run(1.0)
	var loaded := World.new(data, 42)
	var report := SaveGame.load_into(loaded, SaveGame.to_dict(w))
	assert_true(report.ok, report.error)
	var b: PlacedBuilding = loaded.buildings.building_at(Vector2i(0, 0))
	assert_not_null(b)
	assert_eq(b.def, data.building(&"egg_breaker"))
	assert_eq(loaded.machines.recipe_for(b), data.recipe(&"break_eggs"))
