class_name FluidView
extends Node2D
## Shows what's inside pipes and tanks, and what pumps and sprinklers are
## doing: fluid colour along pipes and in tanks (fainter when the network is
## low), a turning impeller on running pumps, and spray from working
## sprinklers. Draws only what's on screen, every frame.

const SPRAY := Color(0.65, 0.85, 1.0, 0.55)

var _world: World
var _time := 0.0


## Starts drawing `world`'s fluids.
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
	var view := Rect2(cam.get_screen_center_position() - vs * 0.5, vs).grow(TileGrid.TILE_SIZE * 4)
	var ts := float(TileGrid.TILE_SIZE)
	var fluids := _world.fluids
	for net in fluids.networks:
		if net.fluid == null or net.amount <= 0.0:
			continue
		var col := net.fluid.color
		col.a = 0.35 + 0.65 * net.fill()
		for b in net.members:
			var rect := Rect2(TileGrid.tile_to_world(b.origin), Vector2(b.size()) * ts)
			if not view.intersects(rect):
				continue
			var c := rect.get_center()
			match b.def.fluid_role:
				&"pipe":
					# A dark edge under the fluid so pale fluids still show on grey pipes.
					var mask := fluids.connection_mask(b)
					var w := ts * 0.16
					var edge := net.fluid.color.darkened(0.55)
					edge.a = col.a
					for f in 4:
						if mask & (1 << f):
							draw_line(c, c + Vector2(Facing.to_vector(f)) * ts * 0.5, edge, w + 2.0)
					draw_circle(c, w * 0.9 + 1.0, edge)
					for f in 4:
						if mask & (1 << f):
							draw_line(c, c + Vector2(Facing.to_vector(f)) * ts * 0.5, col, w)
					draw_circle(c, w * 0.9, col)
				&"tank":
					# The level shows as a disc that grows as the tank fills.
					draw_circle(c, rect.size.x * 0.27 * sqrt(net.fill()), col)
	for b: PlacedBuilding in fluids.actors():
		var rect := Rect2(TileGrid.tile_to_world(b.origin), Vector2(b.size()) * ts)
		if not view.intersects(rect) or b.phase == 0:
			continue
		var c := rect.get_center()
		match b.def.fluid_role:
			&"pump", &"water_pump":
				var a := _time * 8.0
				for k in 3:
					var d := Vector2.RIGHT.rotated(a + TAU * k / 3.0)
					draw_line(c, c + d * ts * 0.18, Color(1, 1, 1, 0.7), 2.0)
			&"sprinkler":
				# Jets sweeping round, with rings drifting outward.
				var a := _time * 3.0
				for k in 2:
					var d := Vector2.RIGHT.rotated(a + PI * k)
					draw_line(c, c + d * ts * (b.def.irrigation_radius + 0.3), SPRAY, 2.0)
				for k in 3:
					var t := fmod(_time * 0.8 + k / 3.0, 1.0)
					var col := SPRAY
					col.a *= 1.0 - t
					draw_arc(c, ts * (0.5 + t * b.def.irrigation_radius), 0, TAU, 32, col, 1.5)
