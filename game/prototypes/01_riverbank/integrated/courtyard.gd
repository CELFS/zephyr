extends Node3D

const Surfaces := preload("surfaces.gd")
const Shapes := preload("shapes.gd")
const Landscape := preload("landscape.gd")
const DESK_TOP := .755
const OAK := Color("975832")
const CREAM := Color("fff2ce")
const TEAL := Color("347a77")
const CLAY := Color("c85332")

@onready var land: Landscape = $"../Landscape"
var rotor: MeshInstance3D
var spin := 0.0
var linens: Array[MeshInstance3D] = []


func _ready() -> void:
	transform = land.valley.get_node("Cottage").transform
	var house := Shapes.new()
	for side: int in [-1, 1]:
		var x := 1.85 * side
		house.box(Vector3(2.97 * side, 1.68, 2.04), Vector3(0.16, 3.45, 0.19), OAK)
		for j: int in [-1, 1]:
			house.box(Vector3(x + j * 0.7, 1.91, 2.12), Vector3(0.065, 1.64, 0.1), CREAM)
			house.box(Vector3(x, 1.91 + j * 0.8, 2.12), Vector3(1.45, 0.064, 0.1), CREAM)
		for k: int in [-1, 1]:
			var shutter := Vector3(x+k*.926,1.91,2.115)
			house.box(shutter-Vector3.BACK*.041,Vector3(.393,1.52,.05),Color("22413e"))
			for j in 8:
				var slat := shutter+Vector3.UP*(j-3.5)*.174
				house.box(slat,Vector3(.327,.181,.034),TEAL.lightened(.039+.056*sin(j*2.7+x)),Basis(Vector3.RIGHT,-.38))
			for edge: int in [-1,1]:
				house.box(shutter+Vector3.RIGHT*.18*edge,Vector3(.042,1.54,.096),Color("306463"))
				house.box(shutter+Vector3.UP*.73*edge,Vector3(.328,.078,.095),Color("4e8980"))
		house.box(Vector3(x,1.08,2.23),Vector3(1.3,.21,.35),CLAY.darkened(.18))
		house.box(Vector3(x,1.188,2.23),Vector3(1.37,.054,.39),Color("d97c57"))
		house.box(Vector3(x,1.216,2.23),Vector3(1.29,.016,.32),Color("482d24"))
		house.box(Vector3(x,.927,2.19),Vector3(1.54,.094,.493),Color("e1c29b"))
		for j in 14:
			var point := Vector3(x - 0.58 + j * 0.09, 1.23, 2.24)
			_geranium(house,point,j+side)
		for k: int in [-1,1]:
			for row in 2:
				var hinge := Vector3(x+k*.926,1.36+row*1.1,2.171)
				house.box(hinge,Vector3(.377,.044,.021),Color("413831"))
				for end: int in [-1,1]:
					house.rod(hinge+Vector3.RIGHT*.126*end,hinge+Vector3.RIGHT*.126*end+Vector3.BACK*.023,.012,Color("a89767"))
		for j in 6:
			var block := Vector3(x+(j-2.5)*.34,.24,2.049)
			house.box(block,Vector3(.333,.257,.157),Color("85735b").lightened(.12*cos(j*4.)))
			house.box(block+Vector3(.073,.237,0),Vector3(.329,.201,.14),Color("a59477").darkened(.18*sin(j*2.)))
	preload("cottage_finish.gd").build(self)
	house.box(Vector3(0, 3.31, 2.38), Vector3(7.15, 0.19, 0.21), OAK)
	house.box(Vector3(1.9, 6.17, -0.5), Vector3(0.9, 0.16, 0.9), OAK)
	for j in 7:
		house.box(Vector3(-0.45 + j * 0.15, 1.17, 2.08), Vector3(0.14, 2.33, 0.06), TEAL)
	house.clump(Vector3(0.3, 1.05, 2.18), Vector3.ONE * 0.066, Color("f5bf5f"), 0.0)
	for i in 5:
		house.box(Vector3(0, 0.1, 2.19 + i * 0.25), Vector3(6.4, 0.18, 0.24), OAK.lightened(0.06 * (i % 2)))
	house.place(self,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.TIMBER))
	_laundry()
	_table()


func _laundry() -> void:
	var line := Shapes.new()
	for x: float in [-4.7, -0.35]:
		line.rod(Vector3(x, -1.5, 5.15), Vector3(x, 2.45, 5.15), 0.065, OAK)
	var previous := _cord(-4.7)
	for i in 4:
		var x := -4.13 + i * 1.04
		var cloth := Shapes.new()
		var color: Color = [Color("fffdf2"),Color("97bcc1"),CREAM,Color("e8b499")][i]
		var left := _cord(x-.42)
		var right := _cord(x+.42)
		line.rod(previous,left,.009,OAK)
		line.rod(left,right,.009,OAK)
		previous = right
		for j in 12:
			for k in 9:
				var a := _fold(j, k, i)
				var b := _fold(j + 1, k, i)
				var yarn := color.lerp(TEAL,.52) if k==7 and i%2 else color
				cloth.quad(a,b,_fold(j+1,k+1,i),_fold(j,k+1,i),yarn.darkened(.065 if k==8 else .0))
		for pin: Vector3 in [left,right]:
			line.box(pin+Vector3(.0,.019,.0),Vector3(.039,.133,.052),Color("bd8b57"),Basis(Vector3.BACK,.081*sin(x)))
		var linen := cloth.place(self,(left+right)*.5,land.fabric)
		linen.rotation.z = atan2(right.y-left.y,right.x-left.x)
		linen.extra_cull_margin = 1.6
		linens.append(linen)
	line.rod(previous,_cord(-.35),.009,OAK)
	line.place(self)


func _cord(x: float) -> Vector3:
	var u := (x+4.7)/4.35
	return Vector3(x,2.28-.61*u*(1.-u),5.15)


func _fold(j: int, k: int, i: int) -> Vector3:
	var drop := k/9.
	var bow := sin(j*PI/12.)
	var sag := .073*bow*(1.-drop)+.032*drop*cos(j*1.35+i)
	var pleat := sin(j*1.42+i+.6*drop)*(.022*bow+.073*drop)
	var hem := (1.24 if i%2==0 else .77)+.057*sin(i*2.31)
	return Vector3((j-6)*.07*(1.-.05*drop),-drop*hem-sag,pleat+.127*bow*drop)


func _table() -> void:
	var table := Shapes.new()
	for x: float in [0.96, 2.44]:
		for z: float in [4.04, 4.76]:
			table.box(Vector3(x, DESK_TOP*.5-.12, z), Vector3(0.085, DESK_TOP+.14, 0.085), OAK)
	table.box(Vector3(1.7, DESK_TOP-.0425, 4.4), Vector3(1.8, 0.085, 0.92), OAK)
	table.box(Vector3(2.08, DESK_TOP+.016, 4.54), Vector3(0.58, 0.032, 0.52), CREAM, Basis(Vector3.UP, 0.17))
	table.rod(Vector3(1.89, DESK_TOP+.02, 4.19), Vector3(2.24, DESK_TOP+.02, 4.1), 0.019, CLAY)
	table.rod(Vector3(2.47, DESK_TOP-.03, 4.16), Vector3(2.47, 1.89, 4.16), 0.021, TEAL)
	table.support(self,Surfaces.paint(Surfaces.Kind.TIMBER))
	var wheel := Shapes.new()
	for i in 5:
		var axis := Vector3.UP.rotated(Vector3.BACK, i * TAU / 5)
		var edge := axis.cross(Vector3.BACK)
		var tip := axis * 0.39
		var corner := axis * 0.29 + edge * 0.23
		var fold := axis * 0.18 + Vector3.BACK * 0.097
		wheel.triangle(Vector3.ZERO, tip, corner, CLAY if i % 2 else TEAL)
		wheel.triangle(Vector3.ZERO, corner, fold, CREAM)
	wheel.clump(Vector3.BACK * 0.04, Vector3.ONE * 0.045, Color("ffc443"), 0.0)
	rotor = wheel.place(self, Vector3(2.47, 1.89, 4.29))


func reset_simulation() -> void:
	spin = 0.0
	rotor.rotation.z = 0.0


func _physics_process(delta: float) -> void:
	var air := land.field.sample_at(rotor.global_position)
	spin = lerpf(spin, clampf(-air.dot(global_basis.z) * 5.0, -21.0, 21.0), 1.0 - exp(-2.8 * delta))
	rotor.rotation.z += spin * delta



func _geranium(house: Shapes,point: Vector3,index: int) -> void:
	var tip := point+Vector3(.043*sin(index),.19+.089*cos(index*2.36),.065)
	house.rod(point,tip,.009,Color("566222"),.62,4)
	for k in 5:
		var base := point.lerp(tip,k*.116)
		var axis := Vector3.RIGHT.rotated(Vector3.UP,index+k*2.41)
		var mid := base+axis*.097+Vector3.UP*.052
		var wing := axis.cross(Vector3.UP)*.066
		var leaf := Color("346639").lerp(Color("8baa42"),.12*k)
		var end := base+axis*.176-Vector3.UP*.018
		house.triangle(base,mid+wing,end,leaf)
		house.triangle(base,end,mid-wing,leaf.darkened(.24))
	var color := Color("de4c44") if index%4 else Color("ffddd6")
	for j in 8:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		var heart := tip+axis*.026*sqrt(j)+Vector3.UP*(.051-.009*j)
		for k in 5:
			var dir := axis.rotated(Vector3.UP,k*TAU/5.)*.033+Vector3.UP*.014
			var edge := dir.cross(Vector3.UP)*.49
			house.quad(heart,heart+dir*.79+edge,heart+dir,heart+dir*.79-edge,color.lightened(.03*(j+k)))
