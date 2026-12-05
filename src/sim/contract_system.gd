class_name ContractSystem
extends SimSystem
## Delivery contracts as a tree (see ContractDef). A contract opens when its
## prerequisites are done; the player picks one open contract to work on
## (`set_active`), or the first open one is used. Local contracts take items
## straight from the farmer's pockets (contracts map, C) or through a contract
## board (belts and chutes feed it like a chest). Truck contracts take only
## what trucks unload at a freight depot, and train contracts only what trains
## unload at a goods yard. Sea contracts take what ships carry to their
## town's quay (ShippingSystem). Any of these can fill in the background
## while you work on a local one (see `target_for`). Finishing a contract gives
## its rewards, its farmer upgrade, and opens what it unlocks.

## Emitted when a contract is finished, with that contract.
signal completed(contract: ContractDef)
## Emitted when the active contract changes.
signal active_changed
## Emitted when goods are delivered to a contract, with what and how many.
signal delivered(item: ItemDef, n: int)

const REACH_PER := 3.0
const SPEED_PER := 0.2
const CRAFT_PER := 0.5
const GATHER_PER := 0.5
const POCKETS_PER := 10

var _data: GameData
var _grid: BuildingGrid
var _pockets: Inventory
## Finished contract ids.
var finished: Dictionary[StringName, bool] = {}
## Items delivered so far: contract id -> {item id -> count}. Progress is kept
## when you switch to another contract.
var progress: Dictionary[StringName, Dictionary] = {}
## How many contracts are done.
var done: int:
	get:
		return finished.size()
var _chosen: ContractDef
## Where contract money and research points go.
var economy: Economy


func _init(data: GameData, grid: BuildingGrid, pockets: Inventory) -> void:
	_data = data
	_grid = grid
	_pockets = pockets


## The contract with this id, or null.
func contract(id: StringName) -> ContractDef:
	for c in _data.contracts:
		if c.id == id:
			return c
	return null


## True if `c` is open: not done, and every prerequisite is.
func is_open(c: ContractDef) -> bool:
	if finished.has(c.id):
		return false
	for p: ContractDef in c.prerequisites:
		if not finished.has(p.id):
			return false
	return true


## Every open contract, in data order.
func open_contracts() -> Array[ContractDef]:
	var out: Array[ContractDef] = []
	for c in _data.contracts:
		if is_open(c):
			out.append(c)
	return out


## The contract being worked on: the one chosen, else the first open one;
## null when none are open.
func active() -> ContractDef:
	if _chosen and is_open(_chosen):
		return _chosen
	var open := open_contracts()
	return open[0] if not open.is_empty() else null


## Picks which open contract to work on. Returns false if it isn't open.
func set_active(c: ContractDef) -> bool:
	if c == null or not is_open(c):
		return false
	_chosen = c
	active_changed.emit()
	return true


## Items delivered to `c` so far: item id -> count.
func delivered_to(c: ContractDef) -> Dictionary:
	return progress.get(c.id, {}) if c else {}


## How many more of `item` contract `c` (default: the active one) needs.
func still_needed(item: ItemDef, c: ContractDef = null) -> int:
	if c == null:
		c = active()
	if c == null:
		return 0
	for a in c.requirements:
		if a.item == item:
			return maxi(0, a.amount - delivered_to(c).get(item.id, 0))
	return 0


## The contract that goods arriving by `route` go to: the active one if it
## ships that way, else the first open contract that does; null if none.
## With `town` set, only that town's contracts count (a depot's deliveries).
func target_for(route: StringName, town: StringName = &"") -> ContractDef:
	var c := active()
	if c and _ships(c, route, town):
		return c
	for o in open_contracts():
		if _ships(o, route, town):
			return o
	return null


func _ships(c: ContractDef, route: StringName, town: StringName) -> bool:
	return c.route == route and (town == &"" or (c.town != null and (c.town as TownDef).id == town))


## Delivers up to `n` of `item` arriving by `route` (&"local": pockets or a
## board; &"truck": a town's freight depot; &"train": a town's goods yard;
## &"sea": a ship arriving at a town's quay; &"air": a plane landing at a
## town's airfield; the
## town named by `town`) to the contract
## taking it (see `target_for`). Returns how many it took.
func deliver(item: ItemDef, n: int, route: StringName = &"local", town: StringName = &"") -> int:
	var c := target_for(route, town)
	if c == null:
		return 0
	var take := mini(n, still_needed(item, c))
	if take <= 0:
		return 0
	if not progress.has(c.id):
		progress[c.id] = {}
	progress[c.id][item.id] = progress[c.id].get(item.id, 0) + take
	delivered.emit(item, take)
	_check_done(c)
	return take


## Hands over whatever the active contract needs from `inv` (the pockets).
## Returns how many items went (none for a contract that ships by truck or train).
func deliver_from(inv: Inventory) -> int:
	var c := active()
	if c == null or c.route != &"local":
		return 0
	var total := 0
	for a in c.requirements:
		var n := mini(inv.count(a.item), still_needed(a.item, c))
		if n > 0:
			inv.remove(a.item, n)
			total += deliver(a.item, n)
		if active() != c:
			break
	return total


## How many finished contracts gave upgrade `kind`.
func upgrades(kind: StringName) -> int:
	var n := 0
	for c in _data.contracts:
		if c.upgrade == kind and finished.has(c.id):
			n += 1
	return n


## Sets the farmer's stats from finished contracts' upgrades.
func apply_upgrades(player: Player, gathering: GatherSystem) -> void:
	player.reach = Player.REACH + REACH_PER * upgrades(&"reach")
	player.speed = Player.SPEED * (1.0 + SPEED_PER * upgrades(&"speed"))
	player.hand_speed = Player.HAND_SPEED * (1.0 + CRAFT_PER * upgrades(&"craft"))
	gathering.speed = 1.0 + GATHER_PER * upgrades(&"gather")
	player.inventory.resize_slots(World.POCKET_SLOTS + POCKETS_PER * upgrades(&"pockets"))


## Restores progress from a save.
func restore(p_finished: Array, p_progress: Dictionary, chosen: StringName) -> void:
	finished.clear()
	progress.clear()
	for id: Variant in p_finished:
		if contract(StringName(str(id))):
			finished[StringName(str(id))] = true
	for cid: Variant in p_progress:
		var c := contract(StringName(str(cid)))
		var items: Variant = p_progress[cid]
		if c and items is Dictionary:
			var clean := {}
			for k: Variant in items:
				clean[StringName(str(k))] = maxi(0, int(items[k]))
			progress[c.id] = clean
	_chosen = contract(chosen) if chosen != &"" else null
	active_changed.emit()


## The chosen contract's id, or &"" (for saving).
func chosen_id() -> StringName:
	return _chosen.id if _chosen else &""


func tick(_world: World) -> void:
	# Boards hold what belts and chutes bring; move it into the contract, then
	# tell each board what it should still accept.
	for b: PlacedBuilding in _grid.buildings.values():
		if not b.def.contract_board or b.inventory == null:
			continue
		for pair: Array in b.inventory.summary():
			var n := deliver(pair[0], pair[1], &"local")
			b.inventory.remove(pair[0], n)
		b.wanted.clear()
		var c := target_for(&"local")
		if c:
			for a in c.requirements:
				b.wanted[a.item.id] = still_needed(a.item, c)


func _check_done(c: ContractDef) -> void:
	for a in c.requirements:
		if delivered_to(c).get(a.item.id, 0) < a.amount:
			return
	for r in c.rewards:
		_pockets.insert(r.item, r.amount)
	if economy:
		economy.earn(c.reward_money, c.reward_points)
	finished[c.id] = true
	progress.erase(c.id)
	if _chosen == c:
		_chosen = null
	completed.emit(c)
	active_changed.emit()
