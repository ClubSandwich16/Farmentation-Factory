class_name CameraController
extends Camera2D
## Top-down camera: WASD / arrow keys to pan, mouse wheel to zoom toward
## the cursor, middle- or right-mouse drag to pan.

const PAN_SPEED := 900.0 ## Screen pixels per second, independent of zoom.
const ZOOM_MIN := 0.25
const ZOOM_MAX := 3.0
const ZOOM_STEP := 1.15

var _dragging := false


func _process(delta: float) -> void:
	var dir := Input.get_vector("pan_left", "pan_right", "pan_up", "pan_down")
	if dir != Vector2.ZERO:
		position += dir * PAN_SPEED * delta / zoom.x


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_at(ZOOM_STEP, get_global_mouse_position())
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_at(1.0 / ZOOM_STEP, get_global_mouse_position())
		elif mb.button_index in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
			_dragging = mb.pressed
	elif event is InputEventMouseMotion and _dragging:
		position -= (event as InputEventMouseMotion).relative / zoom.x
	elif event is InputEventMagnifyGesture:
		# Trackpad pinch on a Mac.
		zoom_at((event as InputEventMagnifyGesture).factor, get_global_mouse_position())
	elif event is InputEventPanGesture:
		# Two-finger trackpad scroll on a Mac pans the map.
		position += (event as InputEventPanGesture).delta * 12.0 / zoom.x


## Multiply zoom by `factor`, keeping the world point under `anchor` fixed on screen.
func zoom_at(factor: float, anchor: Vector2) -> void:
	var new_zoom := clampf(zoom.x * factor, ZOOM_MIN, ZOOM_MAX)
	if is_equal_approx(new_zoom, zoom.x):
		return
	var ratio := zoom.x / new_zoom
	position = anchor + (position - anchor) * ratio
	zoom = Vector2(new_zoom, new_zoom)
