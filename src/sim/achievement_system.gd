class_name AchievementSystem
extends SimSystem
## Watches the world and unlocks achievements when their goals are met.
##
## Unlocks belong to the player, not to a save, so the view keeps them (on
## this computer and on Steam) and passes them in with `unlocked`.

## Emitted once when an achievement is earned.
signal earned(a: AchievementDef)

const CHECK_EVERY := 60

var all: Array[AchievementDef] = []
## Ids already unlocked.
var unlocked: Dictionary[StringName, bool] = {}


func _init(list: AchievementList) -> void:
	if list:
		all = list.achievements


func tick(world: World) -> void:
	if world.tick % CHECK_EVERY != 0:
		return
	check(world)


## Unlocks every achievement whose goal is met now.
func check(world: World) -> void:
	for a in all:
		if not unlocked.has(a.id) and WorldStats.measure(world, a.goal, a.target) >= a.amount:
			unlocked[a.id] = true
			earned.emit(a)
