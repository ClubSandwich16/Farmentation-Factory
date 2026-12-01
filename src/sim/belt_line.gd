class_name BeltLine
extends RefCounted
## A run of straight belts facing the same way, one feeding the next, treated
## as one long pair of lanes. Built by BeltSystem from the placed belts.

const LEFT := 0
const RIGHT := 1

## Belt tiles from the upstream end to the downstream end.
var tiles: Array[Vector2i] = []
## Direction of travel (a Facing constant).
var facing: int
## Units moved per tick.
var speed: int
## [left lane, right lane], seen in the direction of travel.
var lanes: Array[BeltLane] = []


func _init(p_tiles: Array[Vector2i], p_facing: int, p_speed: int) -> void:
	tiles = p_tiles
	facing = p_facing
	speed = p_speed
	var units := tiles.size() * BeltLane.UNITS_PER_TILE
	lanes = [BeltLane.new(units), BeltLane.new(units)]


## Advances both lanes by one tick.
func tick() -> void:
	lanes[LEFT].tick(speed)
	lanes[RIGHT].tick(speed)


## World-space position of a point `pos` units along `lane`.
func world_position(lane: int, pos: float) -> Vector2:
	var fwd := Vector2(Facing.to_vector(facing))
	var left := Vector2(fwd.y, -fwd.x)
	var ts := float(TileGrid.TILE_SIZE)
	var start := TileGrid.tile_center(tiles[0]) - fwd * ts * 0.5
	var side := ts * 0.25 * (-1.0 if lane == LEFT else 1.0)
	return start + fwd * (pos / BeltLane.UNITS_PER_TILE * ts) - left * side


## Which lane a world point is nearer to.
func lane_at(world_pos: Vector2) -> int:
	var fwd := Vector2(Facing.to_vector(facing))
	var left := Vector2(fwd.y, -fwd.x)
	var rel := world_pos - TileGrid.tile_center(tiles[0])
	return LEFT if rel.dot(left) > 0.0 else RIGHT


## How far along the line (in units) a world point is.
func distance_along(world_pos: Vector2) -> int:
	var fwd := Vector2(Facing.to_vector(facing))
	var ts := float(TileGrid.TILE_SIZE)
	var start := TileGrid.tile_center(tiles[0]) - fwd * ts * 0.5
	return roundi((world_pos - start).dot(fwd) / ts * BeltLane.UNITS_PER_TILE)


## Total items on both lanes.
func item_count() -> int:
	return lanes[LEFT].count() + lanes[RIGHT].count()
