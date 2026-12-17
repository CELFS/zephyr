extends RefCounted

const SPIN := 2.7

var center: Vector3
var velocity := Vector3.ZERO
var radius: float
var support := 1.0
var releasing := false


func _init(origin: Vector3, orbit_radius: float) -> void:
	center = origin
	radius = orbit_radius


func next_center(destination: Vector3, delta: float) -> Vector3:
	var step := (destination - center) * (1.0 - exp(-10.0 * delta))
	return center + step.limit_length(30.0 * delta)


func advance(position: Vector3, delta: float) -> void:
	velocity = (position - center) / delta
	center = position


# Store the stroke relative to its leading end so it can be carried or parked.
const MAX_SAMPLES := 80
var drawing := false
var _stroke := PackedVector3Array()
var _tip: Vector3
var _previous := PackedVector3Array()
var _blend := 1.0


func trace() -> void:
	if not drawing:
		if _stroke.size() > 1:
			_previous = _stroke.duplicate()
			for i in _previous.size():
				_previous[i] -= _tip
			_blend = 0.0
		_stroke = PackedVector3Array([center])
		_tip = center
		drawing = true
	while _tip.distance_to(center) >= 0.10:
		_tip = _tip.move_toward(center, 0.10)
		_stroke.append(_tip)
		if _stroke.size() > MAX_SAMPLES:
			_stroke.remove_at(0)


func reshape(delta: float) -> void:
	if _blend < 1.0:
		_blend = minf(1.0, _blend + delta)
		if _blend == 1.0:
			_previous.clear()


func _along(path: PackedVector3Array, phase: float) -> Vector3:
	var index := phase / TAU * (path.size() - 1)
	var i := mini(floori(index), path.size() - 2)
	return path[i].lerp(path[i + 1], index - i)


func spine(phase: float) -> Vector3:
	var offset := _along(_stroke, phase) - _tip if _stroke.size() > 1 else Vector3.ZERO
	if _blend < 1.0:
		offset = _along(_previous, phase).lerp(offset, _blend)
	return center + offset


func trail_samples() -> int:
	return mini(6, floori(_stroke.size() / 12.0))


func sample(point: Vector3, phase: float, elapsed: float) -> Vector3:
	# Each streamline has a slightly different radius and vertical phase.
	var angle := phase + elapsed * SPIN
	var ring := radius * (0.71 + 0.28 * sin(phase * 3.0))
	var offset := Vector3(cos(angle) * ring, 0.10 * sin(angle + phase), sin(angle) * ring)
	if _stroke.size() > 1:
		offset *= 0.34
	var tangent := Vector3(-offset.z, 0.0, offset.x) * SPIN
	return velocity + tangent + (spine(phase) + offset - point).limit_length(1.8) * 7.0
