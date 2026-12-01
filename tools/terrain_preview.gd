extends SceneTree
## Developer aid: renders a map of generated land to a PNG and prints how
## much of each ground type there is. Run headless:
##   godot --headless -s tools/terrain_preview.gd -- <seed> <chunks> <out.png>

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var seed_value := int(args[0]) if args.size() > 0 else 0
	var chunks := int(args[1]) if args.size() > 1 else 8
	var out := args[2] if args.size() > 2 else "user://terrain_preview.png"
	var terrain := Terrain.new(seed_value)
	var cs := TileGrid.CHUNK_SIZE
	var size := chunks * cs
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var counts := {}
	var biomes := {}
	var deposits := {}
	var half := chunks / 2
	for cy in chunks:
		for cx in chunks:
			var coord := Vector2i(cx - half, cy - half)
			img.blit_rect(TerrainPalette.chunk_image(terrain, coord), Rect2i(0, 0, cs, cs), Vector2i(cx, cy) * cs)
			var c := terrain.chunk(coord)
			for g in c.ground:
				counts[g] = counts.get(g, 0) + 1
			for b in c.biome:
				biomes[b] = biomes.get(b, 0) + 1
			for dep in c.deposit:
				deposits[dep] = deposits.get(dep, 0) + 1
	# Mark the world origin.
	img.set_pixel(half * cs, half * cs, Color.RED)
	img.save_png(out)
	var total := float(size * size)
	for g in counts:
		print("ground %s: %.1f%%" % [Terrain.ground_name(g), 100.0 * counts[g] / total])
	for b in biomes:
		print("biome %s: %.1f%%" % [Terrain.biome_name(b), 100.0 * biomes[b] / total])
	for dep in deposits:
		print("deposit %d: %.1f%%" % [dep, 100.0 * deposits[dep] / total])
	quit()
