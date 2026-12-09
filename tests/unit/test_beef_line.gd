extends GutTest
## The beef line (M12): a steer goes through stun and bleed, hide puller,
## evisceration table, chill cooler and fabrication room, giving beef plus
## blood, hides, offal, fat trim and bone.

const STATIONS := [&"stun_box", &"hide_puller", &"eviscerator", &"chill_cooler", &"fabrication_room"]
const RECIPES := [&"stun_steer", &"pull_hide", &"eviscerate", &"chill_sides", &"fabricate_beef"]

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


func _count(b: PlacedBuilding, id: StringName) -> int:
	return b.machine.output.count(data.item(id))


func test_every_station_does_its_step():
	# Stun box at (0,0) facing east, with a liquids buyer on its front edge to take the blood.
	var stun := w.buildings.place(data.building(&"stun_box"), Vector2i(0, 0), Facing.EAST)
	w.buildings.place(data.building(&"oil_buyer"), Vector2i(2, 0), Facing.NORTH)
	stun.machine.input.insert(data.item(&"steer"), 1)
	_run(data.recipe(&"stun_steer").time + 1.0)
	assert_eq(_count(stun, &"bled_carcass"), 1)
	assert_eq(stun.machine.fluid_out, 0.0, "the blood went into the buyer")
	var cases := [
		[&"hide_puller", &"bled_carcass", {&"skinned_carcass": 1, &"hide": 1}],
		[&"eviscerator", &"skinned_carcass", {&"beef_sides": 1, &"offal": 3}],
		[&"chill_cooler", &"beef_sides", {&"chilled_sides": 1}],
		[&"fabrication_room", &"chilled_sides", {&"beef": 8, &"fat_trim": 2, &"bone": 2}],
	]
	var x := 10
	for c: Array in cases:
		var b := w.buildings.place(data.building(c[0]), Vector2i(x, 0), Facing.EAST)
		assert_not_null(b, "%s placed" % c[0])
		x += 5
		b.machine.input.insert(data.item(c[1]), 1)
		w.step()
		_run(b.machine.recipe.time + 0.5)
		var expected: Dictionary = c[2]
		for id: StringName in expected:
			assert_eq(_count(b, id), expected[id], "%s makes %s" % [c[0], id])


func test_the_stun_box_stops_when_the_blood_has_nowhere_to_go():
	var stun := w.buildings.place(data.building(&"stun_box"), Vector2i(0, 0), Facing.EAST)
	stun.machine.input.insert(data.item(&"steer"), 5)
	_run(60.0)
	assert_lt(_count(stun, &"bled_carcass"), 5, "it stopped once its blood buffer was full")
	assert_string_contains(w.machines.idle_reason(stun), "Blood")


func test_the_chill_cooler_is_the_slow_step():
	var cooler := data.recipe(&"chill_sides").time
	for id in RECIPES:
		if id != &"chill_sides":
			assert_gt(cooler, data.recipe(id).time * 2.0, "chilling is much slower than %s" % id)


func test_a_steer_goes_down_the_whole_line_to_beef():
	# Every station faces east; a one-tile belt and a chute join each to the next.
	# A liquids buyer under the stun box's belt tile takes the blood.
	var at := 0
	var line: Array[PlacedBuilding] = []
	for id: StringName in STATIONS:
		var b := w.buildings.place(data.building(id), Vector2i(at, 0), Facing.EAST)
		assert_not_null(b, "%s placed" % id)
		line.append(b)
		at += b.def.size.x
		if id == &"stun_box":
			assert_not_null(w.buildings.place(data.building(&"oil_buyer"), Vector2i(at, 1), Facing.NORTH))
		if id != &"fabrication_room":
			w.buildings.place(data.building(&"belt"), Vector2i(at, 0), Facing.EAST)
			w.buildings.place(data.building(&"chute"), Vector2i(at + 1, 0), Facing.EAST)
			at += 2
	line[0].machine.input.insert(data.item(&"steer"), 1)
	_run(85.0)
	var fab := line[4]
	assert_eq(_count(fab, &"beef"), 8, "the steer came out as beef")
	assert_eq(_count(fab, &"fat_trim"), 2)
	assert_eq(_count(fab, &"bone"), 2)
	assert_eq(_count(line[1], &"hide"), 1, "the hide stayed in the puller (no belt at its back)")
	assert_eq(_count(line[2], &"offal"), 3)


func test_the_line_pays_better_than_the_packing_plant():
	var line_value := 0.0
	for id in RECIPES:
		var r := data.recipe(id)
		for a in r.outputs:
			if a.item.id in [&"beef", &"hide", &"offal", &"fat_trim", &"bone"]:
				line_value += a.item.value * a.amount
		if r.fluid_out():
			line_value += r.fluid_out().fluid.value * r.fluid_out().amount
	var pack: ItemAmount = data.recipe(&"pack_steer").outputs[0]
	assert_gt(line_value, float(pack.item.value * pack.amount), "the full line is worth building")
	assert_gt(data.recipe(&"fabricate_beef").outputs[0].amount, pack.amount, "more beef per steer than the packing plant")


func test_beef_line_research_unlocks_the_stations():
	var r := data.research_def(&"beef_line")
	assert_not_null(r)
	assert_true(r.prerequisites.has(data.research_def(&"livestock")))
	for id: StringName in STATIONS:
		assert_true(r.unlocks_buildings.has(data.building(id)), id)
		assert_eq(data.building(id).category, &"animals", "%s is on the Animals tab" % id)
	for id: StringName in RECIPES:
		assert_true(r.unlocks_recipes.has(data.recipe(id)), id)
	assert_lte(data.buildings_in(&"animals").size(), 10, "the Animals tab still fits keys 1–0")
	assert_gt(data.fluid(&"blood").value, 0.0, "the liquids buyer takes blood")
	assert_eq(data.problems(), PackedStringArray())


func test_bright_ideas_needs_only_one_technology():
	for a in w.achievements.all:
		if a.id == &"bright_ideas":
			assert_eq(a.amount, 1, "\"Research your first technology\"")
