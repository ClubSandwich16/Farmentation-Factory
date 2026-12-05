extends GutTest
## ProductionStats: what the farm makes and uses, per minute.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


func test_rates_are_per_minute_over_the_time_counted():
	var s := ProductionStats.new()
	assert_eq(s.per_minute(&"flour", 60), 0.0, "nothing counted yet")
	for i in 30 * SimClock.TICK_RATE:
		s.tick(w)
		if i % SimClock.TICK_RATE == 0:
			s.made(&"flour", 2)  # 2 a second
	assert_almost_eq(s.per_minute(&"flour", 60), 120.0, 5.0, "about 120 a minute after 30 s")
	assert_eq(s.per_minute(&"flour", 60, false), 0.0, "none used")


func test_old_counts_drop_out_of_the_window():
	var s := ProductionStats.new()
	s.made(&"bread", 100)
	for i in 120 * SimClock.TICK_RATE:
		s.tick(w)
	assert_eq(s.per_minute(&"bread", 60), 0.0, "gone from the last minute")
	assert_gt(s.per_minute(&"bread", 600), 0.0, "still in the last ten")
	for i in 600 * SimClock.TICK_RATE:
		s.tick(w)
	assert_eq(s.per_minute(&"bread", 600), 0.0, "gone after ten minutes")
	assert_eq(s.ids(600), [] as Array[StringName])


func test_ids_are_sorted_by_how_much_is_made():
	var s := ProductionStats.new()
	s.made(&"bran", 1)
	s.made(&"flour", 10)
	s.used(&"wheat", 20)
	s.tick(w)
	assert_eq(s.ids(60), [&"flour", &"bran", &"wheat"] as Array[StringName])


func test_machines_count_products_and_ingredients_including_fluids():
	var tank := w.buildings.place(data.building(&"tank"), Vector2i(-2, 0), Facing.NORTH)
	var net := w.fluids.network_at(tank.origin)
	net.budget = 1e9
	net.add(data.fluid(&"water"), 1000.0)
	var steep := w.buildings.place(data.building(&"steep_tank"), Vector2i(0, 0), Facing.EAST)
	w.buildings.place(data.building(&"tank"), Vector2i(3, 0), Facing.NORTH)
	w.buildings.place(data.building(&"tank"), Vector2i(0, -2), Facing.NORTH)
	steep.machine.input.insert(data.item(&"corn"), 20)
	_run(data.recipe(&"steep_corn").time * 2 + 1.0)
	var secs := 60.0
	var span := minf(secs, w.seconds())
	assert_almost_eq(w.stats.per_minute(&"corn", secs, false), 20.0 / span * 60.0, 0.5, "corn used")
	assert_almost_eq(w.stats.per_minute(&"steeped_corn_slurry", secs), 80.0 / span * 60.0, 2.0, "slurry made")
	assert_gt(w.stats.per_minute(&"water", secs, false), 0.0, "water used")
	assert_gt(w.stats.per_minute(&"steepwater", secs), 0.0, "steepwater made")


func test_harvests_and_contract_deliveries_count():
	var c := w.contracts.active()
	var a: ItemAmount = c.requirements[0]
	w.pockets.insert(a.item, a.amount)
	w.contracts.deliver_from(w.pockets)
	w.step()
	assert_gt(w.stats.per_minute(a.item.id, 60, false), 0.0, "delivered goods count as used")
	w.crops.harvested_crop.emit(data.item(&"wheat"), 5)
	assert_gt(w.stats.per_minute(&"wheat", 60), 0.0)


func test_panel_names_items_and_fluids():
	assert_eq(StatsPanel.display_name(data, &"flour"), "Flour")
	assert_eq(StatsPanel.display_name(data, &"water"), "Water (fluid)")
