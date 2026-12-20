extends Node3D

const WindSystem := preload("res://systems/wind/wind_system.gd")
const STREAM_SHADER := preload("res://systems/water/stream.gdshader")
const COLUMNS := 40
const TRAIL_INTERVAL := 0.2

@export var field: WindSystem
@export var boat: RigidBody3D
@export_range(0.0, 2.0) var current_speed: float = 0.28

@export_group("Backwater")
@export var backwater: Marker3D
@export_range(0.1, 10.0) var backwater_radius := 1.5
@export_range(-0.5, 0.5) var circulation := 0.0

var _material := ShaderMaterial.new()
var _trail := PackedVector4Array()
var _next_mark: float = 0.0
var _index: int = 0
var _centerline: Callable
var _half_width: float


func configure(surface: MeshInstance3D, centerline: Callable, half_width: float, half_length: float, spacing: float) -> void:
	_centerline = centerline
	_half_width = half_width
	_material.shader = STREAM_SHADER
	if backwater:
		var center := backwater.global_position
		_material.set_shader_parameter("backwater", Vector3(center.x, center.z, backwater_radius))
	surface.mesh = _stream_mesh(half_length, spacing)
	surface.material_override = _material
	_trail.resize(12)


func _stream_mesh(half_length: float, spacing: float) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var row := 0
	var z := -half_length
	while z <= half_length:
		var x: float = _centerline.call(z)
		for column in COLUMNS + 1:
			var across := 2.0 * column / COLUMNS - 1.0
			mesh.set_uv(Vector2(across, z))
			mesh.set_normal(Vector3.UP)
			mesh.add_vertex(Vector3(x + across * _half_width, 0.0, z))
			if row > 0 and column > 0:
				var i := row * (COLUMNS + 1) + column
				var a := i - COLUMNS - 2
				for index: int in [a, a + 1, i, a, i, i - 1]:
					mesh.add_index(index)
		row += 1
		z += 0.125 if z >= -56.0 and z < 56.0 else spacing
	return mesh.commit()


func across_at(point: Vector3) -> float:
	return (point.x - _centerline.call(point.z)) / _half_width


func current_at(point: Vector3) -> Vector3:
	var lateral := across_at(point)
	var slope: float = _centerline.call(point.z + 0.5) - _centerline.call(point.z - 0.5)
	var speed := current_speed * (1.0 - 0.38 * minf(lateral * lateral, 1.0))
	var downstream := Vector3(slope, 0.0, 1.0) * speed
	if not backwater:
		return downstream
	# In the lee of the stone the current turns slowly, with no pull toward the center.
	var offset := point - backwater.global_position
	offset.y = 0.0
	var eddy := Vector3(-offset.z, 0.0, offset.x) * circulation
	var distance := offset.length() / backwater_radius
	return eddy.lerp(downstream, smoothstep(0.68, 1.0, distance))


func height_at(point: Vector3) -> float:
	# Match the two long waves of the stream mesh at each buoyancy point.
	var across := across_at(point)
	var phase := (point.z - current_speed * field.elapsed) * 4.0 + across * 1.7
	var wave := 0.012 * sin(phase) + 0.006 * sin(across * 5.0 + field.elapsed * 2.1)
	return wave * (1.0 - smoothstep(0.8, 1.0, absf(across)))


func clear_wake() -> void:
	_trail.fill(Vector4.ZERO)
	_next_mark = 0.0
	_index = 0


func _process(_delta: float) -> void:
	var point := boat.global_position
	if field.elapsed >= _next_mark:
		_next_mark = field.elapsed + TRAIL_INTERVAL
		var amplitude := clampf(boat.linear_velocity.length(), 0.0, 1.0)
		_trail[_index] = Vector4(point.x, point.z, field.elapsed, amplitude)
		_index = (_index + 1) % _trail.size()
		_material.set_shader_parameter("trail", _trail)
	_material.set_shader_parameter("hull", Vector2(point.x, point.z))
	_material.set_shader_parameter("to_paper",boat.global_transform.affine_inverse())
	_material.set_shader_parameter("hull_motion",Vector2(boat.linear_velocity.x,boat.linear_velocity.z))
	_material.set_shader_parameter("speed", current_speed)
	_material.set_shader_parameter("elapsed", field.elapsed)
	_material.set_shader_parameter("source_count", field.count)
	_material.set_shader_parameter("swirl_count", field.swirl_count)
	if field.count > 0:
		_material.set_shader_parameter("regions", field.regions)
		_material.set_shader_parameter("flows", field.flows)
		_material.set_shader_parameter("previous_regions", field.previous_regions)
