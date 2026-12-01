class_name CameraController
extends Camera2D
## Top-down camera that follows the farmer. Mouse wheel or trackpad pinch
## zooms; middle- or right-mouse drag (or a two-finger trackpad scroll)
## looks around freely, and the camera glides back to the farmer as soon as
## they walk again.

const ZOOM_MIN := 0.25
const ZOOM_MAX := 3.0
const ZOOM_STEP := 1.15
## How quickly the camera catches up with the farmer (higher = snappier).
const FOLLOW_RATE := 10.0

## The farmer to follow (null: stay put).
var follow: Player = null
## True while looking around away from the farmer.
var free_look := false

var _dragging := false


func _process(delta: float) -> void:
	if follow == null:
		return
	if follow.moving:
		free_look = false
	if not free_look:
		position = position.lerp(follow.position, 1.0 - exp(-FOLLOW_RATE * delta))


## Jumps straight to the farmer (after loading a save, say).
func snap_to_player() -> void:
	free_look = false
	if follow:
		position = follow.position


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
		var rel := (event as InputEventMouseMotion).relative
		if rel != Vector2.ZERO:
			free_look = true
			position -= rel / zoom.x
	elif event is InputEventMagnifyGesture:
		# Trackpad pinch on a Mac.
		zoom_at((event as InputEventMagnifyGesture).factor, get_global_mouse_position())
	elif event is InputEventPanGesture:
		# Two-finger trackpad scroll on a Mac looks around.
		free_look = true
		position += (event as InputEventPanGesture).delta * 12.0 / zoom.x


## Multiply zoom by `factor`. Looking around freely, the world point under
## `anchor` stays fixed on screen; following the farmer, they stay centred.
func zoom_at(factor: float, anchor: Vector2) -> void:
	var new_zoom := clampf(zoom.x * factor, ZOOM_MIN, ZOOM_MAX)
	if is_equal_approx(new_zoom, zoom.x):
		return
	if free_look or follow == null:
		var ratio := zoom.x / new_zoom
		position = anchor + (position - anchor) * ratio
	zoom = Vector2(new_zoom, new_zoom)
