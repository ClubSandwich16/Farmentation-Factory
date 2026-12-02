class_name TrenchSystem
extends SimSystem
## Irrigation trenches: early, pump-free watering. Dig trench tiles in a
## line from a river, lake or pond: water runs along connected trenches up to
## REACH tiles from the water, and wet trenches slowly moisten fields within
## RADIUS of them (gentler than a sprinkler, but free).

## Emitted when which trenches are wet changes (after building changes).
signal changed

## How far (trench tiles) water runs from where a trench meets water.
const REACH := 24
## How far (tiles) a wet trench waters fields round it.
const RADIUS := 2
## How often trenches water fields, in ticks.
const WATER_EVERY := 30
## Moisture added per watering, and the most a trench brings a field to.
const STEP := 0.006
const MAX := 0.75

## Trench tile -> steps from the water (only wet ones are here).
var wet: Dictionary[Vector2i, int] = {}
var _grid: BuildingGrid
var _terrain: Terrain
var _fields: FieldGrid
var _dirty := true
## Field tiles near wet trenches (rebuilt with `wet`).
var _watered: Array[Vector2i] = []


func _init(grid: BuildingGrid, terrain: Terrain, fields: FieldGrid) -> void:
	_grid = grid
	_terrain = terrain
	_fields = fields
	_grid.changed.connect(_mark_dirty)
	_fields.changed.connect(_mark_fields_dirty)


func _mark_dirty() -> void:
	_dirty = true


var _fields_dirty := true


func _mark_fields_dirty() -> void:
	_fields_dirty = true


## True if the trench at `tile` has water in it.
func is_wet(tile: Vector2i) -> bool:
	return wet.has(tile)


## True if `tile` holds a trench.
func is_trench(tile: Vector2i) -> bool:
	var b := _grid.building_at(tile)
	return b != null and b.def.trench


func tick(world: World) -> void:
	if _dirty:
		_rebuild()
	if _fields_dirty:
		_collect_fields()
	if world.tick % WATER_EVERY != 0:
		return
	for t in _watered:
		var m := _fields.moisture(t)
		if m < MAX:
			_fields.fields[t] = Vector2(_fields.fertility(t), minf(MAX, m + STEP))


func _rebuild() -> void:
	_dirty = false
	_fields_dirty = true
	wet.clear()
	var queue: Array[Vector2i] = []
	for b: PlacedBuilding in _grid.buildings.values():
		if not b.def.trench:
			continue
		for f in 4:
			if _terrain.ground_at(b.origin + Facing.to_vector(f)) == Terrain.Ground.WATER:
				wet[b.origin] = 0
				queue.append(b.origin)
				break
	var head := 0
	while head < queue.size():
		var t := queue[head]
		head += 1
		if wet[t] >= REACH:
			continue
		for f in 4:
			var n := t + Facing.to_vector(f)
			if not wet.has(n) and is_trench(n):
				wet[n] = wet[t] + 1
				queue.append(n)
	changed.emit()


func _collect_fields() -> void:
	_fields_dirty = false
	var seen: Dictionary[Vector2i, bool] = {}
	for t: Vector2i in wet:
		for y in range(-RADIUS, RADIUS + 1):
			for x in range(-RADIUS, RADIUS + 1):
				var f := t + Vector2i(x, y)
				if _fields.has(f):
					seen[f] = true
	_watered.assign(seen.keys())
