class_name PlaneView
extends Node2D
## Draws the planes (AirSystem): a frame taking shape on the airstrip while it
## is being built, parked on the runway when home, and flying straight to its
## town when away. In the air the plane grows a little and its shadow falls
## away below it, so take-off and landing read at a glance. Crates in the
## fuselage show how full it is.

const BODY := Color(0.93, 0.9, 0.82)
const WING := Color(0.82, 0.28, 0.24)
const TRIM := Color(0.25, 0.27, 0.32)
const CRATE := Color(0.82, 0.62, 0.34)
const FRAME := Color(0.55, 0.38, 0.22)
const SHADOW := Color(0, 0, 0, 0.22)

var _world: World


## Starts drawing `world`'s planes.
func setup(world: World) -> void:
	_world = world
	z_index = 20  # Above buildings, belts and trains: planes fly over them.


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	var ts := float(TileGrid.TILE_SIZE)
	for pair: Array in _world.air.fleet():
		var strip: PlacedBuilding = pair[0]
		var p: AirSystem.Aircraft = pair[1]
		# Parked on the runway, nose toward the open end (away from the hangar).
		var home := (Vector2(strip.origin) + Vector2(3.7, 1.0)) * ts
		var fill := float(p.aboard()) / AirSystem.CAPACITY
		match p.state:
			AirSystem.State.BUILDING:
				var need := 0
				var have := 0
				for id in AirSystem.BUILD_COST:
					need += AirSystem.BUILD_COST[id]
					have += p.parts.get(id, 0)
				var done := float(have) / need
				if p.built_parts():
					done = 1.0 + p.ticks * SimClock.TICK_SECONDS / AirSystem.BUILD_SECONDS
				_frame(home, ts, done)
			AirSystem.State.PARKED:
				_plane(home, Vector2.RIGHT, ts, fill, 0.0)
			_:
				var at: Variant = p.position()
				if at != null:
					_plane(((at as Vector2) + Vector2(0.5, 0.5)) * ts, p.heading(), ts, fill, p.altitude())


## A plane being built at `at`, `done` of the way (0..1: the frame, then the
## canvas going on; past 1, finished and waiting to roll out).
func _frame(at: Vector2, ts: float, done: float) -> void:
	draw_set_transform(at, 0.0)
	var length := ts * 1.5
	var span := ts * 2.1
	draw_line(Vector2(-length * 0.5, 0), Vector2(length * 0.5, 0), FRAME, 3.0)
	var ribs := 7
	for k in ribs:
		if float(k) / ribs >= done * 1.5:
			break
		var y := -span * 0.5 + (k + 0.5) * span / ribs
		draw_line(Vector2(length * 0.16, y), Vector2(-length * 0.06, y), FRAME, 2.0)
	if done > 0.5:
		var a := clampf((done - 0.5) / 0.5, 0.0, 1.0)
		_shape(ts, 0.0, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO)


## A plane at `at` pointing along `dir`, `fill` (0..1) loaded, `alt` (0..1)
## up in the air.
func _plane(at: Vector2, dir: Vector2, ts: float, fill: float, alt: float) -> void:
	var grow := 1.0 + 0.35 * alt
	# The shadow drops away down and to the right as it climbs.
	draw_set_transform(at + Vector2(0.6, 1.1) * ts * alt + Vector2(2, 3), dir.angle(), Vector2.ONE * (1.0 - 0.2 * alt))
	_outline(ts, SHADOW)
	draw_set_transform(at, dir.angle(), Vector2.ONE * grow)
	_shape(ts, fill, Color.WHITE)
	draw_set_transform(Vector2.ZERO)


## The plane's silhouette pointing along +x, all in one colour (its shadow).
func _outline(ts: float, col: Color) -> void:
	for part in _parts(ts):
		draw_colored_polygon(part, col)


## The outlines of the wings, tailplane and fuselage, pointing along +x, in
## the order they are drawn.
static func _parts(ts: float) -> Array[PackedVector2Array]:
	var l := ts * 1.5
	var span := ts * 2.1
	var wing := PackedVector2Array([
		Vector2(l * 0.2, -ts * 0.1), Vector2(l * 0.12, -span * 0.5), Vector2(-l * 0.06, -span * 0.5),
		Vector2(-l * 0.08, -ts * 0.1), Vector2(-l * 0.08, ts * 0.1), Vector2(-l * 0.06, span * 0.5),
		Vector2(l * 0.12, span * 0.5), Vector2(l * 0.2, ts * 0.1),
	])
	var tail := PackedVector2Array([
		Vector2(-l * 0.36, -ts * 0.06), Vector2(-l * 0.42, -span * 0.2), Vector2(-l * 0.5, -span * 0.2),
		Vector2(-l * 0.5, span * 0.2), Vector2(-l * 0.42, span * 0.2), Vector2(-l * 0.36, ts * 0.06),
	])
	var body := PackedVector2Array([
		Vector2(l * 0.5, -ts * 0.12), Vector2(l * 0.44, -ts * 0.2), Vector2(l * 0.1, -ts * 0.21),
		Vector2(-l * 0.48, -ts * 0.07), Vector2(-l * 0.48, ts * 0.07), Vector2(l * 0.1, ts * 0.21),
		Vector2(l * 0.44, ts * 0.2), Vector2(l * 0.5, ts * 0.12),
	])
	return [wing, tail, body]


## The plane pointing along +x: wings, tailplane, fuselage with a cockpit,
## propeller, and crates in the cargo bay for `fill` of a full load.
func _shape(ts: float, fill: float, tint: Color) -> void:
	var l := ts * 1.5
	var parts := _parts(ts)
	var colours: Array[Color] = [WING, WING, BODY]
	for i in parts.size():
		draw_colored_polygon(parts[i], colours[i] * tint)
		var ring := parts[i].duplicate()
		ring.append(ring[0])
		draw_polyline(ring, TRIM * Color(1, 1, 1, 0.8 * tint.a), 1.5)
	# Cockpit glass just ahead of the wing.
	draw_rect(Rect2(l * 0.22, -ts * 0.12, l * 0.12, ts * 0.24), Color(0.45, 0.62, 0.78) * tint)
	# Propeller: a hub and a blurred blade sweep.
	draw_line(Vector2(l * 0.53, -ts * 0.34), Vector2(l * 0.53, ts * 0.34), Color(0.2, 0.2, 0.22, 0.4 * tint.a), 4.0)
	draw_circle(Vector2(l * 0.52, 0), ts * 0.07, TRIM * tint)
	var crates := ceili(fill * 4.0) if fill > 0.0 else 0
	var cs := ts * 0.16
	for i in crates:
		var r := Rect2(Vector2(-l * 0.06 - (i + 1) * (cs + 2), -cs * 0.5), Vector2(cs, cs))
		draw_rect(r, CRATE * tint)
		draw_rect(r, TRIM * Color(1, 1, 1, 0.6 * tint.a), false, 1.0)
