class_name RailSystem
extends RefCounted
## Rail track: 1x1 rail tiles that join up with their neighbours.
##
## A rail tile links to every neighbouring rail. Two opposite links make a
## straight; two links at right angles make a curve; three or four make a
## junction, where every pair of links is a way through (straight on, or
## turning). Trains route on (tile, direction) so they can't reverse on the
## spot: from a tile entered heading d, they can leave by any link except -d.

var _grid: BuildingGrid


func _init(grid: BuildingGrid) -> void:
	_grid = grid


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
