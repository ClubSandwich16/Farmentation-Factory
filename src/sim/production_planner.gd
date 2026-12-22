class_name ProductionPlanner
extends RefCounted
## Works out what it takes to make an item or fluid at a steady rate: which
## recipe makes each ingredient, how many crafts a minute that needs, how many
## machines, how many field tiles for crops, what raw inputs come in from
## outside, and what byproducts come out. Pure data, no world state.
##
## Each id is made by its "main" recipe: one whose first item product or
## first fluid product is that id (so germ comes from the hydrocyclones, not
## as a side stream of something else). `choose()` picks another recipe for
## an id. Ids nothing makes as a main product (water, logs, process water)
## are raw inputs; crops are raw too, but come with a field-tile estimate.

## One step of the plan.
class Step:
	## The item or fluid id this step makes, and how much a minute.
	var id: StringName
	var rate := 0.0
	## The recipe used (null for a raw input or a crop).
	var recipe: RecipeDef
	## The machine that runs it (null: by hand, raw, or a crop).
	var machine: BuildingDef
	## Crafts a minute, and machines needed (fractional: round up to build).
	var crafts := 0.0
	var machines := 0.0
	## For crops: field tiles needed (at 50% fertility, ideal moisture, no winter).
	var tiles := 0.0
	## How deep in the tree (0 = the target).
	var depth := 0
	## How many other recipes could make this id.
	var alternatives := 0


var _data: GameData
## Id -> the recipe the player picked for it.
var _chosen: Dictionary[StringName, RecipeDef] = {}


func _init(data: GameData) -> void:
	_data = data


## True if a water pump draws fluid `id` straight from the map.
func _pumped(id: StringName) -> bool:
	for b in _data.buildings:
		if b.fluid_role == &"water_pump" and b.fluid_output and b.fluid_output.id == id:
			return true
	return false


## Every recipe with `id` among its products (items or fluids).
func makers(id: StringName) -> Array[RecipeDef]:
	var out: Array[RecipeDef] = []
	for r in _data.recipes:
		if _amount_out(r, id) > 0.0:
			out.append(r)
	return out


## Every recipe with `id` among its ingredients (items or fluids).
func users(id: StringName) -> Array[RecipeDef]:
	var out: Array[RecipeDef] = []
	for r in _data.recipes:
		if _amount_in(r, id) > 0.0:
			out.append(r)
	return out


## Recipes that make `id` as their main product. A fluid a water pump draws
## (water) has none: it's a raw input, even where a machine gives some back
## (the starch cyclone returns cleaned water).
func main_makers(id: StringName) -> Array[RecipeDef]:
	var out: Array[RecipeDef] = []
	if _pumped(id):
		return out
	for r in makers(id):
		var first_item := r.outputs[0].item.id if not r.outputs.is_empty() else &""
		var first_fluid := r.fluid_outputs[0].fluid.id if not r.fluid_outputs.is_empty() else &""
		if first_item == id or first_fluid == id:
			out.append(r)
	return out


## Uses `r` to make `id` from now on (null: back to the default).
func choose(id: StringName, r: RecipeDef) -> void:
	if r == null:
		_chosen.erase(id)
	else:
		_chosen[id] = r


## The recipe the plan uses for `id`, or null if it's a raw input.
func recipe_for(id: StringName) -> RecipeDef:
	if _chosen.has(id):
		return _chosen[id]
	var mains := main_makers(id)
	# Prefer the simplest: fewest ingredients (so corn is steeped in fresh water
	# by default, and drums aren't unpacked to make their contents).
	# Ties keep the order of the game data (the older, more basic recipe first).
	var order := {}
	for i in mains.size():
		order[mains[i]] = i
	mains.sort_custom(func(a: RecipeDef, b: RecipeDef) -> bool:
		var na := a.inputs.size() + a.fluid_inputs.size()
		var nb := b.inputs.size() + b.fluid_inputs.size()
		return na < nb or (na == nb and order[a] < order[b]))
	return mains[0] if not mains.is_empty() else null


## The building that runs recipe `r` (the cheapest that can), or null if
## it's made by hand.
func machine_for(r: RecipeDef) -> BuildingDef:
	var best: BuildingDef = null
	for b in _data.buildings:
		if b.player_built and b.crafting_categories.has(r.category) and (best == null or b.price < best.price):
			best = b
	return best


## The crop that grows `id`, or null.
func crop_for(id: StringName) -> CropDef:
	for c in _data.crops:
		if c.item.id == id:
			return c
	return null


## The plan for making `rate` a minute of `id`: steps in tree order (each
## ingredient right under what it goes into).
func plan(id: StringName, rate: float) -> Array[Step]:
	var out: Array[Step] = []
	_expand(id, rate, 0, out, {})
	return out


func _expand(id: StringName, rate: float, depth: int, out: Array[Step], path: Dictionary) -> void:
	var s := Step.new()
	s.id = id
	s.rate = rate
	s.depth = depth
	out.append(s)
	var crop := crop_for(id)
	if crop:
		# Fields: one tile gives base_yield every growth_time seconds.
		s.tiles = rate / (crop.base_yield * 60.0 / crop.growth_time)
		return
	var r := recipe_for(id)
	if r == null or path.has(id) or depth > 30:
		return  # Raw input (or a loop: stop rather than go round for ever).
	s.recipe = r
	s.alternatives = main_makers(id).size() - 1
	s.crafts = rate / _amount_out(r, id)
	s.machine = machine_for(r)
	if s.machine:
		s.machines = s.crafts / (60.0 / (r.time / s.machine.crafting_speed))
	var next := path.duplicate()
	next[id] = true
	for a in r.inputs:
		_expand(a.item.id, a.amount * s.crafts, depth + 1, out, next)
	for f in r.fluid_inputs:
		_expand(f.fluid.id, f.amount * s.crafts, depth + 1, out, next)


## Raw inputs a plan needs from outside, id -> per minute (crops included).
func raw_inputs(steps: Array[Step]) -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	for s in steps:
		if s.recipe == null:
			out[s.id] = out.get(s.id, 0.0) + s.rate
	return out


## What else a plan makes that it doesn't use itself, id -> per minute.
func byproducts(steps: Array[Step]) -> Dictionary[StringName, float]:
	var made: Dictionary[StringName, float] = {}
	var used: Dictionary[StringName, float] = {}
	for s in steps:
		if s.recipe == null:
			continue
		for a in s.recipe.outputs:
			made[a.item.id] = made.get(a.item.id, 0.0) + a.amount * s.crafts
		for f in s.recipe.fluid_outputs:
			made[f.fluid.id] = made.get(f.fluid.id, 0.0) + f.amount * s.crafts
		used[s.id] = used.get(s.id, 0.0) + s.rate
	var out: Dictionary[StringName, float] = {}
	for id in made:
		var spare: float = made[id] - used.get(id, 0.0)
		if spare > 0.001:
			out[id] = spare
	return out


## Machines a plan needs, building id -> count (rounded up per step).
func machine_counts(steps: Array[Step]) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for s in steps:
		if s.machine:
			out[s.machine.id] = out.get(s.machine.id, 0) + ceili(s.machines - 0.0001)
	return out


static func _amount_out(r: RecipeDef, id: StringName) -> float:
	var n := 0.0
	for a in r.outputs:
		if a.item.id == id:
			n += a.amount
	for f in r.fluid_outputs:
		if f.fluid.id == id:
			n += f.amount
	return n


static func _amount_in(r: RecipeDef, id: StringName) -> float:
	var n := 0.0
	for a in r.inputs:
		if a.item.id == id:
			n += a.amount
	for f in r.fluid_inputs:
		if f.fluid.id == id:
			n += f.amount
	return n
