class_name MachineReport
extends RefCounted
## Which machines have stood still for a while, and why, grouped so a big
## factory reads as a short list: "3× Fryer: Waiting for Refined vegetable
## oil". Machines of one kind stopped for the same reason share a group.
## Read-only: it looks at `MachineSystem` and changes nothing.

## A machine counts as stopped once it has stood still this long (a machine
## that waits a moment between crafts doesn't).
const STOPPED_AFTER_TICKS := 3 * SimClock.TICK_RATE

## Groups are listed in this order of kind: the ones that need the player
## first (cleaning, turning), then jams, then missing ingredients.
const KIND_ORDER: Array[int] = [
	MachineSystem.Idle.CONTAMINATED,
	MachineSystem.Idle.NO_POWER,
	MachineSystem.Idle.BACKED_UP,
	MachineSystem.Idle.STARVED,
	MachineSystem.Idle.NO_RECIPE,
]


## Machines of one kind of building, stopped for one reason.
class Group:
	extends RefCounted
	## The kind of building.
	var def: BuildingDef
	## A `MachineSystem.Idle` kind.
	var kind: int
	## Why, in words (as on the machine's card).
	var reason: String
	## The stopped machines, oldest placed first.
	var buildings: Array[PlacedBuilding] = []

	## How many machines are in the group.
	func count() -> int:
		return buildings.size()


## All machines in `world` stopped for at least `after_ticks`, grouped by
## building and reason, the most urgent kinds first and, within a kind, the
## biggest groups first.
static func stopped(world: World, after_ticks := STOPPED_AFTER_TICKS) -> Array[Group]:
	var by_key := {}
	var uids := world.buildings.buildings.keys()
	uids.sort()
	for uid: int in uids:
		var b: PlacedBuilding = world.buildings.buildings[uid]
		if b.machine == null or b.machine.idle_ticks < after_ticks:
			continue
		var kind := world.machines.idle_kind(b)
		if kind == MachineSystem.Idle.WORKING:
			continue
		var reason := world.machines.idle_reason(b)
		var key := "%s|%s" % [b.def.id, reason]
		if not by_key.has(key):
			var g := Group.new()
			g.def = b.def
			g.kind = kind
			g.reason = reason
			by_key[key] = g
		(by_key[key] as Group).buildings.append(b)
	var groups: Array[Group] = []
	for g: Group in by_key.values():
		groups.append(g)
	groups.sort_custom(_before)
	return groups


## How many machines in `world` are stopped (the sum over `stopped`).
static func count_stopped(world: World, after_ticks := STOPPED_AFTER_TICKS) -> int:
	var n := 0
	for g in stopped(world, after_ticks):
		n += g.count()
	return n


## A one-line heading for a group, e.g. "3× Fryer" or "Fryer".
static func heading(g: Group) -> String:
	if g.count() == 1:
		return g.def.display_name
	return "%d× %s" % [g.count(), g.def.display_name]


static func _before(a: Group, b: Group) -> bool:
	var ka := KIND_ORDER.find(a.kind)
	var kb := KIND_ORDER.find(b.kind)
	if ka != kb:
		return ka < kb
	if a.count() != b.count():
		return a.count() > b.count()
	if a.def.display_name != b.def.display_name:
		return a.def.display_name < b.def.display_name
	return a.reason < b.reason
