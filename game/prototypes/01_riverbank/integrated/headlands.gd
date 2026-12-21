extends RefCounted

const Shapes := preload("shapes.gd")
const Surfaces := preload("surfaces.gd")
const Country := preload("../flight/hill_country.gd")
const OAK := Color("694430")
const SNOW := Color("f6e6be")
const RUST := Color("b7472d")
const BLUE := Color("347475")
const SLATE := Color("334552")
const BRASS := Color("c89544")
const STONE := Color("867767")
var rotor: MeshInstance3D
var lantern := StandardMaterial3D.new()
var beam := SpotLight3D.new()
var _speed := 0.
var _speedup := 0.
var _gulls: Array[Node3D] = []
var _clock := 0.


func build(parent: Node3D) -> void:
	_harbour(parent)
	_beacon(parent)
	_mill(parent)
	_gull_colony(parent)
	_lake(parent)


static func _house(parent: Node3D,walls: Shapes,wood: Shapes,p: Vector3,tint: Color,w: float,h: float,open := false,residents := 1) -> void:
	if open:
		preload("room_art.gd").shell(walls,wood,p,tint,w,h,residents)
		if residents>1: h += 2.36
	else:
		walls.box(p+Vector3.UP*(h*.5-.23),Vector3(w*2,h+.44,4.3),SNOW)
	# Keep the structural roof for landing and distant views. All homes share the trim mesh.
	var roof := preload("roof.glb").instantiate() as Node3D
	parent.add_child(roof)
	roof.position = p+Vector3.UP*h
	roof.scale.x = w/2.4
	var timber := roof.get_node("Carpentry") as MeshInstance3D
	timber.material_override = Surfaces.paint(Surfaces.Kind.TIMBER)
	timber.visibility_range_end = 54.
	for side: int in [-1,1]:
		var x := side*w
		walls.triangle(p+Vector3(x,h,-2.15),p+Vector3(x,h+1.68,0),p+Vector3(x,h,2.15),SNOW)
		var pose := Basis(Vector3.RIGHT,.655*side)
		wood.box(p+Vector3(0,h+.79,1.19*side),Vector3(2.*w+.69,.164,3.19),tint,pose)
		for k in 19:
			wood.box(p+Vector3((k-9)*w*.115,h+.88,side*1.2),Vector3(.074,.095,3.16),tint.lightened(.053*(k%3)),pose)
		wood.box(p+Vector3(0,h-.14,side*2.33),Vector3(w*2.+.67,.18,.21),OAK)
		if open: continue
		for j: int in [-1,1]:
			var at := p+Vector3(w*.61*j,h*.51,side*2.174)
			wood.box(at,Vector3(1.16,1.53,.109),tint)
			wood.box(at+Vector3.BACK*side*.071,Vector3(.92,1.24,.081),SLATE)
			for k: int in [-1,1]:
				wood.box(at+Vector3(0,k*.218,side*.133),Vector3(1.,.055,.045),SNOW)
				wood.box(at+Vector3(.83*k,0,side*.051),Vector3(.41,1.47,.092),tint)
			wood.box(at+Vector3.BACK*side*.133,Vector3(.047,1.31,.048),SNOW)
	if not open:
		wood.box(p+Vector3(0,1.16,2.19),Vector3(1.31,2.32,.12),OAK)
		for k in 8:
			wood.box(p+Vector3((k-3.5)*.14,1.11,2.26),Vector3(.133,2.19,.06),tint)
		wood.oval(p+Vector3(.42,1.16,2.36),Vector3.ONE*.086,BRASS)
	wood.box(p+Vector3(-w*.62,h+1.72,-.47),Vector3(.57,1.93,.62),STONE)
	wood.box(p+Vector3(-w*.62,h+2.71,-.47),Vector3(.76,.16,.81),RUST)


func _harbour(parent: Node3D) -> void:
	var site := Country.PORT
	var base := Node3D.new()
	parent.add_child(base)
	base.position = site
	var walls := Shapes.new()
	var pier := Shapes.new()
	for i in 3:
		_house(base,walls,pier,Vector3((i-1)*7.47,0,-5.1+.74*cos(i*2.)),[RUST,BLUE,SLATE][i],2.92,3.11+.62*(i%2))
	for i in Country.PIER_SECTIONS:
		var z := i*Country.PIER_STEP+Country.PIER_START
		var breadth := Country.pier_width(i)
		for k in 6:
			pier.box(Vector3(0,-.068,z+k*.273),Vector3(breadth,.14,.26),OAK.lightened(.042*((i+k)%4)))
		for side: int in [-1,1]:
			var post := Vector3(side*(breadth*.5-.14),0,z)
			pier.rod(post-Vector3.UP*7.,post+Vector3.UP*.61,.132,OAK,.85,9)
			for k in 3:
				pier.rod(post+Vector3.UP*(.38+k*.038),post+Vector3.UP*(.415+k*.038),.138,BRASS,1.,7)
	for j in 3:
		var p := Vector3(-4.8+j*2.,0,2.)
		pier.rod(p,p+Vector3.UP*1.01,.41,OAK,.87,14)
		for k in 3:
			pier.rod(p+Vector3.UP*(.14+.32*k),p+Vector3.UP*(.2+.32*k),.422-.017*k,SLATE,1.,14)
	walls.support(base,Surfaces.paint(Surfaces.Kind.LIME))
	pier.support(base,Surfaces.paint(Surfaces.Kind.TIMBER))


func _beacon(parent: Node3D) -> void:
	var tower := Shapes.new()
	var iron := Shapes.new()
	for j in 6:
		var radius := 3.86-.269*j
		tower.rod(Vector3.UP*j*3.2,Vector3.UP*(j+1)*3.2,radius,RUST if j in [2,4] else SNOW,(radius-.269)/radius,28)
		for side: int in [-1,1]:
			var pane := Vector3(0,1.51+j*3.2,side*(radius-.102)).rotated(Vector3.UP,j*1.13)
			iron.box(pane,Vector3(.73,1.35,.19),SLATE,Basis(Vector3.UP,j*1.13))
	for j in 24:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/24.)
		var rail := Vector3.UP*19.74+axis*3.44
		iron.rod(rail,rail+Vector3.UP*1.16,.046,SLATE)
		iron.rod(rail+Vector3.UP*1.16,rail.rotated(Vector3.UP,TAU/24.)+Vector3.UP*1.16,.061,SLATE)
		if j%3==0:
			var frame := Vector3.UP*20.+axis*1.98
			iron.rod(frame,frame+Vector3.UP*3.3,.11,SLATE)
	iron.rod(Vector3.UP*19.17,Vector3.UP*19.83,2.67,SLATE,1.39,28)
	iron.rod(Vector3.UP*23.12,Vector3.UP*24.73,2.59,RUST,.12,24)
	iron.rod(Vector3.UP*24.5,Vector3.UP*26.6,.091,BRASS)
	iron.box(Vector3(0,1.39,3.82),Vector3(1.79,2.81,.14),BLUE)
	var base := Node3D.new()
	_house(base,tower,iron,Vector3(6.21,0,-.62),RUST,2.27,2.97)
	base.position = Country.LIGHT
	parent.add_child(base)
	tower.support(base,Surfaces.paint(Surfaces.Kind.LIME))
	iron.place(base)
	var glass := Shapes.new()
	glass.rod(Vector3.UP*19.83,Vector3.UP*23.11,1.91,SNOW,1.,16)
	lantern.emission_enabled = true
	glass.place(base,Vector3.ZERO,lantern)
	beam.position = Vector3(0,21.53,0)
	beam.spot_range = 165.
	beam.spot_angle = 12.
	beam.light_color = Color("ffde91")
	base.add_child(beam)


func _mill(parent: Node3D) -> void:
	var base := Node3D.new()
	parent.add_child(base)
	base.position = Country.RIDGE
	var mill := Shapes.new()
	mill.rod(Vector3.DOWN*2.,Vector3.UP*9.,4.22,SNOW,.61,20)
	mill.rod(Vector3.UP*9.,Vector3.UP*12.,3.54,SLATE,.18,18)
	mill.box(Vector3(.0,1.5,3.72),Vector3(1.6,3.,.36),BLUE)
	mill.rod(Vector3(0,7.85,1.9),Vector3(0,7.85,4.53),.31,OAK)
	for j in 18:
		var root := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)*(6.+.17*j)
		mill.rod(root-Vector3.UP*1.42,root+Vector3.UP*.72,.32,STONE,.89,6)
	mill.support(base,Surfaces.paint(Surfaces.Kind.TIMBER))
	var wheel := Shapes.new()
	for j in 4:
		var axis := Vector3.UP.rotated(Vector3.BACK,j*PI*.5)
		var side := axis.cross(Vector3.BACK)
		wheel.rod(Vector3.ZERO,axis*7.13,.156,OAK,.51,6)
		wheel.quad(axis*1.84,axis*6.94,axis*6.94+side*1.49,axis*1.84+side*.81,SNOW)
		for k in 11:
			var p := axis*(1.84+k*.51)
			wheel.rod(p+Vector3.BACK*.026,p+side*(.81+k*.068)+Vector3.BACK*.026,.042,OAK)
	wheel.oval(Vector3.ZERO,Vector3.ONE*.49,RUST)
	rotor = wheel.place(base,Vector3(0,7.85,4.52))


func _lake(parent: Node3D) -> void:
	var deck := Shapes.new()
	for j in 29:
		deck.box(Vector3(j*.32,2.77,0),Vector3(.31,.17,2.91),OAK.lightened(.04*(j%4)))
		if j%4==0:
			for side: int in [-1,1]:
				var p := Vector3(j*.32,0,side*1.41)
				deck.rod(p,p+Vector3.UP*3.2,.127,OAK)
	var hut := Node3D.new()
	parent.add_child(hut)
	hut.position = Country.LAKE_DECK
	deck.support(hut,Surfaces.paint(Surfaces.Kind.TIMBER))
	var rock := Shapes.new()
	for k in 17:
		rock.clump(Vector3(14.*sin(k*2.4),4.,-394.+7.*cos(k)),Vector3(5.4,8.+k*.41,5.7),STONE,k*.5)
	rock.support(parent)


func _gull_colony(parent: Node3D) -> void:
	var torso := Shapes.new()
	torso.oval(Vector3.ZERO,Vector3(.12,.117,.34),SNOW)
	torso.oval(Vector3(0,.091,-.26),Vector3.ONE*.123,SNOW)
	torso.rod(Vector3(0,.08,-.35),Vector3(0,.058,-.53),.042,BRASS,.15)
	var body := torso.finish()
	var wing := Shapes.new()
	var elbow := Vector3(.52,.15,.1)
	wing.quad(Vector3(0,0,-.134),elbow-Vector3.BACK*.089,elbow+Vector3.BACK*.16,Vector3(0,0,.16),Color("c7d1d4"))
	wing.triangle(elbow-Vector3.BACK*.089,Vector3(1.11,.05,.39),elbow+Vector3.BACK*.16,SLATE)
	var fin := wing.finish()
	for j in 22:
		var bird := MeshInstance3D.new()
		parent.add_child(bird)
		bird.mesh = body
		for side: int in [-1,1]:
			var arm := MeshInstance3D.new()
			arm.mesh = fin
			arm.scale.x = side
			bird.add_child(arm)
		_gulls.append(bird)


func animate(delta: float,daylight: Node,wind: Vector3,lit: bool) -> void:
	_clock += delta
	_speedup = move_toward(_speedup,0.,delta*.21)
	_speedup = maxf(_speedup,wind.length()*.48)
	_speed = lerpf(_speed,.13+_speedup,delta*1.41)
	rotor.rotation.z += delta*_speed
	beam.rotation.y = _clock*.52
	beam.rotation.x = -.17
	beam.light_energy = (12. if lit else 2.)*daylight.dusk
	lantern.emission = Color("ffd28c")*(.31+daylight.dusk*(4. if lit else 1.9))
	var eye: Vector3 = daylight.field.player.position
	for j in _gulls.size():
		var bird := _gulls[j]
		bird.visible = eye.z>86.
		if not bird.visible:
			continue
		var phase := _clock*(.23+.042*sin(j))+j*2.39
		var p := Country.LIGHT if j%3==0 else Country.PORT+Vector3.BACK*46.
		p.y = (15. if j%3==0 else 4.)+2.91*sin(phase*2.)+.37*j
		p += Vector3(cos(phase),0,sin(phase))*(16.+j*.83)
		bird.position = p
		bird.rotation = Vector3(.16*cos(phase),-phase+PI,-.31)
		for side in 2:
			var arm := bird.get_child(side) as MeshInstance3D
			arm.rotation.z = sin(phase*26.)*.62*smoothstep(-.25,.84,sin(phase*2.))
