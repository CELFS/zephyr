extends Node

const WindSystem := preload("res://systems/wind/wind_system.gd")

@export var field: WindSystem
@export var sun: DirectionalLight3D
@export var tree: Node3D
@export var crosswind := Vector3(-0.32, 0.0, 0.78)
@export_range(5.0, 60.0) var interval := 19.0

var dusk := 0.0
var _breeze: Vector3
var _sun_angle: Vector3
var _crowns: Dictionary[Node3D, Vector3] = {}
var _rates: Dictionary[Node3D, Vector3] = {}
var _lower_edges: Dictionary[Node3D, Vector3] = {}
var rustle_position := Vector3.ZERO
var rustle_speed := 0.0


func _ready() -> void:
	_breeze = field.breeze
	_sun_angle = sun.rotation
	for crown: MeshInstance3D in [tree.get_node("LowerCrown"), tree.get_node("Crown"), tree.get_node("UpperCrown")]:
		_crowns[crown] = crown.position
		_rates[crown] = Vector3.ZERO
		_lower_edges[crown] = crown.basis * Vector3.UP * crown.get_aabb().position.y


func reset_simulation() -> void:
	field.breeze = _breeze
	dusk = 0.0
	rustle_speed = 0.0
	rustle_position = Vector3.ZERO
	for crown: Node3D in _crowns:
		crown.position = _crowns[crown]
		_rates[crown] = Vector3.ZERO


func _physics_process(delta: float) -> void:
	var time := field.elapsed
	dusk = smoothstep(0.21, 0.98, 0.5 - 0.5 * cos(time * TAU / 240.0))
	var passing := smoothstep(0.45, 1.0, -cos(time * TAU / interval))
	field.breeze = _breeze + crosswind * passing
	_sway(delta)


func _sway(delta: float) -> void:
	var center := Vector3.ZERO
	var total := 0.0
	rustle_speed = 0.0
	for crown: Node3D in _crowns:
		var rest := _crowns[crown]
		var edge := tree.to_global(rest + _lower_edges[crown])
		var air := field.sample_at(tree.to_global(rest))
		var low := field.sample_at(edge)
		var bend := tree.global_basis.inverse() * air.lerp(low, 0.55).limit_length(4.0) * rest.y * 0.036
		# The upper canopy lags behind lower foliage and springs back after the gust.
		var stiffness := 340.0 / rest.y
		_rates[crown] += ((rest + bend - crown.position) * stiffness - _rates[crown] * 9.0) * delta
		crown.position += _rates[crown] * delta
		var speed := maxf(low.length(), air.length()) + _rates[crown].length() * 0.45
		var weight := speed * speed
		center += edge * weight
		total += weight
		rustle_speed = maxf(rustle_speed, speed)
	if total > 0.0:
		rustle_position = center / total


func _process(delta: float) -> void:
	var time := field.elapsed
	var shade := smoothstep(-0.45, 0.9, sin(time * 0.29) * cos(time * 0.11))
	sun.light_energy = (1.06 - shade * 0.27) * (1.0 - dusk * 0.56)
	sun.shadow_opacity = lerpf(0.95, 0.53, shade)
	sun.light_color = Color("fff0cd").lerp(Color("fff9ee"), shade).lerp(Color("ff9a62"), dusk)
	sun.rotation = _sun_angle + Vector3(0.016 * sin(time * 0.12) + dusk * 0.34, 0.038 * sin(time * 0.09), 0.0)
