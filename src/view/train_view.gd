class_name TrainView
extends Node2D
## Draws the trains: each car placed along the track it covers, so it bends
## round curves and follows its train.

var _world: World


## Starts drawing `world`'s trains.
func setup(world: World) -> void:
	_world = world


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	var ts := float(TileGrid.TILE_SIZE)
	var trains := _world.trains
	for t in trains.trains:
		for i in t.cars.size():
			var c := t.cars[i]
			var mid := i * TrainSystem.CAR_LENGTH + TrainSystem.CAR_LENGTH * 0.5
			var front: Vector2 = trains.point_at(t, mid - 0.8)[0]
			var back: Vector2 = trains.point_at(t, mid + 0.8)[0]
			var dir := (front - back).normalized() if front != back else Vector2.RIGHT
			BuildingPainter.draw_car(self, c.def, (front + back) * 0.5, dir, ts, Color.WHITE, c.cargo.inventory if c.cargo else null)
