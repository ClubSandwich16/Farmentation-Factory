extends Label
## Corner readout of the hovered tile, chunk, world seed, zoom, frame rate and how long
## the simulation and item drawing take.

@export var ground: GroundView
@export var runner: SimRunner
@export var items: ItemsView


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
	if runner and runner.world:
		lines.append("World seed %d" % runner.world.terrain.world_seed)
		lines.append("Sim %.2f ms/tick · %d items on belts" % [runner.tick_ms, runner.world.belts.item_count()])
	if items:
		lines.append("Items drawn %d (%.2f ms)" % [items.last_drawn, items.last_prep_ms])
	text = "\n".join(lines)
