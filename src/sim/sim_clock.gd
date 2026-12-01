class_name SimClock
extends RefCounted
## Turns real frame time into a whole number of fixed simulation ticks.
##
## The simulation always advances in equal steps of 1/TICK_RATE seconds, no
## matter how fast the screen redraws. Each frame the view calls `advance()`
## with the frame's real time and runs `World.step()` that many times. Leftover
## time carries over to the next frame, so nothing drifts.

const TICK_RATE := 60
const TICK_SECONDS := 1.0 / TICK_RATE
## Game speeds the player can pick, slowest first.
const SPEEDS: Array[float] = [0.5, 1.0, 2.0, 4.0]
## Never run more than this many ticks in one frame. If the computer can't keep
## up, the game slows down instead of freezing while it tries to catch up.
const MAX_TICKS_PER_FRAME := 8

var paused := false
## Index into SPEEDS.
var speed_index := 1

var _accumulator := 0.0


## Current speed multiplier (1.0 = real time).
func speed() -> float:
	return SPEEDS[speed_index]


## Changes speed by `steps` positions in SPEEDS, clamped to the ends.
func change_speed(steps: int) -> void:
	speed_index = clampi(speed_index + steps, 0, SPEEDS.size() - 1)


## Adds `real_delta` seconds of real time and returns how many ticks to run now.
func advance(real_delta: float) -> int:
	if paused:
		return 0
	_accumulator += maxf(real_delta, 0.0) * speed()
	var ticks := floori(_accumulator / TICK_SECONDS)
	if ticks > MAX_TICKS_PER_FRAME:
		ticks = MAX_TICKS_PER_FRAME
		_accumulator = 0.0  # Drop the backlog rather than chase it.
	else:
		_accumulator -= ticks * TICK_SECONDS
	return ticks


## How far (0..1) real time is between the last tick and the next one.
## Views can use it to draw moving things smoothly between ticks.
func alpha() -> float:
	return clampf(_accumulator / TICK_SECONDS, 0.0, 1.0)
