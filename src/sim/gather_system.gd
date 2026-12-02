class_name GatherSystem
extends SimSystem
## Gathering resources by hand: while the player holds the mouse on a
## deposit within the farmer's reach (trees, stone, clay), one item comes off it every
## DepositDef.gather_time game seconds and goes into their pockets. Runs on
## game ticks, so it pauses and speeds up with the game.

## Emitted each time an item is gathered.
signal gathered(tile: Vector2i, item: ItemDef)
## Emitted when gathering stops on its own (deposit used up, pockets full).
signal stopped(reason: String)

## The tile being worked, or null when not gathering.
## Gathering speed (1 = normal; contract upgrades raise it).
var speed := 1.0
var target: Variant = null
## Ticks of work done toward the next item.
var progress := 0


## Starts (or moves) gathering to `tile`. Returns false if there's nothing
## to gather there or it's out of the farmer's reach. Moving to another tile
## starts its work from zero.
func start(world: World, tile: Vector2i) -> bool:
	if world.terrain.deposit_at(tile) == Terrain.Deposit.NONE or not world.player.can_reach(tile):
		stop()
		return false
	if target != tile:
		target = tile
		progress = 0
	return true


## Stops gathering.
func stop() -> void:
	target = null
	progress = 0


## Ticks one item from the target's deposit takes to gather.
static func ticks_for(def: DepositDef) -> int:
	return maxi(1, ceili(def.gather_time / SimClock.TICK_SECONDS))


## How far the next item is, 0..1 (0 when idle).
func fraction(world: World) -> float:
	if target == null:
		return 0.0
	var def := world.data.deposit(world.terrain.deposit_at(target))
	return float(progress) / ceili(ticks_for(def) / speed) if def else 0.0


func tick(world: World) -> void:
	if target == null:
		return
	var tile: Vector2i = target
	var def := world.data.deposit(world.terrain.deposit_at(tile))
	if def == null:
		stop()
		return
	if not world.player.can_reach(tile):
		stop()
		stopped.emit("Too far away: walk closer")
		return
	progress += 1
	if progress < ceili(ticks_for(def) / speed):
		return
	progress = 0
	if world.pockets.insert(def.item, 1) < 1:
		stop()
		stopped.emit("Pockets are full")
		return
	world.terrain.take(tile, 1)
	gathered.emit(tile, def.item)
	if world.terrain.deposit_at(tile) == Terrain.Deposit.NONE:
		stop()
		stopped.emit("%s used up" % def.display_name)
