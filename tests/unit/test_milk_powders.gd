extends GutTest
## Milk powders (M12, dairy part 2): an ultrafiltration skid splits whey into
## whey concentrate (front) and permeate (left side); a spray dryer dries skim
## milk or whey concentrate with steam (right side) into milk powder or whey
## protein on a belt.

const RECIPES := [&"filter_whey", &"dry_skim_milk", &"dry_whey_concentrate"]
const BUILDINGS := [&"ultrafilter", &"spray_dryer"]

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


func test_the_ultrafilter_splits_whey_into_concentrate_and_permeate():
	_tank(Vector2i(-2, 0), &"whey", 400.0)  # whey at the back (west)
	_station(&"ultrafilter", Vector2i(0, 0))  # 3x2 facing east
	_tank(Vector2i(3, 0))  # concentrate out the front
	_tank(Vector2i(0, -2))  # permeate out the left side (north)
	_run(data.recipe(&"filter_whey").time + 1.0)
	var conc := w.fluids.network_at(Vector2i(3, 0))
	var perm := w.fluids.network_at(Vector2i(0, -2))
	assert_eq(conc.fluid, data.fluid(&"whey_concentrate"))
	assert_eq(perm.fluid, data.fluid(&"permeate"))
	assert_almost_eq(conc.amount, 8.0, 0.01)
	assert_almost_eq(perm.amount, 32.0, 0.01)


func test_the_ultrafilter_balances_whey():
	var r := data.recipe(&"filter_whey")
	assert_almost_eq(r.fluid_out().amount + r.fluid_side_out().amount, r.fluid_in().amount, 0.001,
		"concentrate and permeate add up to the whey that went in")


func test_the_spray_dryer_needs_steam_on_its_right_side():
	_tank(Vector2i(-2, 0), &"skim_milk", 400.0)
	var dryer := _station(&"spray_dryer", Vector2i(0, 0))  # 3x3 facing east
	assert_eq(w.machines.recipe_for(dryer), data.recipe(&"dry_skim_milk"), "milk powder is the default")
	_run(data.recipe(&"dry_skim_milk").time + 1.0)
	assert_eq(_count(dryer, &"milk_powder"), 0, "no steam, no drying")
	assert_string_contains(w.machines.idle_reason(dryer), "right side")
	_tank(Vector2i(0, 3), &"steam", 400.0)  # right side (south)
	_run(data.recipe(&"dry_skim_milk").time + 1.0)
	assert_eq(_count(dryer, &"milk_powder"), 4)


func test_the_spray_dryer_makes_whey_protein_when_switched():
	_tank(Vector2i(-2, 0), &"whey_concentrate", 400.0)
	var dryer := _station(&"spray_dryer", Vector2i(0, 0))
	_tank(Vector2i(0, 3), &"steam", 400.0)
	w.machines.set_recipe(dryer, data.recipe(&"dry_whey_concentrate"))
	_run(data.recipe(&"dry_whey_concentrate").time + 1.0)
	assert_eq(_count(dryer, &"whey_protein"), 2)
	assert_eq(_count(dryer, &"milk_powder"), 0)


func test_whey_goes_from_cheese_vat_through_ultrafilter_to_dryer():
	# Cheese vat (3x3, east) -> pipe -> ultrafilter (3x2, east) -> pipe -> spray dryer (3x3, east).
	_tank(Vector2i(-2, 0), &"pasteurized_milk", 2000.0)
	var vat := _station(&"cheese_vat", Vector2i(0, 0))
	assert_not_null(w.buildings.place(data.building(&"pipe"), Vector2i(3, 0), Facing.EAST), "pipe placed")
	_station(&"ultrafilter", Vector2i(4, 0))
	_tank(Vector2i(4, -2))  # permeate, left side
	assert_not_null(w.buildings.place(data.building(&"pipe"), Vector2i(7, 0), Facing.EAST), "pipe placed")
	var dryer := _station(&"spray_dryer", Vector2i(8, 0))
	_tank(Vector2i(8, 3), &"steam", 1000.0)
	w.machines.set_recipe(dryer, data.recipe(&"dry_whey_concentrate"))
	# 36 whey a batch; 40 whey makes 8 concentrate; 20 concentrate dries to 2 whey protein.
	# Three batches of cheese give 108 whey -> two filterings = 16 concentrate; the fourth
	# batch tips it over 20.
	_run(data.recipe(&"make_cheese").time * 5.0 + data.recipe(&"filter_whey").time * 4.0 + data.recipe(&"dry_whey_concentrate").time + 2.0)
	assert_gt(_count(vat, &"cheese"), 0, "the vat ran")
	assert_eq(_count(dryer, &"whey_protein"), 2, "the vat's whey reached the dryer as concentrate")


func test_powders_sell_and_add_value():
	for id: StringName in [&"whey_concentrate", &"permeate"]:
		assert_gt(data.fluid(id).value, 0.0, "%s sells at the Liquids buyer" % id)
	var uf := data.recipe(&"filter_whey")
	assert_gt(uf.fluid_out().amount * data.fluid(&"whey_concentrate").value + uf.fluid_side_out().amount * data.fluid(&"permeate").value,
		uf.fluid_in().amount * data.fluid(&"whey").value, "filtering beats selling whey")
	var mp := data.recipe(&"dry_skim_milk")
	assert_gt(float(mp.outputs[0].amount * data.item(&"milk_powder").value),
		mp.fluid_in().amount * data.fluid(&"skim_milk").value, "milk powder beats selling skim")
	var wp := data.recipe(&"dry_whey_concentrate")
	assert_gt(float(wp.outputs[0].amount * data.item(&"whey_protein").value),
		wp.fluid_in().amount * data.fluid(&"whey_concentrate").value, "whey protein beats selling concentrate")


func test_milk_powders_research_and_tab():
	var r := data.research_def(&"milk_powders")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"dairy")), "after Dairy")
	for id: StringName in BUILDINGS:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
		assert_eq(data.building(id).category, &"dairy")
		assert_true(data.building(id).fluid_ports, "%s takes liquid by pipe" % id)
	for id: StringName in RECIPES:
		assert_true(r.unlocks_recipes.has(data.recipe(id)), id)
	assert_eq(data.buildings_in(&"dairy").size(), 6)
	assert_eq(data.problems(), PackedStringArray())


func test_milk_powders_stay_locked_until_researched():
	var fresh := World.new(data, 7)
	assert_false(fresh.research.is_building_unlocked(data.building(&"spray_dryer")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"filter_whey")))


func test_spray_dryer_saves_its_recipe():
	_tank(Vector2i(-2, 0), &"whey_concentrate", 200.0)
	var dryer := _station(&"spray_dryer", Vector2i(0, 0))
	w.machines.set_recipe(dryer, data.recipe(&"dry_whey_concentrate"))
	_run(2.0)
	var loaded := World.new(data, 42)
	var report := SaveGame.load_into(loaded, SaveGame.to_dict(w))
	assert_true(report.ok, report.error)
	var b: PlacedBuilding = loaded.buildings.building_at(Vector2i(0, 0))
	assert_not_null(b)
	assert_eq(b.def, data.building(&"spray_dryer"))
	assert_eq(loaded.machines.recipe_for(b), data.recipe(&"dry_whey_concentrate"))
