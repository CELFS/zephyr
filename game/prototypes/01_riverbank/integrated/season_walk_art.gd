extends RefCounted

const Shapes := preload("shapes.gd")
const Art := preload("wind_game_art.gd")
const Paint := preload("surfaces.gd")
const Bark := Color("674635")
const Moss := Color("647e3f")
const Stone := Color("807568")
const Shell := Color("f3ce97")
const Dyes := [Color("b6cd61"),Color("4db795"),Color("e28b3e"),Color("a7cede")]


# One static surface at each destination. The moving parts belong to the active walk.
static func branch(shape: Shapes,root: Vector3,tip: Vector3) -> void:
	var elbow := root.lerp(tip,.7)+Vector3(-.38,.19,.0)
	shape.bough([root-Vector3.UP*.29,root+Vector3.UP*.53,elbow,tip],[.16,.12,.072,.022],Bark)
	for k in 6:
		var base := elbow.lerp(tip,.15*k)
		var axis := Vector3.RIGHT.rotated(Vector3.UP,2.4*k)
		var sprig := base+axis*.54+Vector3.UP*(.21+.19*sin(k))
		shape.rod(base,sprig,.023,Bark,.22,4)
		for j in 7:
			var p := base.lerp(sprig,.34+.103*j)
			var end := p+axis.rotated(Vector3.UP,.93 if j%2 else -.93)*.31+Vector3.UP*.12
			var width := (end-p).cross(Vector3.UP)*.28
			var mid := p.lerp(end,.51)+Vector3.UP*.046
			shape.quad(p,mid-width,end,mid+width,Moss.lightened(.021*j))
	shape.clump(root,Vector3(.45,.18,.47),Moss,tip.x)


static func cairn(shape: Shapes,root: Vector3,tip: Vector3,index: int) -> void:
	for i in 4:
		var at := root+Vector3(.09*sin(i+index),.07+i*.19,.05*cos(i))
		shape.clump(at,Vector3(.62-.09*i,.19,.51-.077*i),Stone.lightened(.082*i),i+index)
	shape.rod(root+Vector3.UP*.61,tip,.066,Bark,.68,6)
	for i in 1+index:
		var collar := tip-Vector3.UP*(.58+i*.11)
		shape.rod(collar,collar+Vector3.UP*.056,.085,Art.Silk,1.,6)


static func reeds(shape: Shapes,root: Vector3,tip: Vector3,index: int) -> void:
	shape.rod(root-Vector3.UP*.87,tip,.074,Bark,.74,6)
	shape.rod(tip-Vector3.RIGHT*.23,tip+Vector3.RIGHT*.23,.048,Art.Reed,.81,5)
	for k in 17:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,k*2.4+index)
		var base := root+axis*(.18+.038*k)
		var end := base+axis*.32+Vector3.UP*(.94+.36*cos(k*2.11))
		var wide := axis.cross(Vector3.UP)*.069
		var mid := base.lerp(end,.56)+Vector3.UP*.13
		shape.quad(base-Vector3.UP*.1,mid-wide,end,mid+wide,Moss.lightened(.052*(k%5)))
		if k%4==0:
			shape.rod(base,end,.016,Art.Reed,.41,3)
			shape.rod(end-Vector3.UP*.24,end,.049,Bark,.84,5)


static func wrack(shape: Shapes,root: Vector3,index: int) -> void:
	for k in 9:
		var p := root+Vector3(.097*(k-4),.021,.081*sin(k*2.27))
		var axis := Vector3.RIGHT.rotated(Vector3.UP,2.4*k+index)
		shape.clump(p,Vector3(.09,.063,.11),Stone.lightened(.06*(k%6)),k)
		var reach := axis*.26+Vector3.UP*(.14+.22*sin(k*.93))
		shape.triangle(p,p+axis.cross(Vector3.UP)*.077,p+reach,Moss)


static func key(parent: Node3D,tone: Color) -> MeshInstance3D:
	var shape := Shapes.new()
	shape.oval(Vector3.ZERO,Vector3(.083,.107,.075),Art.Reed,0.,6)
	for side: int in [-1,1]:
		var tip := Vector3(.42*side,.23,.0)
		var ridge := tip*.62+Vector3.UP*.067
		var lip := ridge+Vector3(.02,.01,.124*side)
		shape.quad(Vector3.ZERO,ridge,tip,lip,tone)
		shape.quad(Vector3.ZERO,ridge,tip,ridge-Vector3.BACK*.089*side,tone.lightened(.24))
		shape.rod(Vector3.ZERO,tip,.012,Art.Silk,.28,3)
	return Art.painted(shape,parent,Vector3.ZERO)


static func vane(parent: Node3D,at: Vector3,index: int) -> MeshInstance3D:
	var shape := Shapes.new()
	var dye: Color = [Art.Red,Art.Jade,Art.Gold][index]
	for i in 3+index:
		var axis := Vector3.UP.rotated(Vector3.BACK,i*TAU/(3+index))
		var wing := axis.cross(Vector3.BACK)*.23
		var elbow := axis*.37+Vector3.BACK*.08
		shape.triangle(Vector3.ZERO,elbow-wing,axis*.51,dye)
		shape.triangle(Vector3.ZERO,axis*.51,elbow*.92+wing*.28,Art.Silk)
	shape.oval(Vector3.ZERO,Vector3(.116,.116,.12),Art.Silk,0.,7)
	return Art.painted(shape,parent,at)


static func shell(parent: Node3D,at: Vector3,tone: Color) -> MeshInstance3D:
	var shape := Shapes.new()
	var base := Vector3.FORWARD*.21
	for j in 12:
		var a := Vector3.BACK.rotated(Vector3.UP,(j-6)*.192)
		var b := a.rotated(Vector3.UP,.192)
		var dye := Shell.lerp(tone,.23 if j%2 else .55)
		var tip := base+(a+b)*.255
		var mid := base+(a+b)*.15+Vector3.UP*.17
		shape.triangle(base,base+a*.275+Vector3.UP*.093,mid,dye)
		shape.triangle(base,mid,base+b*.275+Vector3.UP*.093,dye.lightened(.18))
		shape.quad(base+a*.275+Vector3.UP*.093,mid,tip,base+a*.46,dye)
		shape.quad(mid,base+b*.275+Vector3.UP*.093,base+b*.46,tip,dye.lightened(.18))
	return Art.painted(shape,parent,at)


static func foam(parent: Node3D) -> MeshInstance3D:
	var shape := Shapes.new()
	for j in 24:
		var p := Vector3((j-12)*.183,.0,.11*sin(j*1.72))
		shape.clump(p,Vector3(.165,.038,.09+.05*sin(j)),Color("e3f5ed"),j*.93)
	return Art.painted(shape,parent,Vector3.ZERO)


static func ribbon(parent: Node3D,at: Vector3,q: int,beach: bool) -> MeshInstance3D:
	var shape := Shapes.new()
	var axis := Vector3.RIGHT.rotated(Vector3.UP,q*PI*.5+.43)
	var side := axis.cross(Vector3.UP)*.052
	var tone: Color = Dyes[q]
	var start := axis*.065
	var bend := axis*.27+Vector3.UP*.055
	var tip := axis*.48-Vector3.UP*.19+side
	shape.rod(Vector3.ZERO,start,.058,tone,.74,6)
	for signum: int in [-1,1]:
		var edge := side*signum
		shape.quad(start,start+edge,bend+edge,bend+Vector3.UP*.018,tone.lightened(.09))
		shape.quad(bend+Vector3.UP*.018,bend+edge,tip+edge,tip-axis*.09,tone.darkened(.12))
	if beach:
		shape.rod(Vector3.DOWN*.62,Vector3.UP*.04,.044,Bark,.77,6)
		at += Vector3(.15*(q-1.5),.41+.05*sin(q),.06*cos(q))
	else:
		at.y -= q*.1
	var piece := shape.place(parent,at,Paint.paint(Paint.Kind.VERGE))
	piece.visibility_range_end = 32.
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return piece
