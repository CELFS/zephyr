extends Node3D

const Surfaces := preload("surfaces.gd")
const Shapes := preload("shapes.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const Bark := Color("71432e")
const Fur := Color("d8a977")
const White := Color("fff3d8")

var rabbit := Node3D.new()
var _ears: Array[MeshInstance3D] = []
var _hop := 0.0
var _target := Vector3.ZERO
var _from := Vector3.ZERO
var _rest := 0.0
var _rng := RandomNumberGenerator.new()
var _field: Wind
var _litter: Parts
var _ground: Callable
var _flight := false
var _home: Vector3


func setup(field: Wind, leaves: Parts, ground: Callable) -> void:
	_field = field
	_litter = leaves
	_ground = ground
	_rng.seed = 304
	var log_mesh := Shapes.new()
	var a := Vector3(-2.6, 0.38, -1.0)
	var b := Vector3(1.6, 0.32, -1.0)
	log_mesh.rod(a, b, 0.47, Bark, 0.85, 10)
	for i in 5:
		log_mesh.rod(b + Vector3.RIGHT * (0.005 * i), b + Vector3.RIGHT * (0.005 * (i + 1)), 0.33 - i * 0.063, Color("d9a670") if i % 2 else Color("ba8153"), 1.0, 11)
	for i in 23:
		var root := a.lerp(b, _rng.randf()) + Vector3(0, 0.38, _rng.randf_range(-0.19, 0.19))
		log_mesh.clump(root, Vector3(0.35, 0.12, 0.2), Color("759532"), i)
	log_mesh.place(self).create_trimesh_collision()
	var fungi := Shapes.new()
	for i in 31:
		var base := Vector3(_rng.randf_range(-2.7, 2.0), 0, _rng.randf_range(-0.51, -0.12))
		base = _ground.call(position + base) - position
		var cap := base + Vector3.UP * _rng.randf_range(0.09, 0.27)
		fungi.rod(base, cap, 0.035, White)
		fungi.clump(cap, Vector3(0.115, 0.082, 0.115), Color("d95825"), i * 0.37)
		fungi.clump(cap + Vector3.UP * 0.061, Vector3.ONE * 0.026, White, i)
	fungi.place(self)
	for i in 230:
		var offset := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * _rng.randf_range(0.28, 3.6)
		var root: Vector3 = _ground.call(position + offset)
		root.y += _rng.randf_range(0.045, 0.148)
		_litter.attach(self, Transform3D(Basis(Vector3.UP, i * 2.4), root - position), [Color("f1aa30"), Color("cd4826"), Color("ffd456")][i % 3], _rng)
	_litter.prepare(preload("../lightweight_objects/plant_meshes.gd").leaf(), field.player)
	_bunny()
	_home = _ground.call(position + Vector3(1.4, 0, 0.62)) - position
	reset_simulation()


func _bunny() -> void:
	add_child(rabbit)
	var body := Shapes.new()
	body.mantle([Vector4(-.226,.244,.069,.072),Vector4(-.128,.253,.164,.19),Vector4(.04,.233,.197,.216),Vector4(.185,.256,.211,.231),Vector4(.32,.238,.178,.186),Vector4(.389,.228,.057,.093)],Fur,White)
	body.oval(Vector3(0,.297,.408),Vector3(.084,.097,.093),White)
	body.oval(Vector3(0,.396,-.195),Vector3(.158,.164,.161),Fur,.1,14)
	body.oval(Vector3(0,.369,-.346),Vector3(.028,.017,.021),Color("884937"))
	for side: int in [-1,1]:
		body.oval(Vector3(.041*side,.341,-.319),Vector3(.052,.044,.046),White)
		body.oval(Vector3(.127*side,.422,-.28),Vector3(.028,.034,.032),Color("241912"))
		body.oval(Vector3(.142*side,.435,-.303),Vector3.ONE*.009,White,0,6)
		for j in 3:
			var root := Vector3(.058*side,.347,-.351)
			body.rod(root,root+Vector3(.148*side,(j-1)*.028,.011*j),.0023,White,.23,3)
		body.oval(Vector3(.102*side,.076,-.133),Vector3(.071,.068,.151),White)
		body.oval(Vector3(.148*side,.158,.166),Vector3(.105,.158,.17),Fur)
		var ear := Shapes.new()
		ear.oval(Vector3(side*.039,.155,0),Vector3(.061,.197,.035),Fur,.08)
		ear.oval(Vector3(side*.039,.161,-.014),Vector3(.04,.161,.024),Color("d58c77"),.08)
		_ears.append(ear.place(rabbit, Vector3(0.078 * side, 0.53, -0.17)))
	body.place(rabbit,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.COAT))


func reset_simulation() -> void:
	_rng.seed = 305
	_hop = 0.0
	_rest = 1.45
	_flight = false
	_litter.reset_simulation()
	rabbit.position = _home
	rabbit.rotation.y = PI


func advance(delta: float) -> void:
	_litter.advance(_field, delta)
	var air := _field.sample_at(rabbit.global_position + Vector3.UP * 0.35)
	var t := _field.elapsed
	for i in 2:
		_ears[i].rotation.x = clampf(0.19 + sin(2.9 * t + i) * 0.12 + air.length() * 0.26, -0.2, 1.5)
	if _hop > 0.0:
		_hop = maxf(0.0, _hop - delta * (1.9 if _flight else 1.54))
		rabbit.position = _from.lerp(_target, 1.0 - _hop) + Vector3.UP * sin(_hop * PI) * (0.48 if _flight else 0.25)
		return
	_rest -= delta
	var gust := _field.disturbance(rabbit.global_position + Vector3.UP*.35)
	_flight = gust.length() > 2.1
	if _rest > 0.0 and not _flight:
		return
	var offset := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf_range(-PI, PI))
	if _flight:
		offset = gust.slide(Vector3.UP).normalized() * 2.1
	var goal := rabbit.position + offset
	goal.x = clampf(goal.x, -2.7, 2.7)
	goal.z = clampf(goal.z, 0.0, 3.2)
	_from = rabbit.position
	_target = _ground.call(position + goal) - position
	_rest = _rng.randf_range(1.8, 5.0)
	if _from.distance_to(_target) > 0.16:
		rabbit.rotation.y = atan2(_from.x - _target.x, _from.z - _target.z)
		_hop = 1.0
