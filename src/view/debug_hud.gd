extends Label
## Corner readout of the hovered tile, chunk, zoom and frame rate.

@export var ground: GroundView


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var lines := PackedStringArray()
	if ground and ground.hovered_tile != null:
		var tile: Vector2i = ground.hovered_tile
		lines.append("Tile %d, %d" % [tile.x, tile.y])
		var chunk := TileGrid.tile_to_chunk(tile)
		lines.append("Chunk %d, %d" % [chunk.x, chunk.y])
	if cam:
		lines.append("Zoom %.2fx" % cam.zoom.x)
	lines.append("%d FPS" % Engine.get_frames_per_second())
	text = "\n".join(lines)
