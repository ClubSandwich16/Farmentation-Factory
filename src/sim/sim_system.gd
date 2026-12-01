class_name SimSystem
extends RefCounted
## Base for one part of the simulation that updates every tick (belts,
## machines, crops...). Add it with `World.add_system()`; systems run in the
## order they were added.


## Advances this system by one fixed tick of SimClock.TICK_SECONDS.
func tick(_world: World) -> void:
	pass
