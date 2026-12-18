extends RefCounted

const Shape := preload("shapes.gd")
const OAK := Color("855336")
const REED := Color("d89d5d")
const CREAM := Color("ffdfa1")
const IVY := Color("558337")
const DARK := Color("45332b")


static func eaves(s: Shape,base: Vector3,width: float,tint: Color,depth: float) -> void:
	var cross := Vector3.RIGHT*width
	var front := base+Vector3(0,-.19,depth)
	s.rod(base-cross,base+cross,.052,OAK)
	s.rod(front-cross,front+cross,.039,REED)
	for sign_x: int in [-1,1]:
		var edge := cross*sign_x
		s.rod(base+edge-Vector3.UP*.57,front+edge,.036,OAK)
		s.rod(base+edge,front+edge,.036,DARK)
	for i in 12:
		var a := cross*(i/6.-1.)
		var b := a+cross/6.
		var colour := CREAM if i%4==1 else tint.lightened(.06*(i%3))
		var fold := Vector3(0,-.113-.032*sin(i*1.74),depth*.46)
		s.quad(base+a,base+b,base+b+fold,base+a+fold,colour)
		s.quad(base+a+fold,base+b+fold,front+b,front+a,colour.darkened(.09))
		s.quad(front+a,front+b,front+b-Vector3.UP*.098,front+a-Vector3.UP*.098,colour)
		s.triangle(front+a-Vector3.UP*.098,front+b-Vector3.UP*.098,front+(a+b)*.5-Vector3.UP*.142,colour)


static func garden(s: Shape,x: float,tint: Color,flowers: int) -> void:
	var base := Vector3(x,.82,2.37)
	s.box(base,Vector3(1.14,.19,.29),OAK)
	s.box(base+Vector3.UP*.094,Vector3(1.18,.043,.32),REED)
	for i in 9:
		var p := base+Vector3((i-4)*.118,.11,.06*cos(i*7.))
		var tip := p+Vector3(.09*sin(i*3.64),.22+.18*cos(i*4.9),.09)
		s.rod(p,tip,.013,IVY,.56)
		for side: int in [-1,1]:
			var a := p.lerp(tip,.44)
			var b := a+Vector3(.133*side,.067,.08)
			var rib := a.lerp(b,.5)+Vector3.UP*.073
			s.triangle(a,b,rib,IVY.lightened(.12*(i%3)))
			s.triangle(a,b,rib-Vector3.UP*.103,IVY.darkened(.14))
		if (i*5)%9<flowers:
			for j in 5:
				var axis := Vector3.UP.rotated(Vector3.BACK,j*TAU/5.)
				s.triangle(tip,tip+axis*.086,tip+axis.rotated(Vector3.BACK,.89)*.071,tint.lightened(.22*(i%3)))
			s.oval(tip+Vector3.BACK*.013,Vector3.ONE*.025,CREAM,0,5)
	for side: int in [-1,1]:
		var start := base+Vector3(side*.41,-.03,.09)
		s.rod(start,start+Vector3(0,-.23,-.32),.034,REED)
		for j in 6:
			var p := start+Vector3(.06*sin(j*2.),-.064*j,.076)
			s.oval(p,Vector3(.052,.063,.021),IVY.lightened(.052*j),.16*j,5)


static func signboard(s: Shape,x: float,ink: PackedVector2Array,tint: Color,marks: int) -> void:
	var plate := Vector3(x,.686,2.21)
	s.box(plate,Vector3(.94,.36,.084),DARK)
	s.box(plate+Vector3.BACK*.04,Vector3(.89,.31,.03),REED)
	for i in mini(9,marks):
		var p := plate+Vector3(-.34+.084*i,-.113,.063)
		s.rod(p,p+Vector3(.032,.042,.0),.008,CREAM,1.,4)
	for i in range(1,ink.size()):
		var a := plate+Vector3(ink[i-1].x,ink[i-1].y+.025,.064)
		var b := plate+Vector3(ink[i].x,ink[i].y+.025,.064)
		if a.distance_squared_to(b)>.00001: s.rod(a,b,.013,tint,1.,5)


static func lamp(s: Shape,x: float,tint: Color) -> void:
	var hook := Vector3(x,2.27,2.55)
	s.rod(hook-Vector3.BACK*.49,hook,.041,OAK)
	s.rod(hook,hook-Vector3.UP*.17,.014,DARK)
	var p := hook-Vector3.UP*.34
	s.oval(p,Vector3(.132,.187,.132),tint.lightened(.34),0,10)
	for side: int in [-1,1]:
		var rim := p+Vector3.UP*.146*side
		s.rod(rim,rim+Vector3.UP*.039*side,.088,DARK)
	for j in 6:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/6.)
		var edge := p+axis*.129
		for side: int in [-1,1]:
			s.rod(edge,p+axis*.064+Vector3.UP*.152*side,.006,OAK)


static func shelter(tint: Color,posts: Vector2) -> Mesh:
	var s := Shape.new()
	for i in 2:
		var p := Vector3(2.*i-1.,.0,.34)
		s.rod(p+Vector3.UP*posts[i],p+Vector3.UP*2.33,.064,OAK,.79,8)
		s.rod(p+Vector3.UP*1.73,p+Vector3(1.-2.*i,2.32,.0)*Vector3(.41,1,1),.043,REED)
	s.rod(Vector3(-1.09,2.32,.34),Vector3(1.09,2.32,.34),.057,DARK)
	eaves(s,Vector3(0,2.32,.34),1.17,tint,-1.05)
	return s.finish()
