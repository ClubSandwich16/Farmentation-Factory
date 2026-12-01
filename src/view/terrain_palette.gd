class_name TerrainPalette
extends RefCounted
## Colours for generated land, shared by the ground view and the map preview.
## Flat colour per ground type, nudged by a little per-tile noise and by
## hill shading (slopes facing the top-left light are brighter).

const GROUND_COLORS: Array[Color] = [
	Color(0.36, 0.52, 0.30), # Grass
	Color(0.25, 0.49, 0.31), # Meadow
	Color(0.52, 0.55, 0.32), # Dry grass
	Color(0.50, 0.49, 0.46), # Rock
]
## How strongly slopes brighten or darken the ground.
const SHADE_STRENGTH := 3.5
## How much higher ground is lightened overall (reads as hills when zoomed out).
const HEIGHT_TINT := 0.10


## The colour of one tile of `terrain`.
static func tile_color(terrain: Terrain, tile: Vector2i) -> Color:
	var g := terrain.ground_at(tile)
	var col: Color = GROUND_COLORS[g]
	var e := terrain.elevation_at(tile)
	# Light from the top-left: compare with the ground two tiles up and left
	# (two, not one, so the shading follows hills rather than tiny bumps).
	var slope := e - terrain.elevation_at(tile - Vector2i(2, 2))
	var shade := clampf(slope * SHADE_STRENGTH, -0.10, 0.10)
	col = col.lightened(shade) if shade > 0.0 else col.darkened(-shade)
	col = col.lightened((e - 0.5) * HEIGHT_TINT)
	# A touch of per-tile variation so flat ground isn't graph paper.
	var n := TileGrid.tile_noise(tile, terrain.world_seed) - 0.5
	col = col.darkened(0.04 + n * 0.06)
	if g == Terrain.Ground.ROCK:
		# Rock is mottled: lighter and darker stones.
		col = col.lightened(n * 0.12)
	return col


## A whole chunk as an image, one pixel per tile.
static func chunk_image(terrain: Terrain, chunk: Vector2i) -> Image:
	var cs := TileGrid.CHUNK_SIZE
	var img := Image.create(cs, cs, false, Image.FORMAT_RGB8)
	var first := chunk * cs
	for y in cs:
		for x in cs:
			img.set_pixel(x, y, tile_color(terrain, first + Vector2i(x, y)))
	return img
