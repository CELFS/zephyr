extends Node3D

const Paths := preload("footpaths.gd")
const Body := preload("resident.gd")
const Music := preload("refrain_music.gd")
const Parts := preload("refrain.glb")
const CLOTH := [&"Madder",&"Oilskin",&"Indigo"]
const DYES := [Color("873e33"),Color("294955"),Color("34374f")]
const THREAD := [Color("efaf58"),Color("c27342"),Color("7ba992")]
const BELLS := [&"Tide",&"Reed",&"Cloud"]
var musician := Body.new()
var music := Music.new()
var bells: Array[MeshInstance3D] = []
var lamps: Array[MeshInstance3D] = []
var speed := PackedFloat32Array([0.,0.,0.])
var glow := Vector3.ZERO
var kind := 0
var floor_point := Vector3.ZERO
var turn := .0
var gifts: Array[MeshInstance3D] = []
static var library: Dictionary[StringName,Mesh] = {}


static func piece(key: StringName) -> MeshInstance3D:
	if library.is_empty():
		var kit := Parts.instantiate()
		for node: MeshInstance3D in kit.get_children():
			var mesh := node.mesh.duplicate() as ArrayMesh
			var paint := StandardMaterial3D.new()
			paint.vertex_color_use_as_albedo = true
			paint.cull_mode = BaseMaterial3D.CULL_DISABLED
			paint.roughness = .78
			if node.name in BELLS:
				paint.metallic = .47
				paint.roughness = .32
			mesh.surface_set_material(0,paint)
			library[node.name] = mesh
		kit.free()
	var result := MeshInstance3D.new()
	result.mesh = library[key]
	return result


func setup(index: int,paths: Paths) -> void:
	kind = index
	var frame := piece(&"Lintel")
	add_child(frame)
	frame.visibility_range_end = 130.
	# Only the uprights obstruct flight. The bells must remain in reach of the wind.
	var bases := preload("shapes.gd").new()
	var posts := StaticBody3D.new()
	add_child(posts)
	for side: int in [-1,1]:
		var at := to_global(Vector3(1.51*side,0,0))
		var ground := to_local(paths.ground(Vector2(at.x,at.z)))
		var cap := Vector3(side*1.51,.095,0)
		var foot := ground-Vector3.UP*.17
		bases.rod(foot,cap,.236,Color("877160"),.81,9)
		bases.rod(cap,cap+Vector3.UP*.038,.194,Color("bba278"),.91,9)
		var base := CollisionShape3D.new()
		var stone := CylinderShape3D.new()
		stone.radius = .21
		stone.height = cap.y-foot.y+.038
		base.position = (foot+cap)*.5+Vector3.UP*.019
		base.shape = stone
		posts.add_child(base)
		var pole := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(.16,2.,.16)
		pole.shape = box
		pole.position = Vector3(1.51*side,.96,0)
		posts.add_child(pole)
	bases.place(self).visibility_range_end = 72.
	var crossbar := CollisionShape3D.new()
	var beam := BoxShape3D.new()
	beam.size = Vector3(3.44,.14,.14)
	crossbar.shape = beam
	crossbar.position.y = 1.87
	posts.add_child(crossbar)
	add_child(music)
	music.position.y = 1.1
	for i in 3:
		var bell := piece(BELLS[i])
		add_child(bell)
		bell.position = Vector3((i-1)*.97,1.84,0)
		bell.visibility_range_end = 68.
		bells.append(bell)
		var lamp := MeshInstance3D.new()
		var bead := SphereMesh.new()
		bead.radius = .038
		bead.height = .076
		bead.radial_segments = 10
		bead.rings = 5
		lamp.mesh = bead
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color("ffdf93")
		paint.emission_enabled = true
		paint.emission = Color("ffcb68")
		lamp.material_override = paint
		bell.add_child(lamp)
		lamp.position.y = -[1.41,1.16,.91][i]*.51-.177
		lamps.append(lamp)
		var token := piece(&"Swift")
		add_child(token)
		token.position = Vector3((i-1)*.66,2.08,0)
		token.scale = Vector3.ONE*.28
		token.hide()
		gifts.append(token)
	add_child(musician)
	musician.dress(index==1,index==0,DYES[index],THREAD[index],81+index)
	var mantle := piece(CLOTH[index])
	musician.chest.add_child(mantle)
	mantle.visibility_range_end = 43.
	var world := to_global(Vector3(-.57,0,-.92))
	floor_point = to_local(paths.ground(Vector2(world.x,world.z)))
	musician.position = floor_point
	musician.rotation.y = PI


func strike(i: int) -> void:
	speed[i] = 2.6
	glow[i] = 1.
	turn = .82


func advance(eye: Vector3,t: float,dt: float,night: float) -> void:
	var note := music.advance(dt,kind)
	if note>=0: strike(note)
	var near := eye.distance_squared_to(global_position)<1600.
	musician.visible = near
	if not near: return
	turn = maxf(0.,turn-dt)
	var idle := Vector3(sin(t*.24+kind)*1.7,1.4,3.1)
	var gaze := to_local(eye) if eye.distance_squared_to(global_position)<67. else idle
	if turn>=.1: gaze = Vector3(0,1.25,0)
	musician.work(floor_point,gaze,t+kind*1.7,dt,false,false)
	if turn>.0:
		var hand := kind%2
		var raise := sin(turn*PI/.82)
		musician.arms[hand].rotation.x = .36+raise*1.33
		musician.forearms[hand].rotation.x = .19+raise*.65
		musician.chest.rotation.x -= .12*raise
	for i in 3:
		var bell := bells[i]
		speed[i] -= (bell.rotation.x*(19.+i*5.)+speed[i]*1.98)*dt
		bell.rotation.x += speed[i]*dt
		bell.rotation.z = .026*sin(t*1.63+i)
		glow[i] = maxf(.0,glow[i]-dt*.87)
		lamps[i].scale = Vector3.ONE*(.46+night*.37+glow[i]*1.48)
		(lamps[i].material_override as StandardMaterial3D).emission_energy_multiplier = .45+night+glow[i]*4.
