extends GutTest
## Sea contracts: Kingsport's quay, the harbour ship, and trains handing it cargo.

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
	if c.route == &"local":
		w.contracts.set_active(c)
		for a in c.requirements:
			w.pockets.insert(a.item, a.amount)
		w.contracts.deliver_from(w.pockets)
	else:
		for a in c.requirements:
			w.contracts.deliver(a.item, a.amount, c.route, (c.town as TownDef).id)
	assert_true(w.contracts.finished.has(id), "%s done" % id)


## Finishes the contracts before Saltmere's and returns its sea contract.
func _open_saltmere() -> ContractDef:
	for id: StringName in [&"first_harvest", &"corn_meal", &"first_starch", &"feed_and_oil", &"kingsport_feed"]:
		_finish(id)
	w.towns.ensure()
	return w.contracts.contract(&"saltmere_biscuits")


func _until(cond: Callable, max_seconds: float = 60.0) -> bool:
	for i in roundi(max_seconds * SimClock.TICK_RATE):
		if cond.call():
			return true
		w.step()
	return cond.call()


func _line(from: Vector2i, to: Vector2i) -> void:
	var step := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
	var t := from
	while true:
		w.buildings.place(data.building(&"rail"), t, Facing.NORTH)
		if t == to:
			break
		t += step


func test_saltmere_is_across_the_sea_from_kingsport():
	var salt := w.towns.town(&"saltmere")
	var king := w.towns.town(&"kingsport")
	assert_true(salt.is_overseas())
	assert_false(king.is_overseas())
	assert_eq(salt.port, king)
	assert_eq(w.towns.overseas_from(king), [salt] as Array[TownDef])
	assert_eq(w.towns.routes_of(salt), [] as Array[StringName], "no depot or yard of its own")
	var c := w.contracts.contract(&"saltmere_biscuits")
	assert_eq(c.route, &"sea")
	assert_string_contains(c.route_text(), "Kingsport's quay to Saltmere")


func test_kingsport_gets_a_quay_once_the_sea_contract_opens():
	var king := w.towns.town(&"kingsport")
	for id: StringName in [&"first_harvest", &"corn_meal", &"first_starch", &"feed_and_oil"]:
		_finish(id)
	w.towns.ensure()
	assert_not_null(w.towns.yard_of(king))
	assert_null(w.towns.quay_of(king), "no quay before the sea contract opens")
	assert_null(w.shipping.ship(&"kingsport"))
	watch_signals(w.towns)
	_finish(&"kingsport_feed")
	w.towns.ensure()
	var quay := w.towns.quay_of(king)
	assert_not_null(quay)
	assert_signal_emit_count(w.towns, "quay_opened", 1)
	assert_eq(w.towns.town_of(quay), king)
	assert_lt(Vector2(quay.origin - w.towns.yard_of(king).origin).length(), 30.0, "beside the goods yard")
	assert_null(w.towns.anchor_of(w.towns.town(&"saltmere")), "Saltmere has nothing on the map")
	assert_null(w.deconstruct(quay.origin, w.pockets), "the player can't remove it")
	assert_not_null(w.shipping.ship(&"kingsport"))
	w.towns.ensure()
	assert_signal_emit_count(w.towns, "quay_opened", 1, "placed once")


func test_sea_contracts_refuse_other_routes():
	var c := _open_saltmere()
	w.contracts.set_active(c)
	w.pockets.insert(data.item(&"flour"), 50)
	assert_eq(w.contracts.deliver_from(w.pockets), 0, "no hand deliveries")
	assert_eq(w.contracts.deliver(data.item(&"flour"), 10, &"train", &"kingsport"), 0, "the train buyer doesn't take it")
	assert_eq(w.shipping.contract_for(&"kingsport"), c)
	assert_null(w.shipping.contract_for(&"ashford"))


func test_the_ship_takes_only_what_the_contract_still_needs():
	var c := _open_saltmere()
	var flour := data.item(&"flour")
	var wheat := data.item(&"wheat")
	assert_eq(w.shipping.wanted(&"kingsport", wheat), 0)
	assert_eq(w.shipping.wanted(&"kingsport", flour), mini(300, ShippingSystem.CAPACITY))
	assert_eq(w.shipping.load(&"kingsport", flour, 100), 100)
	w.contracts.deliver(flour, 120, &"sea", &"saltmere")
	assert_eq(w.contracts.still_needed(flour, c), 180)
	assert_eq(w.shipping.wanted(&"kingsport", flour), 80, "needs 180, 100 already aboard")
	assert_eq(w.shipping.load(&"kingsport", flour, 500), 80)


func test_the_hold_has_a_limit():
	_open_saltmere()
	assert_eq(w.shipping.load(&"kingsport", data.item(&"flour"), 300), ShippingSystem.CAPACITY)
	assert_eq(w.shipping.wanted(&"kingsport", data.item(&"starch")), 0, "full")


func test_the_ship_sails_delivers_and_comes_back():
	var c := _open_saltmere()
	var s := w.shipping.ship(&"kingsport")
	var flour := data.item(&"flour")
	watch_signals(w.shipping)
	w.shipping.load(&"kingsport", flour, 40)
	assert_string_contains(w.shipping.status(&"kingsport"), "Loading")
	w.step()
	assert_eq(s.state, ShippingSystem.State.DOCKED, "waits for more cargo")
	assert_true(_until(func() -> bool: return s.state == ShippingSystem.State.OUTBOUND, ShippingSystem.DOCK_SECONDS + 1.0), "sails after the dock time")
	assert_signal_emit_count(w.shipping, "sailed", 1)
	assert_string_contains(w.shipping.status(&"kingsport"), "Saltmere")
	# Cargo brought while it's away waits on the quay.
	assert_eq(w.shipping.load(&"kingsport", flour, 30), 30)
	assert_eq(s.on_quay(), 30)
	assert_eq(w.contracts.delivered_to(c).get(&"flour", 0), 0, "nothing until it arrives")
	var voyage: float = (c.town as TownDef).voyage_seconds
	assert_true(_until(func() -> bool: return s.state == ShippingSystem.State.RETURNING, voyage + 1.0), "arrived")
	assert_eq(w.contracts.delivered_to(c).get(&"flour", 0), 40)
	assert_signal_emitted_with_parameters(w.shipping, "arrived", [c.town, 40])
	assert_eq(s.aboard(), 0)
	assert_true(_until(func() -> bool: return s.state == ShippingSystem.State.DOCKED, voyage + 1.0), "came back")
	assert_eq(s.aboard(), 30, "the waiting cargo went aboard")
	assert_eq(s.on_quay(), 0)


func test_a_full_hold_sails_at_once_and_a_last_load_does_too():
	var c := _open_saltmere()
	var s := w.shipping.ship(&"kingsport")
	w.shipping.load(&"kingsport", data.item(&"flour"), ShippingSystem.CAPACITY)
	w.step()
	assert_eq(s.state, ShippingSystem.State.OUTBOUND, "full: no waiting")
	# Next trip: the contract needs just a little more of each.
	var w2 := World.new(data, 42)
	w = w2
	w.research.unlock_everything()
	c = _open_saltmere()
	w.contracts.deliver(data.item(&"flour"), 290, &"sea", &"saltmere")
	w.contracts.deliver(data.item(&"starch"), 145, &"sea", &"saltmere")
	s = w.shipping.ship(&"kingsport")
	w.shipping.load(&"kingsport", data.item(&"flour"), 10)
	w.step()
	assert_eq(s.state, ShippingSystem.State.DOCKED, "still needs starch")
	w.shipping.load(&"kingsport", data.item(&"starch"), 5)
	w.step()
	assert_eq(s.state, ShippingSystem.State.OUTBOUND, "carries all that's left: sails now")
	var money := w.economy.money
	assert_true(_until(func() -> bool: return w.contracts.finished.has(c.id), 60.0), "finished by ship")
	assert_eq(w.economy.money, money + c.reward_money)


func test_trains_at_kingsport_yard_hand_the_ship_its_cargo():
	var c := _open_saltmere()
	# A home loop with a stand-in Kingsport yard (the real one is far away).
	_line(Vector2i(0, 0), Vector2i(20, 0))
	_line(Vector2i(20, 1), Vector2i(20, 8))
	_line(Vector2i(19, 8), Vector2i(0, 8))
	_line(Vector2i(0, 7), Vector2i(0, 1))
	var yard := w.buildings.place(data.building(&"goods_yard"), Vector2i(5, -2), Facing.NORTH)
	w.buildings.set_setting(yard, &"kingsport")
	var home := w.buildings.place(data.building(&"train_station"), Vector2i(15, 9), Facing.NORTH)
	var t := w.place_car(data.building(&"locomotive"), Vector2i(10, 8), Facing.WEST)
	w.place_car(data.building(&"cargo_wagon"), Vector2i(13, 8), Facing.WEST)
	var wagon: Inventory = null
	for car in t.cars:
		if car.cargo:
			wagon = car.cargo.inventory
	wagon.insert(data.item(&"flour"), 60)
	wagon.insert(data.item(&"starch"), 20)
	wagon.insert(data.item(&"wheat"), 10)
	w.trains.add_stop(t, yard)
	w.trains.add_stop(t, home, TrainSystem.Wait.TIME).seconds = 60
	w.trains.set_running(t, true)
	assert_null(w.trains.buyer_at(yard), "Kingsport's own train contract is done")
	assert_true(_until(func() -> bool: return t.current == 1, 90.0), "unloaded for the ship and moved on")
	var s := w.shipping.ship(&"kingsport")
	assert_eq(s.hold.get(&"flour", 0) + s.waiting.get(&"flour", 0), 60)
	assert_eq(s.hold.get(&"starch", 0) + s.waiting.get(&"starch", 0), 20)
	assert_eq(wagon.count(data.item(&"wheat")), 10, "the ship doesn't want wheat")
	assert_eq(w.contracts.delivered_to(c).get(&"flour", 0), 0, "not delivered until the ship arrives")


func test_ships_survive_a_save():
	var c := _open_saltmere()
	var s := w.shipping.ship(&"kingsport")
	w.shipping.load(&"kingsport", data.item(&"flour"), ShippingSystem.CAPACITY)
	w.step()
	w.shipping.load(&"kingsport", data.item(&"starch"), 12)
	for i in 30:
		w.step()
	var quay_at := w.towns.quay_of(w.towns.town(&"kingsport")).origin
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	var quay := w2.towns.quay_of(w2.towns.town(&"kingsport"))
	assert_not_null(quay)
	assert_eq(quay.origin, quay_at)
	var quays := 0
	for b: PlacedBuilding in w2.buildings.buildings.values():
		if b.def.quay:
			quays += 1
	assert_eq(quays, 1, "not placed twice")
	var s2 := w2.shipping.ship(&"kingsport")
	assert_eq(s2.state, ShippingSystem.State.OUTBOUND)
	assert_eq(s2.ticks, s.ticks)
	assert_eq(s2.voyage_ticks, s.voyage_ticks)
	assert_eq(s2.bound_for, &"saltmere")
	assert_eq(s2.aboard(), ShippingSystem.CAPACITY)
	assert_eq(s2.waiting.get(&"starch", 0), 12)
	w = w2
	assert_true(_until(func() -> bool: return w.contracts.delivered_to(c).get(&"flour", 0) == ShippingSystem.CAPACITY, 60.0), "delivers after loading")


func test_old_saves_load_without_ships():
	_open_saltmere()
	var d := SaveGame.to_dict(w)
	d.erase("ships")
	d["format"] = 26
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(d)))
	assert_true(report.ok, report.error)
	var s := w2.shipping.ship(&"kingsport")
	assert_not_null(s, "the quay is placed on load")
	assert_eq(s.state, ShippingSystem.State.DOCKED)
	assert_eq(s.aboard(), 0)
