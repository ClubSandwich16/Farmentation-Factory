extends GutTest
## Performance guard for belts: 10,000 items must tick fast. The budget is
## generous because CI machines are slow; the in-game HUD shows real numbers.

const BUDGET_MS_PER_TICK := 4.0


func test_ten_thousand_items_keep_moving_and_tick_fast():
	var w := World.new()
	var added := StressLayout.build(w, Vector2i(0, 0))
	assert_gte(added, 10000)
	var before := str(w.belts.all_items().slice(0, 20))
	for i in 10:
		w.step()  # Warm up (first tick rebuilds lines).
	var t0 := Time.get_ticks_usec()
	var ticks := 120
	for i in ticks:
		w.step()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / ticks
	gut.p("Belt sim: %d items, %.3f ms per tick" % [w.belts.item_count(), ms])
	assert_eq(w.belts.item_count(), added, "no items lost")
	assert_ne(str(w.belts.all_items().slice(0, 20)), before, "items moved")
	assert_lt(ms, BUDGET_MS_PER_TICK)
