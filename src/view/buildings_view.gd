class_name BuildingsView
extends Node2D
## Draws every placed building. Buildings don't move, so this only redraws
## when the BuildingGrid says something changed; the camera handles panning.

var _grid: BuildingGrid


## Starts drawing `grid` and redraws whenever it changes.
func setup(grid: BuildingGrid) -> void:
	_grid = grid
	_grid.changed.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	if _grid == null:
		return
	var ts := float(TileGrid.TILE_SIZE)
	for b: PlacedBuilding in _grid.buildings.values():
		var rect := Rect2(TileGrid.tile_to_world(b.origin), Vector2(b.size()) * ts)
		BuildingPainter.draw(self, b.def, rect, b.facing)
