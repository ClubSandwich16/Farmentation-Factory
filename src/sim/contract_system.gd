class_name ContractSystem
extends SimSystem
## Early goals: a list of delivery contracts worked through in order.
## Items reach the active contract through a contract board (inserters or
## belts-into-inserters feed it like a chest) or straight from the farmer's
## pockets. Finishing a contract puts its rewards in the pockets.

## Emitted when a contract is finished, with that contract.
signal completed(contract: ContractDef)

var _data: GameData
var _grid: BuildingGrid
var _pockets: Inventory
## How many contracts are done (the active one is the next in the list).
var done := 0
## Items delivered so far to the active contract: item id -> count.
var delivered: Dictionary[StringName, int] = {}


func _init(data: GameData, grid: BuildingGrid, pockets: Inventory) -> void:
	_data = data
	_grid = grid
	_pockets = pockets


## The contract being worked on, or null when all are done.
func active() -> ContractDef:
	return _data.contracts[done] if done < _data.contracts.size() else null


## How many more of `item` the active contract needs.
func still_needed(item: ItemDef) -> int:
	var c := active()
	if c == null:
		return 0
	for a in c.requirements:
		if a.item == item:
			return maxi(0, a.amount - delivered.get(item.id, 0))
	return 0


## Delivers up to `n` of `item` to the active contract. Returns how many it took.
func deliver(item: ItemDef, n: int) -> int:
	var take := mini(n, still_needed(item))
	if take <= 0:
		return 0
	delivered[item.id] = delivered.get(item.id, 0) + take
	_check_done()
	return take


## Hands over whatever the active contract needs from `inv` (the pockets).
## Returns how many items went.
func deliver_from(inv: Inventory) -> int:
	var c := active()
	if c == null:
		return 0
	var total := 0
	for a in c.requirements:
		var n := mini(inv.count(a.item), still_needed(a.item))
		if n > 0:
			inv.remove(a.item, n)
			total += deliver(a.item, n)
		if active() != c:
			break
	return total


func tick(_world: World) -> void:
	# Boards hold what inserters bring; move it into the contract, then tell
	# each board what it should still accept.
	var c := active()
	for b: PlacedBuilding in _grid.buildings.values():
		if not b.def.contract_board or b.inventory == null:
			continue
		for pair: Array in b.inventory.summary():
			var n := deliver(pair[0], pair[1])
			b.inventory.remove(pair[0], n)
		b.wanted.clear()
		c = active()
		if c:
			for a in c.requirements:
				b.wanted[a.item.id] = still_needed(a.item)


func _check_done() -> void:
	var c := active()
	if c == null:
		return
	for a in c.requirements:
		if delivered.get(a.item.id, 0) < a.amount:
			return
	for r in c.rewards:
		_pockets.insert(r.item, r.amount)
	done += 1
	delivered.clear()
	completed.emit(c)
