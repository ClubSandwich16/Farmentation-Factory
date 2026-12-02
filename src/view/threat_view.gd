class_name ThreatView
extends Node2D
## Draws threats: little crawling pests on infested crops (and a sickly
## tint), and boars and deer walking to and from your fields. Redrawn every
## frame, only what's on screen.

const BUG := Color(0.18, 0.12, 0.08)
const SICK := Color(0.62, 0.52, 0.16, 0.45)
const BOAR := Color(0.32, 0.24, 0.18)
const DEER := Color(0.62, 0.44, 0.26)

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
	# Defences that change: sprung traps, turret flashes, sprayer mist.
	for b: PlacedBuilding in _world.threats._defences:
		var c := TileGrid.tile_center(b.origin)
		if not view.has_point(c):
			continue
		if b.def.defense == &"trap" and b.progress > 0:
			draw_line(c - Vector2(8, 0), c + Vector2(8, 0), Color(0.15, 0.15, 0.15), 3.0)  # Jaws shut.
		elif b.def.defense == &"turret" and b.progress > 0:
			var tip := c + Vector2(ts * 0.36, -ts * 0.36)
			draw_circle(tip, 4.0 + b.progress * 0.4, Color(1.0, 0.85, 0.3, b.progress / 20.0))
		elif b.def.fluid_role == &"sprayer" and b.phase == 1:
			var r := b.def.defense_radius * ts
			var t := fmod(_time * 0.6, 1.0)
			draw_arc(c, ts * 0.5 + t * r, 0, TAU, 40, Color(0.5, 0.95, 0.6, 0.45 * (1.0 - t)), 2.0)
	for a in _world.threats.animals:
		if not view.has_point(a.position):
			continue
		var goal := TileGrid.tile_center(a.target) if a.state != ThreatSystem.AnimalState.LEAVE else a.home
		var f := (goal - a.position).normalized() if goal != a.position else Vector2.RIGHT
		_draw_animal(a, f)


func _draw_animal(a: ThreatSystem.Animal, f: Vector2) -> void:
	# Drawn 1.5x around its position so it reads at a glance.
	draw_set_transform(a.position, 0.0, Vector2(1.5, 1.5))
	var side := Vector2(-f.y, f.x)
	var p := Vector2.ZERO
	var col := DEER if a.kind == &"deer" else BOAR
	var bob := sin(_time * 12.0) * 1.2 if a.state != ThreatSystem.AnimalState.EAT else 0.0
	draw_circle(p + Vector2(3, 4), 9.0, Color(0, 0, 0, 0.25))
	# Body: two overlapping circles along the heading, then the head.
	draw_circle(p - f * 4.0, 8.0, col.darkened(0.2))
	draw_circle(p + f * 2.0 + side * bob * 0.2, 7.0, col)
	var head := p + f * 10.0
	if a.state == ThreatSystem.AnimalState.EAT:
		head += Vector2(0, 2) * sin(_time * 10.0)
	draw_circle(head, 4.5, col.lightened(0.1))
	if a.kind == &"deer":
		# Antlers.
		draw_line(head - side * 2.0, head - side * 6.0 + f * 3.0, Color(0.85, 0.78, 0.6), 1.5)
		draw_line(head + side * 2.0, head + side * 6.0 + f * 3.0, Color(0.85, 0.78, 0.6), 1.5)
	else:
		# Tusks.
		draw_line(head + f * 3.0 - side * 1.5, head + f * 5.0 - side * 2.5, Color(0.95, 0.92, 0.85), 1.5)
		draw_line(head + f * 3.0 + side * 1.5, head + f * 5.0 + side * 2.5, Color(0.95, 0.92, 0.85), 1.5)
	draw_set_transform(Vector2.ZERO)
