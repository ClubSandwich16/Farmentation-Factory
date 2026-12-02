class_name PowerView
extends Node2D
## Draws shaft power moving: water wheels turning, and drive-shaft rods
## between joined parts with marks that slide along while power flows.
## Also a turning arrow on machines being cranked. Redrawn every frame,
## only what's on screen.

const ROD := Color(0.45, 0.33, 0.2)
const MARK := Color(0.95, 0.85, 0.55)
const CRANK := Color(1.0, 0.9, 0.5, 0.9)

var _world: World
var _time := 0.0


## Starts drawing `world`'s power networks.
func setup(world: World) -> void:
	_world = world


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## A wheel: rim, spokes turned by `angle`, paddles on the rim.
static func draw_wheel(ci: CanvasItem, c: Vector2, r: float, angle: float, color: Color) -> void:
	var dark := color.darkened(0.35)
	ci.draw_arc(c, r, 0, TAU, 28, dark, 3.0)
	for k in 6:
		var d := Vector2.RIGHT.rotated(angle + TAU * k / 6.0)
		ci.draw_line(c, c + d * r, color, 2.0)
		ci.draw_line(c + d * r * 0.85 - d.orthogonal() * 3.0, c + d * r * 0.85 + d.orthogonal() * 3.0, dark, 3.0)
	ci.draw_circle(c, r * 0.18, dark)


func _draw() -> void:
	if _world == null:
		return
	var cam := get_viewport().get_camera_2d()
	var vs := get_viewport_rect().size / cam.zoom
	var view := Rect2(cam.get_screen_center_position() - vs * 0.5, vs).grow(TileGrid.TILE_SIZE * 2)
	var ts := float(TileGrid.TILE_SIZE)
	var pw := _world.power
	for net in pw.networks:
		var turning := net.supply > 0.0
		var spin := _time * 2.5 * (minf(1.0, net.supply / maxf(net.demand, 0.001)) if net.demand > 0.0 else 1.0)
		for b in net.members:
			var c := Rect2(TileGrid.tile_to_world(b.origin), Vector2(b.size()) * ts).get_center()
			if not view.has_point(c):
				continue
			if b.def.power_role == &"shaft":
				for f in 4:
					var n := _world.buildings.building_at(b.origin + Facing.to_vector(f))
					if n and PowerSystem.is_member(n):
						var d := Vector2(Facing.to_vector(f))
						var end := c + d * ts * 0.5
						draw_line(c, end, ROD, 5.0)
						if turning:
							var t := fmod(spin * 0.4, 1.0)
							draw_line(c + d * ts * 0.5 * t - d.orthogonal() * 2.5, c + d * ts * 0.5 * t + d.orthogonal() * 2.5, MARK, 2.0)
				draw_circle(c, ts * 0.16, ROD.darkened(0.2))
			elif b.def.power_role == &"wheel":
				draw_wheel(self, c, ts * 0.42, spin if pw.wheel_turns(b) else 0.0, b.def.color)
	# Cranked machines: a turning arrow round their middle.
	for b: PlacedBuilding in _world.buildings.buildings.values():
		if b.def.power_use > 0.0 and pw.is_cranked(b):
			var c := Rect2(TileGrid.tile_to_world(b.origin), Vector2(b.size()) * ts).get_center()
			var a0 := _time * 6.0
			draw_arc(c, ts * b.size().x * 0.62, a0, a0 + PI * 1.3, 24, CRANK, 3.0)
