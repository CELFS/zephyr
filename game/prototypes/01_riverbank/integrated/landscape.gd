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
@onready var environment: Environment = (valley.get_node("WorldEnvironment") as WorldEnvironment).environment
@onready var daylight: Daylight = $"../Daylight"
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 403
	_sky.shader = preload("valley_sky.gdshader")
	environment.sky = Sky.new()
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 0.94
	environment.tonemap_white = 4.7
	environment.fog_density = 0.00165
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.055
	environment.adjustment_saturation = 1.085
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


func _process(_delta: float) -> void:
	_sky.set_shader_parameter("drift", floorf(field.elapsed * 3.0) / 3.0)
	dusk = daylight.dusk
	var night := daylight.night
	var amber := daylight.twilight
	_sky.set_shader_parameter("axis", daylight.solar_axis)
	_sky.set_shader_parameter("night", night)
	_sky.set_shader_parameter("amber", amber)
	environment.fog_light_color = Color("b1cfe8").lerp(Color("f39b79"), amber).lerp(Color("28375b"), night)
	environment.ambient_light_color = Color("d2e5ff").lerp(Color("f7bac2"), amber).lerp(Color("839cd5"), night)
	environment.ambient_light_energy = 0.40 - night * 0.14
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
	var sprays: Array[ArrayMesh] = []
	var twigs := RandomNumberGenerator.new()
	twigs.seed = 520
	for shade: Color in [Color("246356"), Color("53894c"), Color("91b458"), Color("db8b35")]:
		var leaves := Shapes.new()
		var spray := Shapes.new()
		for i in 27:
			var t := float(i) / 27.0
			var point := Vector3(sqrt(t) * 2.16, 1.45 - 2.5 * t + rng.randf_range(-0.45, 0.45), 0).rotated(Vector3.UP, i * 2.4)
			var size := rng.randf_range(0.68, 1.24)
			var paint := shade.darkened(t * 0.29).lightened(rng.randf() * 0.068)
			leaves.clump(point, Vector3(size, size * 0.64, size), paint, i)
			for j in 14:
				var axis := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4 + i)
				var bud := point + axis * size * 0.76 + Vector3.UP * rng.randf_range(-0.32, 0.34)
				var wide := axis.cross(Vector3.UP) * rng.randf_range(0.11, 0.25)
				var end := bud + axis * 0.46 + Vector3.UP * rng.randf_range(-0.41, 0.33)
				leaves.quad(bud - wide, bud - axis * 0.21, bud + wide, end, paint.lightened(rng.randf() * 0.13))
			for k in 38:
				var angle := k * 2.39996 + i
				var y := 1.0 - (k + 0.5) / 19.0
				var radial := Vector3.RIGHT.rotated(Vector3.UP,angle)
				var stem := radial * sqrt(1.0 - y*y) + Vector3.UP * y * 0.66
				var origin := point + stem * size * twigs.randf_range(0.79,1.12)
				var tone := paint.lerp(Color("f6c663") if shade.r > 0.74 else Color("d2e468"),twigs.randf_range(0.02,0.43))
				for side: int in [-1,1]:
					var axis := radial.rotated(Vector3.UP,side*0.67)
					var broad := axis.cross(Vector3.UP) * 0.099
					var mid := origin + axis * 0.157 + Vector3.UP * 0.051
					var end := origin + axis * twigs.randf_range(0.24,0.43) + Vector3.UP * twigs.randf_range(-0.19,0.15)
					spray.quad(origin,mid-broad,end,mid+broad,tone)
		crowns.append(leaves.finish())
		sprays.append(spray.finish())
	var bark := Shapes.new()
	for j in 8:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4)
		var base := Vector3.UP * (1.9 + j * 0.24)
		var fork := base + axis * 0.85 + Vector3.UP * 0.97
		var paint := Color("5b4132").lightened(0.04 * (j % 3))
		bark.rod(Vector3.UP * 0.94, axis * 1.02 - Vector3.UP * 0.13, 0.28, paint, 0.2)
		bark.rod(base, fork, 0.165, paint, 0.58)
		bark.rod(fork, fork + axis * 1.24 + Vector3.UP * 0.81, 0.099, paint, 0.21)
		bark.rod(fork, fork + axis.rotated(Vector3.UP, 0.75) * 0.98 + Vector3.UP * 1.46, 0.08, paint, 0.15)
	for j in 9:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, j*TAU/9.0)
		var next := axis.rotated(Vector3.UP, TAU/9.0)
		var paint := Color("58372a").lightened(.036 * (j % 3))
		bark.quad(axis*.5,axis*.199+Vector3.UP*4.8,next*.199+Vector3.UP*4.8,next*.5,paint)
	var frame := bark.finish()
	var trees := valley.get_node("Vegetation").get_children()
	trees.append($"../Plants/NearTree")
	for tree in trees:
		var branches := MeshInstance3D.new()
		branches.mesh = frame
		branches.visibility_range_end = 93.0
		tree.add_child(branches)
		var autumn := rng.randf() < 0.14
		var level := 0
		for name_part: String in ["LowerCrown", "Crown", "UpperCrown"]:
			var crown := tree.get_node(name_part) as MeshInstance3D
			crown.material_override = null
			var tint := 3 if autumn and level > 0 else level
			crown.mesh = crowns[tint]
			if tree.position.length_squared() < 10000.0:
				var details := MeshInstance3D.new()
				details.mesh = sprays[tint]
				details.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				details.visibility_range_end = 46.0
				crown.add_child(details)
			crown.rotation.y = rng.randf() * TAU
			level += 1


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
		var shore := valley.water_distance(a) < 1.3
		var density := 2.15 if shore else 1.45
		if Vector2(a.x, a.z).distance_to(Valley.KITE_HILL) < 19.0:
			density = 5.2
		for j in roundi(u.cross(v).length() * 0.5 * density):
			var s := rng.randf()
			var t := rng.randf()
			var root := a + u * s + v * t if s + t < 1 else a + u * (1 - s) + v * (1 - t)
			if root.y < 0.028:
				continue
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
