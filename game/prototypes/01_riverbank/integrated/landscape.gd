extends Node3D

const Daylight := preload("daylight.gd")
const Shapes := preload("shapes.gd")
const FOLIAGE := preload("foliage.gdshader")
const Valley := preload("../flight/valley.gd")
const Wind := preload("res://systems/wind/wind_system.gd")

@onready var valley: Valley = $"../Riverbank"
@onready var field: Wind = $"../WindSystem"
var hills := ShaderMaterial.new()
var foliage := ShaderMaterial.new()
var fabric := ShaderMaterial.new()
var dusk := 0.0
var _sky := ShaderMaterial.new()
var _cloud_bank: MeshInstance3D
@onready var environment: Environment = (valley.get_node("WorldEnvironment") as WorldEnvironment).environment
@onready var daylight: Daylight = $"../Daylight"
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 403
	_sky.shader = preload("valley_sky.gdshader")
	environment.sky = Sky.new()
	environment.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	environment.sky.radiance_size = Sky.RADIANCE_SIZE_64
	environment.sky.sky_material = _sky
	hills.shader = preload("hills.gdshader")
	valley.terrain.material_override = hills
	foliage.shader = FOLIAGE
	fabric.shader = FOLIAGE
	fabric.set_shader_parameter("fabric", true)
	_canopies()
	_borders()
	_clouds()


func _process(_delta: float) -> void:
	hills.set_shader_parameter("elapsed", field.elapsed)
	dusk = daylight.dusk
	_cloud_bank.position.x = 26.0 * sin(field.elapsed * 0.017)
	_cloud_bank.position.z = 18.0 * sin(field.elapsed * 0.023)
	var night := daylight.night
	var amber := daylight.twilight
	_sky.set_shader_parameter("axis", daylight.solar_axis)
	_sky.set_shader_parameter("night", night)
	_sky.set_shader_parameter("amber", amber)
	environment.fog_light_color = Color("d6e7f1").lerp(Color("f39b79"), amber).lerp(Color("28375b"), night)
	environment.ambient_light_color = Color("d2e5ff").lerp(Color("f7bac2"), amber).lerp(Color("839cd5"), night)
	environment.ambient_light_energy = 0.52 - night * 0.2
	for mat: ShaderMaterial in [foliage, fabric]:
		mat.set_shader_parameter("elapsed", field.elapsed)
		mat.set_shader_parameter("breeze", field.breeze)
		mat.set_shader_parameter("source_count", field.count)
		mat.set_shader_parameter("swirl_count", field.swirl_count)
		if field.count:
			mat.set_shader_parameter("regions", field.regions)
			mat.set_shader_parameter("flows", field.flows)


func _canopies() -> void:
	var crowns: Array[ArrayMesh] = []
	for shade: Color in [Color("458153"), Color("76a23d"), Color("a0b539"), Color("d99536")]:
		var leaves := Shapes.new()
		for i in 27:
			var t := float(i) / 27.0
			var point := Vector3(sqrt(t) * 2.16, 1.45 - 2.5 * t + rng.randf_range(-0.45, 0.45), 0).rotated(Vector3.UP, i * 2.4)
			var size := rng.randf_range(0.68, 1.24)
			leaves.clump(point, Vector3(size, size * 0.76, size), shade.darkened(t * 0.26), i)
		crowns.append(leaves.finish())
	var trees := valley.get_node("Vegetation").get_children()
	trees.append($"../Plants/NearTree")
	for tree in trees:
		var autumn := rng.randf() < 0.14
		var level := 0
		for name_part: String in ["LowerCrown", "Crown", "UpperCrown"]:
			var crown := tree.get_node(name_part) as MeshInstance3D
			crown.material_override = null
			crown.mesh = crowns[3 if autumn and level > 0 else level]
			crown.rotation.y = rng.randf() * TAU
			level += 1


func _clouds() -> void:
	var clouds := Shapes.new()
	for i in 25:
		var center := Vector3(rng.randf_range(310, 535), rng.randf_range(85, 175), 0).rotated(Vector3.UP, i * 2.4)
		for j in 9:
			var radius := rng.randf_range(16, 42)
			var point := center + Vector3(rng.randf_range(-46, 46), 0, rng.randf_range(-35, 35))
			clouds.clump(point, Vector3(radius, radius * rng.randf_range(0.3, 0.85), radius), Color("fff9ec"), j)
	_cloud_bank = clouds.place(self)
	_cloud_bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _borders() -> void:
	var meshes: Array[ArrayMesh] = []
	for color: Color in [Color("ffb740"), Color("fff7e3"), Color("fa7564"), Color("a98adf")]:
		var flower := Shapes.new()
		var tip := Vector3(0.12, 0.86, 0.0)
		flower.rod(Vector3.ZERO, tip, 0.014, Color("548235"), 0.55, 3)
		for i in 6:
			var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6.0)
			var edge := d.cross(Vector3.UP) * 0.067
			var mid := tip + d * 0.084 + Vector3.UP * 0.02
			flower.quad(tip, mid - edge, tip + d * 0.15 + Vector3.UP * 0.065, mid + edge, color)
			flower.triangle(tip, tip + d * 0.048, tip + Vector3.UP * 0.06, Color("e28d16"))
		meshes.append(flower.finish(foliage))
	var rush := Shapes.new()
	for i in 11:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var wide := axis.cross(Vector3.UP) * 0.046
		var root := axis * 0.07
		var tip := axis * 0.39 + Vector3.UP * rng.randf_range(0.38, 1.2)
		rush.triangle(root - wide, root + wide, tip, Color("729545").lightened(i * 0.022))
	rush.rod(Vector3.ZERO, Vector3.UP, 0.015, Color("79913e"))
	rush.rod(Vector3.UP * 0.85, Vector3.UP * 1.09, 0.047, Color("954d28"))
	meshes.append(rush.finish(foliage))
	var rock := Shapes.new()
	rock.clump(Vector3.ZERO, Vector3(0.39, 0.29, 0.31), Color("999580"), 2.8)
	meshes.append(rock.finish())
	var groups: Array = [[], [], [], [], [], []]
	var cottage := valley.get_node("Cottage") as Node3D
	var faces := valley.terrain.mesh.get_faces()
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var u := faces[i + 1] - a
		var v := faces[i + 2] - a
		if absf(a.z) > 75 or absf(a.x) > 66:
			continue
		var shore := absf(a.x - valley.stream_x(a.z)) < 5.6
		var density := 3.5 if shore else 1.45
		if Vector2(a.x, a.z).distance_to(Valley.KITE_HILL) < 19.0:
			density = 5.2
		for j in roundi(u.cross(v).length() * 0.5 * density):
			var s := rng.randf()
			var t := rng.randf()
			var root := a + u * s + v * t if s + t < 1 else a + u * (1 - s) + v * (1 - t)
			var noise := sin(root.x * 0.72 + sin(root.z)) + cos(root.z * 0.49 - root.x * 0.35)
			var kind := 4 if noise > 0.48 else 5
			if not shore:
				var hillside := Vector2(root.x, root.z).distance_to(Valley.KITE_HILL)
				if hillside < 19.0:
					noise += 1.28 * (1.0 - smoothstep(7.0, 19.0, hillside))
				if noise < 0.77 or root.distance_squared_to(cottage.position) < 19:
					continue
				kind = posmod(floori(root.z * 0.21 + sin(root.x * 0.8) * 0.65 + rng.randf() * 0.6), 4)
			var size := rng.randf_range(0.42, 1.19)
			if kind == 5:
				size *= rng.randf_range(0.32, 1.45)
			var pose := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
			groups[kind].append(Transform3D(pose, root - Vector3.UP * 0.035))
	for i in meshes.size():
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = meshes[i]
		batch.instance_count = groups[i].size()
		for j in batch.instance_count:
			batch.set_instance_transform(j, groups[i][j])
		var patch := MultiMeshInstance3D.new()
		patch.multimesh = batch
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(patch)
