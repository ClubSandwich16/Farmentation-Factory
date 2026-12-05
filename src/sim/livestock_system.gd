class_name LivestockSystem
extends SimSystem
## Manure spreaders. The animals themselves are machines (barns and coops run
## feeding recipes in MachineSystem); this puts their manure back on the land.
## A spreader asks for manure (`PlacedBuilding.wanted`) and, every
## SPREAD_SECONDS, spreads one on the least fertile field tile within its
## `fertilize_radius`, raising that tile's fertility by FERTILITY_PER.

const SPREAD_SECONDS := 2.0
const FERTILITY_PER := 0.1
## Manure a spreader keeps in stock.
const STOCK := 20
## Tiles at or above this fertility don't need more.
const FULL := 0.95

var _data: GameData
var _grid: BuildingGrid
var _fields: FieldGrid


func _init(data: GameData, grid: BuildingGrid, fields: FieldGrid) -> void:
	_data = data
	_grid = grid
	_fields = fields


func tick(world: World) -> void:
	var every := roundi(SPREAD_SECONDS * SimClock.TICK_RATE)
	var manure := _data.item(&"manure")
	if manure == null:
		return
	for b: PlacedBuilding in _grid.buildings.values():
		if b.def.fertilize_radius <= 0 or b.inventory == null:
			continue
		b.wanted = {&"manure": STOCK}
		if world.tick % every != 0 or b.inventory.count(manure) < 1:
			continue
		var tile: Variant = poorest_field(b)
		if tile != null:
			b.inventory.remove(manure, 1)
			_fields.set_soil(tile, minf(1.0, _fields.fertility(tile) + FERTILITY_PER), _fields.moisture(tile))


## The least fertile field tile (below FULL) within reach of spreader `b`, or null.
func poorest_field(b: PlacedBuilding) -> Variant:
	var best: Variant = null
	var low := FULL
	var r := b.def.fertilize_radius
	for y in range(-r, b.size().y + r):
		for x in range(-r, b.size().x + r):
			var t := b.origin + Vector2i(x, y)
			if _fields.has(t) and _fields.fertility(t) < low:
				low = _fields.fertility(t)
				best = t
	return best
