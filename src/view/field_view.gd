class_name FieldView
extends Node2D
## Draws tilled fields as brown soil with furrows; wetter soil is darker.
## Fields don't move, so this only redraws when the fields change.

const DRY := Color(0.58, 0.42, 0.26)
const WET := Color(0.33, 0.22, 0.13)
const FURROW := Color(0, 0, 0, 0.16)

var _fields: FieldGrid


## Starts drawing `fields`.
func setup(fields: FieldGrid) -> void:
	_fields = fields
	_fields.changed.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	if _fields == null:
		return
	var ts := float(TileGrid.TILE_SIZE)
	for tile: Vector2i in _fields.fields:
		var soil := _fields.fields[tile]
		var r := Rect2(TileGrid.tile_to_world(tile), Vector2(ts, ts))
		draw_rect(r, DRY.lerp(WET, soil.y))
		for k in 3:
			draw_rect(Rect2(r.position.x + 2, r.position.y + 6 + k * 9, ts - 4, 3), FURROW)
