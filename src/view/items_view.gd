class_name ItemsView
extends Node2D
## Draws every item on belts in one batch (a MultiMesh: one draw call for
## all items) instead of one circle per item, so 10,000+ items stay cheap.
## Rebuilds the instance buffer every frame from the belt lanes. Each item
## shows its icon from an atlas drawn once at start (ItemIcons); in a headless
## run, where there's no GPU to draw it, items fall back to tinted discs.

const ITEM_PX := 16.0 ## Size of an item on screen at zoom 1, in world px.
const FLOATS_PER_ITEM := 16 ## 8 for a 2D transform, 4 colour, 4 custom (atlas cell).

## Picks each item's cell out of the icon atlas (ItemIcons.atlas).
const ATLAS_SHADER := """
shader_type canvas_item;
uniform vec2 grid = vec2(8.0, 4.0);
varying vec2 cell;
varying vec4 tint;
void vertex() {
	cell = INSTANCE_CUSTOM.xy;
	tint = COLOR;
}
void fragment() {
	// COLOR here already holds a sample of the whole atlas, so start from the
	// instance colour instead. The quad's V runs bottom-to-top; the atlas
	// runs top-to-bottom.
	COLOR = texture(TEXTURE, (cell + vec2(UV.x, 1.0 - UV.y)) / grid) * tint;
}
"""

## Milliseconds the last frame spent preparing item drawing (for the HUD).
var last_prep_ms := 0.0
## Items drawn last frame.
var last_drawn := 0

var _world: World
var _multimesh := MultiMesh.new()
var _instance := MultiMeshInstance2D.new()
var _buffer := PackedFloat32Array()
## True when items are drawn from the icon atlas (false: tinted discs).
var _icons := false
## Atlas cell per item id, cached.
var _cells: Dictionary[StringName, Vector2] = {}


## Starts drawing the items on `world`'s belts.
func setup(world: World) -> void:
	_world = world
	var mesh := QuadMesh.new()
	mesh.size = Vector2(ITEM_PX, ITEM_PX)
	_multimesh.transform_format = MultiMesh.TRANSFORM_2D
	_multimesh.use_colors = true
	_multimesh.use_custom_data = true
	_multimesh.mesh = mesh
	# Items can be anywhere; without this the batch can be culled as off-screen,
	# because bounds aren't recalculated when the whole buffer is set at once.
	_multimesh.custom_aabb = AABB(Vector3(-1e7, -1e7, -1), Vector3(2e7, 2e7, 2))
	_instance.multimesh = _multimesh
	var atlas := ItemIcons.atlas(self, world.data.items)
	_icons = atlas != null
	if _icons:
		_instance.texture = atlas
		# Icons are shrunk a lot on belts: sample smoothly from mipmaps, which
		# a viewport texture doesn't have, so copy it once it has been drawn.
		_instance.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_bake_atlas.call_deferred(atlas)
		var mat := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = ATLAS_SHADER
		mat.shader = sh
		mat.set_shader_parameter("grid", ItemIcons.grid())
		_instance.material = mat
	else:
		_instance.texture = _make_disc_texture()
	add_child(_instance)


func _process(_delta: float) -> void:
	if _world == null:
		return
	var t0 := Time.get_ticks_usec()
	var cam := get_viewport().get_camera_2d()
	var size := get_viewport_rect().size / cam.zoom
	var view := Rect2(cam.get_screen_center_position() - size * 0.5, size).grow(TileGrid.TILE_SIZE)
	var n := _fill_buffer(view)
	# The buffer only grows (doubling), and the MultiMesh is sized to match it.
	@warning_ignore("integer_division")
	var cap := _buffer.size() / FLOATS_PER_ITEM
	if _multimesh.instance_count != cap:
		_multimesh.instance_count = cap
	_multimesh.visible_instance_count = n
	if cap > 0:
		RenderingServer.multimesh_set_buffer(_multimesh.get_rid(), _buffer)
	last_drawn = n
	last_prep_ms = (Time.get_ticks_usec() - t0) / 1000.0


## Writes every visible item into _buffer; returns how many. Only the
## position and colour are written: the rest of each transform never changes
## and is filled in once when the buffer grows (see _grow).
func _fill_buffer(view: Rect2) -> int:
	var ts := float(TileGrid.TILE_SIZE)
	var per_unit := ts / BeltLane.UNITS_PER_TILE
	var n := 0
	@warning_ignore("integer_division")
	var cap := _buffer.size() / FLOATS_PER_ITEM
	var buf := _buffer
	var icons := _icons
	var cells := _cells
	for line in _world.belts.lines():
		var first := TileGrid.tile_to_world(line.tiles[0])
		var last := TileGrid.tile_to_world(line.tiles[line.tiles.size() - 1])
		if not view.intersects(Rect2(first, Vector2(ts, ts)).merge(Rect2(last, Vector2(ts, ts)))):
			continue
		var fwd := Vector2(Facing.to_vector(line.facing))
		var left := Vector2(fwd.y, -fwd.x)
		var start := TileGrid.tile_center(line.tiles[0]) - fwd * ts * 0.5
		var sx := fwd.x * per_unit
		var sy := fwd.y * per_unit
		var check_hidden := not line.underground.is_empty()
		var curve_end := BeltLane.UNITS_PER_TILE if line.is_curve() else -1
		for lane_idx in 2:
			var lane := line.lanes[lane_idx]
			var count := lane.items.size()
			if count == 0:
				continue
			if n + count > cap:
				buf = _grow(n + count)
				cap = buf.size() / FLOATS_PER_ITEM
			var base := start + left * (ts * 0.25 if lane_idx == BeltLine.LEFT else -ts * 0.25)
			var bx := base.x
			var by := base.y
			var gaps := lane.gaps
			var items := lane.items
			var pos := lane.length
			for i in count:
				pos -= gaps[i]
				if check_hidden and line.is_hidden_at(pos):
					continue
				var o := n * FLOATS_PER_ITEM
				if pos < curve_end:
					var p := line.world_position(lane_idx, pos)
					buf[o + 3] = p.x
					buf[o + 7] = p.y
				else:
					buf[o + 3] = bx + sx * pos
					buf[o + 7] = by + sy * pos
				var item := items[i]
				if icons:
					var cell: Vector2 = cells.get(item.id, Vector2(-1, -1))
					if cell.x < 0.0:
						cell = ItemIcons.cell_of(item)
						cells[item.id] = cell
					buf[o + 12] = cell.x
					buf[o + 13] = cell.y
				else:
					var c := item.color
					buf[o + 8] = c.r
					buf[o + 9] = c.g
					buf[o + 10] = c.b
				n += 1
	return n


## Grows the buffer (doubling) to hold at least `needed` items, writing the
## parts of each slot that never change. Returns the buffer.
func _grow(needed: int) -> PackedFloat32Array:
	@warning_ignore("integer_division")
	var old := _buffer.size() / FLOATS_PER_ITEM
	var cap := maxi(1024, old)
	while cap < needed:
		cap *= 2
	_buffer.resize(cap * FLOATS_PER_ITEM)
	for i in range(old, cap):
		var o := i * FLOATS_PER_ITEM
		_buffer[o] = 1.0
		_buffer[o + 5] = 1.0
		# Colour: white (icons keep their own colours; discs are tinted per item).
		_buffer[o + 8] = 1.0
		_buffer[o + 9] = 1.0
		_buffer[o + 10] = 1.0
		_buffer[o + 11] = 1.0
	return _buffer


## Copies the drawn atlas into a mipmapped texture (after one frame).
func _bake_atlas(atlas: Texture2D) -> void:
	await RenderingServer.frame_post_draw
	var img := atlas.get_image()
	if img == null or img.is_empty():
		return
	# Give see-through pixels their neighbours' colour, so shrunk (mipmapped)
	# icons don't get dark fringes from the transparent black around them.
	img.fix_alpha_edges()
	img.generate_mipmaps()
	_instance.texture = ImageTexture.create_from_image(img)


## A white disc with a dark rim; instance colours tint the white part.
static func _make_disc_texture() -> Texture2D:
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c := Vector2(s, s) * 0.5
	for y in s:
		for x in s:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / (s * 0.5)
			var a := clampf((1.0 - d) * s * 0.5, 0.0, 1.0)
			var shade := 1.0 if d < 0.74 else 0.35
			img.set_pixel(x, y, Color(shade, shade, shade, a))
	return ImageTexture.create_from_image(img)
