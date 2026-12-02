class_name SettingsPanel
extends PanelContainer
## Game settings (F1, or the ⚙ button by the map): difficulty, i.e. how hard
## nature pushes back. Off / Cozy / Normal / Harsh, and each kind of threat
## (pests, wildlife, contamination) can be switched off on its own (saved
## with the game); and sound and music volume (kept on this computer).

const BLURBS: Array[String] = [
	"Off: no pests, no wildlife, no contamination. Just build.",
	"Cozy: threats are rare and gentle.",
	"Normal: pests love monoculture, animals raid big farms, wet tanks need cleaning.",
	"Harsh: all of it, much more often.",
]

var _world: World
var _levels: Array[Button] = []
var _blurb: Label
var _kinds: Dictionary[StringName, CheckBox] = {}
var _menu_button: Button

## Emitted by the Achievements button.
signal achievements_requested


## Builds the panel for `world` and `sound`. Starts hidden.
func setup(world: World, sound: SoundBoard = null) -> void:
	_world = world
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(460, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "Settings"
	title.add_theme_font_size_override("font_size", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "✕"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(hide)
	head.add_child(close)
	var sub := Label.new()
	sub.text = "Difficulty (threats from nature)"
	sub.add_theme_font_size_override("font_size", 15)
	box.add_child(sub)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	for i in ThreatSystem.LEVELS.size():
		var b := Button.new()
		b.text = ThreatSystem.LEVEL_NAMES[i]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(100, 34)
		b.pressed.connect(func() -> void: _world.threats.set_level(ThreatSystem.LEVELS[i]))
		row.add_child(b)
		_levels.append(b)
	_blurb = Label.new()
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_blurb.add_theme_font_size_override("font_size", 13)
	box.add_child(_blurb)
	for pair: Array in [[&"pests", "Pests in crops"], [&"wildlife", "Wildlife raiding fields"], [&"contamination", "Contamination in wet-mill machines"]]:
		var cb := CheckBox.new()
		cb.text = pair[1]
		cb.focus_mode = Control.FOCUS_NONE
		var kind: StringName = pair[0]
		cb.toggled.connect(func(on: bool) -> void: _world.threats.set_kind(kind, on))
		box.add_child(cb)
		_kinds[kind] = cb
	if sound:
		var snd := Label.new()
		snd.text = "Sound"
		snd.add_theme_font_size_override("font_size", 15)
		box.add_child(snd)
		for pair: Array in [["Effects", true], ["Music", false]]:
			var row2 := HBoxContainer.new()
			box.add_child(row2)
			var lbl := Label.new()
			lbl.text = pair[0]
			lbl.custom_minimum_size = Vector2(80, 0)
			row2.add_child(lbl)
			var slider := HSlider.new()
			slider.min_value = 0.0
			slider.max_value = 1.0
			slider.step = 0.05
			slider.focus_mode = Control.FOCUS_NONE
			slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var is_sfx: bool = pair[1]
			slider.value = sound.sfx_volume if is_sfx else sound.music_volume
			slider.value_changed.connect(func(v: float) -> void:
				if is_sfx:
					sound.set_volumes(v, sound.music_volume)
					sound.play(&"pick")
				else:
					sound.set_volumes(sound.sfx_volume, v))
			row2.add_child(slider)
	var game_row := HBoxContainer.new()
	game_row.add_theme_constant_override("separation", 8)
	box.add_child(game_row)
	_menu_button = Button.new()
	_menu_button.text = "Main menu"
	_menu_button.tooltip_text = "Unsaved progress is lost: save first with Cmd+S"
	_menu_button.focus_mode = Control.FOCUS_NONE
	_menu_button.pressed.connect(func() -> void:
		GameLaunch.reset()
		get_tree().reload_current_scene())
	game_row.add_child(_menu_button)
	var quit := Button.new()
	quit.text = "Quit game"
	quit.tooltip_text = "Unsaved progress is lost: save first with Cmd+S"
	quit.focus_mode = Control.FOCUS_NONE
	quit.pressed.connect(func() -> void: get_tree().quit())
	game_row.add_child(quit)
	var tut := Button.new()
	tut.text = "Restart tutorial"
	tut.focus_mode = Control.FOCUS_NONE
	tut.pressed.connect(func() -> void:
		_world.tutorial.restart()
		hide())
	game_row.add_child(tut)
	var ach := Button.new()
	ach.text = "Achievements"
	ach.focus_mode = Control.FOCUS_NONE
	ach.pressed.connect(func() -> void:
		hide()
		achievements_requested.emit())
	game_row.add_child(ach)
	var note := Label.new()
	note.text = "Turning a threat off also clears it right away. Difficulty is saved with the game; volume stays on this computer."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	box.add_child(note)
	hide()


## Opens or closes the panel.
func toggle() -> void:
	visible = not visible


func _process(_delta: float) -> void:
	if not visible:
		return
	var th := _world.threats
	var name := th.level_name()
	for i in _levels.size():
		_levels[i].set_pressed_no_signal(ThreatSystem.LEVEL_NAMES[i] == name)
	_blurb.text = BLURBS[ThreatSystem.LEVEL_NAMES.find(name)]
	var off := not th.enabled()
	_kinds[&"pests"].set_pressed_no_signal(th.pests_on)
	_kinds[&"wildlife"].set_pressed_no_signal(th.wildlife_on)
	_kinds[&"contamination"].set_pressed_no_signal(th.contamination_on)
	for cb: CheckBox in _kinds.values():
		cb.disabled = off
	# From the title screen, "Main menu" makes no sense.
	_menu_button.visible = GameLaunch.started
