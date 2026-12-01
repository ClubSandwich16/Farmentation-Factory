class_name TrainPanel
extends PanelContainer
## Panel for a train (click a train with nothing in hand): what it's made
## of, what it carries, and Go / Stop.

var _world: World
var _train: TrainSystem.Train
var _status: Label
var _go: Button


## Builds the panel for `world`. Starts hidden.
func setup(world: World) -> void:
	_world = world
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	custom_minimum_size = Vector2(320, 0)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -16
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "Train"
	title.add_theme_font_size_override("font_size", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "✕"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(close_panel)
	head.add_child(close)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 14)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)
	_go = Button.new()
	_go.focus_mode = Control.FOCUS_NONE
	_go.pressed.connect(func() -> void:
		if _train:
			_world.trains.set_running(_train, not _train.running))
	box.add_child(_go)
	world.trains.trains_changed.connect(func() -> void:
		if _train and not _world.trains.trains.has(_train):
			close_panel())
	hide()


## Shows the panel for `t` (null closes it).
func open(t: TrainSystem.Train) -> void:
	_train = t
	visible = t != null


## Hides the panel.
func close_panel() -> void:
	_train = null
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("build_clear"):
		close_panel()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not visible or _train == null:
		return
	var t := _train
	var lines := PackedStringArray()
	var locos := 0
	for c in t.cars:
		locos += 1 if c.def.train_part == &"locomotive" else 0
	lines.append("%d locomotive(s), %d wagon(s)" % [locos, t.cars.size() - locos])
	if locos == 0:
		lines.append("No locomotive: it can't move. Put one on the rail ahead of the wagons.")
	elif t.speed > 0.0:
		lines.append("Moving at %.1f tiles/s" % t.speed)
	elif t.running:
		lines.append("Stopped: end of the line or a train ahead")
	else:
		lines.append("Stopped")
	for i in t.cars.size():
		var c := t.cars[i]
		if c.cargo:
			var parts := PackedStringArray()
			for pair: Array in c.cargo.inventory.summary():
				parts.append("%s × %d" % [pair[0].display_name, pair[1]])
			lines.append("Wagon %d: %s" % [i + 1, "empty" if parts.is_empty() else ", ".join(parts)])
	lines.append("Inserters load and unload wagons while the train stands still.")
	lines.append("Right-click the train to remove it.")
	_status.text = "\n".join(lines)
	_go.text = "Stop" if t.running else "Go"
	_go.disabled = locos == 0
