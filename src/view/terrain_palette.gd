class_name TerrainPalette
extends RefCounted
## Colours for generated land, shared by the ground view and the map preview.
## Flat colour per ground type, nudged by a little per-tile noise and by
## hill shading (slopes facing the top-left light are brighter). Deposits
## tint their tile too, so forests and clay pits read when zoomed far out
## (DepositView draws the trees and stones themselves when zoomed in).

const GROUND_COLORS: Array[Color] = [
	Color(0.36, 0.52, 0.30), # Grass
	Color(0.25, 0.49, 0.31), # Meadow
	Color(0.52, 0.55, 0.32), # Dry grass
	Color(0.50, 0.49, 0.46), # Rock
	Color(0.22, 0.45, 0.66), # Water
	Color(0.80, 0.74, 0.52), # Sand
	Color(0.24, 0.38, 0.22), # Forest floor
	Color(0.29, 0.42, 0.33), # Marsh
]
const DEEP_WATER := Color(0.13, 0.30, 0.52)
## Colour each deposit (Terrain.Deposit) gives its tile when zoomed out.
const DEPOSIT_TINTS: Array[Color] = [
	Color(0, 0, 0, 0), # None
	Color(0.13, 0.30, 0.15), # Trees
	Color(0.66, 0.65, 0.62), # Stone
	Color(0.72, 0.45, 0.30), # Clay
]
## How strongly slopes brighten or darken the ground.
const SHADE_STRENGTH := 3.5
## How much higher ground is lightened overall (reads as hills when zoomed out).
const HEIGHT_TINT := 0.10


## The colour of one tile of `terrain`.
static func tile_color(terrain: Terrain, tile: Vector2i) -> Color:
	var g := terrain.ground_at(tile)
	var e := terrain.elevation_at(tile)
	var n := TileGrid.tile_noise(tile, terrain.world_seed) - 0.5
	if g == Terrain.Ground.WATER:
		# Deeper water (lower ground) is darker; a faint ripple per tile.
		var depth := clampf((Terrain.LAKE_LEVEL + 0.1 - e) / 0.2, 0.0, 1.0)
		return GROUND_COLORS[g].lerp(DEEP_WATER, depth).lightened(n * 0.04)
	var col: Color = GROUND_COLORS[g]
	# Light from the top-left: compare with the ground two tiles up and left
	# (two, not one, so the shading follows hills rather than tiny bumps).
	var slope := e - terrain.elevation_at(tile - Vector2i(2, 2))
	var shade := clampf(slope * SHADE_STRENGTH, -0.10, 0.10)
	col = col.lightened(shade) if shade > 0.0 else col.darkened(-shade)
	col = col.lightened((e - 0.5) * HEIGHT_TINT)
	# A touch of per-tile variation so flat ground isn't graph paper.
	col = col.darkened(0.04 + n * 0.06)
	if g == Terrain.Ground.ROCK:
		col = col.lightened(n * 0.12)  # Mottled stones.
	var dep := terrain.deposit_at(tile)
	if dep != Terrain.Deposit.NONE:
		col = col.lerp(DEPOSIT_TINTS[dep], 0.55)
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
