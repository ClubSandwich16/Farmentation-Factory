class_name Terrain
extends RefCounted
## The generated land of one world: height, biome, ground type, natural soil
## and resource deposits for every tile, made from noise and the world seed.
##
## The land is generated chunk by chunk (32x32 tiles) the first time anything
## asks about it, and cached. The same seed always makes the same land, so a
## save only needs the seed plus what the player has changed: how much of each
## deposit has been gathered (`mined`).

## Emitted after `reseed()`, so views can throw away what they drew.
signal reseeded
## Emitted when gathering changes a deposit (amount down, or used up).
signal deposit_changed(tile: Vector2i)

## What the ground is, before anyone builds or farms on it.
enum Ground {
	GRASS, ## Ordinary prairie grass.
	MEADOW, ## Lush, wetter lowland grass.
	DRY_GRASS, ## Thin, drier grass on poor or high ground.
	ROCK, ## Bare rock: buildable, but can't be farmed.
	WATER, ## Rivers and lakes: nothing can be built or farmed.
	SAND, ## River banks, lake shores and dry plains: buildable, poor to farm.
	FOREST, ## Forest floor: dark ground under and between trees.
	MARSH, ## Waterlogged wetland ground: farmable but very wet.
}

## Large regions with their own look, soil and resources.
enum Biome {
	PRAIRIE, ## Rolling grassland with good soil: corn and soy country.
	DRY_PLAINS, ## Drier grass and sand: wheat country, needs irrigation later.
	FOREST, ## Woods: timber.
	HILLS, ## High ground: rock, stone.
	WETLANDS, ## Low and wet: marsh, ponds, clay (and pests, later).
	RIVER_VALLEY, ## The land along rivers: wet, fertile, clay in the banks.
}

## Natural resources that sit on a tile and can be gathered.
enum Deposit { NONE, TREES, STONE, CLAY }

const GROUND_NAMES: Array[String] = ["Grass", "Meadow", "Dry grass", "Rock", "Water", "Sand", "Forest floor", "Marsh"]
const BIOME_NAMES: Array[String] = ["Prairie", "Dry plains", "Forest", "Hills", "Wetlands", "River valley"]
## Forget generated chunks beyond this many (they're cheap to make again).
const MAX_CACHED_CHUNKS := 2048
## Tiles around the world origin kept free of rock, water, trees and
## deposits, so every start is open, farmable ground.
const START_RADIUS := 16.0
## Elevation (0..1) above which rock begins (hills start a little lower).
const ROCK_LINE := 0.70
## Lakes fill ground below this elevation.
const LAKE_LEVEL := 0.12
## Half-width of a river channel, in river-noise units (wider = wider rivers).
const RIVER_WIDTH := 0.018
## Half-width of the valley around a river that counts as river valley.
const VALLEY_WIDTH := 0.08

## The seed this land was made from.
var world_seed := 0
## How much has been gathered from each deposit tile: tile -> amount taken.
## This is the only generated-land state a save has to store.
var mined: Dictionary[Vector2i, int] = {}

var _elevation: FastNoiseLite
var _rockiness: FastNoiseLite
var _fertility: FastNoiseLite
var _moisture: FastNoiseLite
var _climate: FastNoiseLite
var _woods: FastNoiseLite
var _river: FastNoiseLite
var _patches: FastNoiseLite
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
	## Biome of each tile (Terrain.Biome).
	var biome := PackedByteArray()
	## Deposit on each tile (Terrain.Deposit).
	var deposit := PackedByteArray()
	## Starting size of each tile's deposit, before any gathering.
	var deposit_amount := PackedInt32Array()

	## Position of `tile` in this chunk's arrays.
	func index(tile: Vector2i) -> int:
		var cs := TileGrid.CHUNK_SIZE
		return posmod(tile.y, cs) * cs + posmod(tile.x, cs)


func _init(p_seed: int = 0) -> void:
	_setup(p_seed)


## Replaces the land with the untouched land of another seed.
func reseed(p_seed: int) -> void:
	_setup(p_seed)
	reseeded.emit()


## Human-readable name of a ground type.
static func ground_name(ground: int) -> String:
	return GROUND_NAMES[ground] if ground >= 0 and ground < GROUND_NAMES.size() else "?"


## Human-readable name of a biome.
static func biome_name(biome: int) -> String:
	return BIOME_NAMES[biome] if biome >= 0 and biome < BIOME_NAMES.size() else "?"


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


## Biome of a tile (Terrain.Biome).
func biome_at(tile: Vector2i) -> int:
	var c := chunk(TileGrid.tile_to_chunk(tile))
	return c.biome[c.index(tile)]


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


## The deposit on a tile (Terrain.Deposit), or NONE once it's used up.
func deposit_at(tile: Vector2i) -> int:
	return chunk(TileGrid.tile_to_chunk(tile)).deposit[_index(tile)] if deposit_left(tile) > 0 else Deposit.NONE


## How much is left in a tile's deposit (0 if none).
func deposit_left(tile: Vector2i) -> int:
	var c := chunk(TileGrid.tile_to_chunk(tile))
	var i := c.index(tile)
	if c.deposit[i] == Deposit.NONE:
		return 0
	return maxi(0, c.deposit_amount[i] - mined.get(tile, 0))


## Takes up to `amount` from a tile's deposit. Returns how much was taken.
func take(tile: Vector2i, amount: int = 1) -> int:
	var n := mini(amount, deposit_left(tile))
	if n <= 0:
		return 0
	mined[tile] = mined.get(tile, 0) + n
	deposit_changed.emit(tile)
	return n


## Restores gathering state from a save (replaces `mined`). Emits
## `reseeded` so views redraw every deposit.
func restore_mined(p_mined: Dictionary[Vector2i, int]) -> void:
	mined = p_mined
	reseeded.emit()


## True if buildings can stand on a tile: not water, and not under trees.
func can_build(tile: Vector2i) -> bool:
	return ground_at(tile) != Ground.WATER and deposit_at(tile) != Deposit.TREES


## True if a tile can be tilled into a field: soil, with nothing on it.
func can_till(tile: Vector2i) -> bool:
	var g := ground_at(tile)
	return g != Ground.ROCK and g != Ground.WATER and deposit_at(tile) == Deposit.NONE


static func _index(tile: Vector2i) -> int:
	var cs := TileGrid.CHUNK_SIZE
	return posmod(tile.y, cs) * cs + posmod(tile.x, cs)


func _setup(p_seed: int) -> void:
	world_seed = p_seed
	mined = {}
	# Noise seeds are 32-bit; spread each layer apart so they don't line up.
	var base := posmod(p_seed, 1_000_000_007)
	_elevation = _noise(base * 7 + 11, 0.011, 3)
	_rockiness = _noise(base * 7 + 3003, 0.09, 2)
	_fertility = _noise(base + 1001, 0.035, 3)
	_moisture = _noise(base + 2002, 0.025, 3)
	_climate = _noise(base * 7 + 4004, 0.0035, 2)
	_woods = _noise(base * 7 + 5005, 0.008, 2)
	_river = _noise(base * 7 + 6006, 0.002, 2)
	_patches = _noise(base * 7 + 7007, 0.07, 2)
	# Rivers wander: warp where the river noise is sampled.
	_river.domain_warp_enabled = true
	_river.domain_warp_amplitude = 30.0
	_river.domain_warp_frequency = 0.012
	_chunks.clear()


static func _noise(seed_value: int, frequency: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_value % 2_000_000_000
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = frequency
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	return n


## How far into the start area a tile is: 1 near the origin, fading to 0 at
## twice `radius`.
static func _start_weight(x: int, y: int, radius: float) -> float:
	var d := sqrt(float(x * x + y * y))
	return 1.0 - clampf((d - radius) / radius, 0.0, 1.0)


## Height of a tile from noise, 0..1, gently flattened near the start.
func _raw_elevation(x: int, y: int) -> float:
	# FBM simplex sits mostly in -0.6..0.6; stretch it to fill 0..1.
	var e := clampf(_elevation.get_noise_2d(x, y) * 0.85 + 0.5, 0.0, 1.0)
	var w := _start_weight(x, y, START_RADIUS)
	if w > 0.0:
		# Pull the start area toward the middle height: open, gentle ground.
		e = lerpf(e, clampf(e, 0.35, 0.55), w)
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
	c.biome.resize(n)
	c.deposit.resize(n)
	c.deposit_amount.resize(n)
	var first := coord * cs
	var i := 0
	for ly in cs:
		var y := first.y + ly
		for lx in cs:
			_generate_tile(c, i, first.x + lx, y)
			i += 1
	return c


func _generate_tile(c: Chunk, i: int, x: int, y: int) -> void:
	var e := _raw_elevation(x, y)
	var start := _start_weight(x, y, START_RADIUS)
	# Climate: big wet and dry regions, hundreds of tiles across.
	var wet := clampf(_climate.get_noise_2d(x, y) * 1.1 + 0.5, 0.0, 1.0)
	# Rivers run where the warped river noise crosses zero; keep them off the start.
	var river := absf(_river.get_noise_2d(x, y)) + start * 0.15
	# 1 on the river, falling to 0 at the edge of its valley.
	var near_river := 1.0 - clampf(river / VALLEY_WIDTH, 0.0, 1.0)

	# Soil: lowlands and river valleys collect water and topsoil.
	var fn := _fertility.get_noise_2d(x, y) * 0.5 + 0.5
	var mn := _moisture.get_noise_2d(x, y) * 0.5 + 0.5
	var low := 1.0 - e
	var f := clampf(fn * 0.75 + (low - 0.5) * 0.35 + near_river * 0.25 + 0.05, 0.0, 1.0)
	var m := clampf(mn * 0.55 + (wet - 0.5) * 0.6 + (low - 0.5) * 0.3 + near_river * 0.3 + 0.15, 0.0, 1.0)

	var biome := _biome_for(e, wet, _woods.get_noise_2d(x, y), near_river)
	var water := river < RIVER_WIDTH or e < LAKE_LEVEL
	if biome == Biome.WETLANDS and e < 0.42 and _climate.get_noise_2d(x * 9, y * 9) > 0.35:
		water = true  # Ponds dot the wetlands.
	if start > 0.0:
		water = false
	var ground: int
	if water:
		ground = Ground.WATER
	elif start <= 0.0 and (river < RIVER_WIDTH * 1.9 or e < LAKE_LEVEL + 0.025):
		ground = Ground.SAND  # Banks and shores.
	else:
		ground = _ground_for(biome, e, m, _rockiness.get_noise_2d(x, y), _woods.get_noise_2d(x * 5 + 900, y * 5), start)

	# Sand makes poor soil; marsh is soaked.
	if ground == Ground.SAND:
		f *= 0.5
	elif ground == Ground.MARSH:
		m = maxf(m, 0.85)
	c.elevation[i] = e
	c.fertility[i] = clampf(0.2 + 0.75 * f, 0.0, 1.0)
	c.moisture[i] = clampf(0.15 + 0.7 * m, 0.0, 1.0)
	c.ground[i] = ground
	c.biome[i] = biome
	if start > 0.0 or ground == Ground.WATER:
		c.deposit[i] = Deposit.NONE
		c.deposit_amount[i] = 0
	else:
		var pick := _deposit_for(biome, ground, x, y, near_river)
		c.deposit[i] = pick.x
		c.deposit_amount[i] = pick.y


## Which biome a tile is in, from height, climate, woodiness and rivers.
static func _biome_for(elevation: float, wet: float, woods: float, near_river: float) -> int:
	if elevation > ROCK_LINE - 0.02:
		return Biome.HILLS
	if near_river > 0.0:
		return Biome.RIVER_VALLEY
	if wet > 0.66 and elevation < 0.48:
		return Biome.WETLANDS
	if wet < 0.34:
		return Biome.DRY_PLAINS
	if woods > 0.05:
		return Biome.FOREST
	return Biome.PRAIRIE


## Picks a ground type for dry land in a biome.
static func _ground_for(biome: int, elevation: float, moisture: float, rock_noise: float, dune: float, start: float) -> int:
	# Rock shows on high ground, more of it the higher you go; never at the start.
	if start <= 0.0 and elevation > ROCK_LINE and rock_noise > 0.42 - (elevation - ROCK_LINE) * 4.0:
		return Ground.ROCK
	match biome:
		Biome.FOREST:
			return Ground.FOREST
		Biome.WETLANDS:
			return Ground.MARSH if moisture > 0.72 else Ground.MEADOW
		Biome.DRY_PLAINS:
			return Ground.SAND if start <= 0.0 and dune > 0.3 else Ground.DRY_GRASS
		Biome.HILLS:
			return Ground.DRY_GRASS
	if moisture > 0.62 and elevation < 0.5:
		return Ground.MEADOW
	if moisture < 0.3:
		return Ground.DRY_GRASS
	return Ground.GRASS


## The deposit on a tile as (Deposit, amount). Deterministic per tile and seed.
func _deposit_for(biome: int, ground: int, x: int, y: int, near_river: float) -> Vector2i:
	var roll := TileGrid.tile_noise(Vector2i(x, y), world_seed + 17)
	var patch := _patches.get_noise_2d(x + 5000, y)
	# Trees: thick in forests, a few lone trees on prairie, valleys and wetlands.
	var tree_chance := 0.0
	match biome:
		Biome.FOREST:
			tree_chance = 0.5
		Biome.PRAIRIE, Biome.RIVER_VALLEY:
			tree_chance = 0.012
		Biome.WETLANDS:
			tree_chance = 0.05
	if ground == Ground.SAND or ground == Ground.ROCK:
		tree_chance = 0.0
	if roll < tree_chance:
		return Vector2i(Deposit.TREES, 3 + int(roll * 1000.0) % 4)
	# Stone: patches on rock and across the hills.
	if (ground == Ground.ROCK or biome == Biome.HILLS) and patch > 0.25:
		return Vector2i(Deposit.STONE, 60 + int((patch - 0.25) * 500.0))
	# Clay: along river banks and in wetland patches.
	if (near_river > 0.5 or biome == Biome.WETLANDS) and patch < -0.3:
		return Vector2i(Deposit.CLAY, 50 + int((-patch - 0.3) * 500.0))
	return Vector2i(Deposit.NONE, 0)
