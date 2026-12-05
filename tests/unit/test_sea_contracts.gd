extends GutTest
## The sea (land version 2), Saltmere's quay, shipyards and ships.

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


## Builds a shipyard on the coast some way from Saltmere's quay (a stand-in
## town picks the spot), facing the sea.
func _shipyard() -> PlacedBuilding:
	var spot := TownDef.new()
	spot.id = &"test_shore"
	spot.distance = 180
	var site: Variant = w.towns.find_shore_site(spot, data.building(&"shipyard"))
	assert_not_null(site, "found a shore for the shipyard")
	var b := w.place(data.building(&"shipyard"), site[0], site[1])
	assert_not_null(b, "built the shipyard")
	return b


func _feed(yard: PlacedBuilding, id: StringName, n: int) -> int:
	var item := data.item(id)
	var put := 0
	for i in n:
		if not Storage.put(yard, item):
			break
		put += 1
	return put


# --- The land ---

func test_new_land_has_a_sea_out_one_way_and_none_at_the_start():
	var land := w.terrain
	assert_true(land.has_sea())
	assert_eq(land.land_version, Terrain.LAND_VERSION)
	var out := land.sea_direction()
	var sea := 0
	for r in range(300, 400, 10):
		if land.is_sea(Vector2i((out * r).round())):
			sea += 1
	assert_gt(sea, 6, "open sea well out that way")
	for s in [1, 2, 3, 42, 99]:
		var l2 := Terrain.new(s)
		for y in range(-30, 31, 3):
			for x in range(-30, 31, 3):
				if x * x + y * y > 28 * 28:
					continue
				assert_false(l2.is_sea(Vector2i(x, y)), "seed %d: no sea near the start" % s)
				assert_ne(l2.ground_at(Vector2i(x, y)), Terrain.Ground.WATER, "seed %d: start ring is dry at %d,%d" % [s, x, y])


func test_neighbouring_seeds_put_the_sea_different_ways():
	var dirs: Array[Vector2] = []
	for s in range(1, 9):
		dirs.append(Terrain.new(s).sea_direction())
	var spread := 0
	for i in dirs.size() - 1:
		if dirs[i].angle_to(dirs[i + 1]) > 0.5 or dirs[i].angle_to(dirs[i + 1]) < -0.5:
			spread += 1
	assert_gt(spread, 4, "directions vary: %s" % str(dirs))


func test_streams_wind_through_the_land_and_can_be_waded():
	var land := w.terrain
	var stream: Variant = null
	var streams := 0
	for y in range(-300, 300, 2):
		for x in range(-300, 300, 2):
			var t := Vector2i(x, y)
			if land.is_stream(t):
				streams += 1
				if stream == null:
					stream = t
	assert_gt(streams, 200, "plenty of stream tiles")
	assert_eq(land.ground_at(stream), Terrain.Ground.WATER)
	assert_false(land.is_navigable(stream), "too small for ships")
	assert_false(w.blocks_walking(stream), "the farmer wades across")
	assert_false(land.can_build(stream))


func test_old_land_keeps_its_shape_and_has_no_sea():
	var old := Terrain.new(42, 1)
	assert_false(old.has_sea())
	for r in range(100, 600, 25):
		assert_false(old.is_sea(Vector2i((old.sea_direction() * r).round())))
	# Version 1 land is exactly what it was: compare with a fresh version 1 copy.
	var again := Terrain.new(42, 1)
	for t in [Vector2i(120, -40), Vector2i(-300, 210), Vector2i(500, 500)]:
		assert_eq(old.ground_at(t), again.ground_at(t))


# --- Saltmere and its quay ---

func test_saltmere_gets_a_quay_on_the_coast_facing_the_sea():
	var salt := w.towns.town(&"saltmere")
	assert_eq(w.towns.routes_of(salt), [&"sea"] as Array[StringName])
	var c := _open_saltmere()
	assert_eq(c.route, &"sea")
	assert_string_contains(c.route_text(), "Saltmere's quay")
	var quay := w.towns.quay_of(salt)
	assert_not_null(quay, "placed on the coast")
	assert_eq(w.towns.anchor_of(salt), quay)
	assert_eq(w.towns.terminal_word(salt), "quay")
	assert_true(w.terrain.is_sea(TownSystem.berth_of(quay)), "its berth is open sea")
	assert_null(w.deconstruct(quay.origin, w.pockets), "the player can't remove it")
	assert_null(w.towns.quay_of(w.towns.town(&"kingsport")), "Kingsport has no quay")


func test_sea_contracts_take_only_what_ships_bring():
	var c := _open_saltmere()
	w.contracts.set_active(c)
	w.pockets.insert(data.item(&"flour"), 50)
	assert_eq(w.contracts.deliver_from(w.pockets), 0, "no hand deliveries")
	assert_eq(w.contracts.deliver(data.item(&"flour"), 10, &"train", &"saltmere"), 0)
	assert_eq(w.contracts.deliver(data.item(&"flour"), 10, &"sea", &"saltmere"), 10)


func test_no_quay_without_a_sea():
	var old := World.new(data, 42)
	old.terrain.reseed(42, 1)
	w = old
	_open_saltmere()
	assert_null(w.towns.quay_of(w.towns.town(&"saltmere")))


# --- Shipyards and ships ---

func test_a_shipyard_must_face_water_a_ship_can_use():
	var def := data.building(&"shipyard")
	assert_false(w.can_place(def, Vector2i(2, 2), Facing.NORTH), "not in the middle of the farm")
	var b := _shipyard()
	assert_true(w.terrain.is_navigable(TownSystem.berth_of(b)))


func test_a_shipyard_builds_its_ship_from_planks():
	_open_saltmere()
	var yard := _shipyard()
	var s := w.shipping.ship_of(yard)
	w.step()
	assert_eq(s.state, ShippingSystem.State.BUILDING)
	assert_eq(yard.wanted, {&"plank": ShippingSystem.SHIP_PLANKS} as Dictionary[StringName, int])
	assert_false(Storage.accepts(yard, data.item(&"flour")), "nothing else while building")
	assert_string_contains(w.shipping.status(yard), "needs planks")
	assert_eq(_feed(yard, &"plank", 100), ShippingSystem.SHIP_PLANKS, "takes just enough planks")
	watch_signals(w.shipping)
	assert_true(_until(func() -> bool: return s.state == ShippingSystem.State.DOCKED, ShippingSystem.BUILD_SECONDS + 1.0), "launched")
	assert_signal_emit_count(w.shipping, "launched", 1)
	assert_eq(yard.inventory.count(data.item(&"plank")), 0, "the planks went into the hull")
	assert_false(Storage.accepts(yard, data.item(&"plank")))
	assert_true(Storage.accepts(yard, data.item(&"flour")), "now it takes the contract's goods")
	assert_false(Storage.accepts(yard, data.item(&"wheat")))


func _launched(yard: PlacedBuilding) -> ShippingSystem.Ship:
	var s := w.shipping.ship_of(yard)
	s.planks = ShippingSystem.SHIP_PLANKS
	s.state = ShippingSystem.State.DOCKED
	w.step()
	return s


func test_routes_stay_on_water_and_lakes_dont_reach_the_sea():
	var c := _open_saltmere()
	var yard := _shipyard()
	var quay := w.shipping.quay_for(c)
	var t0 := Time.get_ticks_msec()
	var route := w.shipping.find_route(TownSystem.berth_of(yard), TownSystem.berth_of(quay))
	gut.p("route of %d tiles found in %d ms" % [route.size(), Time.get_ticks_msec() - t0])
	assert_gt(route.size(), 1)
	assert_eq(route[0], TownSystem.berth_of(yard))
	assert_eq(route[-1], TownSystem.berth_of(quay))
	for i in route.size():
		assert_true(w.terrain.is_navigable(route[i]), "on water at %s" % route[i])
		if i > 0:
			var d := (route[i] - route[i - 1]).abs()
			assert_true(maxi(d.x, d.y) == 1, "one step at a time")
	# A lake (water not joined to the sea) has no way out.
	var lake: Variant = null
	for y in range(-200, 200, 3):
		for x in range(-200, 200, 3):
			var t := Vector2i(x, y)
			if lake == null and w.terrain.is_navigable(t) and not w.terrain.is_sea(t) and _small_water(t):
				lake = t
	assert_not_null(lake, "found a small lake")
	assert_eq(w.shipping.find_route(lake, TownSystem.berth_of(quay)), [] as Array[Vector2i])


## True if the water at `t` is a small closed body (under 400 tiles).
func _small_water(t: Vector2i) -> bool:
	var seen := {t: true}
	var todo: Array[Vector2i] = [t]
	while not todo.is_empty():
		var at: Vector2i = todo.pop_back()
		for f in 4:
			var nb := at + Facing.to_vector(f)
			if not seen.has(nb) and w.terrain.is_navigable(nb):
				seen[nb] = true
				todo.append(nb)
				if seen.size() > 400:
					return false
	return true


func test_a_ship_loads_sails_delivers_and_comes_home():
	var c := _open_saltmere()
	var yard := _shipyard()
	var s := _launched(yard)
	assert_string_contains(w.shipping.status(yard), "waiting for cargo")
	assert_eq(_feed(yard, &"flour", 40), 40)
	w.step()
	assert_eq(s.hold.get(&"flour", 0), 40, "loaded aboard")
	assert_eq(yard.wanted.get(&"flour", 0), mini(300 - 40, ShippingSystem.CAPACITY), "asks only for what isn't aboard, a hold at a time")
	watch_signals(w.shipping)
	assert_true(_until(func() -> bool: return s.state == ShippingSystem.State.OUTBOUND, ShippingSystem.DOCK_SECONDS + 1.0), "sailed after the dock time")
	assert_signal_emit_count(w.shipping, "sailed", 1)
	assert_string_contains(w.shipping.status(yard), "Saltmere")
	var start: Vector2 = s.position()
	w.step()
	assert_gt(s.along, 0.0)
	assert_eq(w.contracts.delivered_to(c).get(&"flour", 0), 0, "nothing until it arrives")
	var trip := float(s.route.size()) / ShippingSystem.SPEED + 2.0
	assert_true(_until(func() -> bool: return s.state == ShippingSystem.State.RETURNING, trip), "arrived")
	assert_eq(w.contracts.delivered_to(c).get(&"flour", 0), 40)
	assert_signal_emitted_with_parameters(w.shipping, "arrived", [c.town, 40])
	assert_true(_until(func() -> bool: return s.state == ShippingSystem.State.DOCKED, trip), "came home")
	assert_null(s.position())
	assert_ne(start, Vector2.ZERO)


func test_a_full_hold_or_the_last_load_sails_at_once_and_finishes_the_contract():
	var c := _open_saltmere()
	var yard := _shipyard()
	var s := _launched(yard)
	w.contracts.deliver(data.item(&"flour"), 290, &"sea", &"saltmere")
	w.contracts.deliver(data.item(&"starch"), 145, &"sea", &"saltmere")
	w.step()
	assert_eq(_feed(yard, &"flour", 50), 10, "takes only what's still needed")
	w.step()
	assert_eq(s.state, ShippingSystem.State.DOCKED, "still needs starch")
	_feed(yard, &"starch", 5)
	w.step()
	w.step()
	assert_eq(s.state, ShippingSystem.State.OUTBOUND, "carries all that's left: sails now")
	var money := w.economy.money
	assert_true(_until(func() -> bool: return w.contracts.finished.has(c.id), float(s.route.size()) / ShippingSystem.SPEED + 2.0), "finished by ship")
	assert_eq(w.economy.money, money + c.reward_money)


func test_a_ship_with_nowhere_to_go_stays_home_and_says_why():
	_open_saltmere()
	var yard := _shipyard()
	var s := _launched(yard)
	_feed(yard, &"flour", 20)
	w.step()
	# The contract gets done another way while the ship is loading.
	_finish(&"saltmere_biscuits")
	assert_null(w.shipping.contract())
	assert_true(_until(func() -> bool: return w.shipping.status(yard).begins_with("Nowhere"), ShippingSystem.DOCK_SECONDS + 1.0))
	assert_eq(s.state, ShippingSystem.State.DOCKED)
	assert_eq(s.aboard(), 20, "keeps its cargo")


func test_removing_a_shipyard_takes_its_ship():
	_open_saltmere()
	var yard := _shipyard()
	_launched(yard)
	assert_eq(w.shipping.fleet().size(), 1)
	w.deconstruct(yard.origin, w.pockets)
	w.step()
	assert_eq(w.shipping.fleet().size(), 0)


# --- Saves ---

func test_land_version_and_ships_survive_a_save():
	var c := _open_saltmere()
	var yard := _shipyard()
	var s := _launched(yard)
	_feed(yard, &"flour", 60)
	_feed(yard, &"starch", 30)
	assert_true(_until(func() -> bool: return s.state == ShippingSystem.State.OUTBOUND, ShippingSystem.DOCK_SECONDS + 1.0))
	for i in 60:
		w.step()
	var d := SaveGame.to_dict(w)
	assert_eq(d["land"], Terrain.LAND_VERSION)
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(d)))
	assert_true(report.ok, report.error)
	assert_eq(w2.terrain.land_version, Terrain.LAND_VERSION)
	var yard2 := w2.buildings.building_at(yard.origin)
	var s2 := w2.shipping.ship_of(yard2)
	assert_eq(s2.state, ShippingSystem.State.OUTBOUND)
	assert_almost_eq(s2.along, s.along, 0.01)
	assert_eq(s2.hold, s.hold)
	assert_eq(s2.bound_for, &"saltmere")
	var quays := 0
	for b: PlacedBuilding in w2.buildings.buildings.values():
		if b.def.quay:
			quays += 1
	assert_eq(quays, 1, "not placed twice")
	w = w2
	assert_true(_until(func() -> bool: return w.contracts.delivered_to(c).get(&"flour", 0) == 60, 120.0), "finds its way again and delivers")


func test_older_saves_keep_their_land_and_lose_the_kingsport_quay():
	var d := SaveGame.to_dict(w)
	d.erase("land")
	d["ships"] = [{"port": "kingsport", "state": 1, "ticks": 5, "voyage": 100, "to": "saltmere", "hold": {}, "waiting": {}}]
	(d["buildings"] as Array).append({"uid": 9999, "id": "quay", "x": 400, "y": 400, "facing": 0, "setting": "kingsport"})
	d["format"] = 27
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(d)))
	assert_true(report.ok, report.error)
	assert_eq(w2.terrain.land_version, 1, "the land it was made with")
	assert_false(w2.terrain.has_sea())
	assert_null(w2.buildings.building_at(Vector2i(400, 400)), "the old harbour quay is gone")
	assert_eq(w2.shipping.fleet().size(), 0)
