class_name TruckView
extends Node2D
## Draws trucks driving along the roads: a cab and a cargo bed, turned the
## way they drive, with the colours of their first few cargo items showing
## on the bed.

const CAB := Color(0.82, 0.30, 0.22)
const BED := Color(0.35, 0.32, 0.28)
const SHADOW := Color(0, 0, 0, 0.25)

var _world: World


## Starts drawing `world`'s trucks.
func setup(world: World) -> void:
	_world = world


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	var ts := float(TileGrid.TILE_SIZE)
	for t in _world.trucks.trucks:
		var f := t.heading.normalized() if t.heading != Vector2.ZERO else Vector2.RIGHT
		var side := Vector2(-f.y, f.x)
		# Drive on the right-hand side of the road.
		var at := t.position + side * ts * 0.12
		var length := ts * 1.15
		var width := ts * 0.55
		var back := at - f * length * 0.5
		_box(back + Vector2(2, 3), f, side, length, width, SHADOW)
		_box(back - f * 1.0, f, side, length * 0.68 + 2.0, width + 2.0, BED.darkened(0.4))
		_box(back, f, side, length * 0.68, width, BED)
		_box(back + f * length * 0.7 - f * 1.0, f, side, length * 0.3 + 2.0, width + 2.0, CAB.darkened(0.4))
		_box(back + f * length * 0.7, f, side, length * 0.3, width, CAB)
		# Windscreen.
		var ws := back + f * length * 0.92
		draw_line(ws - side * width * 0.35, ws + side * width * 0.35, Color(0.7, 0.85, 0.95), 2.5)
		var summary := t.cargo.summary()
		for k in mini(summary.size(), 3):
			var item: ItemDef = summary[k][0]
			ItemIcons.draw_item(self, item, back + f * length * (0.14 + 0.2 * k), width * 0.36)


## A rectangle of `length` along `f` and `width` across, starting at `start`.
func _box(start: Vector2, f: Vector2, side: Vector2, length: float, width: float, color: Color) -> void:
	var hw := side * width * 0.5
	draw_colored_polygon(PackedVector2Array([start - hw, start + f * length - hw, start + f * length + hw, start + hw]), color)
