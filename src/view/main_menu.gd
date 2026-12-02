class_name MainMenu
extends Control
## The title screen, shown over a freshly generated world when the game
## starts: Continue (the quick-save), New game (seed and difficulty),
## Settings and Quit. Starting or continuing reloads the main scene with the
## chosen options (GameLaunch).

## Emitted when the Settings button is pressed.
signal settings_requested

var _panel: VBoxContainer
var _new_game: VBoxContainer
var _seed: LineEdit
var _levels: Array[Button] = []
var _difficulty := ThreatSystem.NORMAL
var _tutorial: CheckBox


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.05, 0.03, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(420, 0)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	var title := Label.new()
	title.text = "Farmentation Factory"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.45))
	box.add_child(title)
	var tag := Label.new()
	tag.text = "From a wild field to an agro-industrial empire"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 14)
	tag.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	box.add_child(tag)

	_panel = VBoxContainer.new()
	_panel.add_theme_constant_override("separation", 8)
	box.add_child(_panel)
	var has_save := FileAccess.file_exists(SaveGame.QUICKSAVE_PATH)
	var cont := _button("Continue", _on_continue)
	cont.disabled = not has_save
	cont.tooltip_text = "Load your quick-save" if has_save else "No saved game yet (Cmd+S saves in game)"
	_button("New game", _show_new_game)
	_button("Settings", func() -> void: settings_requested.emit())
	_button("Quit", func() -> void: get_tree().quit())

	_new_game = VBoxContainer.new()
	_new_game.add_theme_constant_override("separation", 8)
	_new_game.hide()
	box.add_child(_new_game)
	var seed_label := Label.new()
	seed_label.text = "World seed (blank for a random world)"
	_new_game.add_child(seed_label)
	_seed = LineEdit.new()
	_seed.placeholder_text = "e.g. 42, or any word"
	_new_game.add_child(_seed)
	var diff_label := Label.new()
	diff_label.text = "Difficulty"
	_new_game.add_child(diff_label)
	var row := HBoxContainer.new()
	_new_game.add_child(row)
	for i in ThreatSystem.LEVELS.size():
		var b := Button.new()
		b.text = ThreatSystem.LEVEL_NAMES[i]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(96, 32)
		b.pressed.connect(_pick_difficulty.bind(ThreatSystem.LEVELS[i]))
		row.add_child(b)
		_levels.append(b)
	_pick_difficulty(ThreatSystem.NORMAL)
	_tutorial = CheckBox.new()
	_tutorial.text = "Tutorial (recommended for your first game)"
	_tutorial.button_pressed = true
	_new_game.add_child(_tutorial)
	var start := Button.new()
	start.text = "Start"
	start.custom_minimum_size = Vector2(0, 40)
	start.pressed.connect(_on_start)
	_new_game.add_child(start)
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(func() -> void:
		_new_game.hide()
		_panel.show())
	_new_game.add_child(back)


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(action)
	_panel.add_child(b)
	return b


func _show_new_game() -> void:
	_panel.hide()
	_new_game.show()
	_seed.grab_focus()


func _pick_difficulty(level: float) -> void:
	_difficulty = level
	for i in _levels.size():
		_levels[i].set_pressed_no_signal(is_equal_approx(ThreatSystem.LEVELS[i], level))


func _on_start() -> void:
	GameLaunch.started = true
	GameLaunch.seed_value = GameLaunch.seed_from_text(_seed.text)
	GameLaunch.difficulty = _difficulty
	GameLaunch.tutorial = _tutorial.button_pressed
	GameLaunch.load_save = false
	get_tree().reload_current_scene()


func _on_continue() -> void:
	GameLaunch.started = true
	GameLaunch.load_save = true
	get_tree().reload_current_scene()
