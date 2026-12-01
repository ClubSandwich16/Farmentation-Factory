class_name BeltView
extends Node2D
## Draws the moving chevrons on belts. Each straight belt tile is drawn once
## (only when belts change); a shader slides the chevrons along, so the cost
## per frame is one number, however many belts there are.
## (Belt beds are drawn by BuildingsView; items by ItemsView.)

const CHEVRON := Color(1, 1, 1, 0.16)
## Chevrons per tile: the pattern repeats every this many units.
const PERIOD := BeltLane.UNITS_PER_TILE >> 1

var _world: World
var _runner: SimRunner
var _texture: Texture2D
var _shader_material := ShaderMaterial.new()


## Starts drawing the belts of `world`, timed by `runner`.
func setup(world: World, runner: SimRunner) -> void:
	_world = world
	_runner = runner
	_texture = _make_chevron_texture()
	_shader_material.shader = load("res://assets/shaders/belt_scroll.gdshader")
	material = _shader_material
	_world.buildings.changed.connect(queue_redraw)
	queue_redraw()


func _process(_delta: float) -> void:
	if _world == null:
		return
	var t := float(_world.tick) + (0.0 if _runner.clock.paused else _runner.clock.alpha())
	# All belts share one speed for now; per-tier speeds will need per-tile data.
	var speed := _world.data.building(&"belt").belt_units_per_tick()
	_shader_material.set_shader_parameter("scroll", fmod(t * speed, PERIOD) / PERIOD)


func _draw() -> void:
	if _world == null:
		return
	# One mesh for every chevron tile: a single draw call however many belts.
	var mesh := _build_mesh()
	if mesh:
		draw_mesh(mesh, _texture, Transform2D.IDENTITY, CHEVRON)


## A quad per straight belt tile, with UVs turned so +u runs along the belt.
func _build_mesh() -> ArrayMesh:
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var h := TileGrid.TILE_SIZE * 0.5
	# Tile corners in order: back-left, front-left, front-right, back-right
	# relative to travel, mapped to uv (0,0) (1,0) (1,1) (0,1).
	var quad_uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for line in _world.belts.lines():
		var fwd := Vector2(Facing.to_vector(line.facing))
		var right := Vector2(-fwd.y, fwd.x)
		var corners := [(-fwd - right) * h, (fwd - right) * h, (fwd + right) * h, (-fwd + right) * h]
		for i in line.tiles.size():
			if line.hidden[i] or (i == 0 and line.is_curve()):
				continue
			var b := _world.buildings.building_at(line.tiles[i])
			if b == null or b.def.is_underpass():
				continue
			var c := TileGrid.tile_center(line.tiles[i])
			for k in [0, 1, 2, 0, 2, 3]:
				verts.append(c + corners[k])
				uvs.append(quad_uv[k])
	if verts.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## One faint chevron pointing right (+x), on a transparent tile.
static func _make_chevron_texture() -> Texture2D:
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in s:
		for x in s:
			# Distance from a ">" shape centred in the tile.
			var dy := absf(y + 0.5 - s * 0.5)
			var tip_x := s * 0.62 - dy * 0.75
			var d := absf(x + 0.5 - tip_x)
			if dy < s * 0.28 and d < 2.2:
				img.set_pixel(x, y, Color(1, 1, 1, clampf(2.2 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)
