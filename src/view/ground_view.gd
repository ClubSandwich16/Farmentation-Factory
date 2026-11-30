class_name GroundView
extends Node2D
## Draws the ground grid in a flat vector style, only for tiles on screen.
##
## Placeholder terrain until world generation lands in M3: every tile is
## grass with a slight per-tile shade so the ground doesn't look like
## graph paper. Grid lines fade out when zoomed far out.

const GRASS := Color(0.36, 0.52, 0.30)
const GRASS_ALT := Color(0.33, 0.49, 0.28)
const LINE := Color(0, 0, 0, 0.10)
const CHUNK_LINE := Color(0, 0, 0, 0.22)
const HOVER_FILL := Color(1, 1, 1, 0.14)
const HOVER_EDGE := Color(1, 1, 1, 0.75)

## Tile under the mouse, or null when the mouse is off the window.
var hovered_tile: Variant = null


func _process(_delta: float) -> void:
	var mouse_tile := TileGrid.world_to_tile(get_global_mouse_position())
	if hovered_tile != mouse_tile:
		hovered_tile = mouse_tile
	# The visible area changes whenever the camera moves, so redraw every frame.
	# Cheap: a 1600x900 view at max zoom-out is ~5,600 tiles of one rect each.
	queue_redraw()


func _visible_world_rect() -> Rect2:
	var cam := get_viewport().get_camera_2d()
	var size := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - size * 0.5, size)


func _draw() -> void:
	var rect := _visible_world_rect()
	var bounds := TileGrid.tiles_in_rect(rect)
	var first: Vector2i = bounds[0]
	var last: Vector2i = bounds[1]
	var ts := float(TileGrid.TILE_SIZE)
	var zoom := get_viewport().get_camera_2d().zoom.x

	# Ground fill.
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var tile := Vector2i(x, y)
			var shade := GRASS.lerp(GRASS_ALT, TileGrid.tile_noise(tile))
			draw_rect(Rect2(TileGrid.tile_to_world(tile), Vector2(ts, ts)), shade)

	# Tile lines, faded out as the camera zooms out so the view stays calm.
	var line_alpha := clampf((zoom - 0.35) / 0.4, 0.0, 1.0)
	var width := 1.0 / zoom  # Keep lines ~1 screen pixel wide at any zoom.
	if line_alpha > 0.0:
		var c := LINE
		c.a *= line_alpha
		for x in range(first.x, last.x + 2):
			draw_line(Vector2(x * ts, first.y * ts), Vector2(x * ts, (last.y + 1) * ts), c, width)
		for y in range(first.y, last.y + 2):
			draw_line(Vector2(first.x * ts, y * ts), Vector2((last.x + 1) * ts, y * ts), c, width)

	# Chunk lines, always visible.
	var cs := TileGrid.CHUNK_SIZE
	for x in range(first.x, last.x + 2):
		if posmod(x, cs) == 0:
			draw_line(Vector2(x * ts, first.y * ts), Vector2(x * ts, (last.y + 1) * ts), CHUNK_LINE, width * 1.5)
	for y in range(first.y, last.y + 2):
		if posmod(y, cs) == 0:
			draw_line(Vector2(first.x * ts, y * ts), Vector2((last.x + 1) * ts, y * ts), CHUNK_LINE, width * 1.5)

	# Hover highlight.
	if hovered_tile != null:
		var r := Rect2(TileGrid.tile_to_world(hovered_tile), Vector2(ts, ts))
		draw_rect(r, HOVER_FILL)
		draw_rect(r, HOVER_EDGE, false, 2.0 / zoom)
