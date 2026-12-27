class_name BuildingSettings
extends RefCounted
## A copied building setting, for copy and paste: the recipe a machine runs,
## the item a source makes, the crop a seed drill plants, the town an
## airstrip's planes fly to, or the stop a truck stop's trucks deliver to.
##
## `copy_from` takes it off one building; `paste` puts it on another of the
## same kind. Machines paste onto any machine whose crafting categories take
## the recipe (a hand mill's recipe goes onto a grinder), if it is researched.
## Pasting goes through the same calls as clicking a choice in the building
## panel, so it changes no rules.

## What a paste did.
enum Paste {
	## The target took the setting.
	PASTED,
	## The target already had it; nothing changed.
	SAME,
	## The target can't take it (another kind, not researched, its own stop).
	NO,
}

## The building it was copied from (its kind decides where it pastes).
var def: BuildingDef
## The setting's value, as stored in PlacedBuilding.setting. For a machine,
## always a recipe id (its current recipe, even when it runs its default).
var setting: StringName = &""


## Copies `b`'s setting, or returns null when it has nothing to choose
## (a machine with one recipe, a belt, a chest...).
static func copy_from(world: World, b: PlacedBuilding) -> BuildingSettings:
	if b == null or kind_of(b.def) == &"":
		return null
	if b.machine and world.data.recipes_for(b.def).size() < 2:
		return null
	var s := BuildingSettings.new()
	s.def = b.def
	s.setting = _value_of(world, b)
	return s


## Which kind of setting a building has: &"recipe", &"item", &"crop",
## &"air", &"truck", or &"" for none.
static func kind_of(def: BuildingDef) -> StringName:
	if not def.crafting_categories.is_empty():
		return &"recipe"
	if def.item_source:
		return &"item"
	if def.field_tool == &"seed_drill":
		return &"crop"
	if def.airstrip:
		return &"air"
	if def.truck_stop and not def.freight_depot:
		return &"truck"
	return &""


## `b`'s current setting in the stored form, with defaults filled in.
static func _value_of(world: World, b: PlacedBuilding) -> StringName:
	match kind_of(b.def):
		&"recipe":
			var r := world.machines.recipe_for(b)
			return r.id if r else &""
		&"item":
			var it := world.sources.item_for(b)
			return it.id if it else &""
		&"crop":
			var c := world.field_tools.crop_for(b)
			return c.item.id if c else &""
	return b.setting


## True if `target` could take this setting right now (even if it already has it).
func can_paste(world: World, target: PlacedBuilding) -> bool:
	if target == null or kind_of(target.def) != kind_of(def):
		return false
	match kind_of(def):
		&"recipe":
			var r := world.data.recipe(setting)
			return r != null and target.def.crafting_categories.has(r.category) \
					and world.research.is_recipe_unlocked(r)
		&"truck":
			return setting != StringName(str(target.uid))
	return true


## Puts this setting on `target`. A machine switching recipe behaves as if
## its recipe were picked in the building panel (a craft under way is lost).
func paste(world: World, target: PlacedBuilding) -> Paste:
	if not can_paste(world, target):
		return Paste.NO
	if _value_of(world, target) == setting:
		return Paste.SAME
	match kind_of(def):
		&"recipe":
			world.machines.set_recipe(target, world.data.recipe(setting))
		&"air":
			world.air.set_destination(target, world.towns.town(setting))
		&"truck":
			var dest: PlacedBuilding = world.buildings.buildings.get(int(String(setting))) if setting != &"" else null
			world.trucks.set_destination(target, dest)
		_:
			world.buildings.set_setting(target, setting)
	return Paste.PASTED


## A short line for the player, e.g. "Grinder: Mill corn".
func describe(world: World) -> String:
	var what := ""
	match kind_of(def):
		&"recipe":
			var r := world.data.recipe(setting)
			what = r.display_name if r else "?"
		&"item", &"crop":
			var it := world.data.item(setting)
			what = it.display_name if it else "?"
		&"air":
			var t := world.towns.town(setting) if setting != &"" else null
			what = "planes fly to " + (t.display_name if t else "any open air order")
		&"truck":
			var dest: PlacedBuilding = world.buildings.buildings.get(int(String(setting))) if setting != &"" else null
			what = "trucks deliver to " + (world.trucks.stop_name(dest) if dest else "nowhere (wait)")
	return "%s: %s" % [def.display_name, what]
