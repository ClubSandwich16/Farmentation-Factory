class_name InserterView
extends Node2D
## Draws inserter arms, which move every tick, smoothed between ticks.
## The bases are static and drawn by BuildingsView.

var _world: World
var _runner: SimRunner


## Starts drawing the inserters of `world`.
func setup(world: World, runner: SimRunner) -> void:
	_world = world
	_runner = runner


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	var cam := get_viewport().get_camera_2d()
	var size := get_viewport_rect().size / cam.zoom
	var view := Rect2(cam.get_screen_center_position() - size * 0.5, size).grow(TileGrid.TILE_SIZE * 2)
	var alpha := 0.0 if _runner.clock.paused else _runner.clock.alpha()
	var ts := float(TileGrid.TILE_SIZE)
	for b: PlacedBuilding in _world.buildings.buildings.values():
		if not b.def.is_inserter():
			continue
		var c := TileGrid.tile_center(b.origin)
		if not view.has_point(c):
			continue
		var t := InserterSystem.arm_position(b, alpha)
		BuildingPainter.draw_inserter_arm(self, c, b.facing, t, b.def.color, b.hand, ts)
