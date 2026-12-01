class_name GroundView
extends Node2D
## Draws the ground grid in a flat vector style, only for chunks on screen.
##
## The generated land (see Terrain) is coloured by ground type and shaded by
## height (TerrainPalette). Each chunk is baked once into a tiny texture (one
## pixel per tile) and drawn as one rectangle, so zooming far out stays cheap.
## Grid lines fade out when zoomed far out.

const LINE := Color(0, 0, 0, 0.10)
const CHUNK_LINE := Color(0, 0, 0, 0.22)
const HOVER_FILL := Color(1, 1, 1, 0.14)
const HOVER_EDGE := Color(1, 1, 1, 0.75)
## Forget baked chunks beyond this many (they're cheap to bake again).
const MAX_CACHED_CHUNKS := 1500

## Tile under the mouse, or null when the mouse is off the window.
var hovered_tile: Variant = null

var _chunk_textures: Dictionary[Vector2i, Texture2D] = {}
var _terrain: Terrain


## Starts drawing `terrain`'s land.
func setup(terrain: Terrain) -> void:
	_terrain = terrain
	terrain.reseeded.connect(_on_reseeded)
	terrain.deposit_changed.connect(_on_deposit_changed)


func _on_reseeded() -> void:
	_chunk_textures.clear()


func _on_deposit_changed(tile: Vector2i) -> void:
	# A used-up deposit no longer tints its tile.
	if _terrain.deposit_at(tile) == Terrain.Deposit.NONE:
		_chunk_textures.erase(TileGrid.tile_to_chunk(tile))


func _ready() -> void:
	# One texture pixel per tile: keep the pixels crisp when stretched.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(_delta: float) -> void:
	var mouse_tile := TileGrid.world_to_tile(get_global_mouse_position())
	if hovered_tile != mouse_tile:
		hovered_tile = mouse_tile
	# The visible area changes whenever the camera moves, so redraw every frame.
	queue_redraw()


func _visible_world_rect() -> Rect2:
	var cam := get_viewport().get_camera_2d()
	var size := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - size * 0.5, size)


## True if a chunk's ground is already baked (cheap to draw).
func has_chunk_texture(chunk: Vector2i) -> bool:
	return _chunk_textures.has(chunk)


## The baked ground of one chunk, one pixel per tile (baked on first use).
func chunk_texture(chunk: Vector2i) -> Texture2D:
	var tex: Texture2D = _chunk_textures.get(chunk)
	if tex:
		return tex
	if _chunk_textures.size() >= MAX_CACHED_CHUNKS:
		_chunk_textures.clear()
	tex = ImageTexture.create_from_image(TerrainPalette.chunk_image(_terrain, chunk))
	_chunk_textures[chunk] = tex
	return tex


func _draw() -> void:
	var rect := _visible_world_rect()
	var bounds := TileGrid.tiles_in_rect(rect)
	var first: Vector2i = bounds[0]
	var last: Vector2i = bounds[1]
	var ts := float(TileGrid.TILE_SIZE)
	var cs := TileGrid.CHUNK_SIZE
	var zoom := get_viewport().get_camera_2d().zoom.x

	if _terrain == null:
		return
	# Ground fill, one textured rectangle per chunk.
	var c0 := TileGrid.tile_to_chunk(first)
	var c1 := TileGrid.tile_to_chunk(last)
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var chunk := Vector2i(cx, cy)
			draw_texture_rect(chunk_texture(chunk), Rect2(TileGrid.tile_to_world(chunk * cs), Vector2(cs, cs) * ts), false)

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
