class_name ShipView
extends Node2D
## Draws the harbour ships (ShippingSystem): tied up in their quay's basin with
## crates on deck for the cargo aboard, sliding out of the basin and fading as
## they put to sea, and back in when they return. While a ship is away, a
## small label above the quay says where it went and how long it has left.

const HULL := Color(0.22, 0.26, 0.34)
const DECK := Color(0.78, 0.66, 0.48)
const CABIN := Color(0.95, 0.94, 0.9)
const FUNNEL := Color(0.85, 0.3, 0.24)
const CRATE := Color(0.82, 0.62, 0.34)
## Share of each voyage leg spent in sight of the quay (leaving or arriving).
const IN_SIGHT := 0.2

var _world: World


## Starts drawing `world`'s ships.
func setup(world: World) -> void:
	_world = world


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	var ts := float(TileGrid.TILE_SIZE)
	var shipping := _world.shipping
	for port in shipping.ports():
		var quay := _world.towns.quay_of(_world.towns.town(port))
		var s := shipping.ship(port)
		if quay == null or s == null:
			continue
		var area := Rect2(TileGrid.tile_to_world(quay.origin), Vector2(quay.size()) * ts)
		# The ship's berth: the middle of the basin below the wharf.
		var berth := area.position + Vector2(area.size.x * 0.5, area.size.y * 0.67)
		var p := s.leg_progress()
		var off := 0.0
		var alpha := 1.0
		match s.state:
			ShippingSystem.State.OUTBOUND:
				var k := clampf(p / IN_SIGHT, 0.0, 1.0)
				off = k * ts * 1.2
				alpha = 1.0 - k
			ShippingSystem.State.RETURNING:
				var k := clampf((1.0 - p) / IN_SIGHT, 0.0, 1.0)
				off = k * ts * 1.2
				alpha = 1.0 - k
		if alpha > 0.01:
			var fill := float(s.aboard()) / ShippingSystem.CAPACITY
			_ship(berth + Vector2(0, off), ts, alpha, fill)
		if s.state != ShippingSystem.State.DOCKED:
			_label(area, shipping.status(port))


## A small cargo ship facing east: hull, deck, crates for `fill` (0..1) of a
## full hold, and a cabin with a funnel at the stern.
func _ship(at: Vector2, ts: float, alpha: float, fill: float) -> void:
	var a := Color(1, 1, 1, alpha)
	var half := Vector2(ts * 1.55, ts * 0.42)
	var hull := PackedVector2Array([
		at + Vector2(-half.x, -half.y), at + Vector2(half.x * 0.72, -half.y), at + Vector2(half.x, 0),
		at + Vector2(half.x * 0.72, half.y), at + Vector2(-half.x, half.y),
	])
	# Wake / shadow first, then the hull and deck.
	draw_colored_polygon(_shift(hull, Vector2(2, 3)), Color(0, 0, 0, 0.25 * alpha))
	draw_colored_polygon(hull, HULL * a)
	var deck := Rect2(at - half + Vector2(4, 4), Vector2(half.x * 1.62, half.y * 2.0 - 8))
	draw_rect(deck, DECK * a)
	# Cabin and funnel at the stern (west end).
	var cabin := Rect2(deck.position + Vector2(2, 2), Vector2(ts * 0.42, deck.size.y - 4))
	draw_rect(cabin, CABIN * a)
	draw_rect(Rect2(cabin.position + Vector2(cabin.size.x * 0.3, cabin.size.y * 0.25), Vector2(cabin.size.x * 0.4, cabin.size.y * 0.5)), FUNNEL * a)
	# Crates: up to 8, two rows of four, for how full the hold is.
	var crates := ceili(fill * 8.0) if fill > 0.0 else 0
	var cs := (deck.size.y - 6) * 0.5
	for i in crates:
		var col := i % 4
		var row := floori(i / 4.0)
		var r := Rect2(Vector2(cabin.end.x + 4 + col * (cs + 3), deck.position.y + 2 + row * (cs + 2)), Vector2(cs, cs))
		draw_rect(r, CRATE * a)
		draw_rect(r, HULL * Color(1, 1, 1, 0.6 * alpha), false, 1.0)


## A dark tag above the quay with `text`.
func _label(area: Rect2, text: String) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var at := Vector2(area.get_center().x, area.position.y - 12)
	draw_rect(Rect2(at - Vector2(w * 0.5 + 5, 14), Vector2(w + 10, 19)), Color(0, 0, 0, 0.5))
	draw_string(font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)


static func _shift(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for pt in points:
		out.append(pt + by)
	return out
