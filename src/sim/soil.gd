class_name Soil
extends RefCounted
## The land's natural soil, before anyone farms it: smooth patches of richer
## and poorer, wetter and drier ground. Deterministic per world seed.
## (World generation in M3 will replace the plain noise with biomes.)

static var _fertility_noise: FastNoiseLite
static var _moisture_noise: FastNoiseLite


static func _noise(seed_value: int, frequency: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = frequency
	n.fractal_octaves = 3
	return n


## Natural fertility of a tile, 0.2 (poor) to 0.95 (rich).
static func natural_fertility(tile: Vector2i) -> float:
	if _fertility_noise == null:
		_fertility_noise = _noise(1001, 0.035)
	var v := _fertility_noise.get_noise_2d(tile.x, tile.y) * 0.5 + 0.5
	return clampf(0.2 + v * 0.75, 0.0, 1.0)


## Natural moisture of a tile, 0.15 (dry) to 0.85 (wet).
static func natural_moisture(tile: Vector2i) -> float:
	if _moisture_noise == null:
		_moisture_noise = _noise(2002, 0.025)
	var v := _moisture_noise.get_noise_2d(tile.x, tile.y) * 0.5 + 0.5
	return clampf(0.15 + v * 0.7, 0.0, 1.0)
