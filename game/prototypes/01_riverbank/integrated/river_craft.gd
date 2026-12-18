extends RefCounted

const Surfaces := preload("surfaces.gd")
const Shapes := preload("shapes.gd")
const OAK := Color("875032")
const CANE := Color("dba765")
const INK := Color("284751")
const MILK := Color("fff0c7")
const POPPY := Color("ed6036")
const LEAF := Color("759542")
const PAINT := [Color("c45635"),Color("22877f"),Color("d79932"),Color("52668a"),Color("904760")]


static func fan() -> Mesh:
	var paper := Shapes.new()
	var root := Vector3(0,.027,.18)
	paper.rod(root,root+Vector3.BACK*.14,.019,OAK)
	for i in 18:
		var a := Vector3.FORWARD.rotated(Vector3.UP,(i-9)*.137)
		var b := a.rotated(Vector3.UP,.137)
		var ridge := Vector3.UP*.021 if i%2 else Vector3.ZERO
		var fold := Vector3.UP*.021-ridge
		paper.quad(root+a*.126+ridge,root+a*.399+ridge,root+b*.399+fold,root+b*.126+fold,MILK.darkened(.14*(i%2)))
		paper.rod(root,root+a*.393+ridge,.005,CANE,.51,4)
		paper.rod(root+a*.365+ridge,root+b*.365+fold,.01,POPPY)
		if i%3==0:
			paper.oval(root+a*.28+Vector3.UP*.022,Vector3(.026,.009,.026),INK,0,6)
	return paper.finish()


static func posy() -> Mesh:
	var flowers := Shapes.new()
	for i in 9:
		var point := Vector3(.103*sqrt(i)*.57,.12+.054*cos(i*1.52),-.13)
		point.x *= sin(i*2.4)
		point.z += cos(i*2.4)*.087
		flowers.rod(Vector3(-point.x*.31,.018,.254),point,.009,LEAF)
		for j in 5:
			var d := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/5.)
			flowers.oval(point+d*.037,Vector3(.027,.015,.029),MILK if i%2 else POPPY,0,5)
		flowers.oval(point+Vector3.UP*.009,Vector3.ONE*.024,Color("ffb633"),0,6)
	flowers.rod(Vector3(0,.055,.061),Vector3(0,.051,.116),.048,INK,.82,9)
	return flowers.finish()


static func flask() -> Mesh:
	var gourd := Shapes.new()
	gourd.oval(Vector3.UP*.115,Vector3(.132,.124,.132),CANE,0,12)
	gourd.oval(Vector3.UP*.236,Vector3(.082,.089,.082),CANE.lightened(.13))
	gourd.rod(Vector3.UP*.287,Vector3.UP*.356,.043,OAK,1.,10)
	for i in 4:
		var base := Vector3.UP*(.183+i*.009)
		gourd.rod(base,base+Vector3.UP*.01,.117-.006*i,INK if i%2 else POPPY,1.,14)
	for i in 13:
		var p := Vector3.UP*.205
		var a := Vector3.RIGHT.rotated(Vector3.BACK,i*PI/13.)*.18
		gourd.rod(p+a,p+a.rotated(Vector3.BACK,PI/13.),.009,INK)
	return gourd.finish()


static func kerchief() -> Mesh:
	var cloth := Shapes.new()
	for i in 12:
		var a := Vector3(i*.039-.234,.021+.018*sin(i*1.6),0)
		var b := Vector3(a.x+.039,.021+.018*sin((i+1)*1.6),0)
		var hem := Vector3.BACK*.156
		cloth.quad(a-hem,b-hem,b+hem,a+hem,MILK if i%4 else INK)
		cloth.rod(a+hem,b+hem,.009,POPPY)
		cloth.rod(a-hem,b-hem,.009,POPPY)
		cloth.rod(a+hem,a+hem*1.43,.006,CANE,.28)
	return cloth.finish()


static func basket(form: Shapes,point: Vector3,radius: float) -> void:
	for j in 7:
		var p := point+Vector3.UP*(j*.034)
		form.rod(p,p+Vector3.UP*.034,radius*(.79+j*.035),CANE.darkened(.07*(j%3)),1.042,12)
	for j in 12:
		var d := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/12.)*radius
		form.rod(point+d*.81,point+d*1.05+Vector3.UP*.241,.009,OAK)


static func punt(parent: Node3D,index: int) -> MeshInstance3D:
	var wood := Shapes.new()
	var dye: Color = PAINT[index]
	for side: int in [-1,1]:
		for j in 16:
			var a := _rim(j,side)
			var b := _rim(j+1,side)
			var foot := Vector3(.68,0.,.91)
			wood.quad(a,b,b*foot-Vector3.UP*.09,a*foot-Vector3.UP*.09,dye.darkened(.08*(j%3)))
			wood.rod(a,b,.031,CANE)
			wood.rod(a*.93,b*.93,.014,MILK)
			wood.quad(a*Vector3(1,.61,1),b*Vector3(1,.61,1),Vector3(0,.163,b.z),Vector3(0,.163,a.z),OAK.lightened(.036*(j%4)))
		for j in 3:
			var knot := Vector3(side*.484,.204,.46+j*.18)
			wood.oval(knot,Vector3(.059,.124,.082),CANE,.24)
	wood.box(Vector3(0,.295,-.73),Vector3(.89,.048,.38),CANE)
	basket(wood,Vector3(0,.187,.87),.279)
	for j in 11:
		var p := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)*sqrt(j)*.067+Vector3(0,.464,.87)
		wood.oval(p,Vector3(.079,.093,.079),[POPPY,LEAF,CANE][(index+j%2)%3],.14,6)
		wood.rod(p,p+Vector3(.02,.128,0),.008,OAK)
	wood.rod(Vector3(0,.29,1.28),Vector3(0,1.22,1.28),.019,OAK)
	for j in 4:
		var p := Vector3(0,1.13-j*.097,1.28)
		wood.triangle(p,p-Vector3.UP*.097,p+Vector3(0,-.07,.244),MILK if j%2 else dye)
	wood.place(parent,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.TIMBER))
	var oar := Shapes.new()
	oar.rod(Vector3.UP*.32,Vector3.DOWN*1.42,.022,CANE)
	oar.rod(Vector3.DOWN*.95,Vector3.DOWN*1.46,.063,dye,1.36,8)
	oar.rod(Vector3.DOWN*1.28,Vector3.DOWN*1.33,.083,MILK)
	return oar.place(parent,Vector3(.43,1.17,0))


static func _rim(j: int,side: int) -> Vector3:
	var u := j*PI/16.
	return Vector3(side*.51*pow(maxf(0.,sin(u)),.56),.27+.21*pow(cos(u),4.),1.52*cos(u))


static func landing(parent: Node3D,index: int) -> MeshInstance3D:
	var dock := Shapes.new()
	for j in 13:
		dock.box(Vector3(.28,.349,(j-6)*.194),Vector3(1.87,.103,.183),OAK.lightened(.043*(j%4)))
	dock.support(parent,Surfaces.paint(Surfaces.Kind.TIMBER))
	var stand := Shapes.new()
	var dye: Color = PAINT[index]
	for side: int in [-1,1]:
		var foot := Vector3(.79,0,side*1.02)
		stand.rod(foot-Vector3.UP*.72,foot+Vector3.UP*2.47,.052,OAK)
		stand.rod(foot+Vector3.UP*2.32,foot+Vector3.UP*2.38,.066,CANE)
		stand.rod(foot+Vector3.UP*2.29,foot+Vector3(-1.31,2.04,0),.032,OAK)
		stand.rod(Vector3(-.52,-.76,side),Vector3(-.52,.61,side),.053,OAK)
		basket(stand,Vector3(.68,.411,side*.69),.239)
		for j in 14:
			var p := Vector3(.68,.53,side*.69)
			var end := p+Vector3(.29*sin(j*2.4),.51+.19*sin(j),.27*cos(j*2.4))
			stand.rod(p,end,.019,LEAF,.24)
			stand.oval(end,Vector3(.059,.066,.058),MILK if j%3 else dye,0,6)
	stand.place(parent)
	var shade := Shapes.new()
	for j in 12:
		var a := Vector3(0,-.145*sin(j*PI/12.),(j-6)*.181)
		var b := Vector3(0,-.145*sin((j+1)*PI/12.),(j-5)*.181)
		var end := Vector3(-1.35,-.244,0)
		var tone := dye if j%3 else MILK
		shade.quad(a,b,b+end,a+end,tone)
		shade.triangle(a+end,b+end,(a+b)*.5+end-Vector3.UP*.215,tone)
	return shade.place(parent,Vector3(.81,2.33,0))


static func lamp(parent: Node3D,at: Vector3,paper: Material,size: float) -> void:
	var wire := Shapes.new()
	var bulb := Shapes.new()
	bulb.oval(Vector3.ZERO,Vector3(.131,.191,.131)*size,MILK,0,12)
	bulb.place(parent,at,paper)
	for side: int in [-1,1]:
		var cap := Vector3.UP*.163*side
		wire.rod(cap,cap+Vector3.UP*.042*side,.084,INK,1.,10)
		wire.rod(cap*.67,cap*.72,.115,POPPY,1.,12)
	wire.rod(Vector3.UP*.19,Vector3.UP*.34,.008,INK)
	wire.rod(Vector3.DOWN*.19,Vector3.DOWN*.34,.018,POPPY,1.29)
	wire.place(parent,at).scale = Vector3.ONE*size
