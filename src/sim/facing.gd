class_name Facing
extends RefCounted
## The four directions a building can face, as ints 0..3, clockwise from north.

const NORTH := 0
const EAST := 1
const SOUTH := 2
const WEST := 3

const NAMES: Array[String] = ["North", "East", "South", "West"]


## Turn clockwise by `steps` quarter turns (negative turns anticlockwise).
static func turn(facing: int, steps: int = 1) -> int:
	return posmod(facing + steps, 4)


## Unit tile offset pointing the way `facing` faces (north is -y on screen).
static func to_vector(facing: int) -> Vector2i:
	match posmod(facing, 4):
		NORTH:
			return Vector2i(0, -1)
		EAST:
			return Vector2i(1, 0)
		SOUTH:
			return Vector2i(0, 1)
		_:
			return Vector2i(-1, 0)


## A north-facing footprint turned to `facing`: east and west swap width and height.
static func rotate_size(size: Vector2i, facing: int) -> Vector2i:
	return Vector2i(size.y, size.x) if posmod(facing, 2) == 1 else size
