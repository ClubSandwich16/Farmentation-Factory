class_name PlacedBuilding
extends RefCounted
## One building standing in the world.

## Unique per world; handy for saves and for telling two chests apart.
var uid: int
var def: BuildingDef
## Top-left tile of the footprint.
var origin: Vector2i
## One of the Facing constants.
var facing: int


func _init(p_uid: int, p_def: BuildingDef, p_origin: Vector2i, p_facing: int) -> void:
	uid = p_uid
	def = p_def
	origin = p_origin
	facing = p_facing


## Footprint size in tiles, after rotation.
func size() -> Vector2i:
	return def.footprint(facing)


## Every tile this building covers.
func tiles() -> Array[Vector2i]:
	return BuildingGrid.footprint_tiles(origin, size())
