extends GutTest
## Beet sugar (M13, second part): the back half of a beet sugar factory. A lime
## kiln burns stone and a log into quicklime (belt) and CO2 (pipe); a
## carbonation tank cleans raw juice with them into thin juice and lime cake; a
## juice evaporator boils it with steam into thick juice, giving back clean
## water on its left; a vacuum pan boils thick juice into massecuite; a sugar
## centrifugal spins that into white sugar (belt) and molasses (pipe).

const BUILDINGS := [&"lime_kiln", &"carbonation_tank", &"juice_evaporator", &"vacuum_pan", &"sugar_centrifugal"]
const RECIPES := [&"burn_lime", &"carbonate_juice", &"evaporate_thin_juice", &"boil_massecuite", &"spin_massecuite", &"ferment_molasses"]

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


func _count(b: PlacedBuilding, id: StringName) -> int:
	return b.machine.output.count(data.item(id))


func _give(b: PlacedBuilding, id: StringName, n: int) -> void:
	b.machine.input.insert(data.item(id), n)


func test_lime_kiln_burns_stone_into_quicklime_and_co2():
	var k := _station(&"lime_kiln", Vector2i(0, 0))
	var r := data.recipe(&"burn_lime")
	_give(k, &"stone", 4)
	_run(r.time + 1.0)
	assert_eq(_count(k, &"quicklime"), 0, "no log, no fire")
	assert_string_contains(w.machines.idle_reason(k), "Log")
	_give(k, &"log", 1)
	_run(r.time + 1.0)
	assert_eq(_count(k, &"quicklime"), 2, "runs without a pipe: the CO2 goes up the stack")
	# Facing east the 2x3 kiln lies 3 wide and 2 tall: its front edge is x = 3.
	var out := _catch(Vector2i(3, 0))
	_give(k, &"stone", 4)
	_give(k, &"log", 1)
	_run(r.time + 2.0)
	assert_almost_eq(_amount(out, &"co2"), 6.0, 0.5, "piped, the CO2 is caught")


func test_carbonation_cleans_raw_juice_with_lime_and_co2():
	var t := _station(&"carbonation_tank", Vector2i(0, 0))
	var r := data.recipe(&"carbonate_juice")
	_give(t, &"quicklime", 2)
	_tank(Vector2i(-2, 0), &"raw_juice", 1000.0)
	_run(r.time + 1.0)
	assert_string_contains(w.machines.idle_reason(t), "Carbon dioxide (right side)")
	_tank(Vector2i(0, 2), &"co2", 1000.0)  # Facing east, the right side is south.
	var out := _catch(Vector2i(3, 0))
	_run(r.time + 2.0)
	assert_almost_eq(_amount(out, &"thin_juice"), 20.0, 0.5, "thin juice out the front by pipe")
	assert_eq(_count(t, &"lime_cake"), 2, "the dirt leaves with the lime as lime cake")


func test_juice_evaporator_gives_thick_juice_and_clean_water():
	var e := _station(&"juice_evaporator", Vector2i(0, 0))
	var r := data.recipe(&"evaporate_thin_juice")
	_tank(Vector2i(-2, 0), &"thin_juice", 1000.0)
	_tank(Vector2i(0, 2), &"steam", 1000.0)
	var out := _catch(Vector2i(3, 0))
	var left := _catch(Vector2i(0, -2))  # Facing east, the left side is north.
	_run(r.time + 2.0)
	assert_almost_eq(_amount(out, &"thick_juice"), 8.0, 0.5)
	assert_almost_eq(_amount(left, &"water"), 12.0, 0.5, "boiled-off water out the left, ready to reuse")


func test_vacuum_pan_and_centrifugal_make_white_sugar_and_molasses():
	var pan := _station(&"vacuum_pan", Vector2i(0, 0))
	var rp := data.recipe(&"boil_massecuite")
	_tank(Vector2i(-2, 0), &"thick_juice", 1000.0)
	_run(rp.time + 1.0)
	assert_string_contains(w.machines.idle_reason(pan), "Steam (right side)")
	_tank(Vector2i(0, 2), &"steam", 1000.0)
	var mass := _catch(Vector2i(2, 0))
	_run(rp.time + 2.0)
	assert_almost_eq(_amount(mass, &"massecuite"), 8.0, 0.5)

	var cf := _station(&"sugar_centrifugal", Vector2i(0, 6))
	var rc := data.recipe(&"spin_massecuite")
	_tank(Vector2i(-2, 6), &"massecuite", 1000.0)
	var mol := _catch(Vector2i(2, 6))
	_run(rc.time + 1.0)
	assert_eq(_count(cf, &"white_sugar"), 4)
	assert_almost_eq(_amount(mol, &"molasses"), 3.0, 0.5, "molasses out the front by pipe")


func test_kiln_co2_reaches_the_carbonation_tank_through_a_shared_tank():
	# Kiln facing east at (0,0): front edge x = 3. Carbonation tank facing south
	# at (5,0): its right side is west, x = 4. One 2x2 tank at (3,0) touches both.
	var k := _station(&"lime_kiln", Vector2i(0, 0))
	var t := _station(&"carbonation_tank", Vector2i(5, 0), Facing.SOUTH)
	assert_not_null(w.buildings.place(data.building(&"tank"), Vector2i(3, 0), Facing.NORTH))
	_tank(Vector2i(5, -2), &"raw_juice", 1000.0)  # Behind it (north).
	var out := _catch(Vector2i(5, 3))  # In front (south).
	_give(k, &"stone", 8)
	_give(k, &"log", 2)
	_give(t, &"quicklime", 4)
	_run(20.0)
	assert_almost_eq(_amount(out, &"thin_juice"), 40.0, 0.5, "two kiln burns, two carbonations")
	assert_eq(_count(t, &"lime_cake"), 4)


func test_one_kiln_burn_serves_one_carbonation():
	var kiln := data.recipe(&"burn_lime")
	var carb := data.recipe(&"carbonate_juice")
	assert_eq(kiln.outputs[0].amount, carb.inputs[0].amount, "the lime matches")
	assert_almost_eq(kiln.fluid_outputs[0].amount, carb.fluid_inputs[1].amount, 0.01, "and so does the CO2")


func test_white_sugar_pays_far_better_than_raw_juice():
	# 10 beets with press water recycled make 18 raw juice and 2 dried pulp.
	var juice := 18.0
	var thin := juice * data.recipe(&"carbonate_juice").fluid_outputs[0].amount / data.recipe(&"carbonate_juice").fluid_inputs[0].amount
	var ev := data.recipe(&"evaporate_thin_juice")
	var thick := thin * ev.fluid_outputs[0].amount / ev.fluid_inputs[0].amount
	var pan := data.recipe(&"boil_massecuite")
	var mass := thick * pan.fluid_outputs[0].amount / pan.fluid_inputs[0].amount
	var spin := data.recipe(&"spin_massecuite")
	var sugar := mass * spin.outputs[0].amount / spin.fluid_inputs[0].amount
	var molasses := mass * spin.fluid_outputs[0].amount / spin.fluid_inputs[0].amount
	var pulp := 2.0 * data.item(&"beet_pulp").value
	var as_sugar := sugar * data.item(&"white_sugar").value + molasses * data.fluid(&"molasses").value + pulp
	var as_juice := juice * data.fluid(&"raw_juice").value + pulp
	assert_gt(as_sugar, as_juice * 1.8, "the sugar end is worth building")
	assert_gt(as_sugar, 20.0, "about twice the beets' own $10")
	assert_gt(data.fluid(&"molasses").value, 0.0, "molasses sells at a Liquids buyer")
	assert_gt(data.item(&"lime_cake").value, 0, "lime cake sells at a Market stall")


func test_fermenter_learns_molasses():
	var fermenter := data.building(&"fermenter")
	var r := data.recipe(&"ferment_molasses")
	var options := data.recipes_for(fermenter)
	assert_true(options.has(r))
	assert_ne(options[0], r, "the old default stays")
	var f := _station(&"fermenter", Vector2i(0, 0))
	w.machines.set_recipe(f, r)
	_tank(Vector2i(-2, 0), &"molasses", 1000.0)
	var out := _catch(Vector2i(3, 0))
	_run(r.time + 2.0)
	assert_almost_eq(_amount(out, &"beer"), 20.0, 0.5)


func test_beet_sugar_research_and_tab():
	var r := data.research_def(&"beet_sugar")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"sugar_beets")), "after Sugar beets")
	for id: StringName in BUILDINGS:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
		assert_eq(data.building(id).category, &"sugar")
		assert_true(data.building(id).fluid_ports, "%s takes a pipe" % id)
	for id: StringName in RECIPES:
		assert_true(r.unlocks_recipes.has(data.recipe(id)), id)
	assert_eq(data.buildings_in(&"sugar").size(), 9, "four from Sugar beets, five from Beet sugar")
	assert_eq(data.problems(), PackedStringArray())


func test_beet_sugar_stays_locked_until_researched():
	var fresh := World.new(data, 7)
	assert_false(fresh.research.is_building_unlocked(data.building(&"vacuum_pan")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"ferment_molasses")))
	assert_false(fresh.research.is_building_unlocked(data.building(&"evaporator")), "the refinery's Evaporator keeps its own research")


func test_sugar_machines_survive_a_save():
	var cf := _station(&"sugar_centrifugal", Vector2i(0, 0))
	cf.machine.output.insert(data.item(&"white_sugar"), 7)
	var loaded := World.new(data, 42)
	var report := SaveGame.load_into(loaded, SaveGame.to_dict(w))
	assert_true(report.ok, report.error)
	var b: PlacedBuilding = loaded.buildings.building_at(Vector2i(0, 0))
	assert_not_null(b)
	assert_eq(b.def, data.building(&"sugar_centrifugal"))
	assert_eq(b.machine.output.count(data.item(&"white_sugar")), 7)
