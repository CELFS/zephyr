extends Node

const WindSystem := preload("res://systems/wind/wind_system.gd")
const Parts := preload("res://prototypes/01_riverbank/lightweight_objects/drifting_parts.gd")
const Current := preload("res://systems/wind/holding_current.gd")

@export var field: WindSystem
@export var plants: Node3D
@export var camera: Camera3D
@export_range(1.0, 10.0) var reach := 5.0
@export_range(0.2, 3.0) var gather_radius := 1.15
@export_range(1, 64) var capacity := 24
@export_range(0.1, 1.0) var orbit_radius := 0.36
@export_range(1.0, 4.0) var carry_distance := 2.3
@export_range(0.2, 3.0) var release_seconds := 1.1

var active: Current
var carrying := false
var _origin: Vector3
var _height := 0.0
var _material: Parts
var _groups: Dictionary[Current, Array] = {}
var _actions: Array[StringName] = []
var cursor: Vector2


func adjust_height(step: int) -> void:
	_height = clampf(_height + step * 0.15, -1.5, 2.0)


func queue_action(action: StringName) -> void:
	_actions.append(action)


func _physics_process(delta: float) -> void:
	# Selection uses the physics space only during a physics tick.
	for action in _actions:
		match action:
			&"pick_part":
				_select(cursor, true)
			&"gather":
				if active == null:
					_select(camera.get_viewport().get_visible_rect().size * 0.5, false)
				if active != null:
					_gather()
			&"wrap":
				if active == null:
					_select(camera.get_viewport().get_visible_rect().size * 0.5, false)
				if active != null:
					carrying = true
			&"anchor":
				if active != null:
					_let_go()
				else:
					_reclaim()
			&"release_parts", &"drop":
				if active != null:
					active.releasing = true
					if action == &"drop":
						active.support = 0.0
					_let_go()
	_actions.clear()

	for current: Current in _groups.keys():
		if current.releasing:
			current.support = maxf(0.0, current.support - delta / release_seconds)
		if current == active:
			var destination := _origin
			if carrying:
				destination = camera.global_position - camera.global_basis.z * carry_distance
			destination.y += _height
			current.advance(destination, delta)
		var members: Array = _groups[current]
		for i in range(members.size() - 1, -1, -1):
			var part: Parts.Part = members[i]
			if part.current != current:
				members.remove_at(i)
			elif current.support <= 0.0 or part.pose.origin.distance_to(current.center) > gather_radius + 1.5:
				part.current = null
				members.remove_at(i)
		if members.is_empty():
			field.currents.erase(current)
			_groups.erase(current)
			if current == active:
				_let_go()


func _let_go() -> void:
	active.velocity = Vector3.ZERO
	active = null
	_material = null
	carrying = false
	_height = 0.0


func _reclaim() -> void:
	var best := reach
	for current: Current in _groups:
		var distance := camera.global_position.distance_to(current.center)
		if not current.releasing and distance <= best and _visible(current.center):
			active = current
			best = distance
	carrying = active != null


func _visible(point: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1 | 4)
	return camera.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _select(screen: Vector2, single: bool) -> void:
	var direction := camera.project_ray_normal(screen)
	var best := 0.998 if single else 0.85
	var selected: Parts.Part
	for batch in plants.get_children():
		if not batch is Parts:
			continue
		for part: Parts.Part in batch.parts:
			if part.current != active or part.state == Parts.State.REGROWING:
				continue
			var offset := part.pose.origin - camera.global_position
			if offset.length_squared() > reach * reach:
				continue
			var score := direction.dot(offset.normalized())
			if score > best and _visible(part.pose.origin):
				best = score
				selected = part
				if single and active == null:
					_material = batch
	if selected == null:
		return
	if active != null:
		selected.current = null
		return
	# Leave at least one field slot for passing gusts.
	if field.currents.size() < WindSystem.CAPACITY - 1:
		_origin = selected.pose.origin + Vector3.UP * 0.48
		active = Current.new(_origin, orbit_radius)
		field.currents.append(active)
		_groups[active] = []
		_lift(selected)


func _gather() -> void:
	var candidates: Array[Parts.Part] = []
	for batch in plants.get_children():
		if not batch is Parts or (_material != null and batch != _material):
			continue
		for part: Parts.Part in batch.parts:
			if part.current != null or part.state == Parts.State.REGROWING:
				continue
			if part.pose.origin.distance_to(active.center) <= gather_radius:
				candidates.append(part)
	candidates.sort_custom(_nearer)
	for part in candidates:
		if _groups[active].size() >= capacity:
			break
		if _visible(part.pose.origin):
			_lift(part)


func _nearer(a: Parts.Part, b: Parts.Part) -> bool:
	return a.pose.origin.distance_squared_to(active.center) < b.pose.origin.distance_squared_to(active.center)


func _lift(part: Parts.Part) -> void:
	part.current = active
	part.state = Parts.State.AIRBORNE
	part.age = 0.0
	_groups[active].append(part)
