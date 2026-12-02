extends GutTest
## Fences, gates, traps and sprayers.

var data: GameData
var w: World
var corn: CropDef


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	corn = data.crops[0] if data.crops[0].id == &"corn" else data.crops[1]


func _field(origin: Vector2i, size: int) -> void:
	var seeds := Inventory.new(10)
	for y in size:
		for x in size:
			var t := origin + Vector2i(x, y)
			w.fields.till(t)
			seeds.insert(corn.item, 1)
			w.crops.plant(t, corn, seeds)


func _place(id: StringName, at: Vector2i) -> PlacedBuilding:
	return w.buildings.place(data.building(id), at, Facing.NORTH)


## A ring of fence round the box from `a` to `b` (inclusive), one tile out.
func _fence_round(a: Vector2i, b: Vector2i) -> void:
	for x in range(a.x - 1, b.x + 2):
		_place(&"fence", Vector2i(x, a.y - 1))
		_place(&"fence", Vector2i(x, b.y + 1))
	for y in range(a.y, b.y + 1):
		_place(&"fence", Vector2i(a.x - 1, y))
		_place(&"fence", Vector2i(b.x + 1, y))


func _animal_at(pos: Vector2i, target: Vector2i) -> ThreatSystem.Animal:
	var a := ThreatSystem.Animal.new()
	a.position = TileGrid.tile_center(pos)
	a.home = a.position
	a.target = target
	w.threats.animals.append(a)
	return a


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


func test_animals_walk_round_a_partial_fence():
	_field(Vector2i(0, 0), 4)
	for y in range(-3, 7):
		_place(&"fence", Vector2i(-2, y))  # A wall on the west side only.
	w.threats.level = 1.0
	var a := _animal_at(Vector2i(-10, 1), Vector2i(0, 1))
	var before := w.crops.crops.size()
	_run(30.0)
	assert_lt(w.crops.crops.size(), before, "found a way round and ate")
	assert_true(a.meals > 0 or not w.threats.animals.has(a))


func test_a_fenced_field_is_safe():
	_field(Vector2i(0, 0), 4)
	_fence_round(Vector2i(0, 0), Vector2i(3, 3))
	w.threats.level = 1.0
	var a := _animal_at(Vector2i(-10, 1), Vector2i(0, 1))
	var before := w.crops.crops.size()
	_run(20.0)
	assert_eq(w.crops.crops.size(), before, "nothing eaten")
	assert_eq(a.state, ThreatSystem.AnimalState.LEAVE)


func test_trap_catches_an_animal_and_re_arms():
	_field(Vector2i(0, 0), 2)
	var trap := _place(&"trap", Vector2i(-4, 0))
	w.threats.level = 1.0
	var a := _animal_at(Vector2i(-10, 0), Vector2i(0, 0))
	_run(5.0)
	assert_false(w.threats.animals.has(a), "caught")
	assert_gt(trap.progress, 0, "re-arming")
	_run(ThreatSystem.TRAP_RESET + 1.0)
	assert_eq(trap.progress, 0, "armed again")


func test_sprayer_clears_and_keeps_off_pests():
	_field(Vector2i(0, 0), 6)
	w.crops.pests[Vector2i(1, 1)] = true
	w.crops.pests[Vector2i(5, 5)] = true  # Out of reach (radius 3 from (1, 1) is 0..4).
	_place(&"sprayer", Vector2i(1, -1))
	_place(&"tank", Vector2i(-2, -2))
	_place(&"pipe", Vector2i(0, -1))
	var net := w.fluids.network_at(Vector2i(-2, -2))
	net.budget = 1e9
	net.add(data.fluid(&"water"), 1000.0)
	w.threats.level = ThreatSystem.HARSH
	w.tick = Calendar.SEASON_DAYS * 240 * 60  # Summer.
	_run(ThreatSystem.PEST_EVERY * SimClock.TICK_SECONDS * 1.2)
	assert_false(w.crops.pests.has(Vector2i(1, 1)), "sprayed away")
	assert_true(w.crops.pests.has(Vector2i(5, 5)), "out of reach")
	for i in 30:
		w.threats._roll_pests(Calendar.Season.SUMMER)
	for t: Vector2i in w.crops.pests:
		assert_false(w.threats.sprayed(t), "no pests where it sprays")


func test_dry_sprayer_does_nothing():
	_field(Vector2i(0, 0), 3)
	w.crops.pests[Vector2i(1, 1)] = true
	_place(&"sprayer", Vector2i(1, -1))
	w.threats.level = 1.0
	_run(ThreatSystem.PEST_EVERY * SimClock.TICK_SECONDS * 1.2)
	assert_true(w.crops.pests.has(Vector2i(1, 1)))


func test_defences_are_in_their_own_tab_and_protection_needs_research():
	var w2 := World.new(data, 1)
	assert_true(w2.research.is_building_unlocked(data.building(&"fence")))
	assert_true(w2.research.is_building_unlocked(data.building(&"trap")))
	assert_false(w2.research.is_building_unlocked(data.building(&"sprayer")))
	assert_null(data.building(&"scare_turret"), "no scare turret")
	assert_eq(data.buildings_in(&"defense").size(), 4)


func test_gates_let_the_farmer_through_but_not_animals():
	_field(Vector2i(0, 0), 4)
	_fence_round(Vector2i(0, 0), Vector2i(3, 3))
	w.buildings.remove_at(Vector2i(-1, 1))
	_place(&"gate", Vector2i(-1, 1))
	assert_false(w.blocks_walking(Vector2i(-1, 1)), "farmer walks through")
	assert_true(w.blocks_walking(Vector2i(-1, 2)), "but not through the fence")
	assert_true(w.threats.blocks_animals(Vector2i(-1, 1)))
	w.threats.level = 1.0
	var a := _animal_at(Vector2i(-10, 1), Vector2i(0, 1))
	_run(15.0)
	assert_eq(a.meals, 0)


func test_old_saves_drop_scare_turrets():
	var d := SaveGame.to_dict(w)
	d["format"] = 22
	(d["buildings"] as Array).append({"uid": 999, "id": "scare_turret", "x": 50, "y": 50, "facing": 0})
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, d)
	assert_true(report.ok, report.error)
	assert_true(report.warnings.is_empty(), "dropped quietly")
