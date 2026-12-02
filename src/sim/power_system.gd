class_name PowerSystem
extends SimSystem
## Turning power for early machines (shaft power, no electricity yet).
##
## A machine with `power_use` > 0 only works while it is turned: by the farmer
## cranking it (standing next to it, see `crank`), or by a water wheel joined
## to it through drive shafts. Wheels, shafts and machines that touch side by
## side form a network; when its machines ask for more than its wheels give,
## they all slow down in proportion. A wheel turns only with its back to water.

## A connected set of wheels, shafts and machines.
class Network:
	extends RefCounted
	var members: Array[PlacedBuilding] = []
	## Power the working wheels give.
	var supply := 0.0
	## Power the busy machines want (last tick).
	var demand := 0.0
	## 0..1: how much of what they want the machines get.
	var satisfaction := 0.0


var networks: Array[Network] = []
var _net_of: Dictionary[int, Network] = {}
## Machines being cranked: uid -> last tick the crank counts for.
var _cranked: Dictionary[int, int] = {}
var _grid: BuildingGrid
var _terrain: Terrain
var _dirty := true
var _tick := 0


func _init(grid: BuildingGrid, terrain: Terrain) -> void:
	_grid = grid
	_terrain = terrain
	_grid.changed.connect(_mark_dirty)


func _mark_dirty() -> void:
	_dirty = true


## True if `b` takes part in power networks (wheel, shaft or powered machine).
static func is_member(b: PlacedBuilding) -> bool:
	return b.def.power_role != &"" or b.def.power_use > 0.0


## True if a wheel at `b` has water behind it to turn it.
func wheel_turns(b: PlacedBuilding) -> bool:
	return b.def.power_role == &"wheel" and _terrain.ground_at(b.origin - Facing.to_vector(b.facing)) == Terrain.Ground.WATER


## The farmer turns machine `b` by hand for this tick and the next.
func crank(b: PlacedBuilding) -> void:
	if b and b.def.power_use > 0.0:
		_cranked[b.uid] = _tick + 1


## True if the farmer is cranking `b` right now.
func is_cranked(b: PlacedBuilding) -> bool:
	return _cranked.get(b.uid, -1) >= _tick


## How fast machine `b` may work, 0..1 (1 for machines that need no power).
func factor(b: PlacedBuilding) -> float:
	if b.def.power_use <= 0.0 or is_cranked(b):
		return 1.0
	var net: Network = _net_of.get(b.uid)
	return net.satisfaction if net else 0.0


## The network `b` is part of, or null.
func network_of(b: PlacedBuilding) -> Network:
	return _net_of.get(b.uid)


func tick(world: World) -> void:
	_tick = world.tick
	if _dirty:
		_rebuild()
	for net in networks:
		net.demand = 0.0
		for b in net.members:
			if b.def.power_use > 0.0 and b.machine and b.machine.crafting and not is_cranked(b):
				net.demand += b.def.power_use
		net.satisfaction = 1.0 if net.demand <= 0.0 else minf(1.0, net.supply / net.demand)
	for uid: int in _cranked.keys():
		if _cranked[uid] < _tick:
			_cranked.erase(uid)


func _rebuild() -> void:
	_dirty = false
	networks.clear()
	_net_of.clear()
	var uids := _grid.buildings.keys()
	uids.sort()
	for uid: int in uids:
		var start: PlacedBuilding = _grid.buildings[uid]
		if not is_member(start) or _net_of.has(uid):
			continue
		var net := Network.new()
		var queue: Array[PlacedBuilding] = [start]
		_net_of[uid] = net
		while not queue.is_empty():
			var b: PlacedBuilding = queue.pop_back()
			net.members.append(b)
			if wheel_turns(b):
				net.supply += b.def.power_output
			for n in _neighbours(b):
				if not _net_of.has(n.uid) and _joins(b, n):
					_net_of[n.uid] = net
					queue.append(n)
		networks.append(net)


## Members next to `b` (sharing an edge with its footprint).
func _neighbours(b: PlacedBuilding) -> Array[PlacedBuilding]:
	var out: Array[PlacedBuilding] = []
	for t in b.tiles():
		for f in 4:
			var n := _grid.building_at(t + Facing.to_vector(f))
			if n and n != b and is_member(n) and not out.has(n):
				out.append(n)
	return out


## Power passes between two touching members if either is a shaft or wheel
## (two machines side by side don't drive each other).
static func _joins(a: PlacedBuilding, b: PlacedBuilding) -> bool:
	return a.def.power_role != &"" or b.def.power_role != &""
