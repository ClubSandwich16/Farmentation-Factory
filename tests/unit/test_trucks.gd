extends GutTest
## Roads, truck stops and trucks with routes.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func _road(from: Vector2i, to: Vector2i) -> void:
	var d := to - from
	var step := Vector2i(signi(d.x), signi(d.y))
	var t := from
	while true:
		w.buildings.place(data.building(&"road"), t, Facing.NORTH)
		if t == to:
			break
		t += step


func _stop(at: Vector2i) -> PlacedBuilding:
	return w.buildings.place(data.building(&"truck_stop"), at, Facing.NORTH)


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


## Two stops joined by an L of road: A at the west end, B at the east end.
func _route() -> Array:
	_road(Vector2i(0, 2), Vector2i(12, 2))
	_road(Vector2i(12, 3), Vector2i(12, 8))
	var a := _stop(Vector2i(0, 0))  # Covers (0..1, 0..1): road below at (0, 2).
	var b := _stop(Vector2i(13, 7))  # Road to its west at (12, 7).
	return [a, b]


func test_roads_join_and_path_finding_follows_them():
	_route()
	var path := w.trucks.find_path(Vector2i(0, 2), Vector2i(12, 8))
	assert_eq(path.size(), 13 + 6)
	assert_eq(path[0], Vector2i(0, 2))
	assert_eq(path[-1], Vector2i(12, 8))
	assert_eq(w.trucks.find_path(Vector2i(0, 2), Vector2i(5, 5)), [] as Array[Vector2i], "no road there")
	var mask := w.trucks.road_mask(Vector2i(12, 2))
	assert_eq(mask, (1 << Facing.WEST) | (1 << Facing.SOUTH), "corner")


func test_stops_find_their_road_and_are_named_in_build_order():
	var s := _route()
	assert_eq(w.trucks.road_tile_of(s[0]), Vector2i(0, 2))
	assert_eq(w.trucks.road_tile_of(s[1]), Vector2i(12, 7))
	assert_eq(w.trucks.stop_name(s[0]), "Stop 1")
	assert_eq(w.trucks.stop_name(s[1]), "Stop 2")
	var lonely := _stop(Vector2i(30, 30))
	assert_null(w.trucks.road_tile_of(lonely))
	assert_null(w.trucks.add_truck(lonely), "no road, no truck")


func test_truck_carries_goods_from_home_to_destination():
	var s := _route()
	var a: PlacedBuilding = s[0]
	var b: PlacedBuilding = s[1]
	var corn := data.item(&"corn")
	a.inventory.insert(corn, 120)
	w.trucks.set_destination(a, b)
	assert_eq(w.trucks.destination_of(a), b)
	var t := w.trucks.add_truck(a)
	assert_not_null(t)
	_run(2.0)  # Loading: 12 items/s, leaves when its 10 slots are full or the stop runs dry.
	assert_gt(t.cargo.count(corn), 0)
	_run(16.0)  # Loads all 120 (10 s), waits 2 s for more, drives 19 tiles (~5 s).
	assert_gt(b.inventory.count(corn), 0, "delivered")
	assert_eq(a.inventory.count(corn) + b.inventory.count(corn) + t.cargo.count(corn), 120, "nothing lost")


func test_truck_waits_at_home_without_a_destination():
	var s := _route()
	var a: PlacedBuilding = s[0]
	a.inventory.insert(data.item(&"corn"), 10)
	var t := w.trucks.add_truck(a)
	_run(5.0)
	assert_eq(t.state, TruckSystem.State.LOADING)
	assert_eq(TileGrid.world_to_tile(t.position), Vector2i(0, 2))


func test_cut_road_leaves_the_truck_stuck_until_fixed():
	var s := _route()
	var a: PlacedBuilding = s[0]
	a.inventory.insert(data.item(&"corn"), 50)
	w.trucks.set_destination(a, s[1])
	var t := w.trucks.add_truck(a)
	w.buildings.remove_at(Vector2i(6, 2))
	_run(8.0)  # Loads 50 (~4 s), waits 2 s, then finds no road.
	assert_eq(t.state, TruckSystem.State.STUCK)
	w.buildings.place(data.building(&"road"), Vector2i(6, 2), Facing.NORTH)
	_run(15.0)
	assert_gt(s[1].inventory.count(data.item(&"corn")), 0, "found its way once the road was back")


func test_demolishing_the_home_stop_removes_its_trucks():
	var s := _route()
	w.trucks.add_truck(s[0])
	w.buildings.remove_at(Vector2i(0, 0))
	w.step()
	assert_true(w.trucks.trucks.is_empty())


func test_a_stop_holds_at_most_six_trucks():
	var s := _route()
	for i in TruckSystem.MAX_PER_STOP:
		assert_not_null(w.trucks.add_truck(s[0]))
	assert_null(w.trucks.add_truck(s[0]))


func test_farmer_walks_on_roads():
	_road(Vector2i(2, 0), Vector2i(2, 0))
	assert_false(w.blocks_walking(Vector2i(2, 0)))


func test_inserters_fill_truck_stops():
	var s := _route()
	var src := w.buildings.place(data.building(&"chest"), Vector2i(-2, 0), Facing.NORTH)
	src.inventory.insert(data.item(&"corn"), 5)
	w.buildings.place(data.building(&"inserter"), Vector2i(-1, 0), Facing.EAST)
	_run(6.0)
	assert_eq(s[0].inventory.count(data.item(&"corn")), 5)


func test_trucks_survive_save_and_load():
	var s := _route()
	var a: PlacedBuilding = s[0]
	a.inventory.insert(data.item(&"corn"), 120)
	w.trucks.set_destination(a, s[1])
	var t := w.trucks.add_truck(a)
	_run(4.0)
	var carrying := t.cargo.total()
	assert_gt(carrying, 0)
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	assert_eq(w2.trucks.trucks.size(), 1)
	var t2 := w2.trucks.trucks[0]
	assert_eq(t2.cargo.total(), carrying)
	assert_eq(w2.trucks.destination_of(w2.buildings.building_at(Vector2i(0, 0))), w2.buildings.building_at(Vector2i(13, 7)))
	for i in SimClock.TICK_RATE * 15:
		w2.step()
	assert_gt(w2.buildings.building_at(Vector2i(13, 7)).inventory.count(data.item(&"corn")), 0, "kept going after loading")


## A truck stop at the west end of a road and a freight depot at the east end.
func _depot_route() -> Array:
	_road(Vector2i(0, 2), Vector2i(12, 2))
	var home := _stop(Vector2i(0, 0))
	# Stand in for Millbrook's depot right at the end of the road (the real
	# one is placed by TownSystem far away; see test_towns.gd).
	var depot := w.buildings.place(data.building(&"freight_depot"), Vector2i(11, 0), Facing.NORTH)
	w.buildings.set_setting(depot, &"millbrook")
	w.trucks.set_destination(home, depot)
	return [home, depot]


func _open_truck_contract() -> ContractDef:
	for id: StringName in [&"first_harvest", &"flour", &"pig_feed"]:
		var c := w.contracts.contract(id)
		w.contracts.set_active(c)
		for a in c.requirements:
			w.pockets.insert(a.item, a.amount)
		w.contracts.deliver_from(w.pockets)
	return w.contracts.contract(&"flour_wholesale")


func test_trucks_deliver_to_a_freight_depot_for_the_truck_contract():
	var c := _open_truck_contract()
	var s := _depot_route()
	var flour := data.item(&"flour")
	var wheat := data.item(&"wheat")
	s[0].inventory.insert(flour, 150)
	s[0].inventory.insert(wheat, 30)
	assert_null(w.trucks.add_truck(s[1]), "no trucks are based at a depot")
	assert_not_null(w.trucks.add_truck(s[0]))
	var money := w.economy.money
	_run(200.0)
	assert_true(w.contracts.finished.has(c.id), "trucks carried 120 flour to the depot")
	assert_gt(w.economy.money, money, "the buyer paid")
	assert_eq(s[0].inventory.count(wheat), 30, "wheat was never loaded: the buyer doesn't want it")
	assert_eq(s[0].inventory.count(flour) + w.trucks.trucks[0].cargo.count(flour), 30, "only what was needed left home")


func test_depot_takes_nothing_without_a_truck_contract():
	var s := _depot_route()
	var flour := data.item(&"flour")
	s[0].inventory.insert(flour, 20)
	w.trucks.add_truck(s[0])
	_run(30.0)
	assert_eq(s[0].inventory.count(flour), 20, "nothing loaded for a depot with no buyer")
	assert_eq(w.trucks.trucks[0].state, TruckSystem.State.LOADING)


func test_depots_only_take_their_own_towns_goods():
	_open_truck_contract()
	var s := _depot_route()
	w.buildings.set_setting(s[1], &"ashford")
	s[0].inventory.insert(data.item(&"flour"), 40)
	w.trucks.add_truck(s[0])
	_run(30.0)
	assert_eq(w.contracts.still_needed(data.item(&"flour"), w.contracts.contract(&"flour_wholesale")), 120, "Ashford doesn't buy Millbrook's flour")
	assert_eq(w.trucks.stop_name(s[1]), "Ashford depot")
	assert_eq(w.trucks.stop_name(s[0]), "Stop 1", "depots don't take stop numbers")
