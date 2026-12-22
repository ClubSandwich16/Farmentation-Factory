class_name CropView
extends Node2D
## Draws crops on fields: four plants per tile that grow taller and change
## colour stage by stage. Redraws only when a crop changes stage.

var _crops: CropSystem


## Starts drawing `crops`.
func setup(crops: CropSystem) -> void:
	_crops = crops
	_crops.changed.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	if _crops == null:
		return
	var ts := float(TileGrid.TILE_SIZE)
	for tile: Vector2i in _crops.crops:
		var c: Array = _crops.crops[tile]
		var crop: CropDef = c[0]
		var stage := CropSystem.stage_of(c[1])
		var color := crop.stage_colors[stage]
		var height := ts * crop.ripe_height * (0.25 + 0.75 * float(stage) / (CropSystem.STAGES - 1))
		var origin := TileGrid.tile_to_world(tile)
		for k in 4:
			@warning_ignore("integer_division")
			var base := origin + Vector2(ts * (0.3 + 0.4 * (k % 2)), ts * (0.45 + 0.4 * (k / 2)))
			_draw_plant(crop, stage, base, height, color)


func _draw_plant(crop: CropDef, stage: int, base: Vector2, height: float, color: Color) -> void:
	var top := base - Vector2(0, height)
	var dark := color.darkened(0.3)
	draw_line(base, top, dark, 1.5)
	if stage == 0:
		draw_circle(top, 2.0, color)
		return
	# Two leaves halfway up.
	var mid := base.lerp(top, 0.5)
	draw_line(mid, mid + Vector2(-3.5, -2.5), color, 1.5)
	draw_line(mid, mid + Vector2(3.5, -2.5), color, 1.5)
	if crop.id == &"soybean":
		# A low bush: round leaf clusters, and pods once ripe.
		for k in 3:
			var leaf := base.lerp(top, 0.35 + 0.3 * k) + Vector2((k - 1) * 3.0, 0)
			draw_circle(leaf, 2.2 + stage * 0.4, color)
		if stage == CropSystem.STAGES - 1:
			for k in 3:
				var pod := base.lerp(top, 0.3 + 0.25 * k) + Vector2(3.0 - k * 2.5, 1.0)
				draw_rect(Rect2(pod - Vector2(0.8, 2.0), Vector2(1.6, 4.0)), Color(0.55, 0.45, 0.22))
	elif crop.id == &"canola":
		# Branching stems; a cloud of small yellow flowers, then thin brown pods.
		for k in 3:
			var tip := top + Vector2((k - 1) * 3.0, abs(k - 1) * 2.0)
			draw_line(mid, tip, dark, 1.0)
			if stage == 2:
				draw_circle(tip, 2.4, Color(0.98, 0.86, 0.2))
			elif stage == CropSystem.STAGES - 1:
				draw_line(tip, tip + Vector2((k - 1) * 1.5, -3.0), Color(0.5, 0.4, 0.22), 1.2)
	elif crop.id == &"sunflower":
		# A tall stalk with broad leaves; the head opens yellow, then turns brown and nods.
		var leaf_at := base.lerp(top, 0.3)
		draw_circle(leaf_at + Vector2(-2.5, -1.0), 2.0, color)
		draw_circle(leaf_at + Vector2(2.5, -1.0), 2.0, color)
		if stage == 2:
			for k in 8:
				var a := TAU * k / 8.0
				draw_circle(top + Vector2(cos(a), sin(a)) * 2.6, 1.3, Color(0.98, 0.8, 0.15))
			draw_circle(top, 1.8, Color(0.4, 0.26, 0.12))
		elif stage == CropSystem.STAGES - 1:
			var head := top + Vector2(2.0, 1.5)
			draw_line(top, head, dark, 1.5)
			draw_circle(head, 2.8, Color(0.86, 0.66, 0.16))
			draw_circle(head, 2.2, Color(0.34, 0.22, 0.12))
	elif crop.id == &"potato":
		# A bushy mound of leaflets; small white-and-yellow flowers when nearly
		# ready, and once ripe the tops yellow and a tuber peeks out of the soil.
		for k in 4:
			var leaf := base.lerp(top, 0.3 + 0.2 * (k % 2)) + Vector2((k - 1.5) * 2.8, 0)
			draw_circle(leaf, 2.0 + stage * 0.45, color)
		if stage == 2:
			for k in 3:
				var fl := top + Vector2((k - 1) * 2.6, absf(k - 1) * 1.5)
				draw_circle(fl, 1.3, Color(0.97, 0.96, 0.92))
				draw_circle(fl, 0.5, Color(0.98, 0.82, 0.2))
		elif stage == CropSystem.STAGES - 1:
			draw_circle(base + Vector2(2.5, 1.2), 2.2, Color(0.62, 0.46, 0.3))
			draw_circle(base + Vector2(2.0, 0.7), 0.6, Color(0.82, 0.68, 0.5))
	elif crop.id == &"sugar_beet":
		# A low rosette of broad, glossy leaves; once ripe the pale shoulder of
		# the root shows at the soil line.
		for k in 5:
			var a := -PI * 0.5 + (k - 2) * 0.55
			var tip := base + Vector2.from_angle(a) * height * 1.1
			draw_line(base, tip, dark, 1.0)
			draw_circle(base.lerp(tip, 0.7), 1.6 + stage * 0.45, color)
		if stage == CropSystem.STAGES - 1:
			draw_circle(base + Vector2(0, 1.0), 2.6, Color(0.92, 0.88, 0.74))
			draw_circle(base + Vector2(-0.8, 0.2), 0.9, Color(0.98, 0.96, 0.88))
	elif crop.id == &"corn":
		if stage >= 2:
			draw_line(top, top + Vector2(-2.5, 3), color, 1.5)
			draw_line(top, top + Vector2(2.5, 3), color, 1.5)
		if stage == CropSystem.STAGES - 1:
			# Ripe: a yellow cob on the stalk.
			var cob := base.lerp(top, 0.62) + Vector2(2.5, 0)
			draw_rect(Rect2(cob - Vector2(1.5, 3), Vector2(3, 6)), Color(0.98, 0.82, 0.22))
	else:
		# Wheat: an ear at the top that fattens and turns gold.
		var ear := 1.5 + stage * 0.7
		draw_rect(Rect2(top - Vector2(ear * 0.6, ear * 1.6), Vector2(ear * 1.2, ear * 2.2)), color)
