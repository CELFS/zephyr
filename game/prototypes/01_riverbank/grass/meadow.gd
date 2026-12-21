extends Node3D

const WindSystem := preload("res://systems/wind/wind_system.gd")
const Valley := preload("res://prototypes/01_riverbank/flight/valley.gd")
const GRASS_SHADER := preload("res://prototypes/01_riverbank/grass/grass.gdshader")

@export var field: WindSystem
@export var valley: Valley
@export var both_banks := false
@export var patch_size := Vector2(30.0, 40.0)
@export_range(1, 40) var tufts_per_meter: int = 15
@export_range(2.0, 12.0) var chunk_size: float = 5.0

var sample_roots := PackedVector3Array()
var _material := ShaderMaterial.new()
var _full: ArrayMesh
var _light: ArrayMesh
var _plumes: MultiMesh
var _plume_meshes: Array[Mesh] = []
var _patches: Array[MultiMesh] = []
var _centers := PackedVector3Array()
var _last_eye := Vector3.INF
var _density := 1.
var _reach := .0


func _ready() -> void:
	_material.shader = GRASS_SHADER
	var rng := RandomNumberGenerator.new()
	rng.seed = 102
	var tuft := _make_tuft()
	var chunks: Dictionary[Vector2i, PackedVector3Array] = {}
	var faces := valley.terrain.mesh.get_faces()
	# Sample the actual triangles so roots follow the rendered slope at every bend.
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		var center := (a + b + c) / 3.0
		var island := both_banks and valley.braided and absf(center.z - 64.0) < 17.0 and absf(center.x + 6.0) < 20.0
		var hill := both_banks and absf(center.x - Valley.KITE_HILL.x) < 18.0 and absf(center.z - Valley.KITE_HILL.y) < 17.0
		if (not island and not hill and absf(center.z) > patch_size.y / 2.0) or (not both_banks and center.x > valley.stream_x(center.z)):
			continue
		if not hill and maxf(a.x, maxf(b.x, c.x)) < -patch_size.x:
			continue
		if center.x > patch_size.x:
			continue
		var area := (b - a).cross(c - a).length() * 0.5
		var density := 0.52 if center.x > valley.stream_x(center.z) else 1.0
		if island:
			density = 0.46
		elif hill and center.x < -patch_size.x:
			density = 0.53
		for j in roundi(area * tufts_per_meter * density):
			var uv := Vector2(rng.randf(), rng.randf())
			if uv.x + uv.y > 1.0:
				uv = Vector2.ONE - uv
			var point := a + (b - a) * uv.x + (c - a) * uv.y
			if valley.cultivated(point,.34) or point.y < valley.waterline(point.z)+.14 or (not hill and point.x < -patch_size.x):
				continue
			if both_banks:
				var edge := maxf(absf(point.z) / (patch_size.y * 0.5), absf(point.x) / patch_size.x)
				if island:
					edge = Vector2(point.x+6.0,point.z-64.0).length() / 17.0
				elif hill:
					edge = minf(edge, Vector2(point.x, point.z).distance_to(Valley.KITE_HILL) / 16.0)
				if smoothstep(0.54, 1.0, edge) > rng.randf():
					continue
			var cell := Vector2i(floori(point.x / chunk_size), floori(point.z / chunk_size))
			if not chunks.has(cell):
				chunks[cell] = PackedVector3Array()
			chunks[cell].append(point)
	for cell: Vector2i in chunks:
		_add_chunk(tuft, chunks[cell], rng)
	if both_banks and valley.braided:
		var heads := preload("seed_heads.gd")
		_plumes = heads.scatter(self,_material,sample_roots)
		if _plumes:
			_plume_meshes.assign([_plumes.mesh,heads.mesh(_material,true)])


func _make_tuft(simple := false) -> ArrayMesh:
	if simple and _light: return _light
	if not simple and _full: return _full
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_material)
	for i in (5 if simple else 7):
		var outward := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var across := outward.cross(Vector3.UP)
		var root := outward * (0.04 + i * 0.018) - Vector3.UP * 0.04
		var height := .61+.33*absf(sin(i*3.93))
		var reach := .19+.26*absf(cos(i*2.26))
		var width := .009+.007*absf(sin(i*5.1))
		if simple: width *= 1.53
		var turn := across*(.086*sin(i*2.91))
		var tip := root+Vector3.UP*height+outward*reach+turn
		var mid := root+Vector3.UP*(height*.57)+outward*reach*.18
		var shoulder := root+Vector3.UP*(height*.85)+outward*reach*.54+turn*.38
		# The upper edges twist as a blade unfurls. Both detail levels keep the same roots.
		var twist := sin(i*4.73)*.91
		var spine := across.rotated(Vector3.UP,twist*.37)*width*.86
		var end := across.rotated(Vector3.UP,twist)*width*.48
		var points := [root-across*width,root+across*width,mid-spine,mid+spine,shoulder-end,shoulder+end,tip]
		if simple:
			for j: int in [0,1,2,3,6]:
				surface.set_uv(Vector2(.5 if j==6 else float(j%2),minf(1.,floorf(j*.5)*.57)))
				surface.set_normal(Vector3.UP)
				surface.add_vertex(points[j])
			for index: int in [0,1,2,2,1,3,2,3,4]:
				surface.add_index(i*5+index)
			continue
		for j in 7:
			surface.set_uv(Vector2(.5 if j==6 else float(j%2),[0.,0.,.57,.57,.85,.85,1.][j]))
			surface.set_normal(Vector3.UP)
			surface.add_vertex(points[j])
		for index: int in [0,1,2,2,1,3,2,3,4,4,3,5,4,5,6]:
			surface.add_index(i*7+index)
	var mesh := surface.commit()
	if simple: _light = mesh
	else: _full = mesh
	return mesh


func _add_chunk(tuft: ArrayMesh, roots: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = tuft
	batch.instance_count = roots.size()
	# Prefix thinning must sample every triangle. Keep sampling and growth RNG in their original order.
	var slots := PackedInt32Array()
	slots.resize(roots.size())
	var shuffle := RandomNumberGenerator.new()
	shuffle.seed = 3141+roots.size()
	for i in roots.size():
		var j := shuffle.randi_range(0,i)
		slots[i] = slots[j]
		slots[j] = i
	var yard := valley.get_node("Cottage") as Node3D
	var porch := valley.porch()
	var end := Vector2(valley.landing().x, valley.landing().z)
	for i in roots.size():
		var point := roots[i]
		# Retain a sparse set of real roots without reading back the render batch.
		if i % 16 == 0:
			sample_roots.append(point)
		var variation := sin(point.x * 1.3) * cos(point.z * 1.7)
		var height := rng.randf_range(0.35, 0.72) + 0.12 * variation
		if both_banks and valley.braided:
			# The worn lip of the fishing spot opens a sightline to the eddy.
			var bank := Vector2(point.x,point.z)
			var foot := Geometry2D.get_closest_point_to_segment(bank,Vector2(-4.72,.31),Vector2(-4.27,2.82))
			height *= lerpf(.42,1.,smoothstep(.21,.94,foot.distance_to(bank)+variation*.086))
		if both_banks and point.x < -14.0:
			var clearing := Vector2(point.x, point.z - 1.0).distance_to(Valley.WOODLAND)
			height *= lerpf(0.23, 1.0, smoothstep(2.6, 4.3, clearing))
		if both_banks and point.x > 0.0:
			var xz := Vector2(point.x, point.z)
			var distance := xz.distance_to(Geometry2D.get_closest_point_to_segment(xz, Vector2(porch.x, porch.z), end))
			height *= lerpf(0.08, 1.0, smoothstep(0.43, 0.97, distance))
			var local := yard.to_local(point)
			if absf(local.x) < 3.08 and absf(local.z) < 2.05:
				height = 0.012
			elif absf(local.x) < 4.0 and local.z < 7.0 and local.z > -3.0:
				height *= 0.25
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(1.0, height, 1.0))
		batch.set_instance_transform(slots[i], Transform3D(basis, point))
		batch.set_instance_custom_data(slots[i], Color(height, rng.randf() * TAU, rng.randf(), rng.randf()))
	# Sample the patch location once. Never read back instance buffers during flight.
	var center := Vector3.ZERO
	for point in roots: center += point
	_centers.append(center/roots.size())
	_patches.append(batch)
	var chunk := MultiMeshInstance3D.new()
	chunk.multimesh = batch
	chunk.extra_cull_margin = 1.0
	chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chunk)


func border(points: PackedVector3Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3821
	var cells: Dictionary[Vector2i,PackedVector3Array] = {}
	for p in points:
		var key := Vector2i(floori(p.x/22.),floori(p.z/22.))
		if not cells.has(key): cells[key] = PackedVector3Array()
		cells[key].append(p)
	var tuft := _make_tuft()
	for key in cells:
		# Keep both shoulders planted when a profile draws only a prefix.
		var roots := cells[key]
		for i in range(roots.size()-1,0,-1):
			var j := rng.randi_range(0,i)
			var point := roots[i]
			roots[i] = roots[j]
			roots[j] = point
		_add_chunk(tuft,roots,rng)


func set_density(fraction: float,reach: float,simple := false) -> void:
	_density = fraction
	_reach = reach
	_last_eye = Vector3.INF
	var blades := _make_tuft(simple)
	if _plumes:
		_plumes.mesh = _plume_meshes[int(simple)]
	for child in get_children():
		var chunk := child as MultiMeshInstance3D
		if not chunk: continue
		var batch := chunk.multimesh
		# Plumes use the grass shader but keep their own stem and awn geometry.
		if batch.mesh==_full or batch.mesh==_light:
			batch.mesh = blades
		batch.visible_instance_count = ceili(batch.instance_count*fraction)
		chunk.visibility_range_end = reach
		chunk.visibility_range_end_margin = 2.


# Thin only the shuffled blade batches. Flower carriers and seed plumes remain intact.
func _thin_banks(eye: Vector3) -> void:
	_last_eye = eye
	var outer := minf(_reach,34.)
	for i in _patches.size():
		var distance := eye.distance_squared_to(_centers[i])
		var batch := _patches[i]
		var ratio := .31 if distance>=outer*outer else 1.-.69*smoothstep(9.,outer,sqrt(distance))
		var count := ceili(batch.instance_count*_density*ratio)
		if batch.visible_instance_count!=count:
			batch.visible_instance_count = count


func morning(amount: float) -> void:
	_material.set_shader_parameter("dew",amount)


func _process(_delta: float) -> void:
	if _reach>0. and _last_eye.distance_squared_to(field.player.position)>1.:
		_thin_banks(field.player.position)
	_material.set_shader_parameter("elapsed", field.elapsed)
	_material.set_shader_parameter("breeze", field.breeze+field.climate.flow(field.player.position)*.18)
	_material.set_shader_parameter("source_count", field.count)
	_material.set_shader_parameter("swirl_count", field.swirl_count)
	if field.count > 0:
		_material.set_shader_parameter("regions", field.regions)
		_material.set_shader_parameter("flows", field.flows)
		_material.set_shader_parameter("previous_regions", field.previous_regions)
