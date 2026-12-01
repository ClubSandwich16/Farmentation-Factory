class_name TestItemTool
extends Node
## Testing aid until chests and item sources exist: hold I over a belt to
## drop items onto the lane under the mouse, cycling through every item.

@export var controller: BuildController

var _world: World
var _next := 0


## Lets the tool drop items onto `world`'s belts.
func setup(world: World) -> void:
	_world = world


func _unhandled_input(event: InputEvent) -> void:
	# allow_echo: holding the key keeps dropping items.
	if _world == null or not event.is_action_pressed("drop_test_item", true):
		return
	get_viewport().set_input_as_handled()
	var mouse := controller.get_global_mouse_position()
	var tile := TileGrid.world_to_tile(mouse)
	var spot := _world.belts.spot_at(tile)
	if spot == null or _world.data.items.is_empty():
		return
	var lane := spot.line.lane_at(mouse)
	var offset := spot.line.distance_along(mouse) - spot.index * BeltLane.UNITS_PER_TILE
	var item := _world.data.items[_next % _world.data.items.size()]
	if _world.belts.add_item(tile, lane, item, clampi(offset, 32, BeltLane.UNITS_PER_TILE - 32)):
		_next += 1
