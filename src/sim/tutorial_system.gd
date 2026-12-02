class_name TutorialSystem
extends SimSystem
## Walks a new player through their first half hour, one step at a time.
##
## Each step has a goal measured from the world (see TutorialStepDef). When it
## is met the next step starts. The player can skip the tutorial at any time.

## Emitted when the step changes or the tutorial ends.
signal changed

const CHECK_EVERY := 10

var steps: Array[TutorialStepDef] = []
## The current step's index; steps.size() means finished.
var index := 0
## False once skipped or finished (or for older saves).
var active := true

var _start_pos := Vector2.ZERO
var _start_harvested := 0
var _need_baseline := true


func _init(tutorial: TutorialDef) -> void:
	if tutorial:
		steps = tutorial.steps
	active = not steps.is_empty()


## The current step, or null when the tutorial isn't running.
func current() -> TutorialStepDef:
	if not active or index >= steps.size():
		return null
	return steps[index]


## How far the current step's goal is (compare with its `amount`).
func progress(world: World) -> int:
	var s := current()
	if s == null:
		return 0
	if _need_baseline:
		_baseline(world)
	match s.goal:
		&"walk":
			return floori(world.player.position.distance_to(_start_pos) / TileGrid.TILE_SIZE)
		&"fields":
			return world.fields.fields.size()
		&"crops":
			return world.crops.crops.size()
		&"item":
			var item := world.data.item(s.target)
			return world.pockets.count(item) if item else 0
		&"harvest":
			return world.crops.harvested - _start_harvested
		&"building":
			var n := 0
			for b: PlacedBuilding in world.buildings.buildings.values():
				if b.def.id == s.target:
					n += 1
			return n
		&"contracts":
			return world.contracts.done
	return 0


## True when the current step's goal is met.
func is_met(world: World) -> bool:
	var s := current()
	return s != null and s.goal != &"end" and progress(world) >= s.amount


func tick(world: World) -> void:
	if not active or world.tick % CHECK_EVERY != 0:
		return
	# Several steps may already be done (e.g. a field tilled early).
	while is_met(world):
		advance()


## Goes to the next step (ending the tutorial after the last).
func advance() -> void:
	if not active:
		return
	index += 1
	_need_baseline = true
	if index >= steps.size():
		active = false
	changed.emit()


## Stops the tutorial for good.
func skip() -> void:
	active = false
	changed.emit()


## Starts again from the first step.
func restart() -> void:
	index = 0
	active = not steps.is_empty()
	_need_baseline = true
	changed.emit()


## Sets the state from a save.
func restore(p_index: int, p_active: bool) -> void:
	index = clampi(p_index, 0, steps.size())
	active = p_active and index < steps.size()
	_need_baseline = true
	changed.emit()


func _baseline(world: World) -> void:
	_need_baseline = false
	_start_pos = world.player.position
	_start_harvested = world.crops.harvested
