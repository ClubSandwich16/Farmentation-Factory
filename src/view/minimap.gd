class_name Minimap
extends Control
## A map of the land around the farmer (top right): ground, water and
## forests, your fields and buildings, the farmer as an arrow and the part
## of the world on screen as a white frame. M switches between the small
## corner map and a big map. Click (or drag) on it to look at that spot;
## walking snaps the camera back to the farmer.
##
## The ground comes from the ground view's baked chunk textures. Chunks not
## baked yet are baked a few per frame, so opening the big map never stalls.

## Map size on screen (small, big) in pixels, and tiles per map pixel.
const SMALL_SIZE := 200.0
const BIG_SIZE := 640.0
const SMALL_SCALE := 0.8 ## Map pixels per tile, small map.
const BIG_SCALE := 0.75 ## Map pixels per tile, big map.
## Most chunks baked per frame while the map fills in.
const BAKE_BUDGET := 6
const BG := Color(0.08, 0.09, 0.08, 0.9)
const EDGE := Color(1, 1, 1, 0.35)
const VIEW := Color(1, 1, 1, 0.8)
const FIELD := Color(0.45, 0.30, 0.17)
const PLAYER := Color(1.0, 0.95, 0.6)
const TOWN := Color(0.95, 0.85, 0.3)
const UNBAKED := Color(0.2, 0.22, 0.2)

var big := false

var _world: World
var _ground: GroundView
var _camera: CameraController
var _dragging := false


## Starts showing `world`, using `ground`'s baked chunks; clicks move `camera`.
func setup(world: World, ground: GroundView, camera: CameraController) -> void:
	_world = world
	_ground = ground
	_camera = camera
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_layout()


## Switches between the small and the big map.
func toggle_size() -> void:
	big = not big
	_layout()


func _layout() -> void:
	var s := BIG_SIZE if big else SMALL_SIZE
	size = Vector2(s, s)
	custom_minimum_size = size
	var view := get_viewport_rect().size
	position = (view - size) * 0.5 if big else Vector2(view.x - s - 16, 44)


## Map pixels per tile at the current size.
func _scale() -> float:
	return BIG_SCALE if big else SMALL_SCALE


## The world point (pixels) the map is centred on: the farmer.
func _centre() -> Vector2:
	return _world.player.position


## Map-local position of a world point.
func world_to_map(p: Vector2) -> Vector2:
	return size * 0.5 + (p - _centre()) / TileGrid.TILE_SIZE * _scale()


## World point under a map-local position.
func map_to_world(m: Vector2) -> Vector2:
	return _centre() + (m - size * 0.5) / _scale() * TileGrid.TILE_SIZE


func _process(_delta: float) -> void:
	if _world:
		_layout()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_dragging = (event as InputEventMouseButton).pressed
		if _dragging:
			_look_at((event as InputEventMouseButton).position)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_look_at((event as InputEventMouseMotion).position)
		accept_event()


func _look_at(local: Vector2) -> void:
	_camera.free_look = true
	_camera.position = map_to_world(local)


func _draw() -> void:
	if _world == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	var sc := _scale()
	var cs := TileGrid.CHUNK_SIZE
	var ts := float(TileGrid.TILE_SIZE)
	# Ground, chunk by chunk; bake a few missing chunks each frame.
	var first := TileGrid.world_to_tile(map_to_world(Vector2.ZERO))
	var last := TileGrid.world_to_tile(map_to_world(size))
	var c0 := TileGrid.tile_to_chunk(first)
	var c1 := TileGrid.tile_to_chunk(last)
	var budget := BAKE_BUDGET
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var coord := Vector2i(cx, cy)
			var r := Rect2(world_to_map(Vector2(coord * cs) * ts), Vector2(cs, cs) * sc)
			if _ground.has_chunk_texture(coord) or budget > 0:
				if not _ground.has_chunk_texture(coord):
					budget -= 1
				draw_texture_rect(_ground.chunk_texture(coord), r, false)
			else:
				draw_rect(r, UNBAKED)
	# Fields and buildings.
	var area := Rect2(map_to_world(Vector2.ZERO), size / sc * ts)
	var dot := maxf(sc, 1.0)
	for tile: Vector2i in _world.fields.fields:
		if area.has_point(TileGrid.tile_center(tile)):
			draw_rect(Rect2(world_to_map(TileGrid.tile_to_world(tile)), Vector2(dot, dot)), FIELD)
	for b: PlacedBuilding in _world.buildings.buildings.values():
		var p := TileGrid.tile_to_world(b.origin)
		if area.has_point(p):
			var sz := Vector2(b.size()) * sc
			draw_rect(Rect2(world_to_map(p), Vector2(maxf(sz.x, dot), maxf(sz.y, dot))), b.def.color.lightened(0.15))
	# Towns: a flag and the name at each depot.
	var font := get_theme_default_font()
	for t in _world.data.towns:
		var depot := _world.towns.anchor_of(t)
		if depot == null:
			continue
		var m := world_to_map(TileGrid.tile_to_world(depot.origin + Vector2i.ONE))
		if not Rect2(Vector2.ZERO, size).has_point(m):
			continue
		draw_line(m, m - Vector2(0, 12), Color(0.1, 0.1, 0.1), 1.5)
		draw_colored_polygon(PackedVector2Array([m - Vector2(0, 12), m - Vector2(-8, 9), m - Vector2(0, 6)]), TOWN)
		if big:
			draw_string(font, m + Vector2(4, 12), t.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	# Ships and planes out on their routes: little white arrows.
	for pair: Array in _world.shipping.fleet():
		var s: ShippingSystem.Ship = pair[1]
		var sp: Variant = s.position()
		if sp != null:
			_vehicle(world_to_map(((sp as Vector2) + Vector2(0.5, 0.5)) * ts), s.heading(), Color(0.85, 0.92, 1.0))
	for pair: Array in _world.air.fleet():
		var p: AirSystem.Aircraft = pair[1]
		var pp: Variant = p.position()
		if pp != null:
			_vehicle(world_to_map(((pp as Vector2) + Vector2(0.5, 0.5)) * ts), p.heading(), Color.WHITE)
	# What's on screen, then the farmer.
	var cam := get_viewport().get_camera_2d()
	if cam:
		var vs := get_viewport_rect().size / cam.zoom
		var tl := world_to_map(cam.get_screen_center_position() - vs * 0.5)
		draw_rect(Rect2(tl, vs / ts * sc), VIEW, false, 1.0)
	var at := world_to_map(_world.player.position)
	var f := _world.player.facing
	var side := Vector2(-f.y, f.x)
	draw_colored_polygon(PackedVector2Array([at + f * 7.0, at - f * 4.0 + side * 4.5, at - f * 4.0 - side * 4.5]), PLAYER)
	draw_polyline(PackedVector2Array([at + f * 7.0, at - f * 4.0 + side * 4.5, at - f * 4.0 - side * 4.5, at + f * 7.0]), Color(0, 0, 0, 0.7), 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), EDGE, false, 1.0)
	if big:
		draw_string(get_theme_default_font(), Vector2(8, 18), "Map  ·  click to look  ·  M to close", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))


## A ship or plane on the map at `at`, pointing along `dir`.
func _vehicle(at: Vector2, dir: Vector2, col: Color) -> void:
	if not Rect2(Vector2.ZERO, size).has_point(at):
		return
	var side := Vector2(-dir.y, dir.x)
	var tri := PackedVector2Array([at + dir * 5.0, at - dir * 3.0 + side * 3.5, at - dir * 3.0 - side * 3.5])
	draw_colored_polygon(tri, col)
	tri.append(tri[0])
	draw_polyline(tri, Color(0, 0, 0, 0.7), 1.0)
