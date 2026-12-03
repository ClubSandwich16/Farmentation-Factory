class_name TrainView
extends Node2D
## Draws the trains: each car placed along the track it covers, so it bends
## round curves and follows its train.

const GO := Color(0.3, 0.95, 0.4)
const HALT := Color(1.0, 0.25, 0.2)

var _world: World
var _signals: Array[PlacedBuilding] = []


## Starts drawing `world`'s trains.
func setup(world: World) -> void:
	_world = world
	world.buildings.changed.connect(_collect_signals)
	_collect_signals()


func _collect_signals() -> void:
	_signals.clear()
	for b: PlacedBuilding in _world.buildings.buildings.values():
		if b.def.rail_signal != &"":
			_signals.append(b)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	var ts := float(TileGrid.TILE_SIZE)
	var trains := _world.trains
	# Signal lamps: red if a train is in a block the signal guards.
	var rails := _world.rails
	for sg in _signals:
		var rt: Variant = rails.signal_rail(sg)
		var lamp := TileGrid.tile_center(sg.origin) - Vector2(0, ts * 0.08)
		var col := Color(0.4, 0.4, 0.4)
		if rt != null:
			col = GO
			for f in 4:
				var b := rails.block_of(rt + Facing.to_vector(f))
				if b >= 0 and trains.block_claimed(b):
					col = HALT
		draw_circle(lamp, ts * 0.13, col)
		draw_circle(lamp - Vector2(ts * 0.04, ts * 0.04), ts * 0.04, Color(1, 1, 1, 0.6))
		if sg.def.rail_signal == &"chain":
			draw_arc(lamp, ts * 0.2, 0, TAU, 20, Color(0.5, 0.7, 1.0), 2.0)
	# Station names above their signs.
	var font := ThemeDB.fallback_font
	for st in trains.stations():
		if st.def.goods_yard:
			continue  # The town's name is shown there (TownView).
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
