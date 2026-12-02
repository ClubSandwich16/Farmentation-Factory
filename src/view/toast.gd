class_name Toast
extends Label
## A short message at the top of the screen that fades away, e.g. "Game saved".

const SHOW_SECONDS := 2.5

var _tween: Tween


## Emitted for every warning (`bad` message), so a sound can play.
signal warned


## Shows `message`; `bad` colours it as a warning.
func say(message: String, bad := false) -> void:
	if bad:
		warned.emit()
	text = message
	add_theme_color_override("font_color", Color(1.0, 0.6, 0.55) if bad else Color(1, 1, 1))
	modulate.a = 1.0
	show()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(SHOW_SECONDS)
	_tween.tween_property(self, "modulate:a", 0.0, 0.6)
