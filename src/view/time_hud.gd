class_name TimeHud
extends Label
## Top-right readout of the day, season and time, and the game speed or PAUSED.

@export var runner: SimRunner


func _process(_delta: float) -> void:
	if runner == null or runner.world == null:
		return
	var time := Calendar.label(runner.world.tick)
	if runner.clock.paused:
		text = "PAUSED   %s   (Space to resume)" % time
	else:
		var s := runner.clock.speed()
		var speed := ("%sx" % s) if s != floorf(s) else ("%dx" % int(s))
		text = "%s   %s" % [time, speed]
	var e := runner.world.economy
	text = "$%d   ·   %d RP      %s" % [e.money, e.points, text]
