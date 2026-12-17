extends Node3D

const Surfaces := preload("surfaces.gd")
const Shapes := preload("shapes.gd")
const Valley := preload("../flight/valley.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const Birds := preload("river_birds.gd")
const Coat := Color("ac6333")
const Belly := Color("f7dbac")
const Brown := Color("482e26")

class Deer:
	var body := Node3D.new()
	var neck: Node3D
	var legs: Array[MeshInstance3D] = []
	var panic := 0.0
	var escape := Vector3.ZERO
	var stride := 0.0
	var ears: Array[MeshInstance3D] = []
	var base := Vector3.ZERO
	var ground := 0.0

@onready var valley: Valley = $"../Riverbank"
@onready var field: Wind = $"../WindSystem"
@onready var birds: Birds = $"../Birds"
var _deer: Array[Deer] = []
var _flies := MultiMeshInstance3D.new()
var _wings := MultiMeshInstance3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _calls: Array[AudioStreamPlayer3D] = []
var _next := 0.0
var _step := 0


func _ready() -> void:
	_ray.collision_mask = 1
	for i in 6:
		_doe(i)
	_dragonflies()
	_voices()
	reset_simulation()


func _doe(i: int) -> void:
	var deer := Deer.new()
	_deer.append(deer)
	add_child(deer.body)
	var shape := Shapes.new()
	shape.mantle([Vector4(-.581,1.05,.034,.093),Vector4(-.467,1.014,.159,.236),Vector4(-.318,.971,.228,.309),Vector4(-.081,.941,.243,.288),Vector4(.122,.961,.201,.244),Vector4(.337,.982,.245,.297),Vector4(.489,1.024,.192,.237),Vector4(.561,1.02,.075,.143)],Coat,Belly)
	shape.oval(Vector3(0,1.178,.51),Vector3(.08,.081,.179),Coat,.64)
	shape.oval(Vector3(0,1.06,.52),Vector3(.113,.16,.18),Belly,-.56)
	if i % 3 == 1:
		for j in 15:
			shape.oval(Vector3((.232-.028*absf(sin(j))) * (-1 if j%2 else 1),1.07+.06*cos(j*2.61),.28*sin(j*2.61)),Vector3.ONE*.029,Belly,0,5)
	shape.place(deer.body,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.COAT))
	for j in 4:
		var limb := Shapes.new()
		var joint := Vector3(0,-.394,.11 if j>1 else -.05)
		var foot := Vector3(0,-.81,0)
		var haunch := Vector3(0,-.137,-.069 if j>1 else .023)
		limb.oval(Vector3(0,.081,.014),Vector3(.11,.228,.15),Coat,-.27)
		limb.rod(Vector3(0,.127,.0),haunch,.114,Coat,.74,9)
		limb.rod(haunch,joint,.084,Coat,.48,8)
		limb.rod(joint,foot,.046,Brown,.67,7)
		limb.oval(foot,Vector3(.052,.046,.072),Brown,0,6)
		deer.legs.append(limb.place(deer.body, Vector3(.137 if j%2 else -.137,.844,.37 if j>1 else -.37)))
	var face := Shapes.new()
	face.bough([Vector3(0,-.05,.034),Vector3(0,.153,-.104),Vector3(0,.339,-.198),Vector3(0,.48,-.22)],[.174,.146,.102,.087],Coat)
	face.oval(Vector3(0,.164,-.205),Vector3(.076,.181,.047),Belly,-.51)
	face.oval(Vector3(0,.49,-.27),Vector3(.123,.138,.181),Coat)
	face.oval(Vector3(0,.418,-.425),Vector3(.091,.084,.122),Belly,-.35)
	face.oval(Vector3(0,.406,-.522),Vector3(.059,.042,.044),Brown)
	for side: int in [-1,1]:
		face.oval(Vector3(side*.112,.5,-.315),Vector3(.02,.024,.045),Belly,-.28,9)
		face.oval(Vector3(side*.117,.502,-.317),Vector3(.022,.021,.032),Color("281d19"),0,10)
		face.oval(Vector3(side*.055,.409,-.53),Vector3(.011,.009,.016),Color("1c191c"),0,6)
		var ear := Vector3(side*.064,.55,-.213)
		var tip_ear := Vector3(side*.247,.76,-.133)
		var mid := ear.lerp(tip_ear,.53)
		var rim := Vector3(-side*.044,.045,.008)
		var pinna := Shapes.new()
		var apex := tip_ear-ear
		var center := mid-ear
		pinna.quad(Vector3.ZERO,center-rim,apex,center+rim,Coat)
		pinna.quad(Vector3.FORWARD*.003,center-rim*.68+Vector3.FORWARD*.016,apex*.86+Vector3.FORWARD*.006,center+rim*.68+Vector3.FORWARD*.016,Color("e4ae87"))
		var ear_mesh := MeshInstance3D.new()
		ear_mesh.mesh = pinna.finish()
		ear_mesh.position = ear
		deer.ears.append(ear_mesh)
		face.oval(Vector3(side*.127,.512,-.324),Vector3.ONE*.006,Belly,0,5)
		if i%3 == 2:
			var tip := Vector3(side*.185,.99,-.09)
			face.rod(Vector3(side*.055,.57,-.232),tip,.027,Belly,.44)
			face.rod(tip,tip+Vector3(side*.02,.14,-.14),.015,Belly,.04)
			face.rod(tip.lerp(Vector3(0,.59,-.25),.4),tip+Vector3(0,.02,-.21),.015,Belly,.05)
	deer.neck = face.place(deer.body,Vector3(0,1.05,-.406),Surfaces.paint(Surfaces.Kind.COAT))
	for ear_mesh in deer.ears:
		deer.neck.add_child(ear_mesh)
	deer.body.scale *= .67 if i%3 == 1 else 1.0
	var home := Vector3(-25,0,3) if i<3 else Vector3(32,0,9)
	deer.base = home + Vector3(sin(i*4.2)*2.8,0,(i%3)*2.36)


func _dragonflies() -> void:
	var body := Shapes.new()
	body.rod(Vector3.FORWARD*.085,Vector3.BACK*.202,.015,Color("13bfc3"),.3,6)
	body.oval(Vector3.FORWARD*.079,Vector3.ONE*.026,Color("217483"),0,5)
	var wing := Shapes.new()
	for side: int in [-1,1]:
		for j in 2:
			wing.triangle(Vector3(0,0,-.041+j*.05),Vector3(side*.21,.013,-.105+j*.15),Vector3(side*.172,.016,-.04+j*.15),Color("bfefff"))
	for group: MultiMeshInstance3D in [_flies,_wings]:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = body.finish() if group == _flies else wing.finish()
		batch.instance_count = 36
		group.multimesh = batch
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(group)


func _voices() -> void:
	# Short, noisy calls with a falling pitch contour and irregular breath.
	for i in 3:
		var sound := AudioStreamWAV.new()
		sound.format = AudioStreamWAV.FORMAT_16_BITS
		sound.mix_rate = 22050
		var data := PackedByteArray()
		var rng := RandomNumberGenerator.new()
		rng.seed = 554 + i
		var frames := 3012 + i*1202
		data.resize(frames*2)
		var phase := 0.0
		for j in frames:
			var u := j / float(frames)
			var hz := 3610.0 - i*740.0 - 940.0*u + 658*sin(u*4.8) + 107*sin(u*27.)
			phase += TAU * hz / sound.mix_rate
			var air := rng.randf_range(-0.07,0.07)
			var wave := sin(phase) + 0.18*sin(phase*2.01) + air
			data.encode_s16(2*j,roundi(11000.0 * wave * sin(PI*u) * (1.0-u*.7)))
		sound.data = data
		var voice := AudioStreamPlayer3D.new()
		voice.stream = sound
		voice.bus = &"Vegetation"
		voice.max_distance = 24
		voice.unit_size = 4
		voice.volume_db = -13.0
		add_child(voice)
		_calls.append(voice)


func reset_simulation() -> void:
	_step = 0
	_next = 1.9
	for call in _calls:
		call.stop()
	for deer in _deer:
		deer.body.position = deer.base
		deer.panic = 0.0
		deer.stride = 0.0


func _physics_process(delta: float) -> void:
	var t := field.elapsed
	var dark := birds.habitat.land.daylight.night
	if t > _next and dark < 0.45:
		var call := _calls[_step%3]
		call.position = birds.habitat.perches[(_step*7)%birds.habitat.perches.size()].global_position
		if DisplayServer.get_name() != "headless":
			call.play()
		_step += 1
		_next = t + 5.2 + 2.93*sin(_step*11.6)
	for i in _deer.size():
		_graze(_deer[i],i,t,delta)
	_flies.visible = dark < 0.68
	_wings.visible = _flies.visible
	if not _flies.visible:
		return
	for i in _flies.multimesh.instance_count:
		var z := (i%12) * 1.34 - 8.0 + sin(t*.91+i)
		if i >= 12:
			z += 64.0 if i < 24 else -58.0
		var arm := valley.fork_at(z)
		var x := valley.stream_x(z) if arm == Vector4.ZERO else valley.channel(z,arm).x
		var point := Vector3(x+2.48*sin(i*4.21+t*.54),valley.waterline(z)+.46+.26*sin(t*2.2+i),z)
		point += field.sample_at(point).limit_length(1.7)*.37
		var pose := Basis(Vector3.UP, sin(i+t*.9)*2.9)
		_flies.multimesh.set_instance_transform(i, Transform3D(pose,point))
		_wings.multimesh.set_instance_transform(i, Transform3D(pose * Basis(Vector3.BACK,sin(t*51+i)*.29),point))


func _graze(deer: Deer,i: int,t: float,delta: float) -> void:
	var eye := field.player.position
	var point := deer.body.position
	if point.distance_squared_to(eye)>8100.0:
		return
	var gust := field.disturbance(point+Vector3.UP)
	if gust.length()>2.55:
		deer.escape = gust.slide(Vector3.UP).normalized()
		deer.panic = 2.7
	deer.panic = maxf(0.0,deer.panic-delta)
	var alert := smoothstep(.0,1.6,deer.panic)
	var aim := deer.base + Vector3(3*cos(t*.097+i),0,2.6*sin(t*.132+i))
	if alert>0:
		aim = deer.base + deer.escape*5.6
	var direction := (aim-point).slide(Vector3.UP)
	var pace := maxf(alert*3.8, .57*smoothstep(.02,.47,sin(t*.48+i))) * smoothstep(.08,.74,direction.length())
	point += direction.normalized()*pace*delta
	_ray.from = Vector3(point.x,26,point.z)
	_ray.to = _ray.from - Vector3.UP*27
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if not hit.is_empty() and hit.collider == valley.get_node("Terrain"):
		point.y = hit.position.y
		deer.body.position = point
	if pace > 0.07:
		deer.body.rotation.y = lerp_angle(deer.body.rotation.y,atan2(-direction.x,-direction.z),delta*3.0)
	deer.neck.rotation.x = lerpf(deer.neck.rotation.x, -1.65 * (1.-smoothstep(.02,.46,pace)) + .05*sin(t*2.0+i),delta*2.7)
	for k in 2:
		var twitch := pow(maxf(0.,sin(t*2.3+i*2.71+k)),16.)
		deer.ears[k].rotation.x = .25*twitch-.34*alert-.19*smoothstep(.32,1.8,gust.length())
	deer.body.scale.y = (.67 if i%3==1 else 1.)*(1.+.009*sin(t*2.7+i))
	deer.stride += minf(12.,pace*5.)*delta
	for j in 4:
		deer.legs[j].rotation.x = sin(deer.stride)*minf(pace,.65)*(-1 if j in [0,3] else 1)
