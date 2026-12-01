class_name FieldGrid
extends SimSystem
## Farm fields: tiles the player has tilled. Each field tile tracks soil
## fertility and moisture (0..1). Crops draw fertility down. Moisture drifts
## toward the land's natural level, shifted by the season (wet spring, dry
## summer); irrigation will push it up later.

## Emitted when fields are added or removed, or their values change visibly.
signal changed

## How often field values update, in ticks (values change slowly).
const UPDATE_EVERY := 30
## Fraction of the gap to the natural moisture closed per update.
const MOISTURE_RELAX := 0.01
## How each season shifts the moisture soil drifts toward: spring rains,
## summer heat, fall showers, winter frost (spring, summer, fall, winter).
const SEASON_MOISTURE: Array[float] = [0.12, -0.15, 0.05, 0.0]


## Tile -> Vector2(fertility, moisture).
var fields: Dictionary[Vector2i, Vector2] = {}
## The land the fields are made on (natural soil comes from here).
var terrain: Terrain


func _init(p_terrain: Terrain = null) -> void:
	terrain = p_terrain if p_terrain else Terrain.new()


## The moisture a field drifts toward in a season.
func target_moisture(tile: Vector2i, season: int) -> float:
	return clampf(terrain.natural_moisture(tile) + SEASON_MOISTURE[season], 0.0, 1.0)


## True if `tile` is a field.
func has(tile: Vector2i) -> bool:
	return fields.has(tile)


## Turns `tile` into a field starting from the land's natural soil.
## Returns false if it already is one.
func till(tile: Vector2i) -> bool:
	if fields.has(tile):
		return false
	fields[tile] = Vector2(terrain.natural_fertility(tile), terrain.natural_moisture(tile))
	changed.emit()
	return true


## Turns a field back into plain ground. Returns false if it wasn't one.
func untill(tile: Vector2i) -> bool:
	if not fields.erase(tile):
		return false
	changed.emit()
	return true


## Fertility of a field tile (or the natural value elsewhere).
func fertility(tile: Vector2i) -> float:
	return fields[tile].x if fields.has(tile) else terrain.natural_fertility(tile)


## Moisture of a field tile (or the natural value elsewhere).
func moisture(tile: Vector2i) -> float:
	return fields[tile].y if fields.has(tile) else terrain.natural_moisture(tile)


## Sets a field's values (clamped to 0..1). For crops, irrigation and loading.
func set_soil(tile: Vector2i, p_fertility: float, p_moisture: float) -> void:
	if fields.has(tile):
		fields[tile] = Vector2(clampf(p_fertility, 0.0, 1.0), clampf(p_moisture, 0.0, 1.0))


## Removes every field.
func clear() -> void:
	fields.clear()
	changed.emit()


func tick(world: World) -> void:
	if world.tick % UPDATE_EVERY != 0 or fields.is_empty():
		return
	var season := Calendar.season(world.tick)
	for tile: Vector2i in fields:
		var f := fields[tile]
		f.y += (target_moisture(tile, season) - f.y) * MOISTURE_RELAX
		fields[tile] = f
	changed.emit()
