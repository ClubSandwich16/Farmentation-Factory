class_name PocketsHud
extends Label
## Bottom-left list of what the farmer is carrying (seeds and harvest).
## Stands in for the inventory bar until the HUD task in M2.

var _world: World


## Starts showing `world`'s pockets.
func setup(world: World) -> void:
	_world = world


func _process(_delta: float) -> void:
	if _world == null:
		return
	var parts := PackedStringArray()
	for pair: Array in _world.pockets.summary():
		parts.append("%s %d" % [pair[0].display_name, pair[1]])
	text = "Pockets:  " + ("empty" if parts.is_empty() else "   ".join(parts))
