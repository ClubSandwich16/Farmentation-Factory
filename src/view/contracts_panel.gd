class_name ContractsPanel
extends PanelContainer
## The contracts map (C): every contract as a box, joined to the ones it
## opens. Done ones are green, open ones amber, locked ones grey; the one
## you're working on is outlined. Click a box for its details, to work on it,
## or to hand items over from your pockets (no building needed). Truck
## contracts (a truck icon on the box) only take what trucks unload at a
## freight depot; train contracts (a wagon icon) only what trains bring to a
## goods yard; sea contracts (a ship icon) only what your ships bring to a quay;
## air contracts (a plane icon) only what your planes fly to an airfield.

var _world: World
var _map: _Map
var _title: Label
var _desc: Label
var _body: Label
var _work: Button
var _give: Button
var _selected: ContractDef
var _hint: Label

const HINT_LOCAL := "Or feed a Contract board (Storage tab) with a belt and a chute."
const HINT_TRUCK := "Build a road out to the town's depot (research Roads and trucks), then send trucks there from a truck stop. Trucks fill this one in the background while you work on another."
const HINT_SEA := "Research Shipbuilding, then build a shipyard on a shore whose water reaches the sea. Feed it planks to build a ship, then the goods (belts, chutes, inserters or by hand). The ship sails them to the town's quay: when full, or 30 s after loading starts."
const HINT_AIR := "Research Flight, then build an airstrip anywhere on open land (Logistics tab). Feed it planks and fiber to build a biplane, then the goods (belts, chutes, inserters or by hand). Planes fly straight to the town's airfield: when full, or after a short wait. More airstrips mean more planes; later, Airports keep three big cargo planes each."
const HINT_TRAIN := "Lay rail out to the loop round the town's goods yard (research Railways), load a train with inserters and put the yard in its schedule. The buyer unloads what it needs, and the train heads on."



## Builds the panel for `world`. Starts hidden.
func setup(world: World) -> void:
	_world = world
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "Contracts"
	title.add_theme_font_size_override("font_size", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "✕"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(hide)
	head.add_child(close)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	_map = _Map.new()
	_map.panel = self
	row.add_child(_map)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(300, 0)
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 18)
	side.add_child(_title)
	_desc = Label.new()
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(300, 0)
	_desc.modulate = Color(1, 1, 1, 0.75)
	side.add_child(_desc)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(300, 0)
	side.add_child(_body)
	_work = _button("Work on this one", _on_work)
	side.add_child(_work)
	_give = _button("Hand over from your inventory", _on_give)
	side.add_child(_give)
	var hint := Label.new()
	_hint = hint
	hint.text = HINT_LOCAL
	hint.add_theme_font_size_override("font_size", 12)
	hint.modulate = Color(1, 1, 1, 0.6)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(300, 0)
	side.add_child(hint)


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b


## Opens or closes the map, showing the active contract.
func toggle() -> void:
	visible = not visible
	if visible:
		_selected = _world.contracts.active()
		_map.layout(_world)
		move_to_front()


## Selects `c` for the details on the right.
func select(c: ContractDef) -> void:
	_selected = c


func _on_work() -> void:
	_world.contracts.set_active(_selected)


func _on_give() -> void:
	if _world.contracts.active() != _selected:
		_world.contracts.set_active(_selected)
	_world.contracts.deliver_from(_world.pockets)


func _process(_delta: float) -> void:
	if not visible:
		return
	_map.queue_redraw()
	var cs := _world.contracts
	var c := _selected
	if c == null:
		_title.text = "All contracts done!"
		_desc.text = "More arrive with later milestones."
		_body.text = ""
		_work.hide()
		_give.hide()
		return
	_title.text = c.title
	_desc.text = c.description
	var lines := PackedStringArray()
	var status := "Done" if cs.finished.has(c.id) else ("Working on it" if cs.active() == c else ("Open" if cs.is_open(c) else "Locked"))
	lines.append("Status: " + status)
	if not cs.is_open(c) and not cs.finished.has(c.id):
		var need := PackedStringArray()
		for p: ContractDef in c.prerequisites:
			if not cs.finished.has(p.id):
				need.append(p.title)
		lines.append("Opens after: " + ", ".join(need))
	lines.append("")
	lines.append("Wants:")
	for a in c.requirements:
		var got: int = cs.delivered_to(c).get(a.item.id, 0)
		if cs.finished.has(c.id):
			got = a.amount
		lines.append("  %s  %d / %d   (you have %d)" % [a.item.display_name, got, a.amount, _world.pockets.count(a.item)])
	lines.append("")
	var rew := PackedStringArray()
	for r in c.rewards:
		rew.append(r.describe())
	if c.reward_money > 0 or c.reward_points > 0:
		rew.insert(0, "$%d, %d RP" % [c.reward_money, c.reward_points])
	lines.append("Reward: " + ", ".join(rew))
	if c.upgrade != &"":
		lines.append("Farmer upgrade: " + c.upgrade_text())
	lines.append("Delivery: " + c.route_text())
	if c.route == &"air":
		lines.append("  " + _flights_text(c))
	if c.town:
		var where := _world.towns.anchor_of(c.town)
		if where:
			var d := where.origin
			lines.append("  %d tiles %s of your farm (marked on the map, M)" % [roundi(Vector2(d).length()), TownSystem.direction_word(d)])
		else:
			if c.route == &"sea" and not _world.terrain.has_sea():
				lines.append("  This world's land has no sea (made before the sea was added): start a new game to ship by sea.")
			else:
				lines.append("  About %d tiles out. The town shows up when this contract opens." % (c.town as TownDef).distance)
	var opens := PackedStringArray()
	for other in _world.data.contracts:
		if other.prerequisites.has(c):
			opens.append(other.title)
	for r in _world.data.research:
		if r.needs_contract == c:
			opens.append("research: " + r.display_name)
	if not opens.is_empty():
		lines.append("Opens: " + ", ".join(opens))
	_body.text = "\n".join(lines)
	var open := cs.is_open(c)
	_work.visible = open and cs.active() != c
	_give.visible = open and c.route == &"local"
	match c.route:
		&"truck":
			_hint.text = HINT_TRUCK
		&"train":
			_hint.text = HINT_TRAIN
		&"sea":
			_hint.text = HINT_SEA
		&"air":
			_hint.text = HINT_AIR
		_:
			_hint.text = HINT_LOCAL
	_give.disabled = not c.requirements.any(func(a: ItemAmount) -> bool: return _world.pockets.count(a.item) > 0 and cs.still_needed(a.item, c) > 0)


## How many flights air contract `c` takes with each kind of plane, e.g.
## "14 biplane flights or 4 cargo-plane flights".
func _flights_text(c: ContractDef) -> String:
	var seen: Array[AircraftDef] = []
	var parts := PackedStringArray()
	for b in _world.data.buildings:
		var craft := b.aircraft as AircraftDef
		if b.airstrip and craft and not seen.has(craft):
			seen.append(craft)
			var n := AirFreight.flights_for(craft, AirFreight.items_in(c))
			parts.append("%d %s flight%s" % [n, craft.display_name.to_lower().replace(" ", "-"), "" if n == 1 else "s"])
	return " or ".join(parts)


## The tree of boxes.
class _Map:
	extends Control
	const BOX := Vector2(170, 52)
	const GAP := Vector2(46, 18)
	const DONE := Color(0.32, 0.55, 0.32)
	const OPEN := Color(0.62, 0.48, 0.2)
	const LOCKED := Color(0.3, 0.3, 0.3)
	var panel: ContractsPanel
	var _world: World
	var _boxes: Dictionary = {}  # ContractDef -> Rect2

	func layout(world: World) -> void:
		_world = world
		_boxes.clear()
		var depth := {}
		for c in world.data.contracts:
			depth[c] = _depth(c, depth)
		var rows := {}
		var max_x := 0.0
		var max_y := 0.0
		for c in world.data.contracts:
			var d: int = depth[c]
			var r: int = rows.get(d, 0)
			rows[d] = r + 1
			var rect := Rect2(Vector2(d * (BOX.x + GAP.x), r * (BOX.y + GAP.y)), BOX)
			_boxes[c] = rect
			max_x = maxf(max_x, rect.end.x)
			max_y = maxf(max_y, rect.end.y)
		custom_minimum_size = Vector2(max_x, maxf(max_y, 300))
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _depth(c: ContractDef, memo: Dictionary) -> int:
		if memo.has(c):
			return memo[c]
		var d := 0
		for p: ContractDef in c.prerequisites:
			d = maxi(d, _depth(p, memo) + 1)
		return d

	func _draw() -> void:
		if _world == null:
			return
		var cs := _world.contracts
		var font := get_theme_default_font()
		for c: ContractDef in _boxes:
			for p: ContractDef in c.prerequisites:
				if _boxes.has(p):
					var a: Rect2 = _boxes[p]
					var b: Rect2 = _boxes[c]
					var from := Vector2(a.end.x, a.get_center().y)
					var to := Vector2(b.position.x, b.get_center().y)
					var mid := (from.x + to.x) * 0.5
					var col := Color(1, 1, 1, 0.5 if cs.finished.has(p.id) else 0.2)
					draw_polyline(PackedVector2Array([from, Vector2(mid, from.y), Vector2(mid, to.y), to]), col, 2.0)
		for c: ContractDef in _boxes:
			var r: Rect2 = _boxes[c]
			var col := DONE if cs.finished.has(c.id) else (OPEN if cs.is_open(c) else LOCKED)
			draw_rect(r, col)
			if cs.active() == c:
				draw_rect(r.grow(3), Color(1, 0.9, 0.5), false, 3.0)
			if panel._selected == c:
				draw_rect(r.grow(1), Color.WHITE, false, 1.5)
			var mark := "✓ " if cs.finished.has(c.id) else ""
			if c.route == &"truck":
				_truck_icon(r.position + Vector2(r.size.x - 22, 8))
			elif c.route == &"train":
				_wagon_icon(r.position + Vector2(r.size.x - 22, 8))
			elif c.route == &"sea":
				_ship_icon(r.position + Vector2(r.size.x - 22, 8))
			elif c.route == &"air":
				_plane_icon(r.position + Vector2(r.size.x - 22, 8))
			draw_string(font, r.position + Vector2(8, 20), mark + c.title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - (12 if c.route == &"local" else 32), 14, Color.WHITE)
			var sub := "$%d · %d RP" % [c.reward_money, c.reward_points] + ("  · " + c.upgrade_text() if c.upgrade != &"" else "")
			draw_string(font, r.position + Vector2(8, 40), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, 12, Color(1, 1, 1, 0.75))

	## A tiny truck (cab and box on two wheels) marking a truck contract.
	func _truck_icon(at: Vector2) -> void:
		var ink := Color(1, 1, 1, 0.85)
		draw_rect(Rect2(at, Vector2(10, 7)), ink)
		draw_rect(Rect2(at + Vector2(10, 2), Vector2(5, 5)), ink)
		draw_circle(at + Vector2(3, 8), 2.0, ink)
		draw_circle(at + Vector2(12, 8), 2.0, ink)

	## A tiny goods wagon on rails marking a train contract.
	func _wagon_icon(at: Vector2) -> void:
		var ink := Color(1, 1, 1, 0.85)
		draw_rect(Rect2(at + Vector2(1, 0), Vector2(14, 7)), ink)
		draw_circle(at + Vector2(4, 8), 1.8, ink)
		draw_circle(at + Vector2(12, 8), 1.8, ink)
		draw_line(at + Vector2(-1, 10.5), at + Vector2(17, 10.5), ink, 1.0)

	## A tiny ship on a wave line marking a sea contract.
	func _ship_icon(at: Vector2) -> void:
		var ink := Color(1, 1, 1, 0.85)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, 4), at + Vector2(16, 4), at + Vector2(13, 9), at + Vector2(3, 9)]), ink)
		draw_rect(Rect2(at + Vector2(3, 0), Vector2(5, 4)), ink)
		draw_rect(Rect2(at + Vector2(9, 1), Vector2(4, 3)), ink)
		draw_line(at + Vector2(-1, 11), at + Vector2(17, 11), ink, 1.0)

	## A tiny plane seen from above marking an air contract.
	func _plane_icon(at: Vector2) -> void:
		var ink := Color(1, 1, 1, 0.85)
		draw_rect(Rect2(at + Vector2(1, 4), Vector2(15, 3)), ink)
		draw_rect(Rect2(at + Vector2(8, -1), Vector2(4, 13)), ink)
		draw_rect(Rect2(at + Vector2(1, 2), Vector2(2, 7)), ink)

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			for c: ContractDef in _boxes:
				if (_boxes[c] as Rect2).has_point(mb.position):
					panel.select(c)
					accept_event()
					return
