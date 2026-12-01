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
static func draw(ci: CanvasItem, def: BuildingDef, rect: Rect2, facing: int, tint := Color.WHITE) -> void:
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
