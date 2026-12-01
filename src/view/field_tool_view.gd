class_name FieldToolView
extends Node2D
## Draws the carts of seed drills and harvesters moving up and down their rows.

var _world: World


## Starts drawing the field carts of `world`.
func setup(world: World) -> void:
	_world = world


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	var ts := float(TileGrid.TILE_SIZE)
	for b: PlacedBuilding in _world.buildings.buildings.values():
		if b.def.field_tool == &"" or b.phase == FieldToolSystem.IDLE:
			continue
		var fwd := Vector2(Facing.to_vector(b.facing))
		var side := Vector2(-fwd.y, fwd.x)
		var c := TileGrid.tile_center(b.origin) + fwd * ts * FieldToolSystem.cart_tiles(b)
		# Tow bar back to the building, then a small cart with four wheels.
		draw_line(TileGrid.tile_center(b.origin), c, Color(0.25, 0.2, 0.15, 0.8), 2.0)
		var half := Vector2(absf(fwd.x), absf(fwd.y)) * 9.0 + Vector2(absf(side.x), absf(side.y)) * 7.0
		for sx in [-1.0, 1.0]:
			for fx in [-1.0, 1.0]:
				draw_circle(c + side * 7.5 * sx + fwd * 5.0 * fx, 2.2, Color(0.15, 0.15, 0.15))
		draw_rect(Rect2(c - half, half * 2.0), b.def.color.darkened(0.15))
		draw_rect(Rect2(c - half, half * 2.0), b.def.color.darkened(0.5), false, 1.5)
		var fill := b.inventory.total()
		if fill > 0:
			var item := b.inventory.first_item()
			for k in mini(fill, 4):
				draw_circle(c + side * (k - 1.5) * 3.0, 2.0, item.color)
