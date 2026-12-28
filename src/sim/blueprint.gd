class_name Blueprint
extends RefCounted
## A copied group of buildings, to stamp down again elsewhere: each one's kind,
## place in the group, facing and setting (recipe, source item, crop, plane
## town or truck destination).
##
## `capture` copies every player-built building that touches a rectangle of
## tiles; `rotated` turns the whole group a quarter turn; `place` builds what
## fits through World.place, so the usual rules and prices apply, then pastes
## each setting through BuildingSettings. Contents, fields and trains are not
## copied.

## One building in the group.
class Entry:
	extends RefCounted
	## What to build.
	var def: BuildingDef
	## Its top-left tile, counted from the group's top-left tile.
	var offset: Vector2i
	## One of the Facing constants.
	var facing: int
	## Its copied setting, or null when it has none.
	var settings: BuildingSettings
	## A truck stop sending trucks to another stop in the same group: that
	## stop's index in `entries`, so the copy sends to the copy. Else -1.
	var truck_to := -1

	## Footprint in tiles at its facing.
	func size() -> Vector2i:
		return def.footprint(facing)


## What a `place` did.
class Result:
	extends RefCounted
	## Buildings that went up.
	var placed: Array[PlacedBuilding] = []
	## Entries that didn't fit (taken, water, fields, not researched).
	var blocked := 0
	## Entries that fit but money ran out for.
	var unaffordable := 0
	## Money spent.
	var spent := 0


## The buildings, in the order they were built originally.
var entries: Array[Entry] = []
## The group's width and height in tiles.
var size := Vector2i.ZERO
## Where the group's top-left tile was when it was copied.
var source := Vector2i.ZERO


## Copies every player-built building that touches `area` (tiles). Returns
## null if there is none. The group's box shrinks to the buildings found.
static func capture(world: World, area: Rect2i) -> Blueprint:
	var found: Array[PlacedBuilding] = []
	for b: PlacedBuilding in world.buildings.buildings.values():
		if not b.def.player_built or b.def.train_part != &"":
			continue
		if Rect2i(b.origin, b.size()).intersects(area):
			found.append(b)
	if found.is_empty():
		return null
	found.sort_custom(func(a: PlacedBuilding, c: PlacedBuilding) -> bool: return a.uid < c.uid)
	var box := Rect2i(found[0].origin, found[0].size())
	for b in found:
		box = box.merge(Rect2i(b.origin, b.size()))
	var bp := Blueprint.new()
	bp.size = box.size
	bp.source = box.position
	var index_of: Dictionary[int, int] = {}
	for b in found:
		var e := Entry.new()
		e.def = b.def
		e.offset = b.origin - box.position
		e.facing = b.facing
		e.settings = BuildingSettings.copy_from(world, b)
		index_of[b.uid] = bp.entries.size()
		bp.entries.append(e)
	# Trucks sent to a stop inside the group go to that stop's copy.
	for e in bp.entries:
		if e.settings and BuildingSettings.kind_of(e.def) == &"truck" and e.settings.setting != &"":
			var to := int(String(e.settings.setting))
			if index_of.has(to):
				e.truck_to = index_of[to]
	return bp


## A copy turned `steps` quarter turns clockwise (negative: anticlockwise).
func rotated(steps: int) -> Blueprint:
	var bp := self
	for i in posmod(steps, 4):
		bp = bp._turned_once()
	return bp if bp != self else _copy()


func _turned_once() -> Blueprint:
	var bp := Blueprint.new()
	bp.size = Vector2i(size.y, size.x)
	for e in entries:
		var t := _copy_entry(e)
		if e.def.rotatable:
			t.facing = Facing.turn(e.facing)
		# Turn the footprint's middle (in half tiles, so it stays whole):
		# clockwise, (x, y) in a W x H box goes to (H - y, x).
		var mid2 := e.offset * 2 + e.size()
		var new_mid2 := Vector2i(size.y * 2 - mid2.y, mid2.x)
		t.offset = (new_mid2 - t.size()) / 2
		bp.entries.append(t)
	return bp


func _copy() -> Blueprint:
	var bp := Blueprint.new()
	bp.size = size
	for e in entries:
		bp.entries.append(_copy_entry(e))
	return bp


static func _copy_entry(e: Entry) -> Entry:
	var t := Entry.new()
	t.def = e.def
	t.offset = e.offset
	t.facing = e.facing
	t.settings = e.settings
	t.truck_to = e.truck_to
	return t


## What building it all would cost.
func total_price() -> int:
	var sum := 0
	for e in entries:
		sum += e.def.price
	return sum


## True if entry `i` would fit with the group's top-left tile at `origin`
## (ignoring money and the other entries).
func fits(world: World, i: int, origin: Vector2i) -> bool:
	var e := entries[i]
	return world.can_place(e.def, origin + e.offset, e.facing)


## Builds every entry that fits and can be paid for, with the group's top-left
## tile at `origin`, and gives each its copied setting.
func place(world: World, origin: Vector2i) -> Result:
	var res := Result.new()
	var built: Array[PlacedBuilding] = []
	built.resize(entries.size())
	for i in entries.size():
		var e := entries[i]
		var at := origin + e.offset
		if not world.can_place(e.def, at, e.facing):
			res.blocked += 1
			continue
		if not world.economy.can_afford(e.def.price):
			res.unaffordable += 1
			continue
		var b := world.place(e.def, at, e.facing)
		if b == null:
			res.blocked += 1
			continue
		res.spent += e.def.price
		built[i] = b
		res.placed.append(b)
	for i in entries.size():
		var e := entries[i]
		var b := built[i]
		if b == null or e.settings == null:
			continue
		if e.truck_to >= 0:
			var to := built[e.truck_to]
			# A copied stop whose partner didn't go up waits rather than
			# delivering to the original.
			world.trucks.set_destination(b, to)
		else:
			e.settings.paste(world, b)
	return res


## A short line for the player, e.g. "12 buildings, 9×6 tiles, $1,240".
func describe() -> String:
	return "%d building%s, %d×%d tiles, $%s" % [entries.size(), "" if entries.size() == 1 else "s",
			size.x, size.y, _money(total_price())]


static func _money(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out
