class_name StressLayout
extends RefCounted
## Builds a performance test: stacked rectangular belt loops packed with
## items that circulate forever. Used by the in-game stress test key and by
## the benchmark test.

## Lays `loops` closed belt rectangles of `width` x `height` tiles, stacked
## downward from `origin`, and fills them with items, leaving one slot in
## every `gap_every` empty so the loops keep moving. Returns items added.
static func build(world: World, origin: Vector2i, loops: int = 17, width: int = 40, height: int = 6, gap_every: int = 7) -> int:
	var belt := world.data.building(&"belt")
	for k in loops:
		var o := origin + Vector2i(0, k * (height + 1))
		for x in range(0, width - 1):
			world.buildings.place(belt, o + Vector2i(x, 0), Facing.EAST)
		for y in range(0, height - 1):
			world.buildings.place(belt, o + Vector2i(width - 1, y), Facing.SOUTH)
		for x in range(width - 1, 0, -1):
			world.buildings.place(belt, o + Vector2i(x, height - 1), Facing.WEST)
		for y in range(height - 1, 0, -1):
			world.buildings.place(belt, o + Vector2i(0, y), Facing.NORTH)
	var added := 0
	var slot := 0
	var items := world.data.items
	var region := Rect2i(origin, Vector2i(width, loops * (height + 1)))
	for line in world.belts.lines():
		if not region.has_point(line.tiles[0]):
			continue
		for lane in line.lanes:
			var pos := BeltLane.END_MARGIN
			while pos <= lane.length - BeltLane.END_MARGIN:
				slot += 1
				if slot % gap_every != 0 and lane.insert(items[slot % items.size()], pos):
					added += 1
				pos += BeltLane.ITEM_SPACING
	return added
