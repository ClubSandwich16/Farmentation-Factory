class_name PocketsHud
extends Control
## The inventory bar: what the farmer carries, as a grid of slots (bottom
## left), each showing the item's colour and how many. Drag a stack onto an
## open building's slots to put it in (or Shift+click it); drag a building's
## stack here to take it.

const SLOT := 34.0
const GAP := 4.0
const COLUMNS := 10
const BG := Color(0.1, 0.1, 0.1, 0.55)
const EDGE := Color(1, 1, 1, 0.12)

var _world: World
## The building info panel, for Shift+click and drops.
var panel: InfoPanel


## Starts showing `world`'s pockets.
func setup(world: World) -> void:
	_world = world
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fit()
	position = Vector2(16, get_viewport_rect().size.y - size.y - 140)


## Sizes the bar to the number of pocket slots (upgrades add rows).
func _fit() -> void:
	var rows := ceili(_world.pockets.size() / float(COLUMNS))
	custom_minimum_size = Vector2(COLUMNS * (SLOT + GAP), rows * (SLOT + GAP) + 18)
	size = custom_minimum_size


func _process(_delta: float) -> void:
	if _world:
		if size.y != ceili(_world.pockets.size() / float(COLUMNS)) * (SLOT + GAP) + 18:
			_fit()
		position.y = get_viewport_rect().size.y - size.y - 140
		queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	var font := get_theme_default_font()
	draw_string(font, Vector2(0, 12), "Inventory  (E: craft)", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))
	var inv := _world.pockets
	for i in inv.size():
		@warning_ignore("integer_division")
		var r := Rect2(Vector2((i % COLUMNS) * (SLOT + GAP), 18 + (i / COLUMNS) * (SLOT + GAP)), Vector2(SLOT, SLOT))
		draw_rect(r, BG)
		draw_rect(r, EDGE, false, 1.0)
		var item := inv.items[i]
		if item == null:
			continue
		ItemIcons.draw_item(self, item, r.get_center() - Vector2(0, 3), 9.0)
		draw_string(font, r.position + Vector2(2, SLOT - 3), str(inv.counts[i]), HORIZONTAL_ALIGNMENT_RIGHT, SLOT - 4, 12, Color.WHITE)


func _slot_at(pos: Vector2) -> int:
	var col := floori(pos.x / (SLOT + GAP))
	var row := floori((pos.y - 18) / (SLOT + GAP))
	var i := row * COLUMNS + col
	if pos.y < 18 or col < 0 or col >= COLUMNS or i >= _world.pockets.size():
		return -1
	return i


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and mb.shift_pressed:
		var i := _slot_at(mb.position)
		var b := panel.current() if panel else null
		if i >= 0 and b and _world.pockets.items[i]:
			Storage.move_into(b, _world.pockets, _world.pockets.items[i], _world.pockets.counts[i])
		accept_event()


func _get_drag_data(at_position: Vector2) -> Variant:
	var i := _slot_at(at_position)
	if i < 0 or _world.pockets.items[i] == null:
		return null
	var item := _world.pockets.items[i]
	set_drag_preview(SlotGrid.preview(item, _world.pockets.counts[i]))
	return {"source": "pockets", "item": item, "count": _world.pockets.counts[i]}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.get("source") == "building" and panel != null and panel.current() != null


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	Storage.move_out(panel.current(), data["role"], data["item"], data["count"], _world.pockets)
