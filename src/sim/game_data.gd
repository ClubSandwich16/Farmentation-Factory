class_name GameData
extends Resource
## All game content in one place: items, recipes and buildings.
##
## Lives in `data/game_data.tres`, which lists the individual `.tres` files.
## To add content: make the item/recipe/building `.tres`, then append it here.
## `problems()` checks that everything fits together; a unit test runs it.

const DEFAULT_PATH := "res://data/game_data.tres"

@export var items: Array[ItemDef] = []
@export var recipes: Array[RecipeDef] = []
## Buildings in toolbar order.
@export var buildings: Array[BuildingDef] = []
## Crops the player can plant, in planter order.
@export var crops: Array[CropDef] = []
## Delivery contracts, worked through in this order.
@export var contracts: Array[ContractDef] = []
## Towns that buy by truck (contract destinations).
@export var towns: Array[TownDef] = []
## Technologies to research.
@export var research: Array[ResearchDef] = []
## Fluids that flow in pipes (water so far).
@export var fluids: Array[FluidDef] = []
## Natural resource deposits on the land (trees, stone, clay).
@export var deposits: Array[DepositDef] = []
## What the player starts with in their pockets: [ItemAmount, ...].
@export var starting_items: Array[ItemAmount] = []
## Money a new game starts with.
@export var starting_money: int = 250
## The new-player tutorial.
@export var tutorial: TutorialDef
## Achievements (also on Steam).
@export var achievements: AchievementList


## Loads the game's content from `data/`.
static func load_default() -> GameData:
	return load(DEFAULT_PATH) as GameData


## The item with this id, or null.
func item(id: StringName) -> ItemDef:
	for d in items:
		if d.id == id:
			return d
	return null


## The recipe with this id, or null.
func recipe(id: StringName) -> RecipeDef:
	for d in recipes:
		if d.id == id:
			return d
	return null


## The building with this id, or null.
func building(id: StringName) -> BuildingDef:
	for d in buildings:
		if d.id == id:
			return d
	return null


## The technology with this id, or null.
func research_def(id: StringName) -> ResearchDef:
	for r in research:
		if r.id == id:
			return r
	return null


## The fluid with this id, or null.
func fluid(id: StringName) -> FluidDef:
	for d in fluids:
		if d.id == id:
			return d
	return null


## The deposit definition for a Terrain.Deposit kind, or null.
func deposit(kind: int) -> DepositDef:
	for d in deposits:
		if d.kind == kind:
			return d
	return null


## The crop with this id, or null.
func crop(id: StringName) -> CropDef:
	for d in crops:
		if d.id == id:
			return d
	return null


## Building menu tabs, in order: [category id, title].
const CATEGORIES := [[&"logistics", "Logistics"], [&"production", "Production"], [&"farming", "Farming"], [&"wet_mill", "Wet mill"], [&"refinery", "Refinery"], [&"fermentation", "Fermentation"], [&"crush", "Crush"], [&"mills", "Mills"], [&"sugar", "Sugar"], [&"potato", "Potatoes"], [&"animals", "Animals & feed"], [&"meat", "Meat"], [&"rendering", "Rendering"], [&"dairy", "Dairy & eggs"], [&"fluids", "Fluids"], [&"rail", "Rail"], [&"defense", "Defense"], [&"storage", "Storage"]]


## Buildings in one menu category, in data order.
func buildings_in(category: StringName) -> Array[BuildingDef]:
	var out: Array[BuildingDef] = []
	for b in buildings:
		if b.category == category and b.player_built:
			out.append(b)
	return out


## Recipes the player can craft by hand, in list order.
func hand_recipes() -> Array[RecipeDef]:
	var out: Array[RecipeDef] = []
	for r in recipes:
		if r.by_hand:
			out.append(r)
	return out


## Recipes that `def` can run, in list order.
func recipes_for(def: BuildingDef) -> Array[RecipeDef]:
	var out: Array[RecipeDef] = []
	for r in recipes:
		if def.crafting_categories.has(r.category):
			out.append(r)
	return out


## Everything wrong with the data, as readable sentences. Empty means all good.
func problems() -> PackedStringArray:
	var out := PackedStringArray()
	_check_ids(items, "item", out)
	_check_ids(recipes, "recipe", out)
	_check_ids(buildings, "building", out)
	var categories := {}
	var tabs := {}
	for t in CATEGORIES:
		tabs[t[0]] = true
	for b in buildings:
		if not tabs.has(b.category):
			out.append("Building %s is in no building-menu tab (category '%s')." % [b.id, b.category])
		if b.size.x < 1 or b.size.y < 1:
			out.append("Building %s has a size below 1x1." % b.id)
		if b.airstrip:
			var craft := b.aircraft as AircraftDef
			if craft == null or b.stands.is_empty():
				out.append("Air base %s needs a kind of plane and at least one stand." % b.id)
			elif craft.capacity < 1 or craft.speed <= 0.0 or craft.build_cost.is_empty():
				out.append("Plane %s needs a capacity, a speed and a build cost." % craft.id)
			else:
				for a in craft.build_cost:
					if a.item == null or item(a.item.id) != a.item:
						out.append("Plane %s is built from an item that isn't in the items list." % craft.id)
			for st in b.stands:
				if st.x < 0.0 or st.y < 0.0 or st.x > b.size.x or st.y > b.size.y:
					out.append("Air base %s has a stand outside its footprint." % b.id)
		for c in b.crafting_categories:
			categories[c] = true
	for r in recipes:
		if r.time <= 0.0:
			out.append("Recipe %s has no craft time." % r.id)
		if r.outputs.is_empty() and r.fluid_outputs.is_empty():
			out.append("Recipe %s makes nothing." % r.id)
		if not categories.has(r.category):
			out.append("Recipe %s needs a '%s' building, but none has that category." % [r.id, r.category])
		if r.fluid_inputs.size() > 2 or r.fluid_outputs.size() > 2:
			out.append("Recipe %s has more than two fluids in or out." % r.id)
		if r.fluid_inputs.size() == 2:
			var right := false
			for b in buildings:
				right = right or (b.side_fluid_in and b.crafting_categories.has(r.category))
			if not right:
				out.append("Recipe %s takes two fluids, but no '%s' building has a right-side inlet." % [r.id, r.category])
		if r.fluid_outputs.size() == 2:
			var side := false
			for b in buildings:
				side = side or (b.side_fluid_port and b.crafting_categories.has(r.category))
			if not side:
				out.append("Recipe %s makes two fluids, but no '%s' building has a side port." % [r.id, r.category])
		for f in r.fluid_inputs + r.fluid_outputs:
			if f == null or f.fluid == null or fluid(f.fluid.id) != f.fluid or f.amount <= 0.0:
				out.append("Recipe %s has a fluid that isn't in the fluids list, or no amount." % r.id)
		if not (r.fluid_inputs.is_empty() and r.fluid_outputs.is_empty()):
			var piped := false
			for b in buildings:
				piped = piped or (b.fluid_ports and b.crafting_categories.has(r.category))
			if not piped:
				out.append("Recipe %s uses fluids, but no '%s' building has pipe ports." % [r.id, r.category])
		for a in r.inputs + r.outputs:
			if a == null or a.item == null:
				out.append("Recipe %s has an empty ingredient." % r.id)
			elif item(a.item.id) != a.item:
				out.append("Recipe %s uses %s, which is not in the items list." % [r.id, a.item.id])
			elif a.amount < 1:
				out.append("Recipe %s has %d of %s." % [r.id, a.amount, a.item.id])
	_check_ids(crops, "crop", out)
	for c in crops:
		if c.item == null or item(c.item.id) != c.item:
			out.append("Crop %s has no item from the items list." % c.id)
		if c.growth_time <= 0.0:
			out.append("Crop %s has no growth time." % c.id)
		if c.stage_colors.size() != CropSystem.STAGES:
			out.append("Crop %s needs %d stage colours." % [c.id, CropSystem.STAGES])
	_check_ids_title(contracts, out)
	for c in contracts:
		for a in c.requirements + c.rewards:
			if a == null or a.item == null or item(a.item.id) != a.item:
				out.append("Contract %s uses an item that isn't in the items list." % c.id)
	_check_ids(research, "research", out)
	for r in research:
		for a in r.cost:
			if a == null or a.item == null or item(a.item.id) != a.item:
				out.append("Research %s costs an item that isn't in the items list." % r.id)
		for p: Resource in r.prerequisites:
			if not p is ResearchDef or research_def((p as ResearchDef).id) != p:
				out.append("Research %s needs a technology that isn't in the research list." % r.id)
	_check_ids(fluids, "fluid", out)
	for b in buildings:
		if b.fluid_output and fluid(b.fluid_output.id) != b.fluid_output:
			out.append("Building %s makes a fluid that isn't in the fluids list." % b.id)
		if b.fluid_role in [&"pump", &"water_pump", &"sprinkler", &"sprayer"] and b.fluid_rate <= 0.0:
			out.append("Building %s moves or uses fluid but has no fluid rate." % b.id)
	_check_ids(deposits, "deposit", out)
	for kind in Terrain.Deposit.values():
		if kind != Terrain.Deposit.NONE and deposit(kind) == null:
			out.append("Deposit kind %s has no definition in data/deposits." % Terrain.Deposit.keys()[kind])
	for d in deposits:
		if d.item == null or item(d.item.id) != d.item:
			out.append("Deposit %s gives an item that isn't in the items list." % d.id)
	for a in starting_items:
		if a == null or a.item == null or item(a.item.id) != a.item:
			out.append("A starting item isn't in the items list.")
	for i in items:
		if i.stack_size < 1:
			out.append("Item %s has a stack size below 1." % i.id)
	return out


static func _check_ids_title(defs: Array, out: PackedStringArray) -> void:
	var seen := {}
	for d in defs:
		if d == null or d.id == &"" or seen.has(d.id) or d.title.is_empty():
			out.append("A contract has a missing or repeated id, or no title.")
		elif d != null:
			seen[d.id] = true


static func _check_ids(defs: Array, kind: String, out: PackedStringArray) -> void:
	var seen := {}
	for d in defs:
		if d == null:
			out.append("A %s slot is empty." % kind)
			continue
		if d.id == &"":
			out.append("A %s has no id." % kind)
		elif seen.has(d.id):
			out.append("Two %ss share the id %s." % [kind, d.id])
		seen[d.id] = true
		if d.display_name.is_empty():
			out.append("The %s %s has no display name." % [kind, d.id])
