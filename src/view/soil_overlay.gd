class_name SoilOverlay
extends Node2D
## Optional colour overlay showing soil fertility or moisture everywhere,
## so the player can pick good land to farm. O cycles off / fertility /
## moisture. Natural soil is baked per chunk; fields are drawn on top with
## their current values.

enum Mode { OFF, FERTILITY, MOISTURE }

const NAMES := ["off", "fertility", "moisture"]
const POOR := Color(0.85, 0.72, 0.35, 0.6)
const RICH := Color(0.05, 0.45, 0.12, 0.6)
const DRY := Color(0.92, 0.82, 0.55, 0.6)
const WET := Color(0.10, 0.35, 0.85, 0.6)

var mode := Mode.OFF

var _fields: FieldGrid
var _cache := {}  # [mode, chunk] -> Texture2D


## Starts showing soil for `fields` (and the natural soil around them).
func setup(fields: FieldGrid) -> void:
	_fields = fields
	fields.terrain.reseeded.connect(_on_reseeded)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Moves to the next overlay mode and returns its name.
func cycle() -> String:
	mode = ((mode + 1) % 3) as Mode
	queue_redraw()
	return NAMES[mode]


## The overlay colour for a soil value (0..1) in the current mode.
func color_for(value: float) -> Color:
	return POOR.lerp(RICH, value) if mode == Mode.FERTILITY else DRY.lerp(WET, value)


func _process(_delta: float) -> void:
	if mode != Mode.OFF:
		queue_redraw()


func _draw() -> void:
	if mode == Mode.OFF or _fields == null:
		return
	var cam := get_viewport().get_camera_2d()
	var size := get_viewport_rect().size / cam.zoom
	var view := Rect2(cam.get_screen_center_position() - size * 0.5, size)
	var b := TileGrid.tiles_in_rect(view)
	var c0 := TileGrid.tile_to_chunk(b[0])
	var c1 := TileGrid.tile_to_chunk(b[1])
	var ts := float(TileGrid.TILE_SIZE)
	var cs := TileGrid.CHUNK_SIZE
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var chunk := Vector2i(cx, cy)
			draw_texture_rect(_chunk_texture(chunk), Rect2(TileGrid.tile_to_world(chunk * cs), Vector2(cs, cs) * ts), false)
	for tile: Vector2i in _fields.fields:
		if view.has_point(TileGrid.tile_center(tile)):
			var v := _fields.fertility(tile) if mode == Mode.FERTILITY else _fields.moisture(tile)
			draw_rect(Rect2(TileGrid.tile_to_world(tile), Vector2(ts, ts)), color_for(v))


func _on_reseeded() -> void:
	_cache.clear()
	queue_redraw()


func _chunk_texture(chunk: Vector2i) -> Texture2D:
	var key := [mode, chunk]
	if _cache.has(key):
		return _cache[key]
	if _cache.size() > 600:
		_cache.clear()
	var cs := TileGrid.CHUNK_SIZE
	var img := Image.create(cs, cs, false, Image.FORMAT_RGBA8)
	var first := chunk * cs
	for y in cs:
		for x in cs:
			var t := first + Vector2i(x, y)
			var v := _fields.terrain.natural_fertility(t) if mode == Mode.FERTILITY else _fields.terrain.natural_moisture(t)
			img.set_pixel(x, y, color_for(v))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
