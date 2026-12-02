class_name RailSystem
extends RefCounted
## Rail track: 1x1 rail tiles that join up with their neighbours, split
## into blocks by signals.
##
## A rail tile links to every neighbouring rail. Two opposite links make a
## straight; two links at right angles make a curve; three or four make a
## junction, where every pair of links is a way through (straight on, or
## turning). Trains route on (tile, direction) so they can't reverse on the
## spot: from a tile entered heading d, they can leave by any link except -d.
##
## A signal beside the track guards the rail tile next to it. Signal tiles
## split the track into blocks (see TrainSystem for how trains obey them).

var _grid: BuildingGrid
## Rail tile -> block number (signal tiles and non-rail have none).
var _block_of: Dictionary[Vector2i, int] = {}
## Rail tile -> &"block" or &"chain" for tiles that have a signal beside them.
var _signal_kind: Dictionary[Vector2i, StringName] = {}
var _block_count := 0
var _dirty := true


func _init(grid: BuildingGrid) -> void:
	_grid = grid
	_grid.changed.connect(_mark_dirty)


func _mark_dirty() -> void:
	_dirty = true


## The kind of signal guarding rail tile `tile` (&"block", &"chain"), or &"".
func signal_at(tile: Vector2i) -> StringName:
	_rebuild_if_dirty()
	return _signal_kind.get(tile, &"")


## Which block a rail tile is in (signals split the track into blocks), or
## -1 for a signal's own tile or a tile with no rail.
func block_of(tile: Vector2i) -> int:
	_rebuild_if_dirty()
	return _block_of.get(tile, -1)


## How many blocks the track is split into.
func block_count() -> int:
	_rebuild_if_dirty()
	return _block_count


## The rail tile a signal building guards: the first rail beside it.
func signal_rail(b: PlacedBuilding) -> Variant:
	for f in 4:
		var t := b.origin + Facing.to_vector(f)
		if is_rail(t):
			return t
	return null


func _rebuild_if_dirty() -> void:
	if not _dirty:
		return
	_dirty = false
	_signal_kind.clear()
	_block_of.clear()
	var rails: Array[Vector2i] = []
	for b: PlacedBuilding in _grid.buildings.values():
		if b.def.rail:
			rails.append(b.origin)
	for b: PlacedBuilding in _grid.buildings.values():
		if b.def.rail_signal != &"":
			var t: Variant = signal_rail(b)
			if t != null and _signal_kind.get(t, &"") != &"chain":
				_signal_kind[t] = b.def.rail_signal
	# Flood the track into blocks, stopping at signal tiles.
	_block_count = 0
	for start in rails:
		if _block_of.has(start) or _signal_kind.has(start):
			continue
		var id := _block_count
		_block_count += 1
		var stack: Array[Vector2i] = [start]
		_block_of[start] = id
		while not stack.is_empty():
			var cur: Vector2i = stack.pop_back()
			for f in 4:
				var n := cur + Facing.to_vector(f)
				if is_rail(n) and not _block_of.has(n) and not _signal_kind.has(n):
					_block_of[n] = id
					stack.append(n)


## True if a rail is on `tile`.
func is_rail(tile: Vector2i) -> bool:
	var b := _grid.building_at(tile)
	return b != null and b.def.rail


## Which sides of a rail tile link to rail next to it (a bit per Facing).
func rail_mask(tile: Vector2i) -> int:
	var mask := 0
	for f in 4:
		if is_rail(tile + Facing.to_vector(f)):
			mask |= 1 << f
	return mask


## What kind of track a tile is, for drawing and tooltips.
func shape_name(tile: Vector2i) -> String:
	var m := rail_mask(tile)
	var n := 0
	for f in 4:
		n += (m >> f) & 1
	match n:
		0:
			return "Rail (not connected)"
		1:
			return "End of the line"
		2:
			if m == (1 << Facing.NORTH) | (1 << Facing.SOUTH) or m == (1 << Facing.EAST) | (1 << Facing.WEST):
				return "Straight"
			return "Curve"
		3:
			return "Junction (3-way)"
	return "Junction (4-way)"


## Directions a train heading `heading` (a unit Vector2i) can leave `tile` by.
func exits(tile: Vector2i, heading: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var m := rail_mask(tile)
	for f in 4:
		var d := Facing.to_vector(f)
		if m & (1 << f) and d != -heading:
			out.append(d)
	return out


## Shortest way along the track from `from` (travelling `heading`) to
## `to`, never reversing: the tiles from `from` to `to`, or [] if there's no
## way. `heading` Vector2i.ZERO means any direction to start with.
func find_route(from: Vector2i, heading: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if not is_rail(from) or not is_rail(to):
		return []
	if from == to:
		return [from]
	# States are [tile, heading]; remember how each was reached.
	var start := [from, heading]
	var came := {start: null}
	var queue: Array = [start]
	var head := 0
	var goal: Variant = null
	while head < queue.size():
		var cur: Array = queue[head]
		head += 1
		var tile: Vector2i = cur[0]
		if tile == to:
			goal = cur
			break
		for d in exits(tile, cur[1]):
			var nxt := [tile + d, d]
			if not came.has(nxt):
				came[nxt] = cur
				queue.append(nxt)
	if goal == null:
		return []
	var route: Array[Vector2i] = []
	var s: Variant = goal
	while s != null:
		route.push_front(s[0])
		s = came[s]
	return route
