class_name AirFreight
extends RefCounted
## Air freight arithmetic: how long a plane takes there and back, how much a
## fleet moves a minute, and how many flights an air order needs. Pure
## numbers from an AircraftDef and a distance, no world state, so the
## airstrip card, the contracts map and the tests all agree.
##
## A round trip is the flight out plus the flight home at the plane's
## `speed`. Loading time is left out: it depends on how fast the base is fed,
## so these figures are for a base that always has cargo waiting.


## Seconds plane `def` takes to fly `distance` tiles one way.
static func flight_seconds(def: AircraftDef, distance: float) -> float:
	if def == null or def.speed <= 0.0:
		return INF
	return maxf(distance, 0.0) / def.speed


## Seconds plane `def` takes to fly out `distance` tiles and back.
static func round_trip_seconds(def: AircraftDef, distance: float) -> float:
	return 2.0 * flight_seconds(def, distance)


## Items `planes` planes of kind `def` deliver a minute over `distance`
## tiles, flying full and taking off as soon as they are home.
static func items_per_minute(def: AircraftDef, distance: float, planes: int = 1) -> float:
	var trip := round_trip_seconds(def, distance)
	if def == null or planes <= 0 or trip <= 0.0 or is_inf(trip):
		return 0.0
	return 60.0 * def.capacity * planes / trip


## Full flights of plane `def` it takes to carry `items` items.
static func flights_for(def: AircraftDef, items: int) -> int:
	if def == null or def.capacity <= 0 or items <= 0:
		return 0
	return ceili(float(items) / def.capacity)


## Items contract `c` asks for in all.
static func items_in(c: ContractDef) -> int:
	var n := 0
	if c:
		for a in c.requirements:
			n += a.amount
	return n


## Seconds `planes` planes of kind `def` take to fly `items` items
## `distance` tiles: the planes fly in waves, each wave one round trip
## (the last wave only needs to get there).
static func seconds_for(def: AircraftDef, items: int, distance: float, planes: int = 1) -> float:
	var flights := flights_for(def, items)
	if flights == 0 or planes <= 0:
		return 0.0
	var waves := ceili(float(flights) / planes)
	return (waves - 1) * round_trip_seconds(def, distance) + flight_seconds(def, distance)


## Market value of what it takes to build one plane `def`.
static func build_value(def: AircraftDef) -> float:
	var v := 0.0
	if def:
		for a in def.build_cost:
			if a.item:
				v += a.amount * a.item.value
	return v


## A duration in words: "45 s", "2 min 05 s", "1 h 10 min".
static func duration_text(seconds: float) -> String:
	if is_inf(seconds):
		return "never"
	var s := maxi(0, roundi(seconds))
	if s < 60:
		return "%d s" % s
	if s < 3600:
		return "%d min %02d s" % [s / 60, s % 60]
	return "%d h %d min" % [s / 3600, (s % 3600) / 60]
