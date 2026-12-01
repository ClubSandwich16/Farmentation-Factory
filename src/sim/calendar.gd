class_name Calendar
extends RefCounted
## Game time of day, day number and season, all worked out from the world's
## tick count, so nothing extra needs saving.
##
## A day lasts DAY_SECONDS of game time, a season SEASON_DAYS days, and the
## year has four seasons. The game starts on day 1 of spring at START_HOUR.

const DAY_SECONDS := 240.0 ## 4 minutes of game time per day.
const SEASON_DAYS := 3
const START_HOUR := 8.0

enum Season { SPRING, SUMMER, FALL, WINTER }
const SEASON_NAMES: Array[String] = ["Spring", "Summer", "Fall", "Winter"]


## Days since the start (fractional), counting from midnight of day 1.
static func days(tick: int) -> float:
	return tick * SimClock.TICK_SECONDS / DAY_SECONDS + START_HOUR / 24.0


## Time of day from 0 (midnight) to 1 (next midnight).
static func time_of_day(tick: int) -> float:
	return fposmod(days(tick), 1.0)


## Hour of the day, 0..24.
static func hour(tick: int) -> float:
	return time_of_day(tick) * 24.0


## Day number, starting at 1.
static func day(tick: int) -> int:
	return floori(days(tick)) + 1


## The current season.
static func season(tick: int) -> Season:
	return (floori(days(tick) / SEASON_DAYS) % 4) as Season


## Day within the current season, starting at 1.
static func day_of_season(tick: int) -> int:
	return floori(fposmod(days(tick), SEASON_DAYS)) + 1


## Year number, starting at 1.
static func year(tick: int) -> int:
	return floori(days(tick) / (SEASON_DAYS * 4)) + 1


## How bright the day is, 0 (deep night) to 1 (full day). Smooth dawn and
## dusk around 6:00 and 19:00.
static func daylight(tick: int) -> float:
	var h := hour(tick)
	var dawn := smoothstep(5.0, 7.0, h)
	var dusk := 1.0 - smoothstep(18.0, 20.0, h)
	return minf(dawn, dusk)


## Short label like "Day 4 · Summer · 14:30".
static func label(tick: int) -> String:
	var h := hour(tick)
	return "Day %d · %s · %02d:%02d" % [day(tick), SEASON_NAMES[season(tick)], floori(h), floori(fposmod(h, 1.0) * 60.0)]
