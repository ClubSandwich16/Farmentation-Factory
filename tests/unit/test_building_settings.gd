extends GutTest
## Copy and paste of building settings (Shift+right-click / Shift+left-click)
## and the pipette (Q), which both go through BuildingSettings.

var data: GameData


func before_all() -> void:
	data = GameData.load_default()


func _world() -> World:
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	return w


func _place(w: World, id: StringName, tile: Vector2i) -> PlacedBuilding:
	var b := w.place(data.building(id), tile, Facing.NORTH)
	assert_not_null(b, "%s at %s" % [id, tile])
	return b


## Places `id` on the first free spot along a line out from the farm.
func _place_free(w: World, id: StringName, start: int) -> PlacedBuilding:
	var def := data.building(id)
	for r in range(start, start + 60):
		for at: Vector2i in [Vector2i(r, 4), Vector2i(-r, -4), Vector2i(4, r), Vector2i(-4, -r)]:
			if w.can_place(def, at, Facing.NORTH):
				return w.place(def, at, Facing.NORTH)
	fail_test("no room for %s" % id)
	return null


func test_copying_a_machine_takes_its_current_recipe_even_the_default():
	var w := _world()
	var g := _place(w, &"grinder", Vector2i(0, 0))
	var s := BuildingSettings.copy_from(w, g)
	assert_not_null(s)
	assert_eq(s.setting, data.recipes_for(g.def)[0].id, "an untouched grinder copies its first recipe")
	w.machines.set_recipe(g, data.recipe(&"mill_corn"))
	assert_eq(BuildingSettings.copy_from(w, g).setting, &"mill_corn")


func test_paste_switches_a_machine_and_reports_same_the_second_time():
	var w := _world()
	var a := _place(w, &"fermenter", Vector2i(0, 0))
	var b := _place(w, &"fermenter", Vector2i(6, 0))
	w.machines.set_recipe(a, data.recipe(&"ferment_molasses"))
	var s := BuildingSettings.copy_from(w, a)
	assert_eq(s.paste(w, b), BuildingSettings.Paste.PASTED)
	assert_eq(w.machines.recipe_for(b).id, &"ferment_molasses")
	assert_eq(b.machine.recipe.id, &"ferment_molasses", "the machine state follows, as from the panel")
	assert_eq(s.paste(w, b), BuildingSettings.Paste.SAME)


func test_a_recipe_pastes_across_machines_that_share_its_category():
	var w := _world()
	var hand := _place(w, &"hand_mill", Vector2i(0, 0))
	var grinder := _place(w, &"grinder", Vector2i(4, 0))
	w.machines.set_recipe(hand, data.recipe(&"mill_corn"))
	var s := BuildingSettings.copy_from(w, hand)
	assert_true(s.can_paste(w, grinder), "a hand mill and a grinder both mill")
	assert_eq(s.paste(w, grinder), BuildingSettings.Paste.PASTED)
	assert_eq(w.machines.recipe_for(grinder).id, &"mill_corn")


func test_a_recipe_does_not_paste_onto_another_kind_of_machine_or_a_chest():
	var w := _world()
	var g := _place(w, &"grinder", Vector2i(0, 0))
	var f := _place(w, &"fermenter", Vector2i(4, 0))
	var chest := _place(w, &"chest", Vector2i(12, 0))
	var s := BuildingSettings.copy_from(w, g)
	assert_eq(s.paste(w, f), BuildingSettings.Paste.NO)
	assert_eq(s.paste(w, chest), BuildingSettings.Paste.NO)
	assert_eq(s.paste(w, null), BuildingSettings.Paste.NO)


func test_an_unresearched_recipe_does_not_paste():
	var w := _world()
	var a := _place(w, &"fermenter", Vector2i(0, 0))
	var b := _place(w, &"fermenter", Vector2i(6, 0))
	w.machines.set_recipe(a, data.recipe(&"ferment_molasses"))
	var s := BuildingSettings.copy_from(w, a)
	var fresh := World.new(data)
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"ferment_molasses")), "precondition")
	# The same buildings judged by a world without that research.
	assert_false(s.can_paste(fresh, b))


func test_nothing_to_copy_from_a_belt_a_chest_or_a_one_recipe_machine():
	var w := _world()
	assert_null(BuildingSettings.copy_from(w, _place(w, &"belt", Vector2i(0, 0))))
	assert_null(BuildingSettings.copy_from(w, _place(w, &"chest", Vector2i(2, 0))))
	assert_null(BuildingSettings.copy_from(w, null))
	for def in data.buildings:
		if not def.crafting_categories.is_empty() and data.recipes_for(def).size() == 1:
			var one := _place_free(w, def.id, 10)
			assert_null(BuildingSettings.copy_from(w, one), "%s has only one recipe" % def.id)
			return
	pass_test("every machine has a choice")


func test_item_sources_copy_and_paste_their_item():
	var w := _world()
	var a := _place(w, &"item_source", Vector2i(0, 0))
	var b := _place(w, &"item_source", Vector2i(3, 0))
	w.buildings.set_setting(a, &"corn")
	var s := BuildingSettings.copy_from(w, a)
	assert_eq(s.paste(w, b), BuildingSettings.Paste.PASTED)
	assert_eq(w.sources.item_for(b).id, &"corn")
	assert_eq(s.describe(w), "%s: %s" % [a.def.display_name, data.item(&"corn").display_name])


func test_truck_stops_paste_their_destination_but_never_onto_that_stop_itself():
	var w := _world()
	var a := _place_free(w, &"truck_stop", 4)
	var b := _place_free(w, &"truck_stop", 12)
	var c := _place_free(w, &"truck_stop", 20)
	w.trucks.set_destination(a, c)
	var s := BuildingSettings.copy_from(w, a)
	assert_eq(s.paste(w, b), BuildingSettings.Paste.PASTED)
	assert_eq(w.trucks.destination_of(b), c)
	assert_eq(s.paste(w, c), BuildingSettings.Paste.NO, "trucks can't be sent to their own stop")
	assert_string_contains(s.describe(w), "trucks deliver to")


func test_airstrips_paste_their_town_onto_airports_too():
	var w := _world()
	var strip := _place_free(w, &"airstrip", 6)
	var port := _place_free(w, &"airport", 30)
	var town: TownDef = null
	for t in data.towns:
		town = t
		break
	w.air.set_destination(strip, town)
	var s := BuildingSettings.copy_from(w, strip)
	assert_eq(BuildingSettings.kind_of(port.def), &"air")
	assert_eq(s.paste(w, port), BuildingSettings.Paste.PASTED)
	assert_eq(w.air.destination_of(port), town)
	assert_string_contains(s.describe(w), town.display_name)
