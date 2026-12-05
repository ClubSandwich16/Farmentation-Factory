class_name CropSystem
extends SimSystem
## Crops growing on field tiles. Growth speed depends on moisture, harvest
## size on fertility and moisture, and each harvest uses up some fertility.
##
## Growth model (all simple on purpose, tuned later):
##   speed  = 1.0 inside the crop's ideal moisture range, falling linearly to
##            0.4 at bone-dry or soaked soil.
##   yield  = base_yield x (0.5 + fertility) x speed, rounded, at least 1.
##   season = growth is also multiplied by the crop's season_growth
##            (winter is 0 by default: crops wait for spring).

## Emitted when a crop is planted, changes growth stage, or is harvested.
signal changed
## Emitted when a crop is harvested, with what and how many.
signal harvested_crop(item: ItemDef, n: int)

const STAGES := 4
## Growth is updated this often, in ticks.
const UPDATE_EVERY := 30

## Tile -> [CropDef, growth 0..1].
var crops: Dictionary[Vector2i, Array] = {}

var _fields: FieldGrid
## Tiles whose crop has pests (see ThreatSystem). Pests slow growth to
## PEST_GROWTH and halve the harvest; harvesting or losing the crop clears them.
var pests: Dictionary[Vector2i, bool] = {}
## Crop items harvested this game (saved; for the tutorial and achievements).
var harvested := 0
const PEST_GROWTH := 0.3


func _init(fields: FieldGrid) -> void:
	_fields = fields
	_fields.changed.connect(_drop_crops_off_fields)


## The crop at `tile`, or null.
func crop_at(tile: Vector2i) -> CropDef:
	return crops[tile][0] if crops.has(tile) else null


## Growth of the crop at `tile`, 0..1 (1 = ripe), or -1 if none.
func growth_at(tile: Vector2i) -> float:
	return crops[tile][1] if crops.has(tile) else -1.0


## Growth stage 0..3 for a growth fraction (3 = ripe).
static func stage_of(growth: float) -> int:
	if growth >= 1.0:
		return STAGES - 1
	return mini(floori(growth * (STAGES - 1)), STAGES - 2)


## True if the crop at `tile` is ready to harvest.
func is_ripe(tile: Vector2i) -> bool:
	return crops.has(tile) and crops[tile][1] >= 1.0


## Growth speed multiplier for `crop` on soil with this moisture.
static func speed_for(crop: CropDef, moisture: float) -> float:
	var lo := crop.ideal_moisture.x
	var hi := crop.ideal_moisture.y
	if moisture < lo:
		return lerpf(0.4, 1.0, moisture / lo)
	if moisture > hi:
		return lerpf(1.0, 0.4, (moisture - hi) / (1.0 - hi))
	return 1.0


## How many items harvesting `crop` would give on this soil.
static func yield_for(crop: CropDef, fertility: float, moisture: float) -> int:
	return maxi(1, roundi(crop.base_yield * (0.5 + fertility) * speed_for(crop, moisture)))


## Plants `crop` on a field tile, taking one seed from `seeds`.
## Fails if it isn't an empty field or there's no seed.
func plant(tile: Vector2i, crop: CropDef, seeds: Inventory) -> bool:
	if not _fields.has(tile) or crops.has(tile) or seeds.count(crop.item) < 1:
		return false
	seeds.remove(crop.item, 1)
	crops[tile] = [crop, 0.0]
	changed.emit()
	return true


## Harvests a ripe crop into `into`. Fails (and leaves the crop) if it isn't
## ripe or the whole harvest won't fit. Returns the number of items.
func harvest(tile: Vector2i, into: Inventory) -> int:
	if not is_ripe(tile):
		return 0
	var crop: CropDef = crops[tile][0]
	var n := yield_for(crop, _fields.fertility(tile), _fields.moisture(tile))
	if pests.has(tile):
		n = maxi(1, n / 2)
	if into.space_for(crop.item) < n:
		return 0
	into.insert(crop.item, n)
	harvested += n
	harvested_crop.emit(crop.item, n)
	crops.erase(tile)
	pests.erase(tile)
	_fields.set_soil(tile, _fields.fertility(tile) - crop.fertility_use, _fields.moisture(tile))
	changed.emit()
	return n


## Puts a crop back from a save.
func restore(tile: Vector2i, crop: CropDef, growth: float) -> void:
	if _fields.has(tile):
		crops[tile] = [crop, clampf(growth, 0.0, 1.0)]


## Removes every crop.
func clear() -> void:
	crops.clear()
	pests.clear()
	changed.emit()


## Removes the crop on `tile` without harvesting it (eaten, trampled).
func destroy(tile: Vector2i) -> void:
	if crops.erase(tile):
		pests.erase(tile)
		changed.emit()


func tick(world: World) -> void:
	if world.tick % UPDATE_EVERY != 0 or crops.is_empty():
		return
	var dt := UPDATE_EVERY * SimClock.TICK_SECONDS
	var season := Calendar.season(world.tick)
	var any_stage_changed := false
	for tile: Vector2i in crops:
		var c: Array = crops[tile]
		var g: float = c[1]
		if g >= 1.0:
			continue
		var crop: CropDef = c[0]
		var season_mult := crop.season_growth[season] if crop.season_growth.size() == 4 else 1.0
		var pest_mult := PEST_GROWTH if pests.has(tile) else 1.0
		var ng := g + dt / crop.growth_time * speed_for(crop, _fields.moisture(tile)) * season_mult * pest_mult
		if ng > 0.9999:
			ng = 1.0  # Don't let float rounding leave a crop a hair short of ripe.
		if stage_of(ng) != stage_of(g):
			any_stage_changed = true
		c[1] = ng
	if any_stage_changed:
		changed.emit()


func _drop_crops_off_fields() -> void:
	var gone: Array[Vector2i] = []
	for tile: Vector2i in crops:
		if not _fields.has(tile):
			gone.append(tile)
	for tile in gone:
		crops.erase(tile)
		pests.erase(tile)
	if not gone.is_empty():
		changed.emit()
