extends Node3D

const Shapes := preload("shapes.gd")
const Birds := preload("river_birds.gd")
const Whale := preload("sky_whale.gd")
const Daylight := preload("daylight.gd")
const Valley := preload("../flight/valley.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Plants := preload("../lightweight_objects/riverbank_plants.gd")
const Interaction := preload("res://systems/interaction/interaction_system.gd")
const Brass := Color("bc8041")
const Slate := Color("516569")
const Chalk := Color("efe5ca")
const POOL := 72

signal plume_found
signal dial_awake
signal sighting
signal star_garden

@onready var birds: Birds = $"../Birds"
@onready var sky: Daylight = $"../Daylight"
@onready var plants: Plants = $"../Plants"
@onready var plumes: Parts = $"../Plants/Plumes"
@onready var stars: Parts = $"../Plants/Starlight"
@onready var interaction: Interaction = $"../InteractionSystem"
const Landscape := preload("landscape.gd")
@onready var landscape: Landscape = $"../Landscape"
var whale := Whale.new()
var observatory := Node3D.new()
var _wheel: MeshInstance3D
var _sphere: MeshInstance3D
var _halo := OmniLight3D.new()
var _perch := Node3D.new()
var _rng := RandomNumberGenerator.new()
var _ready_sites := false
var _offered := false
var _charged := false
var _lit := false
var _seen := false
var _rotation := 0.0
var _garden := 0
var _spark_mat := StandardMaterial3D.new()


func _ready() -> void:
	_rng.seed = 505
	add_child(whale)
	whale.setup(sky)
	add_child(observatory)
	add_child(_perch)
	_feathers()
	_constellation()
	birds.fled.connect(_shed)
	stars.settled.connect(_land)
	reset_simulation()


func _feathers() -> void:
	var plume := Shapes.new()
	plume.rod(Vector3.ZERO,Vector3.BACK*0.54,0.011,Brass,0.13)
	for i in 17:
		var u := (i+0.5)/17.0
		var base := Vector3.BACK * (0.064 + u*0.456)
		for side: int in [-1,1]:
			var lift := sin(u*PI)
			var tip := base + Vector3(side*0.092,0.028,0.117) * lift
			plume.quad(base,tip,tip+Vector3.BACK*0.025,base+Vector3.BACK*0.028,Chalk if side>0 else Color("aedaed"))
	for i in 3:
		var pose := Transform3D(Basis(Vector3.UP,TAU*i/3.0),Vector3(0,0.043,0))
		plumes.attach(_perch, pose,Color.WHITE,_rng)
	plumes.prepare(plume.finish(),sky.field.player)


func _constellation() -> void:
	for i in POOL:
		var angle := TAU * i / POOL
		var offset := Vector3(cos(angle),0.32*sin(angle*4.0),sin(angle)) * (1.1+0.25*cos(angle*3.0))
		stars.attach(observatory,Transform3D(Basis(Vector3.UP,angle),offset),Color.WHITE,_rng)
	var bead := Shapes.new()
	for side: int in [-1,1]:
		bead.rod(Vector3.ZERO, Vector3.UP * side * 0.109,0.049,Chalk,0.01,5)
		bead.rod(Vector3.ZERO, Vector3.RIGHT * side * 0.078,0.032,Chalk,0.01,5)
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.albedo_color = Color(0.76,2.25,2.4)
	stars.prepare(bead.finish(_spark_mat),sky.field.player)


func _monument() -> void:
	var valley := birds.valley
	var z := 64.0
	var x := lerpf(valley.stream_x(z) - Valley.STREAM_HALF_WIDTH, valley.channel(z,Valley.FORKS[1]).x, 0.43)
	var ray := PhysicsRayQueryParameters3D.create(Vector3(x,40,z), Vector3(x,-2,z),1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	observatory.position = Vector3(x,hit.position.y+2.1,z)
	var rock := Shapes.new()
	var inlay := Shapes.new()
	var ivy := Shapes.new()
	for j in 3:
		var base := Vector3.UP * (-2.86+j*0.34)
		var width := 3.36-j*0.37
		rock.rod(base,base + Vector3.UP*0.35,width,Slate.lightened(j*0.065),0.99,24)
		for k in 24:
			var direction := Vector3.RIGHT.rotated(Vector3.UP,(k+0.5*j)*TAU/24)
			var tangent := direction.cross(Vector3.UP)
			var stone := base + direction*(width-0.15) + Vector3.UP*0.19
			rock.box(stone,Vector3(width*0.247,0.344,0.39), Slate.lightened(_rng.randf_range(0.0,0.16)),Basis(tangent,Vector3.UP,-direction))
	rock.rod(Vector3.DOWN*1.91,Vector3.DOWN*1.02,0.66, Slate,0.48,10)
	for i in 24:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/24)
		var base := axis * 2.04 - Vector3.UP * 1.798
		rock.rod(base,base+axis*(0.23 if i%3 else 0.49),0.021,Brass)
		if i%3:
			continue
		var root := base+axis*1.06
		var height := 1.63+1.38*cos(i*1.34)
		rock.rod(root-Vector3.UP*1.46,root+Vector3.UP*height,0.281, Slate,0.68,7)
		rock.rod(root+Vector3.UP*height,root+Vector3.UP*(height+0.079),0.214, Brass,1.0,7)
		for j in 3:
			var foot := root + Vector3.UP*(height-j*0.117)
			rock.rod(foot,foot+Vector3.UP*0.077,0.253,Slate.lightened(.09),0.94,8)
		for j in 17:
			var u := j/16.0
			var pos := root + Vector3.UP*(height*u-.16) + Vector3.RIGHT.rotated(Vector3.UP,u*6.2+i)*.234
			ivy.clump(pos,Vector3(.13,.17,.11), Color("628146").darkened(.16*sin(j)),j)
	for i in 64:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, TAU*i/64.0)
		var next := axis.rotated(Vector3.UP,TAU/64.0)
		var base := Vector3.DOWN*1.79
		for radius: float in [0.84,1.98]:
			inlay.rod(base+axis*radius,base+next*radius,.018,Brass)
	for i in 8:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, TAU*i/8.0)
		var tangent := axis.cross(Vector3.UP)
		var base := Vector3.DOWN*1.784
		inlay.triangle(base+axis*.69,base+axis*1.84,base+axis*1.23+tangent*.143,Chalk)
		inlay.triangle(base+axis*.69,base+axis*1.84,base+axis*1.23-tangent*.143,Brass)
	rock.place(observatory).create_trimesh_collision()
	inlay.place(observatory)
	ivy.place(observatory)
	var ring := Shapes.new()
	for i in 64:
		var edge := Vector3.UP.rotated(Vector3.BACK,i*TAU/64)*1.15
		ring.rod(edge,edge.rotated(Vector3.BACK,TAU/64),0.044,Brass)
		ring.rod(edge,edge*0.87,0.011,Chalk)
		if i%8 == 0:
			ring.oval(edge,Vector3.ONE*0.071,Chalk,0,6)
	_wheel = ring.place(observatory)
	var inner := MeshInstance3D.new()
	inner.mesh = _wheel.mesh
	inner.rotation.x = 0.91
	inner.scale *= 0.83
	_wheel.add_child(inner)
	var crystal := Shapes.new()
	crystal.oval(Vector3.ZERO,Vector3.ONE*0.195,Chalk)
	_sphere = crystal.place(observatory,Vector3.ZERO,_spark_mat)
	_sphere.hide()
	_halo.light_color = Color("79e8ff")
	_halo.omni_range = 6
	observatory.add_child(_halo)
	_ready_sites = true


func _retire(batch: Parts, i: int) -> void:
	batch.parts[i].regrow()
	batch.parts[i].dormant = true
	batch.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3.DOWN*10))


func reset_simulation() -> void:
	_offered = false
	_charged = false
	_lit = false
	_seen = false
	_rotation = 0.0
	_garden = 0
	whale.reset_simulation()
	landscape.reflect_rings(0.)
	for i in plumes.parts.size():
		_retire(plumes,i)
	for i in stars.parts.size():
		_retire(stars,i)
	if _ready_sites:
		_sphere.hide()
		_halo.light_energy = 0.0


func _shed(point: Vector3) -> void:
	if _offered:
		return
	_offered = true
	_perch.position = point + Vector3.UP * 0.018
	for i in plumes.parts.size():
		var feather := plumes.parts[i]
		feather.dormant = false
		feather.lift(null)
		feather.pose.origin = point + Vector3.UP * 0.82
		feather.velocity = Vector3(-0.54,1.56,i-1)
	plume_found.emit()


func _land(part: Parts.Part, support: CollisionObject3D) -> void:
	if support == birds.valley.get_node("Terrain") and plants.sow_light(part.pose.origin - Vector3.UP*stars.response.clearance):
		part.regrow()
		_garden += 1
		if _garden == 3:
			star_garden.emit()


func _physics_process(delta: float) -> void:
	if not _ready_sites:
		_monument()
	var t := sky.field.elapsed
	var target := observatory.position
	var wind := sky.field.sample_at(target)
	_rotation = lerpf(_rotation, 0.14 + wind.length()*0.72, 1.-exp(-delta*2.6))
	_wheel.rotation.y += _rotation*delta
	_wheel.rotation.z = 0.29*sin(t*0.52)
	if _offered:
		plumes.advance(sky.field,delta)
	if not _charged:
		for i in plumes.parts.size():
			var part := plumes.parts[i]
			if not part.dormant and part.pose.origin.distance_to(target) < 4.3:
				var offered := part.current
				for j in plumes.parts.size():
					if i == j or (offered != null and plumes.parts[j].current == offered):
						_retire(plumes,j)
				_charged = true
				_sphere.show()
				whale.invite(target)
				dial_awake.emit()
				break
	_halo.light_energy = 1.35 + sin(t*1.56)*0.29 if _charged else 0.0
	if _charged and sky.night > 0.5 and not _lit:
		_lit = true
		for part in stars.parts:
			part.dormant = false
			part.regrow()
	if _lit:
		stars.advance(sky.field,delta)
	if _charged:
		var distance := target.distance_to(sky.field.player.position)
		landscape.reflect_rings(1.-smoothstep(4.,19.,distance))
	if not _seen and whale.visible and whale.position.distance_to(sky.field.player.position) < 23:
		_seen = true
		sighting.emit()


func guidance(eye: Vector3) -> String:
	if not _ready_sites:
		return ""
	if interaction.active:
		for part in stars.parts:
			if part.current == interaction.active:
				return "LIGHT_BRUSH"
		if not _charged:
			for part in plumes.parts:
				if part.current == interaction.active:
					var heading := -interaction.camera.global_basis.z.slide(Vector3.UP)
					var toward := (observatory.position-eye).slide(Vector3.UP)
					var angle := heading.signed_angle_to(toward,Vector3.UP)
					if absf(angle) > 0.41:
						return "RING_LEFT" if angle > 0 else "RING_RIGHT"
					return "TO_RING"
		return ""
	if eye.distance_to(observatory.position)<7.0:
		if not _charged:
			return "RING"
		return "COLLECT_LIGHT" if _lit else "RING_WAIT"
	if _offered and not _charged:
		for part in plumes.parts:
			if not part.dormant and part.pose.origin.distance_to(eye)<4.7:
				return "FEATHER"
	return ""
