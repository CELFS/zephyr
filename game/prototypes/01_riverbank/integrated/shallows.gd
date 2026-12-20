extends Node3D

const Art := preload("pool_shapes.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const River := preload("../water/riverbank_water.gd")
const Visit := preload("boat_visit.gd")
const Valley := preload("../flight/valley.gd")
const Plants := preload("../lightweight_objects/riverbank_plants.gd")
const Interaction := preload("res://systems/interaction/interaction_system.gd")
const REACHES := [-2.1,-4.7,1.9,10.,-13.,21.,34.,50.,72.,-35.,-56.,-83.,-42.,-62.,-79.,43.,61.,83.]
const Year := preload("res://systems/wind/almanac.gd")
const GROUP := 10
const ADULTS := 7
# Main-channel schools can travel past the forks. Side-channel schools stay in cover.
const RUNS := {4:54.,7:79.,8:101.,10:112.,11:164.}
const GARDEN := 64
var drift_target: Callable
signal followed
signal water_garden
signal frogs_returned

class School:
	var center: Vector3
	var lure := Vector3.INF
	var velocity := Vector3.FORWARD
	var panic := 0.
	var wait := 0.
	var fork := Vector4.ZERO
	var visitor := false
	var run := .0
	var spawn := .0
	var brood := 0
	var size := .0
	var alarm := .0

class Frog:
	var body := MeshInstance3D.new()
	var home: Vector3
	var destination: Vector3
	var start: Vector3
	var leap := 1.
	var rest := 0.

@onready var river: River = $"../WaterSystem"
@onready var valley: Valley = $"../Riverbank"
@onready var plants: Plants = $"../Plants"
@onready var visit: Visit = $"../BoatVisit"
@onready var control: Interaction = $"../InteractionSystem"
var _schools: Array[School] = []
var _fish: Array[MultiMesh] = []
var _drawn := PackedInt32Array([0,0,0])
var _frogs: Array[Frog] = []
var _scales := ShaderMaterial.new()
var _ripples := PackedVector4Array()
var _trail: Dictionary[Parts.Part,float] = {}
var _paint: Dictionary[Parts.Part,bool] = {}
var _garden: Array[MeshInstance3D] = []
var _ages := PackedFloat32Array()
var _pads := Art.rosette(false)
var _flowers := Art.rosette(true)
var _next := 0
var _found := false
var _returned := false


func _ready() -> void:
	_scales.shader = preload("fish.gdshader")
	for kind in 3:
		var school := MultiMeshInstance3D.new()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = Art.fish(kind,_scales)
		batch.instance_count = GROUP * ceili(REACHES.size()/3.)
		school.multimesh = batch
		school.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(school)
		_fish.append(batch)
	for i in REACHES.size():
		var shoal := School.new()
		if i >= 12:
			shoal.fork = Valley.FORKS[0 if i < 15 else 1]
		_schools.append(shoal)
	var frog_mesh := Art.frog()
	for i in 10:
		var frog := Frog.new()
		frog.body.mesh = frog_mesh
		var z: float = [-3.8,3.6,12.,-15.,-42.,-62.,-79.,43.,61.,83.][i]
		var lane := _channel(_schools[REACHES.find(z)] if i>=4 else _schools[0],z)
		frog.home = Vector3(lane.x+lane.y*(.73 if i%2 else -.71),valley.waterline(z)+.042,z)
		var pad := MeshInstance3D.new()
		pad.mesh = _pads
		pad.position = frog.home
		add_child(pad)
		add_child(frog.body)
		_frogs.append(frog)
	control.scattered.connect(_mark)
	for batch: Parts in [plants.leaves,plants.seeds,plants.petals,$"../Plants/Litter"]:
		batch.settled.connect(_settle.bind(batch))
	reset_simulation()


func reset_simulation() -> void:
	_trail.clear()
	_ripples.clear()
	river.set_shoals(_ripples)
	_next = 0
	_found = false
	_returned = false
	for pad in _garden:
		pad.queue_free()
	_garden.clear()
	_ages.clear()
	for frog in _frogs:
		frog.body.position = frog.home
		frog.body.rotation = Vector3.ZERO
		frog.body.scale = Vector3.ONE
		frog.destination = frog.home
		frog.start = frog.home
		frog.rest = 0.
		frog.leap = 1.
	for i in _schools.size():
		var school := _schools[i]
		school.run = .0
		school.lure = Vector3.INF
		school.spawn = .0
		school.brood = 0
		school.alarm = .0
		school.size = .0
		school.center = _route(i,0.)
		school.velocity = Vector3.FORWARD
		school.panic = 0.
		school.wait = 0.
		school.visitor = false


func can_paint() -> bool:
	if not control.active or control.active.center.y>valley.waterline(control.active.center.z)+5. or valley.water_distance(control.active.center)>0.:
		return false
	for batch: Parts in [plants.leaves,plants.seeds,plants.petals,$"../Plants/Litter"]:
		for part in batch.parts:
			if part.current == control.active:
				return true
	return false


func _mark(part: Parts.Part) -> void:
	if not _paint.has(part):
		_paint[part] = false
		for batch: Parts in [plants.leaves,plants.seeds,plants.petals,$"../Plants/Litter"]:
			if batch.parts.has(part):
				_paint[part] = true
				break
	if _paint[part]:
		_trail[part] = river.field.elapsed + 18.


func _settle(part: Parts.Part, support: CollisionObject3D, batch: Parts) -> void:
	var painted := _trail.erase(part)
	var point := part.pose.origin
	if support != valley.get_node("Water") or absf(river.across_at(point)) > .94:
		return
	_ring(point,.54)
	if not painted:
		return
	root_pad(point,batch==plants.petals or batch==plants.seeds,part.phase,true)


func root_pad(point: Vector3, bloom: bool, angle: float, brushed := false) -> void:
	if not brushed and _garden.size()>=GARDEN:
		return
	for pad in _garden:
		if pad.position.distance_squared_to(point)<.116:
			return
	var lily: MeshInstance3D
	if _garden.size() < GARDEN:
		lily = MeshInstance3D.new()
		add_child(lily)
		_garden.append(lily)
		_ages.append(0.)
	else:
		lily = _garden[_next]
	lily.mesh = _flowers if bloom else _pads
	lily.position = Vector3(point.x,valley.waterline(point.z)+.035,point.z)
	lily.rotation.y = angle
	lily.scale = Vector3.ONE*.01
	_ages[_next] = 0.
	_next = (_next+1)%GARDEN
	if brushed and _garden.size() == 3:
		water_garden.emit()


func _ring(point: Vector3, radius: float) -> void:
	if _ripples.size() == 12:
		_ripples.remove_at(0)
	_ripples.append(Vector4(point.x,point.z,1.,radius))


func _channel(school: School,z: float) -> Vector2:
	return valley.channel(z,school.fork) if school.fork != Vector4.ZERO else Vector2(valley.stream_x(z),Valley.STREAM_HALF_WIDTH)


func stocks() -> Array:
	var rows: Array = []
	for shoal in _schools:
		rows.append([shoal.run,shoal.spawn,shoal.brood,shoal.size,shoal.alarm])
	return rows


func restore_stocks(rows: Array) -> void:
	for i in mini(rows.size(),_schools.size()):
		var s := _schools[i]
		s.run = rows[i][0]
		s.spawn = rows[i][1]
		s.brood = rows[i][2]
		s.size = rows[i][3]
		s.alarm = rows[i][4]
		s.center = _route(i,river.field.elapsed)


func season_turn(hour: float) -> void:
	var h := fposmod(hour,Year.YEAR)
	var run := smoothstep(17.,46.,h)-smoothstep(90.,140.,h)
	for i in _schools.size():
		var s := _schools[i]
		s.run = run*float(RUNS.get(i,.0))
		var p := _route(i,river.field.elapsed)
		if p.distance_squared_to(s.center)>100. or s.center.distance_squared_to(river.field.player.position)>2304.:
			s.center = p
		if h<19. or h>153.:
			s.spawn = .0
			s.brood = 0
			s.size = .0
		elif h<51.:
			var cover := .16 if s.fork!=Vector4.ZERO else .0
			for pad in _garden:
				if pad.position.distance_squared_to(p)<64.: cover += .08
			s.spawn = minf(3.,s.spawn+(.134+minf(.33,cover))*(1.-s.alarm))
		elif h<63.:
			s.brood = clampi(roundi(s.spawn),0,GROUP-ADULTS)
		s.size = smoothstep(52.,146.,h)
		s.alarm *= .45


func _route(i: int,t: float) -> Vector3:
	var z: float = REACHES[i]-_schools[i].run+sin(t*.31+i*.81)*2.36
	var lane := _channel(_schools[i],z)
	return Vector3(lane.x+lane.y*.34*sin(t*.45+i*3.7),valley.waterline(z)-.145,z)


func _physics_process(delta: float) -> void:
	var t := river.field.elapsed
	_scales.set_shader_parameter("elapsed",t)
	_scales.set_shader_parameter("sunlight",river.field.climate.sun*(1.-river.field.climate.cover))
	for part: Parts.Part in _trail.keys():
		if _trail[part]<t or part.current != null or part.state!=Parts.State.AIRBORNE:
			_trail.erase(part)
		elif part.pose.origin.y<valley.waterline(part.pose.origin.z)+5. and valley.water_distance(part.pose.origin)<-.08:
			# A low brush stroke presses the lightest seeds through the breeze.
			part.velocity.y = minf(part.velocity.y,-2.1)
	for i in _garden.size():
		_ages[i] += delta
		var pad := _garden[i]
		pad.scale = Vector3.ONE*(.01+smoothstep(0.,1.55,_ages[i]))
		pad.position.y = valley.waterline(pad.position.z)+.037+.008*sin(t*2.4+i)
	for i in range(_ripples.size()-1,-1,-1):
		_ripples[i].z -= delta*.82
		if _ripples[i].z<=0.:
			_ripples.remove_at(i)
	var eye := river.field.player.global_position
	# Keep the complete spawning population, but submit only nearby shoals and live fry.
	_drawn.fill(0)
	for i in _schools.size():
		if _schools[i].center.distance_squared_to(eye)<2304.:
			_swim(i,t,delta)
			_draw(i,t)
	for kind in _fish.size():
		if _fish[kind].visible_instance_count!=_drawn[kind]:
			_fish[kind].visible_instance_count = _drawn[kind]
	for frog in _frogs:
		frog.body.visible = river.field.climate.season.w<.56 and frog.home.distance_squared_to(eye)<784.
		if frog.body.visible:
			_jump(frog,t,delta)
	river.set_shoals(_ripples)


func _swim(i: int,t: float,delta: float) -> void:
	var school := _schools[i]
	var p := school.center
	var target := _route(i,t)
	var boat := p-river.boat.global_position
	var paper := p-visit.paper_position()
	if paper.length_squared()<boat.length_squared():
		boat = paper
	var wind := river.field.disturbance(p)
	school.wait -= delta
	school.panic = maxf(0.,school.panic-delta)
	if school.wait<=0. and (wind.length_squared()>1. or boat.length_squared()<1.18):
		school.alarm = minf(1.,school.alarm+.42)
		school.panic = .77
		school.wait = 2.4
		school.velocity = (wind+boat.normalized()*2.).slide(Vector3.UP).normalized()*3.1
		_ring(p,1.23)
	if school.panic<=0.:
		var home := target
		var best := 19.
		school.visitor = false
		for pad in _garden:
			var d := p.distance_squared_to(pad.position)
			if d<best and home.distance_squared_to(pad.position)<64.:
				best = d
				school.visitor = true
				target = pad.position
		for part in river.floating_parts():
			var d := p.distance_squared_to(part.pose.origin)
			if d<best and part.state == Parts.State.RESTING and absf(part.pose.origin.z-home.z)<7.:
				target = part.pose.origin
				best = d
				school.visitor = true
		if drift_target.is_valid():
			var petal: Vector3 = drift_target.call(p,home,best)
			if petal.is_finite():
				school.visitor = true
				target = petal
				best = p.distance_squared_to(petal)
		if school.lure.is_finite() and p.distance_squared_to(school.lure)<30.25:
			target = school.lure
			best = p.distance_squared_to(target)
			school.visitor = true
		if school.visitor:
			target += Vector3(cos(t*1.12+i)*.64,0,sin(t*1.12+i)*.64)
			if best<1.3 and school.wait<=0.:
				_ring(p,.47)
				school.wait = 2.
				if not _found and p.distance_to(river.field.player.position)<8.:
					_found = true
					followed.emit()
		var desired := (target-p).slide(Vector3.UP).limit_length(1.18)
		school.velocity = school.velocity.lerp(desired,1.-exp(-delta*2.65))
	p += school.velocity*delta
	var lane := _channel(school,p.z)
	p.x = clampf(p.x,lane.x-lane.y*.57,lane.x+lane.y*.57)
	p.y = valley.waterline(p.z)-.146-.16*school.panic
	school.center = p


func _draw(i: int,t: float) -> void:
	var school := _schools[i]
	var yaw := atan2(-school.velocity.x,-school.velocity.z)
	var kind := i%3
	for k in ADULTS+school.brood:
		var phase := i*3.1+k*2.4
		var z := school.center.z+.27*((k%ADULTS)-3)+.096*sin(t*2.+phase)
		var lane := _channel(school,z)
		var x := school.center.x+.57*cos(phase)+.15*sin(t*1.45+phase)
		x = clampf(x,lane.x-lane.y+.32,lane.x+lane.y-.32)
		var center := Vector3(x,school.center.y+valley.waterline(z)-valley.waterline(school.center.z)+.03*cos(t*1.47+phase),z)
		var size := (.82 if kind==0 else .69 if kind==1 else .46)*(.89+.23*sin(phase))
		if k>=ADULTS:
			size *= .28+.64*school.size
			center.x += .19*cos(phase)
		var frame := Basis(Vector3.UP,yaw+.24*sin(phase+t*1.9)).scaled(Vector3.ONE*size)
		_fish[kind].set_instance_transform(_drawn[kind],Transform3D(frame,center))
		_drawn[kind] += 1


func _jump(frog: Frog,t: float,delta: float) -> void:
	if frog.leap<1.:
		frog.leap = minf(1.,frog.leap+delta*2.1)
		frog.body.position = frog.start.lerp(frog.destination,frog.leap)+Vector3.UP*sin(frog.leap*PI)*.34
		if frog.leap>=1.:
			_ring(frog.destination,.65)
			if frog.destination.y>valley.waterline(frog.destination.z) and frog.destination!=frog.home and not _returned:
				_returned = true
				frogs_returned.emit()
		return
	frog.body.scale.y = 1.+.048*sin(t*3.)
	frog.rest -= delta
	if frog.rest>0.:
		return
	var origin := frog.body.position
	var aim := frog.home
	if origin.y>=valley.waterline(origin.z) and river.field.disturbance(origin).length_squared()>1.:
		aim = origin-river.current_at(origin).normalized()*.67
		aim.y = valley.waterline(aim.z)-.15
		frog.rest = 2.7
	elif origin.y>=valley.waterline(origin.z):
		for pad in _garden:
			if pad.position.distance_to(origin)<1.85 and pad.position.distance_to(origin)>.37 and pad.position.distance_to(frog.home)<2.6:
				aim = pad.position
				break
		frog.rest = 4.6
	if origin.distance_to(aim)<.18:
		return
	frog.start = origin
	frog.destination = aim
	frog.leap = 0.
	frog.body.rotation.y = atan2(origin.x-aim.x,origin.z-aim.z)
