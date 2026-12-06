class_name ResearchPanel
extends PanelContainer
## Research (T): every technology with what it costs, what it unlocks and
## how far along it is. Click Research on an available one to make the labs
## work on it. Done ones are ticked; locked ones say what they need first.

var _world: World
var _list: VBoxContainer
var _hint: Label

const HINT := "Buy a technology with research points (RP, from contracts), or pick one and feed its items into\nLabs (Production tab) by hand or with a belt and chute. More labs research faster.   You have %d RP."
var _rows: Dictionary[StringName, Array] = {}


## Builds the panel for `world`. Starts hidden.
func setup(world: World) -> void:
	_world = world
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(640, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "Research"
	title.add_theme_font_size_override("font_size", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "✕"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(hide)
	head.add_child(close)
	var hint := Label.new()
	_hint = hint
	hint.text = "Buy a technology with research points (RP, from contracts), or pick one and feed its items into\nLabs (Production tab) by hand or with a belt and chute. More labs research faster.  You have %d RP." % _world.economy.points
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	box.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 460)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	for r in world.data.research:
		var row := VBoxContainer.new()
		_list.add_child(row)
		var top := HBoxContainer.new()
		row.add_child(top)
		var name := Label.new()
		name.add_theme_font_size_override("font_size", 16)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(name)
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(130, 0)
		btn.pressed.connect(_on_pick.bind(r))
		var buy := Button.new()
		buy.focus_mode = Control.FOCUS_NONE
		buy.custom_minimum_size = Vector2(130, 0)
		buy.pressed.connect(func() -> void: _world.research.buy(r, _world.economy))
		top.add_child(buy)
		top.add_child(btn)
		var info := Label.new()
		info.add_theme_font_size_override("font_size", 13)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.custom_minimum_size = Vector2(590, 0)
		row.add_child(info)
		var bar := ProgressBar.new()
		bar.max_value = 1.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 6)
		row.add_child(bar)
		_rows[r.id] = [name, btn, info, bar, buy]
	hide()


## Opens or closes the panel.
func toggle() -> void:
	visible = not visible


func _on_pick(r: ResearchDef) -> void:
	var rs := _world.research
	rs.set_current(null if rs.current == r else r)


func _process(_delta: float) -> void:
	if not visible:
		return
	var rs := _world.research
	_hint.text = HINT % _world.economy.points
	for r in _world.data.research:
		var parts: Array = _rows[r.id]
		var name: Label = parts[0]
		var btn: Button = parts[1]
		var info: Label = parts[2]
		var bar: ProgressBar = parts[3]
		var done := rs.done.has(r.id)
		name.text = ("✓ " if done else ("▶ " if rs.current == r else "")) + r.display_name
		var lines := PackedStringArray([r.description])
		var unlocks := PackedStringArray()
		for b in r.unlocks_buildings:
			unlocks.append(b.display_name)
		if not r.unlocks_recipes.is_empty():
			unlocks.append("%d recipes" % r.unlocks_recipes.size() if unlocks.is_empty() else "and %d recipes" % r.unlocks_recipes.size())
		lines.append("Unlocks: " + ", ".join(unlocks))
		if not r.grants.is_empty():
			var gives := PackedStringArray()
			for a in r.grants:
				gives.append("%d %s" % [a.amount, a.item.display_name])
			lines.append("Gives you: " + ", ".join(gives))
		if not done:
			var cost := PackedStringArray()
			for a in r.cost:
				cost.append("%s %d/%d" % [a.item.display_name, a.amount - rs.remaining(r, a.item), a.amount])
			lines.append("Needs: " + ", ".join(cost) + "  ·  %d lab-seconds" % roundi(r.time))
			var missing := PackedStringArray()
			for p: ResearchDef in r.prerequisites:
				if not rs.done.has(p.id):
					missing.append(p.display_name)
			if not missing.is_empty():
				lines.append("Research first: " + ", ".join(missing))
			if r.needs_contract and not _world.contracts.finished.has(r.needs_contract.id):
				lines.append("Opens with the contract: " + (r.needs_contract as ContractDef).title + "  (C)")
		info.text = "\n".join(lines)
		bar.value = rs.progress(r)
		bar.visible = not done and rs.progress(r) > 0.0
		btn.disabled = done or not rs.is_available(r)
		var buy: Button = parts[4]
		buy.visible = not done and r.points > 0
		buy.text = "Buy: %d RP" % r.points
		buy.disabled = not rs.is_available(r) or _world.economy.points < r.points
		btn.text = "Done" if done else ("Researching" if rs.current == r else "Research")
		name.modulate = Color(0.7, 1.0, 0.7) if done else (Color.WHITE if rs.is_available(r) else Color(1, 1, 1, 0.5))
