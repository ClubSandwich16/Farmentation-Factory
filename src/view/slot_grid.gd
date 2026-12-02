class_name SlotGrid
extends Control
## A building's inventory as a grid of slots in the info panel. Drag a stack
## to your pockets (or Shift+click it) to take it out; drag a stack from your
## pockets onto it to put it in (if the building takes that item by hand).

const SLOT := 34.0
const GAP := 4.0
const BG := Color(0.1, 0.1, 0.1, 0.55)
const EDGE := Color(1, 1, 1, 0.12)
const DROP_OK := Color(0.5, 1.0, 0.5, 0.6)

var world: World
var building: PlacedBuilding
## &"input", &"output" or &"store" (see Storage.inventory_of).
var role: StringName = &"store"
var columns := 8
var _hover_drop := false


## Shows `b`'s `p_role` inventory.
func show_for(p_world: World, b: PlacedBuilding, p_role: StringName) -> void:
	world = p_world
	building = b
	role = p_role
	var inv := _inv()
	var n := inv.size() if inv else 0
	columns = mini(8, maxi(1, n))
	var rows := ceili(n / float(columns))
	custom_minimum_size = Vector2(columns * (SLOT + GAP), rows * (SLOT + GAP))
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


func _inv() -> Inventory:
	return Storage.inventory_of(building, role) if building else null


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _slot_at(pos: Vector2) -> int:
	var inv := _inv()
	if inv == null:
		return -1
	var col := floori(pos.x / (SLOT + GAP))
	var row := floori(pos.y / (SLOT + GAP))
	var i := row * columns + col
	if col < 0 or col >= columns or row < 0 or i >= inv.size():
		return -1
	return i


func _draw() -> void:
	var inv := _inv()
	if inv == null:
		return
	var font := get_theme_default_font()
	for i in inv.size():
		@warning_ignore("integer_division")
		var r := Rect2(Vector2((i % columns) * (SLOT + GAP), (i / columns) * (SLOT + GAP)), Vector2(SLOT, SLOT))
		draw_rect(r, BG)
		draw_rect(r, DROP_OK if _hover_drop else EDGE, false, 2.0 if _hover_drop else 1.0)
		var item := inv.items[i]
		if item == null:
			continue
		ItemIcons.draw_item(self, item, r.get_center() - Vector2(0, 3), 9.0)
		draw_string(font, r.position + Vector2(2, SLOT - 3), str(inv.counts[i]), HORIZONTAL_ALIGNMENT_RIGHT, SLOT - 4, 12, Color.WHITE)


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and mb.shift_pressed:
		var i := _slot_at(mb.position)
		var inv := _inv()
		if i >= 0 and inv.items[i]:
			Storage.move_out(building, role, inv.items[i], inv.counts[i], world.pockets)
		accept_event()


func _get_drag_data(at_position: Vector2) -> Variant:
	var i := _slot_at(at_position)
	var inv := _inv()
	if i < 0 or inv.items[i] == null or building.def.contract_board:
		return null
	var data := {"source": "building", "role": role, "item": inv.items[i], "count": inv.counts[i]}
	set_drag_preview(SlotGrid.preview(inv.items[i], inv.counts[i]))
	return data


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var ok: bool = data is Dictionary and data.get("source") == "pockets" and role != &"output" \
			and Storage.hand_accepts(building, data.get("item"))
	_hover_drop = ok
	return ok


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_hover_drop = false
	Storage.move_into(building, world.pockets, data["item"], data["count"])


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		_hover_drop = false


## A little icon with a count that follows the mouse while dragging.
static func preview(item: ItemDef, count: int) -> Control:
	var c := _Preview.new()
	c.item = item
	c.count = count
	return c


class _Preview:
	extends Control
	var item: ItemDef
	var count := 0

	func _draw() -> void:
		draw_rect(Rect2(-17, -17, 34, 34), Color(0.1, 0.1, 0.1, 0.7))
		ItemIcons.draw_item(self, item, Vector2(0, -3), 9.0)
		draw_string(get_theme_default_font(), Vector2(-15, 14), str(count), HORIZONTAL_ALIGNMENT_RIGHT, 30, 12, Color.WHITE)
