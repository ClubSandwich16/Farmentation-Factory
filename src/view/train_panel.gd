class_name TrainPanel
extends PanelContainer
## Panel for a train (click a train with nothing in hand): what it's made
## of, what it carries, its schedule, and Go / Stop.
##
## Schedule: each line is a station and a wait rule. Click the rule to cycle
## it (until full, until empty, until idle, for N seconds), ✕ to remove the
## line, and pick a station from "Add station" to add one. ▶ marks where the
## train is heading.

var _world: World
var _train: TrainSystem.Train
var _status: Label
var _cargo: Label
var _lines: VBoxContainer
var _add: OptionButton
var _go: Button
## What the schedule rows were built from, to rebuild them only on change.
var _shown := ""


## Builds the panel for `world`. Starts hidden.
func setup(world: World) -> void:
	_world = world
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	custom_minimum_size = Vector2(340, 0)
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
	_cargo = Label.new()
	_cargo.add_theme_font_size_override("font_size", 13)
	_cargo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_cargo)
	var sched_title := Label.new()
	sched_title.text = "Schedule"
	sched_title.add_theme_font_size_override("font_size", 16)
	box.add_child(sched_title)
	_lines = VBoxContainer.new()
	box.add_child(_lines)
	_add = OptionButton.new()
	_add.focus_mode = Control.FOCUS_NONE
	_add.item_selected.connect(_on_add)
	box.add_child(_add)
	_go = Button.new()
	_go.focus_mode = Control.FOCUS_NONE
	_go.pressed.connect(func() -> void:
		if _train:
			_world.trains.set_running(_train, not _train.running))
	box.add_child(_go)
	var hint := Label.new()
	hint.text = "Inserters load and unload wagons while the train stands still.\nRight-click a train to remove it."
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	box.add_child(hint)
	world.trains.trains_changed.connect(func() -> void:
		if _train and not _world.trains.trains.has(_train):
			close_panel())
	hide()


## Shows the panel for `t` (null closes it).
func open(t: TrainSystem.Train) -> void:
	_train = t
	_shown = ""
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
	var trains := _world.trains
	var locos := 0
	for c in t.cars:
		locos += 1 if c.def.train_part == &"locomotive" else 0
	_status.text = "%d locomotive(s), %d wagon(s)\n%s" % [locos, t.cars.size() - locos, trains.status(t)]
	var lines := PackedStringArray()
	var n := 0
	for c in t.cars:
		if c.cargo:
			n += 1
			var parts := PackedStringArray()
			for pair: Array in c.cargo.inventory.summary():
				parts.append("%s × %d" % [pair[0].display_name, pair[1]])
			lines.append("Wagon %d: %s" % [n, "empty" if parts.is_empty() else ", ".join(parts)])
	_cargo.text = "\n".join(lines)
	_go.text = "Stop" if t.running else ("Go (follow the schedule)" if not t.schedule.is_empty() else "Go")
	_go.disabled = locos == 0
	# Rebuild the schedule rows only when something about them changed.
	var key := "%d|%d|%s" % [t.current, trains.stations().size(), str(t.schedule.map(func(s: TrainSystem.Stop) -> String: return "%d:%d:%d" % [s.station_uid, s.wait, s.seconds]))]
	if key != _shown:
		_shown = key
		_rebuild()


func _rebuild() -> void:
	for c in _lines.get_children():
		c.queue_free()
	var t := _train
	var trains := _world.trains
	if t.schedule.is_empty():
		var none := Label.new()
		none.text = "No stations yet: the train just runs along the track."
		none.add_theme_font_size_override("font_size", 13)
		_lines.add_child(none)
	for i in t.schedule.size():
		var stop := t.schedule[i]
		var row := HBoxContainer.new()
		_lines.add_child(row)
		var name := Label.new()
		var st := trains.station_of(stop)
		name.text = ("▶ " if i == t.current else "    ") + (trains.station_name(st) if st else "(removed)")
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name)
		var wait := Button.new()
		wait.focus_mode = Control.FOCUS_NONE
		wait.text = "Wait " + stop.wait_text()
		wait.tooltip_text = "Click to change how long the train waits here"
		wait.pressed.connect(_cycle_wait.bind(stop))
		if st and st.def.goods_yard:
			wait.text = "Leaves when unloaded"
			wait.tooltip_text = "The buyer takes what its contract needs; then the train heads on"
			wait.disabled = true
		row.add_child(wait)
		var del := Button.new()
		del.focus_mode = Control.FOCUS_NONE
		del.text = "✕"
		del.pressed.connect(func() -> void: trains.remove_stop(t, i))
		row.add_child(del)
	_add.clear()
	_add.add_item("Add station…")
	for st in trains.stations():
		_add.add_item(trains.station_name(st))
		_add.set_item_metadata(_add.item_count - 1, st.uid)
	_add.select(0)


## Next wait rule: until full → until empty → idle → 5 s → 10 s → 30 s → 60 s → until full.
func _cycle_wait(stop: TrainSystem.Stop) -> void:
	if stop.wait == TrainSystem.Wait.TIME:
		var i := TrainSystem.WAIT_TIMES.find(stop.seconds)
		if i >= 0 and i < TrainSystem.WAIT_TIMES.size() - 1:
			stop.seconds = TrainSystem.WAIT_TIMES[i + 1]
		else:
			stop.wait = TrainSystem.Wait.FULL
	elif stop.wait == TrainSystem.Wait.IDLE:
		stop.wait = TrainSystem.Wait.TIME
		stop.seconds = TrainSystem.WAIT_TIMES[0]
	else:
		stop.wait = (stop.wait + 1) as TrainSystem.Wait


func _on_add(index: int) -> void:
	if index <= 0 or _train == null:
		return
	var st: PlacedBuilding = _world.buildings.buildings.get(_add.get_item_metadata(index))
	if st:
		_world.trains.add_stop(_train, st)
