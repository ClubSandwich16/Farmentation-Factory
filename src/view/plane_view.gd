class_name PlaneView
extends Node2D
## Draws the planes (AirSystem): a frame taking shape on its stand while it
## is being built, parked on its stand when home, and flying straight to its
## town when away. Each kind of plane (AircraftDef) has its own size, colours
## and engines. In the air a plane grows a little and its shadow falls away
## below it, so take-off and landing read at a glance. Crates in the cargo
## bay show how full it is.

const TRIM := Color(0.25, 0.27, 0.32)
const CRATE := Color(0.82, 0.62, 0.34)
const FRAME := Color(0.55, 0.38, 0.22)
const SHADOW := Color(0, 0, 0, 0.22)
const GLASS := Color(0.45, 0.62, 0.78)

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
	# Planes on the ground first, so ones in the air pass over them.
	var aloft: Array[AirSystem.Aircraft] = []
	for pair: Array in _world.air.fleet():
		var base: PlacedBuilding = pair[0]
		var p: AirSystem.Aircraft = pair[1]
		var home := (AirSystem.stand_pos(base, p.stand) + Vector2(0.5, 0.5)) * ts
		match p.state:
			AirSystem.State.BUILDING:
				var need := 0
				var have := 0
				for a in p.def.build_cost:
					need += a.amount
					have += p.parts.get(a.item.id, 0)
				var done := float(have) / maxi(need, 1)
				if p.built_parts():
					done = 1.0 + p.ticks * SimClock.TICK_SECONDS / p.def.build_seconds
				_frame(p.def, home, base.def.stand_heading, ts, done)
			AirSystem.State.PARKED:
				_plane(p.def, home, base.def.stand_heading, ts, _fill(p), 0.0)
			_:
				aloft.append(p)
	for p in aloft:
		var at: Variant = p.position()
		if at != null:
			_plane(p.def, ((at as Vector2) + Vector2(0.5, 0.5)) * ts, p.heading(), ts, _fill(p), p.altitude())


static func _fill(p: AirSystem.Aircraft) -> float:
	return float(p.aboard()) / maxi(p.def.capacity, 1)


## A plane of kind `def` being built at `at`, pointing along `dir`, `done` of
## the way (0..1: the frame, then the skin going on; past 1, finished and
## waiting to roll out).
func _frame(def: AircraftDef, at: Vector2, dir: Vector2, ts: float, done: float) -> void:
	draw_set_transform(at, dir.angle())
	var s := ts * def.scale
	var length := s * 1.5
	var span := s * 2.1
	draw_line(Vector2(-length * 0.5, 0), Vector2(length * 0.5, 0), FRAME, 3.0)
	var ribs := 7
	for k in ribs:
		if float(k) / ribs >= done * 1.5:
			break
		var y := -span * 0.5 + (k + 0.5) * span / ribs
		draw_line(Vector2(length * 0.16, y), Vector2(-length * 0.06, y), FRAME, 2.0)
	if done > 0.5:
		var a := clampf((done - 0.5) / 0.5, 0.0, 1.0)
		_shape(def, s, 0.0, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO)


## A plane of kind `def` at `at` pointing along `dir`, `fill` (0..1) loaded,
## `alt` (0..1) up in the air.
func _plane(def: AircraftDef, at: Vector2, dir: Vector2, ts: float, fill: float, alt: float) -> void:
	var s := ts * def.scale
	var grow := 1.0 + 0.35 * alt
	# The shadow drops away down and to the right as it climbs.
	draw_set_transform(at + Vector2(0.6, 1.1) * ts * alt + Vector2(2, 3), dir.angle(), Vector2.ONE * (1.0 - 0.2 * alt))
	for part in _parts(s):
		draw_colored_polygon(part, SHADOW)
	draw_set_transform(at, dir.angle(), Vector2.ONE * grow)
	_shape(def, s, fill, Color.WHITE)
	draw_set_transform(Vector2.ZERO)


## The outlines of the wings, tailplane and fuselage of a plane drawn at `s`
## pixels per unit (a tile for the biplane), pointing along +x, in drawing order.
static func _parts(s: float) -> Array[PackedVector2Array]:
	var l := s * 1.5
	var span := s * 2.1
	var wing := PackedVector2Array([
		Vector2(l * 0.2, -s * 0.1), Vector2(l * 0.12, -span * 0.5), Vector2(-l * 0.06, -span * 0.5),
		Vector2(-l * 0.08, -s * 0.1), Vector2(-l * 0.08, s * 0.1), Vector2(-l * 0.06, span * 0.5),
		Vector2(l * 0.12, span * 0.5), Vector2(l * 0.2, s * 0.1),
	])
	var tail := PackedVector2Array([
		Vector2(-l * 0.36, -s * 0.06), Vector2(-l * 0.42, -span * 0.2), Vector2(-l * 0.5, -span * 0.2),
		Vector2(-l * 0.5, span * 0.2), Vector2(-l * 0.42, span * 0.2), Vector2(-l * 0.36, s * 0.06),
	])
	var body := PackedVector2Array([
		Vector2(l * 0.5, -s * 0.12), Vector2(l * 0.44, -s * 0.2), Vector2(l * 0.1, -s * 0.21),
		Vector2(-l * 0.48, -s * 0.07), Vector2(-l * 0.48, s * 0.07), Vector2(l * 0.1, s * 0.21),
		Vector2(l * 0.44, s * 0.2), Vector2(l * 0.5, s * 0.12),
	])
	return [wing, tail, body]


## The plane pointing along +x: wings, tailplane, fuselage with a cockpit,
## propellers, and crates in the cargo bay for `fill` of a full load.
func _shape(def: AircraftDef, s: float, fill: float, tint: Color) -> void:
	var l := s * 1.5
	var span := s * 2.1
	var parts := _parts(s)
	var colours: Array[Color] = [def.wing_color, def.wing_color, def.body_color]
	for i in parts.size():
		draw_colored_polygon(parts[i], colours[i] * tint)
		var ring := parts[i].duplicate()
		ring.append(ring[0])
		draw_polyline(ring, TRIM * Color(1, 1, 1, 0.8 * tint.a), 1.5)
	var blur := Color(0.2, 0.2, 0.22, 0.4 * tint.a)
	if def.engines >= 2:
		# An engine pod out on each wing with its own propeller; the nose is
		# all cockpit glass.
		for side: float in [-1.0, 1.0]:
			var pod := Vector2(l * 0.06, side * span * 0.24)
			draw_rect(Rect2(pod - Vector2(l * 0.08, s * 0.07), Vector2(l * 0.22, s * 0.14)), TRIM * tint)
			draw_line(pod + Vector2(l * 0.15, -s * 0.28), pod + Vector2(l * 0.15, s * 0.28), blur, 3.0)
		draw_rect(Rect2(l * 0.36, -s * 0.13, l * 0.1, s * 0.26), GLASS * tint)
	else:
		draw_rect(Rect2(l * 0.22, -s * 0.12, l * 0.12, s * 0.24), GLASS * tint)
		draw_line(Vector2(l * 0.53, -s * 0.34), Vector2(l * 0.53, s * 0.34), blur, 4.0)
		draw_circle(Vector2(l * 0.52, 0), s * 0.07, TRIM * tint)
	var crates := ceili(fill * 4.0) if fill > 0.0 else 0
	var cs := s * 0.16
	for i in crates:
		var r := Rect2(Vector2(-l * 0.06 - (i + 1) * (cs + 2), -cs * 0.5), Vector2(cs, cs))
		draw_rect(r, CRATE * tint)
		draw_rect(r, TRIM * Color(1, 1, 1, 0.6 * tint.a), false, 1.0)
