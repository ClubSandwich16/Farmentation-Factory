class_name FieldToolSystem
extends SimSystem
## Runs field carts: a seed drill or harvester stands at the end of a row of
## field tiles, facing along it, and sends a cart up the row and back.
##   Seed drill: plants its crop on every empty field tile it passes, using
##     seeds an inserter puts into it.
##   Harvester: picks every ripe crop it passes into its hopper, then pushes
##     the harvest out of its back onto a belt or into a chest/machine.
## The row is the field tiles straight in front, up to the tool's row length,
## ending at the first tile that isn't a field.

const IDLE := 0
const OUT := 1
const BACK := 2
## Cart position units per tile.
const UNITS := 60

var _grid: BuildingGrid
var _fields: FieldGrid
var _crops: CropSystem
var _belts: BeltSystem
var _data: GameData
var _tools: Array[PlacedBuilding] = []
var _dirty := true


func _init(grid: BuildingGrid, fields: FieldGrid, crops: CropSystem, belts: BeltSystem, data: GameData) -> void:
	_grid = grid
	_fields = fields
	_crops = crops
	_belts = belts
	_data = data
	_grid.changed.connect(_mark_dirty)


func _mark_dirty() -> void:
	_dirty = true


## The crop a seed drill plants: the one whose seed is its setting, else the first.
func crop_for(b: PlacedBuilding) -> CropDef:
	for c in _data.crops:
		if c.item and c.item.id == b.setting:
			return c
	return _data.crops[0] if not _data.crops.is_empty() else null


## Field tiles in the tool's row, nearest first.
func row(b: PlacedBuilding) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var step := Facing.to_vector(b.facing)
	for k in range(1, b.def.row_length + 1):
		var t := b.origin + step * k
		if not _fields.has(t):
			break
		out.append(t)
	return out


## Where the cart is, in tiles from the tool (0 = parked).
static func cart_tiles(b: PlacedBuilding) -> float:
	return b.progress / float(UNITS)


func tick(_world: World) -> void:
	if _dirty:
		_dirty = false
		_tools.clear()
		var uids := _grid.buildings.keys()
		uids.sort()
		for uid: int in uids:
			var b: PlacedBuilding = _grid.buildings[uid]
			if b.def.field_tool != &"":
				_tools.append(b)
				if b.def.field_tool == &"seed_drill" and b.setting == &"":
					var c := crop_for(b)
					if c:
						b.setting = c.item.id
	for b in _tools:
		_step(b)
		if b.def.field_tool == &"harvester":
			_unload(b)


func _step(b: PlacedBuilding) -> void:
	var tiles := row(b)
	var speed := maxi(1, roundi(b.def.cart_speed * UNITS / SimClock.TICK_RATE))
	match b.phase:
		IDLE:
			if _has_work(b, tiles):
				b.phase = OUT
		OUT:
			var before := b.progress
			b.progress += speed
			# Work each tile whose centre the cart passed this tick.
			for k in range(1, tiles.size() + 1):
				var centre := k * UNITS
				if before < centre and b.progress >= centre:
					_work(b, tiles[k - 1])
			var full := b.def.field_tool == &"harvester" and b.inventory.used_slots() == b.inventory.size()
			if b.progress >= tiles.size() * UNITS or full:
				b.progress = mini(b.progress, tiles.size() * UNITS)
				b.phase = BACK
		BACK:
			b.progress -= speed
			if b.progress <= 0:
				b.progress = 0
				b.phase = IDLE


func _has_work(b: PlacedBuilding, tiles: Array[Vector2i]) -> bool:
	if b.def.field_tool == &"harvester":
		if b.inventory.used_slots() == b.inventory.size():
			return false
		for t in tiles:
			if _crops.is_ripe(t):
				return true
		return false
	var crop := crop_for(b)
	if crop == null or b.inventory.count(crop.item) == 0:
		return false
	for t in tiles:
		if _crops.crop_at(t) == null:
			return true
	return false


func _work(b: PlacedBuilding, tile: Vector2i) -> void:
	if b.def.field_tool == &"harvester":
		_crops.harvest(tile, b.inventory)
	else:
		var crop := crop_for(b)
		if crop:
			_crops.plant(tile, crop, b.inventory)


## Pushes one harvested item out of the harvester's back each tick.
func _unload(b: PlacedBuilding) -> void:
	var item := b.inventory.first_item()
	if item == null:
		return
	var back_tile := b.origin - Facing.to_vector(b.facing)
	var back := _grid.building_at(back_tile)
	if back == null:
		return
	var ok := false
	if back.def.is_belt():
		ok = _belts.offer(b.origin, back_tile, item, BeltLine.LEFT) or _belts.offer(b.origin, back_tile, item, BeltLine.RIGHT)
	else:
		ok = Storage.put(back, item)
	if ok:
		b.inventory.remove(item, 1)
