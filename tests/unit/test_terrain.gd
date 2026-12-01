extends GutTest
## Generated land: deterministic per seed, varied, open near the start,
## rock can't be farmed, and saves carry the seed.

var data: GameData


func before_all() -> void:
	data = GameData.load_default()


func _ground_counts(land: Terrain, chunks: int) -> Dictionary:
	var counts := {}
	for cy in range(-chunks, chunks):
		for cx in range(-chunks, chunks):
			for g in land.chunk(Vector2i(cx, cy)).ground:
				counts[g] = counts.get(g, 0) + 1
	return counts


func test_same_seed_makes_the_same_land():
	var a := Terrain.new(1234)
	var b := Terrain.new(1234)
	for t in [Vector2i(0, 0), Vector2i(-77, 300), Vector2i(5000, -4321)]:
		assert_eq(a.elevation_at(t), b.elevation_at(t))
		assert_eq(a.ground_at(t), b.ground_at(t))
		assert_eq(a.natural_fertility(t), b.natural_fertility(t))


func test_different_seeds_make_different_land():
	var a := Terrain.new(1)
	var b := Terrain.new(2)
	var same := 0
	for i in 200:
		var t := Vector2i(i * 13 - 900, i * 7 + 400)
		if is_equal_approx(a.elevation_at(t), b.elevation_at(t)):
			same += 1
	assert_lt(same, 10)


func test_chunk_edges_join_up():
	# A tile asked for directly matches the same tile read from its chunk,
	# including at negative coordinates and chunk borders.
	var land := Terrain.new(99)
	for t in [Vector2i(-1, -1), Vector2i(-32, 31), Vector2i(32, -33), Vector2i(63, 64)]:
		var c := land.chunk(TileGrid.tile_to_chunk(t))
		assert_eq(c.ground[c.index(t)], land.ground_at(t))
	# Heights change smoothly across a chunk border (no seams).
	assert_lt(absf(land.elevation_at(Vector2i(31, 10)) - land.elevation_at(Vector2i(32, 10))), 0.05)


func test_values_are_in_range():
	var land := Terrain.new(55)
	var c := land.chunk(Vector2i(3, -2))
	for i in c.ground.size():
		assert_between(c.elevation[i], 0.0, 1.0)
		assert_between(c.fertility[i], 0.2, 0.95)
		assert_between(c.moisture[i], 0.15, 0.85)


func test_land_is_mostly_grassland():
	var counts := _ground_counts(Terrain.new(42), 4)
	var total := 0
	for g in counts:
		total += counts[g]
	var grassy: int = counts.get(Terrain.Ground.GRASS, 0) + counts.get(Terrain.Ground.MEADOW, 0) + counts.get(Terrain.Ground.DRY_GRASS, 0)
	assert_gt(float(grassy) / total, 0.4, "mostly grassland")
	assert_lt(float(counts.get(Terrain.Ground.ROCK, 0)) / total, 0.2, "rock is the exception")
	assert_lt(float(counts.get(Terrain.Ground.WATER, 0)) / total, 0.2, "water is the exception")


func test_start_area_is_open_for_any_seed():
	for s in [0, 1, 7, 42, 123456, 999999]:
		var land := Terrain.new(s)
		for y in range(-12, 13, 2):
			for x in range(-12, 13, 2):
				assert_ne(land.ground_at(Vector2i(x, y)), Terrain.Ground.ROCK, "seed %d tile %d,%d" % [s, x, y])


func test_rock_cannot_be_tilled_but_can_be_built_on():
	var w := World.new(data, 42)
	var rock := Vector2i.ZERO
	var found := false
	for r in range(20, 400):
		for t in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r), Vector2i(r, r)]:
			if w.terrain.ground_at(t) == Terrain.Ground.ROCK:
				rock = t
				found = true
				break
		if found:
			break
	assert_true(found, "found some rock")
	assert_false(w.terrain.can_till(rock))
	assert_false(w.till(rock))
	assert_not_null(w.place(data.building(&"chest"), rock, Facing.NORTH))


func test_chunk_cache_is_bounded():
	var land := Terrain.new(3)
	for i in Terrain.MAX_CACHED_CHUNKS + 10:
		land.chunk(Vector2i(i, 0))
	assert_lte(land.cached_chunks(), Terrain.MAX_CACHED_CHUNKS)
	# Regenerated land is the same as before.
	assert_eq(land.ground_at(Vector2i(5, 5)), Terrain.new(3).ground_at(Vector2i(5, 5)))


func test_reseed_changes_the_land_and_tells_listeners():
	var land := Terrain.new(1)
	watch_signals(land)
	land.reseed(2)
	assert_signal_emitted(land, "reseeded")
	assert_eq(land.world_seed, 2)
	assert_eq(land.elevation_at(Vector2i(100, 100)), Terrain.new(2).elevation_at(Vector2i(100, 100)))


func test_world_seed_survives_save_and_load():
	var w := World.new(data, 314159)
	var d := SaveGame.to_dict(w)
	assert_eq(d["seed"], 314159)
	assert_eq(d["mined"], [])
	var w2 := World.new(data, 1)
	var report := SaveGame.load_into(w2, d)
	assert_true(report.ok, report.error)
	assert_eq(w2.terrain.world_seed, 314159)
	assert_eq(w2.terrain.elevation_at(Vector2i(80, -40)), w.terrain.elevation_at(Vector2i(80, -40)))
	assert_same(w2.fields.terrain, w2.terrain, "fields read the reloaded land")


func test_format_9_saves_load_with_seed_zero():
	var d := SaveGame.to_dict(World.new(data, 777))
	d["format"] = 9
	d.erase("seed")
	var w := World.new(data, 777)
	var report := SaveGame.load_into(w, d)
	assert_true(report.ok, report.error)
	assert_eq(report.loaded_from_version, 9)
	assert_eq(w.terrain.world_seed, 0)


# --- Biomes, water and deposits ---

## First tile (searching outward from `from`) where `pred` holds, or null.
func _find(land: Terrain, pred: Callable, from: Vector2i = Vector2i.ZERO, reach: int = 600) -> Variant:
	for r in range(0, reach, 3):
		for k in range(-r, r + 1, 3):
			for t in [from + Vector2i(k, -r), from + Vector2i(k, r), from + Vector2i(-r, k), from + Vector2i(r, k)]:
				if pred.call(t):
					return t
	return null


func test_every_biome_and_ground_appears():
	var land := Terrain.new(42)
	var biomes := {}
	var grounds := {}
	for cy in range(-8, 8):
		for cx in range(-8, 8):
			var c := land.chunk(Vector2i(cx, cy))
			for b in c.biome:
				biomes[b] = true
			for g in c.ground:
				grounds[g] = true
	for b in Terrain.Biome.values():
		assert_true(biomes.has(b), "%s appears" % Terrain.biome_name(b))
	for g in Terrain.Ground.values():
		assert_true(grounds.has(g), "%s appears" % Terrain.ground_name(g))


func test_start_area_has_no_water_trees_or_deposits():
	for s in [0, 1, 7, 42, 123456, 999999]:
		var land := Terrain.new(s)
		for y in range(-14, 15):
			for x in range(-14, 15):
				var t := Vector2i(x, y)
				assert_ne(land.ground_at(t), Terrain.Ground.WATER, "seed %d tile %s" % [s, t])
				assert_eq(land.deposit_at(t), Terrain.Deposit.NONE, "seed %d tile %s" % [s, t])


func test_deposits_sit_in_their_biomes():
	var land := Terrain.new(42)
	var by_kind := {}
	for cy in range(-6, 6):
		for cx in range(-6, 6):
			var c := land.chunk(Vector2i(cx, cy))
			for i in c.deposit.size():
				var key := [c.deposit[i], c.biome[i]]
				by_kind[key] = by_kind.get(key, 0) + 1
				if c.deposit[i] != Terrain.Deposit.NONE:
					assert_gt(c.deposit_amount[i], 0)
					assert_ne(c.ground[i], Terrain.Ground.WATER)
	assert_gt(by_kind.get([Terrain.Deposit.TREES, Terrain.Biome.FOREST], 0), 200, "forests are full of trees")
	assert_gt(by_kind.get([Terrain.Deposit.STONE, Terrain.Biome.HILLS], 0), 50, "stone in the hills")
	assert_eq(by_kind.get([Terrain.Deposit.STONE, Terrain.Biome.PRAIRIE], 0), 0, "no stone on prairie")
	var clay: int = by_kind.get([Terrain.Deposit.CLAY, Terrain.Biome.RIVER_VALLEY], 0) + by_kind.get([Terrain.Deposit.CLAY, Terrain.Biome.WETLANDS], 0)
	assert_gt(clay, 20, "clay by rivers and in wetlands")


func test_cannot_build_or_farm_on_water():
	var w := World.new(data, 42)
	var water: Variant = _find(w.terrain, func(t: Vector2i) -> bool: return w.terrain.ground_at(t) == Terrain.Ground.WATER)
	assert_not_null(water)
	assert_false(w.terrain.can_build(water))
	assert_null(w.place(data.building(&"chest"), water, Facing.NORTH))
	assert_false(w.till(water))


func test_trees_block_building_until_chopped():
	var w := World.new(data, 42)
	var tree: Variant = _find(w.terrain, func(t: Vector2i) -> bool: return w.terrain.deposit_at(t) == Terrain.Deposit.TREES)
	assert_not_null(tree)
	assert_null(w.place(data.building(&"chest"), tree, Facing.NORTH), "trees in the way")
	assert_false(w.till(tree))
	w.terrain.take(tree, 100)
	assert_eq(w.terrain.deposit_at(tree), Terrain.Deposit.NONE, "cleared")
	assert_not_null(w.place(data.building(&"chest"), tree, Facing.NORTH))


func test_gathering_by_hand_fills_pockets_and_uses_up_the_deposit():
	var w := World.new(data, 42)
	var tree: Variant = _find(w.terrain, func(t: Vector2i) -> bool: return w.terrain.deposit_at(t) == Terrain.Deposit.TREES)
	var logs := data.item(&"log")
	var size := w.terrain.deposit_left(tree)
	w.player.teleport(TileGrid.tile_center(tree) + Vector2(40, 0))
	assert_true(w.gathering.start(w, tree))
	var per := GatherSystem.ticks_for(data.deposit(Terrain.Deposit.TREES))
	for i in per - 1:
		w.step()
	assert_eq(w.pockets.count(logs), 0, "not yet")
	w.step()
	assert_eq(w.pockets.count(logs), 1)
	assert_eq(w.terrain.deposit_left(tree), size - 1)
	for i in per * size:
		w.step()
	assert_eq(w.pockets.count(logs), size, "chopped the whole tree")
	assert_eq(w.terrain.deposit_at(tree), Terrain.Deposit.NONE)
	assert_null(w.gathering.target, "stopped by itself")


func test_gathering_stops_when_pockets_are_full():
	var w := World.new(data, 42)
	var stone: Variant = _find(w.terrain, func(t: Vector2i) -> bool: return w.terrain.deposit_at(t) == Terrain.Deposit.STONE)
	assert_not_null(stone)
	var bread := data.item(&"bread")
	w.pockets.insert(bread, bread.stack_size * w.pockets.size())  # Fill every slot.
	var left := w.terrain.deposit_left(stone)
	w.player.teleport(TileGrid.tile_center(stone))
	watch_signals(w.gathering)
	w.gathering.start(w, stone)
	for i in GatherSystem.ticks_for(data.deposit(Terrain.Deposit.STONE)) + 2:
		w.step()
	assert_signal_emitted(w.gathering, "stopped")
	assert_eq(w.terrain.deposit_left(stone), left, "nothing taken")


func test_gathering_nothing_does_nothing():
	var w := World.new(data, 42)
	assert_false(w.gathering.start(w, Vector2i(0, 0)), "the start area is bare")
	assert_null(w.gathering.target)


func test_gathered_deposits_survive_save_and_load():
	var w := World.new(data, 42)
	var clay: Variant = _find(w.terrain, func(t: Vector2i) -> bool: return w.terrain.deposit_at(t) == Terrain.Deposit.CLAY)
	assert_not_null(clay)
	var left := w.terrain.deposit_left(clay)
	w.terrain.take(clay, 3)
	var json := JSON.stringify(SaveGame.to_dict(w))
	var w2 := World.new(data, 5)
	var report := SaveGame.load_into(w2, JSON.parse_string(json))
	assert_true(report.ok, report.error)
	assert_eq(w2.terrain.deposit_left(clay), left - 3)


func test_format_10_saves_load_with_nothing_gathered():
	var d := SaveGame.to_dict(World.new(data, 42))
	d["format"] = 10
	d.erase("mined")
	var w := World.new(data, 1)
	var report := SaveGame.load_into(w, d)
	assert_true(report.ok, report.error)
	assert_true(w.terrain.mined.is_empty())
