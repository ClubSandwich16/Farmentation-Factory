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
	# Station names above their signs.
	var font := ThemeDB.fallback_font
	for st in trains.stations():
		var p := TileGrid.tile_center(st.origin) - Vector2(0, ts * 0.62)
		var text := trains.station_name(st)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_rect(Rect2(p - Vector2(w * 0.5 + 4, 11), Vector2(w + 8, 15)), Color(0, 0, 0, 0.55))
		draw_string(font, p - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
	for t in trains.trains:
		for i in t.cars.size():
			var c := t.cars[i]
			var mid := i * TrainSystem.CAR_LENGTH + TrainSystem.CAR_LENGTH * 0.5
			var front: Vector2 = trains.point_at(t, mid - 0.8)[0]
			var back: Vector2 = trains.point_at(t, mid + 0.8)[0]
			var dir := (front - back).normalized() if front != back else Vector2.RIGHT
			BuildingPainter.draw_car(self, c.def, (front + back) * 0.5, dir, ts, Color.WHITE, c.cargo.inventory if c.cargo else null)
