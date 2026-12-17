extends RigidBody3D

const WaterSystem := preload("res://systems/water/water_system.gd")

@export var water: WaterSystem
@export_range(0.01, 0.12) var draft: float = 0.065
@export_range(0.0, 10.0) var water_drag: float = 2.8
@export_range(0.0, 10.0) var wind_response: float = 2.4
@export_range(0.0, 1.0) var bow_bias: float = 0.68
@export var float_points := PackedVector3Array([
	Vector3(-0.17, 0, 0.30), Vector3(0.17, 0, 0.30),
	Vector3(-0.17, 0, -0.30), Vector3(0.17, 0, -0.30),
])


func _physics_process(_delta: float) -> void:
	var share := mass / float_points.size()
	var gravity := get_gravity().length()
	for point in float_points:
		var offset := global_basis * point
		var location := global_position + offset
		var velocity := linear_velocity + angular_velocity.cross(offset)
		var depth := water.height_at(location) - location.y + draft
		if depth > 0.0:
			var immersion := minf(depth / draft, 2.0)
			var lift := maxf(0.0, gravity * immersion - velocity.y * 12.0)
			var drag := water.current_at(location) - velocity
			drag.y = 0.0
			apply_force((Vector3.UP * lift + drag * water_drag * immersion) * share, offset)

		# The forward fold catches more air than the lower stern.
		var air := water.field.sample_at(location + Vector3.UP * 0.16)
		var pressure := air - velocity
		pressure.y = 0.0
		pressure = pressure.limit_length(6.0) * smoothstep(0.0, 1.4, pressure.length())
		var exposure := 1.0 + signf(point.z) * bow_bias
		apply_force(pressure * wind_response * exposure * share, offset)
