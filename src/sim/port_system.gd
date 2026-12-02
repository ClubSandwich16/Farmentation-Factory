class_name PortSystem
extends SimSystem
## Simple early logistics, before inserters:
##
## - **Machine outputs:** a machine pushes its products onto any belt that
##   touches its front side (the side it faces) and doesn't run into it.
## - **Chutes:** a chute takes items off the belt behind it and drops them
##   into the building in front: only what that building takes (a machine's
##   ingredients, anything for a chest, what a lab or contract board wants).

## Ticks between pushes per output tile (4 items/s each).
const OUT_EVERY := 15
## Ticks between items a chute moves (6 items/s).
const CHUTE_EVERY := 10

var _grid: BuildingGrid
var _belts: BeltSystem
var _machines: Array[PlacedBuilding] = []
var _chutes: Array[PlacedBuilding] = []
var _dirty := true


func _init(grid: BuildingGrid, belts: BeltSystem) -> void:
	_grid = grid
	_belts = belts
	_grid.changed.connect(_mark_dirty)


func _mark_dirty() -> void:
	_dirty = true


## Pairs [inside tile, outside tile] along the front side of `b`.
static func front_edge(b: PlacedBuilding) -> Array:
	var size := b.size()
	var f := Facing.to_vector(b.facing)
	var out := []
	var n := size.y if f.x != 0 else size.x
	for k in n:
		var inside: Vector2i
		match b.facing:
			Facing.NORTH:
				inside = b.origin + Vector2i(k, 0)
			Facing.SOUTH:
				inside = b.origin + Vector2i(k, size.y - 1)
			Facing.EAST:
				inside = b.origin + Vector2i(size.x - 1, k)
			_:
				inside = b.origin + Vector2i(0, k)
		out.append([inside, inside + f])
	return out


func tick(world: World) -> void:
	if _dirty:
		_dirty = false
		_machines.clear()
		_chutes.clear()
		var uids := _grid.buildings.keys()
		uids.sort()
		for uid: int in uids:
			var b: PlacedBuilding = _grid.buildings[uid]
			if b.machine:
				_machines.append(b)
			elif b.def.chute:
				_chutes.append(b)
	if world.tick % OUT_EVERY == 0:
		for b in _machines:
			_push_out(b)
	if world.tick % CHUTE_EVERY == 0:
		for c in _chutes:
			_feed(c)


func _push_out(b: PlacedBuilding) -> void:
	for pair: Array in front_edge(b):
		var item := b.machine.output.first_item()
		if item == null:
			return
		var to: Vector2i = pair[1]
		var belt := _grid.building_at(to)
		if belt == null or not belt.def.is_belt():
			continue
		if _belts.offer(pair[0], to, item, BeltLine.RIGHT, true):
			b.machine.output.remove(item, 1)


func _feed(c: PlacedBuilding) -> void:
	var back_tile := c.origin - Facing.to_vector(c.facing)
	var back := _grid.building_at(back_tile)
	var front := _grid.building_at(c.front_tile())
	if back == null or front == null or not back.def.is_belt() or front.def.is_belt():
		return
	var item := _belts.peek(back_tile)
	if item and Storage.accepts(front, item):
		_belts.take(back_tile)
		Storage.put(front, item)
