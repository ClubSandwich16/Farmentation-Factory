class_name ShipView
extends Node2D
## Draws the ships (ShippingSystem): a hull taking shape on the slipway while
## a shipyard builds it, tied up alongside the shipyard's berth when home, and
## sailing over the water along its route, turned the way it is going, when
## away. Crates on deck show how full the hold is.

const HULL := Color(0.22, 0.26, 0.34)
const DECK := Color(0.78, 0.66, 0.48)
const CABIN := Color(0.95, 0.94, 0.9)
const FUNNEL := Color(0.85, 0.3, 0.24)
const CRATE := Color(0.82, 0.62, 0.34)
const RIB := Color(0.55, 0.38, 0.22)

var _world: World


## Starts drawing `world`'s ships.
func setup(world: World) -> void:
	_world = world


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	var ts := float(TileGrid.TILE_SIZE)
	for pair: Array in _world.shipping.fleet():
		var yard: PlacedBuilding = pair[0]
		var s: ShippingSystem.Ship = pair[1]
		var fwd := Vector2(Facing.to_vector(yard.facing))
		var side := Vector2(-fwd.y, fwd.x)
		var centre := (Vector2(yard.origin) + Vector2(yard.size()) * 0.5) * ts
		var fill := float(s.aboard()) / ShippingSystem.CAPACITY
		match s.state:
			ShippingSystem.State.BUILDING:
				var done := float(s.planks) / ShippingSystem.SHIP_PLANKS
				if s.planks >= ShippingSystem.SHIP_PLANKS:
					done = 1.0 + s.ticks * SimClock.TICK_SECONDS / ShippingSystem.BUILD_SECONDS
				_frame(centre - side * ts * 0.4, fwd, ts, done)
			ShippingSystem.State.DOCKED:
				# Alongside the berth, bow to one side.
				var berth := (Vector2(TownSystem.berth_of(yard)) + Vector2(0.5, 0.5)) * ts
				_ship(berth, side, ts, fill)
			_:
				var p: Variant = s.position()
				if p != null:
					_ship(((p as Vector2) + Vector2(0.5, 0.5)) * ts, s.heading(), ts, fill)


## A ship's frame on the slipway, `done` built (0..1: ribs then planking;
## past 1, the finished hull waiting to launch).
func _frame(at: Vector2, fwd: Vector2, ts: float, done: float) -> void:
	draw_set_transform(at, fwd.angle())
	var half := Vector2(ts * 1.2, ts * 0.38)
	draw_line(Vector2(-half.x, 0), Vector2(half.x, 0), RIB.darkened(0.2), 4.0)
	var ribs := 9
	for k in ribs:
		if float(k) / ribs >= done * 1.6:
			break
		var x := -half.x + (k + 0.5) * half.x * 2.0 / ribs
		var w := half.y * (1.0 - absf(x / half.x) * 0.5)
		draw_line(Vector2(x, -w), Vector2(x, w), RIB, 3.0)
	if done > 0.6:
		var a := clampf((done - 0.6) / 0.4, 0.0, 1.0)
		draw_colored_polygon(_hull_points(half), HULL * Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO)


## A small cargo ship at `at` pointing along `dir`: hull, deck, crates for
## `fill` (0..1) of a full hold, and a cabin with a funnel at the stern.
func _ship(at: Vector2, dir: Vector2, ts: float, fill: float) -> void:
	draw_set_transform(at, dir.angle())
	var half := Vector2(ts * 1.25, ts * 0.4)
	var hull := _hull_points(half)
	var shadow := PackedVector2Array()
	for pt in hull:
		shadow.append(pt + Vector2(2, 3))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.25))
	draw_colored_polygon(hull, HULL)
	var deck := Rect2(-half + Vector2(4, 4), Vector2(half.x * 1.62, half.y * 2.0 - 8))
	draw_rect(deck, DECK)
	var cabin := Rect2(deck.position + Vector2(2, 2), Vector2(ts * 0.38, deck.size.y - 4))
	draw_rect(cabin, CABIN)
	draw_rect(Rect2(cabin.position + Vector2(cabin.size.x * 0.3, cabin.size.y * 0.25), Vector2(cabin.size.x * 0.4, cabin.size.y * 0.5)), FUNNEL)
	var crates := ceili(fill * 8.0) if fill > 0.0 else 0
	var cs := (deck.size.y - 6) * 0.5
	for i in crates:
		var r := Rect2(Vector2(cabin.end.x + 3 + (i % 4) * (cs + 2), deck.position.y + 2 + floori(i / 4.0) * (cs + 2)), Vector2(cs, cs))
		draw_rect(r, CRATE)
		draw_rect(r, HULL * Color(1, 1, 1, 0.6), false, 1.0)
	draw_set_transform(Vector2.ZERO)


## A hull outline pointing along +x, `half` its half length and width.
static func _hull_points(half: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(-half.x, -half.y), Vector2(half.x * 0.7, -half.y), Vector2(half.x, 0),
		Vector2(half.x * 0.7, half.y), Vector2(-half.x, half.y),
	])
