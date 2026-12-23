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
const FLOW_FROM := Color(1.0, 0.72, 0.25, 0.95)
const FLOW_TO := Color(0.45, 0.95, 0.5, 0.95)


static func draw(ci: CanvasItem, def: BuildingDef, rect: Rect2, facing: int, tint := Color.WHITE, ghost := false) -> void:
	if def.is_underpass():
		draw_underpass(ci, rect, facing, 1, def.color * tint)
		return
	if def.trench:
		draw_trench(ci, rect, 0b0101 if ghost else 0, false, def.color * tint)
		return
	if def.is_inserter():
		draw_inserter_base(ci, rect, facing, def.color * tint)
		if ghost:
			draw_inserter_arm(ci, rect.get_center(), facing, 0.0, def.color * tint, null, rect.size.x)
		return
	if def.splitter:
		draw_splitter(ci, rect, facing, def.color * tint)
		return
	if def.train_part != &"":
		# The car stretches back from this tile, against the way it faces.
		var f := Vector2(Facing.to_vector(facing))
		var head := rect.get_center() + f * rect.size.x * 0.45
		draw_car(ci, def, head - f * rect.size.x * TrainSystem.CAR_LENGTH * 0.5, f, rect.size.x, tint, null)
		return
	if def.defense == &"fence":
		draw_fence(ci, rect, (1 << Facing.EAST) | (1 << Facing.WEST) if ghost else 0, def.color * tint)
		return
	if ghost and def.defense_radius > 0:
		var reach := rect.grow(def.defense_radius * TileGrid.TILE_SIZE)
		ci.draw_rect(reach, Color(1.0, 0.6, 0.3, 0.10 * tint.a))
		ci.draw_rect(reach, Color(1.0, 0.7, 0.4, 0.6 * tint.a), false, 2.0)
	if def.road:
		draw_road(ci, rect, 0b1111 if ghost else 0, def.color * tint)
		return
	if def.rail:
		draw_rail(ci, rect, (1 << Facing.NORTH) | (1 << Facing.SOUTH) if ghost else 0, def.color * tint)
		return
	if def.fluid_role == &"pipe":
		# Placed pipes are drawn with their real connections by BuildingsView.
		draw_pipe(ci, rect, 0b1111 if ghost else 0, def.color * tint)
		return
	if ghost and def.irrigation_radius > 0:
		var reach := rect.grow(def.irrigation_radius * TileGrid.TILE_SIZE)
		ci.draw_rect(reach, Color(0.4, 0.7, 1.0, 0.12 * tint.a))
		ci.draw_rect(reach, Color(0.5, 0.8, 1.0, 0.6 * tint.a), false, 2.0)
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
	if not def.crafting_categories.is_empty() and def.rotatable:
		# Output side: a pale notch on the edge it faces (products go onto a belt there).
		var edge := c + Vector2(fwd.x * body.size.x, fwd.y * body.size.y) * 0.5
		var sdo := Vector2(-fwd.y, fwd.x) * 7.0
		ci.draw_colored_polygon(PackedVector2Array([edge + fwd * 5.0, edge - fwd * 3.0 + sdo, edge - fwd * 3.0 - sdo]), Color(1, 0.95, 0.75, 0.9 * tint.a))
		if def.back_output:
			# Co-products leave by the back: a tan notch pointing out that way.
			var bedge := c - Vector2(fwd.x * body.size.x, fwd.y * body.size.y) * 0.5
			ci.draw_colored_polygon(PackedVector2Array([bedge - fwd * 5.0, bedge + fwd * 3.0 + sdo, bedge + fwd * 3.0 - sdo]), Color(0.85, 0.65, 0.35, 0.9 * tint.a))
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
		&"grinder":
			# A steel drum with grinding teeth.
			ci.draw_circle(c, short * 0.32, light)
			for k in 8:
				var dir := Vector2.RIGHT.rotated(TAU * k / 8.0)
				ci.draw_line(c + dir * short * 0.18, c + dir * short * 0.32, dark, 2.0)
			ci.draw_circle(c, short * 0.1, dark)
		&"seed_drill":
			# Seed hopper: a funnel pointing down the row.
			var tip := c + fwd * short * 0.3
			var back := c - fwd * short * 0.2
			var sd := Vector2(-fwd.y, fwd.x) * short * 0.28
			ci.draw_colored_polygon(PackedVector2Array([tip, back + sd, back - sd]), light)
		&"harvester":
			# Reel: stripes across the front.
			var sd2 := Vector2(-fwd.y, fwd.x) * short * 0.32
			for k in 3:
				var p := c + fwd * short * (0.05 + k * 0.12)
				ci.draw_line(p - sd2, p + sd2, dark, 2.0)
		&"board":
			# Notes pinned to a wooden board.
			for k in 3:
				var note := Rect2(body.position + Vector2(6 + k * (body.size.x - 12) / 3.0, 5), Vector2((body.size.x - 12) / 3.0 - 3, body.size.y - 10))
				ci.draw_rect(note, Color(0.95, 0.92, 0.82, tint.a))
				ci.draw_circle(note.position + Vector2(note.size.x * 0.5, 2), 1.5, Color(0.8, 0.2, 0.2, tint.a))
		&"inserter":
			# Just the base; the arm is drawn by InserterView because it moves.
			pass
		&"source":
			# A hopper shape: the item colour is drawn on top by the view.
			ci.draw_circle(c, short * 0.30, dark)
		&"kiln":
			ci.draw_circle(c, short * 0.36, light)
			ci.draw_arc(c, short * 0.36, 0, TAU, 32, dark, 2.0)
			# Fire mouth on the front.
			var mouth := c + fwd * short * 0.24
			ci.draw_circle(mouth, short * 0.11, Color(0.95, 0.55, 0.2) * tint)
		&"tank":
			# A round tank seen from above, with a rim and a hatch.
			ci.draw_circle(c, short * 0.42, light)
			ci.draw_arc(c, short * 0.42, 0, TAU, 40, dark, 2.5)
			ci.draw_arc(c, short * 0.3, 0, TAU, 40, dark.lightened(0.2), 1.5)
			ci.draw_circle(c + Vector2(short * 0.2, -short * 0.2), short * 0.06, dark)
		&"enzyme_reactor":
			# A tall jacketed vessel with an agitator, and a steam coil.
			ci.draw_circle(c, short * 0.36, light)
			ci.draw_arc(c, short * 0.36, 0, TAU, 32, dark, 2.5)
			ci.draw_arc(c, short * 0.27, 0, TAU, 32, Color(0.92, 0.66, 0.25) * tint, 2.0)
			for k in 4:
				var d := Vector2.RIGHT.rotated(TAU * k / 4.0 + 0.4)
				ci.draw_line(c, c + d * short * 0.2, dark, 2.5)
			ci.draw_circle(c, short * 0.06, dark)
		&"fermenter":
			# A big domed vessel with a manway, a cooling jacket ring and an
			# airlock on top.
			ci.draw_circle(c, short * 0.44, light)
			ci.draw_arc(c, short * 0.44, 0, TAU, 48, dark, 2.5)
			ci.draw_arc(c, short * 0.36, 0, TAU, 48, Color(0.45, 0.62, 0.78) * tint, 2.0)
			ci.draw_circle(c, short * 0.12, Color(0.78, 0.62, 0.32) * tint)
			ci.draw_arc(c, short * 0.12, 0, TAU, 20, dark, 1.5)
			ci.draw_circle(c + Vector2(-short * 0.22, -short * 0.18), short * 0.06, dark)
		&"column":
			# A tall column seen from above: a ring of trays, a condenser
			# off to one side.
			ci.draw_circle(c, short * 0.3, light)
			for k in 3:
				ci.draw_arc(c, short * (0.3 - 0.08 * k), 0, TAU, 32, dark, 1.5)
			var cond := c + Vector2(short * 0.3, -short * 0.3)
			ci.draw_line(c, cond, dark, 3.0)
			ci.draw_circle(cond, short * 0.1, Color(0.82, 0.92, 0.98) * tint)
			ci.draw_arc(cond, short * 0.1, 0, TAU, 16, dark, 1.5)
		&"drum_filler":
			# A filling head over a row of drums on a roller table.
			ci.draw_rect(body.grow(-short * 0.1), Color(0.55, 0.57, 0.6) * tint)
			for k in 3:
				var d := c + Vector2(-short * 0.24 + k * short * 0.24, short * 0.12)
				ci.draw_circle(d, short * 0.1, Color(0.3, 0.5, 0.75) * tint)
				ci.draw_arc(d, short * 0.1, 0, TAU, 14, dark, 1.5)
			ci.draw_rect(Rect2(c + Vector2(-short * 0.06, -short * 0.32), Vector2(short * 0.12, short * 0.3)), dark)
		&"purifier":
			# Three ion-exchange columns of resin beads in a frame.
			ci.draw_rect(body.grow(-short * 0.1), Color(0.5, 0.52, 0.55) * tint)
			for k in 3:
				var col := c + Vector2(-short * 0.25 + k * short * 0.25, 0)
				ci.draw_circle(col, short * 0.11, light)
				ci.draw_arc(col, short * 0.11, 0, TAU, 14, dark, 1.5)
				ci.draw_circle(col, short * 0.04, Color(0.85, 0.7, 0.3) * tint)
		&"oil_refiner":
			# A bleaching tank beside a filter press of upright plates.
			ci.draw_circle(c - Vector2(short * 0.18, 0), short * 0.24, light)
			ci.draw_arc(c - Vector2(short * 0.18, 0), short * 0.24, 0, TAU, 24, dark, 2.0)
			for k in 4:
				var x := c.x + short * (0.12 + 0.08 * k)
				ci.draw_line(Vector2(x, c.y - short * 0.25), Vector2(x, c.y + short * 0.25), Color(0.95, 0.82, 0.3) * tint, 3.0)
		&"compressor":
			# A cylinder block with cooling fins and a pressure gauge.
			ci.draw_rect(Rect2(c - Vector2(short * 0.3, short * 0.2), Vector2(short * 0.6, short * 0.4)), light)
			for k in 5:
				var x := c.x - short * 0.24 + k * short * 0.12
				ci.draw_line(Vector2(x, c.y - short * 0.2), Vector2(x, c.y + short * 0.2), dark, 1.5)
			ci.draw_circle(c + Vector2(short * 0.22, -short * 0.28), short * 0.09, Color.WHITE * tint)
			ci.draw_line(c + Vector2(short * 0.22, -short * 0.28), c + Vector2(short * 0.27, -short * 0.33), Color(0.85, 0.2, 0.2) * tint, 1.5)
		&"isomerizer":
			# Two packed enzyme columns joined by a pipe, with an amber glow.
			for k in 2:
				var col := c + Vector2(-short * 0.18 + k * short * 0.36, 0)
				ci.draw_circle(col, short * 0.17, light)
				ci.draw_circle(col, short * 0.11, Color(0.96, 0.72, 0.2) * tint)
				ci.draw_arc(col, short * 0.17, 0, TAU, 20, dark, 1.5)
			ci.draw_line(c - Vector2(short * 0.02, 0), c + Vector2(short * 0.02, 0), dark, 3.0)
		&"polymerizer":
			# A stirred reactor feeding an extruder that cuts pellets.
			ci.draw_circle(c - Vector2(short * 0.15, 0), short * 0.22, light)
			ci.draw_arc(c - Vector2(short * 0.15, 0), short * 0.22, 0, TAU, 20, dark, 1.5)
			ci.draw_rect(Rect2(c + Vector2(short * 0.05, -short * 0.06), Vector2(short * 0.3, short * 0.12)), dark)
			for k in 3:
				ci.draw_circle(c + Vector2(short * 0.38, -short * 0.16 + k * short * 0.16), short * 0.04, Color.WHITE * tint)
		&"crystallizer":
			# A conical vessel seen from above with crystals glinting inside.
			ci.draw_circle(c, short * 0.34, light)
			ci.draw_arc(c, short * 0.34, 0, TAU, 32, dark, 2.0)
			for k in 5:
				var d := Vector2.RIGHT.rotated(TAU * k / 5.0) * short * 0.16
				ci.draw_colored_polygon(PackedVector2Array([c + d + Vector2(0, -4), c + d + Vector2(3, 0), c + d + Vector2(0, 4), c + d + Vector2(-3, 0)]), Color(0.9, 0.97, 1.0) * tint)
		&"hydrogenator":
			# A thick pressure vessel with bolted flanges and a hydrogen line.
			ci.draw_circle(c, short * 0.3, light)
			ci.draw_arc(c, short * 0.3, 0, TAU, 32, dark, 3.0)
			for k in 8:
				ci.draw_circle(c + Vector2.RIGHT.rotated(TAU * k / 8.0) * short * 0.3, 2.0, dark)
			ci.draw_line(c, c + Vector2(short * 0.42, -short * 0.42), Color(0.85, 0.3, 0.3) * tint, 2.0)
		&"hydrocyclone":
			# A cluster of cones (seen from above as rings) on a manifold.
			ci.draw_line(c - Vector2(short * 0.36, 0), c + Vector2(short * 0.36, 0), dark, 4.0)
			for k in 4:
				var at := c + Vector2(-short * 0.27 + k * short * 0.18, (-1.0 if k % 2 == 0 else 1.0) * short * 0.14)
				ci.draw_circle(at, short * 0.09, light)
				ci.draw_circle(at, short * 0.03, dark)
		&"fiber_screen":
			# A curved wedge-wire screen with fiber caught on it.
			ci.draw_arc(c + Vector2(0, short * 0.3), short * 0.45, PI * 1.15, PI * 1.85, 16, light, short * 0.22)
			for k in 7:
				var a := PI * (1.18 + 0.1 * k)
				var p := c + Vector2(0, short * 0.3) + Vector2.RIGHT.rotated(a) * short * 0.45
				ci.draw_line(p, p + Vector2(0, short * 0.08), dark, 1.0)
			ci.draw_circle(c + Vector2(short * 0.05, -short * 0.08), short * 0.06, Color(0.85, 0.75, 0.5) * tint)
		&"cyclonettes":
			# Banks of tiny cyclonettes: a grid of small rings in a housing.
			ci.draw_rect(body.grow(-short * 0.12), Color(0.5, 0.55, 0.6) * tint)
			for y in 4:
				for x in 4:
					ci.draw_circle(c + Vector2(-short * 0.24 + x * short * 0.16, -short * 0.24 + y * short * 0.16), short * 0.05, light)
		&"boiler":
			# A firebox glowing at the front and a chimney with a puff.
			ci.draw_rect(body.grow(-short * 0.12), Color(0.42, 0.3, 0.26) * tint)
			ci.draw_rect(Rect2(c + Vector2(-short * 0.16, short * 0.05), Vector2(short * 0.32, short * 0.18)), Color(0.98, 0.55, 0.2) * tint)
			var chim := c + Vector2(short * 0.22, -short * 0.2)
			ci.draw_circle(chim, short * 0.1, dark)
			ci.draw_circle(chim + Vector2(short * 0.08, -short * 0.12), short * 0.08, Color(0.92, 0.93, 0.95, 0.7 * tint.a))
		&"jet_cooker":
			# A steam jet: a small body with a nozzle and a long hold tube.
			ci.draw_circle(c - fwd * short * 0.2, short * 0.2, light)
			ci.draw_arc(c - fwd * short * 0.2, short * 0.2, 0, TAU, 16, dark, 1.5)
			ci.draw_line(c - fwd * short * 0.05, c + fwd * short * 0.45, dark, 5.0)
			ci.draw_line(c - fwd * short * 0.05, c + fwd * short * 0.45, Color(0.96, 0.86, 0.62) * tint, 2.5)
		&"holding_tank":
			# A tall insulated tank with a slow stirrer.
			ci.draw_circle(c, short * 0.38, light)
			ci.draw_arc(c, short * 0.38, 0, TAU, 32, dark, 3.0)
			ci.draw_arc(c, short * 0.3, 0, TAU, 32, Color(0.94, 0.82, 0.5) * tint, 2.0)
			ci.draw_line(c - Vector2(short * 0.15, 0), c + Vector2(short * 0.15, 0), dark, 2.0)
		&"sacch_tank":
			# A big saccharification tank: a wide vessel with a top manway and level ring.
			ci.draw_circle(c, short * 0.44, light)
			ci.draw_arc(c, short * 0.44, 0, TAU, 48, dark, 3.0)
			ci.draw_circle(c, short * 0.32, Color(0.9, 0.76, 0.42) * tint)
			ci.draw_circle(c + Vector2(short * 0.2, -short * 0.2), short * 0.07, dark)
		&"drum_filter":
			# A rotary precoat drum filter in a trough, with its knife.
			ci.draw_rect(body.grow(-short * 0.12), Color(0.45, 0.47, 0.5) * tint)
			ci.draw_rect(Rect2(c - Vector2(short * 0.3, short * 0.2), Vector2(short * 0.6, short * 0.4)), light)
			for k in 6:
				var x := c.x - short * 0.25 + k * short * 0.1
				ci.draw_line(Vector2(x, c.y - short * 0.2), Vector2(x, c.y + short * 0.2), dark, 1.0)
			ci.draw_line(c + Vector2(-short * 0.3, short * 0.22), c + Vector2(short * 0.3, short * 0.22), Color(0.5, 0.4, 0.28) * tint, 3.0)
		&"carbon_column":
			# A black carbon column with a sight glass.
			ci.draw_circle(c, short * 0.36, Color(0.18, 0.18, 0.2) * tint)
			ci.draw_arc(c, short * 0.36, 0, TAU, 24, light, 2.0)
			ci.draw_circle(c + Vector2(short * 0.14, -short * 0.14), short * 0.07, Color(0.6, 0.8, 0.95) * tint)
		&"evaporator":
			# Three evaporator effects in a row with a vapour line over them.
			# The row runs along the building's long side, so it turns with it.
			var ev_along := fwd if absf(body.size.dot(fwd)) >= absf(body.size.dot(Vector2(fwd.y, fwd.x))) else Vector2(fwd.y, fwd.x)
			var ev_across := Vector2(-ev_along.y, ev_along.x)
			for k in 3:
				var at := c + ev_along * (-short * 0.32 + k * short * 0.32)
				ci.draw_circle(at, short * 0.16, light)
				ci.draw_arc(at, short * 0.16, 0, TAU, 20, dark, 1.5)
			ci.draw_line(c + ev_across * short * 0.22 - ev_along * short * 0.4, c + ev_across * short * 0.22 + ev_along * short * 0.4, Color(0.92, 0.93, 0.96) * tint, 3.0)
		&"cattle_barn", &"pig_barn", &"chicken_coop":
			# A pen of straw with animals in it, and a red barn roof along the back.
			ci.draw_rect(body.grow(-short * 0.06), Color(0.86, 0.76, 0.46) * tint)
			var roof := Rect2(body.position + Vector2(3, 3), Vector2(body.size.x - 6, body.size.y * 0.28))
			ci.draw_rect(roof, Color(0.68, 0.24, 0.2) * tint)
			ci.draw_line(Vector2(roof.position.x, roof.get_center().y), Vector2(roof.end.x, roof.get_center().y), Color(0.5, 0.16, 0.14) * tint, 2.0)
			var n := 4 if def.look == &"cattle_barn" else (3 if def.look == &"pig_barn" else 5)
			for k in n:
				var at := body.position + Vector2(body.size.x * (k + 0.5) / n, body.size.y * (0.55 + 0.18 * (k % 2)))
				match def.look:
					&"cattle_barn":
						# A black-and-white cow from above: body, head, a patch.
						ci.draw_rect(Rect2(at - Vector2(short * 0.08, short * 0.12), Vector2(short * 0.16, short * 0.24)), Color.WHITE * tint)
						ci.draw_circle(at + Vector2(short * 0.03, -short * 0.04), short * 0.05, Color(0.1, 0.1, 0.1) * tint)
						ci.draw_circle(at + Vector2(0, -short * 0.15), short * 0.05, Color(0.2, 0.2, 0.2) * tint)
					&"pig_barn":
						ci.draw_circle(at, short * 0.09, Color(0.96, 0.7, 0.68) * tint)
						ci.draw_circle(at + Vector2(0, -short * 0.1), short * 0.05, Color(0.92, 0.6, 0.6) * tint)
					_:
						ci.draw_circle(at, short * 0.07, Color(0.98, 0.96, 0.9) * tint)
						ci.draw_circle(at + Vector2(0, -short * 0.07), short * 0.025, Color(0.9, 0.2, 0.15) * tint)
		&"packing_plant":
			# A white plant from above: a rail of hanging carcasses over a tiled kill floor,
			# a cold room, and a loading dock along the front.
			ci.draw_rect(body.grow(-short * 0.06), Color(0.9, 0.91, 0.93) * tint)
			var kill_floor := Rect2(body.position + body.size * Vector2(0.1, 0.12), body.size * Vector2(0.52, 0.62))
			ci.draw_rect(kill_floor, Color(0.78, 0.82, 0.86) * tint)
			for k in 4:
				var y := kill_floor.position.y + kill_floor.size.y * (k + 0.5) / 4.0
				ci.draw_line(Vector2(kill_floor.position.x, y), Vector2(kill_floor.end.x, y), Color(0.7, 0.74, 0.78) * tint, 1.0)
			var rail_y := kill_floor.position.y + kill_floor.size.y * 0.35
			ci.draw_line(Vector2(kill_floor.position.x, rail_y), Vector2(kill_floor.end.x, rail_y), dark, 2.5)
			for k in 4:
				var hx := kill_floor.position.x + kill_floor.size.x * (k + 0.5) / 4.0
				ci.draw_line(Vector2(hx, rail_y), Vector2(hx, rail_y + short * 0.06), dark, 1.5)
				ci.draw_rect(Rect2(Vector2(hx - short * 0.035, rail_y + short * 0.06), Vector2(short * 0.07, short * 0.16)),
					Color(0.78, 0.3, 0.3) * tint)
			var cold := Rect2(Vector2(kill_floor.end.x + short * 0.05, kill_floor.position.y), Vector2(body.end.x - kill_floor.end.x - short * 0.15, kill_floor.size.y))
			ci.draw_rect(cold, Color(0.62, 0.8, 0.94) * tint)
			ci.draw_rect(cold, dark, false, 1.5)
			var flake := cold.get_center()
			for k in 3:
				var d := Vector2.from_angle(k * PI / 3.0) * short * 0.07
				ci.draw_line(flake - d, flake + d, Color.WHITE * tint, 1.5)
			var dock := Rect2(Vector2(body.position.x + short * 0.1, body.end.y - short * 0.2), Vector2(body.size.x - short * 0.2, short * 0.1))
			ci.draw_rect(dock, Color(0.55, 0.56, 0.58) * tint)
		&"stun_box":
			# A stunning pen (a narrow steel box) with a bleed trough beside it and a drain.
			ci.draw_rect(body.grow(-short * 0.06), Color(0.86, 0.88, 0.9) * tint)
			var pen := Rect2(body.position + body.size * Vector2(0.12, 0.12), body.size * Vector2(0.32, 0.76))
			ci.draw_rect(pen, Color(0.6, 0.63, 0.67) * tint)
			ci.draw_rect(pen, dark, false, 1.5)
			for k in 3:
				var y := pen.position.y + pen.size.y * (k + 1) / 4.0
				ci.draw_line(Vector2(pen.position.x, y), Vector2(pen.end.x, y), dark, 1.0)
			var trough := Rect2(body.position + body.size * Vector2(0.54, 0.16), body.size * Vector2(0.32, 0.68))
			ci.draw_rect(trough, Color(0.7, 0.72, 0.75) * tint)
			ci.draw_rect(trough.grow(-short * 0.05), Color(0.55, 0.06, 0.08) * tint)
			ci.draw_circle(trough.get_center() + Vector2(0, trough.size.y * 0.3), short * 0.05, dark)
		&"hide_puller":
			# A hide puller: two upright posts with a chain to a drum that peels the hide down.
			ci.draw_rect(body.grow(-short * 0.06), Color(0.86, 0.88, 0.9) * tint)
			for k in 2:
				var post := Rect2(body.position + body.size * Vector2(0.14 + k * 0.62, 0.14), body.size * Vector2(0.1, 0.72))
				ci.draw_rect(post, Color(0.45, 0.48, 0.52) * tint)
			var drum := body.position + body.size * Vector2(0.5, 0.72)
			ci.draw_circle(drum, short * 0.16, dark)
			ci.draw_circle(drum, short * 0.1, Color(0.62, 0.65, 0.7) * tint)
			ci.draw_line(body.position + body.size * Vector2(0.5, 0.2), drum, Color(0.3, 0.3, 0.32) * tint, 2.0)
			var hide := Rect2(body.position + body.size * Vector2(0.36, 0.22), body.size * Vector2(0.28, 0.3))
			ci.draw_rect(hide, Color(0.5, 0.33, 0.2) * tint)
		&"eviscerator":
			# An evisceration table: a stainless table with a gut cart and a split saw.
			ci.draw_rect(body.grow(-short * 0.06), Color(0.86, 0.88, 0.9) * tint)
			var table := Rect2(body.position + body.size * Vector2(0.12, 0.14), body.size * Vector2(0.5, 0.72))
			ci.draw_rect(table, Color(0.74, 0.77, 0.8) * tint)
			ci.draw_rect(table, dark, false, 1.5)
			ci.draw_rect(Rect2(table.position + table.size * Vector2(0.2, 0.15), table.size * Vector2(0.6, 0.7)), Color(0.82, 0.38, 0.36) * tint)
			var cart := Rect2(body.position + body.size * Vector2(0.68, 0.5), body.size * Vector2(0.22, 0.3))
			ci.draw_rect(cart, Color(0.5, 0.14, 0.18) * tint)
			ci.draw_rect(cart, dark, false, 1.0)
			var saw := body.position + body.size * Vector2(0.79, 0.28)
			ci.draw_circle(saw, short * 0.1, Color(0.7, 0.72, 0.76) * tint)
			for k in 6:
				var d := Vector2.from_angle(k * TAU / 6.0) * short * 0.1
				ci.draw_line(saw + d * 0.6, saw + d * 1.2, dark, 1.0)
		&"chill_cooler":
			# A cold room: insulated walls, rows of sides hanging on rails, frost and a fan.
			ci.draw_rect(body.grow(-short * 0.04), Color(0.92, 0.95, 0.98) * tint)
			var room := body.grow(-short * 0.12)
			ci.draw_rect(room, Color(0.66, 0.82, 0.94) * tint)
			ci.draw_rect(room, dark, false, 2.0)
			for row in 3:
				var y := room.position.y + room.size.y * (row + 0.3) / 3.0
				ci.draw_line(Vector2(room.position.x + 2, y), Vector2(room.end.x - 2, y), Color(0.4, 0.45, 0.5) * tint, 1.5)
				for k in 5:
					var hx := room.position.x + room.size.x * (k + 0.5) / 5.0
					ci.draw_rect(Rect2(Vector2(hx - short * 0.025, y + 1), Vector2(short * 0.05, room.size.y * 0.17)), Color(0.76, 0.36, 0.42) * tint)
			var fan := Vector2(room.end.x - short * 0.09, room.position.y + short * 0.09)
			ci.draw_circle(fan, short * 0.06, Color.WHITE * tint)
			for k in 3:
				var d := Vector2.from_angle(k * PI / 3.0) * short * 0.055
				ci.draw_line(fan - d, fan + d, dark, 1.2)
		&"fabrication_room":
			# A cutting room: two boning tables with knives and a conveyor between them,
			# white tote bins of cuts along the front.
			ci.draw_rect(body.grow(-short * 0.06), Color(0.93, 0.94, 0.95) * tint)
			var conveyor := Rect2(body.position + body.size * Vector2(0.1, 0.42), body.size * Vector2(0.8, 0.12))
			ci.draw_rect(conveyor, Color(0.35, 0.38, 0.42) * tint)
			for k in 8:
				var x := conveyor.position.x + conveyor.size.x * (k + 0.5) / 8.0
				ci.draw_line(Vector2(x, conveyor.position.y), Vector2(x, conveyor.end.y), Color(0.5, 0.53, 0.57) * tint, 1.0)
			for k in 2:
				var tbl := Rect2(body.position + body.size * Vector2(0.12 + k * 0.42, 0.14), body.size * Vector2(0.34, 0.22))
				ci.draw_rect(tbl, Color(0.74, 0.77, 0.8) * tint)
				ci.draw_rect(Rect2(tbl.position + tbl.size * Vector2(0.15, 0.25), tbl.size * Vector2(0.5, 0.5)), Color(0.78, 0.26, 0.26) * tint)
				ci.draw_line(tbl.position + tbl.size * Vector2(0.72, 0.3), tbl.position + tbl.size * Vector2(0.92, 0.7), dark, 1.5)
			for k in 4:
				var bin := Rect2(body.position + body.size * Vector2(0.12 + k * 0.2, 0.64), body.size * Vector2(0.15, 0.18))
				ci.draw_rect(bin, Color.WHITE * tint)
				ci.draw_rect(bin, dark, false, 1.0)
				ci.draw_rect(bin.grow(-short * 0.03), (Color(0.78, 0.26, 0.26) if k < 3 else Color(0.96, 0.9, 0.78)) * tint)
		&"scalder_dehairer":
			# A long scalding tub of steaming water with a hog floating in it, then a
			# dehairing drum with paddles, its hair chute at the back.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.86, 0.88, 0.9) * tint)
			var tub := Rect2(body.position + body.size * Vector2(0.08, 0.12), body.size * Vector2(0.48, 0.76))
			ci.draw_rect(tub, Color(0.6, 0.63, 0.67) * tint)
			ci.draw_rect(tub.grow(-short * 0.03), Color(0.56, 0.76, 0.86) * tint)
			ci.draw_rect(tub, dark, false, 1.5)
			var hog := tub.get_center()
			ci.draw_circle(hog + Vector2(0, -tub.size.y * 0.12), short * 0.08, Color(0.96, 0.8, 0.74) * tint)
			ci.draw_rect(Rect2(hog + Vector2(-short * 0.08, -tub.size.y * 0.12), Vector2(short * 0.16, tub.size.y * 0.3)), Color(0.96, 0.8, 0.74) * tint)
			for k in 3:
				var sx := tub.position.x + tub.size.x * (k + 0.5) / 3.0
				var wisp := PackedVector2Array()
				for i in 5:
					wisp.append(Vector2(sx + sin(i * 1.6 + k) * short * 0.025, tub.position.y + tub.size.y * (0.85 - i * 0.07)))
				ci.draw_polyline(wisp, Color(1, 1, 1, 0.7) * tint, 1.2)
			var drum_c := body.position + body.size * Vector2(0.77, 0.5)
			ci.draw_circle(drum_c, short * 0.19, dark)
			ci.draw_circle(drum_c, short * 0.16, Color(0.72, 0.75, 0.79) * tint)
			for k in 6:
				var d := Vector2.from_angle(k * TAU / 6.0 + 0.3) * short * 0.15
				ci.draw_line(drum_c, drum_c + d, Color(0.32, 0.34, 0.37) * tint, 2.0)
			ci.draw_circle(drum_c, short * 0.04, dark)
		&"smokehouse":
			# A dark wooden smokehouse: a pitched roof seen from above, a chimney with
			# smoke, and hams hanging under the eaves.
			ci.draw_rect(body.grow(-short * 0.06), Color(0.42, 0.3, 0.22) * tint)
			var roof := body.grow(-short * 0.12)
			ci.draw_rect(Rect2(roof.position, Vector2(roof.size.x, roof.size.y * 0.5)), Color(0.36, 0.25, 0.18) * tint)
			ci.draw_rect(Rect2(roof.position + Vector2(0, roof.size.y * 0.5), Vector2(roof.size.x, roof.size.y * 0.5)), Color(0.3, 0.2, 0.15) * tint)
			ci.draw_line(Vector2(roof.position.x, roof.get_center().y), Vector2(roof.end.x, roof.get_center().y), dark, 2.0)
			for k in 4:
				var y := roof.position.y + roof.size.y * (k + 0.5) / 4.0
				ci.draw_line(Vector2(roof.position.x + 2, y), Vector2(roof.end.x - 2, y), Color(0.25, 0.17, 0.12) * tint, 1.0)
			var chimney := Rect2(body.position + body.size * Vector2(0.62, 0.2), body.size * Vector2(0.16, 0.16))
			ci.draw_rect(chimney, Color(0.55, 0.5, 0.48) * tint)
			ci.draw_rect(chimney, dark, false, 1.0)
			for k in 3:
				ci.draw_circle(chimney.get_center() + Vector2(-short * 0.06 * k, -short * 0.07 * (k + 1)), short * (0.05 + 0.02 * k), Color(0.75, 0.75, 0.76, 0.6))
			for k in 3:
				var hx := roof.position.x + roof.size.x * (k + 0.5) / 3.0
				ci.draw_circle(Vector2(hx, roof.end.y - short * 0.08), short * 0.06, Color(0.66, 0.3, 0.22) * tint)
		&"sausage_kitchen":
			# A white kitchen: a meat grinder (round hopper), a mixing bowl and a stuffer
			# with a coil of sausage on the table.
			ci.draw_rect(body.grow(-short * 0.06), Color(0.93, 0.94, 0.95) * tint)
			var bench := Rect2(body.position + body.size * Vector2(0.1, 0.56), body.size * Vector2(0.8, 0.3))
			ci.draw_rect(bench, Color(0.74, 0.77, 0.8) * tint)
			ci.draw_rect(bench, dark, false, 1.0)
			var grinder := body.position + body.size * Vector2(0.28, 0.32)
			ci.draw_circle(grinder, short * 0.15, dark)
			ci.draw_circle(grinder, short * 0.12, Color(0.7, 0.72, 0.76) * tint)
			ci.draw_circle(grinder, short * 0.06, Color(0.86, 0.5, 0.48) * tint)
			var bowl := body.position + body.size * Vector2(0.7, 0.32)
			ci.draw_circle(bowl, short * 0.14, dark)
			ci.draw_circle(bowl, short * 0.11, Color(0.82, 0.84, 0.86) * tint)
			ci.draw_circle(bowl, short * 0.07, Color(0.8, 0.46, 0.4) * tint)
			for k in 4:
				var lc := bench.position + Vector2(bench.size.x * (k + 0.5) / 4.0, bench.size.y * 0.5)
				ci.draw_circle(lc, short * 0.055, Color(0.72, 0.36, 0.26) * tint)
				if k > 0:
					ci.draw_line(lc - Vector2(bench.size.x / 4.0 - short * 0.055, 0), lc - Vector2(short * 0.055, 0), dark, 1.0)
		&"immersion_chiller":
			# A long steel trough of ice water with an auger turning birds through it,
			# ice chips floating and the drive motor at the outlet end.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.84, 0.87, 0.9) * tint)
			var trough := body.grow(-short * 0.13)
			ci.draw_rect(trough, Color(0.6, 0.64, 0.68) * tint)
			ci.draw_rect(trough.grow(-short * 0.03), Color(0.62, 0.82, 0.94) * tint)
			ci.draw_rect(trough, dark, false, 1.5)
			var long_x := trough.size.x >= trough.size.y
			var length := trough.size.x if long_x else trough.size.y
			var turns := 7
			for k in turns:
				var f := (k + 0.5) / turns
				var mid := trough.position + (Vector2(trough.size.x * f, trough.size.y * 0.5) if long_x else Vector2(trough.size.x * 0.5, trough.size.y * f))
				var half := (Vector2(0, trough.size.y * 0.36) if long_x else Vector2(trough.size.x * 0.36, 0))
				var lean := (Vector2(length / turns * 0.3, 0) if long_x else Vector2(0, length / turns * 0.3))
				ci.draw_line(mid - half - lean, mid + half + lean, Color(0.38, 0.42, 0.46) * tint, 2.0)
				if k % 2 == 1:
					ci.draw_circle(mid + lean * 0.6, short * 0.06, Color(0.98, 0.86, 0.78) * tint)
			for k in 5:
				var ice := trough.position + trough.size * Vector2(fmod(k * 0.37 + 0.12, 0.9) + 0.05, fmod(k * 0.53 + 0.2, 0.8) + 0.1)
				ci.draw_rect(Rect2(ice - Vector2.ONE * short * 0.025, Vector2.ONE * short * 0.05), Color(1, 1, 1, 0.85) * tint)
			var motor := trough.end - Vector2.ONE * short * 0.1
			ci.draw_circle(motor, short * 0.09, dark)
			ci.draw_circle(motor, short * 0.065, Color(0.3, 0.5, 0.72) * tint)
		&"rendering_cooker":
			# A batch cooker: a steam-jacketed drum lying along the building with an
			# agitator shaft and paddles, a pressure gauge on top, and the drain pan
			# below it where hot tallow runs off the greaves.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.78, 0.76, 0.72) * tint)
			var drum := Rect2(body.position + body.size * Vector2(0.1, 0.14), body.size * Vector2(0.8, 0.46))
			_box.bg_color = Color(0.62, 0.64, 0.66) * tint
			_box.border_color = dark
			ci.draw_style_box(_box, drum)
			var jacket := drum.grow(-short * 0.05)
			ci.draw_rect(jacket, Color(0.5, 0.52, 0.55) * tint)
			for k in 4:
				var x := drum.position.x + drum.size.x * (k + 1) / 5.0
				ci.draw_line(Vector2(x, drum.position.y), Vector2(x, drum.end.y), dark, 2.0)
			var mid_y := drum.get_center().y
			ci.draw_line(Vector2(drum.position.x - short * 0.04, mid_y), Vector2(drum.end.x + short * 0.04, mid_y), Color(0.3, 0.3, 0.32) * tint, 3.0)
			for k in 5:
				var px := jacket.position.x + jacket.size.x * (k + 0.5) / 5.0
				var tilt := short * (0.06 if k % 2 == 0 else -0.06)
				ci.draw_line(Vector2(px - tilt, mid_y - jacket.size.y * 0.38), Vector2(px + tilt, mid_y + jacket.size.y * 0.38), Color(0.36, 0.37, 0.4) * tint, 2.0)
			var gauge := Vector2(drum.end.x - short * 0.1, drum.position.y + short * 0.02)
			ci.draw_circle(gauge, short * 0.06, dark)
			ci.draw_circle(gauge, short * 0.045, Color.WHITE * tint)
			ci.draw_line(gauge, gauge + Vector2(short * 0.03, -short * 0.02), Color(0.8, 0.1, 0.1) * tint, 1.2)
			var pan := Rect2(body.position + body.size * Vector2(0.18, 0.68), body.size * Vector2(0.64, 0.18))
			ci.draw_rect(pan, Color(0.55, 0.56, 0.58) * tint)
			ci.draw_rect(pan.grow(-short * 0.025), Color(0.94, 0.84, 0.5) * tint)
			for k in 4:
				var g := pan.position + pan.size * Vector2(0.15 + k * 0.22, 0.5)
				ci.draw_circle(g, short * 0.035, Color(0.56, 0.36, 0.2) * tint)
			ci.draw_rect(pan, dark, false, 1.2)
		&"crackling_press":
			# A screw press squeezing greaves (barrel with a worm, tallow dripping into a
			# tray) and a small hammer mill that grinds the cracklings into meal.
			ci.draw_rect(body.grow(-short * 0.06), Color(0.74, 0.7, 0.64) * tint)
			var barrel := Rect2(body.position + body.size * Vector2(0.1, 0.16), body.size * Vector2(0.62, 0.26))
			ci.draw_rect(barrel, Color(0.66, 0.68, 0.7) * tint)
			for k in 7:
				var x := barrel.position.x + (k + 0.5) * barrel.size.x / 7.0
				ci.draw_line(Vector2(x - short * 0.03, barrel.position.y), Vector2(x + short * 0.03, barrel.end.y), dark, 1.5)
			ci.draw_rect(barrel, dark, false, 1.2)
			var tray := Rect2(body.position + body.size * Vector2(0.12, 0.48), body.size * Vector2(0.56, 0.1))
			ci.draw_rect(tray, Color(0.94, 0.84, 0.5) * tint)
			for k in 3:
				var drip := Vector2(barrel.position.x + barrel.size.x * (k + 1) / 4.0, barrel.end.y + short * 0.04)
				ci.draw_circle(drip, short * 0.025, Color(0.94, 0.84, 0.5) * tint)
			var mill := body.position + body.size * Vector2(0.8, 0.68)
			ci.draw_circle(mill, short * 0.16, dark)
			ci.draw_circle(mill, short * 0.13, Color(0.58, 0.44, 0.3) * tint)
			for k in 4:
				var d := Vector2.from_angle(k * TAU / 4.0 + 0.4) * short * 0.11
				ci.draw_line(mill, mill + d, Color(0.32, 0.3, 0.3) * tint, 2.0)
			var heap := body.position + body.size * Vector2(0.4, 0.78)
			ci.draw_circle(heap, short * 0.12, Color(0.58, 0.44, 0.3) * tint)
			ci.draw_circle(heap + Vector2(-short * 0.04, -short * 0.04), short * 0.04, Color(0.7, 0.56, 0.4) * tint)
		&"blood_dryer":
			# A ring dryer: a loop of hot-air duct carrying blood solids round, a
			# cyclone that drops the dry meal out, and a coagulation tank.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.8, 0.78, 0.76) * tint)
			var ring_c := body.position + body.size * Vector2(0.5, 0.38)
			var ring_r := short * 0.3
			ci.draw_arc(ring_c, ring_r, 0, TAU, 40, dark, short * 0.12)
			ci.draw_arc(ring_c, ring_r, 0, TAU, 40, Color(0.7, 0.72, 0.75) * tint, short * 0.08)
			for k in 6:
				var a := k * TAU / 6.0 + 0.2
				ci.draw_circle(ring_c + Vector2.from_angle(a) * ring_r, short * 0.025, Color(0.36, 0.12, 0.1) * tint)
			var cyc := body.position + body.size * Vector2(0.5, 0.38)
			ci.draw_circle(cyc, short * 0.11, Color(0.6, 0.62, 0.65) * tint)
			ci.draw_arc(cyc, short * 0.11, 0, TAU, 20, dark, 1.5)
			ci.draw_circle(cyc, short * 0.04, Color(0.36, 0.12, 0.1) * tint)
			var tank := body.position + body.size * Vector2(0.5, 0.8)
			ci.draw_circle(tank, short * 0.15, dark)
			ci.draw_circle(tank, short * 0.12, Color(0.45, 0.04, 0.06) * tint)
			ci.draw_circle(tank + Vector2(-short * 0.04, -short * 0.04), short * 0.03, Color(0.7, 0.2, 0.2) * tint)
		&"feather_hydrolyzer":
			# A round pressure vessel with a bolted lid, a safety valve letting off a
			# wisp of steam, and a feather on the hatch.
			ci.draw_rect(body.grow(-short * 0.06), Color(0.82, 0.84, 0.86) * tint)
			ci.draw_circle(c, short * 0.36, dark)
			ci.draw_circle(c, short * 0.33, Color(0.68, 0.7, 0.73) * tint)
			ci.draw_arc(c, short * 0.27, 0, TAU, 32, Color(0.5, 0.52, 0.55) * tint, 2.0)
			for k in 12:
				ci.draw_circle(c + Vector2.from_angle(k * TAU / 12.0) * short * 0.3, short * 0.02, dark)
			ci.draw_circle(c, short * 0.13, Color(0.86, 0.88, 0.9) * tint)
			ci.draw_line(c + Vector2(-short * 0.08, short * 0.06), c + Vector2(short * 0.08, -short * 0.07), Color(0.96, 0.94, 0.88) * tint, short * 0.05)
			ci.draw_line(c + Vector2(-short * 0.08, short * 0.06), c + Vector2(short * 0.08, -short * 0.07), dark, 1.0)
			var valve := c + Vector2(short * 0.3, -short * 0.3)
			ci.draw_circle(valve, short * 0.05, Color(0.85, 0.2, 0.15) * tint)
			var wisp := PackedVector2Array()
			for i in 5:
				wisp.append(valve + Vector2(sin(i * 1.5) * short * 0.03, -short * 0.04 - i * short * 0.035))
			ci.draw_polyline(wisp, Color(1, 1, 1, 0.75) * tint, 1.4)
		&"cream_separator":
			# A disc-stack centrifuge from above: a steel bowl with its stack of
			# conical discs, milk in at the middle, cream and skim spouts at the rim.
			ci.draw_rect(body.grow(-short * 0.06), Color(0.86, 0.88, 0.9) * tint)
			ci.draw_circle(c, short * 0.36, dark)
			ci.draw_circle(c, short * 0.33, Color(0.74, 0.77, 0.8) * tint)
			for k in 3:
				ci.draw_arc(c, short * (0.28 - k * 0.07), 0, TAU, 32, Color(0.56, 0.6, 0.64) * tint, 1.6)
			for k in 8:
				var a := k * TAU / 8.0
				ci.draw_line(c + Vector2.from_angle(a) * short * 0.1, c + Vector2.from_angle(a + 0.35) * short * 0.28, Color(0.6, 0.64, 0.68) * tint, 1.2)
			ci.draw_circle(c, short * 0.08, Color(0.98, 0.98, 0.96) * tint)
			ci.draw_arc(c, short * 0.08, 0, TAU, 16, dark, 1.2)
			var cream_spout := c + Vector2(-short * 0.36, -short * 0.2)
			ci.draw_circle(cream_spout, short * 0.07, Color(0.99, 0.93, 0.72) * tint)
			ci.draw_arc(cream_spout, short * 0.07, 0, TAU, 12, dark, 1.2)
			var skim_spout := c + Vector2(short * 0.36, short * 0.2)
			ci.draw_circle(skim_spout, short * 0.07, Color(0.84, 0.9, 0.96) * tint)
			ci.draw_arc(skim_spout, short * 0.07, 0, TAU, 12, dark, 1.2)
		&"pasteurizer":
			# An HTST skid: a plate heat exchanger (a pack of thin plates in a
			# frame), the coiled holding tube where milk sits 15 seconds at 72 °C,
			# and a flow-diversion valve with its thermometer.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.84, 0.86, 0.88) * tint)
			var long_x := body.size.x >= body.size.y
			var frame := Rect2(body.position + body.size * Vector2(0.1, 0.1), body.size * (Vector2(0.48, 0.8) if long_x else Vector2(0.8, 0.48)))
			ci.draw_rect(frame, Color(0.4, 0.44, 0.5) * tint)
			var plates := 11
			for k in plates:
				var t := (k + 0.5) / plates
				var col := Color(0.82, 0.85, 0.88) * tint if k % 2 == 0 else Color(0.66, 0.7, 0.75) * tint
				if long_x:
					var x := frame.position.x + frame.size.x * t
					ci.draw_line(Vector2(x, frame.position.y + short * 0.05), Vector2(x, frame.end.y - short * 0.05), col, maxf(1.5, frame.size.x / plates * 0.7))
				else:
					var y := frame.position.y + frame.size.y * t
					ci.draw_line(Vector2(frame.position.x + short * 0.05, y), Vector2(frame.end.x - short * 0.05, y), col, maxf(1.5, frame.size.y / plates * 0.7))
			ci.draw_rect(frame, dark, false, 1.5)
			var coil_c := body.position + body.size * (Vector2(0.78, 0.36) if long_x else Vector2(0.36, 0.78))
			for k in 3:
				ci.draw_arc(coil_c, short * (0.18 - k * 0.045), 0, TAU, 28, Color(0.7, 0.72, 0.76) * tint, short * 0.035)
				ci.draw_arc(coil_c, short * (0.18 - k * 0.045), 0, TAU, 28, dark, 1.0)
			var valve := body.position + body.size * (Vector2(0.78, 0.78) if long_x else Vector2(0.78, 0.78))
			ci.draw_circle(valve, short * 0.08, dark)
			ci.draw_circle(valve, short * 0.06, Color(0.28, 0.62, 0.36) * tint)
			var therm := valve + Vector2(0, -short * 0.16)
			ci.draw_circle(therm, short * 0.055, dark)
			ci.draw_circle(therm, short * 0.042, Color.WHITE * tint)
			ci.draw_line(therm, therm + Vector2(short * 0.025, -short * 0.02), Color(0.8, 0.1, 0.1) * tint, 1.2)
		&"cheese_vat":
			# An open double-O cheese vat: two round wells of curd and whey with
			# stirring knives, and a draining table of fresh cheese wheels.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.82, 0.8, 0.74) * tint)
			var well_r := short * 0.2
			var wells := [body.position + body.size * Vector2(0.3, 0.36), body.position + body.size * Vector2(0.7, 0.36)]
			_box.bg_color = Color(0.7, 0.72, 0.75) * tint
			_box.border_color = dark
			var shell := Rect2(wells[0] - Vector2(well_r + short * 0.04, well_r + short * 0.04), Vector2(wells[1].x - wells[0].x + (well_r + short * 0.04) * 2.0, (well_r + short * 0.04) * 2.0))
			ci.draw_style_box(_box, shell)
			for k in 2:
				var wc: Vector2 = wells[k]
				ci.draw_circle(wc, well_r, Color(0.88, 0.88, 0.66) * tint)
				for j in 5:
					var curd := wc + Vector2.from_angle(j * 1.3 + k) * well_r * (0.3 + 0.1 * (j % 3))
					ci.draw_rect(Rect2(curd - Vector2.ONE * short * 0.025, Vector2.ONE * short * 0.05), Color(0.98, 0.95, 0.82) * tint)
				var arm := Vector2.from_angle(0.7 + k * 1.6) * well_r * 0.9
				ci.draw_line(wc - arm, wc + arm, Color(0.38, 0.4, 0.44) * tint, 2.5)
				ci.draw_circle(wc, short * 0.03, Color(0.3, 0.3, 0.32) * tint)
			var table := Rect2(body.position + body.size * Vector2(0.12, 0.7), body.size * Vector2(0.76, 0.18))
			ci.draw_rect(table, Color(0.6, 0.62, 0.65) * tint)
			ci.draw_rect(table, dark, false, 1.2)
			for k in 4:
				var wheel := table.position + table.size * Vector2(0.14 + k * 0.24, 0.5)
				ci.draw_circle(wheel, short * 0.06, Color(0.78, 0.6, 0.22) * tint)
				ci.draw_circle(wheel, short * 0.045, Color(0.96, 0.78, 0.3) * tint)
		&"butter_churn":
			# A big stainless churn drum on its frame, its paddles inside, with a
			# small sight glass and a tray of butter blocks.
			ci.draw_rect(body.grow(-short * 0.06), Color(0.66, 0.54, 0.4) * tint)
			ci.draw_circle(c + Vector2(0, -short * 0.06), short * 0.32, dark)
			ci.draw_circle(c + Vector2(0, -short * 0.06), short * 0.29, Color(0.8, 0.82, 0.85) * tint)
			for k in 3:
				var a := k * TAU / 3.0 + 0.3
				ci.draw_line(c + Vector2(0, -short * 0.06), c + Vector2(0, -short * 0.06) + Vector2.from_angle(a) * short * 0.25, Color(0.55, 0.58, 0.62) * tint, 2.5)
			ci.draw_circle(c + Vector2(0, -short * 0.06), short * 0.05, Color(0.4, 0.42, 0.45) * tint)
			var glass := c + Vector2(short * 0.18, -short * 0.2)
			ci.draw_circle(glass, short * 0.05, dark)
			ci.draw_circle(glass, short * 0.035, Color(0.99, 0.93, 0.7) * tint)
			for k in 3:
				var pat := Rect2(body.position + body.size * Vector2(0.18 + k * 0.23, 0.78), body.size * Vector2(0.18, 0.1))
				ci.draw_rect(pat, Color(0.99, 0.88, 0.45) * tint)
				ci.draw_rect(pat, dark, false, 1.0)
		&"ultrafilter":
			# An ultrafiltration skid: a rack of long membrane housings side by
			# side, joined by a feed manifold at one end and a permeate header at
			# the other, with a pressure gauge and a sight glass of pale permeate.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.8, 0.84, 0.86) * tint)
			var along_x := body.size.x >= body.size.y
			var tubes := 4
			var rack := body.grow(-short * 0.16)
			for k in tubes:
				var t := (k + 0.5) / tubes
				var a: Vector2
				var b: Vector2
				if along_x:
					a = Vector2(rack.position.x, rack.position.y + rack.size.y * t)
					b = Vector2(rack.end.x, a.y)
				else:
					a = Vector2(rack.position.x + rack.size.x * t, rack.position.y)
					b = Vector2(a.x, rack.end.y)
				var thick := (rack.size.y if along_x else rack.size.x) / tubes * 0.7
				ci.draw_line(a, b, dark, thick + 2.0)
				ci.draw_line(a, b, Color(0.9, 0.92, 0.94) * tint, thick)
				ci.draw_line(a.lerp(b, 0.04), b.lerp(a, 0.04), Color(1, 1, 1, 0.5) * tint, maxf(1.0, thick * 0.2))
			var m0 := Rect2(rack.position - Vector2.ONE * short * 0.05, Vector2(short * 0.1, rack.size.y + short * 0.1)) if along_x \
				else Rect2(rack.position - Vector2.ONE * short * 0.05, Vector2(rack.size.x + short * 0.1, short * 0.1))
			var m1 := Rect2(Vector2(rack.end.x - short * 0.05, rack.position.y - short * 0.05), m0.size) if along_x \
				else Rect2(Vector2(rack.position.x - short * 0.05, rack.end.y - short * 0.05), m0.size)
			ci.draw_rect(m0, Color(0.5, 0.54, 0.6) * tint)
			ci.draw_rect(m0, dark, false, 1.2)
			ci.draw_rect(m1, Color(0.5, 0.54, 0.6) * tint)
			ci.draw_rect(m1, dark, false, 1.2)
			var gauge := m0.get_center()
			ci.draw_circle(gauge, short * 0.07, dark)
			ci.draw_circle(gauge, short * 0.055, Color.WHITE * tint)
			ci.draw_line(gauge, gauge + Vector2(short * 0.035, -short * 0.025), Color(0.8, 0.1, 0.1) * tint, 1.2)
			var glass := m1.get_center()
			ci.draw_circle(glass, short * 0.065, dark)
			ci.draw_circle(glass, short * 0.05, Color(0.88, 0.92, 0.8) * tint)
		&"spray_dryer":
			# A spray dryer from above: the tall drying chamber with its cone and
			# the atomizer wheel at the top, a cyclone that catches fine powder,
			# and a row of filled powder bags.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.86, 0.86, 0.84) * tint)
			var ch := body.position + body.size * Vector2(0.42, 0.42)
			var ch_r := short * 0.3
			ci.draw_circle(ch, ch_r + 2.0, dark)
			ci.draw_circle(ch, ch_r, Color(0.92, 0.93, 0.94) * tint)
			for k in 3:
				ci.draw_arc(ch, ch_r * (0.8 - k * 0.22), 0, TAU, 36, Color(0.74, 0.76, 0.78) * tint, 1.4)
			for k in 8:
				var a := k * TAU / 8.0
				ci.draw_line(ch + Vector2.from_angle(a) * ch_r * 0.2, ch + Vector2.from_angle(a) * ch_r * 0.95, Color(0.8, 0.82, 0.84) * tint, 1.0)
			ci.draw_circle(ch, short * 0.07, Color(0.45, 0.48, 0.52) * tint)
			for k in 6:
				var a := k * TAU / 6.0
				ci.draw_line(ch, ch + Vector2.from_angle(a) * short * 0.065, Color(0.82, 0.84, 0.86) * tint, 1.2)
			var cyc := body.position + body.size * Vector2(0.84, 0.2)
			ci.draw_line(ch + Vector2(ch_r * 0.7, -ch_r * 0.5), cyc, dark, short * 0.06)
			ci.draw_line(ch + Vector2(ch_r * 0.7, -ch_r * 0.5), cyc, Color(0.7, 0.72, 0.75) * tint, short * 0.04)
			ci.draw_circle(cyc, short * 0.09, dark)
			ci.draw_circle(cyc, short * 0.075, Color(0.78, 0.8, 0.82) * tint)
			ci.draw_arc(cyc, short * 0.045, 0.0, TAU * 0.8, 16, dark, 1.2)
			for k in 3:
				var bag := Rect2(body.position + body.size * Vector2(0.14 + k * 0.24, 0.82), body.size * Vector2(0.18, 0.11))
				ci.draw_rect(bag, Color(0.96, 0.94, 0.86) * tint)
				ci.draw_rect(bag, dark, false, 1.0)
				ci.draw_line(bag.position + Vector2(bag.size.x * 0.2, bag.size.y * 0.5), bag.position + Vector2(bag.size.x * 0.8, bag.size.y * 0.5), Color(0.3, 0.5, 0.75) * tint, 1.2)
		&"washer_candler":
			# An egg washer-candler: rows of eggs riding on rollers through a
			# spray hood with brushes, then over a bright candling light.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.82, 0.86, 0.88) * tint)
			var hood := Rect2(body.position + body.size * Vector2(0.1, 0.1), body.size * Vector2(0.8, 0.38))
			ci.draw_rect(hood, Color(0.62, 0.7, 0.76) * tint)
			ci.draw_rect(hood, dark, false, 1.2)
			for k in 4:
				var bx := hood.position.x + hood.size.x * (k + 0.5) / 4.0
				ci.draw_circle(Vector2(bx, hood.get_center().y), short * 0.06, Color(0.3, 0.45, 0.7) * tint)
				for j in 6:
					var a := j * TAU / 6.0
					ci.draw_line(Vector2(bx, hood.get_center().y), Vector2(bx, hood.get_center().y) + Vector2.from_angle(a) * short * 0.08, Color(0.25, 0.35, 0.55) * tint, 1.0)
			var lamp := Rect2(body.position + body.size * Vector2(0.1, 0.56), body.size * Vector2(0.8, 0.32))
			ci.draw_rect(lamp, Color(1.0, 0.92, 0.55) * tint)
			ci.draw_rect(lamp, dark, false, 1.2)
			for row in 2:
				for col in 5:
					var e := lamp.position + Vector2(lamp.size.x * (col + 0.5) / 5.0, lamp.size.y * (row + 0.5) / 2.0)
					var cracked := row == 1 and col == 3
					ci.draw_circle(e, short * 0.05, dark)
					ci.draw_circle(e, short * 0.04, (Color(0.9, 0.6, 0.3) if cracked else Color(1.0, 0.85, 0.5)) * tint)
		&"egg_breaker":
			# An egg breaker from above: a carousel of cracking cups around a hub,
			# a yolk-yellow collecting trough and a chute of white shells.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.84, 0.84, 0.82) * tint)
			var hub := body.position + body.size * Vector2(0.4, 0.45)
			var ring := short * 0.3
			ci.draw_circle(hub, ring + 2.0, dark)
			ci.draw_circle(hub, ring, Color(0.7, 0.72, 0.74) * tint)
			for k in 8:
				var cup := hub + Vector2.from_angle(k * TAU / 8.0) * ring * 0.75
				ci.draw_circle(cup, short * 0.05, dark)
				ci.draw_circle(cup, short * 0.038, (Color(0.98, 0.78, 0.25) if k % 3 == 0 else Color(0.96, 0.95, 0.9)) * tint)
			ci.draw_circle(hub, short * 0.08, Color(0.45, 0.48, 0.52) * tint)
			var trough := Rect2(body.position + body.size * Vector2(0.78, 0.18), body.size * Vector2(0.14, 0.64))
			ci.draw_rect(trough, Color(0.98, 0.8, 0.3) * tint)
			ci.draw_rect(trough, dark, false, 1.2)
			for k in 5:
				var bit := body.position + body.size * Vector2(0.18 + k * 0.11, 0.88)
				ci.draw_circle(bit, short * 0.03, Color(0.97, 0.96, 0.92) * tint)
		&"egg_pasteurizer":
			# An egg pasteurizer: a compact plate pack, a long gentle holding tube
			# (egg sets if it gets too hot) and a yellow balance tank.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.86, 0.84, 0.78) * tint)
			var long_x := body.size.x >= body.size.y
			var tank_c := body.position + body.size * (Vector2(0.2, 0.3) if long_x else Vector2(0.3, 0.2))
			ci.draw_circle(tank_c, short * 0.16, dark)
			ci.draw_circle(tank_c, short * 0.14, Color(0.98, 0.82, 0.34) * tint)
			ci.draw_circle(tank_c + Vector2(-short * 0.04, -short * 0.04), short * 0.04, Color(1, 1, 1, 0.5) * tint)
			var pack := Rect2(body.position + body.size * (Vector2(0.08, 0.6) if long_x else Vector2(0.6, 0.08)), body.size * (Vector2(0.3, 0.3) if long_x else Vector2(0.3, 0.3)))
			ci.draw_rect(pack, Color(0.4, 0.44, 0.5) * tint)
			for k in 7:
				var t := (k + 0.5) / 7.0
				var x := pack.position.x + pack.size.x * t
				ci.draw_line(Vector2(x, pack.position.y + 2.0), Vector2(x, pack.end.y - 2.0), Color(0.8, 0.83, 0.86) * tint, maxf(1.0, pack.size.x / 7.0 * 0.6))
			ci.draw_rect(pack, dark, false, 1.2)
			var tube := PackedVector2Array()
			var lanes := 4
			var zone := Rect2(body.position + body.size * (Vector2(0.45, 0.12) if long_x else Vector2(0.12, 0.45)), body.size * (Vector2(0.47, 0.76) if long_x else Vector2(0.76, 0.47)))
			for k in lanes:
				var t := (k + 0.5) / lanes
				if long_x:
					var x := zone.position.x + zone.size.x * t
					tube.append(Vector2(x, zone.position.y if k % 2 == 0 else zone.end.y))
					tube.append(Vector2(x, zone.end.y if k % 2 == 0 else zone.position.y))
				else:
					var y := zone.position.y + zone.size.y * t
					tube.append(Vector2(zone.position.x if k % 2 == 0 else zone.end.x, y))
					tube.append(Vector2(zone.end.x if k % 2 == 0 else zone.position.x, y))
			ci.draw_polyline(tube, dark, short * 0.07)
			ci.draw_polyline(tube, Color(0.82, 0.84, 0.86) * tint, short * 0.045)
		&"hammermill":
			# A hammermill from above: a round grinding chamber with swinging
			# hammers on a rotor, the perforated screen round it, and a grain
			# hopper on one corner.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.5, 0.56, 0.62) * tint)
			var mc := body.position + body.size * Vector2(0.45, 0.55)
			var mr := short * 0.32
			ci.draw_circle(mc, mr + 2.0, dark)
			ci.draw_circle(mc, mr, Color(0.72, 0.76, 0.8) * tint)
			ci.draw_arc(mc, mr * 0.86, PI * 0.1, PI * 0.9, 16, dark, 1.0)
			for k in 10:
				var a := PI * (0.12 + k * 0.08)
				ci.draw_circle(mc + Vector2.from_angle(a) * mr * 0.86, 1.0, dark)
			for k in 4:
				var a := k * TAU / 4.0 + 0.4
				var tip := mc + Vector2.from_angle(a) * mr * 0.72
				ci.draw_line(mc, tip, Color(0.3, 0.32, 0.36) * tint, short * 0.06)
				ci.draw_circle(tip, short * 0.045, Color(0.86, 0.6, 0.2) * tint)
			ci.draw_circle(mc, short * 0.07, Color(0.3, 0.32, 0.36) * tint)
			var hop := PackedVector2Array([
				body.position + body.size * Vector2(0.62, 0.08), body.position + body.size * Vector2(0.92, 0.08),
				body.position + body.size * Vector2(0.84, 0.32), body.position + body.size * Vector2(0.7, 0.32)])
			ci.draw_colored_polygon(hop, Color(0.9, 0.78, 0.3) * tint)
			ci.draw_polyline(hop + PackedVector2Array([hop[0]]), dark, 1.2)
		&"batch_mixer":
			# A batch mixer: a long trough with a ribbon screw inside (seen from
			# above as diagonal ribbon strokes), fed by a row of weigh hoppers.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.62, 0.66, 0.56) * tint)
			var long_x := body.size.x >= body.size.y
			var trough := Rect2(body.position + body.size * (Vector2(0.06, 0.48) if long_x else Vector2(0.48, 0.06)), body.size * (Vector2(0.88, 0.4) if long_x else Vector2(0.4, 0.88)))
			ci.draw_rect(trough, Color(0.78, 0.8, 0.76) * tint)
			ci.draw_rect(trough, dark, false, 1.4)
			var shaft_a := trough.position + (Vector2(0, trough.size.y * 0.5) if long_x else Vector2(trough.size.x * 0.5, 0))
			var shaft_b := shaft_a + (Vector2(trough.size.x, 0) if long_x else Vector2(0, trough.size.y))
			ci.draw_line(shaft_a, shaft_b, Color(0.35, 0.38, 0.4) * tint, 2.0)
			for k in 7:
				var t := (k + 0.5) / 7.0
				if long_x:
					var x := trough.position.x + trough.size.x * t
					ci.draw_line(Vector2(x - trough.size.y * 0.25, trough.position.y + 2.0), Vector2(x + trough.size.y * 0.25, trough.end.y - 2.0), Color(0.45, 0.5, 0.55) * tint, 1.6)
				else:
					var y := trough.position.y + trough.size.y * t
					ci.draw_line(Vector2(trough.position.x + 2.0, y - trough.size.x * 0.25), Vector2(trough.end.x - 2.0, y + trough.size.x * 0.25), Color(0.45, 0.5, 0.55) * tint, 1.6)
			var fills := [Color(0.92, 0.8, 0.4), Color(0.82, 0.68, 0.42), Color(0.9, 0.86, 0.7)]
			for k in 3:
				var hc := body.position + body.size * (Vector2(0.2 + k * 0.3, 0.24) if long_x else Vector2(0.24, 0.2 + k * 0.3))
				ci.draw_circle(hc, short * 0.15, dark)
				ci.draw_circle(hc, short * 0.13, fills[k] * tint)
				ci.draw_circle(hc, short * 0.04, Color(0.35, 0.38, 0.4) * tint)
		&"pellet_mill":
			# A pellet mill: a long steam conditioner barrel with paddles feeding a
			# round ring die full of holes, two press rollers inside it, and a
			# steam line onto the conditioner.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.58, 0.52, 0.44) * tint)
			var long_x := body.size.x >= body.size.y
			var barrel := Rect2(body.position + body.size * (Vector2(0.06, 0.2) if long_x else Vector2(0.2, 0.06)), body.size * (Vector2(0.48, 0.3) if long_x else Vector2(0.3, 0.48)))
			ci.draw_rect(barrel, Color(0.76, 0.78, 0.8) * tint)
			ci.draw_rect(barrel, dark, false, 1.2)
			for k in 5:
				var t := (k + 0.5) / 5.0
				var p := barrel.position + (Vector2(barrel.size.x * t, barrel.size.y * 0.5) if long_x else Vector2(barrel.size.x * 0.5, barrel.size.y * t))
				ci.draw_line(p - Vector2(short * 0.05, short * 0.05), p + Vector2(short * 0.05, short * 0.05), Color(0.45, 0.48, 0.52) * tint, 1.4)
			var steam := barrel.position + (Vector2(barrel.size.x * 0.3, 0) if long_x else Vector2(0, barrel.size.y * 0.3))
			ci.draw_circle(steam, short * 0.05, dark)
			ci.draw_circle(steam, short * 0.035, Color(0.9, 0.92, 0.96) * tint)
			var die := body.position + body.size * (Vector2(0.74, 0.5) if long_x else Vector2(0.5, 0.74))
			var dr := short * 0.36
			ci.draw_circle(die, dr + 2.0, dark)
			ci.draw_circle(die, dr, Color(0.5, 0.5, 0.52) * tint)
			ci.draw_circle(die, dr * 0.72, Color(0.62, 0.62, 0.64) * tint)
			for k in 18:
				ci.draw_circle(die + Vector2.from_angle(k * TAU / 18.0) * dr * 0.86, 1.1, Color(0.2, 0.16, 0.1) * tint)
			for k in 2:
				var rc := die + Vector2.from_angle(PI * 0.25 + k * PI) * dr * 0.36
				ci.draw_circle(rc, dr * 0.3, dark)
				ci.draw_circle(rc, dr * 0.26, Color(0.78, 0.8, 0.82) * tint)
			ci.draw_circle(die, short * 0.05, Color(0.3, 0.32, 0.36) * tint)
		&"pellet_cooler":
			# A counterflow pellet cooler: a square bin with air louvres down two
			# sides, cooling pellets inside and the exhaust fan on top.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.6, 0.68, 0.74) * tint)
			var bin := body.grow(-short * 0.16)
			ci.draw_rect(bin, Color(0.48, 0.42, 0.3) * tint)
			ci.draw_rect(bin, dark, false, 1.4)
			for row in 5:
				for col in 6:
					var jitter := Vector2(fposmod((row * 7 + col * 3) * 0.37, 0.5) - 0.25, fposmod((row * 5 + col * 11) * 0.29, 0.5) - 0.25)
					var uv := (Vector2(col, row) + Vector2(0.5, 0.5) + jitter) / Vector2(6.0, 5.0)
					ci.draw_circle(bin.position + bin.size * uv, 1.4, Color(0.7, 0.58, 0.34) * tint)
			for k in 4:
				var y := bin.position.y + bin.size.y * (k + 0.5) / 4.0
				ci.draw_line(Vector2(body.position.x + short * 0.06, y - 2.0), Vector2(bin.position.x - 1.0, y + 2.0), dark, 1.4)
				ci.draw_line(Vector2(bin.end.x + 1.0, y - 2.0), Vector2(body.end.x - short * 0.06, y + 2.0), dark, 1.4)
			var fan := bin.get_center()
			ci.draw_circle(fan, short * 0.16, dark)
			ci.draw_circle(fan, short * 0.14, Color(0.78, 0.84, 0.88) * tint)
			for k in 4:
				var a := k * TAU / 4.0 + 0.3
				ci.draw_line(fan, fan + Vector2.from_angle(a) * short * 0.12, Color(0.4, 0.46, 0.52) * tint, short * 0.05)
			ci.draw_circle(fan, short * 0.03, dark)
		&"pellet_screener":
			# A pellet screener: a sloping sieve deck (a mesh) with whole pellets
			# riding over it and fine dust falling into a pan below one end.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.66, 0.62, 0.5) * tint)
			var deck := body.grow(-short * 0.12)
			deck.size.y *= 0.72
			ci.draw_rect(deck, Color(0.84, 0.84, 0.8) * tint)
			for k in 7:
				var x := deck.position.x + deck.size.x * (k + 0.5) / 7.0
				ci.draw_line(Vector2(x, deck.position.y), Vector2(x, deck.end.y), Color(0.6, 0.62, 0.62) * tint, 1.0)
			for k in 5:
				var y := deck.position.y + deck.size.y * (k + 0.5) / 5.0
				ci.draw_line(Vector2(deck.position.x, y), Vector2(deck.end.x, y), Color(0.6, 0.62, 0.62) * tint, 1.0)
			ci.draw_rect(deck, dark, false, 1.4)
			for k in 9:
				var p := deck.position + deck.size * Vector2(0.1 + fposmod(k * 0.37, 0.8), 0.15 + fposmod(k * 0.53, 0.7))
				ci.draw_rect(Rect2(p - Vector2(2.5, 1.2), Vector2(5.0, 2.4)), Color(0.56, 0.44, 0.24) * tint)
			var pan := Rect2(Vector2(deck.position.x, deck.end.y + short * 0.04), Vector2(deck.size.x, short * 0.14))
			ci.draw_rect(pan, Color(0.5, 0.48, 0.42) * tint)
			ci.draw_rect(pan, dark, false, 1.0)
			for k in 12:
				ci.draw_circle(pan.position + pan.size * Vector2(0.05 + k * 0.08, 0.5), 0.9, Color(0.82, 0.72, 0.48) * tint)
		&"tempering_bin":
			# A tempering bin from above: a round steel bin of damp wheat with a
			# water spray ring round its rim and a dampening screw across the top.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.56, 0.62, 0.7) * tint)
			var tc := body.get_center()
			var bin_r := short * 0.4
			ci.draw_circle(tc, bin_r + 2.0, dark)
			ci.draw_circle(tc, bin_r, Color(0.74, 0.78, 0.82) * tint)
			ci.draw_circle(tc, bin_r * 0.78, Color(0.8, 0.64, 0.32) * tint)
			for k in 14:
				var jit := Vector2(fposmod(k * 0.61, 1.0) - 0.5, fposmod(k * 0.37, 1.0) - 0.5)
				ci.draw_circle(tc + jit * bin_r * 1.2, 1.3, Color(0.62, 0.48, 0.22) * tint)
			ci.draw_arc(tc, bin_r * 0.9, 0.0, TAU, 28, Color(0.35, 0.6, 0.9) * tint, 1.6)
			for k in 8:
				ci.draw_circle(tc + Vector2.from_angle(k * TAU / 8.0) * bin_r * 0.9, 1.6, Color(0.6, 0.82, 1.0) * tint)
			var long_x := body.size.x >= body.size.y
			var screw_a := tc - (Vector2(bin_r, 0) if long_x else Vector2(0, bin_r))
			var screw_b := tc + (Vector2(bin_r, 0) if long_x else Vector2(0, bin_r))
			ci.draw_line(screw_a, screw_b, Color(0.35, 0.38, 0.42) * tint, short * 0.07)
			ci.draw_circle(tc, short * 0.06, Color(0.3, 0.32, 0.36) * tint)
		&"break_rolls", &"reduction_rolls":
			# A roll stand from above: two pairs of rolls side by side under a
			# feed hopper. Break rolls are fluted (ridged); reduction rolls are
			# smooth and polished.
			ci.draw_rect(body.grow(-short * 0.05), base)
			var fluted := def.look == &"break_rolls"
			var steel := Color(0.78, 0.8, 0.82) * tint
			for pair in 2:
				for k in 2:
					var roll := Rect2(body.position + body.size * Vector2(0.1 + pair * 0.44, 0.2 + k * 0.32), body.size * Vector2(0.36, 0.26))
					ci.draw_rect(roll, steel)
					if fluted:
						for j in 7:
							var x := roll.position.x + roll.size.x * (j + 0.5) / 7.0
							ci.draw_line(Vector2(x - 2.0, roll.position.y + 1.0), Vector2(x + 2.0, roll.end.y - 1.0), Color(0.45, 0.47, 0.5) * tint, 1.2)
					else:
						ci.draw_line(roll.position + Vector2(2.0, roll.size.y * 0.3), Vector2(roll.end.x - 2.0, roll.position.y + roll.size.y * 0.3), Color(1, 1, 1, 0.7) * tint, 1.5)
					ci.draw_rect(roll, dark, false, 1.3)
			var feed := Rect2(body.position + body.size * Vector2(0.1, 0.06), body.size * Vector2(0.8, 0.1))
			ci.draw_rect(feed, Color(0.9, 0.8, 0.5) * tint if fluted else Color(0.95, 0.92, 0.82) * tint)
			ci.draw_rect(feed, dark, false, 1.0)
			ci.draw_rect(Rect2(body.position + body.size * Vector2(0.1, 0.84), body.size * Vector2(0.8, 0.08)), dark)
		&"plansifter":
			# A plansifter from above: a square box of stacked sieves hung on
			# rods, swinging in circles (the arcs), with sieve frames showing as
			# nested squares and flour dust at the outlets.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.78, 0.72, 0.6) * tint)
			var box := body.grow(-short * 0.14)
			ci.draw_rect(box, Color(0.9, 0.86, 0.76) * tint)
			for k in 3:
				var frame := box.grow(-short * (0.04 + k * 0.08))
				ci.draw_rect(frame, Color(0.6, 0.52, 0.4) * tint, false, 1.2)
			var mesh := box.grow(-short * 0.28)
			for k in 5:
				var x := mesh.position.x + mesh.size.x * (k + 0.5) / 5.0
				var y := mesh.position.y + mesh.size.y * (k + 0.5) / 5.0
				ci.draw_line(Vector2(x, mesh.position.y), Vector2(x, mesh.end.y), Color(0.7, 0.68, 0.64) * tint, 0.8)
				ci.draw_line(Vector2(mesh.position.x, y), Vector2(mesh.end.x, y), Color(0.7, 0.68, 0.64) * tint, 0.8)
			ci.draw_rect(box, dark, false, 1.4)
			for k in 4:
				var corner := box.position + box.size * Vector2(0.0 if k % 2 == 0 else 1.0, 0.0 if k < 2 else 1.0)
				ci.draw_circle(corner, short * 0.05, Color(0.35, 0.32, 0.28) * tint)
			ci.draw_arc(box.get_center(), short * 0.1, 0.3, 4.6, 12, Color(0.45, 0.4, 0.34) * tint, 1.4)
		&"slurry_tank":
			# A slurry tank from above: an open round tank of creamy corn mash
			# with a mixer bridge across it, and a meal hopper beside it.
			ci.draw_rect(body.grow(-short * 0.05), base)
			var long_x := body.size.x >= body.size.y
			var tank_c := body.get_center() + (Vector2(body.size.x * 0.12, 0) if long_x else Vector2(0, body.size.y * 0.12))
			var tank_r := short * 0.4
			ci.draw_circle(tank_c, tank_r + 2.0, dark)
			ci.draw_circle(tank_c, tank_r, Color(0.86, 0.76, 0.46) * tint)
			for k in 3:
				ci.draw_arc(tank_c, tank_r * (0.3 + k * 0.2), TAU * k / 3.0, TAU * k / 3.0 + PI * 0.9, 14, Color(0.7, 0.6, 0.34) * tint, 1.3)
			var bridge := Vector2(0, tank_r) if long_x else Vector2(tank_r, 0)
			ci.draw_line(tank_c - bridge, tank_c + bridge, Color(0.4, 0.42, 0.44) * tint, short * 0.08)
			ci.draw_circle(tank_c, short * 0.08, Color(0.3, 0.32, 0.34) * tint)
			var hop_c := body.get_center() - (Vector2(body.size.x * 0.32, 0) if long_x else Vector2(0, body.size.y * 0.32))
			var hop := Rect2(hop_c - Vector2.ONE * short * 0.16, Vector2.ONE * short * 0.32)
			ci.draw_rect(hop, Color(0.92, 0.84, 0.56) * tint)
			ci.draw_rect(hop, dark, false, 1.2)
			ci.draw_line(hop.position, hop.end, dark, 1.0)
			ci.draw_line(Vector2(hop.end.x, hop.position.y), Vector2(hop.position.x, hop.end.y), dark, 1.0)
		&"decanter":
			# A decanter centrifuge from above: a long tapered bowl on a skid
			# with a motor at one end and the cake chute at the narrow end.
			ci.draw_rect(body.grow(-short * 0.05), base)
			var along_x := body.size.x >= body.size.y
			var ax := Vector2(1, 0) if along_x else Vector2(0, 1)
			var across := Vector2(0, 1) if along_x else Vector2(1, 0)
			var length := (body.size.x if along_x else body.size.y) * 0.6
			var start := body.get_center() - ax * (length * 0.5 - short * 0.1)
			var wide := short * 0.32
			var narrow := short * 0.16
			var bowl := PackedVector2Array([start + across * wide, start + ax * length * 0.7 + across * wide,
					start + ax * length + across * narrow, start + ax * length - across * narrow,
					start + ax * length * 0.7 - across * wide, start - across * wide])
			ci.draw_colored_polygon(bowl, light)
			bowl.append(bowl[0])
			ci.draw_polyline(bowl, dark, 1.5)
			for k in 5:
				var p := start + ax * length * (0.12 + k * 0.13)
				ci.draw_line(p + across * wide * 0.8, p - across * wide * 0.8, Color(0.5, 0.52, 0.56) * tint, 1.0)
			var motor := start - ax * short * 0.2
			ci.draw_rect(Rect2(motor - Vector2.ONE * short * 0.12, Vector2.ONE * short * 0.24), Color(0.3, 0.42, 0.6) * tint)
			ci.draw_circle(start + ax * length + ax * short * 0.05, short * 0.07, Color(0.58, 0.42, 0.22) * tint)
		&"degerminator":
			# A degerminator from above: a long screened drum with a cone-shaped
			# rotor inside (the ridges), a motor at one end and a tail gate at the
			# other, where the big endosperm pieces come out.
			ci.draw_rect(body.grow(-short * 0.05), base)
			# The drum runs back to front, so the tail gate is on the front edge.
			var dg_ax := Vector2(Facing.to_vector(facing))
			var dg_across := Vector2(absf(dg_ax.y), absf(dg_ax.x))
			var dg_len := absf(body.size.dot(dg_ax)) * 0.66
			var dg_start := body.get_center() - dg_ax * dg_len * 0.5
			var drum_half := short * 0.3
			var drum := PackedVector2Array([dg_start + dg_across * drum_half, dg_start + dg_ax * dg_len + dg_across * drum_half,
					dg_start + dg_ax * dg_len - dg_across * drum_half, dg_start - dg_across * drum_half])
			ci.draw_colored_polygon(drum, Color(0.74, 0.78, 0.82) * tint)
			# Screen perforations.
			for k in 9:
				for j in 3:
					var p := dg_start + dg_ax * dg_len * (0.08 + k * 0.105) + dg_across * drum_half * (j - 1) * 0.62
					ci.draw_circle(p, 0.9, Color(0.48, 0.5, 0.54) * tint)
			# The cone rotor: ridges that widen toward the tail end.
			for k in 6:
				var p := dg_start + dg_ax * dg_len * (0.12 + k * 0.15)
				var half := drum_half * (0.35 + k * 0.1)
				ci.draw_line(p + dg_across * half, p - dg_across * half + dg_ax * short * 0.06, Color(0.36, 0.38, 0.42) * tint, 1.6)
			drum.append(drum[0])
			ci.draw_polyline(drum, dark, 1.5)
			var dg_motor := dg_start - dg_ax * short * 0.14
			ci.draw_rect(Rect2(dg_motor - Vector2.ONE * short * 0.12, Vector2.ONE * short * 0.24), Color(0.3, 0.42, 0.6) * tint)
			var gate := dg_start + dg_ax * (dg_len + short * 0.08)
			ci.draw_circle(gate, short * 0.1, Color(0.98, 0.86, 0.42) * tint)
			ci.draw_arc(gate, short * 0.1, 0.0, TAU, 14, dark, 1.2)
		&"gravity_table":
			# A gravity table from above: a tilted, shaking deck with diagonal
			# riffles. Heavy golden germ walks to one corner; light brown bran and
			# fines slide off the other side.
			ci.draw_rect(body.grow(-short * 0.05), Color(0.6, 0.66, 0.58) * tint)
			var deck := body.grow(-short * 0.13)
			var tilt := PackedVector2Array([deck.position + Vector2(deck.size.x * 0.08, 0.0), Vector2(deck.end.x, deck.position.y),
					deck.end - Vector2(deck.size.x * 0.08, 0.0), Vector2(deck.position.x, deck.end.y)])
			ci.draw_colored_polygon(tilt, Color(0.86, 0.84, 0.76) * tint)
			for k in 7:
				var t := (k + 0.5) / 7.0
				var a := deck.position + Vector2(deck.size.x * t, 0.0)
				ci.draw_line(a, a + Vector2(-deck.size.x * 0.2, deck.size.y * 0.55), Color(0.62, 0.6, 0.54) * tint, 1.0)
			for k in 8:
				var jit := Vector2(fposmod(k * 0.61, 1.0), fposmod(k * 0.37, 1.0))
				ci.draw_circle(deck.position + deck.size * Vector2(0.62 + jit.x * 0.3, 0.55 + jit.y * 0.35), 1.6, Color(0.95, 0.74, 0.24) * tint)
				ci.draw_circle(deck.position + deck.size * Vector2(0.08 + jit.x * 0.3, 0.08 + jit.y * 0.3), 1.2, Color(0.6, 0.44, 0.24) * tint)
			tilt.append(tilt[0])
			ci.draw_polyline(tilt, dark, 1.4)
			var drive := Vector2(deck.end.x, deck.get_center().y)
			ci.draw_circle(drive, short * 0.07, Color(0.3, 0.32, 0.36) * tint)
			ci.draw_arc(drive, short * 0.11, -1.2, 1.2, 8, Color(0.3, 0.32, 0.36) * tint, 1.2)
		&"steam_peeler":
			# A steam peeler from above: a fat round pressure vessel on a tilting
			# frame, a quick-release lid with clamp lugs and a pressure gauge, and a
			# puff of steam venting at the back where the peel blows off.
			ci.draw_rect(body.grow(-short * 0.05), base)
			var sp_side := Vector2(-fwd.y, fwd.x)
			ci.draw_line(c - sp_side * short * 0.42, c + sp_side * short * 0.42, Color(0.3, 0.32, 0.36) * tint, 3.0)
			ci.draw_circle(c, short * 0.34, dark)
			ci.draw_circle(c, short * 0.32, Color(0.74, 0.76, 0.8) * tint)
			ci.draw_circle(c, short * 0.22, Color(0.62, 0.64, 0.68) * tint)
			ci.draw_arc(c, short * 0.22, 0.0, TAU, 20, dark, 1.2)
			for k in 6:
				var lug := c + Vector2.from_angle(k * TAU / 6.0 + 0.26) * short * 0.27
				ci.draw_circle(lug, short * 0.035, Color(0.36, 0.38, 0.42) * tint)
			var gauge := c + fwd * short * 0.1 + sp_side * short * 0.08
			ci.draw_circle(gauge, short * 0.06, Color(0.96, 0.96, 0.92) * tint)
			ci.draw_line(gauge, gauge + Vector2.from_angle(-0.8) * short * 0.05, Color(0.8, 0.2, 0.16) * tint, 1.2)
			var vent := c - fwd * short * 0.38
			for k in 3:
				ci.draw_circle(vent - fwd * k * short * 0.05 + sp_side * (k - 1) * short * 0.06, short * (0.06 + k * 0.015), Color(0.95, 0.96, 0.98, 0.75 - k * 0.2) * tint)
		&"strip_cutter":
			# A hydro cutter from above: a water tank at the back with potatoes
			# bobbing in it, a straight pipe running to a square knife grid at the
			# front, and strips fanning out of the grid.
			ci.draw_rect(body.grow(-short * 0.05), base)
			var sc_side := Vector2(-fwd.y, fwd.x)
			var sc_tank := c - fwd * short * 0.22
			var sc_box := Rect2(sc_tank - Vector2.ONE * short * 0.24, Vector2.ONE * short * 0.48)
			ci.draw_rect(sc_box, Color(0.42, 0.62, 0.8) * tint)
			ci.draw_rect(sc_box, dark, false, 1.2)
			for k in 3:
				var jit := Vector2(fposmod(k * 0.57, 1.0) - 0.5, fposmod(k * 0.83, 1.0) - 0.5)
				ci.draw_circle(sc_tank + jit * short * 0.3, short * 0.06, Color(0.96, 0.88, 0.6) * tint)
			var grid_at := c + fwd * short * 0.24
			ci.draw_line(sc_tank, grid_at, Color(0.36, 0.38, 0.42) * tint, short * 0.09)
			var grid := Rect2(grid_at - Vector2.ONE * short * 0.13, Vector2.ONE * short * 0.26)
			ci.draw_rect(grid, Color(0.82, 0.84, 0.86) * tint)
			for k in 4:
				var off := (k - 1.5) * short * 0.065
				ci.draw_line(grid_at + sc_side * off - fwd * short * 0.13, grid_at + sc_side * off + fwd * short * 0.13, Color(0.4, 0.42, 0.46) * tint, 1.0)
				ci.draw_line(grid_at + fwd * off - sc_side * short * 0.13, grid_at + fwd * off + sc_side * short * 0.13, Color(0.4, 0.42, 0.46) * tint, 1.0)
			ci.draw_rect(grid, dark, false, 1.2)
			for k in 4:
				var from := grid_at + fwd * short * 0.15 + sc_side * (k - 1.5) * short * 0.06
				ci.draw_line(from, from + (fwd + sc_side * (k - 1.5) * 0.25) * short * 0.14, Color(0.98, 0.92, 0.66) * tint, 1.6)
		&"starch_cyclone":
			# A starch cyclone from above: a row of three small hydrocyclone cones
			# on a manifold (wide white tops narrowing to the starch outlet), and a
			# settling tray of white starch at the front.
			ci.draw_rect(body.grow(-short * 0.05), base)
			var cy_side := Vector2(-fwd.y, fwd.x)
			var mani := c - fwd * short * 0.12
			ci.draw_line(mani - cy_side * short * 0.38, mani + cy_side * short * 0.38, Color(0.42, 0.62, 0.8) * tint, short * 0.08)
			for k in 3:
				var cone := mani + cy_side * (k - 1) * short * 0.26
				ci.draw_circle(cone, short * 0.12, dark)
				ci.draw_circle(cone, short * 0.105, Color(0.86, 0.88, 0.9) * tint)
				ci.draw_circle(cone, short * 0.065, Color(0.7, 0.72, 0.76) * tint)
				var swirl := PackedVector2Array()
				for i in 10:
					swirl.append(cone + Vector2.from_angle(i * 0.7) * short * (0.09 - i * 0.007))
				ci.draw_polyline(swirl, Color(0.42, 0.62, 0.8) * tint, 1.0)
				ci.draw_circle(cone, short * 0.025, Color(0.97, 0.97, 0.94) * tint)
			var tray_at := c + fwd * short * 0.26
			var tray := PackedVector2Array([tray_at + cy_side * short * 0.36 + fwd * short * 0.1, tray_at - cy_side * short * 0.36 + fwd * short * 0.1,
					tray_at - cy_side * short * 0.36 - fwd * short * 0.1, tray_at + cy_side * short * 0.36 - fwd * short * 0.1])
			ci.draw_colored_polygon(tray, Color(0.97, 0.97, 0.94) * tint)
			tray.append(tray[0])
			ci.draw_polyline(tray, dark, 1.2)
		&"blancher":
			# A steam blancher from above: a long stainless tunnel running back to
			# front, a mesh belt inside carrying pale strips through, and puffs of
			# steam rising from vents along its length.
			ci.draw_rect(body.grow(-short * 0.05), base)
			var bl_side := Vector2(-fwd.y, fwd.x)
			var bl_len := absf(fwd.x) * body.size.x + absf(fwd.y) * body.size.y
			var bl_a := c - fwd * bl_len * 0.42
			var bl_b := c + fwd * bl_len * 0.42
			ci.draw_line(bl_a, bl_b, dark, short * 0.56)
			ci.draw_line(bl_a, bl_b, Color(0.82, 0.84, 0.88) * tint, short * 0.5)
			ci.draw_line(bl_a, bl_b, Color(0.5, 0.52, 0.56) * tint, short * 0.34)
			for k in 9:
				var m := bl_a.lerp(bl_b, (k + 0.5) / 9.0)
				ci.draw_line(m - bl_side * short * 0.17, m + bl_side * short * 0.17, Color(0.4, 0.42, 0.46) * tint, 1.0)
			for k in 6:
				var s := bl_a.lerp(bl_b, 0.12 + k * 0.15) + bl_side * (fposmod(k * 0.37, 1.0) - 0.5) * short * 0.22
				ci.draw_line(s - fwd * short * 0.07, s + fwd * short * 0.07, Color(0.96, 0.9, 0.7) * tint, maxf(2.0, short * 0.04))
			for k in 3:
				var vent := bl_a.lerp(bl_b, 0.2 + k * 0.3) + bl_side * short * 0.3
				ci.draw_circle(vent, short * 0.05, dark)
				ci.draw_circle(vent - bl_side * short * 0.04, short * 0.07, Color(0.95, 0.96, 0.98, 0.7) * tint)
				ci.draw_circle(vent - bl_side * short * 0.1 + fwd * short * 0.03, short * 0.05, Color(0.95, 0.96, 0.98, 0.45) * tint)
		&"fryer":
			# A continuous fryer from above: a long kettle of golden oil, paddle
			# bars that keep the strips under, bubbles, and a round exhaust stack
			# on the hood; golden fries come out at the front.
			ci.draw_rect(body.grow(-short * 0.05), base)
			var fr_side := Vector2(-fwd.y, fwd.x)
			var fr_len := absf(fwd.x) * body.size.x + absf(fwd.y) * body.size.y
			var fr_a := c - fwd * fr_len * 0.4
			var fr_b := c + fwd * fr_len * 0.36
			ci.draw_line(fr_a, fr_b, dark, short * 0.62)
			ci.draw_line(fr_a, fr_b, Color(0.72, 0.52, 0.16) * tint, short * 0.56)
			ci.draw_line(fr_a, fr_b, Color(0.9, 0.7, 0.24) * tint, short * 0.4)
			for k in 7:
				var b := fr_a.lerp(fr_b, (k + 0.5) / 7.0)
				ci.draw_circle(b + fr_side * (fposmod(k * 0.53, 1.0) - 0.5) * short * 0.32, 1.4, Color(1.0, 0.92, 0.6) * tint)
			for k in 4:
				var p := fr_a.lerp(fr_b, (k + 0.5) / 4.0)
				ci.draw_line(p - fr_side * short * 0.3, p + fr_side * short * 0.3, Color(0.36, 0.38, 0.42) * tint, 2.0)
			var stack := c - fwd * fr_len * 0.08
			ci.draw_circle(stack, short * 0.16, dark)
			ci.draw_circle(stack, short * 0.13, Color(0.66, 0.68, 0.72) * tint)
			ci.draw_circle(stack, short * 0.06, Color(0.28, 0.3, 0.34) * tint)
			var exit_at := c + fwd * fr_len * 0.42
			for k in 4:
				var from := exit_at + fr_side * (k - 1.5) * short * 0.12
				ci.draw_line(from - fwd * short * 0.06, from + fwd * short * 0.06, Color(0.96, 0.78, 0.36) * tint, 2.2)
		&"spiral_freezer":
			# A spiral freezer from above: a white insulated box, and inside it a
			# tall drum with a belt winding round it, fries riding the spiral,
			# frost on the walls and a pale-blue chill fan.
			ci.draw_rect(body.grow(-short * 0.04), Color(0.92, 0.95, 0.97) * tint)
			ci.draw_rect(body.grow(-short * 0.04), dark, false, 1.2)
			var sf_r := short * 0.36
			ci.draw_circle(c, sf_r + 2.0, dark)
			ci.draw_circle(c, sf_r, Color(0.7, 0.8, 0.88) * tint)
			var coil := PackedVector2Array()
			for i in 48:
				var t := i / 47.0
				coil.append(c + Vector2.from_angle(t * TAU * 3.0) * sf_r * (0.95 - t * 0.6))
			ci.draw_polyline(coil, Color(0.46, 0.56, 0.66) * tint, 2.0)
			for k in 7:
				var t := 0.08 + k * 0.12
				var at := c + Vector2.from_angle(t * TAU * 3.0) * sf_r * (0.95 - t * 0.6)
				var tang := Vector2.from_angle(t * TAU * 3.0 + PI * 0.5)
				ci.draw_line(at - tang * short * 0.05, at + tang * short * 0.05, Color(0.94, 0.8, 0.42) * tint, maxf(2.0, short * 0.035))
			ci.draw_circle(c, short * 0.1, Color(0.4, 0.46, 0.52) * tint)
			for k in 10:
				var fz := c + (Vector2(fposmod(k * 0.43, 1.0), fposmod(k * 0.71, 1.0)) - Vector2(0.5, 0.5)) * body.size * 0.9
				if fz.distance_to(c) > sf_r + 3.0:
					ci.draw_circle(fz, 1.1, Color(1, 1, 1, 0.9) * tint)
			var fan := c + (Vector2(BuildingDef.left_of(facing)) + fwd) * short * 0.4
			ci.draw_circle(fan, short * 0.07, Color(0.6, 0.78, 0.92) * tint)
			for k in 3:
				ci.draw_line(fan, fan + Vector2.from_angle(k * TAU / 3.0) * short * 0.07, dark, 1.0)
		&"beet_slicer":
			# A beet washer-slicer from above: a wash flume at the back with water
			# sprays and bobbing beets, and a round slicing drum with knife blocks
			# at the front, where the cossettes drop out.
			ci.draw_rect(body.grow(-short * 0.05), base)
			var bs_back := c - fwd * short * 0.22
			var flume := Rect2(bs_back - Vector2.ONE * short * 0.3, Vector2.ONE * short * 0.6)
			ci.draw_rect(flume, Color(0.42, 0.62, 0.8) * tint)
			ci.draw_rect(flume, dark, false, 1.2)
			for k in 4:
				var jit := Vector2(fposmod(k * 0.53, 1.0) - 0.5, fposmod(k * 0.81, 1.0) - 0.5)
				ci.draw_circle(bs_back + jit * short * 0.4, short * 0.07, Color(0.92, 0.88, 0.74) * tint)
			for k in 3:
				var spray := bs_back + Vector2(-fwd.y, fwd.x) * short * (k - 1) * 0.2 - fwd * short * 0.3
				ci.draw_line(spray, spray + fwd * short * 0.12, Color(0.8, 0.92, 1.0) * tint, 1.2)
			var drum_at := c + fwd * short * 0.24
			ci.draw_circle(drum_at, short * 0.22, dark)
			ci.draw_circle(drum_at, short * 0.2, Color(0.78, 0.8, 0.82) * tint)
			for k in 6:
				var a := k * TAU / 6.0
				ci.draw_line(drum_at + Vector2.from_angle(a) * short * 0.07, drum_at + Vector2.from_angle(a + 0.4) * short * 0.19, Color(0.38, 0.4, 0.44) * tint, 1.6)
			ci.draw_circle(drum_at, short * 0.05, dark)
		&"diffuser":
			# A slope (DdS-style) diffuser from above: a long trough with twin screw
			# flights carrying cossettes from the back to the front, while hot water
			# runs the other way and turns brown with sugar as it goes.
			ci.draw_rect(body.grow(-short * 0.05), base)
			var df_across := Vector2(absf(fwd.y), absf(fwd.x))
			var df_len := absf(body.size.dot(fwd)) * 0.84
			var df_start := c - fwd * df_len * 0.5
			var df_half := short * 0.34
			var trough := PackedVector2Array([df_start + df_across * df_half, df_start + fwd * df_len + df_across * df_half,
					df_start + fwd * df_len - df_across * df_half, df_start - df_across * df_half])
			ci.draw_colored_polygon(trough, Color(0.5, 0.66, 0.8) * tint)
			# Juice darkens toward the back, where it leaves.
			for k in 6:
				var t := k / 6.0
				var seg_a := df_start + fwd * df_len * t
				var seg := PackedVector2Array([seg_a + df_across * df_half, seg_a + fwd * df_len / 6.0 + df_across * df_half,
						seg_a + fwd * df_len / 6.0 - df_across * df_half, seg_a - df_across * df_half])
				ci.draw_colored_polygon(seg, Color(0.62, 0.5, 0.36, 0.85 - t * 0.75) * tint)
			# Two screws: zigzag flights side by side.
			for side: float in [-1.0, 1.0]:
				var axis := df_start + df_across * df_half * 0.5 * side
				var flight := PackedVector2Array()
				for k in 15:
					flight.append(axis + fwd * df_len * (0.03 + k * 0.067) + df_across * df_half * 0.38 * (1.0 if k % 2 == 0 else -1.0))
				ci.draw_polyline(flight, Color(0.34, 0.36, 0.4) * tint, 1.4)
				ci.draw_line(axis + fwd * df_len * 0.02, axis + fwd * df_len * 0.98, Color(0.28, 0.3, 0.34) * tint, 1.8)
			for k in 10:
				var jit := Vector2(fposmod(k * 0.43, 1.0), fposmod(k * 0.71, 1.0))
				var p := df_start + fwd * df_len * (0.1 + jit.x * 0.8) + df_across * df_half * (jit.y - 0.5) * 1.6
				ci.draw_line(p, p + df_across * 3.0 + fwd * 1.5, Color(0.94, 0.9, 0.76) * tint, 1.4)
			trough.append(trough[0])
			ci.draw_polyline(trough, dark, 1.5)
			var df_motor := df_start + fwd * (df_len + short * 0.02)
			ci.draw_rect(Rect2(df_motor - Vector2.ONE * short * 0.1, Vector2.ONE * short * 0.2), Color(0.3, 0.42, 0.6) * tint)
		&"pulp_press":
			# A vertical screw press from above: a round perforated basket with the
			# screw's spiral flight inside, squeezing water out through the holes.
			ci.draw_rect(body.grow(-short * 0.05), base)
			var pp := c
			ci.draw_circle(pp, short * 0.36, dark)
			ci.draw_circle(pp, short * 0.34, Color(0.72, 0.74, 0.76) * tint)
			for k in 16:
				var a := k * TAU / 16.0
				ci.draw_circle(pp + Vector2.from_angle(a) * short * 0.3, 1.0, Color(0.46, 0.48, 0.52) * tint)
			ci.draw_circle(pp, short * 0.25, Color(0.72, 0.66, 0.5) * tint)
			var spiral := PackedVector2Array()
			for k in 25:
				var a := k * 0.42
				spiral.append(pp + Vector2.from_angle(a) * short * (0.04 + k * 0.008))
			ci.draw_polyline(spiral, Color(0.34, 0.36, 0.4) * tint, 1.6)
			ci.draw_circle(pp, short * 0.05, Color(0.3, 0.42, 0.6) * tint)
			for k in 3:
				var drip := pp + Vector2.from_angle(k * TAU / 3.0 + 0.5) * short * 0.4
				ci.draw_circle(drip, 1.3, Color(0.7, 0.8, 0.9) * tint)
		&"pulp_dryer":
			# A rotary drum dryer from above: a long drum across the building on
			# two riding rings, a burner hood with a flame at the back end, and
			# dried pulp tumbling inside.
			ci.draw_rect(body.grow(-short * 0.05), base)
			var pd_ax := Vector2(absf(fwd.y), absf(fwd.x))
			var pd_len := absf(body.size.dot(pd_ax)) * 0.8
			var pd_start := c - pd_ax * pd_len * 0.5
			var pd_half := short * 0.28
			var pd_drum := PackedVector2Array([pd_start + fwd * pd_half, pd_start + pd_ax * pd_len + fwd * pd_half,
					pd_start + pd_ax * pd_len - fwd * pd_half, pd_start - fwd * pd_half])
			ci.draw_colored_polygon(pd_drum, Color(0.66, 0.6, 0.52) * tint)
			# A shaded band shows it's round.
			var shade := PackedVector2Array([pd_start - fwd * pd_half * 0.2, pd_start + pd_ax * pd_len - fwd * pd_half * 0.2,
					pd_start + pd_ax * pd_len - fwd * pd_half, pd_start - fwd * pd_half])
			ci.draw_colored_polygon(shade, Color(0.5, 0.44, 0.38) * tint)
			for k in 2:
				var ring := pd_start + pd_ax * pd_len * (0.25 + k * 0.5)
				ci.draw_line(ring + fwd * (pd_half + 2.0), ring - fwd * (pd_half + 2.0), Color(0.3, 0.3, 0.32) * tint, 3.0)
			for k in 7:
				var jit := fposmod(k * 0.61, 1.0)
				ci.draw_circle(pd_start + pd_ax * pd_len * (0.1 + k * 0.12) + fwd * pd_half * (jit - 0.5), 1.4, Color(0.5, 0.4, 0.26) * tint)
			pd_drum.append(pd_drum[0])
			ci.draw_polyline(pd_drum, dark, 1.4)
			var hood := pd_start - pd_ax * short * 0.06
			ci.draw_rect(Rect2(hood - Vector2.ONE * short * 0.16, Vector2.ONE * short * 0.32), Color(0.4, 0.4, 0.42) * tint)
			ci.draw_circle(hood, short * 0.08, Color(1.0, 0.56, 0.18) * tint)
			ci.draw_circle(hood, short * 0.04, Color(1.0, 0.86, 0.4) * tint)
		&"lime_kiln":
			# A shaft lime kiln from above: a round stone tower with a thick wall,
			# white limestone lumps glowing orange in the burning zone, and a
			# charging hopper at the back.
			ci.draw_rect(body.grow(-short * 0.05), base)
			var lk := c + fwd * short * 0.12
			ci.draw_circle(lk, short * 0.42, dark)
			ci.draw_circle(lk, short * 0.4, Color(0.62, 0.56, 0.5) * tint)
			for k in 12:
				var a := k * TAU / 12.0
				ci.draw_line(lk + Vector2.from_angle(a) * short * 0.3, lk + Vector2.from_angle(a) * short * 0.4, Color(0.48, 0.42, 0.38) * tint, 1.2)
			ci.draw_circle(lk, short * 0.29, Color(0.36, 0.2, 0.12) * tint)
			ci.draw_circle(lk, short * 0.2, Color(0.95, 0.5, 0.16) * tint)
			ci.draw_circle(lk, short * 0.1, Color(1.0, 0.82, 0.38) * tint)
			for k in 9:
				var jit := Vector2(fposmod(k * 0.37, 1.0), fposmod(k * 0.83, 1.0)) - Vector2(0.5, 0.5)
				ci.draw_circle(lk + jit * short * 0.44, short * 0.045, Color(0.95, 0.94, 0.9) * tint)
			var hop := c - fwd * short * 0.62
			ci.draw_rect(Rect2(hop - Vector2.ONE * short * 0.14, Vector2.ONE * short * 0.28), Color(0.4, 0.4, 0.42) * tint)
			ci.draw_rect(Rect2(hop - Vector2.ONE * short * 0.08, Vector2.ONE * short * 0.16), Color(0.84, 0.82, 0.76) * tint)
		&"carbonation_tank":
			# Two carbonation tanks from above, one behind the other: muddy
			# limed juice at the back, clearer juice at the front, CO2 bubbles
			# rising through both, and an agitator bridge across each.
			ci.draw_rect(body.grow(-short * 0.05), base)
			var juices := [Color(0.6, 0.5, 0.4), Color(0.84, 0.74, 0.5)]
			for k in 2:
				var tk := c + fwd * short * (-0.42 + k * 0.84)
				ci.draw_circle(tk, short * 0.36, dark)
				ci.draw_circle(tk, short * 0.33, (juices[k] as Color) * tint)
				for b in 7:
					var a := b * 2.3 + k
					ci.draw_arc(tk + Vector2.from_angle(a) * short * (0.06 + fposmod(b * 0.31, 1.0) * 0.22), short * 0.03, 0, TAU, 8, Color(0.96, 0.97, 1.0, 0.9) * tint, 1.0)
				var across := Vector2(-fwd.y, fwd.x)
				ci.draw_line(tk - across * short * 0.36, tk + across * short * 0.36, Color(0.34, 0.36, 0.4) * tint, 2.5)
				ci.draw_circle(tk, short * 0.06, Color(0.3, 0.42, 0.6) * tint)
		&"vacuum_pan":
			# A vacuum pan from above: a big round domed pan of golden massecuite
			# with sugar crystals glinting in it, a vapour dome on top and a
			# sight glass on the rim.
			ci.draw_rect(body.grow(-short * 0.05), base)
			ci.draw_circle(c, short * 0.42, dark)
			ci.draw_circle(c, short * 0.4, Color(0.78, 0.8, 0.84) * tint)
			ci.draw_circle(c, short * 0.32, Color(0.86, 0.74, 0.48) * tint)
			for k in 14:
				var jit := Vector2(fposmod(k * 0.41, 1.0), fposmod(k * 0.67, 1.0)) - Vector2(0.5, 0.5)
				var p := c + jit * short * 0.48
				ci.draw_rect(Rect2(p - Vector2.ONE * 1.2, Vector2.ONE * 2.4), Color(1.0, 1.0, 0.98) * tint)
			ci.draw_circle(c, short * 0.12, Color(0.7, 0.72, 0.76) * tint)
			ci.draw_arc(c, short * 0.12, 0, TAU, 16, dark, 1.2)
			ci.draw_line(c, c - fwd * short * 0.46, Color(0.88, 0.9, 0.94) * tint, 3.0)
			var glass := c + Vector2(BuildingDef.left_of(facing)) * short * 0.36
			ci.draw_circle(glass, short * 0.06, Color(0.5, 0.7, 0.9) * tint)
			ci.draw_arc(glass, short * 0.06, 0, TAU, 10, dark, 1.0)
		&"sugar_centrifugal":
			# A batch sugar centrifugal from above: a perforated basket with a
			# wall of white sugar spun against it, dark molasses running off
			# through the holes, and the drive on the spindle.
			ci.draw_rect(body.grow(-short * 0.05), base)
			ci.draw_circle(c, short * 0.4, Color(0.3, 0.18, 0.1) * tint)
			ci.draw_circle(c, short * 0.36, dark)
			ci.draw_circle(c, short * 0.34, Color(0.98, 0.98, 0.95) * tint)
			ci.draw_circle(c, short * 0.2, Color(0.7, 0.72, 0.76) * tint)
			for k in 18:
				var a := k * TAU / 18.0
				ci.draw_circle(c + Vector2.from_angle(a) * short * 0.355, 0.9, Color(0.4, 0.42, 0.46) * tint)
			for k in 3:
				var a := k * TAU / 3.0
				ci.draw_line(c, c + Vector2.from_angle(a) * short * 0.2, Color(0.4, 0.42, 0.46) * tint, 1.6)
			ci.draw_circle(c, short * 0.07, Color(0.3, 0.42, 0.6) * tint)
		&"oil_skimmer":
			# A disc-stack centrifuge from above: a domed bowl with a ring of
			# stacked discs and a golden drop of corn oil at its outlet.
			ci.draw_rect(body.grow(-short * 0.05), base)
			ci.draw_circle(c, short * 0.36, dark)
			ci.draw_circle(c, short * 0.33, light)
			for k in 12:
				var a := k * TAU / 12.0
				ci.draw_line(c + Vector2.from_angle(a) * short * 0.12, c + Vector2.from_angle(a + 0.4) * short * 0.3, Color(0.55, 0.56, 0.6) * tint, 1.2)
			ci.draw_circle(c, short * 0.1, Color(0.42, 0.28, 0.14) * tint)
			var drop := c + Vector2(BuildingDef.left_of(facing)) * short * 0.36
			ci.draw_circle(drop, short * 0.09, Color(0.95, 0.8, 0.2) * tint)
			ci.draw_arc(drop, short * 0.09, 0, TAU, 12, dark, 1.0)
		&"spreader":
			# A cart with a heap of manure and spinning discs at the back.
			ci.draw_rect(body.grow(-short * 0.14), Color(0.5, 0.38, 0.26) * tint)
			ci.draw_circle(c, short * 0.22, Color(0.4, 0.28, 0.16) * tint)
			for k in 2:
				var d := c + Vector2(-short * 0.18 + k * short * 0.36, short * 0.34)
				ci.draw_circle(d, short * 0.08, dark)
				ci.draw_line(d - Vector2(short * 0.08, 0), d + Vector2(short * 0.08, 0), light, 1.5)
		&"cracker", &"flaker":
			# Two roll pairs seen from above, corrugated for the cracker, smooth for the flaker.
			for k in 2:
				var roll := Rect2(c + Vector2(-short * 0.34, -short * 0.26 + k * short * 0.3), Vector2(short * 0.68, short * 0.2))
				ci.draw_rect(roll, light)
				ci.draw_rect(roll, dark, false, 1.5)
				if def.look == &"cracker":
					for j in 8:
						var x := roll.position.x + (j + 0.5) * roll.size.x / 8.0
						ci.draw_line(Vector2(x, roll.position.y), Vector2(x, roll.end.y), dark, 1.0)
			if def.look == &"flaker":
				ci.draw_circle(c + Vector2(short * 0.3, short * 0.3), short * 0.08, Color(0.95, 0.95, 0.97) * tint)
		&"extractor":
			# A loop extractor: a long belt of baskets in a casing, with spray bars.
			ci.draw_rect(body.grow(-short * 0.1), Color(0.46, 0.5, 0.54) * tint)
			ci.draw_rect(Rect2(c - Vector2(short * 0.36, short * 0.18), Vector2(short * 0.72, short * 0.36)), light)
			for k in 6:
				var x := c.x - short * 0.32 + k * short * 0.128
				ci.draw_line(Vector2(x, c.y - short * 0.18), Vector2(x, c.y + short * 0.18), dark, 1.0)
				ci.draw_circle(Vector2(x + short * 0.06, c.y - short * 0.26), 2.0, Color(0.86, 0.9, 0.95) * tint)
		&"dt":
			# A stack of round trays: the desolventizer-toaster from above.
			for k in 3:
				ci.draw_arc(c, short * (0.36 - 0.1 * k), 0, TAU, 28, dark if k % 2 == 0 else light, 3.0)
			ci.draw_circle(c, short * 0.08, Color(0.75, 0.6, 0.35) * tint)
		&"stripper", &"deodorizer":
			# A tall column with trays and a vacuum line.
			ci.draw_circle(c, short * 0.3, light)
			for k in 3:
				ci.draw_arc(c, short * (0.3 - 0.08 * k), 0, TAU, 24, dark, 1.2)
			ci.draw_line(c, c + Vector2(short * 0.36, -short * 0.36), Color(0.9, 0.92, 0.96) * tint, 3.0)
			if def.look == &"deodorizer":
				ci.draw_circle(c + Vector2(short * 0.36, -short * 0.36), short * 0.08, Color(0.85, 0.3, 0.25) * tint)
		&"screw_press":
			# A horizontal barrel with a worm inside and a cake chute.
			var barrel := Rect2(c - Vector2(short * 0.38, short * 0.14), Vector2(short * 0.76, short * 0.28))
			ci.draw_rect(barrel, light)
			for k in 7:
				var x := barrel.position.x + (k + 0.5) * barrel.size.x / 7.0
				ci.draw_line(Vector2(x - 4, barrel.position.y), Vector2(x + 4, barrel.end.y), dark, 1.5)
			ci.draw_rect(Rect2(barrel.end - Vector2(short * 0.08, 0), Vector2(short * 0.12, short * 0.16)), Color(0.7, 0.55, 0.3) * tint)
		&"degummer", &"neutralizer", &"bleacher":
			# A mixing tank beside a disc-stack centrifuge (or filter for the bleacher).
			ci.draw_circle(c - Vector2(short * 0.18, 0), short * 0.2, light)
			ci.draw_arc(c - Vector2(short * 0.18, 0), short * 0.2, 0, TAU, 20, dark, 1.5)
			var col := Color(0.94, 0.78, 0.3) if def.look == &"degummer" else (Color(0.96, 0.82, 0.34) if def.look == &"neutralizer" else Color(0.55, 0.48, 0.38))
			ci.draw_circle(c - Vector2(short * 0.18, 0), short * 0.12, col * tint)
			if def.look == &"bleacher":
				for k in 4:
					ci.draw_line(Vector2(c.x + short * (0.12 + 0.07 * k), c.y - short * 0.22), Vector2(c.x + short * (0.12 + 0.07 * k), c.y + short * 0.22), dark, 2.5)
			else:
				ci.draw_circle(c + Vector2(short * 0.22, 0), short * 0.14, light)
				ci.draw_arc(c + Vector2(short * 0.22, 0), short * 0.09, 0, TAU, 14, dark, 1.5)
		&"solvent_tank":
			# A white solvent tank with a red hazard band.
			ci.draw_circle(c, short * 0.4, Color(0.95, 0.95, 0.96) * tint)
			ci.draw_arc(c, short * 0.32, 0, TAU, 32, Color(0.85, 0.25, 0.2) * tint, 3.0)
			ci.draw_arc(c, short * 0.4, 0, TAU, 32, dark, 2.0)
		&"oil_buyer":
			# A round vat on a timber stand, with a merchant's gold coin.
			ci.draw_rect(body.grow(-short * 0.08), Color(0.55, 0.4, 0.25) * tint)
			ci.draw_circle(c, short * 0.38, light)
			ci.draw_arc(c, short * 0.38, 0, TAU, 40, dark, 2.5)
			var coin := c + Vector2(short * 0.3, short * 0.3)
			ci.draw_circle(coin, short * 0.14, Color(0.98, 0.82, 0.25) * tint)
			ci.draw_arc(coin, short * 0.14, 0, TAU, 20, Color(0.6, 0.45, 0.1) * tint, 1.5)
			ci.draw_line(coin - Vector2(0, short * 0.07), coin + Vector2(0, short * 0.07), Color(0.6, 0.45, 0.1) * tint, 1.5)
		&"pump":
			# Motor housing behind, impeller in the middle, flow arrow ahead.
			ci.draw_circle(c, short * 0.26, light)
			for k in 3:
				var d := Vector2.RIGHT.rotated(TAU * k / 3.0)
				ci.draw_line(c, c + d * short * 0.22, dark, 2.0)
			draw_chevron(ci, c + fwd * short * 0.3, facing, dark, 4.0)
		&"valve":
			# A valve: two triangles point to point, a handwheel on top and a
			# flow arrow ahead.
			var side := Vector2(-fwd.y, fwd.x)
			var w := short * 0.28
			ci.draw_colored_polygon(PackedVector2Array([c - fwd * w + side * w, c - fwd * w - side * w, c]), light)
			ci.draw_colored_polygon(PackedVector2Array([c + fwd * w + side * w, c + fwd * w - side * w, c]), light)
			ci.draw_line(c, c + side * w * 1.2, dark, 2.0)
			ci.draw_circle(c + side * w * 1.2, short * 0.09, Color(0.85, 0.3, 0.25) * tint)
			draw_chevron(ci, c + fwd * short * 0.36, facing, dark, 3.5)
		&"stall":
			# A striped awning over a counter of goods.
			var aw := Rect2(body.position + Vector2(3, 3), Vector2(body.size.x - 6, body.size.y * 0.4))
			var stripes := 6
			for k in stripes:
				var sw := aw.size.x / stripes
				ci.draw_rect(Rect2(aw.position + Vector2(k * sw, 0), Vector2(sw, aw.size.y)), (Color(0.85, 0.3, 0.25) if k % 2 == 0 else Color(0.95, 0.92, 0.85)) * tint)
			for k in 3:
				ci.draw_circle(Vector2(body.position.x + body.size.x * (0.25 + 0.25 * k), body.end.y - body.size.y * 0.25), short * 0.08, light)
		&"chute":
			# A funnel narrowing toward the front (where it drops items).
			var sd3 := Vector2(-fwd.y, fwd.x)
			var wide := c - fwd * short * 0.32
			var narrow := c + fwd * short * 0.3
			ci.draw_colored_polygon(PackedVector2Array([wide - sd3 * short * 0.4, wide + sd3 * short * 0.4,
					narrow + sd3 * short * 0.14, narrow - sd3 * short * 0.14]), dark)
			ci.draw_colored_polygon(PackedVector2Array([wide - sd3 * short * 0.3, wide + sd3 * short * 0.3,
					narrow + sd3 * short * 0.08, narrow - sd3 * short * 0.08]), light)
		&"water_wheel":
			# A trough on the water side; the turning wheel is drawn by PowerView.
			var sd2 := Vector2(-fwd.y, fwd.x) * short * 0.42
			var back2 := c - fwd * short * 0.3
			ci.draw_line(back2 - sd2, back2 + sd2, Color(0.35, 0.55, 0.75) * tint, 4.0)
			if ghost:
				PowerView.draw_wheel(ci, c, short * 0.4, 0.0, def.color * tint)
		&"shaft":
			# A bearing block; the rods between joined parts are drawn by PowerView.
			ci.draw_circle(c, short * 0.16, dark)
			ci.draw_circle(c, short * 0.08, light)
		&"water_pump":
			# Intake grate on the back (water side), outlet on the front.
			var back_edge := c - fwd * short * 0.3
			var sd := Vector2(-fwd.y, fwd.x) * short * 0.3
			for k in 3:
				var o := back_edge + fwd * k * 3.0
				ci.draw_line(o - sd, o + sd, dark, 1.5)
			ci.draw_circle(c + fwd * short * 0.1, short * 0.16, light)
		&"steep_tank":
			# Three round vats of corn soaking in water.
			for k in 3:
				var vc := body.position + Vector2(body.size.x * (0.2 + 0.3 * k), body.size.y * 0.5)
				var vr := minf(body.size.x * 0.13, body.size.y * 0.38)
				ci.draw_circle(vc, vr, light)
				ci.draw_circle(vc, vr * 0.72, Color(0.75, 0.65, 0.35) * tint)
				ci.draw_arc(vc, vr, 0, TAU, 24, dark, 2.0)
		&"wet_grinder":
			# Two grinding plates side by side.
			var sd := Vector2(-fwd.y, fwd.x) * short * 0.2
			for k in [-1, 1]:
				ci.draw_circle(c + sd * k, short * 0.2, light)
				ci.draw_arc(c + sd * k, short * 0.2, 0, TAU, 24, dark, 2.0)
				ci.draw_circle(c + sd * k, short * 0.05, dark)
		&"centrifuge":
			# A bowl with a swirl.
			ci.draw_circle(c, short * 0.36, light)
			ci.draw_arc(c, short * 0.36, 0, TAU, 32, dark, 2.0)
			for k in 3:
				ci.draw_arc(c, short * (0.1 + 0.08 * k), TAU * k / 3.0, TAU * k / 3.0 + PI, 16, dark, 1.5)
		&"dryer":
			# A long drum with hoops, lying along the building.
			var drum := body.grow(-6)
			var along := Vector2(absf(fwd.x), absf(fwd.y))
			if body.size.x > body.size.y:
				along = Vector2(1, 0)
			elif body.size.y > body.size.x:
				along = Vector2(0, 1)
			ci.draw_rect(drum, light)
			for k in 4:
				var t := (k + 1) / 5.0
				var p := drum.position + drum.size * along * t
				var q := p + drum.size * (Vector2.ONE - along)
				ci.draw_line(p, q, dark, 2.0)
		&"oil_press":
			# A screw press: a barrel with a spiral, oil dripping out the front.
			ci.draw_circle(c, short * 0.32, light)
			ci.draw_arc(c, short * 0.32, 0, TAU, 32, dark, 2.0)
			for k in 4:
				var a0 := TAU * k / 4.0
				ci.draw_arc(c, short * (0.08 + 0.05 * k), a0, a0 + PI * 1.2, 12, dark, 1.5)
			ci.draw_circle(c + fwd * short * 0.28, short * 0.06, Color(0.95, 0.8, 0.2) * tint)
		&"feed_mixer":
			# A mixing bin with paddles.
			ci.draw_rect(body.grow(-short * 0.18), light)
			ci.draw_line(c - Vector2(short * 0.25, short * 0.25), c + Vector2(short * 0.25, short * 0.25), dark, 3.0)
			ci.draw_line(c + Vector2(short * 0.25, -short * 0.25), c - Vector2(short * 0.25, -short * 0.25), dark, 3.0)
			ci.draw_circle(c, short * 0.07, dark)
		&"truck_stop":
			# A loading bay: a platform with hazard stripes along its edge.
			ci.draw_rect(body.grow(-short * 0.12), light)
			var stripe := Color(0.15, 0.15, 0.15) * tint
			for k in 5:
				var x0 := body.position.x + 4 + k * (body.size.x - 8) / 5.0
				ci.draw_line(Vector2(x0, body.end.y - 4), Vector2(x0 + 6, body.end.y - 10), stripe, 3.0)
			ci.draw_rect(Rect2(c - Vector2(short * 0.18, short * 0.14), Vector2(short * 0.36, short * 0.22)), dark)
		&"freight_depot":
			# The buyer's yard: a platform, a stack of crates and a flag on a pole.
			ci.draw_rect(body.grow(-short * 0.12), light)
			var crate := Color(0.78, 0.6, 0.36) * tint
			var crate_w := short * 0.18
			var stack_at := c + Vector2(-short * 0.26, short * 0.06)
			for k in 3:
				var at := stack_at + Vector2(k * (crate_w + 2), 0) if k < 2 else stack_at + Vector2((crate_w + 2) * 0.5, -crate_w - 2)
				ci.draw_rect(Rect2(at, Vector2(crate_w, crate_w)), crate)
				ci.draw_rect(Rect2(at, Vector2(crate_w, crate_w)), dark, false, 1.5)
			var pole := c + Vector2(short * 0.26, short * 0.26)
			ci.draw_line(pole, pole - Vector2(0, short * 0.52), dark, 2.5)
			ci.draw_colored_polygon(PackedVector2Array([pole - Vector2(0, short * 0.52), pole - Vector2(-short * 0.2, short * 0.44), pole - Vector2(0, short * 0.36)]), Color(0.95, 0.85, 0.3) * tint)
		&"goods_yard":
			# A goods shed: a platform with a long pitched roof and a sack stack.
			ci.draw_rect(body.grow(-short * 0.1), light)
			var shed := Rect2(c - Vector2(short * 0.34, short * 0.3), Vector2(short * 0.68, short * 0.36))
			ci.draw_rect(shed, Color(0.82, 0.74, 0.6) * tint)
			ci.draw_colored_polygon(PackedVector2Array([shed.position + Vector2(-4, 0), shed.position + Vector2(shed.size.x * 0.5, -short * 0.16), shed.position + Vector2(shed.size.x + 4, 0)]), Color(0.6, 0.3, 0.24) * tint)
			ci.draw_rect(Rect2(c + Vector2(-short * 0.08, -short * 0.06), Vector2(short * 0.16, short * 0.12)), dark)
			var sack := Color(0.9, 0.84, 0.66) * tint
			for k in 3:
				ci.draw_circle(c + Vector2(-short * 0.2 + k * short * 0.2, short * 0.22), short * 0.08, sack)
				ci.draw_arc(c + Vector2(-short * 0.2 + k * short * 0.2, short * 0.22), short * 0.08, 0, TAU, 12, dark, 1.0)
		&"quay":
			# A timber wharf: planks across it, bollards along the edge that
			# faces the water, crates and a crane at the back.
			var side := Vector2(-fwd.y, fwd.x)
			var half := body.size * 0.5
			var reach := absf(fwd.x) * half.x + absf(fwd.y) * half.y
			var width := absf(side.x) * half.x + absf(side.y) * half.y
			ci.draw_rect(body.grow(-3), light)
			for k in range(-5, 6):
				var o := c + side * (width * k / 6.0)
				ci.draw_line(o - fwd * (reach - 3), o + fwd * (reach - 3), dark * Color(1, 1, 1, 0.35), 1.0)
			var edge := c + fwd * (reach - 5)
			ci.draw_line(edge - side * (width - 3), edge + side * (width - 3), dark, 3.0)
			for k in 4:
				ci.draw_circle(edge + side * width * (-0.75 + 0.5 * k) - fwd * 4, 3.0, dark)
			var crate_s := short * 0.16
			for k in 3:
				var at := c - fwd * reach * 0.45 + side * width * (-0.6 + k * 0.28) - Vector2(crate_s, crate_s) * 0.5
				ci.draw_rect(Rect2(at, Vector2(crate_s, crate_s)), Color(0.78, 0.6, 0.36) * tint)
				ci.draw_rect(Rect2(at, Vector2(crate_s, crate_s)), dark, false, 1.5)
			var mast := c - fwd * reach * 0.3 + side * width * 0.6
			var jib := mast + fwd * reach * 0.95
			var gold := Color(0.95, 0.75, 0.2) * tint
			ci.draw_circle(mast, 5.0, gold)
			ci.draw_line(mast, jib, gold, 3.0)
			ci.draw_line(jib, jib + side * 4.0, dark, 1.5)
		&"shipyard":
			# A slipway running down into the water at the front, with the
			# cradle the ship is built on, a timber shed and a crane at one side.
			var side := Vector2(-fwd.y, fwd.x)
			var half := body.size * 0.5
			var reach := absf(fwd.x) * half.x + absf(fwd.y) * half.y
			var width := absf(side.x) * half.x + absf(side.y) * half.y
			var slip_w := width * 0.55
			var back := c - fwd * (reach - 4) - side * width * 0.25
			var front := c + fwd * (reach + 2) - side * width * 0.25
			var slip := PackedVector2Array([back - side * slip_w, back + side * slip_w, front + side * slip_w, front - side * slip_w])
			ci.draw_colored_polygon(slip, Color(0.62, 0.6, 0.55) * tint)
			ci.draw_colored_polygon(PackedVector2Array([front - side * slip_w - fwd * reach * 0.5, front + side * slip_w - fwd * reach * 0.5, front + side * slip_w, front - side * slip_w]), Color(0.3, 0.55, 0.75, 0.55 * tint.a))
			for k in 5:
				var at := back.lerp(front, 0.12 + 0.18 * k)
				ci.draw_line(at - side * slip_w * 0.7, at + side * slip_w * 0.7, Color(0.48, 0.34, 0.22) * tint, 3.0)
			var shed_c := c - fwd * reach * 0.35 + side * width * 0.62
			var shed := PackedVector2Array([shed_c - fwd * reach * 0.5 - side * width * 0.3, shed_c - fwd * reach * 0.5 + side * width * 0.3, shed_c + fwd * reach * 0.3 + side * width * 0.3, shed_c + fwd * reach * 0.3 - side * width * 0.3])
			ci.draw_colored_polygon(shed, Color(0.6, 0.3, 0.24) * tint)
			ci.draw_line(shed_c - fwd * reach * 0.5, shed_c + fwd * reach * 0.3, Color(0.4, 0.2, 0.16) * tint, 2.0)
			var mast := c + fwd * reach * 0.35 + side * width * 0.65
			var gold := Color(0.95, 0.75, 0.2) * tint
			ci.draw_circle(mast, 5.0, gold)
			ci.draw_line(mast, mast - side * width * 0.85, gold, 3.0)
		&"airport":
			# A long tarmac runway across the top with a dashed centre line and
			# threshold stripes, a concrete apron below it with a marked stand
			# for each plane, a terminal along the bottom edge, and a control
			# tower at the end of the runway.
			var tile := rect.size.x / def.size.x
			var o := rect.position
			var runway := Rect2(o + Vector2(tile * 0.3, tile * 0.35), Vector2(tile * (def.size.x - 1.6), tile * 1.3))
			ci.draw_rect(runway, Color(0.32, 0.33, 0.35) * tint)
			var cy := runway.get_center().y
			var dashes := int(runway.size.x / (tile * 0.9))
			for k in dashes:
				var x := runway.position.x + tile * 0.9 + k * tile * 0.9
				if x + tile * 0.4 > runway.end.x - tile * 0.8:
					break
				ci.draw_line(Vector2(x, cy), Vector2(x + tile * 0.4, cy), Color(1, 1, 1, 0.9 * tint.a), 2.0)
			for end_x: float in [runway.position.x + tile * 0.2, runway.end.x - tile * 0.5]:
				for k in 4:
					var y := runway.position.y + tile * 0.15 + k * tile * 0.28
					ci.draw_line(Vector2(end_x, y), Vector2(end_x + tile * 0.3, y), Color(1, 1, 1, 0.85 * tint.a), 3.0)
			var apron := Rect2(o + Vector2(tile * 0.3, tile * 1.85), Vector2(tile * (def.size.x - 0.6), tile * 2.65))
			ci.draw_rect(apron, Color(0.68, 0.68, 0.66) * tint)
			ci.draw_line(Vector2(runway.position.x + tile * 0.5, runway.end.y), Vector2(runway.end.x - tile * 0.5, runway.end.y), Color(0.95, 0.8, 0.25) * tint, 2.0)
			for st in def.stands:
				var at := o + st * tile
				ci.draw_arc(at, tile * 0.9, 0, TAU, 24, Color(0.95, 0.8, 0.25) * tint, 2.0)
				ci.draw_line(at + Vector2(0, -tile * 1.4), at + Vector2(0, tile * 1.05), Color(0.95, 0.8, 0.25) * tint, 2.0)
			var terminal := Rect2(o + Vector2(tile * 0.4, tile * 4.5), Vector2(tile * (def.size.x - 0.8), tile * 0.38))
			ci.draw_rect(terminal, Color(0.92, 0.9, 0.84) * tint)
			for k in int(terminal.size.x / (tile * 0.6)):
				ci.draw_rect(Rect2(terminal.position + Vector2(tile * 0.2 + k * tile * 0.6, tile * 0.1), Vector2(tile * 0.3, tile * 0.16)), Color(0.45, 0.62, 0.78) * tint)
			var tower := o + Vector2(tile * (def.size.x - 0.65), tile * 1.0)
			ci.draw_circle(tower, tile * 0.42, Color(0.92, 0.9, 0.84) * tint)
			ci.draw_circle(tower, tile * 0.3, Color(0.45, 0.62, 0.78) * tint)
			ci.draw_arc(tower, tile * 0.42, 0, TAU, 20, dark, 1.5)
			var sock := o + Vector2(tile * (def.size.x - 0.65), tile * 2.4)
			ci.draw_line(sock, sock + Vector2(0, tile * 0.4), dark, 2.0)
			ci.draw_colored_polygon(PackedVector2Array([sock, sock + Vector2(-tile * 0.45, tile * 0.06), sock + Vector2(-tile * 0.45, tile * 0.14), sock + Vector2(0, tile * 0.2)]), Color(0.95, 0.5, 0.2) * tint)
		&"airstrip", &"airfield":
			# A grass field with a packed runway down its length, dashed
			# centre marks, a windsock at one end and (on your airstrip) a
			# timber hangar at the other; a town's airfield has a little
			# white terminal hut instead.
			var strip := Rect2(body.position + Vector2(short * 0.12, body.size.y * 0.3), Vector2(body.size.x - short * 0.24, body.size.y * 0.4))
			if def.look == &"airstrip":
				strip.size.x -= short * 0.9
				strip.position.x += short * 0.9
			ci.draw_rect(strip, Color(0.72, 0.66, 0.5) * tint)
			var dashes := int(strip.size.x / 18.0)
			for k in dashes:
				var x := strip.position.x + (k + 0.25) * strip.size.x / dashes
				ci.draw_line(Vector2(x, strip.get_center().y), Vector2(x + 7.0, strip.get_center().y), Color(1, 1, 1, 0.85 * tint.a), 2.0)
			var pole := Vector2(strip.end.x - 4, body.position.y + short * 0.16)
			ci.draw_line(pole, pole + Vector2(0, short * 0.12), dark, 2.0)
			ci.draw_colored_polygon(PackedVector2Array([pole, pole + Vector2(-short * 0.22, short * 0.03), pole + Vector2(-short * 0.22, short * 0.07), pole + Vector2(0, short * 0.1)]), Color(0.95, 0.5, 0.2) * tint)
			if def.look == &"airstrip":
				var hangar := Rect2(body.position + Vector2(4, 5), Vector2(short * 0.85, body.size.y - 10))
				ci.draw_rect(hangar, Color(0.6, 0.3, 0.24) * tint)
				for k in 4:
					var y := hangar.position.y + (k + 1) * hangar.size.y / 5.0
					ci.draw_line(Vector2(hangar.position.x + 2, y), Vector2(hangar.end.x - 2, y), Color(0.45, 0.22, 0.18) * tint, 1.5)
				ci.draw_rect(Rect2(Vector2(hangar.end.x - 4, hangar.position.y + hangar.size.y * 0.2), Vector2(4, hangar.size.y * 0.6)), Color(0.2, 0.16, 0.14) * tint)
			else:
				var hut := Rect2(body.position + Vector2(6, 6), Vector2(short * 0.5, short * 0.34))
				ci.draw_rect(hut, Color(0.95, 0.94, 0.9) * tint)
				ci.draw_rect(Rect2(hut.position + Vector2(hut.size.x * 0.35, hut.size.y * 0.4), Vector2(hut.size.x * 0.3, hut.size.y * 0.6)), dark)
		&"gate":
			# Two posts and a crossed swing gate between them.
			var w := body.size.x * 0.5
			ci.draw_rect(Rect2(c + Vector2(-w, -4), Vector2(6, 8)), dark)
			ci.draw_rect(Rect2(c + Vector2(w - 6, -4), Vector2(6, 8)), dark)
			ci.draw_line(c + Vector2(-w + 6, -3), c + Vector2(w - 6, -3), light, 2.5)
			ci.draw_line(c + Vector2(-w + 6, 3), c + Vector2(w - 6, 3), light, 2.5)
			ci.draw_line(c + Vector2(-w + 6, 3), c + Vector2(w - 6, -3), light, 2.0)
		&"trap":
			# A ring of steel jaws on a base plate.
			ci.draw_circle(c, short * 0.32, dark)
			for k in 8:
				var d := Vector2.RIGHT.rotated(TAU * k / 8.0)
				ci.draw_line(c + d * short * 0.18, c + d * short * 0.32, light, 2.0)
			ci.draw_circle(c, short * 0.1, light)
		&"sprayer":
			# A tank on a post with a nozzle.
			ci.draw_circle(c, short * 0.24, light)
			ci.draw_circle(c, short * 0.12, Color(0.3, 0.75, 0.45) * tint)
			ci.draw_line(c, c + Vector2(0, -short * 0.36), dark, 3.0)
			ci.draw_circle(c + Vector2(0, -short * 0.36), short * 0.06, dark)
		&"lab":
			# A bench with a flask and a microscope.
			ci.draw_rect(body.grow(-short * 0.14), light)
			var flask := c + Vector2(-short * 0.16, 0)
			ci.draw_colored_polygon(PackedVector2Array([flask + Vector2(-short * 0.12, short * 0.16), flask + Vector2(short * 0.12, short * 0.16), flask + Vector2(short * 0.04, -short * 0.06), flask + Vector2(-short * 0.04, -short * 0.06)]), Color(0.45, 0.85, 0.6) * tint)
			ci.draw_rect(Rect2(flask + Vector2(-short * 0.04, -short * 0.18), Vector2(short * 0.08, short * 0.12)), dark)
			ci.draw_circle(c + Vector2(short * 0.18, short * 0.05), short * 0.1, dark)
			ci.draw_line(c + Vector2(short * 0.18, short * 0.05), c + Vector2(short * 0.22, -short * 0.18), dark, 3.0)
		&"rail_signal":
			# A mast with a lamp housing (TrainView lights the lamp).
			ci.draw_rect(Rect2(c + Vector2(-2, -2), Vector2(4, short * 0.42)), dark)
			ci.draw_circle(c - Vector2(0, short * 0.08), short * 0.26, Color(0.12, 0.12, 0.13) * tint)
			ci.draw_arc(c - Vector2(0, short * 0.08), short * 0.26, 0, TAU, 20, light, 2.5)
		&"train_station":
			# A platform sign: a post with a blue board and a white stripe.
			ci.draw_rect(Rect2(c + Vector2(-2, -2), Vector2(4, short * 0.4)), dark)
			ci.draw_rect(Rect2(c - Vector2(short * 0.36, short * 0.3), Vector2(short * 0.72, short * 0.34)), light)
			ci.draw_line(c - Vector2(short * 0.28, short * 0.13), c + Vector2(short * 0.28, -short * 0.13), Color(1, 1, 1, 0.9 * tint.a), 2.0)
		&"sprinkler":
			# A post with a spinning head.
			ci.draw_circle(c, short * 0.22, light)
			ci.draw_line(c - Vector2(short * 0.3, 0), c + Vector2(short * 0.3, 0), dark, 2.0)
			ci.draw_circle(c, short * 0.08, dark)
		_:
			pass

	if def.fluid_ports:
		# Pipe stubs: fluid in at the back edge, out at the front edge.
		var half := body.size * 0.5
		var reach := absf(fwd.x) * half.x + absf(fwd.y) * half.y
		var stub := Color(0.55, 0.58, 0.62) * tint
		ci.draw_line(c - fwd * (reach - 4.0), c - fwd * (reach + 2.0), stub.darkened(0.3), 9.0)
		ci.draw_line(c - fwd * (reach - 4.0), c - fwd * (reach + 2.0), stub, 6.0)
		ci.draw_line(c + fwd * (reach - 4.0), c + fwd * (reach + 2.0), stub.darkened(0.3), 9.0)
		ci.draw_line(c + fwd * (reach - 4.0), c + fwd * (reach + 2.0), Color(0.45, 0.7, 0.95) * tint, 6.0)
		if def.side_fluid_in:
			# The second inlet on the right side, in pale grey (steam, wash water).
			var right := Vector2(BuildingDef.right_of(facing))
			var rreach := absf(right.x) * half.x + absf(right.y) * half.y
			ci.draw_line(c + right * (rreach - 4.0), c + right * (rreach + 2.0), stub.darkened(0.3), 9.0)
			ci.draw_line(c + right * (rreach - 4.0), c + right * (rreach + 2.0), Color(0.88, 0.9, 0.94) * tint, 6.0)
		if def.side_fluid_port:
			# The co-product outlet on the left side, in amber.
			var left := Vector2(BuildingDef.left_of(facing))
			var side_reach := absf(left.x) * half.x + absf(left.y) * half.y
			ci.draw_line(c + left * (side_reach - 4.0), c + left * (side_reach + 2.0), stub.darkened(0.3), 9.0)
			ci.draw_line(c + left * (side_reach - 4.0), c + left * (side_reach + 2.0), Color(0.95, 0.72, 0.3) * tint, 6.0)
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
## lighter side rails, and a faint line between the two lanes. Rectangles
## only, so thousands of belts batch into a few draw calls.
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
		ci.draw_rect(Rect2(bed.position.x, c.y - 0.5, bed.size.x, 1.0), Color(1, 1, 1, 0.08 * color.a))
	else:
		ci.draw_rect(Rect2(bed.position.x, bed.position.y, w, bed.size.y), rail)
		ci.draw_rect(Rect2(bed.end.x - w, bed.position.y, w, bed.size.y), rail)
		ci.draw_rect(Rect2(c.x - 0.5, bed.position.y, 1.0, bed.size.y), Color(1, 1, 1, 0.08 * color.a))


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


## The fixed part of an inserter: a small round plate with a pointer to
## the drop side.
static func draw_inserter_base(ci: CanvasItem, rect: Rect2, facing: int, color: Color) -> void:
	var c := rect.get_center()
	var r := rect.size.x * 0.28
	ci.draw_circle(c + Vector2(1.5, 2), r, SHADOW * Color(1, 1, 1, color.a))
	ci.draw_circle(c, r, color.darkened(0.45))
	ci.draw_circle(c, r - 2.0, Color(0.30, 0.30, 0.32, color.a))
	var fwd := Vector2(Facing.to_vector(facing))
	var side := Vector2(-fwd.y, fwd.x)
	var tip := c + fwd * (rect.size.x * 0.48)
	var back := tip - fwd * 5.0
	ci.draw_colored_polygon(PackedVector2Array([tip, back + side * 4.0, back - side * 4.0]), color.darkened(0.2))


## Where an inserter at `tile` takes from (amber, behind) and drops to
## (green arrow, in front), so its direction is clear at a glance.
static func draw_inserter_flow(ci: CanvasItem, tile: Vector2i, facing: int, zoom: float) -> void:
	var ts := float(TileGrid.TILE_SIZE)
	var fwd := Facing.to_vector(facing)
	var w := 2.0 / zoom
	var from := Rect2(TileGrid.tile_to_world(tile - fwd), Vector2(ts, ts)).grow(-3.0)
	var to := Rect2(TileGrid.tile_to_world(tile + fwd), Vector2(ts, ts)).grow(-3.0)
	ci.draw_rect(from, FLOW_FROM * Color(1, 1, 1, 0.25))
	ci.draw_rect(from, FLOW_FROM, false, w)
	ci.draw_rect(to, FLOW_TO * Color(1, 1, 1, 0.25))
	ci.draw_rect(to, FLOW_TO, false, w)
	var a := from.get_center()
	var b := to.get_center()
	var dir := Vector2(fwd)
	var side := dir.orthogonal()
	ci.draw_line(a, b - dir * 7.0, FLOW_TO, 3.0 / zoom)
	ci.draw_colored_polygon(PackedVector2Array([b + dir * 3.0, b - dir * 9.0 + side * 6.0, b - dir * 9.0 - side * 6.0]), FLOW_TO)


## The inserter's arm, `t` of the way (0..1) from the pick-up side to the
## drop side, swinging round clockwise, with `item` in its hand if any.
static func draw_inserter_arm(ci: CanvasItem, center: Vector2, facing: int, t: float, color: Color, item: ItemDef, tile_px: float) -> void:
	var back := -Vector2(Facing.to_vector(facing))
	var dir := back.rotated(PI * t)
	var reach := tile_px * 0.78
	var elbow := center + dir * reach * 0.5 + dir.orthogonal() * 3.0
	var hand := center + dir * reach
	ci.draw_line(center, elbow, color.darkened(0.25), 4.0)
	ci.draw_line(elbow, hand, color, 3.0)
	ci.draw_circle(center, 3.5, color.darkened(0.35))
	ci.draw_circle(elbow, 2.0, color.darkened(0.35))
	if item:
		ItemIcons.draw_item(ci, item, hand, 5.0)
	else:
		ci.draw_circle(hand, 2.2, color.darkened(0.4))


## A splitter: two belt beds side by side with a housing bar across the middle.
static func draw_splitter(ci: CanvasItem, rect: Rect2, facing: int, color: Color) -> void:
	var fwd := Vector2(Facing.to_vector(facing))
	var across := Vector2(absf(fwd.y), absf(fwd.x))
	var tile := rect.size.x if across.x > 0 else rect.size.y
	tile *= 0.5
	for i in 2:
		var pos := rect.position + across * tile * i
		var r := Rect2(pos, Vector2(tile, tile))
		draw_belt(ci, r, facing, color)
	var along := Vector2(absf(fwd.x), absf(fwd.y))
	var bar_size := across * (rect.size - Vector2(2, 2)) + along * 10.0
	var bar := Rect2(rect.get_center() - bar_size * 0.5, bar_size)
	_box.corner_radius_top_left = 4
	_box.corner_radius_top_right = 4
	_box.corner_radius_bottom_left = 4
	_box.corner_radius_bottom_right = 4
	_box.border_width_left = 2
	_box.border_width_top = 2
	_box.border_width_right = 2
	_box.border_width_bottom = 2
	_box.bg_color = Color(0.85, 0.66, 0.22, color.a)
	_box.border_color = Color(0.45, 0.33, 0.10, color.a)
	ci.draw_style_box(_box, bar)
	draw_chevron(ci, rect.get_center(), facing, Color(0.25, 0.18, 0.05, color.a), 7.0)


## A pipe tile: a joint in the middle and a thick band to each connected
## side (`mask` has a bit per Facing). With no connections, a short stub.
static func draw_pipe(ci: CanvasItem, rect: Rect2, mask: int, color: Color) -> void:
	var c := rect.get_center()
	var half := rect.size.x * 0.5
	var w := rect.size.x * 0.34
	var dark := color.darkened(0.35)
	for f in 4:
		if mask & (1 << f):
			var d := Vector2(Facing.to_vector(f))
			ci.draw_line(c + Vector2(2, 3), c + d * half + Vector2(2, 3), SHADOW, w)
	for f in 4:
		if mask & (1 << f):
			var d := Vector2(Facing.to_vector(f))
			ci.draw_line(c, c + d * half, dark, w + 3.0)
			ci.draw_line(c, c + d * half, color, w)
			# A flange where pipes meet.
			var side := Vector2(-d.y, d.x)
			ci.draw_line(c + d * (half - 2) - side * (w * 0.5 + 2), c + d * (half - 2) + side * (w * 0.5 + 2), dark, 3.0)
	ci.draw_circle(c + Vector2(2, 3), w * 0.75, SHADOW)
	ci.draw_circle(c, w * 0.75, dark)
	ci.draw_circle(c, w * 0.75 - 1.5, color)


## A trench tile: a dug channel toward each connected side (`mask`, a bit per
## Facing: trenches and open water), with water in it when `wet`.
static func draw_trench(ci: CanvasItem, rect: Rect2, mask: int, wet: bool, color: Color) -> void:
	var c := rect.get_center()
	var half := rect.size.x * 0.5
	var w := rect.size.x * 0.42
	var bank := color.darkened(0.25)
	var water := Color(0.30, 0.55, 0.80) if wet else color.darkened(0.45)
	for f in 4:
		if mask & (1 << f):
			var d := Vector2(Facing.to_vector(f))
			ci.draw_line(c, c + d * half, bank, w + 6.0)
	ci.draw_circle(c, (w + 6.0) * 0.5, bank)
	for f in 4:
		if mask & (1 << f):
			var d := Vector2(Facing.to_vector(f))
			ci.draw_line(c, c + d * half, water, w)
	ci.draw_circle(c, w * 0.5, water)


## A road tile: asphalt edge to edge, with a dashed centre line toward each
## connected side (`mask` has a bit per Facing).
static func draw_road(ci: CanvasItem, rect: Rect2, mask: int, color: Color) -> void:
	ci.draw_rect(rect, color)
	ci.draw_rect(rect.grow(-1.0), color.lightened(0.05))
	var c := rect.get_center()
	var half := rect.size.x * 0.5
	var line := Color(0.92, 0.85, 0.45, 0.85 * color.a)
	if mask == 0:
		ci.draw_circle(c, 2.0, line)
	for f in 4:
		if mask & (1 << f):
			var d := Vector2(Facing.to_vector(f))
			ci.draw_line(c + d * half * 0.15, c + d * half * 0.65, line, 2.0)


## Rail gauge (distance between the two rails) as a fraction of a tile.
const RAIL_GAUGE := 0.42
const RAIL_STEEL := Color(0.72, 0.74, 0.78)


## A rail tile. Every pair of linked sides (`mask`, a bit per Facing) is a
## way through: opposite sides a straight, sides at right angles a curve
## round the corner between them. No links: a short straight.
static func draw_rail(ci: CanvasItem, rect: Rect2, mask: int, color: Color) -> void:
	var sides: Array[int] = []
	for f in 4:
		if mask & (1 << f):
			sides.append(f)
	if sides.is_empty():
		sides = [Facing.WEST, Facing.EAST]
	elif sides.size() == 1:
		sides.append((sides[0] + 2) % 4)  # A dead end draws as a straight stub.
	var ties := color
	var steel := RAIL_STEEL * Color(1, 1, 1, color.a)
	# Sleepers first, under both pairs, then the steel on top.
	for pass_i in 2:
		for i in sides.size():
			for j in range(i + 1, sides.size()):
				_rail_piece(ci, rect, sides[i], sides[j], ties, steel, pass_i == 0)
	if mask != 0 and sides.size() == 2 and (mask & (mask - 1)) == 0:
		# Buffer stop at a dead end.
		var d := Vector2(Facing.to_vector(sides[1]))
		var c := rect.get_center() + d * rect.size.x * 0.3
		var side := Vector2(-d.y, d.x)
		ci.draw_line(c - side * rect.size.x * 0.3, c + side * rect.size.x * 0.3, Color(0.85, 0.2, 0.15) * Color(1, 1, 1, color.a), 4.0)


static func _rail_piece(ci: CanvasItem, rect: Rect2, a: int, b: int, ties: Color, steel: Color, sleepers: bool) -> void:
	var ts := rect.size.x
	var c := rect.get_center()
	var da := Vector2(Facing.to_vector(a))
	var db := Vector2(Facing.to_vector(b))
	var g := ts * RAIL_GAUGE * 0.5
	if da == -db:
		var side := Vector2(-da.y, da.x)
		if sleepers:
			for k in 3:
				var p := c + da * ts * (-0.33 + 0.33 * k)
				ci.draw_line(p - side * (g + 4), p + side * (g + 4), ties, 4.0)
		else:
			for s in [-1, 1]:
				ci.draw_line(c - da * ts * 0.5 + side * g * s, c + da * ts * 0.5 + side * g * s, steel, 2.0)
		return
	# A curve round the corner between sides a and b: a quarter circle
	# centred on that corner of the tile, from one edge midpoint to the other.
	var corner := c + (da + db) * ts * 0.5
	var a0 := (c + da * ts * 0.5 - corner).angle()
	var a_end := a0 + angle_difference(a0, (c + db * ts * 0.5 - corner).angle())
	var r := ts * 0.5
	if sleepers:
		for k in 3:
			var dir := Vector2.from_angle(lerpf(a0, a_end, (k + 0.5) / 3.0))
			ci.draw_line(corner + dir * (r - g - 4), corner + dir * (r + g + 4), ties, 4.0)
	else:
		ci.draw_arc(corner, r - g, a0, a_end, 12, steel, 2.0)
		ci.draw_arc(corner, r + g, a0, a_end, 12, steel, 2.0)


## One train car centred on `at`, pointing along `f` (unit vector).
## `cargo` (wagons) shows the first few items on its deck.
static func draw_car(ci: CanvasItem, def: BuildingDef, at: Vector2, f: Vector2, tile_px: float, tint: Color, cargo: Inventory) -> void:
	var side := Vector2(-f.y, f.x)
	var half_len := tile_px * (TrainSystem.CAR_LENGTH * 0.5 - 0.1)
	var half_w := tile_px * 0.34
	var col := def.color * tint
	var dark := def.color.darkened(0.4) * tint
	var shadow := Color(0, 0, 0, 0.25 * tint.a)
	var corners := func(c: Vector2, hl: float, hw: float) -> PackedVector2Array:
		return PackedVector2Array([c + f * hl + side * hw, c + f * hl - side * hw, c - f * hl - side * hw, c - f * hl + side * hw])
	ci.draw_colored_polygon(corners.call(at + Vector2(3, 4), half_len, half_w), shadow)
	ci.draw_colored_polygon(corners.call(at, half_len + 1.5, half_w + 1.5), dark)
	ci.draw_colored_polygon(corners.call(at, half_len, half_w), col)
	if def.train_part == &"locomotive":
		# Long boiler ahead, cab behind, chimney at the front.
		ci.draw_colored_polygon(corners.call(at - f * half_len * 0.55, half_len * 0.4, half_w * 0.9), Color(0.2, 0.2, 0.22) * tint)
		ci.draw_colored_polygon(corners.call(at + f * half_len * 0.2, half_len * 0.6, half_w * 0.55), col.lightened(0.2))
		ci.draw_circle(at + f * half_len * 0.7, half_w * 0.32, Color(0.15, 0.15, 0.15) * tint)
		ci.draw_line(at + f * half_len + side * half_w * 0.6, at + f * half_len - side * half_w * 0.6, Color(0.95, 0.85, 0.4) * tint, 3.0)
	else:
		# Planked sides and the cargo on top.
		for k in 3:
			var p := at + f * half_len * (-0.6 + 0.6 * k)
			ci.draw_line(p + side * half_w, p - side * half_w, dark, 1.5)
		if cargo:
			var items := cargo.summary()
			for k in mini(items.size(), 4):
				var item: ItemDef = items[k][0]
				ItemIcons.draw_item(ci, item, at + f * half_len * (-0.66 + 0.44 * k), half_w * 0.55)


## A fence tile: a post in the middle and rails to each neighbouring fence
## (`mask`, a bit per Facing). Alone, just a post.
static func draw_fence(ci: CanvasItem, rect: Rect2, mask: int, color: Color) -> void:
	var c := rect.get_center()
	var half := rect.size.x * 0.5
	var dark := color.darkened(0.35)
	for f in 4:
		if mask & (1 << f):
			var d := Vector2(Facing.to_vector(f))
			var side := Vector2(-d.y, d.x)
			for k in [-1, 1]:
				ci.draw_line(c + side * 3.0 * k + Vector2(1, 2), c + d * half + side * 3.0 * k + Vector2(1, 2), Color(0, 0, 0, 0.25 * color.a), 2.5)
				ci.draw_line(c + side * 3.0 * k, c + d * half + side * 3.0 * k, color, 2.5)
	ci.draw_rect(Rect2(c - Vector2(4, 4) + Vector2(1, 2), Vector2(8, 8)), Color(0, 0, 0, 0.25 * color.a))
	ci.draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), dark)
	ci.draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), color)
