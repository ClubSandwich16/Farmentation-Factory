class_name BeltLane
extends RefCounted
## One lane of a belt line: items in a row, stored as gaps rather than
## positions so a tick only has to touch the first gap that can still shrink.
##
## Distances are whole "units" (UNITS_PER_TILE per tile) so movement is exact
## and the same on every machine. `items[0]` is the front item (furthest
## along); `gaps[0]` is its distance from the end of the lane, and `gaps[i]`
## is the distance from item i-1 back to item i.

const UNITS_PER_TILE := 256
## Centre-to-centre distance between neighbours: 4 items per lane per tile.
const ITEM_SPACING := 64
## The front item stops this far before the lane's end so it sits on the belt.
const END_MARGIN := 32 ## Half of ITEM_SPACING.

## Total length in units.
var length: int
var items: Array[ItemDef] = []
var gaps := PackedInt32Array()

## How close the front item may get to the lane's end. END_MARGIN for a lane
## that ends in nothing; 0 for a lane that hands items on to another lane, so
## items wait right at the hand-over point.
var end_margin := END_MARGIN

## Items in front of this index are packed against the end and can't move,
## so ticks skip them. Reset whenever items are added or removed.
var _first_movable := 0


func _init(p_length: int) -> void:
	length = p_length


## Number of items on the lane.
func count() -> int:
	return items.size()


## Distance of each item from the start of the lane, front item first.
func positions() -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(items.size())
	var from_end := 0
	for i in items.size():
		from_end += gaps[i]
		out[i] = length - from_end
	return out


## Puts `item` at `pos` units from the lane start if there's room.
## Returns false if it would overlap a neighbour or hang off an end.
func insert(item: ItemDef, pos: int) -> bool:
	if pos < END_MARGIN:
		return false
	return _accept(item, pos)


## Like insert(), but allows the very start of the lane: used when an item
## arrives from the lane before it.
func _accept(item: ItemDef, pos: int) -> bool:
	if pos < 0 or pos > length - end_margin:
		return false
	var p := positions()
	# Find the slot: p is in descending order (front first).
	var idx := 0
	while idx < p.size() and p[idx] > pos:
		idx += 1
	if idx > 0 and p[idx - 1] - pos < ITEM_SPACING:
		return false
	if idx < p.size() and pos - p[idx] < ITEM_SPACING:
		return false
	var ahead := length if idx == 0 else p[idx - 1]
	items.insert(idx, item)
	gaps.insert(idx, ahead - pos)
	if idx + 1 < gaps.size():
		gaps[idx + 1] = pos - p[idx]
	_first_movable = 0
	return true


## Takes out the item at index `i` (0 = front) and returns it.
func remove_at(i: int) -> ItemDef:
	var item := items[i]
	if i + 1 < gaps.size():
		gaps[i + 1] += gaps[i]
	items.remove_at(i)
	gaps.remove_at(i)
	_first_movable = 0
	return item


## Moves everything that isn't blocked forward by `move` units.
## With a `target`, the front item is handed to it on reaching this lane's
## end: at the start of `target` (plus any overshoot) when `target_pos` is
## negative, or at exactly `target_pos` (side-loading). At most one item
## crosses per tick; if the target has no room, the item waits at the end.
func tick(move: int, target: BeltLane = null, target_pos: int = -1) -> void:
	if target and not items.is_empty() and gaps[0] <= move:
		var at := move - gaps[0] if target_pos < 0 else target_pos
		if target._accept(items[0], at):
			var handed := gaps[0]
			items.remove_at(0)
			gaps.remove_at(0)
			if not gaps.is_empty():
				gaps[0] += handed
			_first_movable = 0
	var left := move
	var i := _first_movable
	while i < gaps.size() and left > 0:
		var slack := gaps[i] - (end_margin if i == 0 else ITEM_SPACING)
		if slack > 0:
			var d := mini(left, slack)
			gaps[i] -= d
			left -= d
			if gaps[i] - (end_margin if i == 0 else ITEM_SPACING) > 0:
				break
		if i == _first_movable:
			# This gap is closed until something leaves, so later ticks can start behind it.
			_first_movable = i + 1
		i += 1


## Removes every item.
func clear() -> void:
	items.clear()
	gaps.clear()
	_first_movable = 0
