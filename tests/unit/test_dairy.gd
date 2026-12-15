extends GutTest
## Dairy (M12, first part): milk from the cattle barn becomes products. A cream
## separator spins milk into skim milk (front) and cream (left side); an HTST
## pasteurizer heats milk with steam (right side) into pasteurized milk; a
## cheese vat sets pasteurized milk into cheese and whey; a butter churn turns
## cream into butter and buttermilk.

const RECIPES := [&"separate_milk", &"pasteurize_milk", &"make_cheese", &"churn_butter"]
const BUILDINGS := [&"cream_separator", &"pasteurizer", &"cheese_vat", &"butter_churn"]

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


func test_the_separator_splits_milk_into_skim_and_cream():
	_tank(Vector2i(-2, 0), &"milk", 200.0)  # milk at the back (west)
	_station(&"cream_separator", Vector2i(0, 0))  # 2x2 facing east
	_tank(Vector2i(2, 0))  # skim out the front
	_tank(Vector2i(0, -2))  # cream out the left side (north)
	_run(data.recipe(&"separate_milk").time + 1.0)
	var skim := w.fluids.network_at(Vector2i(2, 0))
	var cream := w.fluids.network_at(Vector2i(0, -2))
	assert_eq(skim.fluid, data.fluid(&"skim_milk"))
	assert_eq(cream.fluid, data.fluid(&"cream"))
	assert_almost_eq(skim.amount, 16.0, 0.01)
	assert_almost_eq(cream.amount, 4.0, 0.01)


func test_the_separator_balances_milk():
	var r := data.recipe(&"separate_milk")
	assert_almost_eq(r.fluid_out().amount + r.fluid_side_out().amount, r.fluid_in().amount, 0.001,
		"skim and cream add up to the milk that went in")


func test_the_pasteurizer_needs_steam_on_its_right_side():
	_tank(Vector2i(-2, 0), &"milk", 200.0)
	var past := _station(&"pasteurizer", Vector2i(0, 0))  # 3x2 facing east
	_tank(Vector2i(3, 0))
	_run(data.recipe(&"pasteurize_milk").time + 1.0)
	assert_eq(w.fluids.network_at(Vector2i(3, 0)).amount, 0.0, "no steam, no pasteurizing")
	assert_string_contains(w.machines.idle_reason(past), "right side")
	_tank(Vector2i(0, 2), &"steam", 200.0)  # right side (south)
	_run(data.recipe(&"pasteurize_milk").time + 1.0)
	var out := w.fluids.network_at(Vector2i(3, 0))
	assert_eq(out.fluid, data.fluid(&"pasteurized_milk"))
	assert_almost_eq(out.amount, 20.0, 0.01)


func test_the_cheese_vat_makes_cheese_and_whey():
	_tank(Vector2i(-2, 0), &"pasteurized_milk", 200.0)
	var vat := _station(&"cheese_vat", Vector2i(0, 0))
	_tank(Vector2i(3, 0))  # whey out the front
	_run(data.recipe(&"make_cheese").time + 1.0)
	assert_eq(_count(vat, &"cheese"), 4)
	var whey := w.fluids.network_at(Vector2i(3, 0))
	assert_eq(whey.fluid, data.fluid(&"whey"))
	assert_almost_eq(whey.amount, 36.0, 0.01)


func test_the_cheese_vat_wants_pasteurized_milk():
	_tank(Vector2i(-2, 0), &"milk", 200.0)  # raw milk
	var vat := _station(&"cheese_vat", Vector2i(0, 0))
	_run(data.recipe(&"make_cheese").time + 1.0)
	assert_eq(_count(vat, &"cheese"), 0, "raw milk goes through the pasteurizer first")


func test_the_churn_makes_butter_and_buttermilk():
	_tank(Vector2i(-2, 0), &"cream", 200.0)
	var churn := _station(&"butter_churn", Vector2i(0, 0))
	_tank(Vector2i(2, 0))
	_run(data.recipe(&"churn_butter").time + 1.0)
	assert_eq(_count(churn, &"butter"), 5)
	var bm := w.fluids.network_at(Vector2i(2, 0))
	assert_eq(bm.fluid, data.fluid(&"buttermilk"))
	assert_almost_eq(bm.amount, 15.0, 0.01)


func test_cream_pipes_from_separator_to_churn():
	_tank(Vector2i(-2, 0), &"milk", 500.0)
	_station(&"cream_separator", Vector2i(0, 0))  # east; left side is north (y = -1)
	_tank(Vector2i(2, 0))  # skim
	assert_not_null(w.buildings.place(data.building(&"pipe"), Vector2i(0, -1), Facing.NORTH), "pipe placed")
	var churn := _station(&"butter_churn", Vector2i(0, -3), Facing.NORTH)  # back edge on the pipe
	_tank(Vector2i(0, -5))  # buttermilk out the churn's front
	# 20 cream takes 5 separations (4 each), then one churn.
	_run(data.recipe(&"separate_milk").time * 6.0 + data.recipe(&"churn_butter").time + 2.0)
	assert_eq(_count(churn, &"butter"), 5, "the separator's cream reached the churn by pipe")


func test_dairy_products_sell_and_add_value():
	for id: StringName in [&"skim_milk", &"cream", &"pasteurized_milk", &"whey", &"buttermilk"]:
		assert_gt(data.fluid(id).value, 0.0, "%s sells at the Liquids buyer" % id)
	var milk := data.fluid(&"milk").value
	var sep := data.recipe(&"separate_milk")
	assert_gt(sep.fluid_out().amount * data.fluid(&"skim_milk").value + sep.fluid_side_out().amount * data.fluid(&"cream").value,
		sep.fluid_in().amount * milk, "separating beats selling raw milk")
	assert_gt(data.fluid(&"pasteurized_milk").value, milk, "pasteurized milk is worth more")
	var cheese := data.recipe(&"make_cheese")
	assert_gt(4.0 * data.item(&"cheese").value + 36.0 * data.fluid(&"whey").value,
		cheese.fluid_in().amount * data.fluid(&"pasteurized_milk").value, "cheese beats selling the milk")
	var butter := data.recipe(&"churn_butter")
	assert_gt(5.0 * data.item(&"butter").value + 15.0 * data.fluid(&"buttermilk").value,
		butter.fluid_in().amount * data.fluid(&"cream").value, "butter beats selling the cream")


func test_dairy_research_and_its_tab():
	var r := data.research_def(&"dairy")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"livestock")), "after Livestock (cows give milk)")
	for id: StringName in BUILDINGS:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
		assert_eq(data.building(id).category, &"dairy")
		assert_true(data.building(id).fluid_ports, "%s takes milk by pipe" % id)
	for id: StringName in RECIPES:
		assert_true(r.unlocks_recipes.has(data.recipe(id)), id)
	assert_eq(data.buildings_in(&"dairy").size(), 9, "four from Dairy, two from Milk powders, three from Egg products")
	var tabs: Array = []
	for t in GameData.CATEGORIES:
		tabs.append(t[0])
	assert_eq(tabs.find(&"dairy"), tabs.find(&"rendering") + 1, "the Dairy tab sits after Rendering")
	assert_eq(data.problems(), PackedStringArray())


func test_dairy_stays_locked_until_researched():
	var fresh := World.new(data, 7)
	assert_false(fresh.research.is_building_unlocked(data.building(&"cream_separator")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"make_cheese")))


func test_dairy_saves_and_loads():
	_tank(Vector2i(-2, 0), &"milk", 200.0)
	_station(&"cream_separator", Vector2i(0, 0))
	_tank(Vector2i(2, 0))
	_tank(Vector2i(0, -2))
	_run(5.0)
	var loaded := World.new(data, 42)
	var report := SaveGame.load_into(loaded, SaveGame.to_dict(w))
	assert_true(report.ok, report.error)
	var b: PlacedBuilding = loaded.buildings.building_at(Vector2i(0, 0))
	assert_not_null(b)
	assert_eq(b.def, data.building(&"cream_separator"))
	assert_eq(loaded.fluids.network_at(Vector2i(0, -2)).fluid, data.fluid(&"cream"))
