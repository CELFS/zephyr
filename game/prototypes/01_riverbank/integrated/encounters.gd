extends Node3D

const Interaction := preload("res://systems/interaction/interaction_system.gd")
@onready var interaction: Interaction = $"../InteractionSystem"
const Kite := preload("hill_kite.gd")
const Grove := preload("woodland.gd")
const Shapes := preload("shapes.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Landscape := preload("landscape.gd")
const Studio := preload("studio.gd")
const WOOD := Color("90482d")
const SUN := Color("ffbf48")
const Valley := preload("../flight/valley.gd")

@onready var land: Landscape = $"../Landscape"
@onready var studio: Studio = $"../Studio"
@onready var leaves: Parts = $"../Plants/Litter"
@onready var pages: Parts = $"../Plants/Drawings"

var kite := Kite.new()
var grove := Grove.new()
var bend := Vector3.ZERO
var _ready_sites := false
var _wheel: MeshInstance3D
var _wheel_rate := 0.0
var _ray := PhysicsRayQueryParameters3D.new()
var _rng := RandomNumberGenerator.new()
var _fireflies := MultiMeshInstance3D.new()
var _night := 0.0
var _pulse := 0.0
var _firefly_home := PackedVector3Array()


func _physics_process(delta: float) -> void:
	if not _ready_sites:
		_rng.seed = 308
		_ray.collision_mask = 1
		_ray.exclude = [land.field.player.get_rid()]
		add_child(kite)
		kite.position = _ground(Vector3(Valley.KITE_HILL.x, 0, Valley.KITE_HILL.y))
		kite.setup(land.field, pages)
		add_child(grove)
		grove.position = _ground(Vector3(Valley.WOODLAND.x, 0, Valley.WOODLAND.y))
		grove.setup(land.field, leaves, _ground)
		bend = Vector3(land.valley.stream_x(Valley.BRIDGE_Z), 0, Valley.BRIDGE_Z)
		_bridge()
		_trails()
		_lanterns()
		_ready_sites = true
	grove.advance(delta)
	kite.advance(delta)
	var wind := land.field.sample_at(_wheel.global_position + Vector3.UP * 0.68)
	_wheel_rate = lerpf(_wheel_rate, 0.36 - wind.z * 1.6, 1.0 - exp(-1.3 * delta))
	_wheel.rotation.x += _wheel_rate * delta
	_glow(delta)


func reset_simulation() -> void:
	if _ready_sites:
		grove.reset_simulation()
		kite.reset_simulation()
		_wheel.rotation.x = 0.0
		_wheel_rate = 0.0
		_fireflies.hide()
		_pulse = 0.0


func nearby_hint(eye: Vector3) -> String:
	if not _ready_sites:
		return ""
	var room := studio.to_local(eye)
	if absf(room.x) < 3.0 and absf(room.z) < 2.0 and room.y < 3.4:
		return "ROOM"
	if eye.distance_to(kite.position) < 8.0 or eye.distance_to(kite.sail.global_position) < 5.0:
		return "KITE"
	if eye.distance_to(grove.position) < 6.5:
		return "GROVE"
	if eye.distance_to(kite.position + Vector3.LEFT * 5.0) < 10.0:
		return "MEADOW"
	if eye.distance_to(bend) < 7.0:
		return "BEND"
	return ""


func carrying_spray() -> bool:
	var spray := $"../Plants/Spray" as Parts
	for part in spray.parts:
		if part.current and part.current == interaction.active:
			return true
	return false


func carrying_paper() -> bool:
	for part in pages.parts:
		if part.current and part.current == interaction.active:
			return true
	return false


func _ground(point: Vector3) -> Vector3:
	_ray.from = Vector3(point.x, 55.0, point.z)
	_ray.to = _ray.from - Vector3.UP * 56.0
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit.is_empty():
		return Vector3(point.x, 0, point.z)
	return hit.position


func _deck(x: float, z: float) -> Vector3:
	return bend + Vector3(x, 0.91 + 1.38 * cos(x * PI / 13.6), z)


func _bridge() -> void:
	var planks := Shapes.new()
	var rail := Shapes.new()
	for i in 40:
		var a := _deck(-6.8 + i * 0.34, 0)
		var b := _deck(-6.8 + (i + 1) * 0.34, 0)
		var angle := atan2(b.y - a.y, 0.34)
		planks.box(a.lerp(b, 0.5), Vector3(a.distance_to(b) - 0.012, 0.158, 2.24), WOOD.lightened(0.06 * (i % 4)), Basis(Vector3.BACK, angle))
	for side: int in [-1, 1]:
		for i in 11:
			var foot := _deck(-6.8 + i * 1.36, side * 0.97)
			rail.box(foot + Vector3.UP * 0.4, Vector3(0.13, 1.18, 0.13), WOOD)
			rail.clump(foot + Vector3.UP, Vector3.ONE * 0.116, SUN, 0.6)
			if i in [1, 2, 8, 9]:
				planks.rod(Vector3(foot.x, -0.4, foot.z), foot, 0.132, WOOD)
			if i == 10:
				continue
			var other := _deck(-6.8 + (i + 1) * 1.36, side * 0.97)
			for h: float in [-0.13, 0.46, 0.88]:
				rail.rod(foot + Vector3.UP * h, other + Vector3.UP * h, 0.061, WOOD)
			var pennant := Shapes.new()
			pennant.triangle(Vector3(-0.23, 0, 0), Vector3(0.23, 0, 0), Vector3(0, -0.48, 0.06), [Color("ee6743"), Color("fff3cc"), Color("42aeaa")][i % 3])
			pennant.place(self, foot.lerp(other, 0.5) + Vector3(0, 0.88, side * 0.08), land.fabric)
	planks.place(self).create_trimesh_collision()
	rail.place(self).create_trimesh_collision()
	var wheel := Shapes.new()
	for i in 16:
		var axis := Basis(Vector3.RIGHT, i * TAU / 16.0)
		var edge := axis.y * 0.92
		wheel.box(edge, Vector3(0.66, 0.24, 0.085), WOOD.lightened(0.14), axis)
		for side: int in [-1, 1]:
			var center := Vector3.RIGHT * side * 0.27
			wheel.rod(center + edge, center + edge.rotated(Vector3.RIGHT, TAU / 16.0), 0.066, WOOD)
			if i % 2 == 0:
				wheel.rod(center, center + edge, 0.042, WOOD)
	wheel.rod(Vector3.LEFT * 0.39, Vector3.RIGHT * 0.39, 0.16, SUN)
	_wheel = wheel.place(self, bend + Vector3(3.36, 0.8, 1.98))
	var axle := Shapes.new()
	axle.rod(_wheel.position, _wheel.position + Vector3.RIGHT * 1.9, 0.084, WOOD)
	axle.box(_wheel.position + Vector3(1.56, -0.25, 0), Vector3(0.24, 1.0, 0.23), WOOD)
	axle.place(self)


func _trails() -> void:
	var bank := Shapes.new()
	for i in 25:
		var p := _ground(Vector3(-8.0 - i * 1.11, 0, 4.0 + 0.24 * i + sin(i * 0.48)))
		bank.clump(p, Vector3(0.46, 0.12, 0.38), Color("b6a17e"), i)
		if i % 5 == 4:
			var post := p + Vector3.BACK * 0.76
			bank.rod(post - Vector3.UP * 0.28, post + Vector3.UP * 1.48, 0.046, WOOD)
			var banner := Shapes.new()
			banner.quad(Vector3.ZERO, Vector3(0.0, 0.0, 0.22), Vector3(0.12, -0.77, 0.2), Vector3(0.07, -0.9, 0), Color("f56737"))
			banner.place(self, post + Vector3.UP * 1.45, land.fabric)
	var autumn: Array[ArrayMesh] = []
	var leaves := RandomNumberGenerator.new()
	leaves.seed = 840
	for tone: Color in [Color("ae6026"),Color("cc942e"),Color("a44724")]:
		autumn.append(land.Arbor.crown(tone,leaves,land.leaf_paint))
	var sites := PackedVector3Array()
	for i in 54:
		var z := _rng.randf_range(-26, -11)
		var root := _ground(Vector3(land.valley.stream_x(z)-_rng.randf_range(10.,17.),0,z))
		if root.distance_to(grove.position)<3.9 or not land.valley.plantable(root):
			continue
		var crowded := false
		for other in sites:
			if other.distance_squared_to(root)<3.22:
				crowded = true
				break
		if crowded:
			continue
		sites.append(root)
		var h := _rng.randf_range(3.65,7.14)
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var elbow := root+Vector3.UP*h*.51-axis*.18
		var high := root+Vector3.UP*h+axis*.49
		bank.bough([root-Vector3.UP*.26,elbow,high],[.179,.125,.039],Color("946449"))
		for j in 3:
			var end := high+axis.rotated(Vector3.UP,j*2.34)*1.22-Vector3.UP*(.31+j*.53)
			bank.bough([elbow,elbow.lerp(end,.63)+Vector3.UP*.18,end],[.079,.051,.014],WOOD)
		var canopy := MeshInstance3D.new()
		canopy.mesh = autumn[i%3]
		canopy.transform = Transform3D(Basis(Vector3.UP,i*1.4).scaled(Vector3(.73,.89,.78)),high-Vector3.UP*.48)
		canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i%3==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(canopy)
	bank.place(self)


func _lanterns() -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	var lamp := Shapes.new()
	lamp.clump(Vector3.ZERO, Vector3.ONE * 0.026, SUN, 0.5)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("fff590")
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	batch.mesh = lamp.finish(glow)
	batch.instance_count = 260
	for i in batch.instance_count:
		var base: Vector3 = [grove.position, bend, kite.position, Vector3(-8, 0.8, 2)][i % 4]
		_firefly_home.append(base + Vector3(_rng.randf_range(-5, 5), _rng.randf_range(0.73, 3.1), _rng.randf_range(-5, 5)))
	_fireflies.multimesh = batch
	_fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fireflies)
	_fireflies.hide()


func _glow(delta: float) -> void:
	_pulse -= delta
	if _pulse > 0.0:
		return
	_pulse = 0.045
	_night = land.dusk
	_fireflies.visible = _night > 0.12
	if not _fireflies.visible:
		return
	var time := land.field.elapsed
	for i in _firefly_home.size():
		var base := _firefly_home[i]
		var t := time + i * 2.44
		var shift := Vector3(sin(t), 0.43 * cos(t * 1.33), cos(t * 0.69))
		var point := base + shift + land.field.sample_at(base).limit_length(2.6) * 0.45
		var scale_factor := _night * (0.58 + 0.53 * sin(t * 2.7))
		_fireflies.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale_factor), point))
