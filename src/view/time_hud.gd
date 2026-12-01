class_name TimeHud
extends Label
## Top-right readout of game time and speed, or PAUSED.

@export var runner: SimRunner


func _process(_delta: float) -> void:
	if runner == null or runner.world == null:
		return
	var secs := int(runner.world.seconds())
	var time := "%d:%02d" % [floori(secs / 60.0), secs % 60]
	if runner.clock.paused:
		text = "PAUSED   %s   (Space to resume)" % time
	else:
		var s := runner.clock.speed()
		var speed := ("%sx" % s) if s != floorf(s) else ("%dx" % int(s))
		text = "%s   %s" % [time, speed]
