extends GutTest
## Air freight arithmetic (AirFreight) and the tuning targets for planes and
## air orders.

var data: GameData
var bi: AircraftDef
var cargo: AircraftDef


func before_all() -> void:
	data = GameData.load_default()
	bi = data.building(&"airstrip").aircraft
	cargo = data.building(&"airport").aircraft


func _plane(capacity: int, speed: float) -> AircraftDef:
	var p := AircraftDef.new()
	p.capacity = capacity
	p.speed = speed
	return p


func test_flight_and_round_trip_times():
	var p := _plane(50, 10.0)
	assert_almost_eq(AirFreight.flight_seconds(p, 300.0), 30.0, 0.001)
	assert_almost_eq(AirFreight.round_trip_seconds(p, 300.0), 60.0, 0.001)
	assert_eq(AirFreight.flight_seconds(p, -5.0), 0.0, "no negative distances")
	assert_true(is_inf(AirFreight.flight_seconds(_plane(50, 0.0), 10.0)), "a plane that can't fly never arrives")


func test_items_per_minute_scales_with_planes():
	var p := _plane(50, 10.0)
	# 60 s round trip: 50 items a minute per plane.
	assert_almost_eq(AirFreight.items_per_minute(p, 300.0), 50.0, 0.001)
	assert_almost_eq(AirFreight.items_per_minute(p, 300.0, 3), 150.0, 0.001)
	assert_eq(AirFreight.items_per_minute(p, 300.0, 0), 0.0)
	assert_eq(AirFreight.items_per_minute(_plane(50, 0.0), 300.0), 0.0)


func test_flights_round_up():
	var p := _plane(60, 10.0)
	assert_eq(AirFreight.flights_for(p, 0), 0)
	assert_eq(AirFreight.flights_for(p, 1), 1)
	assert_eq(AirFreight.flights_for(p, 60), 1)
	assert_eq(AirFreight.flights_for(p, 61), 2)
	assert_eq(AirFreight.flights_for(null, 61), 0)


func test_seconds_for_counts_waves_and_a_last_one_way_flight():
	var p := _plane(100, 10.0)  # 30 s each way over 300 tiles
	assert_almost_eq(AirFreight.seconds_for(p, 100, 300.0), 30.0, 0.001, "one flight: just get there")
	assert_almost_eq(AirFreight.seconds_for(p, 250, 300.0), 2 * 60.0 + 30.0, 0.001, "three flights, one plane")
	assert_almost_eq(AirFreight.seconds_for(p, 250, 300.0, 3), 30.0, 0.001, "three planes fly together")
	assert_almost_eq(AirFreight.seconds_for(p, 400, 300.0, 3), 60.0 + 30.0, 0.001, "two waves")
	assert_eq(AirFreight.seconds_for(p, 0, 300.0), 0.0)


func test_items_in_a_contract():
	assert_eq(AirFreight.items_in(_contract(&"highmoor_bread")), 180)
	assert_eq(AirFreight.items_in(null), 0)


func test_build_value_at_market_prices():
	# 40 planks ($2) + 20 fiber ($1).
	assert_almost_eq(AirFreight.build_value(bi), 100.0, 0.001)
	assert_gt(AirFreight.build_value(cargo), AirFreight.build_value(bi))


func test_duration_text():
	assert_eq(AirFreight.duration_text(45.2), "45 s")
	assert_eq(AirFreight.duration_text(125.0), "2 min 05 s")
	assert_eq(AirFreight.duration_text(4200.0), "1 h 10 min")
	assert_eq(AirFreight.duration_text(INF), "never")


func _contract(id: StringName) -> ContractDef:
	for c in data.contracts:
		if c.id == id:
			return c
	return null


func _air_contracts() -> Array[ContractDef]:
	var out: Array[ContractDef] = []
	for c in data.contracts:
		if c.route == &"air":
			out.append(c)
	return out


# --- Tuning targets -------------------------------------------------------

func test_the_cargo_plane_is_an_upgrade_in_every_way():
	assert_gt(cargo.speed, bi.speed, "faster")
	assert_gt(cargo.capacity, bi.capacity, "carries more")


func test_planes_outrun_every_ground_and_sea_route():
	var slowest := minf(bi.speed, cargo.speed)
	assert_gt(slowest, TrainSystem.MAX_SPEED * 1.5, "well ahead of trains")
	assert_gt(slowest, ShippingSystem.SPEED * 1.5, "and ships")
	assert_gt(slowest, TruckSystem.SPEED * 1.5, "and trucks")


func test_an_airport_far_outpaces_an_airstrip():
	var d := float(_contract(&"stonecross_airlift").town.distance)
	var strip := AirFreight.items_per_minute(bi, d, data.building(&"airstrip").stands.size())
	var port := AirFreight.items_per_minute(cargo, d, data.building(&"airport").stands.size())
	assert_gt(port, strip * 5.0, "an airport is worth its research and price")


func test_highmoor_bread_is_a_short_biplane_job():
	var c := _contract(&"highmoor_bread")
	assert_lte(AirFreight.flights_for(bi, AirFreight.items_in(c)), 3)
	assert_lt(AirFreight.seconds_for(bi, AirFreight.items_in(c), float(c.town.distance)), 5.0 * 60.0, "under 5 minutes in the air with one biplane")


func test_stonecross_is_slow_by_biplane_and_quick_by_airport():
	var c := _contract(&"stonecross_airlift")
	var n := AirFreight.items_in(c)
	var d := float(c.town.distance)
	assert_gt(AirFreight.seconds_for(bi, n, d), 15.0 * 60.0, "one biplane: a long haul")
	assert_lt(AirFreight.seconds_for(cargo, n, d, 3), 3.0 * 60.0, "an airport: a couple of waves")


func test_late_air_orders_follow_both_first_air_orders():
	for id: StringName in [&"highmoor_cold_chain", &"stonecross_lab_supplies"]:
		var c := _contract(id)
		assert_not_null(c, "%s exists" % id)
		assert_eq(c.route, &"air")
		var pre: Array[StringName] = []
		for p: ContractDef in c.prerequisites:
			pre.append(p.id)
		assert_has(pre, &"highmoor_bread")
		assert_has(pre, &"stonecross_airlift")


func test_every_air_order_fits_two_airport_waves():
	var stands := data.building(&"airport").stands.size()
	for c in _air_contracts():
		assert_lte(AirFreight.flights_for(cargo, AirFreight.items_in(c)), stands * 2, c.id)


func test_late_air_orders_pay_like_late_train_orders():
	# Reward over the market value of the goods, against the late train orders.
	var train_low := INF
	for id: StringName in [&"ironbridge_food", &"ironbridge_plastics", &"brightwater_refinery"]:
		train_low = minf(train_low, _premium(_contract(id)))
	for id: StringName in [&"highmoor_cold_chain", &"stonecross_lab_supplies"]:
		var p := _premium(_contract(id))
		assert_gt(p, train_low * 0.8, "%s pays at least about what late rail orders pay" % id)
		assert_lt(p, 12.0, "%s isn't a jackpot" % id)


func _premium(c: ContractDef) -> float:
	var v := 0.0
	for a in c.requirements:
		v += a.amount * a.item.value
	return c.reward_money / maxf(v, 1.0)
