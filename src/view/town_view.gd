class_name TownView
extends Node2D
## Draws the towns around their freight depot or goods yard: a few cottages
## and the town's name. Purely looks: the cottages stand on free land around it
## and step aside if you build there.

## Where cottages stand, in tiles from the depot's origin (outside the ring
## of land kept free for a road).
const HOUSES: Array[Vector2i] = [Vector2i(-3, -2), Vector2i(-3, 1), Vector2i(4, -2), Vector2i(4, 1), Vector2i(0, -3), Vector2i(1, 4), Vector2i(-2, 4), Vector2i(3, -4)]
const WALL := Color(0.92, 0.86, 0.72)
const ROOF := Color(0.72, 0.32, 0.26)
const DOOR := Color(0.38, 0.26, 0.18)

var _world: World


## Starts drawing `world`'s towns.
func setup(world: World) -> void:
	_world = world
	world.towns.town_appeared.connect(func(_t: TownDef) -> void: queue_redraw())
	world.buildings.changed.connect(queue_redraw)
	world.terrain.reseeded.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	var font := ThemeDB.fallback_font
	var ts := float(TileGrid.TILE_SIZE)
	for t in _world.data.towns:
		var depot := _world.towns.anchor_of(t)
		if depot == null:
			continue
		for i in HOUSES.size():
			var tile := depot.origin + HOUSES[i]
			if _world.buildings.building_at(tile) != null or not _world.terrain.can_build(tile) or _world.fields.has(tile):
				continue
			_cottage(TileGrid.tile_to_world(tile), ts, i)
		# Above the depot, or above the loop of track round a goods yard.
		var top := TileGrid.tile_to_world(depot.origin) + Vector2(ts, -10 - (ts if depot.def.goods_yard else 0.0))
		var text := t.display_name
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_rect(Rect2(top - Vector2(w * 0.5 + 6, 18), Vector2(w + 12, 22)), Color(0, 0, 0, 0.45))
		draw_string(font, top - Vector2(w * 0.5, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


## A small cottage filling one tile: walls, a pitched roof and a door.
func _cottage(at: Vector2, ts: float, variant: int) -> void:
	var tint := 0.9 + 0.1 * float(variant % 3)
	var body := Rect2(at + Vector2(ts * 0.15, ts * 0.4), Vector2(ts * 0.7, ts * 0.5))
	draw_rect(body, WALL * tint)
	draw_colored_polygon(PackedVector2Array([at + Vector2(ts * 0.05, ts * 0.42), at + Vector2(ts * 0.5, ts * 0.08), at + Vector2(ts * 0.95, ts * 0.42)]), ROOF * tint)
	draw_rect(Rect2(at + Vector2(ts * 0.44, ts * 0.62), Vector2(ts * 0.14, ts * 0.28)), DOOR)
