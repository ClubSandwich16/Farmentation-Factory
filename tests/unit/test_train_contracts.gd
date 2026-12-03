extends GutTest
## Train contracts: towns with goods yards, and trains unloading for the buyer.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func _finish(id: StringName) -> void:
	var c := w.contracts.contract(id)
	w.contracts.set_active(c)
	for a in c.requirements:
		w.pockets.insert(a.item, a.amount)
	w.contracts.deliver_from(w.pockets)
	assert_true(w.contracts.finished.has(id), "%s done" % id)


## Finishes the contracts before Kingsport's and returns its train contract.
func _open_kingsport() -> ContractDef:
	for id: StringName in [&"first_harvest", &"corn_meal", &"first_starch", &"feed_and_oil"]:
		_finish(id)
	return w.contracts.contract(&"kingsport_feed")


func _line(from: Vector2i, to: Vector2i) -> void:
	var step := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
	var t := from
	while true:
		w.buildings.place(data.building(&"rail"), t, Facing.NORTH)
		if t == to:
			break
		t += step


func _until(cond: Callable, max_seconds: float = 60.0) -> bool:
	for i in roundi(max_seconds * SimClock.TICK_RATE):
		if cond.call():
			return true
		w.step()
	return cond.call()


## A loop 0..20 by 0..8 with a Kingsport goods yard above (5, 0), an ordinary
## station by (15, 8), and a loco + wagon on the bottom line.
func _setup() -> Array:
	_line(Vector2i(0, 0), Vector2i(20, 0))
	_line(Vector2i(20, 1), Vector2i(20, 8))
	_line(Vector2i(19, 8), Vector2i(0, 8))
	_line(Vector2i(0, 7), Vector2i(0, 1))
	# Stand in for Kingsport's yard (the real one is placed far away by TownSystem).
	var yard := w.buildings.place(data.building(&"goods_yard"), Vector2i(5, -2), Facing.NORTH)
	w.buildings.set_setting(yard, &"kingsport")
	var home := w.buildings.place(data.building(&"train_station"), Vector2i(15, 9), Facing.NORTH)
	var t := w.place_car(data.building(&"locomotive"), Vector2i(10, 8), Facing.WEST)
	w.place_car(data.building(&"cargo_wagon"), Vector2i(13, 8), Facing.WEST)
	return [yard, home, t]


func _wagon(t: TrainSystem.Train) -> Inventory:
	for c in t.cars:
		if c.cargo:
			return c.cargo.inventory
	return null


func test_train_contracts_take_only_what_trains_bring():
	var c := _open_kingsport()
	assert_eq(c.route, &"train")
	assert_true(w.contracts.is_open(c))
	assert_eq(w.contracts.target_for(&"train", &"kingsport"), c)
	assert_null(w.contracts.target_for(&"train", &"millbrook"), "Millbrook buys by truck")
	assert_null(w.contracts.target_for(&"truck", &"kingsport"))
	w.contracts.set_active(c)
	w.pockets.insert(data.item(&"starch"), 50)
	assert_eq(w.contracts.deliver_from(w.pockets), 0, "no hand deliveries")
	assert_string_contains(c.route_text(), "Kingsport's goods yard")


func test_kingsport_gets_a_goods_yard_with_a_loop_of_track():
	var king := w.towns.town(&"kingsport")
	assert_eq(w.towns.routes_of(king), [&"train"] as Array[StringName])
	w.towns.ensure()
	assert_null(w.towns.anchor_of(king), "not before its contract opens")
	watch_signals(w.towns)
	_open_kingsport()
	w.towns.ensure()
	var yard := w.towns.yard_of(king)
	assert_not_null(yard)
	assert_signal_emit_count(w.towns, "town_appeared", 1)
	assert_null(w.towns.depot_of(king), "no truck depot: Kingsport only buys by train")
	assert_eq(w.towns.anchor_of(king), yard)
	assert_eq(w.towns.terminal_word(king), "goods yard")
	assert_eq(w.towns.town_of(yard), king)
	var dist := Vector2(yard.origin).length()
	assert_between(dist, float(king.distance - TownSystem.SEARCH - 2), float(king.distance + TownSystem.SEARCH + 2))
	var loop := TownSystem.loop_tiles(yard)
	assert_eq(loop.size(), 12, "a ring round the 2x2 yard")
	for tile in loop:
		assert_true(w.rails.is_rail(tile), "rail at %s" % tile)
	assert_not_null(w.trains.station_rail(yard))
	assert_eq(w.trains.station_name(yard), "Kingsport goods yard")
	assert_null(w.deconstruct(yard.origin, w.pockets), "the player can't remove it")
	assert_false(w.can_place(data.building(&"goods_yard"), Vector2i(3, 3), Facing.NORTH), "or build one")


func test_a_train_runs_round_the_yard_loop_and_stops_there():
	_open_kingsport()
	w.towns.ensure()
	var yard := w.towns.yard_of(w.towns.town(&"kingsport"))
	var o := yard.origin
	# On the top of the ring, heading east, just past the yard's stopping tile.
	var t := w.place_car(data.building(&"locomotive"), o + Vector2i(1, -1), Facing.EAST)
	assert_not_null(t, "the loco fits on the loop")
	w.trains.add_stop(t, yard)
	w.trains.set_running(t, true)
	assert_true(_until(func() -> bool: return t.waiting, 30.0), "went round the loop to the yard")
	assert_eq(t.trail[0], w.trains.station_rail(yard))


func test_the_buyer_unloads_what_the_contract_needs_and_the_train_moves_on():
	var c := _open_kingsport()
	var s := _setup()
	var t: TrainSystem.Train = s[2]
	var wagon := _wagon(t)
	var feed := data.item(&"gluten_feed")
	var wheat := data.item(&"wheat")
	wagon.insert(feed, 150)
	wagon.insert(wheat, 40)
	var fed := wagon.count(feed)
	assert_gt(fed, 0)
	w.trains.add_stop(t, s[0], TrainSystem.Wait.FULL)  # The rule is ignored at a yard.
	w.trains.add_stop(t, s[1], TrainSystem.Wait.TIME).seconds = 60
	w.trains.set_running(t, true)
	assert_true(_until(func() -> bool: return w.trains.yard_at(t) != null, 40.0), "arrived at the yard")
	assert_string_contains(w.trains.status(t), "Kingsport goods yard")
	assert_true(_until(func() -> bool: return t.current == 1, 60.0), "left once unloaded, despite 'until full'")
	assert_eq(w.contracts.delivered_to(c).get(&"gluten_feed", 0), mini(fed, 200), "the buyer took the feed")
	assert_eq(wagon.count(feed), 0)
	assert_eq(wagon.count(wheat), 40, "wheat stays: the buyer doesn't want it")
	assert_false(w.contracts.finished.has(c.id), "still needs starch")


func test_trains_finish_the_contract_and_get_paid():
	var c := _open_kingsport()
	var s := _setup()
	var t: TrainSystem.Train = s[2]
	var money := w.economy.money
	# Pretend earlier trains brought most of it; this one brings the rest.
	w.contracts.deliver(data.item(&"gluten_feed"), 190, &"train", &"kingsport")
	w.contracts.deliver(data.item(&"starch"), 95, &"train", &"kingsport")
	var wagon := _wagon(t)
	wagon.insert(data.item(&"gluten_feed"), 20)
	wagon.insert(data.item(&"starch"), 20)
	w.trains.add_stop(t, s[0])
	w.trains.add_stop(t, s[1], TrainSystem.Wait.TIME).seconds = 60
	w.trains.set_running(t, true)
	assert_true(_until(func() -> bool: return w.contracts.finished.has(c.id), 60.0), "finished by train")
	assert_eq(w.economy.money, money + c.reward_money)
	assert_true(_until(func() -> bool: return t.current == 1, 10.0), "and the train heads on")
	assert_eq(wagon.count(data.item(&"gluten_feed")), 10, "only what was needed was taken")
	assert_eq(wagon.count(data.item(&"starch")), 15)


func test_a_yard_with_no_buyer_takes_nothing():
	var s := _setup()
	var t: TrainSystem.Train = s[2]
	_wagon(t).insert(data.item(&"gluten_feed"), 30)
	assert_null(w.trains.buyer_at(s[0]))
	w.trains.add_stop(t, s[0])
	w.trains.add_stop(t, s[1], TrainSystem.Wait.TIME).seconds = 60
	w.trains.set_running(t, true)
	assert_true(_until(func() -> bool: return t.current == 1, 60.0), "passed through")
	assert_eq(_wagon(t).count(data.item(&"gluten_feed")), 30)


func test_ordinary_stations_keep_their_numbers_beside_a_yard():
	var s := _setup()
	assert_eq(w.trains.station_name(s[1]), "Station 1", "the yard takes no number")
	assert_eq(w.trains.station_rail(s[0]).y, 0, "a 2x2 yard finds the rail below it")


func test_goods_yards_survive_a_save_without_doubling_up():
	_open_kingsport()
	w.towns.ensure()
	var at := w.towns.yard_of(w.towns.town(&"kingsport")).origin
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	var yard := w2.towns.yard_of(w2.towns.town(&"kingsport"))
	assert_not_null(yard)
	assert_eq(yard.origin, at)
	var yards := 0
	for b: PlacedBuilding in w2.buildings.buildings.values():
		if b.def.goods_yard:
			yards += 1
	assert_eq(yards, 1)
	assert_eq(w2.trains.station_name(yard), "Kingsport goods yard")


func test_a_spur_into_the_loop_lets_trains_go_there_and_back():
	var s := _setup()
	var t: TrainSystem.Train = s[2]
	# A spur east off the home loop to a second yard whose ring starts at x = 31.
	_line(Vector2i(21, 4), Vector2i(30, 4))
	var far := w.buildings.place(data.building(&"goods_yard"), Vector2i(32, 3), Facing.NORTH)
	w.buildings.set_setting(far, &"kingsport")
	for tile in TownSystem.loop_tiles(far):
		w.buildings.place(data.building(&"rail"), tile, Facing.NORTH)
	w.trains.add_stop(t, far)
	w.trains.add_stop(t, s[1], TrainSystem.Wait.TIME).seconds = 60
	w.trains.set_running(t, true)
	assert_true(_until(func() -> bool: return w.trains.yard_at(t) == far, 60.0), "reached the far yard")
	assert_true(_until(func() -> bool: return t.current == 1 and t.waiting, 90.0), "came back round to the home station")
	assert_eq(t.trail[0], w.trains.station_rail(s[1]))
