extends GutTest
## The minimap's map <-> world maths and its click-to-look.

var data: GameData


func before_all() -> void:
	data = GameData.load_default()


func _map(w: World) -> Array:
	var ground: GroundView = add_child_autofree(GroundView.new())
	ground.setup(w.terrain)
	var cam: CameraController = add_child_autofree(CameraController.new())
	cam.follow = w.player
	var map: Minimap = add_child_autofree(Minimap.new())
	map.setup(w, ground, cam)
	return [map, cam]


func test_farmer_is_in_the_middle_and_round_trips():
	var w := World.new(data, 3)
	w.player.teleport(Vector2(1000, -500))
	var map: Minimap = _map(w)[0]
	assert_eq(map.world_to_map(w.player.position), map.size * 0.5)
	for p in [Vector2(0, 0), Vector2(1234, 567), Vector2(-800, 2000)]:
		assert_almost_eq(map.map_to_world(map.world_to_map(p)), p, Vector2(0.01, 0.01))


func test_big_map_shows_more_land():
	var w := World.new(data, 3)
	var map: Minimap = _map(w)[0]
	var small_span := map.map_to_world(map.size).x - map.map_to_world(Vector2.ZERO).x
	map.toggle_size()
	var big_span := map.map_to_world(map.size).x - map.map_to_world(Vector2.ZERO).x
	assert_gt(big_span, small_span * 2.0)


func test_clicking_the_map_looks_there():
	var w := World.new(data, 3)
	var parts := _map(w)
	var map: Minimap = parts[0]
	var cam: CameraController = parts[1]
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(10, 10)
	map._gui_input(ev)
	assert_true(cam.free_look)
	assert_almost_eq(cam.position, map.map_to_world(Vector2(10, 10)), Vector2(0.01, 0.01))
