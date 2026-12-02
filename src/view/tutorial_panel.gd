class_name TutorialPanel
extends PanelContainer
## Shows the current tutorial step on the left of the screen: what to do,
## how far along it is, and buttons to hide or skip the tutorial.

var _world: World
var _count: Label
var _title: Label
var _text: Label
var _progress: Label
var _done: Button
var _body: VBoxContainer
var _hide: Button
var _elapsed := 0.0
## Panels the card steps aside for (placed to their right while they're open).
var avoid: Array[Control] = []

const HOME := Vector2(16, 200)


## Starts following `world`'s tutorial.
func setup(world: World) -> void:
	_world = world
	position = HOME
	custom_minimum_size = Vector2(340, 0)
	size = Vector2(340, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	_count = Label.new()
	_count.add_theme_color_override("font_color", Color(0.95, 0.8, 0.4))
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_count)
	_hide = _button("Hide", _toggle_body)
	head.add_child(_hide)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 6)
	box.add_child(_body)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 18)
	_body.add_child(_title)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(320, 0)
	_body.add_child(_text)
	_progress = Label.new()
	_progress.add_theme_color_override("font_color", Color(0.7, 0.9, 0.6))
	_body.add_child(_progress)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	_done = _button("Done", func() -> void: _world.tutorial.advance())
	row.add_child(_done)
	var skip := _button("Skip tutorial", func() -> void: _world.tutorial.skip())
	skip.tooltip_text = "Settings (F1) can start it again"
	row.add_child(skip)
	world.tutorial.changed.connect(_refresh)
	_refresh()


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b


func _toggle_body() -> void:
	_body.visible = not _body.visible
	_hide.text = "Hide" if _body.visible else "Show"
	reset_size()


func _process(delta: float) -> void:
	_step_aside()
	_elapsed += delta
	if _elapsed < 0.25 or not visible:
		return
	_elapsed = 0.0
	_update_progress()


## Moves the card right of any open panel it would cover, else back home.
func _step_aside() -> void:
	var x := HOME.x
	var card := Rect2(HOME, size)
	for c in avoid:
		if c.visible and c.get_global_rect().intersects(card):
			x = maxf(x, c.get_global_rect().end.x + 12.0)
	position = Vector2(x, HOME.y)


func _refresh() -> void:
	var t := _world.tutorial
	var s := t.current()
	visible = s != null and GameLaunch.started
	if s == null:
		return
	_count.text = "Tutorial · step %d of %d" % [t.index + 1, t.steps.size()]
	_title.text = s.title
	_text.text = s.text
	_done.visible = s.goal == &"end"
	_update_progress()
	reset_size()


func _update_progress() -> void:
	var s := _world.tutorial.current()
	if s == null:
		return
	_progress.visible = s.goal != &"end"
	_progress.text = "%d / %d" % [mini(_world.tutorial.progress(_world), s.amount), s.amount]
