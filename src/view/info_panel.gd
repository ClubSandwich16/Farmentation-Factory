class_name InfoPanel
extends PanelContainer
## Panel on the right that opens when you click a building with nothing in
## hand. Shows what it's doing and what it holds, live, and lets you choose
## its recipe (machines), its item (item sources) or its crop (seed drills).
## Esc, the close button or clicking empty ground closes it.

var _world: World
var _building: PlacedBuilding
var _title: Label
var _status: Label
var _bar: ProgressBar
var _choices: GridContainer
var _choice_label: Label
var _action: Button
var _action2: Button
var _grids: VBoxContainer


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
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 18)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var close := Button.new()
	close.text = "✕"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(close_panel)
	head.add_child(close)
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 10)
	box.add_child(_bar)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 14)
	box.add_child(_status)
	_choice_label = Label.new()
	_choice_label.add_theme_font_size_override("font_size", 14)
	box.add_child(_choice_label)
	_choices = GridContainer.new()
	_choices.columns = 2
	box.add_child(_choices)
	_grids = VBoxContainer.new()
	_grids.add_theme_constant_override("separation", 4)
	box.add_child(_grids)
	_action = Button.new()
	_action.focus_mode = Control.FOCUS_NONE
	_action.pressed.connect(_on_action)
	box.add_child(_action)
	_action2 = Button.new()
	_action2.focus_mode = Control.FOCUS_NONE
	_action2.pressed.connect(_on_action2)
	box.add_child(_action2)
	hide()


func _lab_lines(b: PlacedBuilding) -> PackedStringArray:
	var out := PackedStringArray()
	var rs := _world.research
	if rs.current == null:
		out.append("Not researching anything. Press T to pick a technology.")
	else:
		out.append("Researching %s (%d%%)" % [rs.current.display_name, roundi(rs.progress(rs.current) * 100)])
		out.append("Working" if b.phase == 1 else "Waiting for items")
		var needs := PackedStringArray()
		for a in rs.current.cost:
			var left := rs.remaining(rs.current, a.item)
			if left > 0:
				needs.append("%s × %d" % [a.item.display_name, left])
		out.append("Still needs: " + ", ".join(needs))
	for pair: Array in b.inventory.summary():
		out.append("  Holding %s × %d" % [pair[0].display_name, pair[1]])
	return out


## The main button: hand items to a contract board, or add a truck at a stop.
func _on_action() -> void:
	var b := _building
	if b == null:
		return
	if b.machine and b.machine.contaminated:
		_world.threats.clean(b)
	elif b.def.contract_board:
		_world.contracts.deliver_from(_world.pockets)
	elif b.def.lab:
		for item_id: StringName in b.wanted.keys():
			var item := _world.data.item(item_id)
			while _world.pockets.count(item) > 0 and Storage.put(b, item):
				_world.pockets.remove(item, 1)
	elif b.def.truck_stop and not b.def.freight_depot:
		_world.trucks.add_truck(b)


## The second button: remove a truck from a stop.
func _on_action2() -> void:
	var b := _building
	if b and b.def.truck_stop:
		var ts := _world.trucks.trucks_of(b)
		if not ts.is_empty():
			_world.trucks.remove_truck(ts[-1])


## The building the panel shows, or null when closed.
func current() -> PlacedBuilding:
	return _building if visible else null


## Shows the panel for `b` (null closes it).
func open(b: PlacedBuilding) -> void:
	if b == null:
		close_panel()
		return
	_building = b
	_build_grids(b)
	_title.text = b.def.display_name
	for c in _choices.get_children():
		c.queue_free()
	var options := _options_for(b)
	_choice_label.text = options[0]
	_choice_label.visible = not options[1].is_empty()
	for opt: Array in options[1]:
		var btn := Button.new()
		btn.text = opt[0]
		btn.toggle_mode = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(150, 30)
		btn.pressed.connect(_choose.bind(opt[1]))
		btn.set_meta("value", opt[1])
		_choices.add_child(btn)
	show()
	_refresh()


## Hides the panel.
func close_panel() -> void:
	_building = null
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("build_clear"):
		close_panel()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible:
		_refresh()


## [heading, [[button text, value], ...]] of what can be chosen for `b`.
func _options_for(b: PlacedBuilding) -> Array:
	var out := []
	if b.machine:
		for r in _world.data.recipes_for(b.def):
			if _world.research.is_recipe_unlocked(r):
				out.append([r.display_name, r])
		return ["Recipe", out if out.size() > 1 else []]
	if b.def.item_source:
		for it in _world.data.items:
			out.append([it.display_name, it])
		return ["Makes", out]
	if b.def.field_tool == &"seed_drill":
		for c in _world.data.crops:
			out.append([c.display_name, c])
		return ["Plants", out]
	if b.def.airstrip:
		out.append(["Any open air order", &"any"])
		for t in _world.air.air_towns():
			out.append([t.display_name, t])
		return ["Planes from here fly to", out if out.size() > 1 else []]
	if b.def.truck_stop and not b.def.freight_depot:
		out.append(["Nowhere (wait)", &"none"])
		for st in _world.trucks.stops():
			if st != b:
				out.append([_world.trucks.stop_name(st), st])
		return ["Trucks from here deliver to", out]
	return ["", []]


func _choose(value: Variant) -> void:
	var b := _building
	if b == null:
		return
	if value is RecipeDef:
		_world.machines.set_recipe(b, value)
	elif value is ItemDef:
		_world.buildings.set_setting(b, (value as ItemDef).id)
	elif value is CropDef:
		_world.buildings.set_setting(b, (value as CropDef).item.id)
	elif b.def.airstrip:
		_world.air.set_destination(b, value if value is TownDef else null)
	elif b.def.truck_stop:
		_world.trucks.set_destination(b, value if value is PlacedBuilding else null)


func _current_choice(b: PlacedBuilding) -> Variant:
	if b.machine:
		return _world.machines.recipe_for(b)
	if b.def.item_source:
		return _world.sources.item_for(b)
	if b.def.field_tool == &"seed_drill":
		return _world.field_tools.crop_for(b)
	if b.def.airstrip:
		var t := _world.air.destination_of(b)
		return t if t else &"any"
	if b.def.truck_stop:
		var dest := _world.trucks.destination_of(b)
		return dest if dest else &"none"
	return null


func _refresh() -> void:
	var b := _building
	if b == null or not _world.buildings.buildings.has(b.uid):
		close_panel()
		return
	var current: Variant = _current_choice(b)
	for btn in _choices.get_children():
		(btn as Button).set_pressed_no_signal(btn.get_meta("value") == current)
	var lines := PackedStringArray()
	_bar.visible = false
	var trucks_based := b.def.truck_stop and not b.def.freight_depot
	_action.visible = b.def.contract_board or trucks_based or b.def.lab or (b.machine != null and b.machine.contaminated)
	_action2.visible = trucks_based
	_action.disabled = false
	_action2.disabled = false
	if b.machine and b.machine.contaminated:
		_action.text = "Clean it (flush out the bacteria)"
	elif b.def.contract_board or b.def.lab:
		_action.text = "Hand over from inventory"
	elif b.def.truck_stop:
		var n := _world.trucks.trucks_of(b).size()
		_action.text = "Add a truck  (%d / %d)" % [n, TruckSystem.MAX_PER_STOP]
		_action.disabled = n >= TruckSystem.MAX_PER_STOP or _world.trucks.road_tile_of(b) == null
		_action2.text = "Remove a truck"
		_action2.disabled = n == 0
	if b.machine:
		var r := _world.machines.recipe_for(b)
		lines.append(r.describe() if r else "No recipe")
		lines.append("Speed %sx" % str(b.def.crafting_speed))
		var pl := BuildingInfo.power_line(_world, b)
		if pl != "":
			lines.append(pl)
		_bar.visible = true
		_bar.value = b.machine.fraction(b.def.crafting_speed)
		var why := _world.machines.idle_reason(b)
		if why == "":
			lines.append("Working")
		elif why.begins_with("Output full"):
			lines.append("Stopped: %s. Run a belt from its output side (the notch) to carry every product away, co-products too." % why)
		else:
			lines.append("Stopped: " + why)
		lines.append("Busy %d%% lately" % roundi(b.machine.busy * 100))
		if b.machine.contaminated:
			pass
		elif b.def.contamination_risk > 0.0 and _world.threats.enabled():
			lines.append("%d crafts since last cleaned" % b.machine.crafts_since_clean)
		lines.append_array(FluidInfo.machine_lines(_world, b))
	elif b.def.contract_board:
		var c := _world.contracts.active()
		if c == null:
			lines.append("All contracts done.")
		else:
			lines.append("Contract: %s   (C for the map)" % c.title)
			lines.append(c.description)
			lines.append("")
			for a in c.requirements:
				lines.append("  %s: %d / %d" % [a.item.display_name, a.amount - _world.contracts.still_needed(a.item), a.amount])
			var rew := PackedStringArray()
			for r in c.rewards:
				rew.append(r.describe())
			lines.append("Reward: " + ", ".join(rew))
			lines.append("")
			lines.append("Feed it with a belt and a chute, or hand items over below.")
	elif b.def.field_tool != &"":
		lines.append("Works %d field tile(s) in front (up to %d)" % [_world.field_tools.row(b).size(), b.def.row_length])
		lines.append("Cart: " + ["parked", "out in the row", "coming back"][b.phase])
		lines.append(("Seeds: " if b.def.field_tool == &"seed_drill" else "Hopper: ") + BuildingInfo._contents(b.inventory))
	elif b.def.is_fluid():
		lines.append_array(FluidInfo.lines_for(_world, b))
		var net := _world.fluids.network_of(b)
		if net:
			_bar.visible = true
			_bar.value = net.fill()
	elif b.def.is_inserter():
		lines.append("Holding: %s" % (b.hand.display_name if b.hand else "nothing"))
		_bar.visible = true
		_bar.value = InserterSystem.arm_position(b)
	elif b.def.item_source:
		lines.append("Makes items from nothing (testing aid)")
	elif b.def.lab:
		lines.append_array(_lab_lines(b))
	elif b.def.truck_stop:
		_title.text = "%s  ·  %s" % [b.def.display_name, _world.trucks.stop_name(b)]
		lines.append_array(TruckInfo.lines_for(_world, b))
	elif b.inventory:
		lines.append("%d / %d slots used" % [b.inventory.used_slots(), b.inventory.size()])
		for pair: Array in b.inventory.summary():
			lines.append("  %s × %d" % [pair[0].display_name, pair[1]])
	elif b.def.is_belt():
		var spot := _world.belts.spot_at(b.origin)
		lines.append("%s tiles/s" % str(b.def.belt_speed))
		if spot:
			lines.append("Line of %d tiles carrying %d items" % [spot.line.tiles.size(), spot.line.item_count()])
	_status.text = "\n".join(lines)


## Slot grids for what `b` holds: a machine's input and output, a chest's
## contents. Drag stacks between them and your pockets.
func _build_grids(b: PlacedBuilding) -> void:
	for c in _grids.get_children():
		c.queue_free()
	var parts: Array = []
	if b.machine:
		parts = [[&"input", "Ingredients (drag from your pockets, or Shift+click there)"], [&"output", "Products (drag to your pockets, or Shift+click)"]]
	elif b.inventory and not b.def.contract_board:
		parts = [[&"store", "Contents (drag stacks in and out, Shift+click to move)"]]
	for p: Array in parts:
		var l := Label.new()
		l.text = p[1]
		l.add_theme_font_size_override("font_size", 12)
		l.modulate = Color(1, 1, 1, 0.75)
		_grids.add_child(l)
		var g := SlotGrid.new()
		g.show_for(_world, b, p[0])
		_grids.add_child(g)
