class_name CraftingPanel
extends PanelContainer
## Hand crafting (E): a panel on the left listing what the farmer can craft
## by hand. Click a recipe to queue one, right-click to queue five. The
## queue shows below with the current craft's progress; click a queued
## craft to cancel it and get the ingredients back.

var _world: World
var _list: VBoxContainer
var _queue_label: Label
var _bar: ProgressBar
var _queue_box: HFlowContainer
var _buttons: Dictionary[RecipeDef, Button] = {}


## Builds the panel for `world`. Starts hidden.
func setup(world: World) -> void:
	_world = world
	# Top left, under the debug readout and clear of the inventory bar.
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(16, 160)
	custom_minimum_size = Vector2(320, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "Hand crafting"
	title.add_theme_font_size_override("font_size", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "✕"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(hide)
	head.add_child(close)
	var hint := Label.new()
	hint.text = "Click: craft 1 · Right-click: craft 5\nHands work at half a workbench's speed."
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))
	box.add_child(hint)
	_list = VBoxContainer.new()
	box.add_child(_list)
	for r in world.data.hand_recipes():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 34)
		b.gui_input.connect(_on_recipe_input.bind(r))
		_list.add_child(b)
		_buttons[r] = b
	_queue_label = Label.new()
	_queue_label.add_theme_font_size_override("font_size", 14)
	box.add_child(_queue_label)
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 8)
	box.add_child(_bar)
	_queue_box = HFlowContainer.new()
	box.add_child(_queue_box)
	world.player.queue_changed.connect(_rebuild_queue)
	_rebuild_queue()
	hide()


## Opens or closes the panel.
func toggle() -> void:
	visible = not visible


func _process(_delta: float) -> void:
	if not visible or _world == null:
		return
	var p := _world.player
	for r: RecipeDef in _buttons:
		var n := p.can_craft_count(r)
		var b := _buttons[r]
		b.text = "%s   %s" % [r.display_name, _describe(r)] + ("" if n > 0 else "   (need more)")
		b.modulate = Color.WHITE if n > 0 else Color(1, 1, 1, 0.5)
		b.tooltip_text = "Can make %d now. %.1f s each by hand." % [n, _world.player.my_craft_ticks(r) * SimClock.TICK_SECONDS]
	_bar.value = p.craft_fraction()
	_bar.visible = not p.queue.is_empty()


func _describe(r: RecipeDef) -> String:
	var ins := PackedStringArray()
	for a in r.inputs:
		ins.append(a.describe())
	var outs := PackedStringArray()
	for a in r.outputs:
		outs.append(a.describe())
	return "%s → %s" % [" + ".join(ins), " + ".join(outs)]


func _on_recipe_input(event: InputEvent, r: RecipeDef) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_world.player.queue_craft(r, 1)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_world.player.queue_craft(r, 5)
		accept_event()


func _rebuild_queue() -> void:
	for c in _queue_box.get_children():
		c.queue_free()
	var q := _world.player.queue
	_queue_label.text = "Queue: empty" if q.is_empty() else "Queue (%d) · click one to cancel" % q.size()
	for i in q.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.text = q[i].display_name
		b.tooltip_text = "Cancel and get the ingredients back"
		b.pressed.connect(func() -> void: _world.player.cancel_craft(i))
		_queue_box.add_child(b)
