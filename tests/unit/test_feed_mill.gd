extends GutTest
## Feed mill (M13, first part): a hammermill grinds corn into meal; a batch
## mixer makes cattle, hog or poultry mash; the pellet mill conditions mash with
## steam (back pipe) into hot pellets; a pellet cooler hardens them; a pellet
## screener sifts out the fines, which leave by the back as mash so they can be
## belted back to the pellet mill. Barns and coops raise more on species feed.

const BUILDINGS := [&"hammermill", &"batch_mixer", &"pellet_mill", &"pellet_cooler", &"pellet_screener"]
const SPECIES := [&"cattle", &"hog", &"poultry"]

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func _run(seconds: float) -> void:
	for i in roundi(seconds * SimClock.TICK_RATE):
		w.step()


## A 2x2 tank whose top-left tile is `at`; filled with `fid` (never running dry) when given.
func _tank(at: Vector2i, fid: StringName = &"", amount := 0.0) -> void:
	assert_not_null(w.buildings.place(data.building(&"tank"), at, Facing.NORTH), "tank placed")
	if fid != &"":
		var net := w.fluids.network_at(at)
		net.budget = 1e9
		net.add(data.fluid(fid), amount)


func _station(id: StringName, at: Vector2i, facing := Facing.EAST) -> PlacedBuilding:
	var b := w.buildings.place(data.building(id), at, facing)
	assert_not_null(b, "%s placed" % id)
	return b


func _place(id: StringName, at: Vector2i, facing := Facing.EAST) -> void:
	assert_not_null(w.buildings.place(data.building(id), at, facing), "%s placed at %s" % [id, at])


func _count(b: PlacedBuilding, id: StringName) -> int:
	return b.machine.output.count(data.item(id))


func _give(b: PlacedBuilding, id: StringName, n: int) -> void:
	b.machine.input.insert(data.item(id), n)


## How many of item `id` ride on belts anywhere.
func _on_belts(id: StringName) -> int:
	var n := 0
	for e: Array in w.belts.all_items():
		if (e[3] as ItemDef).id == id:
			n += 1
	return n


func test_the_hammermill_grinds_corn_into_meal_without_bran():
	var mill := _station(&"hammermill", Vector2i(0, 0))
	_give(mill, &"corn", 5)
	_run(data.recipe(&"hammer_corn").time + 0.5)
	assert_eq(_count(mill, &"corn_meal"), 5)
	assert_eq(_count(mill, &"bran"), 0)
	var grinder := data.recipe(&"mill_corn")
	assert_gt(5.0 / 5.0, float(grinder.outputs[0].amount) / grinder.inputs[0].amount, "more meal per corn than the grinder")


func test_the_batch_mixer_makes_each_species_mash():
	var mixer := _station(&"batch_mixer", Vector2i(0, 0))
	assert_eq(w.machines.recipe_for(mixer), data.recipe(&"mix_cattle_mash"), "cattle mash is the default")
	_give(mixer, &"corn_meal", 4)
	_give(mixer, &"gluten_feed", 2)
	_run(data.recipe(&"mix_cattle_mash").time + 0.5)
	assert_eq(_count(mixer, &"cattle_mash"), 6)
	w.machines.set_recipe(mixer, data.recipe(&"mix_hog_mash"))
	_give(mixer, &"corn_meal", 4)
	_give(mixer, &"soy_meal", 2)
	_run(data.recipe(&"mix_hog_mash").time + 0.5)
	assert_eq(_count(mixer, &"hog_mash"), 6)
	w.machines.set_recipe(mixer, data.recipe(&"mix_poultry_mash"))
	_give(mixer, &"corn_meal", 3)
	_give(mixer, &"wheat", 2)
	_give(mixer, &"soy_meal", 1)
	_run(data.recipe(&"mix_poultry_mash").time + 0.5)
	assert_eq(_count(mixer, &"poultry_mash"), 6)


func test_the_batch_mixer_has_a_back_tile_per_poultry_ingredient():
	var mixer := data.building(&"batch_mixer")
	var most := 0
	for r in data.recipes_for(mixer):
		most = maxi(most, r.inputs.size())
	assert_gte(mixer.size.x, most, "one chute per ingredient fits along its back")


func test_the_pellet_mill_needs_steam_at_its_back():
	var pm := _station(&"pellet_mill", Vector2i(0, 0))  # 2x3 facing east: 3 wide, 2 tall
	_give(pm, &"cattle_mash", 6)
	_run(data.recipe(&"pellet_cattle").time + 1.0)
	assert_eq(_count(pm, &"hot_cattle_pellets"), 0, "no steam, no pellets")
	assert_string_contains(w.machines.idle_reason(pm), "Steam")
	_tank(Vector2i(-2, 0), &"steam", 400.0)
	_run(data.recipe(&"pellet_cattle").time + 1.0)
	assert_eq(_count(pm, &"hot_cattle_pellets"), 6)


func test_each_species_runs_through_cooler_and_screener():
	for s: StringName in SPECIES:
		var cooler := _station(&"pellet_cooler", Vector2i(0, 0))
		var screener := _station(&"pellet_screener", Vector2i(0, 4))
		w.machines.set_recipe(cooler, data.recipe(StringName("cool_%s_pellets" % s)))
		w.machines.set_recipe(screener, data.recipe(StringName("screen_%s_pellets" % s)))
		_give(cooler, StringName("hot_%s_pellets" % s), 6)
		_give(screener, StringName("cooled_%s_pellets" % s), 6)
		_run(4.5)
		assert_eq(_count(cooler, StringName("cooled_%s_pellets" % s)), 6, "%s pellets cooled" % s)
		assert_eq(_count(screener, StringName("%s_feed" % s)), 5, "%s feed screened" % s)
		assert_eq(_count(screener, StringName("%s_mash" % s)), 1, "%s fines come back as mash" % s)
		w.buildings.remove_at(Vector2i(0, 0))
		w.buildings.remove_at(Vector2i(0, 4))


func test_screened_fines_leave_by_the_back_and_feed_by_the_front():
	var screener := _station(&"pellet_screener", Vector2i(0, 0))
	_place(&"belt", Vector2i(-1, 0), Facing.NORTH)
	_place(&"belt", Vector2i(2, 0))
	_place(&"belt", Vector2i(3, 0))
	w.machines.set_recipe(screener, data.recipe(&"screen_hog_pellets"))
	_give(screener, &"cooled_hog_pellets", 12)
	_run(data.recipe(&"screen_hog_pellets").time * 2.0 + 1.5)
	assert_gt(_on_belts(&"hog_feed"), 0, "feed goes out the front")
	assert_gt(_on_belts(&"hog_mash"), 0, "fines go out the back")
	for e: Array in w.belts.all_items():
		var item := e[3] as ItemDef
		var tile: Vector2i = e[0]
		if item.id == &"hog_mash":
			assert_eq(tile.x, -1, "fines only on the back belt")
		elif item.id == &"hog_feed":
			assert_gt(tile.x, 1, "feed only on the front belt")


func test_mash_goes_from_pellet_mill_through_cooler_to_screener_by_belt():
	# Pellet mill (3x2 east) -> belt -> chute -> cooler (2x2) -> belt -> chute -> screener (2x2) -> belt.
	var pm := _station(&"pellet_mill", Vector2i(0, 0))
	_tank(Vector2i(-2, 0), &"steam", 1000.0)
	_give(pm, &"cattle_mash", 12)
	_place(&"belt", Vector2i(3, 0))
	_place(&"chute", Vector2i(4, 0))
	var cooler := _station(&"pellet_cooler", Vector2i(5, 0))
	_place(&"belt", Vector2i(7, 0))
	_place(&"chute", Vector2i(8, 0))
	var screener := _station(&"pellet_screener", Vector2i(9, 0))
	_place(&"belt", Vector2i(11, 0))
	_place(&"belt", Vector2i(12, 0))
	_run(30.0)
	assert_eq(_count(pm, &"hot_cattle_pellets") + _count(cooler, &"cooled_cattle_pellets"), 0, "nothing left waiting")
	assert_eq(_on_belts(&"cattle_feed") + _count(screener, &"cattle_feed"), 10, "12 mash became 10 feed")
	assert_eq(_count(screener, &"cattle_mash"), 2, "and 2 mash of fines (no back belt here)")


func test_barns_raise_more_on_species_feed():
	var coop := _station(&"chicken_coop", Vector2i(0, 0))
	_tank(Vector2i(-2, 0), &"water", 400.0)
	w.machines.set_recipe(coop, data.recipe(&"hens_poultry_feed"))
	_give(coop, &"poultry_feed", 3)
	_run(data.recipe(&"hens_poultry_feed").time + 1.0)
	assert_eq(_count(coop, &"egg"), 6)
	# More product per craft, or the same product sooner, than the grain recipes.
	var pairs := [[&"cows_cattle_feed", &"cows_premium_feed"], [&"steer_cattle_feed", &"steer_corn"], [&"pigs_hog_feed", &"pigs_soy_meal"],
		[&"hens_poultry_feed", &"hens_corn"], [&"broilers_poultry_feed", &"broilers_corn"]]
	for p: Array in pairs:
		var feed := data.recipe(p[0])
		var old := data.recipe(p[1])
		assert_eq(feed.category, old.category, "%s runs in the same barn" % p[0])
		assert_gt(_output_value(feed) / feed.time, _output_value(old) / old.time, "%s out-raises %s" % p)
		assert_lt(_input_value(feed), _output_value(feed), "%s is worth feeding" % p[0])
	var feeds := [&"cows_cattle_feed", &"steer_cattle_feed", &"pigs_hog_feed", &"hens_poultry_feed", &"broilers_poultry_feed"]
	for b: StringName in [&"cattle_barn", &"pig_barn", &"chicken_coop"]:
		assert_false(feeds.has(data.recipes_for(data.building(b))[0].id), "%s keeps its grain recipe as the default" % b)


func _output_value(r: RecipeDef) -> float:
	var v := 0.0
	for a in r.outputs:
		if a.item.id != &"manure":
			v += a.amount * a.item.value
	for f in r.fluid_outputs:
		v += f.amount * f.fluid.value
	return v


func _input_value(r: RecipeDef) -> float:
	var v := 0.0
	for a in r.inputs:
		v += a.amount * a.item.value
	return v


func test_screening_adds_value_and_fines_are_conserved():
	for s: StringName in SPECIES:
		var r := data.recipe(StringName("screen_%s_pellets" % s))
		var out := 0
		for a in r.outputs:
			out += a.amount
		assert_eq(out, r.inputs[0].amount, "%s: nothing is lost in the screener" % s)
		assert_eq(r.outputs[1].item, data.item(StringName("%s_mash" % s)), "%s fines are the same mash" % s)
		assert_gt(data.item(StringName("%s_feed" % s)).value, data.item(StringName("cooled_%s_pellets" % s)).value)


func test_feed_mill_research_and_tab():
	var r := data.research_def(&"feed_mill")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"livestock")), "after Livestock")
	for id: StringName in BUILDINGS:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
		assert_eq(data.building(id).category, &"animals")
	for rec: RecipeDef in r.unlocks_recipes:
		assert_not_null(data.recipe(rec.id), rec.id)
	assert_eq(r.unlocks_recipes.size(), 18)
	assert_true(data.building(&"pellet_mill").fluid_ports, "steam by pipe")
	assert_true(data.building(&"pellet_screener").back_output, "fines out the back")
	assert_eq(data.buildings_in(&"animals").size(), 9, "four animal buildings and five for the feed mill: keys 1-9")
	for t in GameData.CATEGORIES:
		if t[0] == &"animals":
			assert_eq(t[1], "Animals & feed")
	assert_eq(data.problems(), PackedStringArray())


func test_feed_mill_stays_locked_until_researched():
	var fresh := World.new(data, 7)
	assert_false(fresh.research.is_building_unlocked(data.building(&"pellet_mill")))
	assert_false(fresh.research.is_recipe_unlocked(data.recipe(&"cows_cattle_feed")))


func test_pellet_mill_saves_its_recipe():
	var pm := _station(&"pellet_mill", Vector2i(0, 0))
	w.machines.set_recipe(pm, data.recipe(&"pellet_poultry"))
	_run(1.0)
	var loaded := World.new(data, 42)
	var report := SaveGame.load_into(loaded, SaveGame.to_dict(w))
	assert_true(report.ok, report.error)
	var b: PlacedBuilding = loaded.buildings.building_at(Vector2i(0, 0))
	assert_not_null(b)
	assert_eq(b.def, data.building(&"pellet_mill"))
	assert_eq(loaded.machines.recipe_for(b), data.recipe(&"pellet_poultry"))
