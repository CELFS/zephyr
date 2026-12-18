extends Node3D

const Shapes := preload("shapes.gd")
const Plants := preload("../lightweight_objects/riverbank_plants.gd")
const Daylight := preload("daylight.gd")
const HIVE := Vector3(19.47,4.,-9.19)
const HONEY := Color("e1a33f")
const DARK := Color("3f3027")
const WAX := Color("f4dfae")
const COUNT := 16

class Bee:
	var body := MeshInstance3D.new()
	var wings := MeshInstance3D.new()
	var flower: Node3D
	var rest := 0.
	var returning := false
	var source := Vector3.ZERO
	var goal := Vector3.ZERO
	var fraction := 0.

var _bees: Array[Bee] = []
var _rng := RandomNumberGenerator.new()
var _flowers: Array[Node3D] = []
signal visited(flower: Node3D)
var visit: Array[Marker3D] = []
var _seen := 0
@onready var plants: Plants = $"../Plants"
@onready var sky: Daylight = $"../Daylight"


func _ready() -> void:
	var hive := Shapes.new()
	for j in 2:
		var p := HIVE+Vector3.BACK*j*.89
		for side: int in [-1,1]:
			hive.box(p+Vector3(0,.06,.25*side),Vector3(.69,.34,.083),DARK)
		for k in 4:
			hive.box(p+Vector3.UP*(.28+.163*k),Vector3(.61,.156,.62),WAX if k%2 else HONEY)
		hive.box(p+Vector3.UP*.907,Vector3(.78,.108,.76),Color("4b655c"))
		hive.box(p+Vector3(-.314,.299,0),Vector3(.038,.051,.397),DARK)
		hive.box(p+Vector3(-.38,.265,0),Vector3(.154,.035,.488),HONEY)
	hive.place(self).create_trimesh_collision()
	var bee := Shapes.new()
	bee.oval(Vector3.ZERO,Vector3(.026,.029,.054),HONEY,0,7)
	bee.oval(Vector3.FORWARD*.047,Vector3.ONE*.026,DARK,0,6)
	for k in 3:
		bee.oval(Vector3.BACK*(k*.022-.016),Vector3(.027,.03,.008),DARK,0,7)
	var wings := Shapes.new()
	for side: int in [-1,1]:
		wings.oval(Vector3(.038*side,.027,.009),Vector3(.051,.004,.023),Color("d4e8df"),0,6)
	var striped := bee.finish()
	var wing_mesh := wings.finish()
	for i in COUNT:
		var worker := Bee.new()
		worker.body.mesh = striped
		worker.wings.mesh = wing_mesh
		worker.body.add_child(worker.wings)
		add_child(worker.body)
		_bees.append(worker)
	reset_simulation()


func reset_simulation() -> void:
	_rng.seed = 718
	_flowers.clear()
	_seen = 0
	for i in COUNT:
		var worker := _bees[i]
		worker.body.position = _door(i)
		worker.body.hide()
		worker.rest = i*.39
		worker.fraction = 1.
		worker.flower = null
		worker.returning = true


func _door(i: int) -> Vector3:
	return HIVE+Vector3(-.35,.3,(i%2)*.89)


func _physics_process(delta: float) -> void:
	while _seen<plants.nectar.size():
		var blossom := plants.nectar[_seen]
		_seen += 1
		var p := blossom.global_position
		if p.distance_to(HIVE)<19. and p.x>7. and p.z> -11.:
			_flowers.append(blossom)
	if _flowers.is_empty() and visit.is_empty():
		return
	for i in COUNT:
		var bee := _bees[i]
		if i>=roundi(COUNT*(1.-sky.field.climate.season.w*.94-sky.field.climate.season.z*.43)):
			bee.body.hide()
			continue
		bee.rest -= delta
		if bee.rest>0.:
			continue
		if bee.fraction<1.: bee.body.show()
		if bee.fraction>=1.:
			if bee.returning and sky.night>.42:
				bee.body.hide()
				continue
			bee.returning = not bee.returning
			bee.fraction = 0.
			bee.source = bee.body.position
			if not visit.is_empty() and (i%2==0 or _flowers.is_empty()):
				bee.flower = visit[_rng.randi_range(0,visit.size()-1)]
			else:
				bee.flower = _flowers[_rng.randi_range(0,_flowers.size()-1)]
			bee.goal = _door(i) if bee.returning else bee.flower.global_position+Vector3.UP*.045
			bee.body.show()
		bee.fraction = minf(1.,bee.fraction+delta*2.1/maxf(.6,bee.source.distance_to(bee.goal)))
		var u := bee.fraction
		var t := sky.field.elapsed*6.+i
		var point := bee.source.lerp(bee.goal,u)
		var wind := sky.field.sample_at(point,false).limit_length(2.)
		point += sin(PI*u)*(Vector3(cos(t)*.17,1.07+.23*sin(t),.23*sin(t*.62))+wind*.31)
		var flight := point-bee.body.position
		if flight.length_squared()>.000001:
			bee.body.rotation.y = atan2(-flight.x,-flight.z)
		bee.body.position = point
		bee.wings.scale.x = .72+.28*cos(t*6.)
		if u>=1.:
			if not bee.returning and is_instance_valid(bee.flower):
				visited.emit(bee.flower)
			bee.rest = _rng.randf_range(.45,2.7)
			bee.body.visible = not bee.returning
