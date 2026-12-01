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


func test_land_has_every_ground_type_in_sensible_amounts():
	var counts := _ground_counts(Terrain.new(42), 4)
	var total := 0
	for g in counts:
		total += counts[g]
	for g in [Terrain.Ground.GRASS, Terrain.Ground.MEADOW, Terrain.Ground.DRY_GRASS, Terrain.Ground.ROCK]:
		assert_true(counts.has(g), "%s appears" % Terrain.ground_name(g))
	assert_gt(float(counts[Terrain.Ground.GRASS]) / total, 0.4, "mostly grass")
	assert_lt(float(counts.get(Terrain.Ground.ROCK, 0)) / total, 0.2, "rock is the exception")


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
