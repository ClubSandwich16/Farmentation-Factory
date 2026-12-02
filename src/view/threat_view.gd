class_name ThreatView
extends Node2D
## Draws threats: little crawling pests on infested crops (and a sickly
## tint) and the mist of working sprayers. Redrawn every frame, only what's
## on screen.

const BUG := Color(0.18, 0.12, 0.08)
const SICK := Color(0.62, 0.52, 0.16, 0.45)

var _world: World
var _time := 0.0


## Starts drawing `world`'s threats.
func setup(world: World) -> void:
	_world = world


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	var cam := get_viewport().get_camera_2d()
	var vs := get_viewport_rect().size / cam.zoom
	var view := Rect2(cam.get_screen_center_position() - vs * 0.5, vs).grow(TileGrid.TILE_SIZE * 2)
	var ts := float(TileGrid.TILE_SIZE)
	for tile: Vector2i in _world.crops.pests:
		var c := TileGrid.tile_center(tile)
		if not view.has_point(c):
			continue
		draw_rect(Rect2(TileGrid.tile_to_world(tile), Vector2(ts, ts)), SICK)
		for k in 3:
			var ph := _time * 1.5 + k * 2.1 + tile.x * 0.7 + tile.y * 1.3
			var p := c + Vector2(cos(ph), sin(ph * 1.3)) * ts * 0.28
			draw_circle(p, 2.2, BUG)
	# Sprayer mist.
	for b: PlacedBuilding in _world.threats.sprayers:
		var c := TileGrid.tile_center(b.origin)
		if b.phase == 1 and view.has_point(c):
			var r := b.def.defense_radius * ts
			var t := fmod(_time * 0.6, 1.0)
			draw_arc(c, ts * 0.5 + t * r, 0, TAU, 40, Color(0.5, 0.95, 0.6, 0.45 * (1.0 - t)), 2.0)
