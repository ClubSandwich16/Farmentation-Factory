class_name ItemIcons
extends RefCounted
## Flat vector icons for items, drawn in code from each item's `icon` shape
## and colour (ItemDef). Used directly by the HUD and machine views, and
## rendered once into an atlas for the batched belt items (see atlas()).

## Every icon shape ItemIcons can draw.
const SHAPES: Array[StringName] = [&"cob", &"pod", &"drum", &"ear", &"sack", &"loaf", &"plank", &"log", &"rock", &"brick",
	&"lump", &"tools", &"powder", &"kernel", &"strands", &"pellets", &"blob",
	&"beast", &"bird", &"cut", &"drumstick", &"carcass", &"side", &"hide", &"bone", &"coil", &"ham", &"bacon", &"sausage",
	&"plucked", &"feather", &"wing", &"fillet", &"wheel", &"egg", &"carton", &"cracked", &"shell", &"beet", &"cubes", &"potato", &"strips", &"fries_bag"]
## Pixel size of one icon cell in the atlas.
const CELL := 64
const OUTLINE := Color(0.10, 0.08, 0.06, 0.85)

static var _atlas_viewport: SubViewport
static var _atlas_index: Dictionary[StringName, int] = {}
static var _atlas_columns := 8


## Draws `item`'s icon centred on `at`, about `radius` px from centre to edge.
static func draw_item(ci: CanvasItem, item: ItemDef, at: Vector2, radius: float) -> void:
	draw_shape(ci, item.icon, at, radius, item.color)


## Draws icon `shape` centred on `at` with size `radius`, coloured `color`.
static func draw_shape(ci: CanvasItem, shape: StringName, at: Vector2, radius: float, color: Color) -> void:
	var r := radius
	var dark := color.darkened(0.35)
	var light := color.lightened(0.3)
	var line := maxf(1.0, r * 0.12)
	match shape:
		&"cob":
			# A corn cob with kernels and two green husk leaves.
			var husk := Color(0.42, 0.62, 0.28)
			_poly(ci, [at + Vector2(-r * 0.15, r * 0.9), at + Vector2(-r * 0.75, r * 0.1), at + Vector2(-r * 0.2, r * 0.3)], husk)
			_poly(ci, [at + Vector2(r * 0.15, r * 0.9), at + Vector2(r * 0.75, r * 0.1), at + Vector2(r * 0.2, r * 0.3)], husk.darkened(0.15))
			_ellipse(ci, at + Vector2(0, -r * 0.1), Vector2(r * 0.42, r * 0.85), OUTLINE, line)
			_ellipse(ci, at + Vector2(0, -r * 0.1), Vector2(r * 0.42, r * 0.85), color, 0.0)
			for row in 5:
				for col in 2:
					var p := at + Vector2((col - 0.5) * r * 0.36, -r * 0.7 + row * r * 0.3)
					ci.draw_circle(p, r * 0.1, light)
		&"ear":
			# A wheat ear: a stalk with grains in a herringbone.
			ci.draw_line(at + Vector2(0, r * 0.95), at + Vector2(0, -r * 0.2), dark, line * 1.4)
			for k in 4:
				var y := -r * 0.75 + k * r * 0.32
				for s in [-1, 1]:
					var c := at + Vector2(s * r * 0.22, y)
					_ellipse_rot(ci, c, Vector2(r * 0.16, r * 0.3), s * 0.5, color)
			_ellipse(ci, at + Vector2(0, -r * 0.88), Vector2(r * 0.13, r * 0.22), color, 0.0)
		&"sack":
			# A tied sack: body, neck and a band.
			var body := [at + Vector2(-r * 0.7, r * 0.85), at + Vector2(r * 0.7, r * 0.85), at + Vector2(r * 0.8, r * 0.1),
				at + Vector2(r * 0.45, -r * 0.45), at + Vector2(-r * 0.45, -r * 0.45), at + Vector2(-r * 0.8, r * 0.1)]
			_poly_outlined(ci, body, color, line)
			_poly_outlined(ci, [at + Vector2(-r * 0.3, -r * 0.45), at + Vector2(r * 0.3, -r * 0.45), at + Vector2(r * 0.4, -r * 0.9), at + Vector2(-r * 0.4, -r * 0.9)], color.darkened(0.1), line)
			ci.draw_line(at + Vector2(-r * 0.34, -r * 0.5), at + Vector2(r * 0.34, -r * 0.5), dark, line * 1.5)
			ci.draw_line(at + Vector2(-r * 0.6, r * 0.35), at + Vector2(r * 0.6, r * 0.35), light, line)
		&"loaf":
			# A domed loaf with three slashes.
			_ellipse(ci, at + Vector2(0, r * 0.1), Vector2(r * 0.95, r * 0.65), OUTLINE, line)
			_ellipse(ci, at + Vector2(0, r * 0.1), Vector2(r * 0.95, r * 0.65), color, 0.0)
			_ellipse(ci, at + Vector2(0, -r * 0.05), Vector2(r * 0.75, r * 0.4), light, 0.0)
			for k in 3:
				var x := (k - 1) * r * 0.42
				ci.draw_line(at + Vector2(x - r * 0.12, r * 0.15), at + Vector2(x + r * 0.12, -r * 0.25), dark, line * 1.3)
		&"plank":
			# A board at a slant, with grain.
			var a := Vector2(1, -0.45).normalized()
			var s := Vector2(-a.y, a.x)
			var pts := [at - a * r * 0.95 - s * r * 0.32, at + a * r * 0.95 - s * r * 0.32, at + a * r * 0.95 + s * r * 0.32, at - a * r * 0.95 + s * r * 0.32]
			_poly_outlined(ci, pts, color, line)
			ci.draw_line(at - a * r * 0.7, at + a * r * 0.3, dark, line)
			ci.draw_line(at - a * r * 0.2 + s * r * 0.15, at + a * r * 0.75 + s * r * 0.15, dark, line)
		&"log":
			# A log seen end-on at the front: bark side, then rings.
			_poly_outlined(ci, [at + Vector2(-r * 0.2, -r * 0.6), at + Vector2(r * 0.95, -r * 0.6), at + Vector2(r * 0.95, r * 0.6), at + Vector2(-r * 0.2, r * 0.6)], dark, line)
			ci.draw_circle(at + Vector2(-r * 0.25, 0), r * 0.66, OUTLINE)
			ci.draw_circle(at + Vector2(-r * 0.25, 0), r * 0.6, color.lightened(0.35))
			ci.draw_arc(at + Vector2(-r * 0.25, 0), r * 0.38, 0, TAU, 20, dark, line * 0.8)
			ci.draw_circle(at + Vector2(-r * 0.25, 0), r * 0.1, dark)
		&"rock":
			var pts := [at + Vector2(-r * 0.9, r * 0.5), at + Vector2(-r * 0.6, -r * 0.4), at + Vector2(0, -r * 0.8),
				at + Vector2(r * 0.7, -r * 0.45), at + Vector2(r * 0.9, r * 0.4), at + Vector2(r * 0.2, r * 0.8)]
			_poly_outlined(ci, pts, color, line)
			_poly(ci, [at + Vector2(-r * 0.5, -r * 0.3), at + Vector2(0, -r * 0.65), at + Vector2(r * 0.15, -r * 0.1)], light)
		&"brick":
			# Two bricks stacked, offset.
			for k in 2:
				var o := at + Vector2((k - 0.5) * r * 0.3, (k - 0.5) * r * 0.9)
				_poly_outlined(ci, [o + Vector2(-r * 0.75, -r * 0.38), o + Vector2(r * 0.75, -r * 0.38), o + Vector2(r * 0.75, r * 0.38), o + Vector2(-r * 0.75, r * 0.38)], color if k == 0 else color.darkened(0.12), line)
				ci.draw_line(o + Vector2(-r * 0.6, -r * 0.18), o + Vector2(-r * 0.1, -r * 0.18), light, line)
		&"lump":
			# A soft lump of clay.
			_ellipse(ci, at + Vector2(0, r * 0.15), Vector2(r * 0.9, r * 0.6), OUTLINE, line)
			_ellipse(ci, at + Vector2(0, r * 0.15), Vector2(r * 0.9, r * 0.6), color, 0.0)
			ci.draw_circle(at + Vector2(-r * 0.1, -r * 0.25), r * 0.45, color.lightened(0.08))
			ci.draw_circle(at + Vector2(-r * 0.3, -r * 0.35), r * 0.14, light)
		&"tools":
			# A hammer and a chisel crossed.
			ci.draw_line(at + Vector2(-r * 0.7, r * 0.8), at + Vector2(r * 0.4, -r * 0.3), Color(0.55, 0.38, 0.22), line * 2.4)
			_poly_outlined(ci, [at + Vector2(r * 0.05, -r * 0.75), at + Vector2(r * 0.8, 0), at + Vector2(r * 0.55, r * 0.25), at + Vector2(-r * 0.2, -r * 0.5)], color, line)
			ci.draw_line(at + Vector2(r * 0.7, r * 0.8), at + Vector2(-r * 0.5, -r * 0.5), dark, line * 2.0)
		&"powder":
			# A mound of fine powder with a sparkle.
			_poly_outlined(ci, [at + Vector2(-r * 0.95, r * 0.7), at + Vector2(-r * 0.4, -r * 0.2), at + Vector2(0, -r * 0.6),
				at + Vector2(r * 0.45, -r * 0.2), at + Vector2(r * 0.95, r * 0.7)], color, line)
			ci.draw_circle(at + Vector2(-r * 0.15, -r * 0.25), r * 0.13, Color(1, 1, 1, 0.9))
			ci.draw_line(at + Vector2(-r * 0.6, r * 0.45), at + Vector2(r * 0.55, r * 0.45), dark.lerp(color, 0.5), line)
		&"drum":
			# A steel drum seen from the side: body, two rolling hoops, lid.
			var body := Rect2(at - Vector2(r * 0.62, r * 0.85), Vector2(r * 1.24, r * 1.7))
			ci.draw_rect(body, color)
			ci.draw_rect(body, dark, false, line)
			for k in 2:
				var y := body.position.y + body.size.y * (0.33 + 0.34 * k)
				ci.draw_line(Vector2(body.position.x, y), Vector2(body.end.x, y), dark, line)
			ci.draw_rect(Rect2(body.position.x, body.position.y, body.size.x, r * 0.22), light)
		&"pod":
			# A soybean pod: a curved green pod with three beans showing.
			_ellipse_rot(ci, at, Vector2(r * 0.95, r * 0.45), -0.5, color)
			for k in 3:
				var o := Vector2(-r * 0.5 + k * r * 0.5, r * 0.27 - k * r * 0.27)
				ci.draw_circle(at + o, r * 0.24, light)
				ci.draw_arc(at + o, r * 0.24, 0, TAU, 10, dark, line * 0.6)
			ci.draw_line(at + Vector2(r * 0.8, -r * 0.45), at + Vector2(r * 1.0, -r * 0.8), dark, line)
		&"kernel":
			# A kernel: a rounded wedge with a germ spot.
			_poly_outlined(ci, [at + Vector2(0, r * 0.9), at + Vector2(-r * 0.6, r * 0.1), at + Vector2(-r * 0.55, -r * 0.55),
				at + Vector2(0, -r * 0.8), at + Vector2(r * 0.55, -r * 0.55), at + Vector2(r * 0.6, r * 0.1)], color, line)
			_ellipse(ci, at + Vector2(0, r * 0.15), Vector2(r * 0.22, r * 0.38), light, 0.0)
		&"strands":
			# Bran or fibre: loose wavy strands.
			for k in 4:
				var y := -r * 0.6 + k * r * 0.4
				var pts := PackedVector2Array()
				for i in 7:
					var x := -r * 0.85 + i * r * 0.28
					pts.append(at + Vector2(x, y + sin(i * 1.3 + k) * r * 0.12))
				ci.draw_polyline(pts, OUTLINE, line * 2.4)
				ci.draw_polyline(pts, color, line * 1.4)
		&"pellets":
			# A little heap of feed pellets.
			for k in 6:
				var p := at + Vector2(((k % 3) - 1) * r * 0.5 + (0.25 * r if k >= 3 else 0.0), (0.35 if k < 3 else -0.15) * r)
				ci.draw_circle(p, r * 0.3, OUTLINE)
				ci.draw_circle(p, r * 0.26, color if k % 2 == 0 else color.darkened(0.1))
			ci.draw_circle(at + Vector2(0, -r * 0.6), r * 0.3, OUTLINE)
			ci.draw_circle(at + Vector2(0, -r * 0.6), r * 0.26, light)
		&"blob":
			# A glossy blob (wet gluten).
			ci.draw_circle(at + Vector2(0, r * 0.1), r * 0.82, OUTLINE)
			ci.draw_circle(at + Vector2(0, r * 0.1), r * 0.76, color)
			ci.draw_circle(at + Vector2(r * 0.35, -r * 0.4), r * 0.3, color)
			ci.draw_circle(at + Vector2(-r * 0.25, -r * 0.2), r * 0.18, Color(1, 1, 1, 0.7))
		&"beast":
			# A live animal from the side: body, head, four legs (a steer or a hog, by colour).
			for k in 4:
				var lx := at.x + (-0.5 + k * 0.28) * r
				ci.draw_line(Vector2(lx, at.y + r * 0.1), Vector2(lx, at.y + r * 0.75), OUTLINE, line * 2.6)
				ci.draw_line(Vector2(lx, at.y + r * 0.1), Vector2(lx, at.y + r * 0.7), dark, line * 1.4)
			var torso := Rect2(at + Vector2(-r * 0.7, -r * 0.4), Vector2(r * 1.25, r * 0.7))
			ci.draw_rect(torso.grow(line), OUTLINE)
			ci.draw_rect(torso, color)
			ci.draw_circle(at + Vector2(r * 0.68, -r * 0.35), r * 0.32, OUTLINE)
			ci.draw_circle(at + Vector2(r * 0.68, -r * 0.35), r * 0.27, color)
			ci.draw_circle(at + Vector2(r * 0.78, -r * 0.42), r * 0.06, OUTLINE)
			ci.draw_rect(Rect2(at + Vector2(-r * 0.6, -r * 0.35), Vector2(r * 1.0, r * 0.14)), light)
		&"bird":
			# A plump bird with a red comb (a crate of broilers).
			ci.draw_circle(at + Vector2(-r * 0.1, r * 0.15), r * 0.66, OUTLINE)
			ci.draw_circle(at + Vector2(-r * 0.1, r * 0.15), r * 0.6, color)
			ci.draw_circle(at + Vector2(r * 0.42, -r * 0.4), r * 0.32, OUTLINE)
			ci.draw_circle(at + Vector2(r * 0.42, -r * 0.4), r * 0.27, color)
			ci.draw_circle(at + Vector2(r * 0.42, -r * 0.72), r * 0.14, Color(0.85, 0.15, 0.12))
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(r * 0.66, -r * 0.45), at + Vector2(r * 0.92, -r * 0.36),
				at + Vector2(r * 0.66, -r * 0.28)]), Color(0.95, 0.7, 0.2))
			ci.draw_circle(at + Vector2(-r * 0.25, r * 0.05), r * 0.3, dark)
		&"cut":
			# A steak: a rounded cut with a fat rim and a marrow bone.
			ci.draw_circle(at, r * 0.86, OUTLINE)
			ci.draw_circle(at, r * 0.8, Color(0.97, 0.92, 0.84))
			ci.draw_circle(at + Vector2(-r * 0.05, r * 0.05), r * 0.66, color)
			ci.draw_circle(at + Vector2(r * 0.25, -r * 0.2), r * 0.2, Color(0.97, 0.95, 0.9))
			ci.draw_circle(at + Vector2(r * 0.25, -r * 0.2), r * 0.08, light)
		&"drumstick":
			# A drumstick: a rounded joint of meat with the bone end showing.
			var tip := at + Vector2(r * 0.55, -r * 0.55)
			ci.draw_line(at, tip, OUTLINE, line * 4.0)
			ci.draw_line(at, tip, Color(0.98, 0.96, 0.9), line * 2.4)
			ci.draw_circle(tip + Vector2(r * 0.12, 0), r * 0.15, Color(0.98, 0.96, 0.9))
			ci.draw_circle(tip + Vector2(0, -r * 0.12), r * 0.15, Color(0.98, 0.96, 0.9))
			ci.draw_circle(at + Vector2(-r * 0.2, r * 0.2), r * 0.6, OUTLINE)
			ci.draw_circle(at + Vector2(-r * 0.2, r * 0.2), r * 0.54, color)
			ci.draw_circle(at + Vector2(-r * 0.35, r * 0.05), r * 0.16, light)
		&"carcass":
			# A whole carcass hanging head-down from a hook on the rail.
			ci.draw_line(at + Vector2(0, -r * 0.95), at + Vector2(0, -r * 0.62), OUTLINE, line * 1.6)
			var body := PackedVector2Array([at + Vector2(-r * 0.42, -r * 0.62), at + Vector2(r * 0.42, -r * 0.62),
				at + Vector2(r * 0.5, r * 0.1), at + Vector2(r * 0.24, r * 0.6), at + Vector2(0, r * 0.92),
				at + Vector2(-r * 0.24, r * 0.6), at + Vector2(-r * 0.5, r * 0.1)])
			var rim := PackedVector2Array()
			for v in body:
				rim.append(at + (v - at) * 1.12)
			ci.draw_colored_polygon(rim, OUTLINE)
			ci.draw_colored_polygon(body, color)
			ci.draw_line(at + Vector2(-r * 0.2, -r * 0.4), at + Vector2(-r * 0.24, r * 0.4), light, line * 1.2)
		&"side":
			# A side of beef: half a carcass on a hook, white fat cover and ribs.
			ci.draw_line(at + Vector2(-r * 0.1, -r * 0.95), at + Vector2(-r * 0.1, -r * 0.7), OUTLINE, line * 1.6)
			var half := PackedVector2Array([at + Vector2(-r * 0.4, -r * 0.7), at + Vector2(r * 0.3, -r * 0.7),
				at + Vector2(r * 0.42, r * 0.2), at + Vector2(r * 0.1, r * 0.9), at + Vector2(-r * 0.3, r * 0.9),
				at + Vector2(-r * 0.4, r * 0.2)])
			var edge := PackedVector2Array()
			for v in half:
				edge.append(at + (v - at) * 1.12)
			ci.draw_colored_polygon(edge, OUTLINE)
			ci.draw_colored_polygon(half, color)
			ci.draw_line(at + Vector2(-r * 0.4, -r * 0.7), at + Vector2(-r * 0.4, r * 0.85), Color(0.97, 0.93, 0.85), line * 2.0)
			for k in 3:
				var y := -r * 0.4 + k * r * 0.3
				ci.draw_line(at + Vector2(-r * 0.3, y), at + Vector2(r * 0.25, y + r * 0.08), light, line)
		&"hide":
			# A flat, stretched hide with four leg flaps.
			var pts := PackedVector2Array([at + Vector2(-r * 0.5, -r * 0.55), at + Vector2(-r * 0.85, -r * 0.8),
				at + Vector2(-r * 0.55, -r * 0.2), at + Vector2(-r * 0.6, r * 0.45), at + Vector2(-r * 0.85, r * 0.8),
				at + Vector2(-r * 0.3, r * 0.55), at + Vector2(r * 0.3, r * 0.55), at + Vector2(r * 0.85, r * 0.8),
				at + Vector2(r * 0.6, r * 0.45), at + Vector2(r * 0.55, -r * 0.2), at + Vector2(r * 0.85, -r * 0.8),
				at + Vector2(r * 0.5, -r * 0.55)])
			var outer := PackedVector2Array()
			for v in pts:
				outer.append(at + (v - at) * 1.1)
			ci.draw_colored_polygon(outer, OUTLINE)
			ci.draw_colored_polygon(pts, color)
			ci.draw_circle(at + Vector2(-r * 0.15, -r * 0.1), r * 0.18, dark)
			ci.draw_circle(at + Vector2(r * 0.22, r * 0.2), r * 0.13, dark)
		&"bone":
			# A bone: a shaft with two knuckles across each end.
			var a := at + Vector2(-r * 0.5, r * 0.5)
			var b := at + Vector2(r * 0.5, -r * 0.5)
			var across := Vector2(r * 0.16, r * 0.16)
			var knuckles: Array[Vector2] = [a + across, a - across, b + across, b - across]
			ci.draw_line(a, b, OUTLINE, line * 4.2)
			for k in knuckles:
				ci.draw_circle(k, r * 0.25, OUTLINE)
			ci.draw_line(a, b, color, line * 2.6)
			for k in knuckles:
				ci.draw_circle(k, r * 0.19, color)
		&"coil":
			# Casings: a loose coil of cleaned gut, three loops.
			for k in 3:
				var c := at + Vector2((k - 1) * r * 0.34, (k - 1) * r * 0.12)
				_ellipse(ci, c, Vector2(r * 0.46, r * 0.62), OUTLINE, line)
				_ellipse(ci, c, Vector2(r * 0.46, r * 0.62), color, 0.0)
				_ellipse(ci, c, Vector2(r * 0.24, r * 0.38), dark, 0.0)
				_ellipse(ci, c + Vector2(-r * 0.02, 0), Vector2(r * 0.2, r * 0.34), light.darkened(0.25), 0.0)
		&"ham":
			# A smoked ham: a pear-shaped joint with a white shank bone and a netted rind.
			var bone_end := at + Vector2(r * 0.62, -r * 0.62)
			ci.draw_line(at, bone_end, OUTLINE, line * 3.6)
			ci.draw_line(at, bone_end, Color(0.97, 0.95, 0.88), line * 2.2)
			ci.draw_circle(bone_end, r * 0.13, Color(0.97, 0.95, 0.88))
			_ellipse_rot(ci, at + Vector2(-r * 0.16, r * 0.16), Vector2(r * 0.78, r * 0.56), -PI / 4.0, OUTLINE)
			_ellipse_rot(ci, at + Vector2(-r * 0.16, r * 0.16), Vector2(r * 0.71, r * 0.49), -PI / 4.0, color)
			_ellipse_rot(ci, at + Vector2(-r * 0.3, r * 0.3), Vector2(r * 0.34, r * 0.22), -PI / 4.0, Color(0.92, 0.6, 0.56))
			for k in 2:
				var o := at + Vector2(-r * 0.05, r * 0.05) + Vector2(k * r * 0.2, k * r * 0.2) - Vector2(r * 0.1, r * 0.1)
				ci.draw_line(o + Vector2(-r * 0.2, r * 0.2), o + Vector2(r * 0.2, -r * 0.2), dark, line * 0.7)
		&"bacon":
			# Two wavy rashers: lean red with stripes of white fat.
			for k in 2:
				var y0 := (k - 0.5) * r * 0.8
				var top := PackedVector2Array()
				var bottom := PackedVector2Array()
				for i in 9:
					var x := -r * 0.9 + i * r * 0.225
					var wave := sin(i * 1.4 + k) * r * 0.1
					top.append(at + Vector2(x, y0 - r * 0.26 + wave))
					bottom.append(at + Vector2(x, y0 + r * 0.26 + wave))
				var strip := top.duplicate()
				var back := bottom.duplicate()
				back.reverse()
				strip.append_array(back)
				ci.draw_colored_polygon(strip, color)
				var rim := strip.duplicate()
				rim.append(strip[0])
				ci.draw_polyline(rim, OUTLINE, line)
				var mid := PackedVector2Array()
				for i in 9:
					mid.append((top[i] + bottom[i]) * 0.5)
				ci.draw_polyline(mid, Color(0.98, 0.92, 0.86), line * 1.4)
		&"sausage":
			# A string of three sausage links tied together.
			var prev := Vector2.INF
			for k in 3:
				var c := at + Vector2((k - 1) * r * 0.62, (r * 0.18 if k == 1 else -r * 0.06))
				_ellipse(ci, c, Vector2(r * 0.27, r * 0.2), OUTLINE, line)
				_ellipse(ci, c, Vector2(r * 0.27, r * 0.2), color, 0.0)
				ci.draw_circle(c + Vector2(-r * 0.08, -r * 0.06), r * 0.06, light)
				if prev != Vector2.INF:
					ci.draw_line(prev + Vector2(r * 0.27, 0), c - Vector2(r * 0.27, 0), dark, line)
				prev = c
		&"plucked":
			# A dressed bird, breast up: a round body, two drumsticks pointing out and
			# the folded wing tips at the sides.
			for s in [-1.0, 1.0]:
				var knee := at + Vector2(s * r * 0.36, r * 0.62)
				ci.draw_line(at + Vector2(s * r * 0.2, r * 0.25), knee, OUTLINE, line * 4.4)
				ci.draw_line(at + Vector2(s * r * 0.2, r * 0.25), knee, color.darkened(0.08), line * 3.0)
				ci.draw_circle(knee + Vector2(s * r * 0.06, r * 0.1), r * 0.1, Color(0.98, 0.96, 0.9))
				_ellipse(ci, at + Vector2(s * r * 0.62, -r * 0.08), Vector2(r * 0.18, r * 0.3), OUTLINE, line)
				_ellipse(ci, at + Vector2(s * r * 0.62, -r * 0.08), Vector2(r * 0.18, r * 0.3), dark, 0.0)
			_ellipse(ci, at + Vector2(0, -r * 0.08), Vector2(r * 0.6, r * 0.5), OUTLINE, line)
			_ellipse(ci, at + Vector2(0, -r * 0.08), Vector2(r * 0.6, r * 0.5), color, 0.0)
			ci.draw_line(at + Vector2(0, -r * 0.5), at + Vector2(0, r * 0.3), dark, line * 0.8)
			_ellipse(ci, at + Vector2(-r * 0.24, -r * 0.24), Vector2(r * 0.14, r * 0.1), light, 0.0)
		&"feather":
			# A single feather: a curved quill with soft vanes on both sides.
			var base := at + Vector2(-r * 0.6, r * 0.75)
			var tip := at + Vector2(r * 0.55, -r * 0.8)
			var axis := (tip - base).normalized()
			var across := axis.orthogonal()
			var vane := PackedVector2Array()
			for i in 9:
				var t := i / 8.0
				vane.append(base.lerp(tip, 0.18 + t * 0.82) + across * r * 0.34 * sin(PI * (0.15 + t * 0.85)))
			for i in range(8, -1, -1):
				var t := i / 8.0
				vane.append(base.lerp(tip, 0.18 + t * 0.82) - across * r * 0.3 * sin(PI * (0.15 + t * 0.85)))
			var rim := vane.duplicate()
			rim.append(vane[0])
			ci.draw_colored_polygon(vane, color)
			ci.draw_polyline(rim, OUTLINE, line)
			ci.draw_line(base, tip, dark, line * 1.2)
			for k in 3:
				var o := base.lerp(tip, 0.4 + k * 0.17)
				ci.draw_line(o, o + (across - axis) * r * 0.22, dark, line * 0.6)
		&"wing":
			# A chicken wing bent at its joints: plump drumette, flat and pointed tip.
			var root := at + Vector2(-r * 0.55, r * 0.5)
			var elbow := at + Vector2(r * 0.05, -r * 0.05)
			var wrist := at + Vector2(r * 0.7, -r * 0.2)
			var tip := at + Vector2(r * 0.45, -r * 0.8)
			for pass_ in 2:
				var c := OUTLINE if pass_ == 0 else color
				var g := line * 1.8 if pass_ == 0 else 0.0
				ci.draw_line(root, elbow, c, r * 0.62 + g)
				ci.draw_circle(root, r * 0.31 + g * 0.5, c)
				ci.draw_circle(elbow, r * 0.27 + g * 0.5, c)
				ci.draw_line(elbow, wrist, c, r * 0.4 + g)
				ci.draw_circle(wrist, r * 0.2 + g * 0.5, c)
				ci.draw_line(wrist, tip, c, r * 0.2 + g)
				ci.draw_circle(tip, r * 0.1 + g * 0.5, c)
			ci.draw_circle(root + Vector2(r * 0.05, -r * 0.1), r * 0.12, light)
			ci.draw_line(elbow + Vector2(r * 0.05, r * 0.02), wrist - Vector2(r * 0.1, 0), dark, line * 0.6)
		&"fillet":
			# A boneless breast fillet: a teardrop of pale meat with a seam down it.
			var pts := PackedVector2Array()
			for i in 24:
				var a := TAU * i / 24.0
				var bulge := 1.0 + 0.35 * cos(a)
				pts.append(at + Vector2(cos(a) * r * 0.82, sin(a) * r * 0.5 * bulge).rotated(-0.35))
			var outer := PackedVector2Array()
			for v in pts:
				outer.append(at + (v - at) * 1.1)
			ci.draw_colored_polygon(outer, OUTLINE)
			ci.draw_colored_polygon(pts, color)
			var seam := PackedVector2Array()
			for i in 6:
				var x := -r * 0.55 + i * r * 0.22
				seam.append(at + Vector2(x, sin(i * 0.9) * r * 0.06).rotated(-0.35))
			ci.draw_polyline(seam, dark, line * 0.8)
			ci.draw_circle(at + Vector2(r * 0.3, -r * 0.25).rotated(-0.35), r * 0.12, light)
		&"egg":
			# A single egg, upright: wider at the bottom, with a soft highlight.
			var pts := _egg_points(at, r)
			var outer := PackedVector2Array()
			for v in pts:
				outer.append(at + (v - at) * 1.1)
			ci.draw_colored_polygon(outer, OUTLINE)
			ci.draw_colored_polygon(pts, color)
			ci.draw_circle(at + Vector2(-r * 0.22, -r * 0.3), r * 0.14, light)
		&"cracked":
			# An egg with a zigzag crack across its middle and a drip of yolk.
			var pts := _egg_points(at, r)
			var outer := PackedVector2Array()
			for v in pts:
				outer.append(at + (v - at) * 1.1)
			ci.draw_colored_polygon(outer, OUTLINE)
			ci.draw_colored_polygon(pts, color)
			var crack := PackedVector2Array()
			for i in 7:
				crack.append(at + Vector2(-r * 0.55 + i * r * 0.18, (r * 0.12 if i % 2 == 0 else -r * 0.08)))
			ci.draw_polyline(crack, OUTLINE, line * 1.1)
			ci.draw_circle(at + Vector2(r * 0.2, r * 0.32), r * 0.13, Color(0.98, 0.72, 0.16))
		&"shell":
			# Two jagged half shells lying open, pale inside.
			for side in [-1.0, 1.0]:
				var c := at + Vector2(side * r * 0.42, r * 0.1)
				var cup := PackedVector2Array()
				for i in 9:
					var a := PI * i / 8.0
					cup.append(c + Vector2(cos(a) * r * 0.42, sin(a) * r * 0.5))
				for i in 5:
					var x := r * 0.42 - i * r * 0.21
					cup.append(c + Vector2(-x, -r * (0.12 if i % 2 == 0 else 0.0)))
				ci.draw_colored_polygon(cup, color)
				ci.draw_polyline(cup + PackedVector2Array([cup[0]]), OUTLINE, line)
				ci.draw_line(c + Vector2(-r * 0.25, r * 0.12), c + Vector2(r * 0.25, r * 0.12), color.darkened(0.12), line)
		&"beet":
			# A sugar beet: a fat, pale, tapering root with a green leafy crown.
			var leaf := Color(0.36, 0.6, 0.28)
			for k in 3:
				var tip := at + Vector2((k - 1) * r * 0.45, -r * 0.95)
				_poly(ci, [at + Vector2(-r * 0.1, -r * 0.4), tip + Vector2(-r * 0.12, 0), tip + Vector2(r * 0.12, 0), at + Vector2(r * 0.1, -r * 0.4)], leaf.darkened(0.1 * k))
			var root := PackedVector2Array()
			for i in 13:
				var a := PI * i / 12.0
				root.append(at + Vector2(cos(a) * r * 0.55, -r * 0.35 - sin(a) * r * 0.1))
			root.reverse()
			root.append(at + Vector2(r * 0.08, r * 0.95))
			root.append(at + Vector2(-r * 0.08, r * 0.95))
			var outer := PackedVector2Array()
			for v in root:
				outer.append(at + (v - at) * 1.08)
			ci.draw_colored_polygon(outer, OUTLINE)
			ci.draw_colored_polygon(root, color)
			ci.draw_line(at + Vector2(-r * 0.25, 0), at + Vector2(-r * 0.05, r * 0.02), dark, line * 0.7)
			ci.draw_line(at + Vector2(r * 0.12, r * 0.35), at + Vector2(r * 0.28, r * 0.3), dark, line * 0.7)
			ci.draw_circle(at + Vector2(-r * 0.22, -r * 0.2), r * 0.1, light)
		&"cubes":
			# Three sugar cubes, two side by side and one on top, each with a
			# lit top face and a shaded side face so they read as cubes.
			for k: Vector2 in [Vector2(-0.42, 0.28), Vector2(0.42, 0.28), Vector2(0.0, -0.38)]:
				var o := at + k * r
				var s := r * 0.4
				var top := PackedVector2Array([o + Vector2(-s, -s * 0.5), o + Vector2(0, -s), o + Vector2(s, -s * 0.5), o + Vector2(0, 0)])
				var left := PackedVector2Array([o + Vector2(-s, -s * 0.5), o, o + Vector2(0, s), o + Vector2(-s, s * 0.5)])
				var right := PackedVector2Array([o, o + Vector2(s, -s * 0.5), o + Vector2(s, s * 0.5), o + Vector2(0, s)])
				var hull := PackedVector2Array([o + Vector2(-s, -s * 0.5), o + Vector2(0, -s), o + Vector2(s, -s * 0.5),
						o + Vector2(s, s * 0.5), o + Vector2(0, s), o + Vector2(-s, s * 0.5)])
				var outer := PackedVector2Array()
				for v in hull:
					outer.append(o + (v - o) * 1.12)
				ci.draw_colored_polygon(outer, OUTLINE)
				ci.draw_colored_polygon(left, color.darkened(0.12))
				ci.draw_colored_polygon(right, color.darkened(0.25))
				ci.draw_colored_polygon(top, light)
		&"potato":
			# A potato: a lumpy oval tuber with a few dark eyes and a highlight.
			var tuber := PackedVector2Array()
			for i in 18:
				var a := TAU * i / 18.0
				var bump := 1.0 + 0.07 * sin(a * 3.0 + 0.6)
				tuber.append(at + Vector2(cos(a) * r * 0.85, sin(a) * r * 0.6).rotated(-0.35) * bump)
			var rim := PackedVector2Array()
			for v in tuber:
				rim.append(at + (v - at) * 1.1)
			ci.draw_colored_polygon(rim, OUTLINE)
			ci.draw_colored_polygon(tuber, color)
			for e: Vector2 in [Vector2(-0.4, -0.05), Vector2(0.15, 0.22), Vector2(0.45, -0.2)]:
				ci.draw_circle(at + e * r, r * 0.07, dark)
			_ellipse_rot(ci, at + Vector2(-r * 0.25, -r * 0.25), Vector2(r * 0.22, r * 0.08), -0.35, light)
		&"strips":
			# Potato strips: a fanned bundle of long square-cut sticks.
			for k in 5:
				var ang := (k - 2) * 0.16
				var dir := Vector2.UP.rotated(ang)
				var side := Vector2(dir.y, -dir.x) * r * 0.11
				var foot := at + Vector2((k - 2) * r * 0.12, r * 0.85)
				var tip := foot + dir * r * (1.6 - absf(k - 2) * 0.12)
				_poly_outlined(ci, [foot - side, tip - side, tip + side, foot + side], color if k % 2 == 0 else color.darkened(0.08), line * 0.8)
				ci.draw_line(foot + side * 0.4, tip + side * 0.4, light, line * 0.6)
		&"fries_bag":
			# A bag of frozen fries: a pale-blue frosty pouch with a clear window
			# full of golden sticks, crimped seals top and bottom and a few frost specks.
			var bag_col := Color(0.62, 0.8, 0.94)
			var pouch := [at + Vector2(-r * 0.75, -r * 0.8), at + Vector2(r * 0.75, -r * 0.8), at + Vector2(r * 0.85, r * 0.8), at + Vector2(-r * 0.85, r * 0.8)]
			_poly_outlined(ci, pouch, bag_col, line)
			ci.draw_line(at + Vector2(-r * 0.72, -r * 0.66), at + Vector2(r * 0.72, -r * 0.66), bag_col.darkened(0.25), line)
			ci.draw_line(at + Vector2(-r * 0.82, r * 0.66), at + Vector2(r * 0.82, r * 0.66), bag_col.darkened(0.25), line)
			var win := Rect2(at + Vector2(-r * 0.6, -r * 0.5), Vector2(r * 1.2, r * 1.06))
			ci.draw_rect(win, Color(0.95, 0.97, 1.0))
			for k in 5:
				var x := win.position.x + win.size.x * (k + 0.5) / 5.0
				var tilt := (k - 2) * r * 0.05
				ci.draw_line(Vector2(x - tilt, win.end.y - r * 0.04), Vector2(x + tilt, win.position.y + r * (0.06 + 0.05 * (k % 2))), color, r * 0.18)
			ci.draw_rect(win, OUTLINE, false, line * 0.6)
			for e: Vector2 in [Vector2(-0.68, -0.58), Vector2(0.7, 0.62), Vector2(-0.72, 0.62), Vector2(0.66, -0.58)]:
				ci.draw_circle(at + e * r, r * 0.05, Color(1, 1, 1))
		&"carton":
			# An open egg carton from above: a grey pulp tray with two rows of three eggs.
			var tray := Rect2(at - Vector2(r * 0.95, r * 0.65), Vector2(r * 1.9, r * 1.3))
			ci.draw_rect(tray.grow(line), OUTLINE)
			ci.draw_rect(tray, Color(0.72, 0.7, 0.66))
			for row in 2:
				for col in 3:
					var e := tray.position + Vector2(tray.size.x * (col + 0.5) / 3.0, tray.size.y * (row + 0.5) / 2.0)
					ci.draw_circle(e, r * 0.28, OUTLINE)
					ci.draw_circle(e, r * 0.24, color)
					ci.draw_circle(e + Vector2(-r * 0.07, -r * 0.07), r * 0.07, light)
		&"wheel":
			# A cheese wheel from above with a wedge cut out, a darker rind and a few eyes.
			var cut := 0.55  # wedge width, radians, opening to the lower right
			var rind := PackedVector2Array([at])
			var paste := PackedVector2Array([at])
			for i in 29:
				var a := cut * 0.5 + (TAU - cut) * i / 28.0
				rind.append(at + Vector2.from_angle(a + 0.6) * r * 0.95)
				paste.append(at + Vector2.from_angle(a + 0.6) * r * 0.78)
			var outer := PackedVector2Array()
			for v in rind:
				outer.append(at + (v - at) * 1.08)
			ci.draw_colored_polygon(outer, OUTLINE)
			ci.draw_colored_polygon(rind, dark)
			ci.draw_colored_polygon(paste, color)
			for e in [Vector2(-0.35, -0.2), Vector2(0.1, -0.45), Vector2(-0.15, 0.35), Vector2(-0.5, 0.15)]:
				ci.draw_circle(at + e * r, r * 0.09, color.darkened(0.18))
			ci.draw_circle(at + Vector2(-r * 0.2, -r * 0.5), r * 0.1, light)
		_:
			ci.draw_circle(at, r + 1.0, OUTLINE)
			ci.draw_circle(at, r, color)


## Outline of an upright egg centred on `at`, about `r` from centre to edge.
static func _egg_points(at: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		var y := sin(a)
		var wide := 0.68 * (1.0 + 0.16 * y)
		pts.append(at + Vector2(cos(a) * r * wide, y * r * 0.9 + r * 0.04))
	return pts


## A texture holding every item's icon in a grid of CELL px cells, drawn by
## the GPU once (a SubViewport parented under `owner`). Use cell_of() to find
## an item's cell. Returns null in a headless run.
static func atlas(owner: Node, items: Array[ItemDef]) -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	if _atlas_viewport == null or not is_instance_valid(_atlas_viewport):
		_atlas_index.clear()
		var rows := ceili(float(items.size()) / _atlas_columns)
		_atlas_viewport = SubViewport.new()
		_atlas_viewport.size = Vector2i(_atlas_columns * CELL, maxi(1, rows) * CELL)
		_atlas_viewport.transparent_bg = true
		_atlas_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		var painter := AtlasPainter.new()
		painter.items = items
		painter.columns = _atlas_columns
		_atlas_viewport.add_child(painter)
		owner.add_child(_atlas_viewport)
		for i in items.size():
			_atlas_index[items[i].id] = i
	return _atlas_viewport.get_texture()


## Atlas cell (column, row) of an item.
static func cell_of(item: ItemDef) -> Vector2:
	var i: int = _atlas_index.get(item.id, 0)
	return Vector2(i % _atlas_columns, floori(float(i) / _atlas_columns))


## Atlas grid size in cells.
static func grid() -> Vector2:
	var rows := ceili(float(_atlas_index.size()) / _atlas_columns)
	return Vector2(_atlas_columns, maxi(1, rows))


## Draws the atlas once.
class AtlasPainter:
	extends Node2D
	var items: Array[ItemDef] = []
	var columns := 8

	func _draw() -> void:
		var cell := float(ItemIcons.CELL)
		for i in items.size():
			var c := Vector2((i % columns) + 0.5, floori(float(i) / columns) + 0.5) * cell
			ItemIcons.draw_item(self, items[i], c, cell * 0.46)


static func _poly(ci: CanvasItem, pts: Array, color: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array(pts), color)


static func _poly_outlined(ci: CanvasItem, pts: Array, color: Color, line: float) -> void:
	var p := PackedVector2Array(pts)
	ci.draw_colored_polygon(p, color)
	p.append(p[0])
	ci.draw_polyline(p, OUTLINE, line)


static func _ellipse(ci: CanvasItem, c: Vector2, radii: Vector2, color: Color, outline_width: float) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(c + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	if outline_width > 0.0:
		var grown := PackedVector2Array()
		for i in 20:
			var a := TAU * i / 20.0
			grown.append(c + Vector2(cos(a) * (radii.x + outline_width), sin(a) * (radii.y + outline_width)))
		ci.draw_colored_polygon(grown, color)
	else:
		ci.draw_colored_polygon(pts, color)


static func _ellipse_rot(ci: CanvasItem, c: Vector2, radii: Vector2, angle: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(c + Vector2(cos(a) * radii.x, sin(a) * radii.y).rotated(angle))
	ci.draw_colored_polygon(pts, color)
