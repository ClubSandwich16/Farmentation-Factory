class_name BuildToolbar
extends Control
## The building menu at the bottom of the screen: tabs for each building
## category (Tab / Shift+Tab or click to switch), the buildings in the
## current tab (keys 1-9 or click), the hoe and planter, and a hint line.

@export var controller: BuildController

const HINT_IDLE := "WASD  walk   ·   %s  build   ·   Tab  next tab   ·   H  hoe   ·   P  plant   ·   E  craft   ·   Click a building  details   ·   Hold on trees/stone  gather"
const HINT_PLANT := "Planting %s   ·   Click/drag on fields  plant   ·   P / R  switch crop   ·   Q / Esc  done"
const HINT_HOE := "Hoe   ·   Click/drag  till fields   ·   Right-click  untill   ·   O  soil overlay   ·   Q / Esc  done"
const HINT_AREA := "Copy an area   ·   Drag over buildings  copy them   ·   Q / Esc  cancel"
const HINT_BLUEPRINT := "Blueprint: %s   ·   Click  build   ·   R  turn   ·   Q / Esc  done   ·   Ctrl/Cmd+V  pick up again"
const HINT_BUILDING := "%s   ·   Click/drag  place   ·   R  rotate   ·   Right-click  remove   ·   Q / Esc  done"

var _data: GameData
## Set by Main: greys out buildings that need research.
var research: ResearchSystem
var _tab := 0
var _tab_buttons: Array[Button] = []
var _row: HBoxContainer
var _buttons: Array[Button] = []
var _defs: Array[BuildingDef] = []
var _hint: Label
var _hoe_button: Button
var _plant_button: Button


## Builds the menu for the buildings in `data`.
func setup(data: GameData) -> void:
	_data = data
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# Stay centred if a row is ever wider than the window, so it can't push the
	# tabs off the right edge.
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.offset_bottom = -14
	column.add_theme_constant_override("separation", 6)
	add_child(column)

	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_hint.add_theme_font_size_override("font_size", 14)
	column.add_child(_hint)

	var tabs := HBoxContainer.new()
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 3)
	column.add_child(tabs)
	for i in GameData.CATEGORIES.size():
		# Sized so all 18 tabs fit across a 1600 px wide window.
		var t := _make_button(GameData.CATEGORIES[i][1], Vector2(78, 28))
		t.alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.add_theme_font_size_override("font_size", 12)
		t.pressed.connect(set_tab.bind(i))
		tabs.add_child(t)
		_tab_buttons.append(t)

	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 16)
	column.add_child(bar)
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", 6)
	bar.add_child(_row)

	var tools := HBoxContainer.new()
	tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools.add_theme_constant_override("separation", 6)
	bar.add_child(tools)
	_hoe_button = _make_button("H  Hoe", Vector2(90, 40))
	_hoe_button.tooltip_text = "Till ground into farm fields (click or drag)"
	_hoe_button.icon = _swatch(Color(0.45, 0.31, 0.18))
	_hoe_button.pressed.connect(func() -> void: controller.set_hoe(not controller.hoe))
	tools.add_child(_hoe_button)
	_plant_button = _make_button("P  Plant", Vector2(120, 40))
	_plant_button.tooltip_text = "Plant seeds on fields (click or drag). P or R switches crop."
	_plant_button.pressed.connect(func() -> void:
		if controller.planter:
			controller.set_planter(null)
		else:
			controller.next_crop())
	tools.add_child(_plant_button)

	controller.selection_changed.connect(_on_selection_changed)
	controller.hoe_changed.connect(func(_on: bool) -> void: _on_selection_changed(controller.selected))
	controller.planter_changed.connect(func(_c: CropDef) -> void: _on_selection_changed(controller.selected))
	controller.blueprint_changed.connect(func() -> void: _on_selection_changed(controller.selected))
	set_tab(0)


## Redraws the current tab (after research unlocks something).
func refresh() -> void:
	set_tab(_tab)


## Shows tab `i` (wrapping round) and makes its buildings the number-key list.
func set_tab(i: int) -> void:
	_tab = posmod(i, GameData.CATEGORIES.size())
	for k in _tab_buttons.size():
		_tab_buttons[k].set_pressed_no_signal(k == _tab)
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	_defs = _data.buildings_in(GameData.CATEGORIES[_tab][0])
	controller.quick_list = _defs
	for k in _defs.size():
		var def := _defs[k]
		var b := _make_button("%s  %s  $%d" % [_key_name(k), def.display_name, def.price], Vector2(120, 40))
		if _defs.size() > 8:
			# A full tab: smaller text so all ten buttons and the hoe and planter fit.
			b.add_theme_font_size_override("font_size", 12)
		b.icon = _swatch(def.color)
		var tip := PackedStringArray(["%s (%dx%d)  ·  costs $%d (refunded when removed)" % [def.display_name, def.size.x, def.size.y, def.price]])
		if research and not research.is_building_unlocked(def):
			b.modulate = Color(1, 1, 1, 0.4)
			b.text = "%s  🔒 %s  $%d" % [_key_name(k), def.display_name, def.price]
			tip.append("Needs research: %s (T)" % research.gate_of_building(def).display_name)
		for r in _data.recipes_for(def):
			tip.append(r.describe())
		b.tooltip_text = "\n".join(tip)
		b.pressed.connect(controller.select_index.bind(k))
		_row.add_child(b)
		_buttons.append(b)
	_on_selection_changed(controller.selected)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu_next_tab"):
		set_tab(_tab + (-1 if (event as InputEventKey).shift_pressed else 1))
		get_viewport().set_input_as_handled()


func _on_selection_changed(def: BuildingDef) -> void:
	if def and not _defs.has(def):
		# Picked from the world with the pipette (Q): show its tab.
		for i in GameData.CATEGORIES.size():
			if GameData.CATEGORIES[i][0] == def.category:
				set_tab(i)  # Calls back here with the def now in the row.
				return
	for i in _buttons.size():
		_buttons[i].set_pressed_no_signal(_defs[i] == def)
	_hoe_button.set_pressed_no_signal(controller.hoe)
	_plant_button.set_pressed_no_signal(controller.planter != null)
	_plant_button.text = "P  Plant" + (": " + controller.planter.display_name if controller.planter else "")
	if controller.selecting_area:
		_hint.text = HINT_AREA
	elif controller.blueprint:
		_hint.text = HINT_BLUEPRINT % controller.blueprint.describe()
	elif controller.planter:
		_hint.text = HINT_PLANT % controller.planter.display_name
	elif controller.hoe:
		_hint.text = HINT_HOE
	elif def:
		var setting := controller.pipette_text()
		_hint.text = HINT_BUILDING % (def.display_name + ("" if setting == "" else " (%s)" % setting))
	else:
		_hint.text = HINT_IDLE % ("1–%d" % _buttons.size() if _buttons.size() <= 9 else "1–9, 0")


static func _make_button(text: String, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	# No keyboard focus, so arrow keys keep panning the camera.
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b


## A small square of colour used as a button icon until real icons exist.
static func _swatch(color: Color) -> Texture2D:
	var img := Image.create(14, 14, false, Image.FORMAT_RGBA8)
	img.fill(color)
	return ImageTexture.create_from_image(img)


## The key that picks button `k` (0-based): 1–9, then 0 for the tenth.
static func _key_name(k: int) -> String:
	return "0" if k == 9 else str(k + 1)
