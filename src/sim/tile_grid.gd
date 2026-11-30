class_name TileGrid
extends RefCounted
## Pure grid math shared by the simulation and the views.
##
## The world is an endless grid of square tiles. A tile is addressed by a
## Vector2i; tile (0, 0) covers world pixels [0, TILE_SIZE) on both axes.
## Nothing here touches nodes or rendering, so it is safe to unit test.

const TILE_SIZE := 32
const CHUNK_SIZE := 32 ## Tiles per chunk side (used by world gen in M3).


## Tile that contains a world-space position.
static func world_to_tile(world_pos: Vector2) -> Vector2i:
	return Vector2i(floori(world_pos.x / TILE_SIZE), floori(world_pos.y / TILE_SIZE))


## World-space position of a tile's top-left corner.
static func tile_to_world(tile: Vector2i) -> Vector2:
	return Vector2(tile.x * TILE_SIZE, tile.y * TILE_SIZE)


## World-space position of a tile's centre.
static func tile_center(tile: Vector2i) -> Vector2:
	return tile_to_world(tile) + Vector2(TILE_SIZE, TILE_SIZE) * 0.5


## Inclusive range of tiles that touch a world-space rectangle.
## Returns [first_tile, last_tile].
static func tiles_in_rect(world_rect: Rect2) -> Array[Vector2i]:
	var first := world_to_tile(world_rect.position)
	# Subtract a hair so a rect ending exactly on a tile edge doesn't include the next tile.
	var last := world_to_tile(world_rect.end - Vector2(0.001, 0.001))
	return [first, last]


## Chunk that contains a tile.
static func tile_to_chunk(tile: Vector2i) -> Vector2i:
	return Vector2i(floori(float(tile.x) / CHUNK_SIZE), floori(float(tile.y) / CHUNK_SIZE))


## Deterministic 0..1 value per tile, used for subtle ground variation.
## Same tile always gives the same value, on every machine.
static func tile_noise(tile: Vector2i, seed_value: int = 0) -> float:
	var h := hash(Vector3i(tile.x, tile.y, seed_value))
	return float(h & 0xFFFF) / 65535.0
