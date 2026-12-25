class_name BuildingInfo
extends PanelContainer
## Small card next to the mouse describing the building under it:
## its name and the recipes it can run. Shown only outside build mode.

@export var controller: BuildController
## Set by main: when an overlay is on, plain ground shows its soil too.
var soil: SoilOverlay
## Set by main: the hover card stays out of the way while the panel is open.
var panel: InfoPanel

var _world: World
var _label: Label
var _prices: MarketPrices


## Starts describing buildings in `world`.
func setup(world: World) -> void:
	_world = world
	_prices = MarketPrices.new(world.data)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 14)
	add_child(_label)
	hide()


func _process(_delta: float) -> void:
	if _world == null:
		return
	if panel and panel.visible:
		hide()
		return
	var b: PlacedBuilding = null
	if controller.selected == null:
		b = _world.buildings.building_at(TileGrid.world_to_tile(controller.get_global_mouse_position()))
	if b == null:
		_show_soil()
		return
	var lines := PackedStringArray([b.def.display_name])
	var recipes := _world.data.recipes_for(b.def)
	if b.def.is_belt():
		var spot := _world.belts.spot_at(b.origin)
		lines.append("%s tiles/s · facing %s" % [str(b.def.belt_speed), Facing.NAMES[b.facing]])
		if b.def.is_underpass():
			var role := _world.belts.underpass_role(b.origin)
			var paired := false
			for t: Array in _world.belts.tunnels():
				paired = paired or b.origin in t
			lines.append(("Exit" if role == 2 else "Entrance") + ("" if paired else " (no exit within %d tiles yet)" % b.def.underground_reach))
		if spot:
			lines.append("Line of %d belts carrying %d items" % [spot.line.tiles.size(), spot.line.item_count()])
		lines.append("Hold I over a belt to drop test items")
	elif b.def.truck_stop:
		lines[0] = "%s  ·  %s" % [b.def.display_name, _world.trucks.stop_name(b)]
		lines.append_array(TruckInfo.lines_for(_world, b))
		if not b.def.freight_depot:
			lines.append("Click it to send trucks somewhere")
	elif b.def.trench:
		if _world.trenches.is_wet(b.origin):
			lines.append("Water flowing (%d of %d tiles from the water)" % [_world.trenches.wet[b.origin], TrenchSystem.REACH])
			lines.append("Moistens fields within %d tiles" % TrenchSystem.RADIUS)
		else:
			lines.append("Dry: join it to a river, lake or pond with more trench")
	elif b.def.power_role == &"wheel":
		lines.append("Turning: gives %s power to shafts and machines it touches" % str(b.def.power_output) if _world.power.wheel_turns(b) else "Still: its back must face water")
	elif b.def.power_role == &"shaft":
		var net := _world.power.network_of(b)
		lines.append("Carries turning power: %s given, %s used" % [str(snappedf(net.supply, 0.1)), str(snappedf(net.demand, 0.1))] if net else "Carries turning power between wheels and machines")
	elif b.def.defense == &"fence":
		lines.append("Wildlife can't get past fences. Close a field in to keep it safe.")
	elif b.def.defense == &"gate":
		lines.append("You can walk through; wildlife can't")
	elif b.def.defense == &"trap":
		lines.append("Re-arming…" if b.progress > 0 else "Armed: catches an animal that steps on it")
	elif b.def.fluid_role == &"sprayer":
		lines.append("Uses %s water/s to keep pests off crops within %d tiles" % [str(b.def.fluid_rate), b.def.defense_radius])
		lines.append("Spraying" if b.phase == 1 else "Dry: connect it to water")
	elif b.def.rail_signal != &"":
		if _world.rails.signal_rail(b) == null:
			lines.append("Not beside rail: build it next to the track")
		elif b.def.rail_signal == &"chain":
			lines.append("Lets a train in only if the block ahead is empty")
			lines.append("and it could leave by the next signal. Use before junctions.")
		else:
			lines.append("Splits the track into blocks: one train per block")
		lines.append("Track is split into %d block(s)" % _world.rails.block_count())
	elif b.def.goods_yard:
		lines[0] = _world.trains.station_name(b)
		lines.append_array(_yard_lines(b))
	elif b.def.quay:
		var port := _world.towns.town_of(b)
		lines[0] = "%s quay" % port.display_name if port else "Quay"
		lines.append_array(_quay_lines(b))
	elif b.def.shipyard:
		lines.append_array(_shipyard_lines(b))
	elif b.def.fluid_supply:
		var f := b.def.fluid_supply as FluidDef
		lines.append("Buys in %s at $%s a unit while the pipes have room" % [f.display_name, str(b.def.supply_price)])
		lines.append("Spent: $%d" % -_world.markets.paid.get(b.uid, 0))
	elif b.def.fluid_market:
		var net := _world.fluids.network_of(b)
		if net and net.fluid and net.fluid.value > 0.0:
			lines.append("Buying %s: $%s a unit, up to %d units/s" % [net.fluid.display_name, str(net.fluid.value), roundi(b.def.fluid_rate)])
		elif net and net.fluid:
			lines.append("Nobody buys %s here: pipe in oil" % net.fluid.display_name)
		else:
			lines.append("Pipe in any refinery liquid with a price: syrups, ethanol, oils, acids, CO2")
		lines.append("Paid out: $%d" % _world.markets.paid.get(b.uid, 0))
	elif b.def.airfield:
		var town := _world.towns.town_of(b)
		lines[0] = "%s airfield" % town.display_name if town else "Airfield"
		lines.append_array(_airfield_lines(b))
	elif b.def.airstrip:
		lines.append_array(_airstrip_lines(b))
	elif b.def.train_station:
		lines[0] = _world.trains.station_name(b)
		if _world.trains.station_rail(b) == null:
			lines.append("Not beside rail: build it next to the track")
		else:
			lines.append("Trains with it in their schedule stop with their front here")
		lines.append("Click a train to add this station to its schedule")
	elif b.def.rail:
		lines[0] = _world.rails.shape_name(b.origin)
		var train := _world.trains.train_at(b.origin)
		if train:
			lines.append("A train with %d car(s) is here. Click it for details." % train.cars.size())
		else:
			lines.append("Rail joins up with the rails next to it")
	elif b.def.road:
		lines.append("Trucks drive on roads; you can walk on them too")
	elif b.def.is_fluid():
		lines.append_array(FluidInfo.lines_for(_world, b))
	elif b.def.is_inserter():
		lines.append("Takes from behind, puts in front (one at a time)")
		lines.append("Holding: %s" % (b.hand.display_name if b.hand else "nothing"))
	elif b.def.item_source:
		var item := _world.sources.item_for(b)
		lines.append("Makes %s from nothing (testing aid)" % (item.display_name if item else "?"))
		lines.append("Pushes onto a belt or into a chest in front")
		lines.append("Click it to choose the item")
	elif b.inventory:
		lines.append("%d / %d slots used" % [b.inventory.used_slots(), b.inventory.size()])
		var summary := b.inventory.summary()
		if summary.is_empty():
			lines.append("Empty")
		for pair: Array in summary.slice(0, 8):
			lines.append("  %s × %d" % [pair[0].display_name, pair[1]])
		if summary.size() > 8:
			lines.append("  …and %d more kinds" % (summary.size() - 8))
	elif b.def.field_tool != &"":
		var tiles := _world.field_tools.row(b).size()
		lines.append("Works the %d field tile(s) in front, up to %d" % [tiles, b.def.row_length])
		if b.def.field_tool == &"seed_drill":
			var crop := _world.field_tools.crop_for(b)
			lines.append("Plants %s · seeds: %d · click to choose crop" % [crop.display_name if crop else "?", b.inventory.count(crop.item) if crop else 0])
			lines.append("Feed it seeds with a belt and a chute")
		else:
			lines.append("Hopper: " + _contents(b.inventory))
			lines.append("Unloads out of its back onto a belt or into a chest")
	elif b.machine:
		var r := _world.machines.recipe_for(b)
		lines.append("Making: " + (r.describe() if r else "nothing"))
		lines.append("Speed %sx%s" % [str(b.def.crafting_speed), "   ·   Click for details" if recipes.size() > 1 else ""])
		var why := _world.machines.idle_reason(b)
		if why == "":
			lines.append("Working: %d%%" % roundi(b.machine.fraction(b.def.crafting_speed) * 100))
		else:
			lines.append("Stopped: " + why)
		if r:
			lines.append("Busy %d%% lately  ·  at full speed: %s a minute" % [roundi(b.machine.busy * 100), _rates(b, r)])
			var ml := margin_line(_prices, r, b.def.crafting_speed)
			if ml != "":
				lines.append(ml)
		var pl := power_line(_world, b)
		if pl != "":
			lines.append(pl)
		lines.append("In: " + _contents(b.machine.input))
		lines.append("Out: " + _contents(b.machine.output))
		lines.append_array(FluidInfo.machine_lines(_world, b))
	elif recipes.is_empty():
		lines.append("Storage. Holds items (coming with M1).")
	else:
		lines.append("Can make:")
		for r in recipes:
			lines.append("  " + r.describe())
	_label.text = "\n".join(lines)
	reset_size()
	var pos := get_viewport().get_mouse_position() + Vector2(18, 18)
	var view := get_viewport_rect().size
	# Keep the card on screen near the right and bottom edges.
	if pos.x + size.x > view.x:
		pos.x = view.x - size.x - 4
	if pos.y + size.y > view.y:
		pos.y = view.y - size.y - 4
	position = pos
	show()


## Card for a field (always), a deposit (always), or plain ground (when the
## soil overlay is on).
func _show_soil() -> void:
	var tile := TileGrid.world_to_tile(controller.get_global_mouse_position())
	var is_field := _world.fields.has(tile)
	var dep := _world.data.deposit(_world.terrain.deposit_at(tile))
	var overlay := soil != null and soil.mode != SoilOverlay.Mode.OFF
	if controller.selected != null or controller.planter != null or not (is_field or dep or overlay):
		hide()
		return
	var ground := _world.terrain.ground_at(tile)
	var biome := Terrain.biome_name(_world.terrain.biome_at(tile))
	var lines := PackedStringArray()
	if dep:
		lines.append("%s  ·  %s" % [dep.display_name, biome])
		lines.append("%d %s left" % [_world.terrain.deposit_left(tile), dep.item.display_name.to_lower()])
		if not _world.player.can_reach(tile):
			lines.append("Too far to reach: walk closer (WASD)")
		elif not controller.hoe:
			lines.append("Hold the mouse on it to %s (into your inventory)" % dep.verb.to_lower())
		if dep.kind == Terrain.Deposit.TREES:
			lines.append("Clear the trees to build or farm here")
		if not overlay:
			_place_card(lines)
			return
	elif is_field:
		lines.append("Field  ·  %s" % biome)
	else:
		lines.append("%s  ·  %s" % [Terrain.ground_name(ground), biome])
	if ground == Terrain.Ground.WATER:
		lines.append("Water: can't build or farm here")
		_place_card(lines)
		return
	lines.append("Fertility %d%%" % roundi(_world.fields.fertility(tile) * 100))
	lines.append("Moisture %d%%" % roundi(_world.fields.moisture(tile) * 100))
	if not is_field and not dep:
		lines.append("Too rocky to farm" if ground == Terrain.Ground.ROCK else "Till it with the hoe (H) to farm here")
	var crop := _world.crops.crop_at(tile)
	if crop:
		var g := _world.crops.growth_at(tile)
		var yld := CropSystem.yield_for(crop, _world.fields.fertility(tile), _world.fields.moisture(tile))
		if g >= 1.0:
			lines.append("%s: ripe! Click to harvest (about %d)" % [crop.display_name, yld])
		else:
			var speed := CropSystem.speed_for(crop, _world.fields.moisture(tile))
			lines.append("%s: %d%% grown, ripe in about %d s" % [crop.display_name, roundi(g * 100), ceili((1.0 - g) * crop.growth_time / speed)])
			lines.append("Expected harvest: about %d" % yld)
	elif is_field:
		lines.append("Empty. Plant with P")
	if _world.crops.pests.has(tile):
		lines.append("Pests! Growing slowly; harvest gives half")
	_place_card(lines)


func _place_card(lines: PackedStringArray) -> void:
	_label.text = "\n".join(lines)
	reset_size()
	var pos := get_viewport().get_mouse_position() + Vector2(18, 18)
	var view := get_viewport_rect().size
	if pos.x + size.x > view.x:
		pos.x = view.x - size.x - 4
	if pos.y + size.y > view.y:
		pos.y = view.y - size.y - 4
	position = pos
	show()


static func _contents(inv: Inventory) -> String:
	var parts := PackedStringArray()
	for pair: Array in inv.summary():
		parts.append("%s × %d" % [pair[0].display_name, pair[1]])
	return "empty" if parts.is_empty() else ", ".join(parts)


## "At market prices: +$6.20 a craft, +$93 a minute flat out" for recipe `r`
## in a machine of `speed`; "" if the recipe moves no money.
static func margin_line(prices: MarketPrices, r: RecipeDef, speed: float) -> String:
	if prices.outputs_value(r) <= 0.0 and prices.inputs_value(r) <= 0.0:
		return ""
	return "At market prices: %s a craft, %s a minute flat out" % [
		RecipeBrowser.money(prices.margin(r), true), RecipeBrowser.money(prices.margin_per_minute(r, speed), true)]


## What machine `b` makes a minute of recipe `r` at full speed ("15 Flour, 5 Bran").
func _rates(b: PlacedBuilding, r: RecipeDef) -> String:
	var per := MachineSystem.crafts_per_minute(b, r)
	var parts := PackedStringArray()
	for a in r.outputs:
		parts.append("%s %s" % [_fmt(a.amount * per), a.item.display_name])
	for f in r.fluid_outputs:
		parts.append("%s %s" % [_fmt(f.amount * per), f.fluid.display_name])
	return ", ".join(parts)


static func _fmt(v: float) -> String:
	return "%d" % roundi(v) if v >= 10.0 or is_equal_approx(v, roundf(v)) else "%.1f" % v


## A line on a machine's power, or "" for machines that need none.
static func power_line(world: World, b: PlacedBuilding) -> String:
	if b.def.power_use <= 0.0:
		return ""
	if world.power.is_cranked(b):
		return "Cranking by hand"
	var net := world.power.network_of(b)
	var f := world.power.factor(b)
	if net == null or net.supply <= 0.0:
		return "Needs turning: hold G next to it, or join it to a water wheel with drive shafts"
	return "Water power: %d%% speed (%s given, %s wanted)" % [roundi(f * 100), str(snappedf(net.supply, 0.1)), str(snappedf(maxf(net.demand, b.def.power_use), 0.1))]


## Lines for a town's goods yard: who buys there and how far along they are.
func _yard_lines(yard: PlacedBuilding) -> PackedStringArray:
	var out := PackedStringArray()
	var town := _world.towns.town_of(yard)
	if town:
		out.append(town.description)
	var c := _world.trains.buyer_at(yard)
	if c == null:
		out.append("No open train contract here right now")
	else:
		out.append("Buyer collecting: %s" % c.title)
		for a in c.requirements:
			var left := _world.contracts.still_needed(a.item, c)
			out.append("  %s: %d / %d" % [a.item.display_name, a.amount - left, a.amount])
	out.append("Lay rail from your farm to the loop round the yard, then put")
	out.append("this yard in a train's schedule: the buyer unloads what it wants")
	return out


## Lines for a town's quay: who buys there and how far along they are.
func _quay_lines(quay: PlacedBuilding) -> PackedStringArray:
	var out := PackedStringArray()
	var town := _world.towns.town_of(quay)
	if town:
		out.append(town.description)
	var c := _world.contracts.target_for(&"sea", quay.setting)
	if c == null:
		out.append("No open sea contract here right now")
	else:
		out.append("Buyer waiting for ships: %s" % c.title)
		for a in c.requirements:
			var left := _world.contracts.still_needed(a.item, c)
			out.append("  %s: %d / %d" % [a.item.display_name, a.amount - left, a.amount])
	out.append("Ships from your shipyards tie up here and the buyer")
	out.append("takes their cargo. Build a shipyard on water that reaches the sea.")
	return out


## Lines for a town's airfield: who buys there and how far along they are.
func _airfield_lines(field: PlacedBuilding) -> PackedStringArray:
	var out := PackedStringArray()
	var town := _world.towns.town_of(field)
	if town:
		out.append(town.description)
	var c := _world.contracts.target_for(&"air", field.setting)
	if c == null:
		out.append("No open air contract here right now")
	else:
		out.append("Buyer waiting for planes: %s" % c.title)
		for a in c.requirements:
			var left := _world.contracts.still_needed(a.item, c)
			out.append("  %s: %d / %d" % [a.item.display_name, a.amount - left, a.amount])
	out.append("Planes from your airstrips land here and the buyer")
	out.append("takes their cargo. Build an airstrip or airport anywhere (research Flight).")
	return out


## Lines for an air base (airstrip or airport): each stand's plane, what it
## carries, and what the base asks for.
func _airstrip_lines(base: PlacedBuilding) -> PackedStringArray:
	var out := PackedStringArray()
	var air := _world.air
	var planes := air.planes_of(base)
	var craft := base.def.aircraft as AircraftDef
	if craft:
		out.append("%d stand(s) for %ss: %d items each, %d tiles/s" % [base.def.stands.size(), craft.display_name.to_lower(), craft.capacity, roundi(craft.speed)])
	for i in planes.size():
		out.append("  %d. %s" % [i + 1, air.plane_status(planes[i])])
	var c := air.contract_for(base)
	var dest := air.destination_of(base)
	if c and not planes.is_empty():
		out.append("Flying for: %s (to %s)%s" % [c.title, (c.town as TownDef).display_name, "" if dest else ", any order"])
		out.append_array(_air_trip_lines(base, c, craft))
	elif dest:
		out.append("Set to fly to %s, which has no open air order" % dest.display_name)
	out.append("Click it to choose where its planes fly")
	var asks := PackedStringArray()
	for id in base.wanted:
		var item := _world.data.item(id)
		if item and base.wanted[id] > base.inventory.count(item):
			asks.append("%s %d" % [item.display_name, base.wanted[id] - base.inventory.count(item)])
	if not asks.is_empty():
		out.append("Takes: " + ", ".join(asks))
	out.append("Feed it with belts and chutes, inserters, or by hand")
	return out


## Trip times and the pace of `base`'s planes on air order `c`: how long a
## flight takes, what the fleet moves a minute flat out, and how long the
## rest of the order will take.
func _air_trip_lines(base: PlacedBuilding, c: ContractDef, craft: AircraftDef) -> PackedStringArray:
	var out := PackedStringArray()
	if craft == null or c.town == null:
		return out
	var air := _world.air
	var field := air.airfield_for(c)
	var town := c.town as TownDef
	var dist := AirSystem.stand_pos(base, 0).distance_to(AirSystem.centre_of(field)) if field else float(town.distance)
	var n := 0
	for p in air.planes_of(base):
		if p.state != AirSystem.State.BUILDING:
			n += 1
	out.append("  %d tiles: %s each way, %s there and back" % [roundi(dist), AirFreight.duration_text(AirFreight.flight_seconds(craft, dist)), AirFreight.duration_text(AirFreight.round_trip_seconds(craft, dist))])
	if n == 0:
		out.append("  Each plane will move about %d items a minute flat out" % roundi(AirFreight.items_per_minute(craft, dist)))
		n = 1
	else:
		out.append("  Flat out, %d plane%s move%s about %d items a minute" % [n, "" if n == 1 else "s", "s" if n == 1 else "", roundi(AirFreight.items_per_minute(craft, dist, n))])
	var left := 0
	for a in c.requirements:
		left += _world.contracts.still_needed(a.item, c)
	if left > 0:
		var flights := AirFreight.flights_for(craft, left)
		out.append("  The order needs %d more: %d flight%s, about %s once loaded" % [left, flights, "" if flights == 1 else "s", AirFreight.duration_text(AirFreight.seconds_for(craft, left, dist, n))])
	return out


## Lines for a shipyard: its ship, what it holds and what it asks for.
func _shipyard_lines(yard: PlacedBuilding) -> PackedStringArray:
	var out := PackedStringArray()
	var sh := _world.shipping
	out.append(sh.status(yard))
	var s := sh.ship_of(yard)
	if s and s.state != ShippingSystem.State.BUILDING:
		out.append("Hold: %d / %d" % [s.aboard(), ShippingSystem.CAPACITY])
	var c := sh.contract()
	if c and s and s.state != ShippingSystem.State.BUILDING:
		out.append("Shipping for: %s (to %s)" % [c.title, (c.town as TownDef).display_name])
	var asks := PackedStringArray()
	for id in yard.wanted:
		var item := _world.data.item(id)
		if item and yard.wanted[id] > yard.inventory.count(item):
			asks.append("%s %d" % [item.display_name, yard.wanted[id] - yard.inventory.count(item)])
	if not asks.is_empty():
		out.append("Takes: " + ", ".join(asks))
	out.append("Feed it with belts and chutes, inserters, or by hand")
	return out
