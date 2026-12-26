class_name MachineSystem
extends SimSystem
## Runs crafting machines. A machine starts a craft when its input holds
## every ingredient and its output has room for every product; the craft
## then takes the recipe's time divided by the machine's crafting speed.
##
## Recipes with fluids: the machine draws its fluid ingredient from the pipe
## network at its back into a small buffer (two crafts' worth), and pushes
## its fluid product into the network at its front. A second fluid product
## (a liquid co-product) leaves by the left side, on machines with a side
## port. If a product can't get out, its buffer fills and the machine stops,
## like a full output.

## Emitted when a machine finishes a craft.
signal crafted(b: PlacedBuilding)

## Fluid buffers hold this many crafts' worth.
const FLUID_BUFFER_CRAFTS := 2.0
## How fast `MachineState.busy` follows the machine (per tick; about a
## half-minute average).
const BUSY_RATE := 1.0 / (30.0 * SimClock.TICK_RATE)

var _grid: BuildingGrid
var _data: GameData
var _fluids: FluidSystem
var _machines: Array[PlacedBuilding] = []
var _dirty := true


## Shaft power (machines with power_use need it to work).
var power: PowerSystem


func _init(grid: BuildingGrid, data: GameData, fluids: FluidSystem = null) -> void:
	_grid = grid
	_data = data
	_fluids = fluids
	_grid.changed.connect(_mark_dirty)


func _mark_dirty() -> void:
	_dirty = true


## The recipe a machine runs: its setting if valid, else its first recipe.
func recipe_for(b: PlacedBuilding) -> RecipeDef:
	var r := _data.recipe(b.setting)
	if r and b.def.crafting_categories.has(r.category):
		return r
	var options := _data.recipes_for(b.def)
	return options[0] if not options.is_empty() else null


## Switches a machine to `recipe`. Ingredients it no longer needs move to
## the output so an inserter can carry them away; a craft in progress is
## lost (its ingredients were already used).
func set_recipe(b: PlacedBuilding, recipe: RecipeDef) -> void:
	_grid.set_setting(b, recipe.id if recipe else &"")
	var m := b.machine
	m.recipe = recipe_for(b)
	m.crafting = false
	m.progress = 0
	m.fluid_in = 0.0
	m.fluid_out = 0.0
	m.fluid_side = 0.0
	m.fluid_in2 = 0.0
	for pair: Array in m.input.summary():
		var item: ItemDef = pair[0]
		var needed := false
		if m.recipe:
			for a in m.recipe.inputs:
				needed = needed or a.item == item
		if not needed:
			var moved := m.output.insert(item, pair[1])
			m.input.remove(item, moved)


func tick(_world: World) -> void:
	if _dirty:
		_dirty = false
		_machines.clear()
		var uids := _grid.buildings.keys()
		uids.sort()
		for uid: int in uids:
			var b: PlacedBuilding = _grid.buildings[uid]
			if b.machine:
				_machines.append(b)
				if b.machine.recipe == null:
					b.machine.recipe = recipe_for(b)
	for b in _machines:
		var m := b.machine
		var was := m.progress
		var was_crafting := m.crafting
		_step(b)
		var worked := m.progress != was or (was_crafting and not m.crafting)
		m.busy += ((1.0 if worked else 0.0) - m.busy) * BUSY_RATE
		m.idle_ticks = 0 if worked else m.idle_ticks + 1


## Why a machine can stand still, as a kind (see `idle_kind`).
enum Idle {
	WORKING, ## It is working (or nothing stops it).
	NO_RECIPE, ## It has nothing to make.
	CONTAMINATED, ## Bacteria got in; it waits to be cleaned.
	NO_POWER, ## Mid-craft, but nothing turns it.
	BACKED_UP, ## A product can't get out.
	STARVED, ## An ingredient is missing.
}


## Why machine `b` isn't working right now, in words, or "" if it is.
func idle_reason(b: PlacedBuilding) -> String:
	return _idle(b)[1]


## Why machine `b` isn't working right now, as an `Idle` kind.
func idle_kind(b: PlacedBuilding) -> Idle:
	return _idle(b)[0]


## [Idle kind, reason in words] for machine `b`.
func _idle(b: PlacedBuilding) -> Array:
	var m := b.machine
	if m == null:
		return [Idle.WORKING, ""]
	var r := m.recipe if m.recipe else recipe_for(b)
	if r == null:
		return [Idle.NO_RECIPE, "No recipe"]
	if m.contaminated:
		return [Idle.CONTAMINATED, "Contaminated: click it and press Clean"]
	if m.crafting:
		if power and power.factor(b) <= 0.0:
			return [Idle.NO_POWER, "Needs turning (crank it or join it to a water wheel)"]
		return [Idle.WORKING, ""]
	for a in r.outputs:
		if m.output.space_for(a.item) < a.amount:
			return [Idle.BACKED_UP, "Output full: %s is backing up" % a.item.display_name]
	var fout := r.fluid_out()
	if fout and m.fluid_out + fout.amount > fout.amount * FLUID_BUFFER_CRAFTS + 0.0001:
		return [Idle.BACKED_UP, "%s can't get out: pipe it away from the front" % fout.fluid.display_name]
	var side := r.fluid_side_out()
	if side and m.fluid_side + side.amount > side.amount * FLUID_BUFFER_CRAFTS + 0.0001:
		return [Idle.BACKED_UP, "%s can't get out: pipe it away from the left side" % side.fluid.display_name]
	var lacking := PackedStringArray()
	for a in r.inputs:
		if m.input.count(a.item) < a.amount:
			lacking.append(a.item.display_name)
	var fin := r.fluid_in()
	if fin and m.fluid_in < fin.amount - 0.0001:
		lacking.append(fin.fluid.display_name)
	var fin2 := r.fluid_side_in()
	if fin2 and m.fluid_in2 < fin2.amount - 0.0001:
		lacking.append(fin2.fluid.display_name + " (right side)")
	if not lacking.is_empty():
		return [Idle.STARVED, "Waiting for " + ", ".join(lacking)]
	return [Idle.WORKING, ""]


## How many crafts a minute machine `b` makes of recipe `r` when it never waits.
static func crafts_per_minute(b: PlacedBuilding, r: RecipeDef) -> float:
	return 60.0 / (r.ticks() * SimClock.TICK_SECONDS) * b.def.crafting_speed


func _step(b: PlacedBuilding) -> void:
	var m := b.machine
	var r := m.recipe
	if r == null or m.contaminated:
		return
	_move_fluids(b, r)
	if not m.crafting:
		for a in r.inputs:
			if m.input.count(a.item) < a.amount:
				return
		for a in r.outputs:
			if m.output.space_for(a.item) < a.amount:
				return
		var fin := r.fluid_in()
		if fin and m.fluid_in < fin.amount - 0.0001:
			return
		var fin2 := r.fluid_side_in()
		if fin2 and m.fluid_in2 < fin2.amount - 0.0001:
			return
		if _fluid_full(m, r):
			return
		for a in r.inputs:
			m.input.remove(a.item, a.amount)
		if fin:
			m.fluid_in = maxf(0.0, m.fluid_in - fin.amount)
		if fin2:
			m.fluid_in2 = maxf(0.0, m.fluid_in2 - fin2.amount)
		m.crafting = true
		m.progress = 0
	var pf := power.factor(b) if power else 1.0
	if pf <= 0.0:
		return
	m.progress += roundi(b.def.crafting_speed * 1000.0 * pf)
	if m.progress >= r.ticks() * 1000:
		for a in r.outputs:
			m.output.insert(a.item, a.amount)
		if r.fluid_out():
			m.fluid_out += r.fluid_out().amount
		if r.fluid_side_out():
			m.fluid_side += r.fluid_side_out().amount
		m.crafting = false
		m.progress = 0
		m.crafts_since_clean += 1
		crafted.emit(b)


## True if a machine has stopped because a product can't get out: its
## item output has no room, or its fluid product isn't being piped away.
## This is how co-products jam a line.
func is_output_blocked(b: PlacedBuilding) -> bool:
	var m := b.machine
	var r := m.recipe
	if r == null or m.crafting:
		return false
	for a in r.outputs:
		if m.output.space_for(a.item) < a.amount:
			return true
	return _fluid_full(m, r)


## True if a fluid product's buffer has no room for another craft.
static func _fluid_full(m: MachineState, r: RecipeDef) -> bool:
	var fout := r.fluid_out()
	if fout and m.fluid_out + fout.amount > fout.amount * FLUID_BUFFER_CRAFTS + 0.0001:
		return true
	var side := r.fluid_side_out()
	return side != null and m.fluid_side + side.amount > side.amount * FLUID_BUFFER_CRAFTS + 0.0001


## Tops up the fluid ingredient from the back pipe and pushes the fluid
## product into the front pipe.
func _move_fluids(b: PlacedBuilding, r: RecipeDef) -> void:
	if _fluids == null or not b.def.fluid_ports:
		return
	var m := b.machine
	var fin := r.fluid_in()
	if fin:
		var want := fin.amount * FLUID_BUFFER_CRAFTS - m.fluid_in
		if want > 0.0:
			var net := _fluids.input_network(b)
			if net and net.fluid == fin.fluid:
				m.fluid_in += net.take(want)
	var fin2 := r.fluid_side_in()
	if fin2:
		var want2 := fin2.amount * FLUID_BUFFER_CRAFTS - m.fluid_in2
		if want2 > 0.0:
			var net2 := _fluids.side_input_network(b)
			if net2 and net2.fluid == fin2.fluid:
				m.fluid_in2 += net2.take(want2)
	var fout := r.fluid_out()
	if fout and m.fluid_out > 0.0:
		var net := _fluids.output_network(b)
		if net:
			m.fluid_out -= net.add(fout.fluid, m.fluid_out)
		elif fout.fluid.vents:
			m.fluid_out = 0.0  # A gas with no pipe goes up into the air.
	var side := r.fluid_side_out()
	if side and m.fluid_side > 0.0:
		var net := _fluids.side_network(b)
		if net:
			m.fluid_side -= net.add(side.fluid, m.fluid_side)
		elif side.fluid.vents:
			m.fluid_side = 0.0
