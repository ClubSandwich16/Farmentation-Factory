class_name BuildToolbar
extends Control
## Bottom-of-screen bar with one button per building, plus a one-line hint.
## Clicking a button does the same as pressing its number key.

@export var controller: BuildController

const HINT_IDLE := "1–%d  build   ·   H  hoe   ·   P  plant   ·   Click ripe crops  harvest   ·   O  soil   ·   Right-click  remove"
const HINT_PLANT := "Planting %s   ·   Click/drag on fields  plant   ·   P / R  switch crop   ·   Q / Esc  done"
const HINT_HOE := "Hoe   ·   Click/drag  till fields   ·   Right-click  untill   ·   O  soil overlay   ·   Q / Esc  done"
const HINT_BUILDING := "%s   ·   Click/drag  place   ·   R  rotate   ·   Right-click  remove   ·   Q / Esc  done"

var _buttons: Array[Button] = []
var _defs: Array[BuildingDef] = []
var _hint: Label
var _hoe_button: Button
var _plant_button: Button


## Builds one button per building in `data`.
func setup(data: GameData) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.offset_bottom = -14
	column.add_theme_constant_override("separation", 8)
	add_child(column)

	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_hint.add_theme_font_size_override("font_size", 14)
	column.add_child(_hint)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	column.add_child(row)

	for i in data.buildings.size():
		var def := data.buildings[i]
		var b := Button.new()
		b.text = "%d  %s" % [i + 1, def.display_name]
		b.toggle_mode = true
		# No keyboard focus, so arrow keys keep panning the camera.
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(120, 40)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.icon = _swatch(def.color)
		var tip := PackedStringArray(["%s (%dx%d)" % [def.display_name, def.size.x, def.size.y]])
		for r in data.recipes_for(def):
			tip.append(r.describe())
		b.tooltip_text = "\n".join(tip)
		b.pressed.connect(controller.select_index.bind(i))
		row.add_child(b)
		_buttons.append(b)
		_defs.append(def)

	_hoe_button = Button.new()
	_hoe_button.text = "H  Hoe"
	_hoe_button.toggle_mode = true
	_hoe_button.focus_mode = Control.FOCUS_NONE
	_hoe_button.custom_minimum_size = Vector2(90, 40)
	_hoe_button.tooltip_text = "Till ground into farm fields (click or drag)"
	_hoe_button.icon = _swatch(Color(0.45, 0.31, 0.18))
	_hoe_button.pressed.connect(func() -> void: controller.set_hoe(not controller.hoe))
	row.add_child(_hoe_button)
	controller.hoe_changed.connect(func(_on: bool) -> void: _on_selection_changed(controller.selected))
	_plant_button = Button.new()
	_plant_button.toggle_mode = true
	_plant_button.focus_mode = Control.FOCUS_NONE
	_plant_button.custom_minimum_size = Vector2(110, 40)
	_plant_button.tooltip_text = "Plant seeds on fields (click or drag). P or R switches crop."
	_plant_button.pressed.connect(func() -> void:
		if controller.planter:
			controller.set_planter(null)
		else:
			controller.next_crop())
	row.add_child(_plant_button)
	controller.planter_changed.connect(func(_c: CropDef) -> void: _on_selection_changed(controller.selected))
	controller.selection_changed.connect(_on_selection_changed)
	_on_selection_changed(controller.selected)


func _on_selection_changed(def: BuildingDef) -> void:
	for i in _buttons.size():
		_buttons[i].set_pressed_no_signal(_defs[i] == def)
	_hoe_button.set_pressed_no_signal(controller.hoe)
	_plant_button.set_pressed_no_signal(controller.planter != null)
	_plant_button.text = "P  Plant" + (": " + controller.planter.display_name if controller.planter else "")
	if controller.planter:
		_hint.text = HINT_PLANT % controller.planter.display_name
	elif controller.hoe:
		_hint.text = HINT_HOE
	elif def:
		_hint.text = HINT_BUILDING % def.display_name
	else:
		_hint.text = HINT_IDLE % _buttons.size()


## A small square of colour used as a button icon until real icons exist.
static func _swatch(color: Color) -> Texture2D:
	var img := Image.create(14, 14, false, Image.FORMAT_RGBA8)
	img.fill(color)
	return ImageTexture.create_from_image(img)
