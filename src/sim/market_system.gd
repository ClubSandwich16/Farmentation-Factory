class_name MarketSystem
extends SimSystem
## Market stalls sell whatever reaches them (by hand, or a belt and a chute)
## for each item's value, straight into your money. A steady, modest income
## beside contracts.

## Ticks between sales.
const SELL_EVERY := 30

var _grid: BuildingGrid
var _economy: Economy
## Money earned at stalls this game (for the HUD and achievements).
var earned := 0


func _init(grid: BuildingGrid, economy: Economy) -> void:
	_grid = grid
	_economy = economy


func tick(world: World) -> void:
	if world.tick % SELL_EVERY != 0:
		return
	for b: PlacedBuilding in _grid.buildings.values():
		if not b.def.market or b.inventory == null:
			continue
		var total := 0
		for pair: Array in b.inventory.summary():
			var item: ItemDef = pair[0]
			total += item.value * pair[1]
			b.inventory.remove(item, pair[1])
		if total > 0:
			earned += total
			_economy.earn(total)
