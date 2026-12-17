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


func sample(point: Vector3, phase: float, elapsed: float) -> Vector3:
	# Each streamline has a slightly different radius and vertical phase.
	var angle := phase + elapsed * SPIN
	var ring := radius * (0.71 + 0.28 * sin(phase * 3.0))
	var offset := Vector3(cos(angle) * ring, 0.10 * sin(angle + phase), sin(angle) * ring)
	var tangent := Vector3(-offset.z, 0.0, offset.x) * SPIN
	return velocity + tangent + (center + offset - point).limit_length(1.8) * 7.0
