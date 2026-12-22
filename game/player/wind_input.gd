extends Node

const Flight := preload("res://player/flight_player.gd")
const WindSystem := preload("res://systems/wind/wind_system.gd")
signal wind_sent

const STROKE_INTERVAL := 0.1
const STROKE_IDLE := 0.04
const TURN_COSINE := cos(PI / 4.0)

@export var field: WindSystem
@export var camera: Camera3D
@export_range(0.25, 3.0) var strength: float = 1.0
@export_range(1.5, 6.0) var radius: float = 2.8

@onready var _player := field.player as Flight
@onready var _initial_strength := strength
@onready var _initial_radius := radius

var brush := false
var nib := Vector2.ZERO
var ribbon := PackedVector2Array()
var _segments: Array[Vector4] = []
var _ink := 0.
var _pulse := 0.
var pressure := .0
var _loop := PackedVector2Array()
var _turn := Vector3.ZERO
var _stroke := Vector2.ZERO
var _length := 0.0
var _age := 0.0
var _idle := 0.0
var _last_position := Vector2.ZERO
var _tracking := false
var _holding := false
var _last_gust: WindSystem.Source
var _force := 0.0
var _previous_accumulation: bool


func end_brush() -> void:
	if brush:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	brush = false
	ribbon.clear()
	_segments.clear()
	_clear_stroke()


func reset_simulation() -> void:
	end_brush()
	nib = Vector2.ZERO
	_cancel_input()
	strength = _initial_strength
	radius = _initial_radius
	_last_position = Vector2.ZERO
	_force = 0.0


func _enter_tree() -> void:
	# Keep turns that happen between rendered frames.
	_previous_accumulation = Input.use_accumulated_input
	Input.use_accumulated_input = false


func _exit_tree() -> void:
	Input.use_accumulated_input = _previous_accumulation


func _unhandled_input(event: InputEvent) -> void:
	if _player.free_flight:
		if event.is_action_pressed(&"toggle_look"):
			_cancel_input()
			brush = true
			var area := get_viewport().get_visible_rect().size
			if nib==Vector2.ZERO or not Rect2(Vector2.ZERO,area).has_point(nib):
				nib = area*.5
			Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
			get_viewport().warp_mouse(nib)
			return
		if event.is_action_released(&"toggle_look"):
			if brush:
				_flush_brush()
				brush = false
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if event is InputEventPanGesture:
			if event.shift_pressed:
				radius = clampf(radius-event.delta.y*.085,1.5,6.)
			else:
				strength = clampf(strength-event.delta.y*.042,.25,3.)
			return
		if event.is_action_pressed(&"wind_release"):
			ribbon.clear()
			_cancel_input()
			return
		if event.is_action(&"look"):
			return
		if event.is_action_pressed(&"wind_hold"):
			if not Input.is_action_pressed(&"toggle_look"):
				_holding = true
				blow()
			return
		if event.is_action_released(&"wind_hold"):
			_release_hold()
			return
		if event is InputEventMouseMotion:
			if brush:
				_drag_brush(event.position)
			return
	if event.is_action(&"look") or event.is_action_pressed(&"toggle_look") or event.is_action_pressed(&"wind_release"):
		_finish_stroke()
		_cancel_input()
	elif event.is_action_released(&"wind_hold"):
		_finish_stroke()
		_release_hold()
	elif event.is_action_pressed(&"wind_hold"):
		_holding = not _suspended()
	elif event.is_action_pressed(&"wind_increase") or event.is_action_pressed(&"wind_decrease"):
		var step := 1.0 if event.is_action_pressed(&"wind_increase") else -1.0
		if Input.is_action_pressed(&"wind_range"):
			radius = clampf(radius + step * 0.25, 1.5, 6.0)
		else:
			strength = clampf(strength + step * 0.15, 0.25, 3.0)
	elif event is InputEventMouseMotion:
		if _looking():
			_tracking = false
			return
		# Alt repositions the starting point without tracing the return path.
		var motion := event as InputEventMouseMotion
		if _tracking and not Input.is_action_pressed(&"wind_release"):
			_trace((motion.position - _last_position) / get_viewport().get_visible_rect().size.y)
		_last_position = motion.position
		_tracking = true


func _looking() -> bool:
	return _player.looking or Input.is_action_pressed(&"look")


func _suspended() -> bool:
	return _looking() or Input.is_action_pressed(&"wind_release")


func _trace(step: Vector2) -> void:
	if step.is_zero_approx():
		return
	# Finish the outgoing leg before a corner or reversal can cancel it.
	if _length > 0.0 and _stroke.normalized().dot(step.normalized()) < TURN_COSINE:
		_finish_stroke()
	_stroke += step
	_length += step.length()
	_idle = 0.0


func blow() -> void:
	field.last_blow = field.elapsed
	_force = lerpf(3.15,4.6,smoothstep(.0,1.,pressure)) if _holding else 4.6
	_send(-camera.global_basis.z)
	_pulse = .11


func _physics_process(delta: float) -> void:
	if _player.free_flight:
		_ink -= delta
		if _ink<=0.:
			ribbon.clear()
			_loop.clear()
		if _turn.z!=0.:
			_spin_air()
			_turn = Vector3.ZERO
		if brush and _length>0.:
			_age += delta
			_idle += delta
			if _age>.058 or _idle>=STROKE_IDLE:
				_flush_brush()
		for segment in _segments:
			_paint(segment)
		_segments.clear()
		if brush:
			return
	if _player.free_flight and _holding:
		if not _player.song_draft.is_zero_approx(): return
		pressure = minf(1.,pressure+delta/.36)
		_pulse -= delta
		if _pulse<=0.:
			blow()
		return
	if _length > 0.0:
		# Count from the first movement, independently of the world's clock.
		_age += delta
		_idle += delta
		if _interval_elapsed(_age) or _idle >= STROKE_IDLE:
			_finish_stroke()
	elif _last_gust != null:
		if not field.is_active(_last_gust):
			_release_hold()
		elif _holding and not _suspended() and _interval_elapsed(_last_gust.age):
			_send(_last_gust.wind.normalized())


func _interval_elapsed(seconds: float) -> bool:
	return seconds >= STROKE_INTERVAL or is_equal_approx(seconds, STROKE_INTERVAL)


func _finish_stroke() -> void:
	if _length == 0.0:
		return
	# Project screen up onto the horizontal heading, even when looking down.
	var right := camera.global_basis.x
	var direction := right * _stroke.x + right.cross(Vector3.UP) * _stroke.y
	_force = minf(_length * 45.0, 6.0)
	_send(direction.normalized())
	_clear_stroke()


func _send(direction: Vector3) -> void:
	_last_gust = field.emit_gust(_player.global_position if _player.trailing else camera.global_position, direction, _force * strength, radius*(.44 if _player.free_flight and Input.is_action_pressed(&"brake") else 1.))
	_last_gust.call_from_player = _player.free_flight
	if _force >= 0.85:
		wind_sent.emit()


func suspend_stroke() -> void:
	end_brush()
	_cancel_input()


func _clear_stroke() -> void:
	_stroke = Vector2.ZERO
	_length = 0.0
	_age = 0.0
	_idle = 0.0


func _release_hold() -> void:
	pressure = .0
	_holding = false
	_last_gust = null
	_force = 0.0


func _cancel_input() -> void:
	_loop.clear()
	_turn = Vector3.ZERO
	_tracking = false
	_clear_stroke()
	_release_hold()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_MOUSE_EXIT:
			_finish_stroke()
			_cancel_input()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_IN:
			_cancel_input()



func _drag_brush(point: Vector2) -> void:
	var size := get_viewport().get_visible_rect().size
	var next := point.clamp(Vector2.ZERO,size)
	var step := next-nib
	if Input.is_action_pressed(&"wind_release"):
		_loop.clear()
		nib = next
		return
	if step.length_squared()<1.:
		return
	if _loop.is_empty(): _loop.append(nib)
	var spacing := size.y*.012
	if _loop[-1].distance_squared_to(next)>spacing*spacing:
		_trace_loop(next,size.y)
	if ribbon.is_empty():
		ribbon.append(nib)
	if _length>0. and _stroke.normalized().dot(step.normalized())<TURN_COSINE:
		_flush_brush()
	_stroke += step
	_length += step.length()
	_idle = 0.
	_ink = .34
	nib = next
	if ribbon[-1].distance_squared_to(nib)>6.:
		ribbon.append(nib)
		if ribbon.size()>56:
			ribbon.remove_at(0)
	if _length>size.y*.07:
		_flush_brush()


# A closed stroke needs area as well as length. A back-and-forth swipe has no winding.
func _trace_loop(point: Vector2, height: float) -> void:
	_loop.append(point)
	if _loop.size()>96: _loop.remove_at(0)
	if _loop.size()<8: return
	# Ignore the approach from the previous brush position.
	var start := _loop.size()-8
	while start>=0 and point.distance_to(_loop[start])>height*.046:
		start -= 1
	if start<0: return
	var bounds := Rect2(point,Vector2.ZERO)
	var area := .0
	for i in range(start+1,_loop.size()):
		bounds = bounds.expand(_loop[i])
		area += (_loop[i-1]-point).cross(_loop[i]-point)
	if minf(bounds.size.x,bounds.size.y)<height*.085 or absf(area)<bounds.get_area()*.9: return
	var middle := bounds.get_center()
	_turn = Vector3(middle.x,middle.y,signf(area))
	_loop.clear()


func _spin_air() -> void:
	var eye := camera.global_position
	var ray := camera.project_ray_normal(Vector2(_turn.x,_turn.y))
	var probe := PhysicsRayQueryParameters3D.create(eye,eye+ray*9.,5)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(probe)
	var center: Vector3 = eye+ray*4.2 if hit.is_empty() else hit.position+hit.normal*.36
	# A flying drawing has no solid collider. Put a loop drawn around it at its depth.
	var best := 9.
	for flow in field.currents:
		if not flow.breath.roaming or flow.releasing or flow.design.is_empty(): continue
		var offset := flow.center-eye
		var depth := offset.dot(ray)
		if depth<.3 or depth>=best or (not hit.is_empty() and depth>eye.distance_to(hit.position)): continue
		if (offset-ray*depth).length()>maxf(.54,depth*.18): continue
		best = depth
		center = eye+ray*depth
	field.turn_air(center,radius,_turn.z*7.5*strength/radius)
	wind_sent.emit()


func _flush_brush() -> void:
	if _length>=2. and _stroke.length()>1.:
		if _segments.size()>=16:
			_segments.pop_front()
		_segments.append(Vector4(nib.x,nib.y,_stroke.x,_stroke.y))
	_clear_stroke()


# Resolve a sweep on the first visible surface during a physics tick.
func _paint(mark: Vector4) -> void:
	var stroke := Vector2(mark.z,mark.w)
	var tip := Vector2(mark.x,mark.y)
	var aim := tip-stroke*.5
	var origin := camera.global_position
	var ray := camera.project_ray_normal(aim)
	var probe := PhysicsRayQueryParameters3D.create(origin,origin+ray*18.,7)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(probe)
	var center: Vector3 = hit.position if not hit.is_empty() else origin+ray*4.2
	var right := camera.global_basis.x
	var direction := (right*stroke.x+right.cross(Vector3.UP)*stroke.y).normalized()
	if not hit.is_empty():
		var normal: Vector3 = hit.normal
		if absf(normal.y)<.54:
			direction = (right*stroke.x-camera.global_basis.y*stroke.y).normalized()
		center += normal*.22
	var force := clampf(stroke.length()*68./get_viewport().get_visible_rect().size.y,.32,6.)
	field.emit_gust(center-direction*.26,direction,force*strength,radius).brush_from_player = true
	if force>=.85:
		wind_sent.emit()
