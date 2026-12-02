extends GutTest

var data: GameData


func before_all() -> void:
	data = GameData.load_default()


func test_default_data_loads():
	assert_not_null(data)
	assert_gt(data.items.size(), 0)
	assert_gt(data.recipes.size(), 0)
	assert_gt(data.buildings.size(), 0)


func test_default_data_has_no_problems():
	var problems := data.problems()
	assert_eq(problems.size(), 0, "\n".join(problems))


func test_lookups_by_id():
	assert_eq(data.item(&"flour").display_name, "Flour")
	assert_eq(data.recipe(&"mill_wheat").category, &"milling")
	assert_eq(data.building(&"hand_mill").display_name, "Hand mill")
	assert_null(data.item(&"unobtainium"))
	assert_null(data.recipe(&"nope"))
	assert_null(data.building(&"nope"))


func test_recipes_for_building():
	var mill_ids: Array[StringName] = []
	for r in data.recipes_for(data.building(&"hand_mill")):
		mill_ids.append(r.id)
	assert_has(mill_ids, &"mill_wheat")
	assert_has(mill_ids, &"mill_corn")
	assert_does_not_have(mill_ids, &"fire_bricks")
	assert_eq(data.recipes_for(data.building(&"chest")).size(), 0)


func test_milling_has_bran_coproduct():
	var r := data.recipe(&"mill_wheat")
	assert_eq(r.outputs.size(), 2)
	assert_eq(r.describe(), "4 Wheat → 3 Flour + 1 Bran (2.0 s)")


func test_recipe_ticks():
	var r := RecipeDef.new()
	r.time = 2.0
	assert_eq(r.ticks(), 120)
	r.time = 0.001
	assert_eq(r.ticks(), 1, "never zero ticks")
	r.time = 0.51
	assert_eq(r.ticks(), 31, "rounds up")


func test_problems_catches_broken_data():
	var gd := GameData.new()
	var wheat := ItemDef.new()
	wheat.id = &"wheat"
	wheat.display_name = "Wheat"
	var stray := ItemDef.new()
	stray.id = &"stray"
	stray.display_name = "Stray"
	gd.items.append(wheat)
	gd.items.append(wheat)  # Duplicate id.
	var r := RecipeDef.new()
	r.id = &"r"
	r.display_name = "R"
	r.category = &"nowhere"
	var a := ItemAmount.new()
	a.item = stray  # Not in the items list.
	r.inputs.append(a)
	gd.recipes.append(r)  # Also: no outputs, no building for its category.
	var text := "\n".join(gd.problems())
	assert_string_contains(text, "share the id wheat")
	assert_string_contains(text, "not in the items list")
	assert_string_contains(text, "makes nothing")
	assert_string_contains(text, "'nowhere' building")


func test_every_item_has_a_known_icon():
	var data := GameData.load_default()
	for item in data.items:
		assert_true(ItemIcons.SHAPES.has(item.icon), "%s has icon '%s'" % [item.id, item.icon])
