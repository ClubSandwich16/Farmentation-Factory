class_name AchievementsPanel
extends PanelContainer
## Lists every achievement, earned ones ticked. Opened from Settings.

var _world: World
var _list: VBoxContainer
var _head: Label


## Builds the panel for `world`. Starts hidden.
func setup(world: World) -> void:
	_world = world
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(440, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	_head = Label.new()
	_head.add_theme_font_size_override("font_size", 20)
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_head)
	var close := Button.new()
	close.text = "✕"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(hide)
	head.add_child(close)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	box.add_child(_list)


## Shows the panel with up-to-date ticks.
func open() -> void:
	for c in _list.get_children():
		c.queue_free()
	var ach := _world.achievements
	_head.text = "Achievements  %d / %d" % [ach.unlocked.size(), ach.all.size()]
	for a in ach.all:
		var got := ach.unlocked.has(a.id)
		var line := Label.new()
		line.text = "%s  %s — %s" % ["✓" if got else "·", a.title, a.description]
		line.modulate = Color.WHITE if got else Color(1, 1, 1, 0.45)
		_list.add_child(line)
	show()
	move_to_front()
	reset_size()
