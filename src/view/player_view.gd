class_name PlayerView
extends Node2D
## Draws the farmer: a small top-down figure with a straw hat, facing the way
## they last walked, with a little bob while walking. While a hand tool is
## out (hoe, planter) or something is being gathered, a faint ring shows how
## far the farmer can reach.

const SHADOW := Color(0, 0, 0, 0.25)
const SHIRT := Color(0.24, 0.42, 0.68)
const SHIRT_DARK := Color(0.17, 0.30, 0.50)
const HAT := Color(0.90, 0.78, 0.42)
const HAT_BAND := Color(0.55, 0.30, 0.18)
const REACH_RING := Color(1, 1, 1, 0.18)
const OUTLINE := Color(0.12, 0.10, 0.08, 0.85)

var _world: World
var _controller: BuildController
var _walk_time := 0.0


## Starts drawing `world`'s farmer. `controller` tells whether a hand tool is out.
func setup(world: World, controller: BuildController) -> void:
	_world = world
	_controller = controller


func _process(delta: float) -> void:
	if _world == null:
		return
	if _world.player.moving:
		_walk_time += delta
	queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	var p := _world.player
	var zoom := get_viewport().get_camera_2d().zoom.x
	if _controller and (_controller.hoe or _controller.planter or _world.gathering.target != null):
		draw_arc(p.position, Player.REACH * TileGrid.TILE_SIZE, 0, TAU, 96, REACH_RING, 2.0 / zoom)
	var bob := sin(_walk_time * 14.0) * 1.5 if p.moving else 0.0
	var at := p.position + Vector2(0, bob)
	var f := p.facing
	var side := Vector2(-f.y, f.x)
	# Shadow, shoulders, arms swinging, then the hat seen from above.
	draw_circle(p.position + Vector2(3, 5), 14.0, SHADOW)
	var swing := sin(_walk_time * 14.0) * 4.0 if p.moving else 0.0
	draw_circle(at + side * 10.0 + f * swing, 4.5, OUTLINE)
	draw_circle(at - side * 10.0 - f * swing, 4.5, OUTLINE)
	draw_circle(at + side * 10.0 + f * swing, 3.5, SHIRT_DARK)
	draw_circle(at - side * 10.0 - f * swing, 3.5, SHIRT_DARK)
	draw_circle(at, 11.0, OUTLINE)
	draw_circle(at, 10.0, SHIRT)
	# A brim peak shows which way they face.
	draw_colored_polygon(PackedVector2Array([at + f * 16.0, at + f * 8.0 + side * 6.0, at + f * 8.0 - side * 6.0]), HAT.darkened(0.2))
	draw_circle(at - f * 1.0, 12.5, OUTLINE)
	draw_circle(at - f * 1.0, 11.5, HAT)
	draw_arc(at - f * 1.0, 7.0, 0, TAU, 24, HAT_BAND, 2.5)
	draw_circle(at - f * 1.0, 5.5, HAT.lightened(0.15))
