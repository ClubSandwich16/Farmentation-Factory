class_name StatsPanel
extends PanelContainer
## The production panel (L): for every item and fluid the farm made or used
## lately, how many per minute were made and used, and the difference. Green
## means more is made than used (it piles up somewhere), red means more is
## used than made (a stock is running down). Over the last minute or the
## last ten minutes. Reads ProductionStats; updates twice a second while open.

const WINDOWS: Array[int] = [60, 600]
const GOOD := Color(0.55, 0.85, 0.5)
const BAD := Color(0.95, 0.5, 0.45)

var _world: World
var _grid: GridContainer
var _window := 60
var _buttons: Array[Button] = []
var _empty: Label
var _clock := 0.0


## Builds the panel for `world`. Starts hidden.
func setup(world: World) -> void:
	_world = world
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.13, 0.15, 0.94)
	bg.set_corner_radius_all(6)
	bg.set_content_margin_all(14)
	add_theme_stylebox_override("panel", bg)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "Production"
	title.add_theme_font_size_override("font_size", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	for secs in WINDOWS:
		var b := Button.new()
		b.text = "Last minute" if secs == 60 else "Last 10 minutes"
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_pick.bind(secs))
		head.add_child(b)
		_buttons.append(b)
	var close := Button.new()
	close.text = "✕"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(hide)
	head.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 28)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid)
	_empty = Label.new()
	_empty.text = "Nothing made yet. Machines, harvests and gathering show up here."
	_empty.modulate = Color(1, 1, 1, 0.7)
	box.add_child(_empty)
	var note := Label.new()
	note.text = "Per minute of game time. Net: green piles up, red runs down."
	note.modulate = Color(1, 1, 1, 0.6)
	box.add_child(note)
	_pick(60)


## Opens or closes the panel.
func toggle() -> void:
	visible = not visible
	if visible:
		refresh()
		move_to_front()


func _pick(secs: int) -> void:
	_window = secs
	for i in _buttons.size():
		_buttons[i].button_pressed = WINDOWS[i] == secs
	refresh()


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	if _clock >= 0.5:
		_clock = 0.0
		refresh()


## Rebuilds the table from the current figures.
func refresh() -> void:
	if _world == null:
		return
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var ids := _world.stats.ids(_window)
	_empty.visible = ids.is_empty()
	if ids.is_empty():
		return
	for h in ["", "Made / min", "Used / min", "Net"]:
		_grid.add_child(_cell(h, Color(1, 1, 1, 0.6)))
	for id in ids:
		var made := _world.stats.per_minute(id, _window)
		var used := _world.stats.per_minute(id, _window, false)
		_grid.add_child(_cell(display_name(_world.data, id)))
		_grid.add_child(_cell(_num(made)))
		_grid.add_child(_cell(_num(used)))
		var net := made - used
		_grid.add_child(_cell(("+" if net > 0.05 else "") + _num(net), GOOD if net > 0.05 else (BAD if net < -0.05 else Color.WHITE)))


## The name of an item or fluid id, as the player sees it.
static func display_name(data: GameData, id: StringName) -> String:
	var item := data.item(id)
	if item:
		return item.display_name
	var fluid := data.fluid(id)
	return fluid.display_name + " (fluid)" if fluid else String(id)


static func _num(v: float) -> String:
	if absf(v) < 0.05:
		return "0"
	return "%.1f" % v if absf(v) < 10.0 else "%d" % roundi(v)


static func _cell(text: String, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.modulate = color
	return l
