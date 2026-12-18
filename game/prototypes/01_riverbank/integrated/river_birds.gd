extends Node3D

const Surfaces := preload("surfaces.gd")
const Shapes := preload("shapes.gd")
const Habitat := preload("habitat.gd")
const Water := preload("../water/riverbank_water.gd")
const Valley := preload("../flight/valley.gd")
const Ivory := Color("fff8de")
const Indigo := Color("26374c")
const Gold := Color("de8c29")
const Silver := Color("b1c6cd")
const FISHING := -2.45

signal fled(point: Vector3)
signal reached_marsh
signal flew_home
var _accompanied := false
@onready var habitat: Habitat = $"../Habitat"
@onready var river: Water = $"../WaterSystem"
@onready var valley: Valley = river.valley

class Finch:
	var bird := Node3D.new()
	var wings: Array[MeshInstance3D] = []
	var source := Vector3.ZERO
	var dest := Vector3.ZERO
	var phase := 0.0
	var rest := 0.0
	var beside := 0.
	var perch := 0
	var feeding_stop := false

var heron := Node3D.new()
var _neck: MeshInstance3D
var _legs: MeshInstance3D
var _wings: Array[MeshInstance3D] = []
var _ducks: Array[Node3D] = []
signal landed(index: int,point: Vector3,feeding_stop: bool)
var forage: Callable
var _finches: Array[Finch] = []
var saplings: Array[Marker3D] = []
var _calls := 0
var feeding := PackedVector3Array()
var _pool := 0
var wing_wake := Vector3.ZERO
var _airborne := false
var _flight := 0.0
var _wait := 0.0
var _alarm := PackedFloat32Array()
var _wakes := PackedVector4Array()


func _ready() -> void:
	_egret()
	_flock()
	_waterfowl()
	reset_simulation()


func _egret() -> void:
	add_child(heron)
	var body := Shapes.new()
	body.mantle([Vector4(-.391,.693,.016,.023),Vector4(-.29,.671,.134,.178),Vector4(-.147,.651,.175,.208),Vector4(.072,.651,.166,.177),Vector4(.269,.674,.119,.102),Vector4(.49,.693,.012,.02)],Silver,Ivory)
	body.rod(Vector3(0, 0.72, 0.18), Vector3(0, 0.63, 0.57), 0.129, Silver, 0.08)
	for side: int in [-1, 1]:
		body.oval(Vector3(side * 0.109, 0.703, 0.092), Vector3(0.087, 0.135, 0.341), Color("cedce0"), 0.16)
		body.flight_feathers(Vector3(side*.181,.626,-.067),.593,side,Color("6c7f99"),Ivory)
		var wing := Shapes.new()
		wing.quad(Vector3(0,0,-0.15), Vector3(side * 0.67,0.12,-0.26), Vector3(side * 0.81,0.09,0.073), Vector3(0,0,0.26), Ivory)
		for i in 13:
			var u := i / 12.0
			var base := Vector3(side * (0.12 + 0.56 * u), u * 0.114, 0.11 - u * 0.3)
			var end := base + Vector3(side * (0.09 + 0.49 * u), -0.082, 0.27 - u * 0.098)
			var span := Vector3(side * 0.064, 0, -0.054)
			wing.quad(base - span, base + span, end + span * 0.72, end - span * 0.4, Ivory if i < 8 else Indigo)
		_wings.append(wing.place(heron, Vector3(side * 0.077, 0.73, 0)))
	body.place(heron,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.COAT))
	var neck := Shapes.new()
	var curve := [Vector3.ZERO, Vector3(0,0.16,-0.11), Vector3(0,0.34,0.017), Vector3(0,0.53,-0.032), Vector3(0,0.59,-0.13)]
	for i in curve.size() - 1:
		neck.rod(curve[i], curve[i + 1], 0.083 - i * 0.01, Ivory, 0.92, 9)
		neck.oval(curve[i + 1], Vector3.ONE * (0.072 - i * 0.009), Ivory, 0.0, 7)
	neck.oval(Vector3(0,0.598,-0.164), Vector3(0.084,0.085,0.147), Ivory)
	neck.rod(Vector3(0,0.591,-0.249), Vector3(0,0.562,-0.56), 0.043, Gold, 0.028)
	neck.rod(Vector3(0,0.657,-0.15), Vector3(0,0.622,0.132), 0.046, Indigo, 0.02)
	for side: int in [-1, 1]:
		neck.oval(Vector3(side*.074,.615,-.199),Vector3.ONE*.026,Gold)
		neck.oval(Vector3(side*0.075,0.615,-0.199), Vector3.ONE * 0.018, Indigo, 0.0, 6)
	_neck = neck.place(heron, Vector3(0,0.703,-0.231))
	var legs := Shapes.new()
	for side: int in [-1, 1]:
		var knee := Vector3(0.059 * side,-0.29,0.079)
		legs.rod(Vector3(0.059 * side,0,0), knee, 0.019, Indigo)
		legs.rod(knee, Vector3(side*0.06,-0.72,side*0.061), 0.014, Gold)
	_legs = legs.place(heron, Vector3(0,0.605,0.063))


func _flock() -> void:
	for i in 12:
		var f := Finch.new()
		add_child(f.bird)
		var body := Shapes.new()
		body.oval(Vector3(0,0.089,0), Vector3(0.077,0.08,0.127), Color("d27032") if i % 2 else Color("48a5ae"), -0.1)
		body.oval(Vector3(0,0.164,-0.079), Vector3.ONE * 0.073, Indigo)
		body.rod(Vector3(0,0.158,-0.126), Vector3(0,0.139,-0.221), 0.026, Gold, 0.05)
		body.rod(Vector3(0,0.088,0.05), Vector3(0,0.147,0.262), 0.049, Indigo, 0.19)
		for side: int in [-1,1]:
			var eye := Vector3(.061*side,.174,-.113)
			body.oval(eye,Vector3.ONE*.015,Color("c9a85e"),0,7)
			body.oval(eye+Vector3(side*.005,.001,-.003),Vector3.ONE*.012,Color("161621"),0,7)
			body.oval(eye+Vector3(side*.013,.007,-.008),Vector3.ONE*.004,Ivory,0,5)
			body.oval(Vector3(.051*side,.143,-.106),Vector3(.017,.023,.029),Color("f6db9b"),0,7)
			body.flight_feathers(Vector3(side*.061,.066,-.022),.192,side,Indigo,Color("446584"))
			var foot := Vector3(.031*side,.009,-.036)
			body.rod(foot,foot+Vector3.UP*.048,.007,Gold)
			body.rod(foot,foot+Vector3.FORWARD*.033,.006,Gold,.42)
			for toe in 3:
				body.rod(foot,foot+Vector3(side*.023*(toe-1),-.005,-.024),.003,Gold,.17,4)
			var wing := Shapes.new()
			for k in 7:
				var base := Vector3(side*.093,.032,-.04+k*.024)
				var end := Vector3(side*(.34-.013*k),-.017,.034+.034*k)
				wing.quad(base,base+Vector3.BACK*.04,end+Vector3.BACK*.026,end,Indigo.lightened(.028*k))
			wing.quad(Vector3(0,0,-0.053),Vector3(side*0.18,0.055,-0.036),Vector3(side*0.319,0,0.073),Vector3(0,0,0.125), Indigo)
			wing.triangle(Vector3(0,0.012,0),Vector3(side*0.175,0.064,0),Vector3(0,0.012,0.043), Ivory)
			f.wings.append(wing.place(f.bird, Vector3(0,0.108,0)))
		body.place(f.bird,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.COAT))
		_finches.append(f)


func _waterfowl() -> void:
	for i in 9:
		var duck := Node3D.new()
		add_child(duck)
		var plumage := Shapes.new()
		var drake := i % 3 == 0
		var tint := Color("2d725e") if drake else Color("935636")
		plumage.mantle([Vector4(-.305,.11,.036,.042),Vector4(-.204,.09,.13,.139),Vector4(-.037,.081,.181,.148),Vector4(.143,.086,.156,.107),Vector4(.268,.12,.103,.064),Vector4(.399,.207,.029,.009)],Color("d5c4a0") if drake else Color("b88452"),Ivory)
		plumage.oval(Vector3(0,0.177,-0.149), Vector3(0.137,0.163,0.135), Color("88482e"))
		plumage.rod(Vector3(0,0.257,-0.178),Vector3(0,0.305,-0.182),0.09,Ivory)
		plumage.oval(Vector3(0,0.342,-0.202), Vector3(0.113,0.116,0.132), tint)
		plumage.oval(Vector3(0,0.321,-0.35), Vector3(0.069,0.028,0.106), Gold)
		for side: int in [-1,1]:
			plumage.oval(Vector3(side*0.107,0.132,0.046), Vector3(0.079,0.083,0.263), Color("524546"))
			plumage.flight_feathers(Vector3(side*.174,.068,-.064),.387,side,Color("35466b"),Color("97806e"))
			plumage.rod(Vector3(side*.084,.389,-.23),Vector3(side*.068,.369,-.097),.014,Color("358670") if drake else Color("d9b17e"),.42)
			plumage.oval(Vector3(side*0.099,0.363,-0.243), Vector3.ONE * 0.015, Indigo, 0.0, 6)
		plumage.place(duck,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.COAT))
		duck.scale *= 1.0 if drake else 0.77
		_ducks.append(duck)
	_alarm.resize(_ducks.size())
	_wakes.resize(_ducks.size())


func _spot(index: int) -> Vector3:
	if index == 0:
		return Vector3(valley.stream_x(FISHING) + 3.25, 0, FISHING)
	var arm := valley.channel(64.0, Valley.FORKS[1])
	return Vector3(arm.x + arm.y * 0.67,valley.waterline(64.),64)


func reset_simulation() -> void:
	_calls = 0
	_pool = 0
	_accompanied = false
	_airborne = false
	wing_wake = Vector3.ZERO
	_flight = 0.0
	_wait = 0.0
	heron.position = _spot(0)
	heron.rotation.y = 1.15
	for i in _finches.size():
		var f := _finches[i]
		f.phase = 0.0
		f.beside = 0.
		f.rest = 1.4 + i * 0.81
		f.perch = i
		f.feeding_stop = false
		f.bird.position = habitat.perches[i].global_position
		f.bird.rotation = Vector3(0,i*2.4,0)
	_alarm.fill(0.0)
	for i in _ducks.size():
		_ducks[i].position = _swim_to(i, 0.0)
		_ducks[i].rotation.y = PI


func _physics_process(delta: float) -> void:
	var t := river.field.elapsed
	_fish(t, delta)
	for i in _finches.size():
		_hop(_finches[i], i, t, delta)
	for i in _ducks.size():
		_swim(i, t, delta)
	river.set_waterfowl(_wakes)


func _fish(t: float, delta: float) -> void:
	_wait += delta
	wing_wake = Vector3.ZERO
	var wind := river.field.disturbance(heron.position + Vector3.UP * 0.68)
	if not _airborne and _wait > 1.4 and (wind.length() > 2.15 or _wait > (56.0 if _pool else 41.0)):
		_airborne = true
		_flight = 0.0
		if _pool == 0:
			fled.emit(heron.position)
	var fold := 0.0
	if _airborne:
		_flight = minf(1.0, _flight + delta / 15.0)
		var u := _flight if _pool == 0 else 1.0 - _flight
		var target := _spot(0).lerp(_spot(1), u)
		target.x += sin(PI*u) * (11.0 + 3.0 * sin(TAU*u))
		target.y += 11.4 * sin(PI*u) + 0.42 * sin(u*TAU*4.0)
		var motion := target - heron.position
		if motion.length_squared() > 0.000001:
			heron.rotation.y = atan2(-motion.x,-motion.z)
		wing_wake = (motion/maxf(.001,delta)).limit_length(8.)
		heron.position = target
		fold = smoothstep(0,0.06,minf(u,1.0-u))
		if _flight >= 1.0:
			_airborne = false
			_pool = 1 - _pool
			_wait = 0.0
			if _pool == 1:
				reached_marsh.emit()
	else:
		heron.rotation.y = lerp_angle(heron.rotation.y, 1.22 + 0.48 * sin(t * 0.42), delta * 1.8)
	var strike := pow(maxf(0.0, sin(t * 0.81 - 1.1)), 19.0)
	_neck.rotation.x = lerpf(-strike * 1.68 - 0.124 * sin(t * 1.35), -0.87, fold)
	_legs.rotation.x = -fold * 1.42
	for i in 2:
		_wings[i].visible = _airborne
		_wings[i].scale.x = maxf(0.025, fold)
		_wings[i].rotation.z = (1 if i else -1) * (0.17 + 0.82 * sin(t * 6.8) * smoothstep(-0.8,0.25,cos(t * 1.72)))


func _branch(index: int) -> Vector3:
	if index>=habitat.perches.size():
		return saplings[index-habitat.perches.size()].global_position
	return habitat.perches[index].global_position


func _hop(f: Finch, i: int, t: float, delta: float) -> void:
	f.rest -= delta
	if f.phase <= 0.0:
		f.bird.position = f.dest if f.feeding_stop else _branch(f.perch)
		var startled := river.field.disturbance(f.bird.position).length_squared() > 3.24
		if startled or (f.rest <= 0.0 and habitat.land.dusk < 0.7):
			f.beside = 0.
			f.source = f.bird.position
			f.perch = (f.perch + 5) % habitat.perches.size()
			if not startled and not saplings.is_empty():
				var target := _calls%saplings.size()
				_calls += 1
				var gap := saplings[target].global_position.distance_to(f.source)
				if gap>1. and gap<37. and (i%2==0 or _calls%3==0):
					f.perch = habitat.perches.size()+target
			f.dest = _branch(f.perch)
			var search := not startled and not f.feeding_stop and forage.is_valid()
			f.feeding_stop = false
			if search:
				var tip: Vector3 = forage.call(i,f.source)
				if tip.is_finite():
					f.dest = tip
					f.feeding_stop = true
			f.phase = 1.0
		else:
			f.bird.rotation.x = 0.21 * sin(i + 4.8 * t)
	if f.phase > 0.0:
		f.phase = maxf(0.0, f.phase - delta / (1.25 + f.dest.distance_to(f.source) * 0.094))
		if f.phase<=.0: landed.emit(i,f.dest,f.feeding_stop)
		var u := 1.0 - f.phase
		var player := river.field.player
		var along := f.source.direction_to(f.dest)
		var gap := player.position.distance_to(f.bird.position)
		if gap<4.6 and player.velocity.dot(along)>1.15:
			f.beside += delta
		elif gap>7.:
			f.beside = maxf(.0,f.beside-delta)
		if f.phase<=0. and f.beside>.68 and not _accompanied and gap<5.5:
			_accompanied = true
			flew_home.emit()
		f.bird.position = f.source.lerp(f.dest,u) + Vector3.UP * sin(PI*u) * (1.6 + i * 0.091)
		f.bird.rotation.y = atan2(f.source.x-f.dest.x,f.source.z-f.dest.z)
		f.bird.rotation.z = sin(u*TAU)*.19
		f.bird.rotation.x = .32*cos(u*PI)*sin(PI*u)
		f.rest = 4.8 + 3.0 * sin(i*2.33 + t)
	for j in 2:
		f.wings[j].visible = f.phase > 0.0
		f.wings[j].rotation.z = sin(t * 34 + i) * (1 if j else -1)*(.23 if f.beside>.44 and f.phase>.21 else 1.)


func _swim_to(i: int, t: float) -> Vector3:
	var home: float = [1.35, 14.0, -59.0][floori(i / 3.0)]
	if i<6 and not feeding.is_empty():
		var closest := 14.
		for bed in feeding:
			var gap := absf(bed.z-home)
			if gap<closest and absf(valley.stream_x(bed.z)-bed.x)<Valley.STREAM_HALF_WIDTH:
				closest = gap
				home = bed.z
	var z := home + 3.9 * sin(t * 0.157 + floori(i / 3.0)) + i % 3 * 0.91
	var x := valley.stream_x(z)
	if i >= 6:
		x = valley.channel(z, Valley.FORKS[0]).x
	return Vector3(x + sin(t * 0.34 + i * 1.83) * 1.23,valley.waterline(z),z)


func _swim(i: int, t: float, delta: float) -> void:
	var duck := _ducks[i]
	var point := duck.position
	var push := river.field.disturbance(point)
	var offset := point - river.boat.position
	if offset.length_squared() < 2.56:
		push += offset.normalized() * (1.6 - offset.length())
	_alarm[i] = maxf(_alarm[i] - delta, clampf(push.length() * 0.68, 0.0, 1.0))
	var motion := (_swim_to(i,t) - point).limit_length(0.81) + push.limit_length(1.9)
	motion.z += _alarm[i] * 1.39
	var next := point + motion * delta
	var route := river.nearest_channel(next)
	next.x = clampf(next.x,route.x - route.y + 0.48,route.x + route.y - 0.48)
	next.y = river.height_at(next)
	duck.position = next
	duck.rotation.y = lerp_angle(duck.rotation.y,atan2(-motion.x,-motion.z),delta * 3.6)
	duck.rotation.x = 0.74 * pow(maxf(0, sin(i+t*0.81)),12) - 0.04 * sin(3*t+i)
	_wakes[i] = Vector4(next.x,next.z,atan2(motion.x,motion.z),minf(motion.length(),1.0))
