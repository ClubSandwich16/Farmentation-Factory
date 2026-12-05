extends GutTest

var data: GameData
var wheat: ItemDef
var flour: ItemDef
var bran: ItemDef


func before_all() -> void:
	data = GameData.load_default()
	wheat = data.item(&"wheat")
	flour = data.item(&"flour")
	bran = data.item(&"bran")


func _place(w: World, id: StringName, tile: Vector2i, facing := Facing.NORTH) -> PlacedBuilding:
	var b := w.place(data.building(id), tile, facing)
	assert_not_null(b, "%s at %s" % [id, tile])
	return b


func _run(w: World, ticks: int) -> void:
	for i in ticks:
		w.step()


func test_machines_get_a_default_recipe():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var mill := _place(w, &"grinder", Vector2i(0, 0))
	w.step()
	assert_eq(mill.machine.recipe.id, &"mill_wheat")
	assert_null(_place(w, &"chest", Vector2i(5, 5)).machine)


func test_grinder_turns_wheat_into_flour_and_bran():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var g := _place(w, &"grinder", Vector2i(0, 0))
	g.machine.input.insert(wheat, 8)
	var r := data.recipe(&"mill_wheat")
	var ticks_per_craft := ceili(r.ticks() / g.def.crafting_speed)
	_run(w, ticks_per_craft * 2 + 4)
	assert_eq(g.machine.output.count(flour), 6)
	assert_eq(g.machine.output.count(bran), 2)
	assert_eq(g.machine.input.total(), 0)


func test_slower_machine_takes_longer():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var hand := _place(w, &"hand_mill", Vector2i(0, 0))
	var grinder := _place(w, &"grinder", Vector2i(3, 0))
	hand.machine.input.insert(wheat, 4)
	grinder.machine.input.insert(wheat, 4)
	_run(w, ceili(data.recipe(&"mill_wheat").ticks() / grinder.def.crafting_speed) + 2)
	assert_eq(grinder.machine.output.count(flour), 3)
	assert_eq(hand.machine.output.count(flour), 0, "hand mill runs at half speed")


func test_machine_waits_when_output_is_full():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var g := _place(w, &"grinder", Vector2i(0, 0))
	g.machine.output.insert(flour, 4 * flour.stack_size)
	g.machine.input.insert(wheat, 4)
	_run(w, 600)
	assert_eq(g.machine.input.count(wheat), 4, "doesn't start without room for the products")
	assert_false(g.machine.crafting)


func test_machine_only_accepts_its_ingredients_up_to_two_crafts():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var g := _place(w, &"grinder", Vector2i(0, 0))
	w.step()
	assert_false(Storage.accepts(g, flour))
	for i in 8:
		assert_true(Storage.put(g, wheat))
	assert_false(Storage.put(g, wheat), "two crafts' worth is enough")


func test_changing_recipe_moves_unneeded_ingredients_out():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var g := _place(w, &"grinder", Vector2i(0, 0))
	w.step()
	g.machine.input.insert(wheat, 3)
	w.machines.set_recipe(g, data.recipe(&"mill_corn"))
	assert_eq(g.machine.recipe.id, &"mill_corn")
	assert_eq(g.setting, &"mill_corn")
	assert_eq(g.machine.input.count(wheat), 0)
	assert_eq(g.machine.output.count(wheat), 3)


func test_production_line_with_inserters():
	# Chest of wheat -> inserter -> grinder -> inserter -> chest.
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var src := _place(w, &"chest", Vector2i(0, 1))
	_place(w, &"inserter", Vector2i(1, 1), Facing.EAST)
	var g := _place(w, &"grinder", Vector2i(2, 0))  # Covers (2..3, 0..1).
	_place(w, &"inserter", Vector2i(4, 1), Facing.EAST)
	var dst := _place(w, &"chest", Vector2i(5, 1))
	src.inventory.insert(wheat, 8)
	_run(w, 60 * 30)
	assert_eq(src.inventory.total(), 0)
	assert_eq(dst.inventory.count(flour), 6)
	assert_eq(dst.inventory.count(bran), 2)
	assert_eq(g.machine.input.total() + g.machine.output.total(), 0)


func test_oven_bakes_bread():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var o := _place(w, &"oven", Vector2i(0, 0))
	o.machine.input.insert(flour, 2)
	_run(w, 200)
	assert_eq(o.machine.output.count(data.item(&"bread")), 1)


func test_machine_mid_craft_survives_save_and_load():
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var g := _place(w, &"grinder", Vector2i(0, 0))
	g.machine.input.insert(wheat, 6)
	_run(w, 30)
	assert_true(g.machine.crafting)
	var w2 := World.new(data)
	var report := SaveGame.load_into(w2, JSON.parse_string(JSON.stringify(SaveGame.to_dict(w))))
	assert_true(report.ok, report.error)
	var g2 := w2.buildings.building_at(Vector2i(0, 0))
	assert_true(g2.machine.crafting)
	assert_eq(g2.machine.progress, g.machine.progress)
	assert_eq(g2.machine.input.count(wheat), 2)
	_run(w, 300)
	_run(w2, 300)
	assert_eq(g2.machine.output.count(flour), g.machine.output.count(flour))


func test_inserter_between_machines_picks_what_the_next_one_needs():
	# Grinder output holds bran and flour; the oven only wants flour.
	var w := World.new(data)
	w.research.unlock_everything()
	w.economy.money = 1_000_000
	var g := _place(w, &"grinder", Vector2i(0, 0))
	_place(w, &"inserter", Vector2i(2, 0), Facing.EAST)
	var o := _place(w, &"oven", Vector2i(3, 0))
	g.machine.output.insert(bran, 5)
	g.machine.output.insert(flour, 2)
	_run(w, 400)
	assert_eq(o.machine.output.count(data.item(&"bread")), 1)
	assert_eq(g.machine.output.count(bran), 5, "bran stays behind")


# --- Why a machine waits, and how busy it is ---

func test_idle_reasons_say_what_a_machine_waits_for():
	var wd := World.new(GameData.load_default(), 42)
	wd.research.unlock_everything()
	var d := wd.data
	var steep := wd.buildings.place(d.building(&"steep_tank"), Vector2i(0, 0), Facing.EAST)
	wd.step()
	assert_string_contains(wd.machines.idle_reason(steep), "Corn")
	assert_string_contains(wd.machines.idle_reason(steep), "Water")
	var tank := wd.buildings.place(d.building(&"tank"), Vector2i(-2, 0), Facing.NORTH)
	var net := wd.fluids.network_at(tank.origin)
	net.budget = 1e9
	net.add(d.fluid(&"water"), 1000.0)
	steep.machine.input.insert(d.item(&"corn"), 50)
	for i in 60 * 40:
		wd.step()
	# Nothing piped away from the front: the slurry backs up.
	assert_string_contains(wd.machines.idle_reason(steep), "Steeped corn slurry can't get out")
	assert_lt(steep.machine.busy, 0.9, "it stood still for a while")


func test_a_busy_machine_reads_near_full():
	var wd := World.new(GameData.load_default(), 42)
	wd.research.unlock_everything()
	var d := wd.data
	var steep := wd.buildings.place(d.building(&"steep_tank"), Vector2i(0, 0), Facing.EAST)
	var tank := wd.buildings.place(d.building(&"tank"), Vector2i(-2, 0), Facing.NORTH)
	var net := wd.fluids.network_at(tank.origin)
	net.budget = 1e9
	net.add(d.fluid(&"water"), 5000.0)
	wd.buildings.place(d.building(&"tank"), Vector2i(3, 0), Facing.NORTH)
	wd.buildings.place(d.building(&"tank"), Vector2i(0, -2), Facing.NORTH)
	steep.machine.input.insert(d.item(&"corn"), 100)
	for i in 60 * 60:
		wd.step()
	assert_eq(wd.machines.idle_reason(steep), "")
	assert_gt(steep.machine.busy, 0.8)
	assert_almost_eq(MachineSystem.crafts_per_minute(steep, d.recipe(&"steep_corn")), 5.0, 0.01, "12 s a craft")
