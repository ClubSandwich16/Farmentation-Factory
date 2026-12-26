extends GutTest
## The stopped-machines report (X): which machines stood still, why, grouped.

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


func _run(w: World, ticks: int) -> void:
	for i in ticks:
		w.step()


func test_a_machine_counts_as_stopped_only_after_a_few_seconds():
	var w := _world()
	var g := _place(w, &"grinder", Vector2i(0, 0))
	_run(w, MachineReport.STOPPED_AFTER_TICKS - 5)
	assert_eq(MachineReport.stopped(w).size(), 0, "a moment's wait isn't a stop")
	_run(w, 10)
	var groups := MachineReport.stopped(w)
	assert_eq(groups.size(), 1)
	assert_eq(groups[0].def, g.def)
	assert_eq(groups[0].kind, MachineSystem.Idle.STARVED)
	assert_string_contains(groups[0].reason, "Wheat")
	assert_eq(groups[0].buildings, [g] as Array[PlacedBuilding])


func test_a_working_machine_is_never_listed_and_its_idle_timer_resets():
	var w := _world()
	var g := _place(w, &"grinder", Vector2i(0, 0))
	_run(w, MachineReport.STOPPED_AFTER_TICKS + 10)
	assert_eq(MachineReport.count_stopped(w), 1)
	g.machine.input.insert(data.item(&"wheat"), 40)
	_run(w, 5)
	assert_eq(g.machine.idle_ticks, 0, "it is working")
	assert_eq(MachineReport.count_stopped(w), 0)


func test_same_building_same_reason_share_a_group_and_jams_come_first():
	var w := _world()
	var a := _place(w, &"grinder", Vector2i(0, 0))
	var b := _place(w, &"grinder", Vector2i(4, 0))
	var jam := _place(w, &"grinder", Vector2i(8, 0))
	# The third grinder's output is full of flour: it backs up.
	jam.machine.output.insert(data.item(&"flour"), 100000)
	jam.machine.input.insert(data.item(&"wheat"), 8)
	_run(w, MachineReport.STOPPED_AFTER_TICKS + 10)
	var groups := MachineReport.stopped(w)
	assert_eq(groups.size(), 2)
	assert_eq(groups[0].kind, MachineSystem.Idle.BACKED_UP, "jams before missing ingredients")
	assert_eq(groups[0].buildings, [jam] as Array[PlacedBuilding])
	assert_string_contains(groups[0].reason, "Output full")
	assert_eq(groups[1].kind, MachineSystem.Idle.STARVED)
	assert_eq(groups[1].buildings, [a, b] as Array[PlacedBuilding], "oldest placed first")
	assert_eq(MachineReport.heading(groups[1]), "2× " + a.def.display_name)
	assert_eq(MachineReport.heading(groups[0]), a.def.display_name)
	assert_eq(MachineReport.count_stopped(w), 3)


func test_a_hand_mill_nobody_cranks_is_listed_as_needing_turning():
	var w := _world()
	var m := _place(w, &"hand_mill", Vector2i(0, 0))
	m.machine.input.insert(data.item(&"wheat"), 4)
	_run(w, MachineReport.STOPPED_AFTER_TICKS + 10)
	var groups := MachineReport.stopped(w)
	assert_eq(groups.size(), 1)
	assert_eq(groups[0].kind, MachineSystem.Idle.NO_POWER)
	assert_eq(w.machines.idle_kind(m), MachineSystem.Idle.NO_POWER)


func test_bigger_groups_come_first_within_a_kind():
	var w := _world()
	_place(w, &"grinder", Vector2i(0, 0))
	_place(w, &"steep_tank", Vector2i(10, 0))
	_place(w, &"steep_tank", Vector2i(10, 6))
	_run(w, MachineReport.STOPPED_AFTER_TICKS + 10)
	var groups := MachineReport.stopped(w)
	assert_eq(groups.size(), 2)
	assert_eq(groups[0].def.id, &"steep_tank")
	assert_eq(groups[0].count(), 2)
	assert_eq(groups[1].def.id, &"grinder")


func test_a_removed_machine_drops_off_the_list():
	var w := _world()
	var g := _place(w, &"grinder", Vector2i(0, 0))
	_run(w, MachineReport.STOPPED_AFTER_TICKS + 10)
	assert_eq(MachineReport.count_stopped(w), 1)
	w.deconstruct(g.origin, Inventory.new(10))
	assert_eq(MachineReport.count_stopped(w), 0)
