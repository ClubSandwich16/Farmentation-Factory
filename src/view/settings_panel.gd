class_name SettingsPanel
extends PanelContainer
## Game settings (F1, or the ⚙ button by the map): difficulty, i.e. how hard
## nature pushes back. Off / Cozy / Normal / Harsh, and each kind of threat
## (pests, wildlife, contamination) can be switched off on its own. Saved
## with the game.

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


## Builds the panel for `world`, with a ⚙ button under `anchor_control`'s
## corner. Starts hidden.
func setup(world: World) -> void:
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
	var note := Label.new()
	note.text = "Turning something off also clears it right away. Settings are saved with the game."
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
