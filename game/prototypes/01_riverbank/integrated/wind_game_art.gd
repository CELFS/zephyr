extends RefCounted

const Shapes := preload("shapes.gd")
const Ink := Color("234656")
const Jade := Color("40b8a0")
const Red := Color("c45139")
const Gold := Color("ffba46")
const Silk := Color("ffefbe")
const Reed := Color("986436")


static func painted(shape: Shapes,parent: Node3D,at: Vector3) -> MeshInstance3D:
	var mesh := shape.place(parent,at)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.visibility_range_end = 85.
	return mesh


static func buoy(parent: Node3D,at: Vector3,side: int) -> MeshInstance3D:
	var shape := Shapes.new()
	var dye := Red if side<0 else Jade
	shape.oval(Vector3.UP*.07,Vector3(.19,.14,.19),dye,0.,8)
	shape.rod(Vector3.UP*.16,Vector3.UP*1.19,.025,Reed,.55)
	shape.oval(Vector3.UP*1.19,Vector3.ONE*.056,Gold,0.,6)
	for i in 4:
		var a := Vector3(side*i*.145,1.13-i*.036,sin(i*1.5)*.075)
		var b := Vector3(side*(i+1)*.145,1.094-i*.036,sin((i+1)*1.5)*.075)
		shape.quad(a,b,b-Vector3.UP*(3-i)*.077,a-Vector3.UP*(4-i)*.077,Silk if i==1 else dye)
	return painted(shape,parent,at)


static func halo(parent: Node3D,at: Vector3,radius: float) -> MeshInstance3D:
	var shape := Shapes.new()
	for j in 42:
		var radial := Vector3.UP.rotated(Vector3.BACK,TAU*j/42.)
		var p := radial*radius
		var stroke := radial.cross(Vector3.BACK)*.17
		var vein := p+Vector3.BACK*.065
		var tone := [Gold,Silk,Jade,Gold][j%4] as Color
		for side: int in [-1,1]:
			var edge := p+radial*.085*side
			shape.triangle(p-stroke,edge,vein,tone)
			shape.triangle(vein,edge,p+stroke,tone.lightened(.22))
	return painted(shape,parent,at)


static func wreath(parent: Node3D,at: Vector3,radius: float) -> MeshInstance3D:
	var shape := Shapes.new()
	for j in 32:
		var v := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/32.)
		var p := v*radius
		var w := v.cross(Vector3.UP)*.19
		shape.quad(p-w,p+v*.11+Vector3.UP*.09,p+w,p-v*.11,Jade if j%3 else Silk)
		if j%4==0: shape.oval(p+Vector3.UP*.09,Vector3(.09,.065,.09),Gold,0.,6)
	return painted(shape,parent,at)


static func bloom(parent: Node3D,at: Vector3,tone: Color) -> MeshInstance3D:
	var shape := Shapes.new()
	for layer in 2:
		for j in 10:
			var v := Vector3.RIGHT.rotated(Vector3.UP,TAU*(j+layer*.5)/10.)
			var edge := v.cross(Vector3.UP)*.18
			var tip := v*(.82-layer*.29)+Vector3.UP*(.23+.23*layer)
			var center := tip*.58+Vector3.UP*.11
			var tint := tone.lightened(.27*layer)
			shape.quad(Vector3.ZERO,center-edge,tip,center,tint)
			shape.quad(Vector3.ZERO,center,tip,center+edge,tint.lightened(.15))
	shape.oval(Vector3.UP*.24,Vector3(.18,.12,.18),Gold)
	return painted(shape,parent,at)


static func lantern(parent: Node3D,at: Vector3) -> MeshInstance3D:
	var shape := Shapes.new()
	shape.box(Vector3.UP*.07,Vector3(.82,.14,.82),Reed)
	for side in [-1,1]:
		shape.rod(Vector3(-.46,.11,.36*side),Vector3(.46,.11,.36*side),.055,Gold)
	for j in 8:
		var d := Vector3.RIGHT.rotated(Vector3.UP,j*PI*.25)*.36
		shape.rod(d+Vector3.UP*.15,d+Vector3.UP*1.03,.018,Ink)
		shape.triangle(d+Vector3.UP*1.03,d.rotated(Vector3.UP,PI*.25)+Vector3.UP*1.03,Vector3.UP*1.22,Ink if j%2 else Reed)
	painted(shape,parent,at)
	var paper := Shapes.new()
	paper.rod(Vector3.UP*.16,Vector3.UP*1.02,.35,Color.WHITE,1.,8)
	return painted(paper,parent,at)


static func silk(lit: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Gold if lit else Ink
	mat.emission_enabled = true
	mat.emission = Color("ff8723") if lit else Color("2b939a")
	mat.emission_energy_multiplier = .85 if lit else .22
	return mat
