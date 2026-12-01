class_name DayNight
extends CanvasModulate
## Tints the world (not the HUD) by time of day: bluish and darker at night,
## warm at dawn and dusk. Purely visual; the simulation runs the same.

const NIGHT := Color(0.50, 0.56, 0.78)
const DUSK := Color(1.0, 0.86, 0.72)

var _runner: SimRunner


## Follows the clock of `runner`'s world.
func setup(runner: SimRunner) -> void:
	_runner = runner


func _process(_delta: float) -> void:
	if _runner == null or _runner.world == null:
		return
	var tick := _runner.world.tick
	var light := Calendar.daylight(tick)
	# Warm tint strongest halfway through dawn and dusk.
	var warm := 1.0 - absf(light - 0.5) * 2.0
	color = NIGHT.lerp(Color.WHITE, light).lerp(DUSK, warm * 0.5)
