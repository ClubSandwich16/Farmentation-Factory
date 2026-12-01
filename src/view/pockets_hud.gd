class_name PocketsHud
extends Control
## The inventory bar: the farmer's pockets as a grid of slots (bottom left),
## each showing the item's colour and how many. Stands in for the player
## inventory until the player character arrives in M3.

const SLOT := 34.0
const GAP := 4.0
const COLUMNS := 10
const BG := Color(0.1, 0.1, 0.1, 0.55)
const EDGE := Color(1, 1, 1, 0.12)

var _world: World


## Starts showing `world`'s pockets.
func setup(world: World) -> void:
	_world = world
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rows := ceili(world.pockets.size() / float(COLUMNS))
	custom_minimum_size = Vector2(COLUMNS * (SLOT + GAP), rows * (SLOT + GAP) + 18)
	size = custom_minimum_size
	position = Vector2(16, get_viewport_rect().size.y - size.y - 140)


func _process(_delta: float) -> void:
	if _world:
		position.y = get_viewport_rect().size.y - size.y - 140
		queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	var font := get_theme_default_font()
	draw_string(font, Vector2(0, 12), "Pockets", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))
	var inv := _world.pockets
	for i in inv.size():
		@warning_ignore("integer_division")
		var r := Rect2(Vector2((i % COLUMNS) * (SLOT + GAP), 18 + (i / COLUMNS) * (SLOT + GAP)), Vector2(SLOT, SLOT))
		draw_rect(r, BG)
		draw_rect(r, EDGE, false, 1.0)
		var item := inv.items[i]
		if item == null:
			continue
		BuildingPainter.draw_item_disc(self, r.get_center() - Vector2(0, 3), item.color, 8.0)
		draw_string(font, r.position + Vector2(2, SLOT - 3), str(inv.counts[i]), HORIZONTAL_ALIGNMENT_RIGHT, SLOT - 4, 12, Color.WHITE)
