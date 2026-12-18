extends RefCounted

const Shapes := preload("shapes.gd")

static func tread(wheel: bool) -> Mesh:
	var s := Shapes.new()
	if wheel:
		for i in 6:
			var p := Vector3(0,.0,(i-2.5)*.087)
			s.box(p,Vector3(.046,.003,.076),Color.WHITE)
			s.box(p+Vector3(.017,.001,.022),Vector3(.047,.002,.014),Color("d7c1a2"),Basis(Vector3.UP,-.5))
	else:
		s.oval(Vector3(0,0,-.055),Vector3(.061,.004,.088),Color.WHITE,0,8)
		s.box(Vector3(0,0,.084),Vector3(.095,.005,.074),Color.WHITE)
		for j in 3:
			s.box(Vector3(0,.004,-.1+.043*j),Vector3(.081,.002,.01),Color("bdae92"),Basis(Vector3.UP,.16))
	return s.finish()


static func leaf() -> Mesh:
	var s := Shapes.new()
	var root := Vector3(0,0,.099)
	var tip := Vector3(.017,.024,-.133)
	var seam := Vector3(0,.013,-.017)
	for side: int in [-1,1]:
		var wing := Vector3(side*.069,.032,.003)
		s.triangle(root,wing,seam,Color.WHITE)
		s.triangle(seam,wing,tip,Color("f1c675"))
		s.triangle(wing,tip,Vector3(side*.053,.015,-.065),Color.WHITE)
		s.rod(seam,wing.lerp(tip,.36),.0026,Color("ffe6ad"),.4,3)
	s.rod(root+Vector3.BACK*.046,tip,.004,Color("ffd582"),.37,4)
	return s.finish()


static func patch() -> Mesh:
	var s := Shapes.new()
	s.box(Vector3.ZERO,Vector3(.114,.097,.009),Color.WHITE)
	for j in 5:
		for side: int in [-1,1]:
			s.box(Vector3((j-2)*.021,side*.04,-.006),Vector3(.012,.005,.004),Color("fff4d3"))
			s.box(Vector3(side*.048,(j-2)*.017,-.006),Vector3(.004,.01,.004),Color("fff4d3"))
	return s.finish()


static func cord() -> Mesh:
	var s := Shapes.new()
	for j in 4:
		var t := Vector3(.0,-.07*sin(PI*j*.25),-.5+j*.25)
		var q := Vector3(.0,-.07*sin(PI*(j+1)*.25),-.25+j*.25)
		s.rod(t,q,.009,Color("c39866"),1.,4)
	for side: int in [-1,1]:
		s.oval(Vector3(0,0,.5*side),Vector3.ONE*.023,Color("996037"),0,5)
	return s.finish()
