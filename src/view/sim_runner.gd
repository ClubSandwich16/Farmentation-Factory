class_name SimRunner
extends Node
## Drives the World's fixed tick from the frame loop and handles the
## pause and game-speed keys. Holds no game rules itself.

## Emitted when pause or speed changes, for the HUD.
signal clock_changed

var clock := SimClock.new()
var world: World
## Average milliseconds per tick over recent frames (for the HUD).
var tick_ms := 0.0


## Starts running `p_world`.
func setup(p_world: World) -> void:
	world = p_world


func _process(delta: float) -> void:
	if world == null:
		return
	var n := clock.advance(delta)
	if n == 0:
		return
	var t0 := Time.get_ticks_usec()
	for i in n:
		world.step()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / n
	tick_ms = lerpf(tick_ms, ms, 0.1)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("sim_pause"):
		clock.paused = not clock.paused
	elif event.is_action_pressed("sim_faster"):
		clock.change_speed(1)
	elif event.is_action_pressed("sim_slower"):
		clock.change_speed(-1)
	else:
		return
	clock_changed.emit()
	get_viewport().set_input_as_handled()
