class_name StoppedPanel
extends PanelContainer
## The stopped-machines list (X): every machine that has stood still for a
## few seconds, grouped by building and reason (from `MachineReport`), the
## most urgent first. "Show" moves the camera to the next machine of a group
## and flashes it; walking snaps the camera back to the farmer. Updates once
## a second while open.

## Emitted when the player asks to see machine `b`.
signal show_requested(b: PlacedBuilding)

## Badge colour for each `MachineSystem.Idle` kind (as on the machines).
const KIND_COLOURS := {
	MachineSystem.Idle.CONTAMINATED: Color(0.45, 0.75, 0.2),
	MachineSystem.Idle.NO_POWER: Color(0.95, 0.78, 0.2),
	MachineSystem.Idle.BACKED_UP: Color(0.9, 0.25, 0.2),
	MachineSystem.Idle.STARVED: Color(0.55, 0.7, 0.95),
	MachineSystem.Idle.NO_RECIPE: Color(0.7, 0.7, 0.7),
}
## A word for each kind, shown before the reason.
const KIND_WORDS := {
	MachineSystem.Idle.CONTAMINATED: "Contaminated",
	MachineSystem.Idle.NO_POWER: "No power",
	MachineSystem.Idle.BACKED_UP: "Backed up",
	MachineSystem.Idle.STARVED: "Starved",
	MachineSystem.Idle.NO_RECIPE: "No recipe",
}

var _world: World
var _list: VBoxContainer
var _scroll: ScrollContainer
var _empty: Label
var _clock := 0.0
## Group key → how many times "Show" was pressed (cycles through its machines).
var _shown := {}


## Builds the panel for `world`. Starts hidden.
func setup(world: World) -> void:
	_world = world
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	grow_vertical = Control.GROW_DIRECTION_BOTH
	offset_left = 16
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
	title.text = "Stopped machines"
	title.add_theme_font_size_override("font_size", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "✕"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(hide)
	head.add_child(close)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(420, 60)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_empty = Label.new()
	_empty.text = "Every machine is working."
	_empty.modulate = Color(1, 1, 1, 0.7)
	_list.add_child(_empty)
	var note := Label.new()
	note.text = "Machines that stood still %d s or more. Show: jump there (walk to come back)." % (MachineReport.STOPPED_AFTER_TICKS / SimClock.TICK_RATE)
	note.modulate = Color(1, 1, 1, 0.6)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 420
	box.add_child(note)


## Opens or closes the panel.
func toggle() -> void:
	visible = not visible
	if visible:
		refresh()
		move_to_front()


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	if _clock >= 1.0:
		_clock = 0.0
		refresh()


## Rebuilds the list from the machines as they are now.
func refresh() -> void:
	if _world == null:
		return
	for c in _list.get_children():
		if c != _empty:
			_list.remove_child(c)
			c.queue_free()
	var groups := MachineReport.stopped(_world)
	_empty.visible = groups.is_empty()
	for g in groups:
		_list.add_child(_row(g))
	# Grow with the list, up to a scrolling height.
	_scroll.custom_minimum_size.y = clampf(groups.size() * 72.0, 30.0, 380.0)
	reset_size()


func _row(g: MachineReport.Group) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var dot := ColorRect.new()
	dot.color = KIND_COLOURS.get(g.kind, Color.WHITE)
	dot.custom_minimum_size = Vector2(10, 10)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dot)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	var name_label := Label.new()
	name_label.text = "%s  ·  %s" % [MachineReport.heading(g), KIND_WORDS.get(g.kind, "")]
	text.add_child(name_label)
	var why := Label.new()
	why.text = g.reason
	why.modulate = Color(1, 1, 1, 0.7)
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.custom_minimum_size.x = 300
	text.add_child(why)
	var show_button := Button.new()
	show_button.text = "Show"
	show_button.focus_mode = Control.FOCUS_NONE
	show_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	show_button.tooltip_text = "Move the camera to it" if g.count() == 1 else "Move the camera to the next one (%d in all)" % g.count()
	show_button.pressed.connect(_show.bind(g))
	row.add_child(show_button)
	return row


func _show(g: MachineReport.Group) -> void:
	var key := "%s|%s" % [g.def.id, g.reason]
	var n: int = _shown.get(key, 0)
	_shown[key] = n + 1
	var b := g.buildings[n % g.count()]
	if _world.buildings.buildings.get(b.uid) == b:
		show_requested.emit(b)
