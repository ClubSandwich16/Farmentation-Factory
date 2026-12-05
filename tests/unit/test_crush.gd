extends GutTest
## M11 crush plant: prep, hexane extraction loop, screw press, edible oil refinery.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func _tank(at: Vector2i, fid: StringName = &"", amount := 0.0) -> void:
	w.buildings.place(data.building(&"tank"), at, Facing.NORTH)
	if fid != &"":
		var net := w.fluids.network_at(at)
		net.budget = 1e9
		net.add(data.fluid(fid), amount)


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


func _machine(id: StringName, recipe: StringName) -> PlacedBuilding:
	var m := w.buildings.place(data.building(id), Vector2i(0, 0), Facing.EAST)
	w.machines.set_recipe(m, data.recipe(recipe))
	return m


func test_soybeans_crack_and_flake():
	var cr := _machine(&"cracker_dehuller", &"crack_dehull")
	cr.machine.input.insert(data.item(&"soybean"), 10)
	_run(data.recipe(&"crack_dehull").time + 0.5)
	assert_eq(cr.machine.output.count(data.item(&"cracked_soybeans")), 9)
	assert_eq(cr.machine.output.count(data.item(&"soy_hulls")), 1, "hulls off")


func test_the_hexane_loop_extracts_and_recovers_solvent():
	# Extractor: flakes + hexane -> miscella + marc.
	_tank(Vector2i(-2, 0), &"hexane", 100.0)
	var ex := _machine(&"solvent_extractor", &"extract_soy")
	_tank(Vector2i(3, 0))
	ex.machine.input.insert(data.item(&"soy_flakes"), 9)
	_run(data.recipe(&"extract_soy").time + 0.5)
	assert_eq(ex.machine.output.count(data.item(&"soy_marc")), 9)
	assert_eq(w.fluids.network_at(Vector2i(3, 0)).fluid, data.fluid(&"miscella"))


func test_the_stripper_gives_crude_oil_and_hexane_back():
	w = World.new(data, 7)
	w.research.unlock_everything()
	_tank(Vector2i(-2, 0), &"miscella", 80.0)
	_machine(&"miscella_stripper", &"strip_miscella")
	_tank(Vector2i(0, 2), &"steam", 100.0)  # right side
	_tank(Vector2i(0, -2))  # left side: hexane
	_tank(Vector2i(2, 0))  # front: oil
	_run(data.recipe(&"strip_miscella").time * 2 + 0.5)
	assert_eq(w.fluids.network_at(Vector2i(2, 0)).fluid, data.fluid(&"soy_oil"))
	assert_almost_eq(w.fluids.network_at(Vector2i(2, 0)).amount, 40.0, 0.01)
	assert_eq(w.fluids.network_at(Vector2i(0, -2)).fluid, data.fluid(&"hexane"))


func test_hexane_is_lost_a_little_each_round_so_it_must_be_topped_up():
	var used := data.recipe(&"extract_soy").fluid_in().amount
	var back := data.recipe(&"strip_miscella").fluid_side_out().amount + data.recipe(&"desolventize").fluid_out().amount
	assert_lt(back, used, "a small loss, like the real plant")
	assert_gt(back, used * 0.9)


func test_a_solvent_tank_buys_hexane_while_there_is_room():
	var tank := w.buildings.place(data.building(&"solvent_tank"), Vector2i(0, 0), Facing.NORTH)
	var money := w.economy.money
	_run(3.0)
	var net := w.fluids.network_of(tank)
	assert_eq(net.fluid, data.fluid(&"hexane"))
	assert_gt(net.amount, 0.0)
	assert_lt(w.economy.money, money, "paid for it")
	_run(30.0)
	assert_almost_eq(w.fluids.network_of(tank).amount, tank.def.fluid_capacity, 0.5, "stops when full")


func test_corn_germ_shares_the_flaker_and_goes_through_the_screw_press():
	var fl := _machine(&"conditioner_flaker", &"flake_germ")
	_tank(Vector2i(-2, 0), &"steam", 100.0)
	fl.machine.input.insert(data.item(&"dried_germ"), 4)
	_run(data.recipe(&"flake_germ").time + 0.5)
	assert_eq(fl.machine.output.count(data.item(&"germ_flakes")), 4)
	assert_gt(data.recipe(&"press_germ_flakes").fluid_out().amount, data.recipe(&"press_dried_germ").fluid_out().amount, "the expeller gets more oil")


func test_the_oil_refinery_makes_rbd_oil_worth_more_than_crude():
	var yield_ := data.recipe(&"deodorize_oil").fluid_out().amount / data.recipe(&"degum_soy_oil").fluid_in().amount
	assert_between(yield_, 0.8, 0.95, "refined oil is most of the crude")
	assert_gt(17.0 * data.fluid(&"rbd_oil").value, 20.0 * data.fluid(&"soy_oil").value)
	var de := _machine(&"deodorizer", &"deodorize_oil")
	_tank(Vector2i(-2, 0), &"bleached_oil", 100.0)
	_tank(Vector2i(0, 2), &"steam", 100.0)  # right side of a 3x2 facing east
	_tank(Vector2i(0, -2))
	_tank(Vector2i(3, 0))
	_run(data.recipe(&"deodorize_oil").time + 0.5)
	assert_eq(w.fluids.network_at(Vector2i(3, 0)).fluid, data.fluid(&"rbd_oil"))
	assert_eq(w.fluids.network_at(Vector2i(0, -2)).fluid, data.fluid(&"deodorizer_distillate"))
	assert_eq(w.machines.idle_reason(de).contains("can't get out"), false)


func test_research_and_planner_cover_the_crush_plant():
	assert_true(data.research_def(&"crushing").unlocks_buildings.has(data.building(&"solvent_extractor")))
	assert_true(data.research_def(&"edible_oil").prerequisites.has(data.research_def(&"crushing")))
	var p := ProductionPlanner.new(data)
	var steps := p.plan(&"rbd_oil", 60.0)
	assert_true(steps.any(func(s: ProductionPlanner.Step) -> bool: return s.id == &"soybean"), "planned back to soybeans")
	assert_eq(data.problems(), PackedStringArray())
