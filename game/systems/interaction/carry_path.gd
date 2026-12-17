extends RefCounted

# Static banks, rocks and trunks share layer 1. The water surface uses layer 3.
const WORLD_MASK := 1 | 4
const SKIN := 0.005

var _floor := PhysicsRayQueryParameters3D.new()
var _sweep := PhysicsShapeQueryParameters3D.new()
var _sphere := SphereShape3D.new()
var _start: Vector3
var _elapsed := 0.0
var _duration := 0.0


func _init() -> void:
	_floor.collision_mask = WORLD_MASK
	_sweep.collision_mask = WORLD_MASK
	_sweep.shape = _sphere


func begin(center: Vector3, seconds: float) -> void:
	_start = center
	_elapsed = 0.0
	_duration = seconds


func follow(camera: Camera3D, distance: float, height: float, delta: float) -> Vector3:
	var eye := camera.global_position
	var target := eye - camera.global_basis.z * distance + Vector3.UP * height
	if _elapsed >= _duration:
		return target

	# Start at the parked position. Lift a return from behind over the viewer.
	var t := smoothstep(0.0, _duration, _elapsed)
	_elapsed += delta
	var behind := maxf(0.0, (_start - eye).normalized().dot(camera.global_basis.z))
	return _start.lerp(target, t) + Vector3.UP * behind * 4.0 * t * (1.0 - t)


func constrain(space: PhysicsDirectSpaceState3D, center: Vector3, target: Vector3, radius: float) -> Vector3:
	# Probe the next step, not a distant point on the far side of a slope.
	var clearance := radius + 0.12
	_floor.from = Vector3(target.x, maxf(center.y, target.y) + clearance, target.z)
	_floor.to = target - Vector3.UP * clearance * 2.0
	var hit := space.intersect_ray(_floor)
	if not hit.is_empty() and hit.normal.y > 0.5:
		target.y = maxf(target.y, hit.position.y + clearance / hit.normal.y)

	# Sweep the orbit against solid obstacles. Each piece still tests its own path.
	if center.is_equal_approx(target):
		return center
	if not is_equal_approx(_sphere.radius, radius):
		_sphere.radius = radius
	_sweep.transform = Transform3D(Basis.IDENTITY, center)
	var motion := target - center
	_sweep.motion = motion
	var fractions := space.cast_motion(_sweep)
	if fractions[0] >= 1.0:
		return target

	# Keep a small gap so a lateral move can slide clear of a trunk or wall.
	var direction := motion.normalized()
	var travel := maxf(0.0, motion.length() * fractions[0] - SKIN)
	var safe := center + direction * travel
	_sweep.transform.origin = center + motion * fractions[1] + direction * SKIN
	_sweep.motion = Vector3.ZERO
	var contact := space.get_rest_info(_sweep)
	if contact.is_empty():
		return safe
	var slide := (target - safe).slide(contact.normal)
	if slide.is_zero_approx():
		return safe
	_sweep.transform.origin = safe
	_sweep.motion = slide
	return safe + slide * space.cast_motion(_sweep)[0]
