class_name DepositView
extends Node2D
## Draws resource deposits on the land: trees, stone and clay.
##
## Each visible chunk gets one child node that draws its deposits once;
## Godot keeps the drawing, so a still camera costs nothing. A chunk redraws
## only when something in it is gathered. Zoomed far out the shapes are
## hidden and the ground's deposit tint (TerrainPalette) shows instead.

## Below this zoom the shapes are hidden (too small to read).
const MIN_ZOOM := 0.3
const TRUNK := Color(0.36, 0.25, 0.16)
const LEAVES: Array[Color] = [Color(0.18, 0.40, 0.20), Color(0.15, 0.36, 0.18), Color(0.22, 0.44, 0.22)]
const SHADOW := Color(0, 0, 0, 0.22)
const STONE := Color(0.70, 0.69, 0.66)
const STONE_DARK := Color(0.52, 0.51, 0.49)
const CLAY := Color(0.74, 0.46, 0.31)
const CLAY_DARK := Color(0.58, 0.34, 0.22)

var _terrain: Terrain
var _chunks: Dictionary[Vector2i, ChunkDeposits] = {}


## Draws the deposits of one chunk.
class ChunkDeposits:
	extends Node2D
	var terrain: Terrain
	var coord: Vector2i

	func _draw() -> void:
		var cs := TileGrid.CHUNK_SIZE
		var first := coord * cs
		for y in cs:
			for x in cs:
				var tile := first + Vector2i(x, y)
				var dep := terrain.deposit_at(tile)
				if dep != Terrain.Deposit.NONE:
					DepositView.draw_deposit(self, dep, tile, terrain.deposit_left(tile), terrain.world_seed)


## Starts drawing `terrain`'s deposits.
func setup(terrain: Terrain) -> void:
	_terrain = terrain
	terrain.reseeded.connect(_clear)
	terrain.deposit_changed.connect(_on_deposit_changed)


func _process(_delta: float) -> void:
	if _terrain == null:
		return
	var cam := get_viewport().get_camera_2d()
	visible = cam.zoom.x >= MIN_ZOOM
	if not visible:
		return
	var size := get_viewport_rect().size / cam.zoom
	var view := Rect2(cam.get_screen_center_position() - size * 0.5, size).grow(TileGrid.TILE_SIZE * 2)
	var b := TileGrid.tiles_in_rect(view)
	var c0 := TileGrid.tile_to_chunk(b[0])
	var c1 := TileGrid.tile_to_chunk(b[1])
	# Drop chunks well off screen, add the ones coming into view.
	for coord: Vector2i in _chunks.keys():
		if coord.x < c0.x - 1 or coord.x > c1.x + 1 or coord.y < c0.y - 1 or coord.y > c1.y + 1:
			_chunks[coord].queue_free()
			_chunks.erase(coord)
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var coord := Vector2i(cx, cy)
			if not _chunks.has(coord):
				var node := ChunkDeposits.new()
				node.terrain = _terrain
				node.coord = coord
				add_child(node)
				_chunks[coord] = node


func _clear() -> void:
	for node: Node in _chunks.values():
		node.queue_free()
	_chunks.clear()


func _on_deposit_changed(tile: Vector2i) -> void:
	var node: ChunkDeposits = _chunks.get(TileGrid.tile_to_chunk(tile))
	if node:
		node.queue_redraw()


## Draws one deposit tile onto `canvas`. Shapes are jittered per tile (from
## `seed_value`) so forests and stone fields don't look stamped.
static func draw_deposit(canvas: CanvasItem, deposit: int, tile: Vector2i, left: int, seed_value: int) -> void:
	var ts := float(TileGrid.TILE_SIZE)
	var c := TileGrid.tile_center(tile)
	var r1 := TileGrid.tile_noise(tile, seed_value + 31)
	var r2 := TileGrid.tile_noise(tile, seed_value + 57)
	var jitter := Vector2(r1 - 0.5, r2 - 0.5) * ts * 0.3
	match deposit:
		Terrain.Deposit.TREES:
			# Fewer logs left = smaller tree (it's been chopped at).
			var radius := ts * (0.34 + 0.05 * mini(left, 6)) * (0.85 + 0.3 * r1)
			var p := c + jitter
			canvas.draw_circle(p + Vector2(3, 4), radius, SHADOW)
			canvas.draw_rect(Rect2(p + Vector2(-2, radius * 0.2), Vector2(4, radius * 0.5)), TRUNK)
			var leaf := LEAVES[int(r2 * 3.0) % 3]
			canvas.draw_circle(p, radius, leaf)
			canvas.draw_circle(p + Vector2(-radius * 0.3, -radius * 0.3), radius * 0.45, leaf.lightened(0.12))
		Terrain.Deposit.STONE:
			for k in 3:
				var a := (r1 + k * 0.33) * TAU
				var p := c + Vector2(cos(a), sin(a)) * ts * 0.22 + jitter * 0.5
				var r := ts * (0.13 + 0.06 * TileGrid.tile_noise(tile, seed_value + 90 + k))
				canvas.draw_circle(p + Vector2(1.5, 2), r, SHADOW)
				canvas.draw_circle(p, r, STONE_DARK)
				canvas.draw_circle(p - Vector2(r * 0.2, r * 0.25), r * 0.75, STONE)
		Terrain.Deposit.CLAY:
			for k in 2:
				var a := (r2 + k * 0.5) * TAU
				var p := c + Vector2(cos(a), sin(a)) * ts * 0.18 + jitter * 0.4
				var r := ts * (0.2 + 0.05 * TileGrid.tile_noise(tile, seed_value + 120 + k))
				canvas.draw_circle(p, r, CLAY_DARK)
				canvas.draw_circle(p - Vector2(r * 0.15, r * 0.2), r * 0.78, CLAY)
