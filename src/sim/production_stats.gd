class_name ProductionStats
extends SimSystem
## Counts what the farm makes and uses, item by item and fluid by fluid, so
## throughput and bottlenecks can be read off as rates per minute.
##
## Made: machine products (items and fluids), harvests, gathering. Used:
## machine ingredients (items and fluids) and goods delivered to contracts.
## Counts go into buckets of BUCKET_SECONDS; the last BUCKETS of them (ten
## minutes) are kept. Not saved: the figures start fresh each session.

## Length of one bucket, in seconds of game time.
const BUCKET_SECONDS := 10
## Buckets kept (BUCKETS * BUCKET_SECONDS = the longest window).
const BUCKETS := 60

## Per bucket: id -> count made / used.
var _made: Array[Dictionary] = []
var _used: Array[Dictionary] = []
## The bucket being filled now.
var _now := 0
## Ticks counted since stats began (caps how far back rates look).
var _ticks := 0


func _init() -> void:
	clear()


## Forgets everything counted so far.
func clear() -> void:
	_made.clear()
	_used.clear()
	for i in BUCKETS:
		_made.append({})
		_used.append({})
	_now = 0
	_ticks = 0


## Counts `n` of `id` (an item or fluid id) made just now.
func made(id: StringName, n: float) -> void:
	if n > 0.0:
		_made[_now][id] = _made[_now].get(id, 0.0) + n


## Counts `n` of `id` (an item or fluid id) used up just now.
func used(id: StringName, n: float) -> void:
	if n > 0.0:
		_used[_now][id] = _used[_now].get(id, 0.0) + n


## Counts one finished craft of recipe `r`: its products made, its
## ingredients used.
func crafted(r: RecipeDef) -> void:
	for a in r.inputs:
		used(a.item.id, a.amount)
	for f in r.fluid_inputs:
		used(f.fluid.id, f.amount)
	for a in r.outputs:
		made(a.item.id, a.amount)
	for f in r.fluid_outputs:
		made(f.fluid.id, f.amount)


## Signal hooks (World connects them).
func on_crafted(b: PlacedBuilding) -> void:
	if b.machine and b.machine.recipe:
		crafted(b.machine.recipe)


func on_made(item: ItemDef, n: int) -> void:
	made(item.id, n)


func on_used(item: ItemDef, n: int) -> void:
	used(item.id, n)


func on_gathered(_tile: Vector2i, item: ItemDef) -> void:
	made(item.id, 1)


## How many of `id` were made (or used, with `made_not_used` false) per
## minute over about the last `seconds` (whole buckets, at most the time
## counted so far).
func per_minute(id: StringName, seconds: float, made_not_used := true) -> float:
	var n := _buckets_back(seconds)
	var span := _span(n)
	if span <= 0.0:
		return 0.0
	var total := 0.0
	var list := _made if made_not_used else _used
	for k in n:
		total += float(list[posmod(_now - k, BUCKETS)].get(id, 0.0))
	return total / span * 60.0


## Every id made or used in the last `seconds`, sorted by how much was made
## (then used), most first.
func ids(seconds: float) -> Array[StringName]:
	var seen := {}
	for k in _buckets_back(seconds):
		var i := posmod(_now - k, BUCKETS)
		for id in _made[i]:
			seen[id] = true
		for id in _used[i]:
			seen[id] = true
	var out: Array[StringName] = []
	for id in seen:
		out.append(id)
	var score := {}
	for id in out:
		score[id] = per_minute(id, seconds) * 1000.0 + per_minute(id, seconds, false)
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		return score[a] > score[b] if score[a] != score[b] else String(a) < String(b))
	return out


## Seconds of game time the newest `n` buckets cover (the current one only
## as far as it has got).
func _span(n: int) -> float:
	var into := (_ticks % _bucket_ticks()) * SimClock.TICK_SECONDS
	return minf(into + (n - 1) * BUCKET_SECONDS, _ticks * SimClock.TICK_SECONDS)


## How many of the newest buckets (the current one included) cover `seconds`.
func _buckets_back(seconds: float) -> int:
	var into := (_ticks % _bucket_ticks()) * SimClock.TICK_SECONDS
	return clampi(1 + ceili(maxf(0.0, seconds - into) / BUCKET_SECONDS - 0.0001), 1, BUCKETS)


static func _bucket_ticks() -> int:
	return roundi(BUCKET_SECONDS * SimClock.TICK_RATE)


func tick(_world: World) -> void:
	_ticks += 1
	if _ticks % _bucket_ticks() == 0:
		_now = (_now + 1) % BUCKETS
		_made[_now].clear()
		_used[_now].clear()
