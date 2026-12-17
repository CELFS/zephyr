extends Node

const WindSystem := preload("res://systems/wind/wind_system.gd")

@export var field: WindSystem
@export var sun: DirectionalLight3D
@export var tree: Node3D
@export var crosswind := Vector3(-0.32, 0.0, 0.78)
@export_range(5.0, 60.0) var interval := 19.0

var _breeze: Vector3
var _sun_angle: Vector3
var _crowns: Dictionary[Node3D, Vector3] = {}


func _ready() -> void:
	_breeze = field.breeze
	_sun_angle = sun.rotation
	for crown: Node3D in [tree.get_node("LowerCrown"), tree.get_node("Crown"), tree.get_node("UpperCrown")]:
		_crowns[crown] = crown.position


func _physics_process(_delta: float) -> void:
	var time := field.elapsed
	var passing := smoothstep(0.45, 1.0, -cos(time * TAU / interval))
	field.breeze = _breeze + crosswind * passing


func _process(delta: float) -> void:
	var time := field.elapsed
	var shade := smoothstep(-0.45, 0.9, sin(time * 0.29) * cos(time * 0.11))
	sun.light_energy = 1.06 - shade * 0.27
	sun.light_color = Color("fff0cd").lerp(Color("fff9ee"), shade)
	sun.rotation = _sun_angle + Vector3(0.016 * sin(time * 0.12), 0.038 * sin(time * 0.09), 0.0)
	for crown: Node3D in _crowns:
		var rest := _crowns[crown]
		var air := field.sample_at(tree.to_global(rest))
		var bend := tree.global_basis.inverse() * air.limit_length(4.0) * rest.y * 0.033
		crown.position = crown.position.lerp(rest + bend, 1.0 - exp(-3.0 * delta))
