class_name BeltLine
extends RefCounted
## A run of belts facing the same way, one feeding the next, treated as one
## long pair of lanes. The first tile may be a curve (items come in from the
## side and turn). The line may hand its items on to another line.
## Built by BeltSystem from the placed belts.

const LEFT := 0
const RIGHT := 1

## Belt tiles from the upstream end to the downstream end.
var tiles: Array[Vector2i] = []
## Per tile: true where the line runs underground between an underpass pair.
var hidden: Array[bool] = []
## Stretches (start, end in units) that run underground, from the middle of
## each entrance to the middle of its exit. Items there aren't drawn.
var underground: Array[Vector2i] = []
## Direction of travel (a Facing constant).
var facing: int
## Units moved per tick.
var speed: int
## [left lane, right lane], seen in the direction of travel.
var lanes: Array[BeltLane] = []
## If the first tile is a curve: the direction items travel as they come in
## (a Facing constant, at right angles to `facing`); otherwise -1.
var curve_from := -1
## The line this one hands its items to, or null.
var next: BeltLine
## -1: items carry on into `next` lane for lane (a straight join or a curve).
## 0 or 1: side-loading; both lanes feed `next`'s lane of that index at `next_pos`.
var next_lane := -1
## Where side-loaded items enter `next`, in units from its start.
var next_pos := 0
## If this line ends in a splitter: that splitter (it moves the items on).
var router: BeltSystem.Splitter


func _init(p_tiles: Array[Vector2i], p_facing: int, p_speed: int) -> void:
	tiles = p_tiles
	facing = p_facing
	speed = p_speed
	var units := tiles.size() * BeltLane.UNITS_PER_TILE
	lanes = [BeltLane.new(units), BeltLane.new(units)]
	hidden.resize(tiles.size())
	hidden.fill(false)


## True if the first tile turns.
func is_curve() -> bool:
	return curve_from >= 0


## Points `lane`'s hand-over at `next` (call after setting next/next_lane).
func link(p_next: BeltLine, p_next_lane: int, p_next_pos: int) -> void:
	next = p_next
	next_lane = p_next_lane
	next_pos = p_next_pos
	for lane in lanes:
		lane.end_margin = 0 if next else BeltLane.END_MARGIN


## Advances both lanes by one tick, handing items to `next` where linked.
func tick() -> void:
	for i in 2:
		if next == null or router != null:
			lanes[i].tick(speed)
		elif next_lane < 0:
			lanes[i].tick(speed, next.lanes[i])
		else:
			lanes[i].tick(speed, next.lanes[next_lane], next_pos)


## World-space position of a point `pos` units along `lane`.
func world_position(lane: int, pos: float) -> Vector2:
	var ts := float(TileGrid.TILE_SIZE)
	var fwd := Vector2(Facing.to_vector(facing))
	if is_curve() and pos < BeltLane.UNITS_PER_TILE:
		# Quarter circle around the inside corner of the curve tile.
		var come := Vector2(Facing.to_vector(curve_from))
		var corner := TileGrid.tile_center(tiles[0]) + (fwd - come) * ts * 0.5
		var come_left := Vector2(come.y, -come.x)
		var left_is_inner := come_left.is_equal_approx(fwd)
		var inner := (lane == LEFT) == left_is_inner
		var radius := ts * (0.25 if inner else 0.75)
		var a := pos / BeltLane.UNITS_PER_TILE * PI * 0.5
		return corner + (-fwd * cos(a) + come * sin(a)) * radius
	var left := Vector2(fwd.y, -fwd.x)
	var start := TileGrid.tile_center(tiles[0]) - fwd * ts * 0.5
	var side := ts * 0.25 * (-1.0 if lane == LEFT else 1.0)
	return start + fwd * (pos / BeltLane.UNITS_PER_TILE * ts) - left * side


## Direction of travel at `pos` units along the line (turns on a curve).
func direction_at(pos: float) -> Vector2:
	var fwd := Vector2(Facing.to_vector(facing))
	if is_curve() and pos < BeltLane.UNITS_PER_TILE:
		var come := Vector2(Facing.to_vector(curve_from))
		var a := pos / BeltLane.UNITS_PER_TILE * PI * 0.5
		return (come * cos(a) + fwd * sin(a)).normalized()
	return fwd


## Which lane a world point is nearer to.
func lane_at(world_pos: Vector2) -> int:
	var fwd := Vector2(Facing.to_vector(facing))
	var left := Vector2(fwd.y, -fwd.x)
	var rel := world_pos - TileGrid.tile_center(tiles[tiles.size() - 1])
	return LEFT if rel.dot(left) > 0.0 else RIGHT


## How far along the line (in units) a world point is.
func distance_along(world_pos: Vector2) -> int:
	var fwd := Vector2(Facing.to_vector(facing))
	var ts := float(TileGrid.TILE_SIZE)
	var start := TileGrid.tile_center(tiles[0]) - fwd * ts * 0.5
	return roundi((world_pos - start).dot(fwd) / ts * BeltLane.UNITS_PER_TILE)


## True if `pos` units along the line is underground (not drawn).
func is_hidden_at(pos: float) -> bool:
	for span in underground:
		if pos > span.x and pos < span.y:
			return true
	return false


## Total items on both lanes.
func item_count() -> int:
	return lanes[LEFT].count() + lanes[RIGHT].count()
