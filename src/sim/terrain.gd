class_name Terrain
extends RefCounted
## The generated land of one world: height, ground type and natural soil for
## every tile, made from noise and the world seed.
##
## The land is generated chunk by chunk (32x32 tiles) the first time anything
## asks about it, and cached. The same seed always makes the same land, so a
## save only needs the seed: generated land is never stored.

## Emitted after `reseed()`, so views can throw away what they drew.
signal reseeded

## What the ground is, before anyone builds or farms on it.
enum Ground {
	GRASS, ## Ordinary prairie grass.
	MEADOW, ## Lush, wetter lowland grass.
	DRY_GRASS, ## Thin, drier grass on poor or high ground.
	ROCK, ## Bare rock outcrop on hilltops: buildable, but can't be farmed.
}

const GROUND_NAMES: Array[String] = ["Grass", "Meadow", "Dry grass", "Rock"]
## Forget generated chunks beyond this many (they're cheap to make again).
const MAX_CACHED_CHUNKS := 2048
## Tiles around the world origin kept free of rock, so every start is farmable.
const START_RADIUS := 16.0
## Elevation (0..1) above which rock can appear, before the start-area bonus.
const ROCK_LINE := 0.70
## Highest elevation a tile can have; ground near it reads as hilltops.
const MAX_ELEVATION := 1.0

## The seed this land was made from.
var world_seed := 0

var _elevation: FastNoiseLite
var _rockiness: FastNoiseLite
var _fertility: FastNoiseLite
var _moisture: FastNoiseLite
var _chunks: Dictionary[Vector2i, Chunk] = {}


## One generated 32x32 piece of land. Values are stored row by row; use
## `index()` to find a tile.
class Chunk:
	extends RefCounted
	## Which chunk this is (see TileGrid.tile_to_chunk).
	var coord: Vector2i
	## Height of each tile, 0 (low) to 1 (high).
	var elevation := PackedFloat32Array()
	## Natural fertility of each tile, 0..1.
	var fertility := PackedFloat32Array()
	## Natural moisture of each tile, 0..1.
	var moisture := PackedFloat32Array()
	## Ground type of each tile (Terrain.Ground).
	var ground := PackedByteArray()

	## Position of `tile` in this chunk's arrays.
	func index(tile: Vector2i) -> int:
		var cs := TileGrid.CHUNK_SIZE
		return posmod(tile.y, cs) * cs + posmod(tile.x, cs)


func _init(p_seed: int = 0) -> void:
	_setup(p_seed)


## Replaces the land with the land of another seed.
func reseed(p_seed: int) -> void:
	_setup(p_seed)
	reseeded.emit()


## Human-readable name of a ground type.
static func ground_name(ground: int) -> String:
	return GROUND_NAMES[ground] if ground >= 0 and ground < GROUND_NAMES.size() else "?"


## The generated chunk at chunk coordinate `coord`.
func chunk(coord: Vector2i) -> Chunk:
	var c: Chunk = _chunks.get(coord)
	if c == null:
		if _chunks.size() >= MAX_CACHED_CHUNKS:
			_chunks.clear()
		c = _generate(coord)
		_chunks[coord] = c
	return c


## How many chunks are generated and cached right now.
func cached_chunks() -> int:
	return _chunks.size()


## Ground type of a tile (Terrain.Ground).
func ground_at(tile: Vector2i) -> int:
	var c := chunk(TileGrid.tile_to_chunk(tile))
	return c.ground[c.index(tile)]


## Height of a tile, 0 (low) to 1 (high).
func elevation_at(tile: Vector2i) -> float:
	var c := chunk(TileGrid.tile_to_chunk(tile))
	return c.elevation[c.index(tile)]


## Natural fertility of a tile, about 0.2 (poor) to 0.95 (rich).
func natural_fertility(tile: Vector2i) -> float:
	var c := chunk(TileGrid.tile_to_chunk(tile))
	return c.fertility[c.index(tile)]


## Natural moisture of a tile, about 0.15 (dry) to 0.85 (wet).
func natural_moisture(tile: Vector2i) -> float:
	var c := chunk(TileGrid.tile_to_chunk(tile))
	return c.moisture[c.index(tile)]


## True if a tile can be tilled into a field (not rock).
func can_till(tile: Vector2i) -> bool:
	return ground_at(tile) != Ground.ROCK


func _setup(p_seed: int) -> void:
	world_seed = p_seed
	# Noise seeds are 32-bit; spread each layer apart so they don't line up.
	var base := posmod(p_seed, 1_000_000_007)
	_elevation = _noise(base * 7 + 11, 0.011, 3)
	_rockiness = _noise(base * 7 + 3003, 0.09, 2)
	_fertility = _noise(base + 1001, 0.035, 3)
	_moisture = _noise(base + 2002, 0.025, 3)
	_chunks.clear()


static func _noise(seed_value: int, frequency: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_value % 2_000_000_000
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = frequency
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	return n


## Raw height of a tile from noise, 0..1, gently flattened near the start.
func _raw_elevation(x: int, y: int) -> float:
	# FBM simplex sits mostly in -0.6..0.6; stretch it to fill 0..1.
	var e := clampf(_elevation.get_noise_2d(x, y) * 0.85 + 0.5, 0.0, 1.0)
	var d := sqrt(float(x * x + y * y))
	if d < START_RADIUS * 2.0:
		# Pull the start area toward the middle height: open, gentle ground.
		var w := 1.0 - clampf((d - START_RADIUS) / START_RADIUS, 0.0, 1.0)
		e = lerpf(e, minf(e, 0.55), w)
	return e


func _generate(coord: Vector2i) -> Chunk:
	var cs := TileGrid.CHUNK_SIZE
	var n := cs * cs
	var c := Chunk.new()
	c.coord = coord
	c.elevation.resize(n)
	c.fertility.resize(n)
	c.moisture.resize(n)
	c.ground.resize(n)
	var first := coord * cs
	var i := 0
	for ly in cs:
		var y := first.y + ly
		for lx in cs:
			var x := first.x + lx
			var e := _raw_elevation(x, y)
			var fn := _fertility.get_noise_2d(x, y) * 0.5 + 0.5
			var mn := _moisture.get_noise_2d(x, y) * 0.5 + 0.5
			# Lowlands collect water and topsoil; hilltops are thin and dry.
			var low := 1.0 - e
			var f := clampf(0.2 + 0.75 * clampf(fn * 0.8 + (low - 0.5) * 0.4 + 0.1, 0.0, 1.0), 0.0, 1.0)
			var m := clampf(0.15 + 0.7 * clampf(mn * 0.8 + (low - 0.5) * 0.4 + 0.1, 0.0, 1.0), 0.0, 1.0)
			c.elevation[i] = e
			c.fertility[i] = f
			c.moisture[i] = m
			c.ground[i] = _ground_for(e, m, _rockiness.get_noise_2d(x, y))
			i += 1
	return c


## Picks a ground type from height, moisture and a patchy rock noise.
static func _ground_for(elevation: float, moisture: float, rock_noise: float) -> int:
	# Rock shows on high ground, more of it the higher you go.
	if elevation > ROCK_LINE and rock_noise > 0.42 - (elevation - ROCK_LINE) * 4.0:
		return Ground.ROCK
	if moisture > 0.62 and elevation < 0.5:
		return Ground.MEADOW
	if moisture < 0.33 or elevation > 0.66:
		return Ground.DRY_GRASS
	return Ground.GRASS
