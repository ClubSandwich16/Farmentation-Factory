class_name BuildingPainter
extends RefCounted
## Draws a building in the flat vector style onto any CanvasItem.
## Shared by placed buildings and the build ghost so they always match.

const SHADOW := Color(0, 0, 0, 0.22)
const INSET := 2.0 ## Gap between a building and its tile edges, in world px.
const CORNER := 5

static var _box := StyleBoxFlat.new()


## Draws `def` filling `rect` (world px), facing `facing`.
## `tint` multiplies every colour; its alpha fades the whole building.
## `ghost` adds direction marks that a placed building gets from other views.
static func draw(ci: CanvasItem, def: BuildingDef, rect: Rect2, facing: int, tint := Color.WHITE, ghost := false) -> void:
	if def.is_underpass():
		draw_underpass(ci, rect, facing, 1, def.color * tint)
		return
	if def.is_belt():
		draw_belt(ci, rect, facing, def.color * tint)
		if ghost:
			draw_chevron(ci, rect.get_center(), facing, Color(1, 1, 1, 0.7 * tint.a), 7.0)
		return
	var body := rect.grow(-INSET)
	var base := def.color * tint
	var dark := def.color.darkened(0.35) * tint
	var light := def.color.lightened(0.25) * tint

	# Soft drop shadow, then the body as a rounded box with a darker rim.
	_box.corner_radius_top_left = CORNER
	_box.corner_radius_top_right = CORNER
	_box.corner_radius_bottom_left = CORNER
	_box.corner_radius_bottom_right = CORNER
	_box.border_width_left = 0
	_box.border_width_top = 0
	_box.border_width_right = 0
	_box.border_width_bottom = 0
	_box.bg_color = SHADOW * Color(1, 1, 1, tint.a)
	ci.draw_style_box(_box, Rect2(body.position + Vector2(2, 3), body.size))
	_box.bg_color = base
	_box.border_color = dark
	_box.border_width_left = 2
	_box.border_width_top = 2
	_box.border_width_right = 2
	_box.border_width_bottom = 2
	ci.draw_style_box(_box, body)

	var c := body.get_center()
	var short := minf(body.size.x, body.size.y)
	var fwd := Vector2(Facing.to_vector(facing))
	match def.look:
		&"crate":
			var r := body.grow(-5)
			ci.draw_line(r.position, r.end, dark, 2.0)
			ci.draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), dark, 2.0)
		&"bench":
			# A lighter work top along the long side, nearest the front.
			var top := body.grow(-5)
			var depth := short * 0.35
			if fwd.x != 0:
				top = Rect2(Vector2(c.x + fwd.x * (short * 0.5 - 5) - depth * 0.5, top.position.y), Vector2(depth, top.size.y))
			else:
				top = Rect2(Vector2(top.position.x, c.y + fwd.y * (short * 0.5 - 5) - depth * 0.5), Vector2(top.size.x, depth))
			ci.draw_rect(top, light)
			ci.draw_circle(c - fwd * short * 0.15, short * 0.12, dark)
		&"millstone":
			ci.draw_circle(c, short * 0.36, light)
			ci.draw_arc(c, short * 0.36, 0, TAU, 32, dark, 2.0)
			ci.draw_circle(c, short * 0.08, dark)
			# Handle pointing the way the mill faces.
			ci.draw_line(c, c + fwd * short * 0.42, dark, 3.0)
		&"source":
			# A hopper shape: the item colour is drawn on top by the view.
			ci.draw_circle(c, short * 0.30, dark)
		&"kiln":
			ci.draw_circle(c, short * 0.36, light)
			ci.draw_arc(c, short * 0.36, 0, TAU, 32, dark, 2.0)
			# Fire mouth on the front.
			var mouth := c + fwd * short * 0.24
			ci.draw_circle(mouth, short * 0.11, Color(0.95, 0.55, 0.2) * tint)
		_:
			pass

	if def.rotatable:
		_draw_facing_arrow(ci, body, facing, dark)


## Small triangle on the front edge so the player can see which way it faces.
static func _draw_facing_arrow(ci: CanvasItem, body: Rect2, facing: int, color: Color) -> void:
	var fwd := Vector2(Facing.to_vector(facing))
	var side := Vector2(-fwd.y, fwd.x)
	var half := body.size * 0.5
	var tip := body.get_center() + fwd * (absf(fwd.x) * half.x + absf(fwd.y) * half.y - 3.0)
	var back := tip - fwd * 6.0
	ci.draw_colored_polygon(PackedVector2Array([tip, back + side * 5.0, back - side * 5.0]), color)


## A belt tile: dark bed running edge to edge along the travel direction,
## lighter side rails, and a faint line between the two lanes.
static func draw_belt(ci: CanvasItem, rect: Rect2, facing: int, color: Color) -> void:
	var along_x := Facing.to_vector(facing).x != 0
	var side_inset := 2.0
	var bed := rect.grow_individual(
			0.0 if along_x else -side_inset, -side_inset if along_x else 0.0,
			0.0 if along_x else -side_inset, -side_inset if along_x else 0.0)
	ci.draw_rect(bed, color)
	var rail := color.lightened(0.35)
	var c := rect.get_center()
	var w := 2.0
	if along_x:
		ci.draw_rect(Rect2(bed.position.x, bed.position.y, bed.size.x, w), rail)
		ci.draw_rect(Rect2(bed.position.x, bed.end.y - w, bed.size.x, w), rail)
		ci.draw_line(Vector2(bed.position.x, c.y), Vector2(bed.end.x, c.y), Color(1, 1, 1, 0.08 * color.a), 1.0)
	else:
		ci.draw_rect(Rect2(bed.position.x, bed.position.y, w, bed.size.y), rail)
		ci.draw_rect(Rect2(bed.end.x - w, bed.position.y, w, bed.size.y), rail)
		ci.draw_line(Vector2(c.x, bed.position.y), Vector2(c.x, bed.end.y), Color(1, 1, 1, 0.08 * color.a), 1.0)


## A curved belt tile: items come in travelling `curve_from` and leave
## travelling `facing`, turning around the tile's inside corner.
static func draw_belt_curve(ci: CanvasItem, rect: Rect2, facing: int, curve_from: int, color: Color) -> void:
	var ts := rect.size.x
	var fwd := Vector2(Facing.to_vector(facing))
	var come := Vector2(Facing.to_vector(curve_from))
	var corner := rect.get_center() + (fwd - come) * ts * 0.5
	var arc := func(r: float, a: float) -> Vector2: return corner + (-fwd * cos(a) + come * sin(a)) * r
	var steps := 10
	var poly := PackedVector2Array()
	for i in steps + 1:
		poly.append(arc.call(ts - 2.0, PI * 0.5 * i / steps))
	for i in range(steps, -1, -1):
		poly.append(arc.call(2.0, PI * 0.5 * i / steps))
	ci.draw_colored_polygon(poly, color)
	var rail := color.lightened(0.35)
	for r in [3.0, ts - 3.0]:
		var pts := PackedVector2Array()
		for i in steps + 1:
			pts.append(arc.call(r, PI * 0.5 * i / steps))
		ci.draw_polyline(pts, rail, 2.0)
	var mid := PackedVector2Array()
	for i in steps + 1:
		mid.append(arc.call(ts * 0.5, PI * 0.5 * i / steps))
	ci.draw_polyline(mid, Color(1, 1, 1, 0.08 * color.a), 1.0)


## An underpass: belt bed on the open half and a portal over the tunnel half.
## `role` 1 = entrance (portal in front), 2 = exit (portal behind).
static func draw_underpass(ci: CanvasItem, rect: Rect2, facing: int, role: int, color: Color) -> void:
	draw_belt(ci, rect, facing, color)
	var fwd := Vector2(Facing.to_vector(facing))
	var toward := fwd if role != 2 else -fwd
	var half := rect.size * 0.5
	var c := rect.get_center() + toward * half * 0.5
	var size := Vector2(absf(fwd.y), absf(fwd.x)) * (rect.size - Vector2(2, 2)) + Vector2(absf(fwd.x), absf(fwd.y)) * half
	var portal := Rect2(c - size * 0.5, size)
	_box.corner_radius_top_left = 3
	_box.corner_radius_top_right = 3
	_box.corner_radius_bottom_left = 3
	_box.corner_radius_bottom_right = 3
	_box.border_width_left = 2
	_box.border_width_top = 2
	_box.border_width_right = 2
	_box.border_width_bottom = 2
	_box.bg_color = Color(0.55, 0.52, 0.46, color.a)
	_box.border_color = Color(0.32, 0.30, 0.27, color.a)
	ci.draw_style_box(_box, portal)
	# Dark mouth on the side that faces the open belt.
	var mouth_c := rect.get_center() + toward * 2.0
	var mouth := Rect2(mouth_c - (Vector2(absf(fwd.y), absf(fwd.x)) * (rect.size.x - 10.0) + Vector2(absf(fwd.x), absf(fwd.y)) * 4.0) * 0.5,
			Vector2(absf(fwd.y), absf(fwd.x)) * (rect.size.x - 10.0) + Vector2(absf(fwd.x), absf(fwd.y)) * 4.0)
	ci.draw_rect(mouth, Color(0.08, 0.08, 0.09, color.a))
	draw_chevron(ci, c, facing, Color(1, 1, 1, 0.55 * color.a), 6.0)


## A round item swatch with a dark rim, as items are drawn on belts.
static func draw_item_disc(ci: CanvasItem, at: Vector2, color: Color, radius: float) -> void:
	ci.draw_circle(at, radius + 1.0, Color(0, 0, 0, 0.45))
	ci.draw_circle(at, radius, color)


## A ">" shaped mark at `at` pointing toward `facing`, `size` px across.
static func draw_chevron(ci: CanvasItem, at: Vector2, facing: int, color: Color, size: float) -> void:
	draw_chevron_dir(ci, at, Vector2(Facing.to_vector(facing)), color, size)


## A ">" shaped mark at `at` pointing along `fwd` (a unit vector).
static func draw_chevron_dir(ci: CanvasItem, at: Vector2, fwd: Vector2, color: Color, size: float) -> void:
	var side := Vector2(-fwd.y, fwd.x)
	var tip := at + fwd * size * 0.35
	var back := at - fwd * size * 0.35
	ci.draw_polyline(PackedVector2Array([back + side * size * 0.5, tip, back - side * size * 0.5]), color, 1.5)
