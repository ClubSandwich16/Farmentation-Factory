class_name MachineView
extends Node2D
## Draws what changes on crafting machines every frame: a progress bar while
## crafting, a swatch of the product it's set to make, and a blinking red
## "full" sign when a product can't get out (a co-product jam), and a yellow
## sign when it is stopped mid-craft for want of turning power. `flash`
## rings one machine for a few seconds (the stopped-machines list uses it).

const BAR_BG := Color(0, 0, 0, 0.45)
const BAR_FG := Color(0.45, 0.9, 0.45)
const JAM := Color(0.9, 0.25, 0.2)
## How long `flash` rings a machine, in seconds.
const FLASH_SECONDS := 3.0

var _world: World
var _flash: PlacedBuilding
var _flash_until := 0.0


## Starts drawing the machines of `world`.
func setup(world: World) -> void:
	_world = world


func _process(_delta: float) -> void:
	queue_redraw()


## Rings machine `b` with a pulsing outline for a few seconds.
func flash(b: PlacedBuilding) -> void:
	_flash = b
	_flash_until = Time.get_ticks_msec() / 1000.0 + FLASH_SECONDS


func _draw() -> void:
	if _world == null:
		return
	var cam := get_viewport().get_camera_2d()
	var size := get_viewport_rect().size / cam.zoom
	var view := Rect2(cam.get_screen_center_position() - size * 0.5, size).grow(TileGrid.TILE_SIZE * 3)
	var ts := float(TileGrid.TILE_SIZE)
	var now := Time.get_ticks_msec() / 1000.0
	if _flash and now < _flash_until and _world.buildings.buildings.get(_flash.uid) == _flash:
		var fr := Rect2(TileGrid.tile_to_world(_flash.origin), Vector2(_flash.size()) * ts)
		var pulse := 0.5 + 0.5 * sin(now * 8.0)
		draw_rect(fr.grow(4.0 + 4.0 * pulse), Color(1.0, 0.9, 0.3, 0.35 + 0.5 * pulse), false, 3.0)
	for b: PlacedBuilding in _world.buildings.buildings.values():
		if b.machine == null:
			continue
		var rect := Rect2(TileGrid.tile_to_world(b.origin), Vector2(b.size()) * ts)
		if not view.intersects(rect):
			continue
		var r := b.machine.recipe if b.machine.recipe else _world.machines.recipe_for(b)
		if r and not r.outputs.is_empty():
			ItemIcons.draw_item(self, r.outputs[0].item, rect.position + Vector2(9, 9), 6.0)
		elif r and r.fluid_out():
			# A fluid product: a drop of its colour.
			var at := rect.position + Vector2(9, 10)
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(4.5, 1), at + Vector2(-4.5, 1)]), r.fluid_out().fluid.color)
			draw_circle(at + Vector2(0, 1.5), 4.5, r.fluid_out().fluid.color)
		if b.machine.crafting and _world.power.factor(b) <= 0.0:
			# Stopped mid-craft for want of turning: a yellow badge with a
			# little crank, top right.
			var at := Vector2(rect.end.x - 9, rect.position.y + 9)
			draw_circle(at, 6.5, Color(0, 0, 0, 0.5))
			draw_circle(at, 5.5, Color(0.95, 0.78, 0.2))
			draw_arc(at, 3.0, 0.0, TAU * 0.75, 10, Color(0.2, 0.18, 0.12), 1.5)
		if b.machine.crafting:
			var bar := Rect2(rect.position.x + 5, rect.end.y - 8, rect.size.x - 10, 4)
			draw_rect(bar, BAR_BG)
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * b.machine.fraction(b.def.crafting_speed), bar.size.y)), BAR_FG)
		elif b.machine.contaminated:
			# Contaminated: a green bubbling badge, top left.
			var at := Vector2(rect.position.x + 10, rect.position.y + 10)
			draw_circle(at, 7.5, Color(0, 0, 0, 0.5))
			draw_circle(at, 6.5, Color(0.45, 0.75, 0.2))
			for k in 3:
				var ph := Time.get_ticks_msec() / 300.0 + k * 2.0
				draw_circle(at + Vector2(cos(ph) * 3.0, sin(ph * 1.4) * 3.0), 1.6, Color(0.85, 1.0, 0.6))
		elif _world.machines.is_output_blocked(b) and fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.7:
			# Output full: a red badge with a bar, top right.
			var at := Vector2(rect.end.x - 9, rect.position.y + 9)
			draw_circle(at, 6.5, Color(0, 0, 0, 0.5))
			draw_circle(at, 5.5, JAM)
			draw_line(at - Vector2(3, 0), at + Vector2(3, 0), Color.WHITE, 2.0)
