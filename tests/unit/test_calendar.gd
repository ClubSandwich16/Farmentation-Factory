extends GutTest

const TICKS_PER_DAY := int(Calendar.DAY_SECONDS * SimClock.TICK_RATE)


func test_game_starts_on_a_spring_morning():
	assert_eq(Calendar.day(0), 1)
	assert_eq(Calendar.season(0), Calendar.Season.SPRING)
	assert_almost_eq(Calendar.hour(0), Calendar.START_HOUR, 0.001)
	assert_eq(Calendar.daylight(0), 1.0)
	assert_eq(Calendar.label(0), "Day 1 · Spring · 08:00")


func test_days_and_seasons_advance():
	assert_eq(Calendar.day(TICKS_PER_DAY), 2)
	var summer_tick := TICKS_PER_DAY * Calendar.SEASON_DAYS
	assert_eq(Calendar.season(summer_tick), Calendar.Season.SUMMER)
	assert_eq(Calendar.season(summer_tick * 3), Calendar.Season.WINTER)
	assert_eq(Calendar.season(summer_tick * 4), Calendar.Season.SPRING)
	assert_eq(Calendar.year(summer_tick * 4), 2)
	assert_eq(Calendar.day_of_season(summer_tick + TICKS_PER_DAY), 2)


func test_night_is_dark_and_noon_is_bright():
	# 16 hours after 08:00 is midnight.
	var midnight := int(TICKS_PER_DAY * 16.0 / 24.0)
	assert_almost_eq(Calendar.hour(midnight), 0.0, 0.01)
	assert_eq(Calendar.daylight(midnight), 0.0)
	var noon := int(TICKS_PER_DAY * 4.0 / 24.0)
	assert_eq(Calendar.daylight(noon), 1.0)
	var dusk := int(TICKS_PER_DAY * 11.0 / 24.0)  # 19:00
	assert_between(Calendar.daylight(dusk), 0.1, 0.9)


func test_crops_rest_in_winter_and_grow_faster_in_summer():
	var data := GameData.load_default()
	var wheat := data.crop(&"wheat")
	var results := {}
	for season in [Calendar.Season.SPRING, Calendar.Season.SUMMER, Calendar.Season.WINTER]:
		var w := World.new(data)
		w.tick = TICKS_PER_DAY * Calendar.SEASON_DAYS * season - int(Calendar.START_HOUR / 24.0 * TICKS_PER_DAY) + 60
		assert_eq(Calendar.season(w.tick), season)
		w.till(Vector2i(0, 0))
		w.fields.set_soil(Vector2i(0, 0), 0.5, 0.45)
		w.crops.plant(Vector2i(0, 0), wheat, w.pockets)
		for i in 1800:
			w.step()
		results[season] = w.crops.growth_at(Vector2i(0, 0))
	assert_eq(results[Calendar.Season.WINTER], 0.0)
	assert_gt(results[Calendar.Season.SUMMER], results[Calendar.Season.SPRING])


func test_summer_dries_fields_and_spring_wets_them():
	var w := World.new()
	var t := Vector2i(5, 5)
	assert_gt(w.fields.target_moisture(t, Calendar.Season.SPRING), w.terrain.natural_moisture(t))
	assert_lt(w.fields.target_moisture(t, Calendar.Season.SUMMER), w.terrain.natural_moisture(t))
