class_name TruckSystem
extends SimSystem
## Roads, truck stops and trucks.
##
## Roads are 1x1 buildings that join up with their neighbours. A truck stop
## is storage (inserters fill and empty it) that touches a road. Each truck
## belongs to a home stop and shuttles between it and the destination chosen
## on that stop (the stop's setting): it loads at home until full (or the stop
## runs dry), drives the shortest road path to the destination, unloads until
## empty (or the stop is full), and drives back. Trucks don't block each
## other yet.
##
## A freight depot (in a town, see TownSystem) is a destination only: what a
## truck unloads there goes to that town's open truck contract
## (ContractSystem.target_for). Trucks headed for a depot load only what that
## contract still needs, and put anything else back at home.

## Emitted when a truck is added or removed.
signal trucks_changed

## Driving speed, tiles per game second.
const SPEED := 4.0
## Items moved between truck and stop per second.
const TRANSFER_RATE := 12.0
## Cargo slots per truck.
const CARGO_SLOTS := 10
## A truck leaves a stop after this many ticks with nothing to move (as long
## as it has something to deliver, or room to bring back).
const PATIENCE := 120
## Most trucks one stop can be home to.
const MAX_PER_STOP := 6

enum State { LOADING, TO_DEST, UNLOADING, TO_HOME, STUCK }
const STATE_NAMES: Array[String] = ["loading", "driving to the destination", "unloading", "driving home", "can't find a road"]


## One truck.
class Truck:
	extends RefCounted
	var home_uid: int
	var cargo := Inventory.new(TruckSystem.CARGO_SLOTS)
	var state := TruckSystem.State.LOADING
	## Road tiles to drive through, start to end.
	var path: Array[Vector2i] = []
	## Index of the tile the truck is leaving.
	var step := 0
	## 0..1 of the way to the next path tile.
	var along := 0.0
	## Where the truck is now (world px) and which way it faces.
	var position := Vector2.ZERO
	var heading := Vector2.RIGHT
	## Ticks spent at a stop with nothing to move.
	var idle := 0
	## Transfer progress (fractions of an item).
	var transfer := 0.0
	## Where a STUCK truck was trying to go (TO_DEST or TO_HOME).
	var retry := TruckSystem.State.TO_HOME


var trucks: Array[Truck] = []

var _grid: BuildingGrid
## Where freight depot deliveries go (set by World).
var contracts: ContractSystem
## Towns, for naming depots (set by World).
var towns: TownSystem


func _init(grid: BuildingGrid) -> void:
	_grid = grid


## True if a road is on `tile`.
func is_road(tile: Vector2i) -> bool:
	var b := _grid.building_at(tile)
	return b != null and b.def.road


## Which sides of a road tile have road next to them (a bit per Facing),
## counting truck stops as road ends.
func road_mask(tile: Vector2i) -> int:
	var mask := 0
	for f in 4:
		var n := tile + Facing.to_vector(f)
		var b := _grid.building_at(n)
		if b and (b.def.road or (b.def.truck_stop and road_tile_of(b) == tile)):
			mask |= 1 << f
	return mask


## The road tile a stop's trucks use: the first road touching its footprint
## (scanning its edges in a fixed order), or null if none.
func road_tile_of(stop: PlacedBuilding) -> Variant:
	var tiles := stop.tiles()
	for t in tiles:
		for f in 4:
			var n := t + Facing.to_vector(f)
			if not tiles.has(n) and is_road(n):
				return n
	return null


## Every truck stop, in build order.
func stops() -> Array[PlacedBuilding]:
	var out: Array[PlacedBuilding] = []
	var uids := _grid.buildings.keys()
	uids.sort()
	for uid: int in uids:
		var b: PlacedBuilding = _grid.buildings[uid]
		if b.def.truck_stop:
			out.append(b)
	return out


## A short name for a stop ("Stop 3"), numbered in build order.
func stop_name(stop: PlacedBuilding) -> String:
	var town := towns.town_of(stop) if towns else null
	if town:
		return "%s depot" % town.display_name
	var n := 0
	for st in stops():
		if not st.def.freight_depot:
			n += 1
		if st == stop:
			break
	return "Stop %d" % n


## Where trucks from `home` go: the stop chosen in its setting, or null.
func destination_of(home: PlacedBuilding) -> PlacedBuilding:
	if home.setting == &"":
		return null
	var uid := int(String(home.setting))
	var b: PlacedBuilding = _grid.buildings.get(uid)
	return b if b and b.def.truck_stop and b != home else null


## Sends trucks from `home` to `dest` (null: nowhere, they wait at home).
func set_destination(home: PlacedBuilding, dest: PlacedBuilding) -> void:
	_grid.set_setting(home, StringName(str(dest.uid)) if dest else &"")


## Trucks whose home is `stop`.
func trucks_of(stop: PlacedBuilding) -> Array[Truck]:
	var out: Array[Truck] = []
	for t in trucks:
		if t.home_uid == stop.uid:
			out.append(t)
	return out


## Adds a truck at `home` (it must touch a road). Returns it, or null.
func add_truck(home: PlacedBuilding) -> Truck:
	if not home.def.truck_stop or home.def.freight_depot or trucks_of(home).size() >= MAX_PER_STOP:
		return null
	var road: Variant = road_tile_of(home)
	if road == null:
		return null
	var t := Truck.new()
	t.home_uid = home.uid
	t.position = TileGrid.tile_center(road)
	t.path = [road]
	trucks.append(t)
	trucks_changed.emit()
	return t


## Removes a truck (its cargo is lost).
func remove_truck(t: Truck) -> void:
	trucks.erase(t)
	trucks_changed.emit()


## Removes every truck.
func clear() -> void:
	trucks.clear()
	trucks_changed.emit()


## Shortest road path between two road tiles (both included), or [] if none.
func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if not is_road(from) or not is_road(to):
		return []
	var came := {from: from}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var cur := queue[head]
		head += 1
		if cur == to:
			break
		for f in 4:
			var n := cur + Facing.to_vector(f)
			if not came.has(n) and is_road(n):
				came[n] = cur
				queue.append(n)
	if not came.has(to):
		return []
	var path: Array[Vector2i] = [to]
	while path[0] != from:
		path.push_front(came[path[0]])
	return path


func tick(_world: World) -> void:
	for t in trucks.duplicate():
		var home: PlacedBuilding = _grid.buildings.get(t.home_uid)
		if home == null or not home.def.truck_stop or home.def.freight_depot:
			remove_truck(t)  # Its home was demolished.
			continue
		match t.state:
			State.LOADING:
				_at_stop(t, home, true)
			State.UNLOADING:
				var dest := destination_of(home)
				if dest == null:
					depart(t, home, State.TO_HOME)
				else:
					_at_stop(t, dest, false)
			State.TO_DEST, State.TO_HOME:
				_drive(t, home)
			State.STUCK:
				if _world.tick % 60 == 0:
					depart(t, home, t.retry)


## Loading at home or unloading at the destination.
func _at_stop(t: Truck, stop: PlacedBuilding, loading: bool) -> void:
	t.transfer += TRANSFER_RATE * SimClock.TICK_SECONDS
	var home: PlacedBuilding = _grid.buildings.get(t.home_uid)
	var dest := destination_of(home)
	var for_depot := dest != null and dest.def.freight_depot
	var moved := false
	while t.transfer >= 1.0:
		t.transfer -= 1.0
		if not loading and stop.def.freight_depot:
			var sold := _first_deliverable(t.cargo, stop)
			if sold == null:
				break
			t.cargo.remove(sold, 1)
			contracts.deliver(sold, 1, &"truck", stop.setting)
		elif loading and for_depot:
			# Put back what the depot's contract doesn't want, then load what it does.
			var spare := _first_unwanted(t.cargo, stop.inventory, dest)
			if spare:
				t.cargo.remove(spare, 1)
				stop.inventory.insert(spare, 1)
			else:
				var want := _first_wanted(stop.inventory, t.cargo, dest)
				if want == null:
					break
				stop.inventory.remove(want, 1)
				t.cargo.insert(want, 1)
		else:
			var from := stop.inventory if loading else t.cargo
			var to := t.cargo if loading else stop.inventory
			var item := _first_movable(from, to)
			if item == null:
				break
			from.remove(item, 1)
			to.insert(item, 1)
		moved = true
	t.idle = 0 if moved else t.idle + 1
	if loading:
		var full := t.cargo.used_slots() >= t.cargo.size() and _first_movable(stop.inventory, t.cargo) == null
		if for_depot:
			full = t.cargo.total() > 0 and _first_unwanted(t.cargo, stop.inventory, dest) == null and (full or _covers_contract(t.cargo, dest))
		if dest and (full or (t.idle >= PATIENCE and t.cargo.total() > 0)):
			depart(t, home, State.TO_DEST)
	else:
		if t.cargo.total() == 0 or t.idle >= PATIENCE:
			depart(t, home, State.TO_HOME)


## The contract whose buyer collects at `depot`, or null.
func buyer_at(depot: PlacedBuilding) -> ContractDef:
	if contracts == null or depot == null or not depot.def.freight_depot:
		return null
	return contracts.target_for(&"truck", depot.setting)


## How many more of `item` the buyer at `depot` wants than `cargo` already
## holds (negative when the cargo holds more than it wants).
func _still_wanted(item: ItemDef, cargo: Inventory, depot: PlacedBuilding) -> int:
	var c := buyer_at(depot)
	return (contracts.still_needed(item, c) if c else 0) - cargo.count(item)


## True if `cargo` already holds everything the buyer at `depot` still needs.
func _covers_contract(cargo: Inventory, depot: PlacedBuilding) -> bool:
	var c := buyer_at(depot)
	if c == null:
		return true
	for a in c.requirements:
		if _still_wanted(a.item, cargo, depot) > 0:
			return false
	return true


## An item at the stop that the buyer at `depot` still wants and fits in `cargo`.
func _first_wanted(from: Inventory, cargo: Inventory, depot: PlacedBuilding) -> ItemDef:
	for pair: Array in from.summary():
		if cargo.space_for(pair[0]) > 0 and _still_wanted(pair[0], cargo, depot) > 0:
			return pair[0]
	return null


## An item in `cargo` beyond what the buyer at `depot` wants that fits back at home.
func _first_unwanted(cargo: Inventory, home_inv: Inventory, depot: PlacedBuilding) -> ItemDef:
	for pair: Array in cargo.summary():
		if _still_wanted(pair[0], cargo, depot) < 0 and home_inv.space_for(pair[0]) > 0:
			return pair[0]
	return null


## An item in `cargo` that the buyer at `depot` will take right now.
func _first_deliverable(cargo: Inventory, depot: PlacedBuilding) -> ItemDef:
	var c := buyer_at(depot)
	if c == null:
		return null
	for pair: Array in cargo.summary():
		if contracts.still_needed(pair[0], c) > 0:
			return pair[0]
	return null


static func _first_movable(from: Inventory, to: Inventory) -> ItemDef:
	for pair: Array in from.summary():
		if to.space_for(pair[0]) > 0:
			return pair[0]
	return null


## Sets the truck off along the road toward the stop `state` heads for
## (home for TO_HOME, the destination for TO_DEST). With no road there it
## gets STUCK and tries again every second.
func depart(t: Truck, home: PlacedBuilding, state: State) -> void:
	var target := home if state == State.TO_HOME else destination_of(home)
	t.idle = 0
	t.transfer = 0.0
	if target == null:
		t.state = State.LOADING
		return
	var goal: Variant = road_tile_of(target)
	var here := TileGrid.world_to_tile(t.position)
	var path: Array[Vector2i] = find_path(here, goal) if goal != null else []
	if path.is_empty():
		t.state = State.STUCK
		t.retry = state
		return
	t.path = path
	t.step = 0
	t.along = 0.0
	t.state = state


func _drive(t: Truck, home: PlacedBuilding) -> void:
	if t.step >= t.path.size() - 1:
		# Arrived.
		t.state = State.UNLOADING if t.state == State.TO_DEST else State.LOADING
		t.idle = 0
		return
	var a := t.path[t.step]
	var b := t.path[t.step + 1]
	if not is_road(b):
		# The road was cut: find another way.
		depart(t, home, t.state)
		return
	t.along += SPEED * SimClock.TICK_SECONDS
	while t.along >= 1.0 and t.step < t.path.size() - 1:
		t.along -= 1.0
		t.step += 1
	if t.step >= t.path.size() - 1:
		t.position = TileGrid.tile_center(t.path[-1])
		return
	a = t.path[t.step]
	b = t.path[t.step + 1]
	t.heading = Vector2(b - a)
	t.position = TileGrid.tile_center(a).lerp(TileGrid.tile_center(b), t.along)
