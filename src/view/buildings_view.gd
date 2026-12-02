class_name BuildingsView
extends Node2D
## Draws every placed building. Buildings don't move, so this only redraws
## when the BuildingGrid says something changed; the camera handles panning.

var _grid: BuildingGrid
var _belts: BeltSystem
var _world: World


## Starts drawing `world`'s buildings and redraws whenever they change.
func setup(world: World) -> void:
	_world = world
	_grid = world.buildings
	_belts = world.belts
	_grid.changed.connect(queue_redraw)
	world.trenches.changed.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	if _grid == null:
		return
	var ts := float(TileGrid.TILE_SIZE)
	for b: PlacedBuilding in _grid.buildings.values():
		var rect := Rect2(TileGrid.tile_to_world(b.origin), Vector2(b.size()) * ts)
		if b.def.is_underpass():
			BuildingPainter.draw_underpass(self, rect, b.facing, _belts.underpass_role(b.origin), b.def.color)
			continue
		if b.def.is_belt():
			var spot := _belts.spot_at(b.origin)
			if spot and spot.index == 0 and spot.line.is_curve():
				BuildingPainter.draw_belt_curve(self, rect, b.facing, spot.line.curve_from, b.def.color)
				continue
		if b.def.defense == &"fence":
			var mask := 0
			for f in 4:
				var n := _world.buildings.building_at(b.origin + Facing.to_vector(f))
				if n and (n.def.defense == &"fence" or n.def.defense == &"gate"):
					mask |= 1 << f
			BuildingPainter.draw_fence(self, rect, mask, b.def.color)
			continue
		if b.def.trench:
			var tmask := 0
			for f in 4:
				var nt := b.origin + Facing.to_vector(f)
				if _world.trenches.is_trench(nt) or _world.terrain.ground_at(nt) == Terrain.Ground.WATER:
					tmask |= 1 << f
			BuildingPainter.draw_trench(self, rect, tmask, _world.trenches.is_wet(b.origin), b.def.color)
			continue
		if b.def.rail:
			BuildingPainter.draw_rail(self, rect, _world.rails.rail_mask(b.origin), b.def.color)
			continue
		if b.def.road:
			BuildingPainter.draw_road(self, rect, _world.trucks.road_mask(b.origin), b.def.color)
			continue
		if b.def.fluid_role == &"pipe":
			BuildingPainter.draw_pipe(self, rect, _world.fluids.connection_mask(b), b.def.color)
			continue
		BuildingPainter.draw(self, b.def, rect, b.facing)
		if b.def.item_source:
			var item := _world.sources.item_for(b)
			if item:
				ItemIcons.draw_item(self, item, rect.get_center(), rect.size.x * 0.26)
