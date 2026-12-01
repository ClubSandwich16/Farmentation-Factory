class_name BeltView
extends Node2D
## Draws what moves on belts: scrolling chevrons on the belt bed and the
## items on each lane. Redraws every frame; only lines on screen are drawn.
## (The belt beds themselves are static and drawn by BuildingsView.)

const CHEVRON := Color(1, 1, 1, 0.16)
const ITEM_RADIUS := 3.6
const ITEM_OUTLINE := Color(0, 0, 0, 0.45)

var _world: World
var _runner: SimRunner


## Starts drawing the belts of `world`, using `runner` for smooth timing.
func setup(world: World, runner: SimRunner) -> void:
	_world = world
	_runner = runner


func _process(_delta: float) -> void:
	queue_redraw()


func _visible_world_rect() -> Rect2:
	var cam := get_viewport().get_camera_2d()
	var size := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - size * 0.5, size).grow(TileGrid.TILE_SIZE)


func _draw() -> void:
	if _world == null:
		return
	var view := _visible_world_rect()
	var ts := float(TileGrid.TILE_SIZE)
	var u := float(BeltLane.UNITS_PER_TILE)
	# Belt-surface scroll, in units, shared by all belts of the same speed.
	var t := float(_world.tick) + (_runner.clock.alpha() if not _runner.clock.paused else 0.0)
	for line in _world.belts.lines():
		var first := TileGrid.tile_to_world(line.tiles[0])
		var last := TileGrid.tile_to_world(line.tiles[-1])
		var bounds := Rect2(first, Vector2(ts, ts)).merge(Rect2(last, Vector2(ts, ts)))
		if not view.intersects(bounds):
			continue
		# Two chevrons per tile, sliding forward with the belt.
		var phase := fmod(t * line.speed, u / 2.0)
		var total := line.tiles.size() * u
		var d := phase
		while d < total:
			if line.is_hidden_at(d):
				d += u / 2.0
				continue
			var p := (line.world_position(BeltLine.LEFT, d) + line.world_position(BeltLine.RIGHT, d)) * 0.5
			BuildingPainter.draw_chevron_dir(self, p, line.direction_at(d), CHEVRON, 8.0)
			d += u / 2.0
		for lane_idx in 2:
			var lane := line.lanes[lane_idx]
			var pos := lane.positions()
			for i in pos.size():
				if not line.underground.is_empty() and line.is_hidden_at(pos[i]):
					continue
				var p := line.world_position(lane_idx, pos[i])
				draw_circle(p, ITEM_RADIUS + 1.0, ITEM_OUTLINE)
				draw_circle(p, ITEM_RADIUS, lane.items[i].color)
