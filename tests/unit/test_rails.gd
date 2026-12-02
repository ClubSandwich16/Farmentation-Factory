extends GutTest
## Rail track: joining up, shapes, and routes that never reverse.

var data: GameData
var w: World


func before_all() -> void:
	data = GameData.load_default()


func before_each() -> void:
	w = World.new(data, 42)
	w.research.unlock_everything()
	w.economy.money = 1_000_000


func _rail(tiles: Array) -> void:
	for t: Vector2i in tiles:
		w.buildings.place(data.building(&"rail"), t, Facing.NORTH)


func _line(from: Vector2i, to: Vector2i) -> void:
	var step := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
	var t := from
	while true:
		_rail([t])
		if t == to:
			break
		t += step


func test_shapes():
	_line(Vector2i(0, 0), Vector2i(4, 0))  # Straight.
	_line(Vector2i(4, 1), Vector2i(4, 3))  # Corner at (4, 0) becomes a curve.
	_rail([Vector2i(2, 1)])  # A branch makes (2, 0) a junction.
	assert_eq(w.rails.shape_name(Vector2i(1, 0)), "Straight")
	assert_eq(w.rails.shape_name(Vector2i(4, 0)), "Curve")
	assert_eq(w.rails.shape_name(Vector2i(2, 0)), "Junction (3-way)")
	assert_eq(w.rails.shape_name(Vector2i(0, 0)), "End of the line")
	assert_eq(w.rails.rail_mask(Vector2i(4, 0)), (1 << Facing.WEST) | (1 << Facing.SOUTH))


func test_route_follows_the_track_round_curves():
	_line(Vector2i(0, 0), Vector2i(5, 0))
	_line(Vector2i(5, 1), Vector2i(5, 5))
	var r := w.rails.find_route(Vector2i(0, 0), Vector2i(1, 0), Vector2i(5, 5))
	assert_eq(r.size(), 11)
	assert_eq(r[5], Vector2i(5, 0))
	assert_eq(r[-1], Vector2i(5, 5))


func test_no_reversing():
	_line(Vector2i(0, 0), Vector2i(5, 0))
	# Heading east from (2, 0) the train can't get back to (0, 0): dead end ahead.
	assert_eq(w.rails.find_route(Vector2i(2, 0), Vector2i(1, 0), Vector2i(0, 0)), [] as Array[Vector2i])
	# Heading west it can.
	assert_eq(w.rails.find_route(Vector2i(2, 0), Vector2i(-1, 0), Vector2i(0, 0)).size(), 3)
	# No direction given: either way.
	assert_eq(w.rails.find_route(Vector2i(2, 0), Vector2i.ZERO, Vector2i(0, 0)).size(), 3)


func test_a_loop_lets_a_train_turn_round():
	# A rectangle of track: heading east, the way back west is all the way round.
	_line(Vector2i(0, 0), Vector2i(6, 0))
	_line(Vector2i(6, 1), Vector2i(6, 4))
	_line(Vector2i(5, 4), Vector2i(0, 4))
	_line(Vector2i(0, 3), Vector2i(0, 1))
	var r := w.rails.find_route(Vector2i(3, 0), Vector2i(1, 0), Vector2i(2, 0))
	assert_eq(r.size(), 20 - 1 + 1, "round the loop")
	assert_eq(r[1], Vector2i(4, 0))


func test_junction_lets_trains_turn_off():
	_line(Vector2i(0, 0), Vector2i(8, 0))
	_line(Vector2i(4, 1), Vector2i(4, 6))
	var r := w.rails.find_route(Vector2i(0, 0), Vector2i(1, 0), Vector2i(4, 6))
	assert_eq(r.size(), 11)
	var straight := w.rails.find_route(Vector2i(0, 0), Vector2i(1, 0), Vector2i(8, 0))
	assert_eq(straight.size(), 9)


func test_farmer_walks_over_rails():
	_rail([Vector2i(3, 3)])
	assert_false(w.blocks_walking(Vector2i(3, 3)))
