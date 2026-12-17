extends Node3D

const Shapes := preload("shapes.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Village := preload("village.gd")
const Valley := preload("../flight/valley.gd")
const COUNT := 9
const MOTH_COUNT := 14
const BED := Vector3(2.09,.51,2.39)
const GOLD := Color("f0bc51")
const IVORY := Color("fff2cf")

signal sown
signal boarded
signal planted
signal visited

@onready var village: Village = $"../Village"
@onready var seeds: Parts = $"../Plants/Seeds"
var _cargo: Dictionary[Parts.Part,Vector3] = {}
var _box: StaticBody3D
var _roots: Array[MeshInstance3D] = []
var _ages := PackedFloat32Array()
var _count := 0
var _moths: Array[Node3D] = []
var _last := 0.
var _noticed := false
var _passenger := false
var _flight := -1.
var _moving: MeshInstance3D
var _start: Vector3
var _target: Vector3


func _ready() -> void:
	var planter := Shapes.new()
	planter.box(BED-Vector3.UP*.144,Vector3(.59,.279,1.43),Color("844d2c"))
	planter.box(BED,Vector3(.51,.019,1.33),Color("483b28"))
	for side: int in [-1,1]:
		planter.box(BED+Vector3(side*.254,-.35,0),Vector3(.061,.364,1.26),Color("533729"))
		for j in 2:
			planter.box(BED+Vector3(side*.297,-.058-j*.151,0),Vector3(.025,.035,1.446),Color("c28a52"))
	var trough := planter.place(village.station)
	trough.create_trimesh_collision()
	_box = trough.get_child(0) as StaticBody3D
	for j in COUNT:
		var plant := Shapes.new()
		var head := Vector3(.074*sin(j*4.7),.36+.14*cos(j*3.91),.044*cos(j))
		plant.rod(Vector3.ZERO,head,.011,Color("43642a"),.54)
		for k in 5:
			var root := head*(.1+.143*k)
			var axis := Vector3.RIGHT.rotated(Vector3.UP,k*2.38+j)
			var width := axis.cross(Vector3.UP)*.039
			var mid := root+axis*.084+Vector3.UP*.056
			plant.quad(root,mid+width,root+axis*.166+Vector3.UP*.074,mid-width,Color("678e35"))
		for k in 12:
			var axis := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/12.)
			var width := axis.cross(Vector3.UP)*.021
			var mid := head+axis*.066
			plant.quad(head,mid-width,head+axis*.103+Vector3.UP*.026,mid+width,IVORY if j%3 else GOLD)
		plant.oval(head+Vector3.UP*.014,Vector3(.038,.026,.038),Color("d38624"))
		var spot := BED+Vector3((j%2-.5)*.221,0,(j-4)*.142)
		_roots.append(plant.place(village.station,spot))
	_ages.resize(COUNT)
	_moving = MeshInstance3D.new()
	_moving.mesh = preload("../lightweight_objects/plant_meshes.gd").seed()
	add_child(_moving)
	seeds.settled.connect(_catch)
	_moth_swarm()
	reset_simulation()


func _moth_swarm() -> void:
	var body := Shapes.new()
	body.oval(Vector3.ZERO,Vector3(.013,.015,.042),Color("b39369"),0,6)
	var thorax := body.finish()
	var wing := Shapes.new()
	wing.quad(Vector3.ZERO,Vector3(.076,.017,-.068),Vector3(.091,.02,.011),Vector3(.0,0,.029),IVORY)
	wing.triangle(Vector3.ZERO,Vector3(.071,.008,.052),Vector3(.079,.01,.012),GOLD)
	wing.oval(Vector3(.054,.018,-.016),Vector3(.01,.003,.009),Color("82623c"),0,5)
	var silk := wing.finish()
	for i in MOTH_COUNT:
		var moth := MeshInstance3D.new()
		moth.mesh = thorax
		for side: int in [-1,1]:
			var fin := MeshInstance3D.new()
			fin.mesh = silk
			fin.scale.x = side
			moth.add_child(fin)
		add_child(moth)
		_moths.append(moth)


func reset_simulation() -> void:
	_passenger = false
	_noticed = false
	_cargo.clear()
	_count = 0
	_last = 0.
	_flight = -1.
	_moving.hide()
	_ages.fill(0.)
	for plant in _roots:
		plant.hide()
	for moth in _moths:
		moth.hide()


func root_drift() -> void:
	if _count>=COUNT or _flight>=0.:
		return
	_roots[_count].show()
	_ages[_count] = 4.
	_count += 1


func _catch(part: Parts.Part,support: CollisionObject3D) -> void:
	if support==_box and _count<COUNT and _flight<0.:
		_start = part.pose.origin
		_target = _roots[_count].global_position
		_flight = 0.
		_moving.position = _start
		_moving.show()
		part.regrow()
		return
	if support!=village.post.river.boat:
		return
	_cargo[part] = part.pose.origin
	if not _passenger:
		_passenger = true
		boarded.emit()


func _physics_process(delta: float) -> void:
	_last = maxf(0.,_last-delta)
	for piece: Parts.Part in _cargo.keys():
		if piece.state!=Parts.State.RESTING or _count>=COUNT:
			_cargo.erase(piece)
			continue
		# Keep the passenger on deck for the journey. A gust can still lift it.
		piece.age = 0.
		if _last>0. or _flight>=0.:
			continue
		var p := piece.pose.origin
		if absf(p.z-Valley.Country.QUAY_Z)>3.3 or _cargo[piece].distance_to(p)<1.4:
			continue
		_start = p
		_target = _roots[_count].global_position
		_flight = 0.
		_moving.position = p
		_moving.show()
		_cargo.erase(piece)
		piece.regrow()
		_last = 1.24
	if _flight>=0.:
		_flight = minf(1.,_flight+delta*.78)
		_moving.position = _start.lerp(_target,_flight)+Vector3.UP*sin(PI*_flight)*1.41
		_moving.rotation.z = .36*sin(_flight*TAU)
		if _flight>=1.:
			_moving.hide()
			_flight = -1.
			_roots[_count].show()
			_count += 1
			if _count==1:
				if _passenger:
					planted.emit()
				else:
					sown.emit()
	var t := village.sky.field.elapsed
	for j in _count:
		_ages[j] += delta
		_roots[j].scale = Vector3.ONE*(.003+smoothstep(0.,4.,_ages[j]))
		_roots[j].rotation.z = .086*sin(j+t*1.6)
	if _count>0 and _ages[0]>4.:
		village.correspondence.offer(_roots[0])
		if village.correspondence.picked and not _roots[0].visible:
			_ages[0] = 0.
			_roots[0].scale = Vector3.ONE*.003
			_roots[0].show()
	_foraging(t,delta)


func _foraging(t: float,delta: float) -> void:
	var night := village.sky.night
	var eye := village.sky.field.player.position
	for i in _moths.size():
		var moth := _moths[i]
		if night<.26:
			moth.hide()
			continue
		var point := village.post.to_global(village.post.SIGNAL)
		var feeding := _count>0 and i<5
		if feeding:
			point = _roots[i%_count].global_position+Vector3.UP*.39
		elif i<8:
			point = village.station.to_global(Vector3(1.,1.71,1.9))
		elif i<11:
			point = village.shop.to_global(Vector3(-1.,1.65,2.9))
		elif not village.plants.sprouts.is_empty():
			var stem := village.plants.sprouts[i%village.plants.sprouts.size()].stem
			point = stem.pivot.global_position+Vector3.UP*stem.length
		var radius := .32+.18*sin(i+t*.73) if feeding else .74+.28*sin(i+t*.86)
		var next := point+Vector3(cos(i+t*2.4),.61*sin(t*3.7+i),sin(i*2.+t*2.1))*radius
		if not moth.visible:
			moth.position = next
			moth.show()
		var air := village.sky.field.sample_at(moth.position,false)
		moth.position = moth.position.lerp(next+air.limit_length(1.8)*.39,1.-exp(-delta*4.))
		moth.rotation.y = t*2.4+i
		for j in 2:
			var fin := moth.get_child(j) as MeshInstance3D
			fin.rotation.z = (1 if j else -1)*(.21+.93*sin(t*34.+i))
		if feeding and not _noticed and eye.distance_to(point)<5. and _ages[0]>4.:
			_noticed = true
			visited.emit()
