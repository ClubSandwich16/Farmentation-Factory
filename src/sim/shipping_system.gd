class_name ShippingSystem
extends SimSystem
## The harbour ships: each harbour town's quay (TownSystem) has one ship that
## carries cargo across the sea to the towns there (TownDef.port), for their
## sea contracts. You never steer it. Trains standing at the harbour's goods
## yard hand over whatever the open sea contract still needs (`wanted`,
## `load`); the ship sails when its hold is full, when it has waited
## DOCK_SECONDS with cargo aboard, or when it already carries everything the
## contract still needs. It takes the town's `voyage_seconds` to get there,
## the buyer takes the cargo, and it takes as long again to come back. Cargo
## brought while it is away waits on the quay and goes aboard when it returns.

## Emitted when a ship casts off, with its port and where it is bound.
signal sailed(port: TownDef, to: TownDef)
## Emitted when a ship reaches a town across the sea, with how many items the
## buyer took.
signal arrived(to: TownDef, delivered: int)

## What a ship is doing.
enum State { DOCKED, OUTBOUND, RETURNING }

## Items a ship carries on one voyage (and the most that can wait on the quay).
const CAPACITY := 250
## How long a ship waits at the quay, once it has some cargo, before sailing.
const DOCK_SECONDS := 30.0


## One harbour's ship.
class Ship:
	## The harbour town's id.
	var port: StringName
	var state := State.DOCKED
	## Ticks spent in the current state (docked: since cargo first came aboard).
	var ticks := 0
	## Ticks one way of the current voyage takes.
	var voyage_ticks := 0
	## Where it is bound (a town id), while it is away.
	var bound_for: StringName = &""
	## Cargo aboard: item id -> count.
	var hold: Dictionary[StringName, int] = {}
	## Cargo waiting on the quay while the ship is away: item id -> count.
	var waiting: Dictionary[StringName, int] = {}

	## How far along the current voyage leg it is, 0..1 (0 while docked).
	func leg_progress() -> float:
		if state == State.DOCKED or voyage_ticks <= 0:
			return 0.0
		return clampf(float(ticks) / voyage_ticks, 0.0, 1.0)

	## Items aboard.
	func aboard() -> int:
		return _sum(hold)

	## Items waiting on the quay.
	func on_quay() -> int:
		return _sum(waiting)

	static func _sum(d: Dictionary[StringName, int]) -> int:
		var n := 0
		for k in d:
			n += d[k]
		return n


var _data: GameData
var _towns: TownSystem
var _contracts: ContractSystem
## Harbour town id -> its Ship (made when first asked for).
var _ships: Dictionary[StringName, Ship] = {}


func _init(data: GameData, towns: TownSystem, contracts: ContractSystem) -> void:
	_data = data
	_towns = towns
	_contracts = contracts


## The ship of harbour town `port` (a town id), or null if it has no quay yet.
func ship(port: StringName) -> Ship:
	if _ships.has(port):
		return _ships[port]
	var t := _towns.town(port)
	if t == null or _towns.quay_of(t) == null:
		return null
	var s := Ship.new()
	s.port = port
	_ships[port] = s
	return s


## The sea contract that ships from `port` (a town id) carry cargo for: the
## active contract if it is one, else the first open one; null if none.
func contract_for(port: StringName) -> ContractDef:
	var c := _contracts.active()
	if _sails_from(c, port):
		return c
	for o in _contracts.open_contracts():
		if _sails_from(o, port):
			return o
	return null


func _sails_from(c: ContractDef, port: StringName) -> bool:
	if c == null or c.route != &"sea" or c.town == null:
		return false
	var p := (c.town as TownDef).port as TownDef
	return p != null and p.id == port


## How many of `item` the ship from `port` will still take: what the sea
## contract needs beyond what is aboard or waiting, up to the room left.
func wanted(port: StringName, item: ItemDef) -> int:
	var s := ship(port)
	var c := contract_for(port)
	if s == null or c == null:
		return 0
	var need: int = _contracts.still_needed(item, c) - s.hold.get(item.id, 0) - s.waiting.get(item.id, 0)
	var room := CAPACITY - (s.aboard() if s.state == State.DOCKED else s.on_quay())
	return maxi(0, mini(need, room))


## Hands up to `n` of `item` to the ship from `port` (aboard if it is in, else
## onto the quay to wait). Returns how many it took.
func load(port: StringName, item: ItemDef, n: int) -> int:
	var take := mini(n, wanted(port, item))
	if take <= 0:
		return 0
	var s := ship(port)
	var into := s.hold if s.state == State.DOCKED else s.waiting
	into[item.id] = into.get(item.id, 0) + take
	return take


## Every harbour that has a ship, by town id.
func ports() -> Array[StringName]:
	var out: Array[StringName] = []
	for t in _data.towns:
		if ship(t.id) != null:
			out.append(t.id)
	return out


## Seconds until the ship from `port` next changes state (sails, arrives or
## docks), or -1 if it is waiting for cargo.
func seconds_left(port: StringName) -> float:
	var s := ship(port)
	if s == null:
		return -1.0
	if s.state == State.DOCKED:
		if s.aboard() == 0:
			return -1.0
		return maxf(0.0, DOCK_SECONDS - s.ticks * SimClock.TICK_SECONDS)
	return maxf(0.0, (s.voyage_ticks - s.ticks) * SimClock.TICK_SECONDS)


## What the ship from `port` is doing, in words.
func status(port: StringName) -> String:
	var s := ship(port)
	if s == null:
		return "No ship here"
	var away := _towns.town(s.bound_for)
	var where := away.display_name if away else "across the sea"
	match s.state:
		State.OUTBOUND:
			return "At sea, bound for %s (%d s to go)" % [where, ceili(seconds_left(port))]
		State.RETURNING:
			return "On the way back from %s (%d s to go)" % [where, ceili(seconds_left(port))]
	if s.aboard() == 0:
		return "Tied up at the quay, waiting for cargo"
	return "Loading at the quay: sails in %d s or when full" % ceili(seconds_left(port))


func tick(_world: World) -> void:
	for port in _ships:
		_run(_ships[port])


func _run(s: Ship) -> void:
	s.ticks += 1
	match s.state:
		State.DOCKED:
			if s.aboard() == 0:
				s.ticks = 0
				return
			var c := contract_for(s.port)
			if s.aboard() >= CAPACITY or s.ticks * SimClock.TICK_SECONDS >= DOCK_SECONDS or c == null or _all_aboard(s, c):
				_sail(s, c)
		State.OUTBOUND:
			if s.ticks >= s.voyage_ticks:
				_arrive(s)
		State.RETURNING:
			if s.ticks >= s.voyage_ticks:
				s.state = State.DOCKED
				s.ticks = 0
				s.bound_for = &""
				for id in s.waiting:
					s.hold[id] = s.hold.get(id, 0) + s.waiting[id]
				s.waiting.clear()


## True if `s` carries all that contract `c` still needs.
func _all_aboard(s: Ship, c: ContractDef) -> bool:
	for a in c.requirements:
		if _contracts.still_needed(a.item, c) > s.hold.get(a.item.id, 0):
			return false
	return true


func _sail(s: Ship, c: ContractDef) -> void:
	var to: TownDef = c.town as TownDef if c else null
	if to == null:
		# Nobody to sell to (the contract closed): the cargo stays aboard.
		s.ticks = 0
		return
	s.state = State.OUTBOUND
	s.ticks = 0
	s.bound_for = to.id
	s.voyage_ticks = maxi(1, roundi(to.voyage_seconds * SimClock.TICK_RATE))
	sailed.emit(_towns.town(s.port), to)


func _arrive(s: Ship) -> void:
	var n := 0
	for id in s.hold:
		var item := _data.item(id)
		if item:
			n += _contracts.deliver(item, s.hold[id], &"sea", s.bound_for)
	# Anything the buyer no longer wants is sold off at the far end, unpaid.
	s.hold.clear()
	s.state = State.RETURNING
	s.ticks = 0
	arrived.emit(_towns.town(s.bound_for), n)


## The ships as plain data for saving.
func to_data() -> Array:
	var out: Array = []
	var keys := _ships.keys()
	keys.sort()
	for port: StringName in keys:
		var s := _ships[port]
		out.append({
			"port": String(port), "state": s.state, "ticks": s.ticks, "voyage": s.voyage_ticks,
			"to": String(s.bound_for), "hold": _items_to_data(s.hold), "waiting": _items_to_data(s.waiting),
		})
	return out


## Restores ships saved by `to_data()`. Ships whose harbour has no quay, and
## items that no longer exist, are dropped.
func load_data(raw: Variant) -> void:
	_ships.clear()
	if not raw is Array:
		return
	for e: Variant in raw:
		if not e is Dictionary:
			continue
		var d: Dictionary = e
		var s := ship(StringName(str(d.get("port", ""))))
		if s == null:
			continue
		s.state = clampi(int(d.get("state", 0)), 0, State.size() - 1) as State
		s.ticks = maxi(0, int(d.get("ticks", 0)))
		s.voyage_ticks = maxi(0, int(d.get("voyage", 0)))
		s.bound_for = StringName(str(d.get("to", "")))
		s.hold = _items_from_data(d.get("hold"))
		s.waiting = _items_from_data(d.get("waiting"))
		if s.state != State.DOCKED and (_towns.town(s.bound_for) == null or s.voyage_ticks <= 0):
			# Lost its way: bring it home with whatever it carried.
			s.state = State.RETURNING
			s.voyage_ticks = maxi(1, s.voyage_ticks)
			s.ticks = s.voyage_ticks


func _items_to_data(d: Dictionary[StringName, int]) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = d[k]
	return out


func _items_from_data(raw: Variant) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	if raw is Dictionary:
		for k: Variant in raw:
			var n: Variant = raw[k]
			if _data.item(StringName(str(k))) != null and (n is int or n is float) and int(n) > 0:
				out[StringName(str(k))] = int(n)
	return out
