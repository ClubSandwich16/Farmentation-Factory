class_name InserterSystem
extends SimSystem
## Runs inserters: arms that take one item from the tile behind them and put
## it on the tile in front (belts, chests, and later machines).
##
## Each inserter cycles through four phases:
##   0 WAITING  at the pick-up side, empty, until something can be taken
##   1 OUT      swinging to the drop side with an item
##   2 DROPPING at the drop side until the item fits
##   3 BACK     swinging back empty

const WAITING := 0
const OUT := 1
const DROPPING := 2
const BACK := 3

var _grid: BuildingGrid
var _belts: BeltSystem
var _inserters: Array[PlacedBuilding] = []
var _dirty := true


## Trains, so inserters can load and unload stopped wagons (set by World).
var trains: TrainSystem


## The building, or stopped wagon, on `tile`.
func _target(tile: Vector2i) -> PlacedBuilding:
	var b := _grid.building_at(tile)
	if b == null and trains:
		b = trains.storage_at(tile)
	elif b and b.def.rail and trains:
		b = trains.storage_at(tile)
	return b


func _init(grid: BuildingGrid, belts: BeltSystem) -> void:
	_grid = grid
	_belts = belts
	_grid.changed.connect(_mark_dirty)


func _mark_dirty() -> void:
	_dirty = true


## Arm angle from 0 (over the pick-up tile) to 1 (over the drop tile),
## `alpha` of the way into the next tick, for smooth drawing.
static func arm_position(b: PlacedBuilding, alpha: float = 0.0) -> float:
	var swing := float(b.def.swing_ticks())
	match b.phase:
		OUT:
			return clampf((b.progress + alpha) / swing, 0.0, 1.0)
		DROPPING:
			return 1.0
		BACK:
			return 1.0 - clampf((b.progress + alpha) / swing, 0.0, 1.0)
	return 0.0


func tick(_world: World) -> void:
	if _dirty:
		_dirty = false
		_inserters.clear()
		var uids := _grid.buildings.keys()
		uids.sort()
		for uid: int in uids:
			var b: PlacedBuilding = _grid.buildings[uid]
			if b.def.is_inserter():
				_inserters.append(b)
	for b in _inserters:
		_step(b)


func _step(b: PlacedBuilding) -> void:
	match b.phase:
		WAITING:
			var item := _pick(b)
			if item:
				b.hand = item
				b.phase = OUT
				b.progress = 0
		OUT:
			b.progress += 1
			if b.progress >= b.def.swing_ticks():
				b.phase = DROPPING
		DROPPING:
			if b.hand == null or _drop(b, b.hand):
				b.hand = null
				b.phase = BACK
				b.progress = 0
		BACK:
			b.progress += 1
			if b.progress >= b.def.swing_ticks():
				b.phase = WAITING


## Takes an item from behind, but only if the drop side could ever take it.
func _pick(b: PlacedBuilding) -> ItemDef:
	var front := _target(b.front_tile())
	if front == null or not (front.def.is_belt() or Storage.holds_items(front)):
		return null
	var back_tile := b.origin - Facing.to_vector(b.facing)
	var back := _target(back_tile)
	if back == null:
		return null
	if back.def.is_belt():
		if not front.def.is_belt():
			# Only take what the target will accept: peek first so nothing is lost.
			var peek := _belts.peek(back_tile)
			if peek == null or not Storage.accepts(front, peek):
				return null
		return _belts.take(back_tile)
	# Onto a belt anything goes; into a building, the first item it wants.
	var item := Storage.next_out(back) if front.def.is_belt() else Storage.next_out_for(back, front)
	if item == null:
		return null
	Storage.take(back, item)
	return item


## Puts the held item down in front. Returns true if it went.
func _drop(b: PlacedBuilding, item: ItemDef) -> bool:
	var front_tile := b.front_tile()
	var front := _target(front_tile)
	if front == null:
		return false
	if front.def.is_belt():
		return _belts.offer(b.origin, front_tile, item, BeltLine.RIGHT, true)
	return Storage.put(front, item)
