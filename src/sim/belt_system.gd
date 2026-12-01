class_name BeltSystem
extends SimSystem
## Moves items along every belt. Groups placed belts into BeltLines (straight
## runs facing one way) and rebuilds them when belts are placed or removed,
## keeping the items that are still on a belt.
##
## Underpasses pair up by layout: along a row (or column), underpasses facing
## the same way alternate entrance, exit, entrance... and an exit must be within
## the entrance's reach. A pair joins the line through the tunnel; the tiles in
## between are "hidden" in the line and free for other buildings.

## A belt tile's place in its line: which line and how far along.
class Spot:
	extends RefCounted
	var line: BeltLine
	var index: int

	func _init(p_line: BeltLine, p_index: int) -> void:
		line = p_line
		index = p_index


## Shares items from up to two input lines between up to two output lines.
## Each lane alternates between the outputs; if one output is missing or
## full, everything goes to the other (so a splitter with one output merges).
class Splitter:
	extends RefCounted
	## The splitter's two tiles.
	var halves: Array[Vector2i] = []
	var facing: int
	## Lines ending in each half (or null).
	var inputs: Array[BeltLine] = [null, null]
	## Lines starting just in front of each half (or null).
	var outputs: Array[BeltLine] = [null, null]
	## Per lane: which output gets the next item.
	var toggle := PackedInt32Array([0, 0])
	## Per lane: which input goes first (passes to the other input after each
	## item, so two full inputs merge evenly).
	var first_input := PackedInt32Array([0, 0])

	## Moves items waiting at the end of the inputs onto the outputs.
	func route() -> void:
		for lane in 2:
			for k in 2:
				var side := (first_input[lane] + k) % 2
				var inl := inputs[side]
				if inl == null:
					continue
				var from := inl.lanes[lane]
				if from.count() == 0 or from.gaps[0] > 0:
					continue
				for t in 2:
					var o := (toggle[lane] + t) % 2
					var out := outputs[o]
					if out and out.lanes[lane]._accept(from.items[0], 0):
						from.remove_at(0)
						toggle[lane] = 1 - o
						first_input[lane] = 1 - side
						break


var _grid: BuildingGrid
var _lines: Array[BeltLine] = []
var _spots: Dictionary[Vector2i, Spot] = {}
## Entrance tile -> exit tile for every paired underpass.
var _tunnels: Dictionary[Vector2i, Vector2i] = {}
## Exit tile -> entrance tile.
var _tunnel_back: Dictionary[Vector2i, Vector2i] = {}
var _belts: Dictionary[Vector2i, PlacedBuilding] = {}
var _splitters: Array[Splitter] = []
var _dirty := true


func _init(grid: BuildingGrid) -> void:
	_grid = grid
	_grid.changed.connect(_mark_dirty)


func _mark_dirty() -> void:
	_dirty = true


## All belt lines (rebuilt first if belts changed).
func lines() -> Array[BeltLine]:
	_refresh()
	return _lines


## The line and index for a belt tile, or null if `tile` isn't a belt.
func spot_at(tile: Vector2i) -> Spot:
	_refresh()
	return _spots.get(tile)


## Puts `item` on a belt tile's lane, `offset` units into the tile (0..255
## from where items enter it). Returns false if there's no belt or no room.
func add_item(tile: Vector2i, lane: int, item: ItemDef, offset: int = 128) -> bool:
	var spot := spot_at(tile)
	if spot == null:
		return false
	return spot.line.lanes[lane].insert(item, spot.index * BeltLane.UNITS_PER_TILE + offset)


## For an underpass tile: 1 if it's an entrance, 2 if an exit, 0 otherwise.
## Unpaired underpasses count as entrances.
func underpass_role(tile: Vector2i) -> int:
	_refresh()
	if _tunnel_back.has(tile):
		return 2
	var b: PlacedBuilding = _belts.get(tile)
	return 1 if b and b.def.is_underpass() else 0


## Every paired underpass as [entrance tile, exit tile].
func tunnels() -> Array:
	_refresh()
	var out := []
	for e: Vector2i in _tunnels:
		out.append([e, _tunnels[e]])
	return out


## Where an underpass facing `facing` placed at `tile` would come out: the
## entrance it would pair with as an exit, or null if it would be an entrance.
func would_exit_from(tile: Vector2i, facing: int, def: BuildingDef) -> Variant:
	_refresh()
	var ups: Array[PlacedBuilding] = []
	for b: PlacedBuilding in _belts.values():
		if b.def == def and b.facing == facing and b.origin != tile:
			ups.append(b)
	var ghost := PlacedBuilding.new(0, def, tile, facing)
	ups.append(ghost)
	var pairs := pair_underpasses(ups)
	for e: Vector2i in pairs:
		if pairs[e] == tile:
			return e
	return null


## Puts `item` onto the belt at `to` as if pushed in from the neighbouring tile
## `from` (by a source, and later an inserter or machine). A belt running
## away from `from` takes it at its start on lane `lane`; a belt running
## across takes it on its near lane, mid-tile. Returns false if there's no
## belt, it faces `from`, or there's no room.
func offer(from: Vector2i, to: Vector2i, item: ItemDef, lane: int = BeltLine.LEFT, far_lane := false) -> bool:
	var spot := spot_at(to)
	if spot == null:
		return false
	var line := spot.line
	var push := to - from
	var f := Facing.to_vector(line.facing)
	var start := spot.index * BeltLane.UNITS_PER_TILE
	if f == push:
		return line.lanes[lane].insert(item, start + BeltLane.END_MARGIN)
	if f == -push:
		return false
	var left := Vector2i(f.y, -f.x)
	var near := BeltLine.LEFT if from == to + left else BeltLine.RIGHT
	var use := (1 - near) if far_lane else near
	return line.lanes[use].insert(item, start + (BeltLane.UNITS_PER_TILE >> 1))


## Takes one item off the belt at `tile`: whichever item on that tile is
## furthest along (left lane wins a tie). Returns null if there is none.
func take(tile: Vector2i) -> ItemDef:
	var found := _find_takeable(tile)
	if found.is_empty():
		return null
	var spot: Spot = found[0]
	return spot.line.lanes[found[1]].remove_at(found[2])


## The item take() would return, without removing it.
func peek(tile: Vector2i) -> ItemDef:
	var found := _find_takeable(tile)
	if found.is_empty():
		return null
	var spot: Spot = found[0]
	return spot.line.lanes[found[1]].items[found[2]]


## [spot, lane, index] of the item take() would remove, or [] if none.
func _find_takeable(tile: Vector2i) -> Array:
	var spot := spot_at(tile)
	if spot == null:
		return []
	var lo := spot.index * BeltLane.UNITS_PER_TILE
	var hi := lo + BeltLane.UNITS_PER_TILE
	var best_lane := -1
	var best_i := -1
	var best_pos := -1
	for lane_idx in 2:
		var p := spot.line.lanes[lane_idx].positions()
		for i in p.size():
			if p[i] < lo:
				break  # Front first: the rest are further back.
			if p[i] <= hi and p[i] > best_pos:
				best_lane = lane_idx
				best_i = i
				best_pos = p[i]
				break
	if best_lane < 0:
		return []
	return [spot, best_lane, best_i]


## Every item on belts as [tile, lane, offset, ItemDef], for saving. `offset`
## counts from the start of `tile` along its line; it is over 255 for items
## underground, which are listed under their entrance.
func all_items() -> Array:
	return all_items_from(lines())


## Total items on all belts.
func item_count() -> int:
	var n := 0
	for line in lines():
		n += line.item_count()
	return n


## Removes every item from every belt.
func clear_items() -> void:
	for line in lines():
		for lane in line.lanes:
			lane.clear()


func tick(_world: World) -> void:
	_refresh()
	# _lines is ordered downstream-first, so space frees up before the
	# line behind tries to hand an item over: belts stay packed across joins.
	for line in _lines:
		line.tick()
	for s in _splitters:
		s.route()


func _refresh() -> void:
	if not _dirty:
		return
	_dirty = false
	var carried := all_items_from(_lines)
	_rebuild_lines()
	for c: Array in carried:
		var spot: Spot = _spots.get(c[0])
		if spot:
			var lane := spot.line.lanes[c[1]]
			var pos: int = spot.index * BeltLane.UNITS_PER_TILE + c[2]
			# An item waiting at a hand-over that no longer exists backs off onto the belt.
			if not lane._accept(c[3], pos):
				lane._accept(c[3], mini(pos, lane.length - lane.end_margin))


## Like all_items() but for a given set of (possibly stale) lines.
static func all_items_from(lines: Array[BeltLine]) -> Array:
	var out := []
	for line in lines:
		for lane_idx in 2:
			var lane := line.lanes[lane_idx]
			var p := lane.positions()
			for i in p.size():
				@warning_ignore("integer_division")
				var tile_idx := mini(p[i] / BeltLane.UNITS_PER_TILE, line.tiles.size() - 1)
				while tile_idx > 0 and line.hidden[tile_idx]:
					tile_idx -= 1
				out.append([line.tiles[tile_idx], lane_idx, p[i] - tile_idx * BeltLane.UNITS_PER_TILE, lane.items[i]])
	return out


## Pairs underpasses into tunnels. Returns entrance tile -> exit tile.
static func pair_underpasses(underpasses: Array[PlacedBuilding]) -> Dictionary[Vector2i, Vector2i]:
	# Group by direction and by the row/column they sit on.
	var groups := {}
	for b in underpasses:
		var v := Facing.to_vector(b.facing)
		var key := [b.facing, b.origin.y if v.x != 0 else b.origin.x, b.def]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(b)
	var out: Dictionary[Vector2i, Vector2i] = {}
	for key: Array in groups:
		var list: Array = groups[key]
		var v := Facing.to_vector(key[0])
		# Upstream first: sort by distance along the direction of travel.
		list.sort_custom(func(a: PlacedBuilding, b: PlacedBuilding) -> bool:
			return _along(a.origin, v) < _along(b.origin, v))
		var pending: PlacedBuilding = null
		for b: PlacedBuilding in list:
			if pending and _along(b.origin - pending.origin, v) <= pending.def.underground_reach:
				out[pending.origin] = b.origin
				pending = null
			else:
				pending = b
	return out


## Integer dot product: how far `p` lies along direction `v`.
static func _along(p: Vector2i, v: Vector2i) -> int:
	return p.x * v.x + p.y * v.y


func _rebuild_lines() -> void:
	_lines.clear()
	_spots.clear()
	_belts.clear()
	var underpasses: Array[PlacedBuilding] = []
	for b: PlacedBuilding in _grid.buildings.values():
		if b.def.is_belt():
			for t in b.tiles():
				_belts[t] = b
			if b.def.is_underpass():
				underpasses.append(b)
	_tunnels = pair_underpasses(underpasses)
	_tunnel_back.clear()
	for e: Vector2i in _tunnels:
		_tunnel_back[_tunnels[e]] = e
	# A line starts at every belt that nothing feeds straight from behind.
	# Sorted so lines always come out in the same order (determinism).
	var starts: Array[Vector2i] = []
	for tile: Vector2i in _belts:
		if _tunnel_back.has(tile):
			continue  # Reached through its tunnel.
		if not _feeds_straight(tile - Facing.to_vector(_belts[tile].facing), tile):
			starts.append(tile)
	starts.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var built: Array[BeltLine] = []
	for start in starts:
		var b := _belts[start]
		var step := Facing.to_vector(b.facing)
		var run: Array[Vector2i] = [start]
		var hidden: Array[bool] = [false]
		var t := start
		var spans: Array[Vector2i] = []
		var half := BeltLane.UNITS_PER_TILE >> 1
		while true:
			if _tunnels.has(t):
				var exit := _tunnels[t]
				var from_idx := run.size() - 1
				spans.append(Vector2i(from_idx * BeltLane.UNITS_PER_TILE + half,
						(from_idx + _along(exit - t, step)) * BeltLane.UNITS_PER_TILE + half))
				while t + step != exit:
					t += step
					run.append(t)
					hidden.append(true)
				t = exit
			elif _feeds_straight(t, t + step):
				t += step
			else:
				break
			run.append(t)
			hidden.append(false)
		var line := BeltLine.new(run, b.facing, b.def.belt_units_per_tick())
		line.hidden = hidden
		line.underground = spans
		if not b.def.is_underpass():
			var side_feeders := _side_feeders(start)
			if side_feeders.size() == 1:
				line.curve_from = _belts[side_feeders[0]].facing
		built.append(line)
		for i in run.size():
			if not hidden[i]:
				_spots[run[i]] = Spot.new(line, i)
	# Link each line's end to whatever it feeds.
	for line in built:
		var end := line.tiles[line.tiles.size() - 1]
		var target_tile := end + Facing.to_vector(line.facing)
		var target: Spot = _spots.get(target_tile)
		if target == null or not _feeds_into(end, target_tile):
			line.link(null, -1, 0)
		elif target.index == 0 and (target.line.facing == line.facing or target.line.curve_from == line.facing):
			line.link(target.line, -1, 0)  # Straight join (belt type changes) or into a curve.
		else:
			# Side-loading: everything goes onto the target's lane nearest this belt.
			var tf := Vector2(Facing.to_vector(target.line.facing))
			var target_left := Vector2i(Vector2(tf.y, -tf.x))
			var lane := BeltLine.LEFT if end == target_tile + target_left else BeltLine.RIGHT
			line.link(target.line, lane, target.index * BeltLane.UNITS_PER_TILE + (BeltLane.UNITS_PER_TILE >> 1))
	_build_splitters()
	_lines = _downstream_first(built)


func _build_splitters() -> void:
	_splitters.clear()
	var seen := {}
	for tile: Vector2i in _belts:
		var b := _belts[tile]
		if not b.def.splitter or seen.has(b.uid):
			continue
		seen[b.uid] = true
		var sp := Splitter.new()
		sp.facing = b.facing
		sp.halves = b.tiles()
		var f := Facing.to_vector(b.facing)
		for i in 2:
			var inside: Spot = _spots.get(sp.halves[i])
			if inside and inside.index == inside.line.tiles.size() - 1:
				sp.inputs[i] = inside.line
				inside.line.router = sp
				for lane in inside.line.lanes:
					lane.end_margin = 0
			var out: Spot = _spots.get(sp.halves[i] + f)
			if out and out.index == 0 and out.line.facing == b.facing and not out.line.is_curve():
				sp.outputs[i] = out.line
		# For tick ordering only: inputs come after an output.
		for i in 2:
			if sp.inputs[i]:
				sp.inputs[i].next = sp.outputs[0] if sp.outputs[0] else sp.outputs[1]
		_splitters.append(sp)
	# Keep a stable order for determinism.
	_splitters.sort_custom(func(a: Splitter, b: Splitter) -> bool:
		return a.halves[0].y < b.halves[0].y or (a.halves[0].y == b.halves[0].y and a.halves[0].x < b.halves[0].x))


## Orders lines so each comes before the line that feeds it (where loops allow).
static func _downstream_first(lines: Array[BeltLine]) -> Array[BeltLine]:
	var out: Array[BeltLine] = []
	var seen := {}
	for line in lines:
		var chain: Array[BeltLine] = []
		var l := line
		while l and not seen.has(l):
			seen[l] = true
			chain.append(l)
			l = l.next
		chain.reverse()
		out.append_array(chain)
	return out


## True if the belt at `from` points into the tile `to` and `to` holds a belt
## that isn't facing straight back at it. Underpass entrances send items into
## their tunnel instead, and exits only take items from their tunnel.
func _feeds_into(from: Vector2i, to: Vector2i) -> bool:
	if not _belts.has(from) or not _belts.has(to):
		return false
	var a := _belts[from]
	var b := _belts[to]
	if from + Facing.to_vector(a.facing) != to or b.facing == Facing.turn(a.facing, 2):
		return false
	if a.def.splitter and a != b:
		return false  # Splitters pass items on themselves.
	if b.def.splitter and a.facing != b.facing:
		return false  # Splitters only take items from straight behind.
	if a.def.is_underpass() and not _tunnel_back.has(from):
		return false  # Entrances (paired or not) send items down, not out the front.
	if b.def.is_underpass() and _tunnel_back.has(to) and b.facing == a.facing:
		return false  # The back of an exit is its tunnel.
	return true


## True if the belt at `from` carries straight on into a same-type belt at `to`.
func _feeds_straight(from: Vector2i, to: Vector2i) -> bool:
	return _feeds_into(from, to) and _belts[from].facing == _belts[to].facing and _belts[from].def.belt_speed == _belts[to].def.belt_speed


## Tiles of belts that feed `tile` from its left or right side.
func _side_feeders(tile: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var f := _belts[tile].facing
	for side in [Facing.turn(f, 1), Facing.turn(f, -1)]:
		var from: Vector2i = tile + Facing.to_vector(side)
		if _feeds_into(from, tile):
			out.append(from)
	return out
