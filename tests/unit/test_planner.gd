extends GutTest
## ProductionPlanner: chains, machine counts, fields, raw inputs, byproducts.

var data: GameData
var p: ProductionPlanner


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	p = ProductionPlanner.new(data)


func _step(steps: Array, id: StringName) -> ProductionPlanner.Step:
	for s: ProductionPlanner.Step in steps:
		if s.id == id:
			return s
	return null


func test_makers_and_users():
	assert_true(p.makers(&"germ").has(data.recipe(&"separate_germ")))
	assert_true(p.users(&"germ").has(data.recipe(&"press_germ")))
	assert_eq(p.recipe_for(&"glucose_liquor"), data.recipe(&"saccharify"))
	assert_eq(p.recipe_for(&"steeped_corn_slurry"), data.recipe(&"steep_corn"), "fresh water by default: the simplest")
	assert_null(p.recipe_for(&"water"), "water is raw")


func test_ethanol_traces_back_to_corn_fields():
	var steps := p.plan(&"ethanol", 60.0)
	var col := _step(steps, &"ethanol")
	assert_eq(col.recipe, data.recipe(&"distill_beer"))
	assert_almost_eq(col.crafts, 10.0, 0.001, "6 ethanol a craft")
	assert_eq(col.machine.id, &"distillation_column")
	assert_almost_eq(col.machines, 10.0 / 15.0, 0.001, "a column runs 15 crafts a minute")
	var ferm := _step(steps, &"beer")
	assert_almost_eq(ferm.rate, 200.0, 0.001)
	assert_almost_eq(ferm.machines, 10.0 / 4.0, 0.001, "fermenters are the slow step")
	var corn := _step(steps, &"corn")
	assert_not_null(corn, "all the way back to corn")
	assert_almost_eq(corn.rate, 50.0, 0.01, "12 ethanol from 10 corn")
	assert_gt(corn.tiles, 0.0, "fields estimated")
	var raw := p.raw_inputs(steps)
	assert_true(raw.has(&"water"))
	assert_true(raw.has(&"log"), "the boiler burns logs")
	var by := p.byproducts(steps)
	for id in [&"whole_stillage", &"germ", &"fiber", &"gluten_slurry", &"steepwater", &"co2"]:
		assert_true(by.has(id), "%s comes out on the side" % id)


func test_machine_counts_round_up():
	var counts := p.machine_counts(p.plan(&"ethanol", 60.0))
	assert_eq(counts[&"distillation_column"], 1)
	assert_eq(counts[&"fermenter"], 3)
	assert_gt(counts[&"saccharification_tank"], counts[&"jet_cooker"], "many tanks per jet")


func test_choosing_another_recipe():
	p.choose(&"steeped_corn_slurry", data.recipe(&"steep_corn_recycled"))
	var raw := p.raw_inputs(p.plan(&"steeped_corn_slurry", 40.0))
	assert_true(raw.has(&"process_water"))
	p.choose(&"steeped_corn_slurry", null)
	assert_eq(p.recipe_for(&"steeped_corn_slurry"), data.recipe(&"steep_corn"))


func test_every_item_and_fluid_can_be_planned():
	for it in data.items:
		assert_false(p.plan(it.id, 10.0).is_empty(), it.id)
	for f in data.fluids:
		assert_false(p.plan(f.id, 10.0).is_empty(), f.id)
