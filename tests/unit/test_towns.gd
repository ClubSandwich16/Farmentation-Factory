extends GutTest
## Towns: contract destinations out on the map with their own freight depots.

var data: GameData


func before_all() -> void:
	data = GameData.load_default()


func _finish(w: World, id: StringName) -> void:
	var c := w.contracts.contract(id)
	w.contracts.set_active(c)
	for a in c.requirements:
		w.pockets.insert(a.item, a.amount)
	w.contracts.deliver_from(w.pockets)


func _open_millbrook(w: World) -> void:
	for id: StringName in [&"first_harvest", &"flour", &"pig_feed"]:
		_finish(w, id)


func test_a_town_appears_when_its_contract_opens():
	var w := World.new(data, 7)
	var mill := w.towns.town(&"millbrook")
	w.towns.ensure()
	assert_null(w.towns.depot_of(mill), "no depot before any of its contracts opens")
	watch_signals(w.towns)
	_open_millbrook(w)
	w.towns.ensure()
	var depot := w.towns.depot_of(mill)
	assert_not_null(depot)
	assert_signal_emitted(w.towns, "town_appeared")
	assert_eq(w.towns.town_of(depot), mill)
	var dist := Vector2(depot.origin).length()
	assert_between(dist, float(mill.distance - TownSystem.SEARCH - 2), float(mill.distance + TownSystem.SEARCH + 2), "about its distance out")
	for t in depot.tiles():
		assert_true(w.terrain.can_build(t), "on land")
	assert_null(w.towns.depot_of(w.towns.town(&"ashford")), "Ashford waits for its own contract")


func test_towns_sit_in_the_same_place_for_the_same_seed():
	var a := World.new(data, 1234)
	var b := World.new(data, 1234)
	var c := World.new(data, 99)
	var mill := data.towns[0]
	assert_eq(a.towns.find_site(mill), b.towns.find_site(mill))
	assert_ne(a.towns.ideal_tile(mill), c.towns.ideal_tile(mill), "another seed, another place")
	assert_ne(a.towns.ideal_tile(data.towns[0]), a.towns.ideal_tile(data.towns[1]), "towns differ")


func test_farther_contracts_have_farther_towns():
	var near := data.towns.filter(func(t: TownDef) -> bool: return t.id == &"millbrook")[0] as TownDef
	var far := data.towns.filter(func(t: TownDef) -> bool: return t.id == &"ashford")[0] as TownDef
	assert_gt(far.distance, near.distance)
	for c in data.contracts:
		if c.route == &"truck":
			assert_not_null(c.town, "%s names its town" % c.id)


func test_players_cant_build_or_remove_depots():
	var w := World.new(data, 7)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var def := data.building(&"freight_depot")
	assert_false(data.buildings_in(&"logistics").has(def), "not on the toolbar")
	assert_false(w.can_place(def, Vector2i(3, 3), Facing.NORTH))
	_open_millbrook(w)
	w.towns.ensure()
	var depot := w.towns.depot_of(w.towns.town(&"millbrook"))
	assert_null(w.deconstruct(depot.origin, w.pockets), "can't be removed")
	assert_not_null(w.towns.depot_of(w.towns.town(&"millbrook")))


func test_town_depots_survive_a_save():
	var w := World.new(data, 7)
	_open_millbrook(w)
	w.towns.ensure()
	var at := w.towns.depot_of(w.towns.town(&"millbrook")).origin
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	var depot := w2.towns.depot_of(w2.towns.town(&"millbrook"))
	assert_not_null(depot)
	assert_eq(depot.origin, at, "same place")
	var n := 0
	for b: PlacedBuilding in w2.buildings.buildings.values():
		if b.def.freight_depot:
			n += 1
	assert_eq(n, 1, "no second depot")


func test_old_player_built_depots_are_removed_and_refunded():
	var w := World.new(data, 7)
	var d := SaveGame.to_dict(w)
	d["format"] = 25
	d["buildings"].append({"id": "freight_depot", "x": 5, "y": 5, "facing": 0, "uid": 999})
	var money: int = d["economy"]["money"]
	var w2 := World.new(data, 7)
	var report := SaveGame.load_into(w2, d)
	assert_true(report.ok, report.error)
	assert_null(w2.buildings.building_at(Vector2i(5, 5)), "the old depot is gone")
	assert_eq(w2.economy.money, money + 200, "refunded")


func test_direction_words():
	assert_eq(TownSystem.direction_word(Vector2i(10, 0)), "east")
	assert_eq(TownSystem.direction_word(Vector2i(0, -10)), "north")
	assert_eq(TownSystem.direction_word(Vector2i(-10, 10)), "south-west")
