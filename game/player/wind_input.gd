extends Node

const WindSystem := preload("res://systems/wind/wind_system.gd")
const STROKE_INTERVAL := 0.1

@export var field: WindSystem
@export var camera: Camera3D
@export_range(0.25, 3.0) var strength: float = 1.0
@export_range(1.5, 6.0) var radius: float = 2.8

var _stroke := Vector2.ZERO
var _direction := Vector3.ZERO
var _force: float = 0.0
var _interval: float = 0.0
var _last_position := Vector2.ZERO
var _tracking: bool = false
var _holding: bool = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action(&"look") or event.is_action(&"wind_release"):
		if not _stroke.is_zero_approx():
			_emit_stroke()
		_reset_pointer()
	elif event.is_action_released(&"wind_hold"):
		_holding = false
	elif event.is_action_pressed(&"wind_hold"):
		_holding = not _suspended()
	elif event.is_action_pressed(&"wind_increase") or event.is_action_pressed(&"wind_decrease"):
		var step := 1.0 if event.is_action_pressed(&"wind_increase") else -1.0
		if Input.is_action_pressed(&"wind_range"):
			radius = clampf(radius + step * 0.25, 1.5, 6.0)
		else:
			strength = clampf(strength + step * 0.15, 0.25, 3.0)
	elif event is InputEventMouseMotion:
		if _suspended():
			_reset_pointer()
			return
		var motion := event as InputEventMouseMotion
		if _tracking:
			_stroke += (motion.position - _last_position) / get_viewport().get_visible_rect().size.y
		_last_position = motion.position
		_tracking = true


func _suspended() -> bool:
	return Input.is_action_pressed(&"look") or Input.is_action_pressed(&"wind_release")


func _physics_process(delta: float) -> void:
	_interval += delta
	if _interval < STROKE_INTERVAL:
		return
	_interval -= STROKE_INTERVAL
	_emit_stroke()


func _emit_stroke() -> void:
	if not _stroke.is_zero_approx():
		# Project screen up onto the horizontal heading, even when looking down.
		var right := camera.global_basis.x
		_direction = (right * _stroke.x + right.cross(Vector3.UP) * _stroke.y).normalized()
		_force = clampf(_stroke.length() * 45.0, 0.0, 6.0)
		_stroke = Vector2.ZERO
	elif not _holding:
		return
	if _force > 0.0:
		field.emit_gust(camera.global_position, _direction, _force * strength, radius)


func _reset_pointer() -> void:
	_tracking = false
	_stroke = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_holding = false
		_reset_pointer()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_MOUSE_EXIT:
		_reset_pointer()
