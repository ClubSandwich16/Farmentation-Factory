class_name ResearchSystem
extends SimSystem
## Research: pick a technology, feed its cost into labs with inserters (or by
## hand), and the labs work through the items; when all are used up the
## technology is done and its buildings and recipes unlock.
##
## Each item takes `time / total_items` lab-seconds, so more labs finish
## sooner. A lab only accepts what the current research still needs (up to
## LAB_BUFFER of each item); progress on a technology is kept if you switch.

## Emitted when a technology is finished.
signal researched(r: ResearchDef)
## Emitted when the current research changes.
signal current_changed(r: ResearchDef)

## Most of each needed item a lab will hold.
const LAB_BUFFER := 10

## Ids of finished technologies.
var done: Dictionary[StringName, bool] = {}
## The technology being researched, or null.
var current: ResearchDef
## Items used so far per technology: research id -> {item id -> count}.
var used: Dictionary[StringName, Dictionary] = {}

var _data: GameData
var _grid: BuildingGrid
## Building / recipe id -> the technology that unlocks it.
var _gate_building: Dictionary[StringName, ResearchDef] = {}
var _gate_recipe: Dictionary[StringName, ResearchDef] = {}
var _labs: Array[PlacedBuilding] = []
var _labs_dirty := true


## For research that a contract opens (needs_contract).
var contracts: ContractSystem


func _init(data: GameData, grid: BuildingGrid) -> void:
	_data = data
	_grid = grid
	_grid.changed.connect(_mark_labs_dirty)
	for r in data.research:
		for b in r.unlocks_buildings:
			_gate_building[b.id] = r
		for rc in r.unlocks_recipes:
			_gate_recipe[rc.id] = r


## The technology that unlocks a building (null if it's available from the start).
func gate_of_building(def: BuildingDef) -> ResearchDef:
	return _gate_building.get(def.id)


## True if a building can be built (no research needed, or it's done).
func is_building_unlocked(def: BuildingDef) -> bool:
	var r: ResearchDef = _gate_building.get(def.id)
	return r == null or done.has(r.id)


## True if a recipe can be used.
func is_recipe_unlocked(r: RecipeDef) -> bool:
	var g: ResearchDef = _gate_recipe.get(r.id)
	return g == null or done.has(g.id)


## True if a technology's prerequisites are done (and it isn't done itself).
func is_available(r: ResearchDef) -> bool:
	if done.has(r.id):
		return false
	for p: ResearchDef in r.prerequisites:
		if not done.has(p.id):
			return false
	if r.needs_contract and contracts and not contracts.finished.has(r.needs_contract.id):
		return false
	return true


## Buys `r` outright with research points from `economy`. Returns false if
## it isn't available, can't be bought with points, or there aren't enough.
func buy(r: ResearchDef, economy: Economy) -> bool:
	if not is_available(r) or r.points <= 0 or not economy.spend_points(r.points):
		return false
	_finish(r)
	return true


## Starts researching `r` (null stops). Returns false if it isn't available.
func set_current(r: ResearchDef) -> bool:
	if r != null and not is_available(r):
		return false
	current = r
	current_changed.emit(r)
	return true


## How many of `item` `r` still needs.
func remaining(r: ResearchDef, item: ItemDef) -> int:
	var u: Dictionary = used.get(r.id, {})
	for a in r.cost:
		if a.item == item:
			return maxi(0, a.amount - int(u.get(item.id, 0)))
	return 0


## How far `r` is, 0..1.
func progress(r: ResearchDef) -> float:
	if done.has(r.id):
		return 1.0
	var total := r.total_items()
	if total == 0:
		return 0.0
	var u: Dictionary = used.get(r.id, {})
	var n := 0
	for k: StringName in u:
		n += int(u[k])
	return float(n) / total


## Lab ticks one item of `r` takes.
static func ticks_per_item(r: ResearchDef) -> int:
	return maxi(1, roundi(r.time * SimClock.TICK_RATE / maxi(1, r.total_items())))


## Finishes everything at once (tests, and saves from before research).
func unlock_everything() -> void:
	for r in _data.research:
		done[r.id] = true
	current = null


func tick(_world: World) -> void:
	if _labs_dirty:
		_labs_dirty = false
		_labs.clear()
		var uids := _grid.buildings.keys()
		uids.sort()
		for uid: int in uids:
			var b: PlacedBuilding = _grid.buildings[uid]
			if b.def.lab:
				_labs.append(b)
	for lab in _labs:
		_update_wants(lab)
		if current == null:
			lab.phase = 0
			continue
		_work(lab)


## What a lab will accept: what the current research still needs, less what
## it already holds, up to LAB_BUFFER of each.
func _update_wants(lab: PlacedBuilding) -> void:
	lab.wanted.clear()
	if current == null:
		return
	for a in current.cost:
		var want := mini(LAB_BUFFER, remaining(current, a.item))
		if want > 0:
			lab.wanted[a.item.id] = want


func _work(lab: PlacedBuilding) -> void:
	var r := current
	# Find something in the lab this research still needs.
	var item: ItemDef = null
	for a in r.cost:
		if remaining(r, a.item) > 0 and lab.inventory.count(a.item) > 0:
			item = a.item
			break
	if item == null:
		lab.phase = 0
		return
	lab.phase = 1
	lab.progress += 1
	if lab.progress < ticks_per_item(r):
		return
	lab.progress = 0
	lab.inventory.remove(item, 1)
	if not used.has(r.id):
		used[r.id] = {}
	used[r.id][item.id] = int(used[r.id].get(item.id, 0)) + 1
	for a in r.cost:
		if remaining(r, a.item) > 0:
			return
	_finish(r)


func _finish(r: ResearchDef) -> void:
	done[r.id] = true
	used.erase(r.id)
	if current == r:
		current = null
		current_changed.emit(null)
	researched.emit(r)


func _mark_labs_dirty() -> void:
	_labs_dirty = true
