extends GutTest
## Air contracts: Highmoor's airfield, airstrips and planes.

var data: GameData
var w: World
## The small plane airstrips build.
var bi: AircraftDef


func before_all() -> void:
	data = GameData.load_default()
	bi = data.building(&"airstrip").aircraft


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


## Finishes the contracts before Highmoor's and returns its air contract.
func _open_highmoor() -> ContractDef:
	for id: StringName in [&"first_harvest", &"corn_meal", &"first_starch", &"feed_and_oil", &"kingsport_feed", &"saltmere_biscuits"]:
		_finish(id)
	w.towns.ensure()
	return w.contracts.contract(&"highmoor_bread")


func _until(cond: Callable, max_seconds: float = 60.0) -> bool:
	for i in roundi(max_seconds * SimClock.TICK_RATE):
		if cond.call():
			return true
		w.step()
	return cond.call()


## Builds an airstrip on free land near the farm.
func _airstrip() -> PlacedBuilding:
	var def := data.building(&"airstrip")
	for r in range(6, 60):
		for at: Vector2i in [Vector2i(r, 4), Vector2i(-r, -4), Vector2i(4, r), Vector2i(-4, -r)]:
			if w.can_place(def, at, Facing.NORTH):
				var b := w.place(def, at, Facing.NORTH)
				assert_not_null(b, "built the airstrip")
				return b
	fail_test("no room for an airstrip")
	return null


func _feed(strip: PlacedBuilding, id: StringName, n: int) -> int:
	var item := data.item(id)
	var put := 0
	for i in n:
		if not Storage.put(strip, item):
			break
		put += 1
	return put


## A plane ready on its strip.
func _rolled_out(strip: PlacedBuilding) -> AirSystem.Aircraft:
	var p := w.air.plane_of(strip)
	for a in p.def.build_cost:
		p.parts[a.item.id] = a.amount
	p.state = AirSystem.State.PARKED
	w.step()
	return p


# --- Highmoor and its airfield ---

func test_highmoor_gets_an_airfield_inland_far_out():
	var town := w.towns.town(&"highmoor")
	assert_eq(w.towns.routes_of(town), [&"air"] as Array[StringName])
	assert_null(w.towns.airfield_of(town), "not before its contract opens")
	var c := _open_highmoor()
	assert_eq(c.route, &"air")
	assert_string_contains(c.route_text(), "Highmoor's airfield")
	var field := w.towns.airfield_of(town)
	assert_not_null(field, "placed when the contract opens")
	assert_eq(w.towns.anchor_of(town), field)
	assert_eq(w.towns.terminal_word(town), "airfield")
	var d := Vector2(field.origin).length()
	assert_between(d, town.distance - 40.0, town.distance + 40.0, "about %d tiles out" % town.distance)
	assert_lt(Vector2(field.origin).normalized().dot(w.terrain.sea_direction()), 0.5, "not out toward the sea")
	for t in field.tiles():
		assert_true(w.terrain.can_build(t), "on dry land")
	assert_null(w.deconstruct(field.origin, w.pockets), "the player can't remove it")


func test_airfield_is_found_on_old_land_without_a_sea():
	var old := World.new(data, 42)
	old.terrain.reseed(42, 1)
	old.research.unlock_everything()
	w = old
	_open_highmoor()
	assert_not_null(w.towns.airfield_of(w.towns.town(&"highmoor")), "planes don't need a sea")


func test_airfields_appear_for_many_seeds():
	var def := data.building(&"airfield")
	var town := TownDef.new()
	town.id = &"test_hills"
	town.distance = 420
	for s in [1, 7, 42, 99, 1234]:
		var ws := World.new(data, s)
		assert_not_null(ws.towns.find_inland_site(town, def), "seed %d has a site" % s)


func test_air_contracts_take_only_what_planes_bring():
	var c := _open_highmoor()
	w.contracts.set_active(c)
	w.pockets.insert(data.item(&"bread"), 50)
	assert_eq(w.contracts.deliver_from(w.pockets), 0, "no hand deliveries")
	assert_eq(w.contracts.deliver(data.item(&"bread"), 10, &"sea", &"highmoor"), 0)
	assert_eq(w.contracts.deliver(data.item(&"bread"), 10, &"air", &"highmoor"), 10)


# --- Airstrips and planes ---

func test_flight_research_unlocks_the_airstrip_after_saltmere():
	var fresh := World.new(data, 42)
	var flight := data.research.filter(func(r: ResearchDef) -> bool: return r.id == &"flight")
	assert_eq(flight.size(), 1)
	var r: ResearchDef = flight[0]
	assert_true(r.unlocks_buildings.has(data.building(&"airstrip")))
	assert_eq(r.needs_contract, data.contracts.filter(func(c: ContractDef) -> bool: return c.id == &"saltmere_biscuits")[0])
	assert_false(fresh.research.is_building_unlocked(data.building(&"airstrip")), "locked at the start")
	assert_false(data.building(&"airfield").player_built, "airfields aren't built by the player")


func test_an_airstrip_builds_its_plane_from_planks_and_fiber():
	_open_highmoor()
	var strip := _airstrip()
	var p := w.air.plane_of(strip)
	w.step()
	assert_eq(p.state, AirSystem.State.BUILDING)
	assert_eq(strip.wanted, {&"plank": 40, &"fiber": 20} as Dictionary[StringName, int])
	assert_false(Storage.accepts(strip, data.item(&"bread")), "nothing else while building")
	assert_string_contains(w.air.status(strip), "needs")
	assert_eq(_feed(strip, &"plank", 100), 40, "takes just enough planks")
	w.step()
	assert_eq(strip.wanted, {&"fiber": 20} as Dictionary[StringName, int], "then only fiber")
	assert_eq(p.state, AirSystem.State.BUILDING)
	assert_eq(_feed(strip, &"fiber", 30), 20)
	watch_signals(w.air)
	assert_true(_until(func() -> bool: return p.state == AirSystem.State.PARKED, bi.build_seconds + 1.0), "rolled out")
	assert_signal_emit_count(w.air, "rolled_out", 1)
	assert_eq(strip.inventory.total(), 0, "the parts went into the plane")
	assert_true(Storage.accepts(strip, data.item(&"bread")), "now it takes the contract's goods")
	assert_true(Storage.accepts(strip, data.item(&"gluten")))
	assert_false(Storage.accepts(strip, data.item(&"wheat")))


func test_a_plane_loads_flies_straight_delivers_and_comes_home():
	var c := _open_highmoor()
	var strip := _airstrip()
	var p := _rolled_out(strip)
	assert_string_contains(w.air.status(strip), "waiting for cargo")
	assert_eq(_feed(strip, &"bread", 30), 30)
	w.step()
	assert_eq(p.hold.get(&"bread", 0), 30, "loaded aboard")
	assert_eq(strip.wanted.get(&"bread", 0), mini(120 - 30, bi.capacity), "asks only for what isn't aboard, a load at a time")
	watch_signals(w.air)
	assert_true(_until(func() -> bool: return p.state == AirSystem.State.OUTBOUND, bi.wait_seconds + 1.0), "took off after the wait")
	assert_signal_emit_count(w.air, "took_off", 1)
	assert_string_contains(w.air.status(strip), "Highmoor")
	var field := w.air.airfield_for(c)
	assert_eq(p.from, AirSystem.stand_pos(strip, 0), "from its stand")
	assert_eq(p.to, AirSystem.centre_of(field))
	assert_eq(p.altitude(), 0.0, "still on the ground")
	for i in 120:
		w.step()
	assert_almost_eq(p.altitude(), 1.0, 0.001, "cruising after a while")
	var at: Vector2 = p.position()
	var line := (p.to - p.from).normalized()
	assert_almost_eq((at - p.from).normalized().dot(line), 1.0, 0.001, "flies in a straight line")
	assert_eq(w.contracts.delivered_to(c).get(&"bread", 0), 0, "nothing until it lands")
	var trip := p.distance() / bi.speed + 1.0
	assert_true(_until(func() -> bool: return p.state == AirSystem.State.RETURNING, trip), "landed")
	assert_eq(w.contracts.delivered_to(c).get(&"bread", 0), 30)
	assert_signal_emitted_with_parameters(w.air, "landed", [c.town, 30])
	assert_true(_until(func() -> bool: return p.state == AirSystem.State.PARKED, trip), "came home")
	assert_null(p.position())


func test_planes_are_much_faster_than_ships():
	assert_gt(bi.speed, ShippingSystem.SPEED * 2.0)
	assert_lt(bi.capacity, ShippingSystem.CAPACITY, "but carry less")
	var cargo: AircraftDef = data.building(&"airport").aircraft
	assert_gt(cargo.capacity, bi.capacity * 3, "cargo planes carry far more")
	assert_gt(cargo.speed, ShippingSystem.SPEED * 2.0, "and still beat ships")


func test_a_full_plane_or_the_last_load_takes_off_at_once_and_finishes_the_contract():
	var c := _open_highmoor()
	var strip := _airstrip()
	var p := _rolled_out(strip)
	w.contracts.deliver(data.item(&"bread"), 110, &"air", &"highmoor")
	w.contracts.deliver(data.item(&"gluten"), 55, &"air", &"highmoor")
	w.step()
	assert_eq(_feed(strip, &"bread", 50), 10, "takes only what's still needed")
	w.step()
	assert_eq(p.state, AirSystem.State.PARKED, "still needs gluten")
	_feed(strip, &"gluten", 5)
	w.step()
	w.step()
	assert_eq(p.state, AirSystem.State.OUTBOUND, "carries all that's left: takes off now")
	var money := w.economy.money
	assert_true(_until(func() -> bool: return w.contracts.finished.has(c.id), p.distance() / bi.speed + 2.0), "finished by air")
	assert_eq(w.economy.money, money + c.reward_money)


func test_a_full_load_takes_off_without_waiting():
	_open_highmoor()
	var strip := _airstrip()
	var p := _rolled_out(strip)
	_feed(strip, &"bread", bi.capacity)
	w.step()
	w.step()
	assert_eq(p.aboard(), bi.capacity)
	assert_eq(p.state, AirSystem.State.OUTBOUND, "full: off it goes")


func test_two_airstrips_share_the_work():
	_open_highmoor()
	var a := _airstrip()
	var b := _airstrip()
	_rolled_out(a)
	_rolled_out(b)
	_feed(a, &"bread", 50)
	w.step()
	assert_eq(b.wanted.get(&"bread", 0), mini(120 - 50, bi.capacity), "the second asks only for what the first doesn't carry")
	_feed(b, &"bread", 100)
	w.step()
	assert_eq(w.air.in_planes(data.item(&"bread")), 50 + bi.capacity, "a load each, never more than the contract needs")
	assert_eq(w.air.fleet().size(), 2)


func test_a_plane_with_nowhere_to_go_stays_home_and_says_why():
	_open_highmoor()
	var strip := _airstrip()
	var p := _rolled_out(strip)
	_feed(strip, &"bread", 20)
	w.step()
	_finish(&"highmoor_bread")
	_finish(&"stonecross_airlift")
	_finish(&"highmoor_cold_chain")
	_finish(&"stonecross_lab_supplies")
	assert_null(w.air.contract())
	assert_true(_until(func() -> bool: return w.air.status(strip).begins_with("Nowhere"), bi.wait_seconds + 1.0))
	assert_eq(p.state, AirSystem.State.PARKED)
	assert_eq(p.aboard(), 20, "keeps its cargo")


func test_cargo_the_next_order_doesnt_want_goes_back_in_the_store():
	_open_highmoor()
	var strip := _airstrip()
	var p := _rolled_out(strip)
	_feed(strip, &"bread", 20)
	w.step()
	assert_eq(p.hold.get(&"bread", 0), 20)
	_finish(&"highmoor_bread")  # Stonecross's airlift opens: it wants no bread.
	w.step()
	assert_eq(p.aboard(), 0, "the bread comes off")
	assert_eq(strip.inventory.count(data.item(&"bread")), 20, "into the airstrip's store")
	assert_eq(w.air.contract().id, &"stonecross_airlift")


func test_removing_an_airstrip_takes_its_plane():
	_open_highmoor()
	var strip := _airstrip()
	_rolled_out(strip)
	assert_eq(w.air.fleet().size(), 1)
	w.deconstruct(strip.origin, w.pockets)
	w.step()
	assert_eq(w.air.fleet().size(), 0)


# --- Saves ---

func test_planes_survive_a_save():
	var c := _open_highmoor()
	var strip := _airstrip()
	var p := _rolled_out(strip)
	_feed(strip, &"bread", 40)
	_feed(strip, &"gluten", 20)
	assert_true(_until(func() -> bool: return p.state == AirSystem.State.OUTBOUND, 2.0), "full: takes off")
	for i in 90:
		w.step()
	var d := SaveGame.to_dict(w)
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(d)))
	assert_true(report.ok, report.error)
	var p2 := w2.air.plane_of(w2.buildings.building_at(strip.origin))
	assert_eq(p2.state, AirSystem.State.OUTBOUND)
	assert_almost_eq(p2.along, p.along, 0.01)
	assert_almost_eq(p2.to.x, p.to.x, 0.01)
	assert_eq(p2.hold, p.hold)
	assert_eq(p2.bound_for, &"highmoor")
	var fields := 0
	for b: PlacedBuilding in w2.buildings.buildings.values():
		if b.def.airfield and b.setting == &"highmoor":
			fields += 1
	assert_eq(fields, 1, "not placed twice")
	w = w2
	assert_true(_until(func() -> bool: return w.contracts.delivered_to(c).get(&"bread", 0) == 40, 60.0), "lands and delivers")


func test_a_half_built_plane_survives_a_save():
	_open_highmoor()
	var strip := _airstrip()
	w.step()
	_feed(strip, &"plank", 25)
	w.step()
	var w2 := World.new(data, 1)
	assert_true(SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w)))).ok)
	var p2 := w2.air.plane_of(w2.buildings.building_at(strip.origin))
	assert_eq(p2.state, AirSystem.State.BUILDING)
	assert_eq(p2.parts.get(&"plank", 0), 25)


func test_format_28_saves_load_with_no_planes():
	var d := SaveGame.to_dict(w)
	d.erase("planes")
	d["format"] = 28
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(d)))
	assert_true(report.ok, report.error)
	assert_eq(w2.air.fleet().size(), 0)


# --- Several planes, airports and cargo planes ---

## Finishes Highmoor's order too and returns Stonecross's airlift.
func _open_stonecross() -> ContractDef:
	_open_highmoor()
	_finish(&"highmoor_bread")
	w.towns.ensure()
	return w.contracts.contract(&"stonecross_airlift")


## Builds an airport on free land near the farm.
func _airport() -> PlacedBuilding:
	var def := data.building(&"airport")
	for r in range(8, 80, 2):
		for at: Vector2i in [Vector2i(r, 6), Vector2i(-r - 12, -6), Vector2i(6, r), Vector2i(-6, -r - 5)]:
			if w.can_place(def, at, Facing.NORTH):
				return w.place(def, at, Facing.NORTH)
	fail_test("no room for an airport")
	return null


## Rolls out every stand's plane at `base` at once.
func _fill_stands(base: PlacedBuilding) -> Array[AirSystem.Aircraft]:
	for i in base.def.stands.size():
		var p := w.air.building_at(base)
		for a in p.def.build_cost:
			p.parts[a.item.id] = a.amount
		p.state = AirSystem.State.PARKED
	w.step()
	return w.air.planes_of(base)


func test_the_airport_comes_after_highmoor_and_builds_cargo_planes():
	var r: ResearchDef = data.research_def(&"airports")
	assert_not_null(r)
	assert_true(r.unlocks_buildings.has(data.building(&"airport")))
	assert_eq(r.needs_contract, w.contracts.contract(&"highmoor_bread"))
	assert_true(r.prerequisites.has(data.research_def(&"flight")))
	var def := data.building(&"airport")
	assert_eq(def.stands.size(), 3, "three stands")
	assert_eq((def.aircraft as AircraftDef).id, &"cargo_plane")
	assert_eq(data.problems(), PackedStringArray())


func test_an_airport_builds_a_plane_for_each_stand_one_at_a_time():
	_open_stonecross()
	var port := _airport()
	var cargo: AircraftDef = port.def.aircraft
	w.step()
	assert_eq(w.air.planes_of(port).size(), 1, "one plane on the slipway at a time")
	assert_eq(port.wanted, {&"plank": 100, &"fiber": 50, &"brick": 40} as Dictionary[StringName, int])
	watch_signals(w.air)
	for k in 3:
		_feed(port, &"plank", cargo.parts_of(&"plank"))
		_feed(port, &"fiber", cargo.parts_of(&"fiber"))
		_feed(port, &"brick", cargo.parts_of(&"brick"))
		assert_true(_until(func() -> bool: return w.air.built_count() == k + 1, cargo.build_seconds + 1.0), "plane %d rolled out" % (k + 1))
	assert_signal_emit_count(w.air, "rolled_out", 3)
	var planes := w.air.planes_of(port)
	assert_eq(planes.size(), 3)
	assert_null(w.air.building_at(port), "every stand taken: no more building")
	var stands := {}
	for p in planes:
		stands[p.stand] = true
		assert_eq(p.def, cargo)
	assert_eq(stands.size(), 3, "one plane per stand")
	assert_false(port.wanted.has(&"brick"), "no more parts wanted")
	assert_eq(port.wanted.get(&"starch", 0), 400, "takes the order, up to what its planes hold")


func test_a_base_asks_for_cargo_and_the_next_plane_together():
	_open_stonecross()
	var port := _airport()
	var first := w.air.building_at(port)
	for a in first.def.build_cost:
		first.parts[a.item.id] = a.amount
	first.state = AirSystem.State.PARKED
	w.step()
	assert_not_null(w.air.building_at(port), "starts the second plane")
	assert_eq(port.wanted.get(&"brick", 0), 40, "parts for the next plane")
	assert_eq(port.wanted.get(&"starch", 0), 200, "and a planeload for the first")


func test_planes_at_one_base_load_in_turn_and_fly_on_their_own():
	var c := _open_stonecross()
	var port := _airport()
	var planes := _fill_stands(port)
	assert_eq(_feed(port, &"starch", 260), 260)
	w.step()
	w.step()
	var a := planes[0]
	var b := planes[1]
	assert_eq(a.aboard(), 200, "the first fills up")
	assert_eq(a.state, AirSystem.State.OUTBOUND, "full: takes off at once")
	assert_eq(b.aboard(), 60, "the next takes the rest")
	assert_eq(b.state, AirSystem.State.PARKED, "and waits for more")
	assert_eq(planes[2].aboard(), 0)
	assert_eq(a.from, AirSystem.stand_pos(port, a.stand), "flies from its own stand")
	assert_true(_until(func() -> bool: return b.state == AirSystem.State.OUTBOUND, b.def.wait_seconds + 1.0), "the second goes when its wait is up")
	var trip := a.distance() / a.def.speed + 2.0
	assert_true(_until(func() -> bool: return w.contracts.delivered_to(c).get(&"starch", 0) == 260, trip), "both deliver")
	assert_true(_until(func() -> bool: return a.state == AirSystem.State.PARKED and b.state == AirSystem.State.PARKED, trip), "both come home")
	assert_eq(a.stand, 0)
	assert_eq(b.stand, 1)


func test_stonecross_is_far_inland_and_finishes_by_cargo_plane():
	var c := _open_stonecross()
	var town := w.towns.town(&"stonecross")
	var field := w.towns.airfield_of(town)
	assert_not_null(field)
	assert_gt(Vector2(field.origin).length(), 600.0)
	var port := _airport()
	_fill_stands(port)
	_feed(port, &"starch", 400)
	_feed(port, &"gluten_feed", 400)
	var money := w.economy.money
	assert_true(_until(func() -> bool: return w.contracts.finished.has(c.id), 240.0), "flown in by the airport's planes")
	assert_eq(w.economy.money, money + c.reward_money)


func test_several_planes_survive_a_save():
	_open_stonecross()
	var port := _airport()
	var planes := _fill_stands(port)
	_feed(port, &"starch", 230)
	w.step()
	w.step()
	planes[2].state = AirSystem.State.BUILDING  # pretend the last is half built
	planes[2].parts = {&"plank": 30}
	var d := SaveGame.to_dict(w)
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(d)))
	assert_true(report.ok, report.error)
	var again := w2.air.planes_of(w2.buildings.building_at(port.origin))
	assert_eq(again.size(), 3)
	for i in 3:
		assert_eq(again[i].stand, planes[i].stand)
		assert_eq(again[i].state, planes[i].state)
		assert_eq(again[i].hold, planes[i].hold)
		assert_eq(again[i].def.id, &"cargo_plane")
	assert_eq(again[2].parts.get(&"plank", 0), 30)


func test_format_29_planes_become_biplanes_on_their_only_stand():
	_open_highmoor()
	var strip := _airstrip()
	var p := _rolled_out(strip)
	_feed(strip, &"bread", 10)
	w.step()
	var d := SaveGame.to_dict(w)
	d["format"] = 29
	for e: Dictionary in d["planes"]:
		e.erase("craft")
		e.erase("stand")
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(d)))
	assert_true(report.ok, report.error)
	var p2 := w2.air.plane_of(w2.buildings.building_at(strip.origin))
	assert_eq(p2.def.id, &"biplane")
	assert_eq(p2.stand, 0)
	assert_eq(p2.hold, p.hold)


# --- Where each base's planes fly ---

func test_highmoor_and_stonecross_open_together_after_saltmere():
	_open_highmoor()
	assert_true(w.contracts.is_open(w.contracts.contract(&"stonecross_airlift")), "both air orders open")
	assert_not_null(w.towns.airfield_of(w.towns.town(&"stonecross")))
	assert_eq(w.air.air_towns().map(func(t: TownDef) -> StringName: return t.id), [&"highmoor", &"stonecross"])


func test_a_base_set_to_a_town_serves_only_that_towns_order():
	_open_highmoor()
	var a := _airstrip()
	var b := _airstrip()
	w.air.set_destination(b, w.towns.town(&"stonecross"))
	assert_eq(w.air.destination_of(b).id, &"stonecross")
	assert_null(w.air.destination_of(a), "the other still flies to any order")
	var pa := _rolled_out(a)
	var pb := _rolled_out(b)
	assert_eq(w.air.contract_for(a).id, &"highmoor_bread")
	assert_eq(w.air.contract_for(b).id, &"stonecross_airlift")
	assert_true(b.wanted.has(&"starch"))
	assert_false(b.wanted.has(&"bread"), "Stonecross doesn't buy bread")
	assert_true(a.wanted.has(&"bread"))
	_feed(b, &"starch", bi.capacity)
	_feed(a, &"bread", bi.capacity)
	w.step()
	w.step()
	assert_eq(pb.state, AirSystem.State.OUTBOUND)
	assert_eq(pb.bound_for, &"stonecross")
	assert_eq(pa.bound_for, &"highmoor")
	assert_eq(pb.to, AirSystem.centre_of(w.towns.airfield_of(w.towns.town(&"stonecross"))))


func test_planes_for_one_order_dont_count_against_another():
	_open_highmoor()
	var a := _airstrip()
	var b := _airstrip()
	w.air.set_destination(a, w.towns.town(&"stonecross"))
	w.air.set_destination(b, w.towns.town(&"stonecross"))
	_rolled_out(a)
	_rolled_out(b)
	_feed(a, &"starch", 50)
	w.step()
	assert_eq(b.wanted.get(&"starch", 0), bi.capacity, "plenty still needed: a full load")
	var c := w.contracts.contract(&"stonecross_airlift")
	assert_eq(w.air.in_planes(data.item(&"starch"), c), 50)
	assert_eq(w.air.in_planes(data.item(&"starch"), w.contracts.contract(&"highmoor_bread")), 0)


func test_a_base_sent_to_a_town_with_no_open_order_waits_and_says_so():
	_open_highmoor()
	var strip := _airstrip()
	var p := _rolled_out(strip)
	_feed(strip, &"bread", 20)
	w.step()
	w.air.set_destination(strip, w.towns.town(&"highmoor"))
	_finish(&"highmoor_bread")
	w.step()
	assert_null(w.air.contract_for(strip))
	assert_eq(strip.wanted, {} as Dictionary[StringName, int], "asks for nothing")
	assert_true(_until(func() -> bool: return w.air.status(strip).contains("Highmoor has no open air order"), bi.wait_seconds + 1.0))
	assert_eq(p.state, AirSystem.State.PARKED)


func test_destinations_survive_a_save():
	_open_highmoor()
	var strip := _airstrip()
	w.air.set_destination(strip, w.towns.town(&"stonecross"))
	var w2 := World.new(data, 1)
	assert_true(SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w)))).ok)
	assert_eq(w2.air.destination_of(w2.buildings.building_at(strip.origin)).id, &"stonecross")
