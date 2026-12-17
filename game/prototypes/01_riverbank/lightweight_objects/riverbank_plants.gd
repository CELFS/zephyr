extends Node3D

const WindSystem := preload("res://systems/wind/wind_system.gd")
const Parts := preload("res://prototypes/01_riverbank/lightweight_objects/drifting_parts.gd")
const Shapes := preload("res://prototypes/01_riverbank/lightweight_objects/plant_meshes.gd")
const FLOWER_COLORS := [Color("ff4540"), Color("fff8e0"), Color("ffbf14")]
const LEAF_COLORS := [Color("d27618"), Color("dca328"), Color("9ab328"), Color("bd5018")]

class Stem:
	var pivot: Node3D
	var rest: Basis
	var length: float
	var bend := Vector3.ZERO
	var rate := Vector3.ZERO

@export var field: WindSystem
@export var sampling_seed: int = 103
@onready var seeds: Parts = $Seeds
@onready var petals: Parts = $Petals
@onready var leaves: Parts = $Leaves
@onready var near_tree: StaticBody3D = $NearTree

var _stems: Array[Stem] = []
var _rng := RandomNumberGenerator.new()
var _planted := false


func reset_simulation() -> void:
	for stem in _stems:
		stem.bend = Vector3.ZERO
		stem.rate = Vector3.ZERO
		stem.pivot.basis = stem.rest
	for batch: Parts in [seeds, petals, leaves]:
		batch.reset_simulation()


func _physics_process(delta: float) -> void:
	if not _planted:
		_plant()
		_planted = true
	for stem in _stems:
		var tip := stem.pivot.global_position + stem.pivot.global_basis.y * stem.length
		var wind := field.sample_at(tip)
		var target := stem.rest.y.cross(wind).limit_length(5.0) * 0.095
		stem.rate += ((target - stem.bend) * 100.0 - stem.rate * 9.0) * delta
		stem.bend += stem.rate * delta
		stem.pivot.basis = Basis.from_euler(stem.bend) * stem.rest
	for batch: Parts in [seeds, petals, leaves]:
		batch.advance(field, delta)


func _plant() -> void:
	_rng.seed = sampling_seed
	_dandelion(_ground(-9.64, 4.35), 1.09)
	_dandelion(_ground(-10.22, 4.08), 0.92)
	_dandelion(_ground(-8.25, 2.65), 1.04)
	_flower(_ground(-8.48, 4.62), 0.98, FLOWER_COLORS[0])
	_flower(_ground(-8.83, 4.16), 0.91, FLOWER_COLORS[1])
	_flower(_ground(-8.18, 4.93), 0.85, FLOWER_COLORS[2])
	for patch: Vector2 in [Vector2(-10.8, 3.1), Vector2(-7.2, 3.8), Vector2(-10.2, -1.1), Vector2(-14.6, -8.0)]:
		for i in 7:
			var base := _ground(patch.x + _rng.randf_range(-0.8, 0.8), patch.y + _rng.randf_range(-0.9, 0.9))
			var height := _rng.randf_range(0.69, 1.02)
			if i == 0:
				_dandelion(base, height)
			else:
				_flower(base, height, FLOWER_COLORS[i % FLOWER_COLORS.size()])

	near_tree.position = _ground(-4.8, 5.55)
	var fork := near_tree.position + Vector3.UP * 1.64
	_branch(fork, Vector3(-2.98, -0.17, -1.94))
	_branch(fork, Vector3(-2.25, 0.24, -0.73))
	_branch(fork, Vector3(-1.92, 0.36, -2.4))
	seeds.prepare(Shapes.seed(), field.player)
	petals.prepare(Shapes.petal(), field.player)
	leaves.prepare(Shapes.leaf(), field.player)


func _ground(x: float, z: float) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(x, 12, z), Vector3(x, -1, z))
	ray.exclude = [field.player.get_rid(), near_tree.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return to_local(hit.position)


func _stem(base: Vector3, axis: Vector3, width: float, color: Color) -> Node3D:
	var stem := Stem.new()
	stem.length = axis.length()
	stem.rest = Basis(Quaternion(Vector3.UP, axis.normalized()))
	stem.pivot = Node3D.new()
	stem.pivot.transform = Transform3D(stem.rest, base)
	add_child(stem.pivot)
	_stems.append(stem)
	var stalk := CylinderMesh.new()
	stalk.radial_segments = 6
	stalk.rings = 0
	stalk.height = stem.length
	stalk.top_radius = width * 0.52
	stalk.bottom_radius = width
	_mesh(stem.pivot, stalk, stem.length * 0.5, color)
	return stem.pivot


func _mesh(parent: Node3D, shape: PrimitiveMesh, height: float, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = material
	instance.position.y = height
	parent.add_child(instance)
	return instance


func _head(base: Vector3, height: float, radius: float, color: Color) -> MeshInstance3D:
	var stalk := _stem(base, Vector3.UP * height, 0.014, Color("51862a"))
	var center := SphereMesh.new()
	center.radial_segments = 10
	center.rings = 4
	center.radius = radius
	center.height = radius * 1.7
	return _mesh(stalk, center, height, color)


func _dandelion(base: Vector3, height: float) -> void:
	var head := _head(base, height, 0.026, Color("c1a862"))
	# Spread the seeds over the head with a golden-angle spiral.
	for i in 48:
		var y := 1.0 - (i + 0.5) * 1.86 / 48.0
		var direction := Vector3(sqrt(1.0 - y * y), y, 0.0).rotated(Vector3.UP, i * 2.399963)
		var pose := Transform3D(Basis(Quaternion(Vector3.UP, direction)), direction * 0.02)
		seeds.attach(head, pose, Color.WHITE, _rng)


func _flower(base: Vector3, height: float, color: Color) -> void:
	var head := _head(base, height, 0.037, Color("e88b11"))
	head.rotation_degrees = Vector3(_rng.randf_range(18, 46), _rng.randf_range(-60, 15), 0.0)
	for i in 9:
		var basis := Basis(Vector3.UP, i * TAU / 9.0)
		petals.attach(head, Transform3D(basis, basis.z * 0.021), color, _rng)


func _branch(base: Vector3, axis: Vector3) -> void:
	var twig := _stem(base, axis, 0.052, Color("6c4021"))
	for i in 14:
		var along := axis.length() * (0.4 + 0.6 * i / 13.0)
		var basis := Basis(Vector3.UP, i * 2.4) * Basis(Vector3.RIGHT, -0.45)
		leaves.attach(twig, Transform3D(basis, Vector3.UP * along), LEAF_COLORS[i % LEAF_COLORS.size()], _rng)
