class_name GoalHud
extends Label
## Top-centre line showing the active contract and its progress.

var _world: World


## Starts showing `world`'s contracts.
func setup(world: World) -> void:
	_world = world


func _process(_delta: float) -> void:
	if _world == null:
		return
	var c := _world.contracts.active()
	if c == null:
		text = "All contracts done! More arrive with later milestones."
		return
	var parts := PackedStringArray()
	for a in c.requirements:
		parts.append("%s %d/%d" % [a.item.display_name, a.amount - _world.contracts.still_needed(a.item), a.amount])
	text = "Contract %d/%d: %s  ·  %s" % [_world.contracts.done + 1, _world.data.contracts.size(), c.title, "  ".join(parts)]
