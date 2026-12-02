class_name Inventory
extends RefCounted
## A fixed number of slots, each holding one stack of one item.
## Used by chests now, and later by machines and the player.

## Item in each slot, or null when the slot is empty.
var items: Array[ItemDef] = []
## How many of that item each slot holds.
var counts := PackedInt32Array()


func _init(slots: int) -> void:
	items.resize(slots)
	counts.resize(slots)


## Number of slots.
func size() -> int:
	return items.size()


## Changes the number of slots to `slots`. Grows freely; shrinks only by
## dropping empty slots at the end, so nothing is ever lost. Returns the new size.
func resize_slots(slots: int) -> int:
	var n := maxi(slots, 0)
	while n < items.size() and items[items.size() - 1] == null and items.size() > n:
		items.resize(items.size() - 1)
		counts.resize(counts.size() - 1)
	if n > items.size():
		items.resize(n)
		counts.resize(n)
	return items.size()


## How many of `item` are stored in total.
func count(item: ItemDef) -> int:
	var n := 0
	for i in items.size():
		if items[i] == item:
			n += counts[i]
	return n


## Total number of items stored, of any kind.
func total() -> int:
	var n := 0
	for c in counts:
		n += c
	return n


## Number of slots with something in them.
func used_slots() -> int:
	var n := 0
	for it in items:
		if it != null:
			n += 1
	return n


## How many of `item` would still fit.
func space_for(item: ItemDef) -> int:
	var n := 0
	for i in items.size():
		if items[i] == null:
			n += item.stack_size
		elif items[i] == item:
			n += item.stack_size - counts[i]
	return n


## Adds up to `amount` of `item`, topping up existing stacks first, then
## filling empty slots in order. Returns how many went in.
func insert(item: ItemDef, amount: int = 1) -> int:
	var left := amount
	for i in items.size():
		if left == 0:
			break
		if items[i] == item and counts[i] < item.stack_size:
			var add := mini(left, item.stack_size - counts[i])
			counts[i] += add
			left -= add
	for i in items.size():
		if left == 0:
			break
		if items[i] == null:
			var add := mini(left, item.stack_size)
			items[i] = item
			counts[i] = add
			left -= add
	return amount - left


## Takes up to `amount` of `item`, from the last slots first. Returns how many came out.
func remove(item: ItemDef, amount: int = 1) -> int:
	var left := amount
	for i in range(items.size() - 1, -1, -1):
		if left == 0:
			break
		if items[i] == item:
			var take := mini(left, counts[i])
			counts[i] -= take
			left -= take
			if counts[i] == 0:
				items[i] = null
	return amount - left


## The first item found in the slots, or null if empty.
func first_item() -> ItemDef:
	for it in items:
		if it != null:
			return it
	return null


## Totals per item, in the order they first appear: [[ItemDef, count], ...].
func summary() -> Array:
	var order: Array[ItemDef] = []
	var totals := {}
	for i in items.size():
		var it := items[i]
		if it == null:
			continue
		if not totals.has(it):
			order.append(it)
			totals[it] = 0
		totals[it] += counts[i]
	var out := []
	for it in order:
		out.append([it, totals[it]])
	return out


## Empties every slot.
func clear() -> void:
	items.fill(null)
	counts.fill(0)


## Slots as plain data for saving: [[item_id, count], ...] with null for empty.
func to_data() -> Array:
	var out := []
	for i in items.size():
		out.append(null if items[i] == null else [String(items[i].id), counts[i]])
	return out
