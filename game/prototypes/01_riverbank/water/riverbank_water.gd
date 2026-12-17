extends "res://systems/water/water_system.gd"

const Valley := preload("res://prototypes/01_riverbank/flight/valley.gd")
const Parts := preload("res://systems/interaction/part_batch.gd")

@export var valley: Valley
@export var plants: Node3D

var _floating: Array[Parts.Part] = []
var _on_board: Dictionary[Parts.Part, Transform3D] = {}
var _obstacle := PhysicsRayQueryParameters3D.new()
var _boat_start: Transform3D
var _outside_seconds := 0.0


func _ready() -> void:
	_boat_start = boat.global_transform
	var water := valley.get_node("Water") as StaticBody3D
	# Keep the flight floor and ray queries separate from hull contacts.
	water.collision_layer = 4
	water.collision_mask = 0
	field.player.collision_layer = 8
	field.player.set_collision_mask_value(3, true)
	var surface := water.get_node("Surface") as MeshInstance3D
	surface.layers = 2
	configure(surface, valley.stream_x, Valley.STREAM_HALF_WIDTH, Valley.HALF_LENGTH, Valley.ROW_SPACING)
	for stone: MeshInstance3D in valley.get_node("Shallows").get_children():
		stone.create_convex_collision()
	$Backwater/ShelterStone.create_convex_collision()
	_obstacle.collision_mask = 1
	_obstacle.exclude = [field.player.get_rid()]
	for batch in plants.get_children():
		if batch is Parts:
			batch.settled.connect(_settled.bind(water))


func set_post_lights(boat_point: Vector3, lamp: Vector3, afloat: bool, lit: bool) -> void:
	_material.set_shader_parameter("mail_boat", Vector3(boat_point.x, boat_point.z, float(afloat)))
	_material.set_shader_parameter("landing_light", Vector3(lamp.x, lamp.z, float(lit)))


func set_shoals(points: PackedVector4Array) -> void:
	_material.set_shader_parameter("shoals", points)
	_material.set_shader_parameter("shoal_count", points.size())


func reset_simulation() -> void:
	_floating.clear()
	_on_board.clear()
	_return_boat()


func _settled(part: Parts.Part, support: CollisionObject3D, water: StaticBody3D) -> void:
	if part.dormant:
		return
	if support == water:
		_floating.append(part)
	elif support == boat:
		_on_board[part] = boat.global_transform.affine_inverse() * part.pose


func _physics_process(delta: float) -> void:
	_outside_seconds = _outside_seconds + delta if Valley.outside(boat.global_position) else 0.0
	if _outside_seconds >= Valley.RECOVERY_DELAY:
		_return_boat()

	if not _on_board.is_empty():
		_move_cargo()
	if not _floating.is_empty():
		_drift(delta)


func _move_cargo() -> void:
	for part: Parts.Part in _on_board.keys():
		if part.state == Parts.State.RESTING:
			part.pose = boat.global_transform * _on_board[part]
		else:
			_on_board.erase(part)


func _drift(delta: float) -> void:
	for i in range(_floating.size() - 1, -1, -1):
		var part := _floating[i]
		if part.state != Parts.State.RESTING:
			_floating.remove_at(i)
			continue
		var point := part.pose.origin
		var target := point + current_at(point) * delta
		target.y = height_at(target) + 0.018
		_obstacle.from = point
		_obstacle.to = target
		if absf(across_at(target)) >= 1.0 or not get_world_3d().direct_space_state.intersect_ray(_obstacle).is_empty():
			_floating.remove_at(i)
		else:
			part.pose.origin = target


func _return_boat() -> void:
	# Clear only cargo still resting on the hull. A gust may have lifted it away.
	for part: Parts.Part in _on_board:
		if part.state == Parts.State.RESTING:
			part.regrow()
	_on_board.clear()
	boat.global_transform = _boat_start
	boat.linear_velocity = Vector3.ZERO
	boat.angular_velocity = Vector3.ZERO
	boat.reset_physics_interpolation()
	clear_wake()
	_outside_seconds = 0.0
