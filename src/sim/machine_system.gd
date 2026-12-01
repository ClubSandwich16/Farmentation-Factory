class_name MachineSystem
extends SimSystem
## Runs crafting machines. A machine starts a craft when its input holds
## every ingredient and its output has room for every product; the craft
## then takes the recipe's time divided by the machine's crafting speed.

var _grid: BuildingGrid
var _data: GameData
var _machines: Array[PlacedBuilding] = []
var _dirty := true


func _init(grid: BuildingGrid, data: GameData) -> void:
	_grid = grid
	_data = data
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
		_step(b)


func _step(b: PlacedBuilding) -> void:
	var m := b.machine
	var r := m.recipe
	if r == null:
		return
	if not m.crafting:
		for a in r.inputs:
			if m.input.count(a.item) < a.amount:
				return
		for a in r.outputs:
			if m.output.space_for(a.item) < a.amount:
				return
		for a in r.inputs:
			m.input.remove(a.item, a.amount)
		m.crafting = true
		m.progress = 0
	m.progress += roundi(b.def.crafting_speed * 1000.0)
	if m.progress >= r.ticks() * 1000:
		for a in r.outputs:
			m.output.insert(a.item, a.amount)
		m.crafting = false
		m.progress = 0
