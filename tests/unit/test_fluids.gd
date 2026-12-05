extends GutTest
## Pipes, tanks, pumps, water pumps and sprinklers.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func _b(id: StringName) -> BuildingDef:
	return data.building(id)


func _pipes(from: Vector2i, n: int, step := Vector2i(1, 0)) -> void:
	for i in n:
		w.buildings.place(_b(&"pipe"), from + step * i, Facing.NORTH)


func _run(ticks: int) -> void:
	for i in ticks:
		w.step()


## A water tile with at least `land` buildable tiles of land east of it.
func _shore(land: int = 10) -> Vector2i:
	for r in range(20, 600):
		for y in [-r, r]:
			for x in range(-r, r + 1):
				var t := Vector2i(x, y)
				if w.terrain.ground_at(t) != Terrain.Ground.WATER:
					continue
				var ok := true
				for k in range(1, land + 1):
					ok = ok and w.terrain.can_build(t + Vector2i(k, 0)) and w.terrain.ground_at(t + Vector2i(k, 0)) != Terrain.Ground.WATER
				if ok:
					return t
	return Vector2i(1 << 20, 0)


func test_connected_pipes_make_one_network():
	_pipes(Vector2i(0, 0), 5)
	_pipes(Vector2i(0, 3), 3)
	assert_eq(w.fluids.networks.size() if w.fluids.network_at(Vector2i(0, 0)) else 0, 2)
	var net := w.fluids.network_at(Vector2i(4, 0))
	assert_eq(net.members.size(), 5)
	assert_eq(net.capacity, 500.0)
	assert_same(net, w.fluids.network_at(Vector2i(0, 0)))
	assert_ne(net, w.fluids.network_at(Vector2i(0, 3)))


func test_pipe_shape_follows_connections():
	_pipes(Vector2i(0, 0), 3)
	w.buildings.place(_b(&"pipe"), Vector2i(1, 1), Facing.NORTH)
	var mid := w.buildings.building_at(Vector2i(1, 0))
	var mask := w.fluids.connection_mask(mid)
	assert_eq(mask, (1 << Facing.EAST) | (1 << Facing.WEST) | (1 << Facing.SOUTH))


func test_tank_joins_pipes_on_any_side():
	w.buildings.place(_b(&"tank"), Vector2i(0, 0), Facing.NORTH)
	_pipes(Vector2i(2, 1), 3)
	w.buildings.place(_b(&"pipe"), Vector2i(0, -1), Facing.NORTH)
	var net := w.fluids.network_at(Vector2i(0, 0))
	assert_eq(net.members.size(), 5)
	assert_eq(net.capacity, 2500.0 + 400.0)


func test_water_pump_needs_water_behind_it():
	var water := _shore()
	assert_eq(w.terrain.ground_at(water), Terrain.Ground.WATER)
	var land := water + Vector2i(1, 0)
	assert_null(w.place(_b(&"water_pump"), land, Facing.WEST), "facing the water: back is land")
	assert_null(w.place(_b(&"water_pump"), water + Vector2i(3, 0), Facing.EAST), "not on the shore")
	assert_not_null(w.place(_b(&"water_pump"), land, Facing.EAST))


func test_water_pump_fills_pipes_at_its_rate():
	var land := _shore() + Vector2i(1, 0)
	w.place(_b(&"water_pump"), land, Facing.EAST)
	w.buildings.place(_b(&"tank"), land + Vector2i(1, 0), Facing.NORTH)
	_run(SimClock.TICK_RATE)  # One second.
	var net := w.fluids.network_at(land)
	assert_eq(net.fluid, data.fluid(&"water"))
	assert_almost_eq(net.amount, _b(&"water_pump").fluid_rate, 1.0)
	assert_true(w.buildings.building_at(land).phase == 1, "working")


func test_water_pump_stops_when_full():
	var land := _shore() + Vector2i(1, 0)
	w.place(_b(&"water_pump"), land, Facing.EAST)
	w.buildings.place(_b(&"pipe"), land + Vector2i(1, 0), Facing.NORTH)
	_run(SimClock.TICK_RATE * 5)
	var net := w.fluids.network_at(land)
	assert_almost_eq(net.amount, net.capacity, 0.001)
	assert_eq(w.buildings.building_at(land).phase, 0, "idle when full")


func test_pump_moves_fluid_one_way_at_its_rate():
	_pipes(Vector2i(0, 0), 2)
	w.buildings.place(_b(&"pump"), Vector2i(2, 0), Facing.EAST)
	w.buildings.place(_b(&"tank"), Vector2i(3, 0), Facing.NORTH)
	var src := w.fluids.network_at(Vector2i(0, 0))
	var dst := w.fluids.network_at(Vector2i(3, 0))
	assert_ne(src, dst, "a pump splits networks")
	src.budget = 1e9
	src.add(data.fluid(&"water"), 200.0)
	w.step()
	var per_tick := _b(&"pump").fluid_rate * SimClock.TICK_SECONDS
	assert_almost_eq(dst.amount, per_tick, 0.001)
	assert_almost_eq(src.amount, 200.0 - per_tick, 0.001)
	_run(SimClock.TICK_RATE * 3)
	assert_almost_eq(src.amount, 0.0, 0.001, "emptied")
	assert_almost_eq(dst.amount, 200.0, 0.001)
	assert_null(src.fluid, "an empty network holds no fluid")
	# Nothing flows back.
	_run(30)
	assert_almost_eq(dst.amount, 200.0, 0.001)


func test_fluid_survives_networks_joining_and_splitting():
	_pipes(Vector2i(0, 0), 4)
	var net := w.fluids.network_at(Vector2i(0, 0))
	net.budget = 1e9
	net.add(data.fluid(&"water"), 400.0)  # Full.
	_pipes(Vector2i(4, 0), 4)  # Join an empty line: the level halves.
	var joined := w.fluids.network_at(Vector2i(7, 0))
	assert_almost_eq(joined.amount, 400.0, 0.01)
	assert_almost_eq(joined.fill(), 0.5, 0.01)
	w.buildings.remove_at(Vector2i(3, 0))  # Split: lose that pipe's share.
	var left := w.fluids.network_at(Vector2i(0, 0))
	var right := w.fluids.network_at(Vector2i(7, 0))
	assert_ne(left, right)
	assert_almost_eq(left.amount, 150.0, 0.01)
	assert_almost_eq(right.amount, 200.0, 0.01)


func test_long_networks_pass_less():
	_pipes(Vector2i(0, 0), 10)
	_pipes(Vector2i(0, 5), 400)
	var short := w.fluids.network_at(Vector2i(0, 0))
	var long := w.fluids.network_at(Vector2i(0, 5))
	assert_gt(short.throughput(), long.throughput() * 2.5)


func test_sprinkler_waters_nearby_fields():
	var t := Vector2i(2, 0)
	w.till(t)
	w.till(Vector2i(10, 0))
	w.fields.set_soil(t, 0.5, 0.2)
	w.fields.set_soil(Vector2i(10, 0), 0.5, 0.2)
	w.buildings.place(_b(&"sprinkler"), Vector2i(0, 0), Facing.NORTH)
	w.buildings.place(_b(&"tank"), Vector2i(-2, 0), Facing.NORTH)
	var net := w.fluids.network_at(Vector2i(0, 0))
	net.budget = 1e9
	net.add(data.fluid(&"water"), 1000.0)
	_run(SimClock.TICK_RATE * 10)
	assert_gt(w.fields.moisture(t), 0.35, "watered")
	assert_lt(w.fields.moisture(Vector2i(10, 0)), 0.3, "out of reach")
	assert_lt(net.amount, 1000.0 - _b(&"sprinkler").fluid_rate * 9.0, "used water")


func test_dry_sprinkler_does_nothing():
	# Same field with and without a dry sprinkler: only natural drift either way.
	var bare := World.new(data, 42)
	for world in [w, bare]:
		world.till(Vector2i(1, 0))
		world.fields.set_soil(Vector2i(1, 0), 0.5, 0.2)
	w.buildings.place(_b(&"sprinkler"), Vector2i(0, 0), Facing.NORTH)
	for i in SimClock.TICK_RATE * 3:
		w.step()
		bare.step()
	assert_almost_eq(w.fields.moisture(Vector2i(1, 0)), bare.fields.moisture(Vector2i(1, 0)), 0.0001)
	assert_eq(w.buildings.building_at(Vector2i(0, 0)).phase, 0)


func test_fluid_survives_save_and_load():
	_pipes(Vector2i(0, 0), 3)
	w.buildings.place(_b(&"tank"), Vector2i(3, 0), Facing.NORTH)
	var net := w.fluids.network_at(Vector2i(0, 0))
	net.budget = 1e9
	net.add(data.fluid(&"water"), 1000.0)
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(w)))
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, d)
	assert_true(report.ok, report.error)
	var net2 := w2.fluids.network_at(Vector2i(0, 0))
	assert_almost_eq(net2.amount, 1000.0, 0.05)
	assert_eq(net2.fluid, data.fluid(&"water"))
	assert_eq(net2.members.size(), 4)


# --- Overflow valve ---

func test_an_overflow_valve_passes_only_the_surplus():
	var wd := World.new(GameData.load_default(), 42)
	wd.research.unlock_everything()
	var d := wd.data
	var tank := wd.buildings.place(d.building(&"tank"), Vector2i(0, 0), Facing.NORTH)
	wd.buildings.place(d.building(&"overflow_valve"), Vector2i(2, 0), Facing.EAST)
	var out := wd.buildings.place(d.building(&"tank"), Vector2i(3, 0), Facing.NORTH)
	var src := wd.fluids.network_of(tank)
	src.budget = 1e9
	src.add(d.fluid(&"water"), 1500.0)  # 60% of 2500: below the valve's 80%
	for i in 60:
		wd.step()
	assert_almost_eq(wd.fluids.network_of(out).amount, 0.0, 0.01, "closed below its level")
	src = wd.fluids.network_of(tank)
	src.budget = 1e9
	src.add(d.fluid(&"water"), 900.0)  # now 96%
	for i in 120:
		wd.step()
	assert_almost_eq(wd.fluids.network_of(tank).amount, 2000.0, 1.0, "drained down to 80% and no further")
	assert_almost_eq(wd.fluids.network_of(out).amount, 400.0, 1.0, "the surplus passed on")
