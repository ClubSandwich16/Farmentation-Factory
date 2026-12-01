class_name TrainSystem
extends SimSystem
## Trains: locomotives and wagons running on rail.
##
## A train is a line of cars, each CAR_LENGTH tiles long, head first. Its
## position is the list of rail tiles it covers (`trail`, head tile first)
## plus how far the head has got through the head tile (`offset`, 0..1 from
## the tile's entry edge to its exit edge). Cars follow the trail, so they
## bend round curves. A train moves only if it has a locomotive and is set
## running; it stops at the end of the line or right behind another train.
## Until schedules arrive it runs straight on at junctions where it can.
##
## Wagons carry cargo. Each wagon has a PlacedBuilding (not on the grid) that
## holds its inventory, so inserters load and unload it like a chest while
## the train stands still.

## Emitted when trains are added, removed or coupled.
signal trains_changed

## Tiles per car.
const CAR_LENGTH := 2
## Top speed and acceleration, tiles per second (per second).
const MAX_SPEED := 7.0
const ACCELERATION := 2.5
const BRAKING := 6.0


## One car: a locomotive or a wagon.
class Car:
	extends RefCounted
	var def: BuildingDef
	## Wagons: storage the inserters see. Null for locomotives.
	var cargo: PlacedBuilding


## One train.
class Train:
	extends RefCounted
	var cars: Array[Car] = []
	## Rail tiles covered, head first. Always cars * CAR_LENGTH + 1 long.
	var trail: Array[Vector2i] = []
	## Fraction of the head tile the head has crossed.
	var offset := 0.5
	## The tile the head will enter next, or null if it hasn't chosen (or can't).
	var next: Variant = null
	var speed := 0.0
	## True while set to run.
	var running := false

	## The heading of the head: from the tile behind into the head tile.
	func heading() -> Vector2i:
		return trail[0] - trail[1]

	func has_locomotive() -> bool:
		for c in cars:
			if c.def.train_part == &"locomotive":
				return true
		return false


var trains: Array[Train] = []

var _grid: BuildingGrid
var _rails: RailSystem
## Tile -> the train covering it (rebuilt every tick).
var _occupied: Dictionary[Vector2i, Train] = {}


func _init(grid: BuildingGrid, rails: RailSystem) -> void:
	_grid = grid
	_rails = rails


## The train covering `tile`, or null.
func train_at(tile: Vector2i) -> Train:
	_index()
	return _occupied.get(tile)


## True if a car of `def` could be put on `tile` facing `facing`: rail
## there and along the track behind it, and no train in the way (or, for a
## wagon, right behind the end of a train it would couple to).
func can_place(def: BuildingDef, tile: Vector2i, facing: int) -> bool:
	if _couple_target(tile) != null:
		return true
	return _new_trail(tile, Facing.to_vector(facing), CAR_LENGTH + 1).size() == CAR_LENGTH + 1


## Puts a car of `def` on `tile`. Right behind the last car of a train it
## couples on; otherwise it starts a new train facing `facing`. Returns the
## train, or null if it doesn't fit.
func place(def: BuildingDef, tile: Vector2i, facing: int) -> Train:
	var car := Car.new()
	car.def = def
	if def.inventory_slots > 0:
		car.cargo = PlacedBuilding.new(0, def, tile, facing)
	var target := _couple_target(tile)
	if target:
		var extra := _extend_back(target, CAR_LENGTH)
		if extra.is_empty():
			return null
		target.trail.append_array(extra)
		target.cars.append(car)
		trains_changed.emit()
		return target
	var trail := _new_trail(tile, Facing.to_vector(facing), CAR_LENGTH + 1)
	if trail.size() != CAR_LENGTH + 1:
		return null
	var t := Train.new()
	t.cars.append(car)
	t.trail = trail
	trains.append(t)
	trains_changed.emit()
	return t


## Removes a whole train (its cargo is lost).
func remove(t: Train) -> void:
	trains.erase(t)
	trains_changed.emit()


## Removes every train.
func clear() -> void:
	trains.clear()
	trains_changed.emit()


## Sets a train running or stopped.
func set_running(t: Train, on: bool) -> void:
	t.running = on


## The cargo of the stopped wagon covering `tile` (for inserters), or null.
func storage_at(tile: Vector2i) -> PlacedBuilding:
	var t := train_at(tile)
	if t == null or t.speed > 0.0:
		return null
	var i := t.trail.find(tile)
	# Tile i of the trail belongs to car (i - 1) / CAR_LENGTH (tile 0 is the
	# head's own tile, shared with the first car's front).
	@warning_ignore("integer_division")
	var car := clampi((maxi(i, 1) - 1) / CAR_LENGTH, 0, t.cars.size() - 1)
	return t.cars[car].cargo


## A point `dist` tiles behind the head, and the heading there, as
## [position (world px), direction (unit Vector2)]. Follows curves.
func point_at(t: Train, dist: float) -> Array:
	var frac := t.offset - dist
	var k := 0
	while frac < 0.0 and k < t.trail.size() - 1:
		frac += 1.0
		k += 1
	frac = clampf(frac, 0.0, 1.0)
	var tile := t.trail[k]
	var entry := (t.trail[k + 1] - tile) if k + 1 < t.trail.size() else -(t.trail[k - 1] - tile)
	var exit_d: Vector2i
	if k == 0:
		exit_d = (t.next - tile) if t.next != null else -entry
	else:
		exit_d = t.trail[k - 1] - tile
	return TrainSystem.tile_path_point(tile, entry, exit_d, frac)


## Where a train is `frac` (0..1) of the way through `tile`, entering from
## side `entry` and leaving by side `exit_d`: [world position, direction].
static func tile_path_point(tile: Vector2i, entry: Vector2i, exit_d: Vector2i, frac: float) -> Array:
	var ts := float(TileGrid.TILE_SIZE)
	var c := TileGrid.tile_center(tile)
	var a := c + Vector2(entry) * ts * 0.5
	var b := c + Vector2(exit_d) * ts * 0.5
	if entry == -exit_d:
		return [a.lerp(b, frac), Vector2(exit_d)]
	# A curve: a quarter circle round the tile corner between the two sides.
	var corner := c + Vector2(entry + exit_d) * ts * 0.5
	var a0 := (a - corner).angle()
	var turn := angle_difference(a0, (b - corner).angle())
	var ang := a0 + turn * frac
	var p := corner + Vector2.from_angle(ang) * ts * 0.5
	var dir := Vector2.from_angle(ang + signf(turn) * PI * 0.5)
	return [p, dir]


func tick(_world: World) -> void:
	_index()
	for t in trains:
		_move(t)


func _move(t: Train) -> void:
	if not (t.running and t.has_locomotive()):
		t.speed = maxf(0.0, t.speed - BRAKING * SimClock.TICK_SECONDS)
		if t.speed <= 0.0:
			return
	if t.next == null or not _rails.is_rail(t.next):
		t.next = _choose_exit(t)
	var blocked: bool = t.next == null or (_occupied.has(t.next) and _occupied[t.next] != t)
	if blocked:
		# The way on is the end of the line or another train: stop here.
		t.speed = 0.0
		return
	if t.running:
		t.speed = minf(MAX_SPEED, t.speed + ACCELERATION * SimClock.TICK_SECONDS)
	t.offset += t.speed * SimClock.TICK_SECONDS
	while t.offset >= 1.0:
		t.offset -= 1.0
		t.trail.push_front(t.next)
		t.trail.pop_back()
		_occupied[t.trail[0]] = t
		t.next = _choose_exit(t)
		if t.next == null or (_occupied.has(t.next) and _occupied[t.next] != t):
			t.speed = 0.0
			break


## Which way a train goes on from its head tile: straight on if it can,
## otherwise the first turn (clockwise from its heading).
func _choose_exit(t: Train) -> Variant:
	var head := t.trail[0]
	var exits := _rails.exits(head, t.heading())
	if exits.is_empty():
		return null
	if exits.has(t.heading()):
		return head + t.heading()
	return head + exits[0]


func _index() -> void:
	_occupied.clear()
	for t in trains:
		for tile in t.trail:
			_occupied[tile] = t


## The train whose last tile is right next to `tile` along the track, so a
## car put there would couple on behind it.
func _couple_target(tile: Vector2i) -> Train:
	_index()
	if not _rails.is_rail(tile) or _occupied.has(tile):
		return null
	for t in trains:
		var tail := t.trail[-1]
		var before := t.trail[-2]
		if tile - tail != Vector2i.ZERO and absi(tile.x - tail.x) + absi(tile.y - tail.y) == 1 \
				and _rails.exits(tail, tail - before).has(tile - tail):
			return t
	return null


## `n` more tiles of track behind a train's tail, or [] if there's no room.
func _extend_back(t: Train, n: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var cur := t.trail[-1]
	var going := cur - t.trail[-2]  # Walking backwards along the train.
	for i in n:
		var options := _rails.exits(cur, going)
		var step := going if options.has(going) else (options[0] if not options.is_empty() else Vector2i.ZERO)
		if step == Vector2i.ZERO or _occupied.has(cur + step) or out.has(cur + step):
			return []
		cur += step
		going = step
		out.append(cur)
	return out


## A trail of `n` rail tiles starting at `head` and running back against
## `forward`, following the track; [] if there's no room or no rail.
func _new_trail(head: Vector2i, forward: Vector2i, n: int) -> Array[Vector2i]:
	_index()
	if not _rails.is_rail(head) or _occupied.has(head):
		return []
	# The car must face along the track: rail ahead or behind it.
	if not (_rails.is_rail(head - forward) or _rails.is_rail(head + forward)):
		return []
	var out: Array[Vector2i] = [head]
	var going := -forward
	var cur := head
	while out.size() < n:
		var options := _rails.exits(cur, going) if out.size() > 1 else _rails.exits(cur, Vector2i.ZERO)
		var step := going if options.has(going) else Vector2i.ZERO
		if step == Vector2i.ZERO and out.size() > 1:
			for o in options:
				if o != -going:
					step = o
					break
		if step == Vector2i.ZERO or _occupied.has(cur + step) or out.has(cur + step):
			return []
		cur += step
		going = step
		out.append(cur)
	return out
