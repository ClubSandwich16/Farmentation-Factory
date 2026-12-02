class_name Player
extends SimSystem
## The farmer: walks the land, carries the inventory (the World's pockets)
## and crafts simple things by hand.
##
## Movement runs on sim ticks like everything else, so it pauses with the
## game. The view sets `move_input` from the keys each frame; the sim turns
## it into movement, stopping at water and solid buildings (belts and
## underpasses can be walked over).
##
## Hand crafting is a queue: queuing a recipe takes its ingredients at once
## (so they can't be spent twice), and each craft's products go into the
## inventory when its time is up. Cancelling gives the ingredients back.

## Emitted when a hand craft finishes.
signal crafted(recipe: RecipeDef)
## Emitted when the craft queue changes (added, finished, cancelled).
signal queue_changed

## Walking speed, tiles per game second.
const SPEED := 5.5
## Half the width of the farmer's footprint, in world pixels.
const RADIUS := 9.0
## How far (in tiles, centre to centre) hands can reach to gather, harvest,
## till or plant.
const REACH := 9.0
## Hand crafting is this much slower than a workbench.
const HAND_SPEED := 0.5
## Current stats (the consts above, raised by contract upgrades).
var speed := SPEED
var reach := REACH
var hand_speed := HAND_SPEED

## Most crafts that can wait in the queue.
const MAX_QUEUE := 50

## Where the farmer stands, in world pixels.
var position := Vector2(TileGrid.TILE_SIZE * 0.5, TileGrid.TILE_SIZE * 0.5)
## Which way the farmer last walked (unit vector), for drawing.
var facing := Vector2.DOWN
## Direction the player wants to walk (set by input each frame; length <= 1).
var move_input := Vector2.ZERO
## True if the farmer moved during the last tick.
var moving := false
## What the farmer carries (the World's pockets).
var inventory: Inventory
## Queued hand crafts, first one in progress.
var queue: Array[RecipeDef] = []
## Ticks of work done on the first craft in the queue.
var craft_progress := 0


func _init(p_inventory: Inventory) -> void:
	inventory = p_inventory


## The tile the farmer stands on.
func tile() -> Vector2i:
	return TileGrid.world_to_tile(position)


## True if `tile` is close enough to work on by hand.
func can_reach(t: Vector2i) -> bool:
	return position.distance_to(TileGrid.tile_center(t)) <= reach * TileGrid.TILE_SIZE


## Moves the farmer to a world position directly (loading, testing).
func teleport(p: Vector2) -> void:
	position = p


## Ticks one hand craft of `recipe` takes.
## Ticks this farmer takes to hand-craft `recipe` (with upgrades).
func my_craft_ticks(recipe: RecipeDef) -> int:
	return maxi(1, ceili(recipe.ticks() / hand_speed))


static func craft_ticks(recipe: RecipeDef) -> int:
	return maxi(1, ceili(recipe.ticks() / HAND_SPEED))


## How many of `recipe` the inventory has ingredients for right now.
func can_craft_count(recipe: RecipeDef) -> int:
	var n := 1 << 30
	for a in recipe.inputs:
		@warning_ignore("integer_division")
		n = mini(n, inventory.count(a.item) / a.amount)
	return n if not recipe.inputs.is_empty() else 0


## Queues up to `count` crafts of `recipe`, taking the ingredients now.
## Returns how many were queued.
func queue_craft(recipe: RecipeDef, count: int = 1) -> int:
	var n := mini(mini(count, can_craft_count(recipe)), MAX_QUEUE - queue.size())
	for i in n:
		for a in recipe.inputs:
			inventory.remove(a.item, a.amount)
		queue.append(recipe)
	if n > 0:
		queue_changed.emit()
	return n


## Cancels the craft at `index` in the queue and gives its ingredients back.
## Returns false if there's nothing there or no room for the ingredients.
func cancel_craft(index: int) -> bool:
	if index < 0 or index >= queue.size():
		return false
	var recipe := queue[index]
	for a in recipe.inputs:
		if inventory.space_for(a.item) < a.amount:
			return false
	for a in recipe.inputs:
		inventory.insert(a.item, a.amount)
	queue.remove_at(index)
	if index == 0:
		craft_progress = 0
	queue_changed.emit()
	return true


## How far the current craft is, 0..1.
func craft_fraction() -> float:
	return 0.0 if queue.is_empty() else float(craft_progress) / my_craft_ticks(queue[0])


func tick(world: World) -> void:
	_walk(world)
	_craft()


func _walk(world: World) -> void:
	moving = false
	if move_input == Vector2.ZERO:
		return
	var dir := move_input.limit_length(1.0)
	facing = dir.normalized()
	var step := dir * speed * TileGrid.TILE_SIZE * SimClock.TICK_SECONDS
	# Move one axis at a time so the farmer slides along walls.
	var start := position
	for axis in 2:
		var next := position
		next[axis] += step[axis]
		if not _blocked(world, position, next):
			position = next
	moving = position != start


## True if moving from `from` to `to` would walk into something solid. Tiles
## the farmer already overlaps don't count, so they can always walk out of a
## building that was put down on top of them.
func _blocked(world: World, from: Vector2, to: Vector2) -> bool:
	var before := _overlapped(from)
	for t in _overlapped(to):
		if not before.has(t) and world.blocks_walking(t):
			return true
	return false


func _overlapped(p: Vector2) -> Array[Vector2i]:
	var a := TileGrid.world_to_tile(p - Vector2(RADIUS, RADIUS))
	var b := TileGrid.world_to_tile(p + Vector2(RADIUS, RADIUS) - Vector2(0.001, 0.001))
	var out: Array[Vector2i] = []
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			out.append(Vector2i(x, y))
	return out


func _craft() -> void:
	if queue.is_empty():
		return
	var recipe := queue[0]
	if craft_progress < my_craft_ticks(recipe):
		craft_progress += 1
	if craft_progress < my_craft_ticks(recipe):
		return
	# Done: wait (stalled) until the products fit.
	for a in recipe.outputs:
		if inventory.space_for(a.item) < a.amount:
			return
	for a in recipe.outputs:
		inventory.insert(a.item, a.amount)
	queue.remove_at(0)
	craft_progress = 0
	crafted.emit(recipe)
	queue_changed.emit()
