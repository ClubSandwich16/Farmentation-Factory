extends GutTest
## Machines with pipes: steep tank, wet grinder, centrifuge and dryer.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func _place(id: StringName, at: Vector2i, facing := Facing.EAST) -> PlacedBuilding:
	return w.buildings.place(data.building(id), at, facing)


## A tank at `at` pre-filled with `amount` of fluid `fid`.
func _tank(at: Vector2i, fid: StringName = &"", amount := 0.0) -> FluidSystem.Network:
	_place(&"tank", at, Facing.NORTH)
	var net := w.fluids.network_at(at)
	if fid != &"":
		net.budget = 1e9
		net.add(data.fluid(fid), amount)
	return net


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


func test_recipes_with_fluids_describe_them():
	var r := data.recipe(&"steep_corn")
	assert_eq(r.fluid_in().fluid, data.fluid(&"water"))
	assert_eq(r.fluid_out().fluid, data.fluid(&"steepwater"))
	assert_string_contains(r.describe(), "Water")
	assert_string_contains(r.describe(), "Steepwater")


func test_pipes_meet_machines_only_at_back_and_front():
	var m := _place(&"wet_grinder", Vector2i(0, 0))
	_place(&"pipe", Vector2i(-1, 0), Facing.NORTH)  # Back.
	_place(&"pipe", Vector2i(2, 1), Facing.NORTH)  # Front.
	_place(&"pipe", Vector2i(0, -1), Facing.NORTH)  # Side: no port.
	assert_not_null(w.fluids.input_network(m))
	assert_not_null(w.fluids.output_network(m))
	assert_ne(w.fluids.input_network(m), w.fluids.output_network(m))
	assert_eq(w.fluids.connection_mask(w.buildings.building_at(Vector2i(0, -1))), 0)


func test_steep_tank_soaks_corn_in_water_and_pipes_out_steepwater():
	var water := _tank(Vector2i(-2, 0), &"water", 1000.0)
	var tank := _place(&"steep_tank", Vector2i(0, 0))
	var out := _tank(Vector2i(3, 0))
	tank.machine.input.insert(data.item(&"corn"), 20)
	_run(data.recipe(&"steep_corn").time * 2 + 1.0)
	assert_eq(tank.machine.output.count(data.item(&"steeped_corn")), 20)
	assert_eq(out.fluid, data.fluid(&"steepwater"))
	assert_almost_eq(out.amount, 40.0, 0.01)
	water = w.fluids.network_at(Vector2i(-2, 0))  # Rebuilt since: ask again.
	assert_almost_eq(water.amount, 1000.0 - 80.0 - tank.machine.fluid_in, 0.01)


func test_machine_waits_for_its_fluid():
	var tank := _place(&"steep_tank", Vector2i(0, 0))
	_tank(Vector2i(3, 0))
	tank.machine.input.insert(data.item(&"corn"), 10)
	_run(3.0)
	assert_false(tank.machine.crafting, "no water piped in")
	assert_eq(tank.machine.input.count(data.item(&"corn")), 10)


func test_wrong_fluid_is_not_drawn_in():
	_tank(Vector2i(-2, 0), &"steepwater", 500.0)
	var tank := _place(&"steep_tank", Vector2i(0, 0))
	tank.machine.input.insert(data.item(&"corn"), 10)
	_run(2.0)
	assert_eq(tank.machine.fluid_in, 0.0)


func test_unpiped_fluid_product_stalls_the_machine():
	_tank(Vector2i(-2, 0), &"water", 1000.0)
	var tank := _place(&"steep_tank", Vector2i(0, 0))
	tank.machine.input.insert(data.item(&"corn"), 50)
	_run(data.recipe(&"steep_corn").time * 5)
	# Two crafts' worth of steepwater fills the buffer, then it stops.
	assert_almost_eq(tank.machine.fluid_out, 40.0, 0.01)
	assert_eq(tank.machine.output.count(data.item(&"steeped_corn")), 20)
	assert_false(tank.machine.crafting)


func test_the_whole_wet_mill():
	# Water -> steep tank -> wet grinder -> centrifuge -> dryer, each machine
	# piped straight into the next.
	_tank(Vector2i(-2, 0), &"water", 2500.0)
	var steep := _place(&"steep_tank", Vector2i(0, 0))
	_tank(Vector2i(3, 0))
	steep.machine.input.insert(data.item(&"corn"), 10)
	_run(14.0)
	var steeped := steep.machine.output.count(data.item(&"steeped_corn"))
	assert_eq(steeped, 10)
	assert_gt(w.fluids.network_at(Vector2i(3, 0)).amount, 0.0)

	# Wet grinder at y=10: water tank behind, mill starch pipe in front into the centrifuge.
	_tank(Vector2i(-2, 10), &"water", 500.0)
	var grinder := _place(&"wet_grinder", Vector2i(0, 10))
	_place(&"pipe", Vector2i(2, 10), Facing.NORTH)
	var centrifuge := _place(&"centrifuge", Vector2i(3, 10))
	_place(&"pipe", Vector2i(5, 10), Facing.NORTH)
	var dryer := _place(&"dryer", Vector2i(6, 10))  # 2x3 facing east: 3 wide, 2 tall.
	grinder.machine.input.insert(data.item(&"steeped_corn"), steeped)
	_run(30.0)
	assert_eq(grinder.machine.output.count(data.item(&"germ")), 2)
	assert_eq(grinder.machine.output.count(data.item(&"fiber")), 2)
	assert_gt(centrifuge.machine.output.count(data.item(&"gluten")), 0, "gluten separated")
	assert_gt(dryer.machine.output.count(data.item(&"starch")), 0, "starch dried")
	assert_lt(w.fluids.network_at(Vector2i(-2, 10)).amount, 500.0)
	assert_gt(w.fluids.network_at(Vector2i(-2, 0)).amount, 0.0)


func test_machine_fluid_buffers_survive_save_and_load():
	_tank(Vector2i(-2, 0), &"water", 1000.0)
	var tank := _place(&"steep_tank", Vector2i(0, 0))
	tank.machine.input.insert(data.item(&"corn"), 50)
	_run(data.recipe(&"steep_corn").time * 3)
	var fin := tank.machine.fluid_in
	var fout := tank.machine.fluid_out
	assert_gt(fout, 0.0)
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	var t2 := w2.buildings.building_at(Vector2i(1, 1))
	assert_almost_eq(t2.machine.fluid_in, fin, 0.01)
	assert_almost_eq(t2.machine.fluid_out, fout, 0.01)


func test_starch_contract_exists():
	var found := false
	for c in data.contracts:
		found = found or c.id == &"first_starch"
	assert_true(found)


func test_oil_press_turns_germ_into_oil_and_meal():
	var press := _place(&"oil_press", Vector2i(0, 0))
	_tank(Vector2i(2, 0))
	press.machine.input.insert(data.item(&"germ"), 8)
	_run(data.recipe(&"press_germ").time * 2 + 0.5)
	assert_eq(press.machine.output.count(data.item(&"germ_meal")), 4)
	var oil := w.fluids.network_at(Vector2i(2, 0))
	assert_eq(oil.fluid, data.fluid(&"corn_oil"))
	assert_almost_eq(oil.amount, 20.0, 0.01)


func test_feed_mixer_uses_up_fiber_meal_and_steepwater():
	_tank(Vector2i(-2, 0), &"steepwater", 100.0)
	var mixer := _place(&"feed_mixer", Vector2i(0, 0))
	mixer.machine.input.insert(data.item(&"fiber"), 4)
	mixer.machine.input.insert(data.item(&"germ_meal"), 2)
	_run(data.recipe(&"mix_gluten_feed").time * 2 + 0.5)
	assert_eq(mixer.machine.output.count(data.item(&"gluten_feed")), 8)
	assert_eq(mixer.machine.input.count(data.item(&"fiber")), 0)


func test_every_wet_mill_co_product_has_a_use():
	# Each thing the wet mill makes is an ingredient somewhere, or a contract
	# asks for it, or it's a final product (starch, oil).
	var used := {}
	for r in data.recipes:
		for a in r.inputs:
			used[a.item.id] = true
		for f in r.fluid_inputs:
			used[f.fluid.id] = true
	for c in data.contracts:
		for a in c.requirements:
			used[a.item.id] = true
	for id in [&"germ", &"fiber", &"gluten", &"steepwater", &"mill_starch", &"starch_slurry", &"germ_meal", &"gluten_meal", &"gluten_feed", &"starch"]:
		assert_true(used.has(id), "%s has a use" % id)


func test_a_jammed_co_product_is_reported():
	_tank(Vector2i(-2, 0), &"water", 1000.0)
	var tank := _place(&"steep_tank", Vector2i(0, 0))
	tank.machine.input.insert(data.item(&"corn"), 50)
	assert_false(w.machines.is_output_blocked(tank))
	_run(data.recipe(&"steep_corn").time * 5)
	assert_true(w.machines.is_output_blocked(tank), "steepwater has nowhere to go")
	_tank(Vector2i(3, 0))
	_run(1.0)
	assert_false(w.machines.is_output_blocked(tank), "piped away: running again")
