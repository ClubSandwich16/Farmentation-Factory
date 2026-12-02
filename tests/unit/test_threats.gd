extends GutTest
## Pests, wildlife and contamination.

var data: GameData
var w: World
var corn: CropDef
var wheat: CropDef


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	corn = data.crops[0] if data.crops[0].id == &"corn" else data.crops[1]
	wheat = data.crops[1] if corn == data.crops[0] else data.crops[0]


## A block of `crop` (or a checkerboard of corn and wheat), size x size.
func _field(origin: Vector2i, size: int, mixed := false) -> void:
	var seeds := Inventory.new(10)
	for y in size:
		for x in size:
			var t := origin + Vector2i(x, y)
			w.fields.till(t)
			var c := (wheat if (x + y) % 2 == 1 else corn) if mixed else corn
			seeds.insert(c.item, 1)
			w.crops.plant(t, c, seeds)


const SUMMER := Calendar.SEASON_DAYS * 240 * 60  # First tick of summer.


func _run(ticks: int) -> void:
	for i in ticks:
		w.step()


func test_off_means_nothing_happens():
	_field(Vector2i(0, 0), 8)
	w.tick = SUMMER
	_run(ThreatSystem.PEST_EVERY * 60)
	assert_true(w.crops.pests.is_empty())
	assert_true(w.threats.animals.is_empty())


func test_monoculture():
	_field(Vector2i(0, 0), 7)
	assert_almost_eq(w.threats.monoculture(Vector2i(3, 3)), 1.0, 0.001)
	_field(Vector2i(20, 0), 7, true)
	var m := w.threats.monoculture(Vector2i(23, 3))
	assert_between(m, 0.4, 0.6)


func test_pests_find_monoculture_in_summer_and_spread():
	_field(Vector2i(0, 0), 10)
	w.threats.level = ThreatSystem.HARSH
	w.tick = SUMMER
	_run(ThreatSystem.PEST_EVERY * 40)
	assert_gt(w.crops.pests.size(), 3, "pests found the cornfield and spread")


func test_mixed_planting_gets_fewer_pests():
	var counts := []
	for mixed in [false, true]:
		var total := 0
		for trial in 4:
			w = World.new(data, 100 + trial)
			_field(Vector2i(0, 0), 10, mixed)
			w.threats.level = ThreatSystem.NORMAL
			w.tick = SUMMER
			for i in 20:
				w.threats._roll_pests(Calendar.Season.SUMMER)
			total += w.crops.pests.size()
		counts.append(total)
	assert_lt(counts[1], counts[0], "mixed fields suffer less")


func test_no_pests_in_winter():
	_field(Vector2i(0, 0), 8)
	w.threats.level = ThreatSystem.HARSH
	for i in 50:
		w.threats._roll_pests(Calendar.Season.WINTER)
	assert_true(w.crops.pests.is_empty())


func test_pests_slow_growth_and_halve_the_harvest():
	_field(Vector2i(0, 0), 2)
	w.crops.pests[Vector2i(0, 0)] = true
	_run(600)
	assert_lt(w.crops.growth_at(Vector2i(0, 0)), w.crops.growth_at(Vector2i(1, 0)) * 0.5)
	w.crops.crops[Vector2i(0, 0)][1] = 1.0
	w.crops.crops[Vector2i(1, 0)][1] = 1.0
	var inv := Inventory.new(10)
	var sick := w.crops.harvest(Vector2i(0, 0), inv)
	var healthy := w.crops.harvest(Vector2i(1, 0), inv)
	assert_lte(sick, maxi(1, healthy / 2) + 1)
	assert_false(w.crops.pests.has(Vector2i(0, 0)), "harvesting clears them")


func test_wildlife_comes_for_big_farms_and_eats():
	_field(Vector2i(0, 0), 3)  # Too small to notice.
	w.threats.level = 50.0
	for i in 10:
		w.threats._roll_wildlife()
	assert_true(w.threats.animals.is_empty(), "small farms are left alone")
	_field(Vector2i(10, 0), 6)
	var before := w.crops.crops.size()
	w.threats._roll_wildlife()
	assert_eq(w.threats.animals.size(), 1)
	var a: ThreatSystem.Animal = w.threats.animals[0]
	w.threats.level = 1.0
	_run(SimClock.TICK_RATE * 60)
	assert_lt(w.crops.crops.size(), before, "ate something")
	assert_between(a.meals, 1, ThreatSystem.MEALS, "each animal eats a few, then leaves")
	_run(SimClock.TICK_RATE * 60)
	assert_false(w.threats.animals.has(a), "went home")


func test_contamination_stops_a_machine_until_cleaned():
	var tank := w.buildings.place(data.building(&"steep_tank"), Vector2i(0, 0), Facing.EAST)
	w.buildings.place(data.building(&"tank"), Vector2i(-2, 0), Facing.NORTH)
	var net := w.fluids.network_at(Vector2i(-2, 0))
	net.budget = 1e9
	net.add(data.fluid(&"water"), 2500.0)
	w.buildings.place(data.building(&"tank"), Vector2i(3, 0), Facing.NORTH)
	tank.machine.input.insert(data.item(&"corn"), 50)
	w.threats.level = 1000.0  # Certain.
	_run(roundi(data.recipe(&"steep_corn").time * SimClock.TICK_RATE) + 5)
	assert_true(tank.machine.contaminated)
	var corn_left := tank.machine.input.count(data.item(&"corn"))
	_run(SimClock.TICK_RATE * 20)
	assert_eq(tank.machine.input.count(data.item(&"corn")), corn_left, "stopped")
	w.threats.clean(tank)
	w.threats.level = 0.0
	_run(SimClock.TICK_RATE * 2)
	assert_lt(tank.machine.input.count(data.item(&"corn")), corn_left, "running again")


func test_buildings_without_risk_never_get_contaminated():
	var oven := w.buildings.place(data.building(&"oven"), Vector2i(0, 0), Facing.NORTH)
	oven.machine.input.insert(data.item(&"flour"), 20)
	w.threats.level = 1000.0
	_run(SimClock.TICK_RATE * 30)
	assert_false(oven.machine.contaminated)


func test_threats_survive_save_and_load():
	_field(Vector2i(0, 0), 6)
	_field(Vector2i(10, 0), 6)
	w.threats.level = ThreatSystem.NORMAL
	w.crops.pests[Vector2i(2, 2)] = true
	w.threats.level = 50.0
	w.threats._roll_wildlife()
	w.threats.level = ThreatSystem.NORMAL
	var tank := w.buildings.place(data.building(&"steep_tank"), Vector2i(30, 0), Facing.EAST)
	tank.machine.contaminated = true
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	assert_eq(w2.threats.level, ThreatSystem.NORMAL)
	assert_true(w2.crops.pests.has(Vector2i(2, 2)))
	assert_eq(w2.threats.animals.size(), 1)
	assert_true(w2.buildings.building_at(Vector2i(31, 1)).machine.contaminated)


func test_older_saves_have_threats_off():
	var d := SaveGame.to_dict(w)
	d["format"] = 18
	d.erase("threats")
	var w2 := World.new(data, 1)
	w2.threats.level = 1.0
	assert_true(SaveGame.load_into(w2, d).ok)
	assert_eq(w2.threats.level, 0.0)


func test_difficulty_off_clears_everything():
	_field(Vector2i(0, 0), 6)
	_field(Vector2i(10, 0), 6)
	w.threats.set_level(ThreatSystem.NORMAL)
	w.crops.pests[Vector2i(1, 1)] = true
	w.threats.level = 50.0
	w.threats._roll_wildlife()
	var tank := w.buildings.place(data.building(&"steep_tank"), Vector2i(30, 0), Facing.EAST)
	tank.machine.contaminated = true
	w.threats.set_level(ThreatSystem.OFF)
	assert_true(w.crops.pests.is_empty())
	assert_true(w.threats.animals.is_empty())
	assert_false(tank.machine.contaminated)
	assert_eq(w.threats.level_name(), "Off")


func test_kinds_switch_off_one_at_a_time():
	_field(Vector2i(0, 0), 10)
	w.threats.set_level(ThreatSystem.HARSH)
	w.threats.set_kind(&"pests", false)
	w.tick = SUMMER
	_run(ThreatSystem.PEST_EVERY * 30)
	assert_true(w.crops.pests.is_empty(), "pests off")
	w.threats.set_kind(&"pests", true)
	_run(ThreatSystem.PEST_EVERY * 30)
	assert_false(w.crops.pests.is_empty(), "pests back on")
	w.threats.set_kind(&"pests", false)
	assert_true(w.crops.pests.is_empty(), "and cleared when switched off")


func test_level_names():
	w.threats.set_level(ThreatSystem.COZY)
	assert_eq(w.threats.level_name(), "Cozy")
	w.threats.set_level(ThreatSystem.HARSH)
	assert_eq(w.threats.level_name(), "Harsh")


func test_difficulty_settings_are_saved():
	w.threats.set_level(ThreatSystem.COZY)
	w.threats.set_kind(&"wildlife", false)
	var w2 := World.new(data, 1)
	assert_true(SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w)))).ok)
	assert_eq(w2.threats.level, ThreatSystem.COZY)
	assert_false(w2.threats.wildlife_on)
	assert_true(w2.threats.pests_on)


func test_saves_from_the_no_wildlife_build_load():
	var d := SaveGame.to_dict(w)
	d["format"] = 21
	d["threats"]["kinds"] = [true, false]
	var w2 := World.new(data, 1)
	assert_true(SaveGame.load_into(w2, d).ok)
	assert_true(w2.threats.wildlife_on, "wildlife back on")
	assert_false(w2.threats.contamination_on, "contamination switch kept")
