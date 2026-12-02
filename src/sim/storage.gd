class_name Storage
extends RefCounted
## One place that knows how items go into and come out of buildings, so
## inserters and sources treat chests and machines alike.
##   Chests: anything goes in while there's room; anything comes out.
##   Machines: only the current recipe's ingredients go in (up to two
##   crafts' worth); only finished products come out.


## True if `b` can take one `item` right now.
static func accepts(b: PlacedBuilding, item: ItemDef) -> bool:
	if b.machine:
		var r := b.machine.recipe
		if r == null:
			return false
		for a in r.inputs:
			if a.item == item:
				return b.machine.input.count(item) < a.amount * 2 and b.machine.input.space_for(item) > 0
		return false
	if b.def.contract_board or b.def.lab:
		# Only what the contract or research still needs, counting what's waiting.
		return b.inventory.count(item) < b.wanted.get(item.id, 0) and b.inventory.space_for(item) > 0
	if b.def.field_tool == &"seed_drill":
		# Only seeds of the crop it plants.
		return item.id == b.setting and b.inventory.space_for(item) > 0
	if b.def.field_tool == &"harvester":
		return false  # Its hopper only fills from the field.
	if b.inventory:
		return b.inventory.space_for(item) > 0
	return false


## Puts one `item` into `b`. Returns true if it went in.
static func put(b: PlacedBuilding, item: ItemDef) -> bool:
	if not accepts(b, item):
		return false
	var inv := b.machine.input if b.machine else b.inventory
	return inv.insert(item, 1) == 1


## The item that would come out of `b` next, or null.
static func next_out(b: PlacedBuilding) -> ItemDef:
	if b.def.lab:
		return null  # Labs keep what they're given.
	if b.machine:
		return b.machine.output.first_item()
	if b.inventory:
		return b.inventory.first_item()
	return null


## The first item that could come out of `b` and go into `into`, or null.
static func next_out_for(b: PlacedBuilding, into: PlacedBuilding) -> ItemDef:
	if b.def.lab:
		return null
	var inv := b.machine.output if b.machine else b.inventory
	if inv == null:
		return null
	for pair: Array in inv.summary():
		if accepts(into, pair[0]):
			return pair[0]
	return null


## Takes one `item` out of `b`. Returns true if it came out.
static func take(b: PlacedBuilding, item: ItemDef) -> bool:
	var inv := b.machine.output if b.machine else b.inventory
	return inv != null and inv.remove(item, 1) == 1


## True if `b` stores items at all (chest or machine).
static func holds_items(b: PlacedBuilding) -> bool:
	return b.inventory != null or b.machine != null


## Hand-feeding: moves the current recipe's ingredients from `from` (the
## farmer's pockets) into machine `b`, as much as its input holds (more than an
## inserter would load). Returns how many items went in.
static func fill_from(b: PlacedBuilding, from: Inventory) -> int:
	if b.machine == null or b.machine.recipe == null:
		return 0
	var moved := 0
	for a in b.machine.recipe.inputs:
		var n := mini(from.count(a.item), b.machine.input.space_for(a.item))
		if n > 0:
			b.machine.input.insert(a.item, n)
			from.remove(a.item, n)
			moved += n
	return moved


## Moves what `b` has made (a machine's output, or a chest's contents) into
## `into` as far as it has room. Returns how many items moved.
static func empty_into(b: PlacedBuilding, into: Inventory) -> int:
	if b.def.lab or b.def.contract_board:
		return 0
	var inv := b.machine.output if b.machine else b.inventory
	if inv == null:
		return 0
	var moved := 0
	for pair: Array in inv.summary():
		var item: ItemDef = pair[0]
		var n := mini(pair[1], into.space_for(item))
		if n > 0:
			inv.remove(item, n)
			into.insert(item, n)
			moved += n
	return moved
