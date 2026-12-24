class_name RecipeBrowser
extends PanelContainer
## The recipe browser and planner (B). Search for any item or fluid on the
## left; on the right, what makes it and what uses it (with the machine and
## which side the fluids go in and out), and a planner: type how many a minute
## you want and it lists every step back to raw inputs, with machines per
## step, field tiles for crops, what comes in from outside and what comes out
## on the side. Prices come from MarketPrices: what the item sells for, the
## money each recipe adds per craft, and what a plan adds a minute. Reads
## ProductionPlanner; changes nothing in the world.

var _world: World
var _planner: ProductionPlanner
var _prices: MarketPrices
var _search: LineEdit
var _list: ItemList
var _title: Label
var _info: Label
var _rate: SpinBox
var _plan: Label
var _alt: Button
var _ids: Array[StringName] = []
var _selected: StringName = &""


## Builds the panel for `world`. Starts hidden.
func setup(world: World) -> void:
	_world = world
	_planner = ProductionPlanner.new(world.data)
	_prices = MarketPrices.new(world.data)
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.13, 0.15, 0.96)
	bg.set_corner_radius_all(6)
	bg.set_content_margin_all(14)
	add_theme_stylebox_override("panel", bg)
	var box := VBoxContainer.new()
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var t := Label.new()
	t.text = "Recipes and planner"
	t.add_theme_font_size_override("font_size", 20)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var close := Button.new()
	close.text = "✕"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(hide)
	head.add_child(close)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(230, 520)
	row.add_child(left)
	_search = LineEdit.new()
	_search.placeholder_text = "Search items and fluids"
	_search.text_changed.connect(func(_t: String) -> void: _fill_list())
	left.add_child(_search)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(func(i: int) -> void: select(_ids[i]))
	left.add_child(_list)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(620, 520)
	row.add_child(right)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 18)
	right.add_child(_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(inner)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(600, 0)
	inner.add_child(_info)
	var plan_row := HBoxContainer.new()
	inner.add_child(plan_row)
	var lbl := Label.new()
	lbl.text = "Plan for"
	plan_row.add_child(lbl)
	_rate = SpinBox.new()
	_rate.min_value = 1
	_rate.max_value = 100000
	_rate.value = 60
	_rate.value_changed.connect(func(_v: float) -> void: _refresh())
	plan_row.add_child(_rate)
	var lbl2 := Label.new()
	lbl2.text = "a minute"
	plan_row.add_child(lbl2)
	_alt = Button.new()
	_alt.focus_mode = Control.FOCUS_NONE
	_alt.pressed.connect(_next_recipe)
	plan_row.add_child(_alt)
	_plan = Label.new()
	_plan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plan.custom_minimum_size = Vector2(600, 0)
	_plan.add_theme_font_size_override("font_size", 14)
	inner.add_child(_plan)
	_fill_list()


## Opens or closes the panel.
func toggle() -> void:
	visible = not visible
	if visible:
		move_to_front()
		if _selected == &"" and not _ids.is_empty():
			select(_ids[0])
		_search.grab_focus()


func _fill_list() -> void:
	_list.clear()
	_ids.clear()
	var q := _search.text.strip_edges().to_lower()
	var all: Array = []
	for it in _world.data.items:
		all.append([it.display_name, it.id])
	for f in _world.data.fluids:
		all.append([f.display_name + " (fluid)", f.id])
	all.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]) < String(b[0]))
	for e: Array in all:
		if q == "" or String(e[0]).to_lower().contains(q):
			_list.add_item(e[0])
			_ids.append(e[1])


## Shows `id` (an item or fluid) on the right.
func select(id: StringName) -> void:
	_selected = id
	_refresh()


func _name(id: StringName) -> String:
	return StatsPanel.display_name(_world.data, id)


func _where(r: RecipeDef) -> String:
	var m := _planner.machine_for(r)
	return m.display_name if m else "by hand"


func _refresh() -> void:
	if _selected == &"":
		return
	_title.text = _name(_selected)
	var lines := PackedStringArray()
	lines.append(_price_line(_selected))
	var crop := _planner.crop_for(_selected)
	if crop:
		lines.append("Grows on fields: %d a tile every %d s (more on fertile, moist soil)." % [crop.base_yield, roundi(crop.growth_time)])
	var makers := _planner.makers(_selected)
	lines.append("Made by:" if not makers.is_empty() else ("Made by: nothing (a raw input)" if not crop else ""))
	for r in makers:
		lines.append("  • %s — %s%s" % [_where(r), r.describe(), _margin_text(r)])
	var users := _planner.users(_selected)
	lines.append("Used by:" if not users.is_empty() else "Used by: no recipe (sell it, or a contract wants it)")
	for r in users:
		lines.append("  • %s — %s%s" % [_where(r), r.describe(), _margin_text(r)])
	lines.append("")
	_info.text = "\n".join(lines)
	var alts := _planner.main_makers(_selected)
	_alt.visible = alts.size() > 1
	var cur := _planner.recipe_for(_selected)
	_alt.text = "Recipe: %s (switch)" % cur.display_name if cur else ""
	_plan.text = _plan_text(_selected, _rate.value)


func _next_recipe() -> void:
	var alts := _planner.main_makers(_selected)
	if alts.size() < 2:
		return
	var i := alts.find(_planner.recipe_for(_selected))
	_planner.choose(_selected, alts[(i + 1) % alts.size()])
	_refresh()


## The plan for `rate` a minute of `id`, as indented lines and totals.
func _plan_text(id: StringName, rate: float) -> String:
	var steps := _planner.plan(id, rate)
	var out := PackedStringArray()
	for s in steps:
		var pad := "  ".repeat(s.depth) + ("└ " if s.depth > 0 else "")
		var nm := _name(s.id).trim_suffix(" (fluid)")
		var what := "%s%s  %s/min" % [pad, nm, _fmt(s.rate)]
		if s.tiles > 0.0:
			what += "  ← fields: about %d tiles" % ceili(s.tiles)
		elif s.recipe == null:
			what += "  ← from outside"
		elif s.machine:
			what += "  ← %d × %s (%s needed)" % [ceili(s.machines - 0.0001), s.machine.display_name, _fmt(s.machines)]
		else:
			what += "  ← by hand"
		out.append(what)
	out.append("")
	var counts := _planner.machine_counts(steps)
	if not counts.is_empty():
		var parts := PackedStringArray()
		for b in counts:
			parts.append("%d %s" % [counts[b], _world.data.building(b).display_name])
		out.append("Buildings: " + ", ".join(parts))
	var raw := _planner.raw_inputs(steps)
	if not raw.is_empty():
		var parts := PackedStringArray()
		for r in raw:
			parts.append("%s %s/min" % [_name(r), _fmt(raw[r])])
		out.append("From outside or your fields: " + ", ".join(parts))
	var by := _planner.byproducts(steps)
	if not by.is_empty():
		var parts := PackedStringArray()
		for r in by:
			parts.append("%s %s/min" % [_name(r), _fmt(by[r])])
		out.append("Also comes out: " + ", ".join(parts))
	var v := _prices.plan_value(_planner, steps)
	if v.product > 0.0 or v.byproducts > 0.0:
		out.append("At market prices, a minute: inputs %s → %s product + %s by-products = %s added" % [
			money(v.inputs), money(v.product), money(v.byproducts), money(v.net, true)])
	return "\n".join(out)


## Where `id` sells and for how much, as one line.
func _price_line(id: StringName) -> String:
	var p := _prices.sell_price(id)
	var fluid := _prices.is_fluid(id)
	var buy := _prices.buy_price(id)
	if p > 0.0:
		return ("Sells for %s a unit at a Liquids buyer." if fluid else "Sells for %s each at a Market stall.") % money(p)
	if buy >= 0.0:
		return "Nobody buys it; a supply tank sells it for %s a unit." % money(buy)
	return "Nobody buys it."


## "  (+$2.40 a craft)" for recipe `r` at market prices; "" if it moves no money.
func _margin_text(r: RecipeDef) -> String:
	if _prices.outputs_value(r) <= 0.0 and _prices.inputs_value(r) <= 0.0:
		return ""
	return "  (%s a craft)" % money(_prices.margin(r), true)


## Money as "$1.80" (whole dollars drop the cents: "$12"); `signed` adds + or −.
static func money(v: float, signed := false) -> String:
	var a := absf(v)
	var body := ("$%d" % roundi(a)) if (a >= 100.0 or is_equal_approx(a, roundf(a))) else ("$%.2f" % a)
	if not signed:
		return ("−" if v < -0.004 else "") + body
	if absf(v) < 0.005:
		return "±$0"
	return ("+" if v > 0.0 else "−") + body


static func _fmt(v: float) -> String:
	return "%d" % roundi(v) if v >= 10.0 else "%.1f" % v
