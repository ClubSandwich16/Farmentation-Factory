extends GutTest
## Blueprints: copy a group of buildings (Ctrl/Cmd+C, drag) and stamp it down
## elsewhere, turned with R if wanted.

var data: GameData


func before_all() -> void:
	data = GameData.load_default()


func _world() -> World:
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	return w


func _place(w: World, id: StringName, tile: Vector2i, facing := Facing.NORTH) -> PlacedBuilding:
	var b := w.place(data.building(id), tile, facing)
	assert_not_null(b, "%s at %s" % [id, tile])
	return b


## A top-left tile where every entry of `bp` fits, searching out from `start`.
func _free_origin(w: World, bp: Blueprint, start: Vector2i) -> Vector2i:
	for r in range(0, 80, 2):
		for at: Vector2i in [start + Vector2i(r, 0), start + Vector2i(0, r), start - Vector2i(r, 0), start - Vector2i(0, r)]:
			var ok := true
			for i in bp.entries.size():
				if not bp.fits(w, i, at):
					ok = false
					break
			if ok:
				return at
	fail_test("no room for the blueprint")
	return start


## A grinder milling corn with a belt off its front, and a chest beside it.
func _little_line(w: World, at: Vector2i) -> Array[PlacedBuilding]:
	var g := _place(w, &"grinder", at, Facing.EAST)
	w.machines.set_recipe(g, data.recipe(&"mill_corn"))
	var belt := _place(w, &"belt", at + Vector2i(g.size().x, 0), Facing.EAST)
	var chest := _place(w, &"chest", at + Vector2i(0, g.size().y))
	return [g, belt, chest]


func test_capture_takes_buildings_touching_the_area_with_offsets_facings_and_settings():
	var w := _world()
	var at := Vector2i(2, 2)
	var line := _little_line(w, at)
	var far := _place(w, &"chest", at + Vector2i(20, 0))
	# Only the grinder's top-left tile, the belt and the chest are inside the box.
	var bp := Blueprint.capture(w, Rect2i(at, Vector2i(3, 3)))
	assert_not_null(bp)
	assert_eq(bp.entries.size(), 3, "the far chest is left out")
	assert_eq(bp.entries[0].def.id, &"grinder")
	assert_eq(bp.entries[0].offset, Vector2i.ZERO)
	assert_eq(bp.entries[0].facing, Facing.EAST)
	assert_eq(bp.entries[0].settings.setting, &"mill_corn")
	assert_eq(bp.entries[1].offset, line[1].origin - at)
	assert_null(bp.entries[2].settings, "a chest has no setting")
	assert_eq(bp.total_price(), line[0].def.price + line[1].def.price + line[2].def.price)
	assert_false(bp.entries.any(func(e: Blueprint.Entry) -> bool: return e.offset == far.origin - at))


func test_capture_of_empty_ground_is_null():
	var w := _world()
	assert_null(Blueprint.capture(w, Rect2i(Vector2i(40, 40), Vector2i(3, 3))))


func test_the_box_shrinks_to_the_buildings_found():
	var w := _world()
	var b := _place(w, &"belt", Vector2i(5, 5))
	var bp := Blueprint.capture(w, Rect2i(Vector2i(0, 0), Vector2i(10, 10)))
	assert_eq(bp.size, Vector2i.ONE)
	assert_eq(bp.source, Vector2i(5, 5), "it remembers where it came from")
	assert_eq(bp.entries[0].offset, Vector2i.ZERO)
	assert_eq(bp.entries[0].def, b.def)


func test_place_builds_copies_with_their_facings_and_recipes_and_pays_for_them():
	var w := _world()
	_little_line(w, Vector2i(2, 2))
	var bp := Blueprint.capture(w, Rect2i(Vector2i(2, 2), Vector2i(4, 4)))
	var to := _free_origin(w, bp, Vector2i(2, 20))
	var money := w.economy.money
	var res := bp.place(w, to)
	assert_eq(res.placed.size(), bp.entries.size())
	assert_eq(res.blocked, 0)
	assert_eq(res.spent, bp.total_price())
	assert_eq(w.economy.money, money - bp.total_price())
	var g := w.buildings.building_at(to)
	assert_eq(g.def.id, &"grinder")
	assert_eq(g.facing, Facing.EAST)
	assert_eq(w.machines.recipe_for(g).id, &"mill_corn", "the copy mills corn too")


func test_place_skips_what_is_in_the_way_and_counts_it():
	var w := _world()
	_little_line(w, Vector2i(2, 2))
	var bp := Blueprint.capture(w, Rect2i(Vector2i(2, 2), Vector2i(4, 4)))
	var to := _free_origin(w, bp, Vector2i(2, 20))
	_place(w, &"chest", to + bp.entries[1].offset)  # Where the belt would go.
	var res := bp.place(w, to)
	assert_eq(res.placed.size(), bp.entries.size() - 1)
	assert_eq(res.blocked, 1)


func test_place_stops_building_when_the_money_runs_out():
	var w := _world()
	_little_line(w, Vector2i(2, 2))
	var bp := Blueprint.capture(w, Rect2i(Vector2i(2, 2), Vector2i(4, 4)))
	var to := _free_origin(w, bp, Vector2i(2, 20))
	w.economy.money = bp.entries[0].def.price
	var res := bp.place(w, to)
	assert_eq(res.placed.size(), 1, "only the grinder was paid for")
	assert_eq(res.unaffordable, bp.entries.size() - 1)
	assert_eq(w.economy.money, 0)


func test_turning_a_belt_row_once_makes_a_column_facing_the_next_way():
	var w := _world()
	_place(w, &"belt", Vector2i(3, 3), Facing.EAST)
	_place(w, &"belt", Vector2i(4, 3), Facing.EAST)
	var bp := Blueprint.capture(w, Rect2i(Vector2i(3, 3), Vector2i(2, 1)))
	var t := bp.rotated(1)
	assert_eq(t.size, Vector2i(1, 2))
	assert_eq(t.entries[0].offset, Vector2i(0, 0))
	assert_eq(t.entries[1].offset, Vector2i(0, 1), "the belt that was east is now south")
	assert_eq(t.entries[0].facing, Facing.SOUTH)
	assert_eq(bp.entries[0].facing, Facing.EAST, "the original is not changed")


func test_a_corner_goes_round_clockwise_and_big_footprints_stay_inside_the_box():
	var w := _world()
	var f := _place(w, &"fermenter", Vector2i(3, 3))  # 3x3, top-left
	_place(w, &"belt", Vector2i(3 + f.size().x, 3), Facing.NORTH)  # top-right corner
	var bp := Blueprint.capture(w, Rect2i(Vector2i(3, 3), Vector2i(4, 3)))
	assert_eq(bp.size, Vector2i(4, 3))
	var t := bp.rotated(1)
	assert_eq(t.size, Vector2i(3, 4))
	assert_eq(t.entries[0].offset, Vector2i(0, 0), "top-left goes to top-right; a 3-wide box has no room either side")
	assert_eq(t.entries[1].offset, Vector2i(2, 3), "top-right goes to bottom-right")
	assert_eq(t.entries[1].facing, Facing.EAST)


func test_four_quarter_turns_and_one_back_turn_agree():
	var w := _world()
	_little_line(w, Vector2i(2, 2))
	var bp := Blueprint.capture(w, Rect2i(Vector2i(2, 2), Vector2i(4, 4)))
	var full := bp.rotated(4)
	var back := bp.rotated(-1)
	var three := bp.rotated(3)
	assert_eq(full.size, bp.size)
	assert_eq(back.size, three.size)
	for i in bp.entries.size():
		assert_eq(full.entries[i].offset, bp.entries[i].offset)
		assert_eq(full.entries[i].facing, bp.entries[i].facing)
		assert_eq(back.entries[i].offset, three.entries[i].offset)
		assert_eq(back.entries[i].facing, three.entries[i].facing)


func test_every_turn_of_a_line_places_without_overlap():
	var w := _world()
	_little_line(w, Vector2i(2, 2))
	var bp := Blueprint.capture(w, Rect2i(Vector2i(2, 2), Vector2i(4, 4)))
	for steps in 4:
		var t := bp.rotated(steps)
		for e in t.entries:
			var r := Rect2i(e.offset, e.size())
			assert_true(Rect2i(Vector2i.ZERO, t.size).encloses(r), "turn %d: %s inside the box" % [steps, e.def.id])
		var res := t.place(w, _free_origin(w, t, Vector2i(2, 30 + steps * 12)))
		assert_eq(res.placed.size(), t.entries.size(), "turn %d placed whole" % steps)
		assert_eq(w.machines.recipe_for(res.placed[0]).id, &"mill_corn")


func test_a_truck_stop_sending_to_a_stop_in_the_group_sends_the_copy_to_the_copy():
	var w := _world()
	var a := _place(w, &"truck_stop", Vector2i(3, 3))
	var b := _place(w, &"truck_stop", Vector2i(3 + a.size().x + 1, 3))
	var outside := _place(w, &"truck_stop", Vector2i(3, 12))
	w.trucks.set_destination(a, b)
	w.trucks.set_destination(b, outside)
	var bp := Blueprint.capture(w, Rect2i(Vector2i(3, 3), Vector2i(b.origin.x - 3 + 1, 1)))
	assert_eq(bp.entries.size(), 2)
	var res := bp.place(w, _free_origin(w, bp, Vector2i(3, 24)))
	var a2 := res.placed[0]
	var b2 := res.placed[1]
	assert_eq(w.trucks.destination_of(a2), b2, "the copy of a sends to the copy of b")
	assert_eq(w.trucks.destination_of(b2), outside, "a stop outside the group stays the destination")


func test_trains_and_town_buildings_are_not_copied():
	var w := _world()
	_place(w, &"chest", Vector2i(3, 3))
	var bp := Blueprint.capture(w, Rect2i(Vector2i(-400, -400), Vector2i(800, 800)))
	for e in bp.entries:
		assert_true(e.def.player_built, "%s is the player's" % e.def.id)
		assert_eq(e.def.train_part, &"")


func test_describe_counts_and_prices():
	var w := _world()
	_place(w, &"belt", Vector2i(3, 3))
	var bp := Blueprint.capture(w, Rect2i(Vector2i(3, 3), Vector2i.ONE))
	assert_string_contains(bp.describe(), "1 building,")
	assert_string_contains(bp.describe(), "1×1 tiles")
