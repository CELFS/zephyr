extends RefCounted

const Shape := preload("shapes.gd")
const Art := preload("room_art.gd")
const Days := preload("days_out.gd")
const Herb := preload("verge_art.gd")
const HONEY := Color("edab56")
const FERN := Color("48816a")
const ROPE := Color("98643e")
const PAPER := Color("fff1cf")
const HEM := Color("583b31")


static func room(r: Days.Hearths.Room,people: Array[Days.Local]) -> void:
	var s := Shape.new()
	var w := r.width
	var half := (w-.19)/maxi(1,r.family.size())
	for j in r.family.size():
		var a := people[r.family[j]]
		var x := ((j+.5)*2.-r.family.size())*half
		var dye := a.colour.lerp(HEM,.18)
		var pillow := Vector3(x,.359,-1.757)
		s.oval(pillow,Vector3(minf(.272,.78*half),.093,.153),PAPER.lerp(dye,.16),.06,9)
		for side: int in [-1,1]:
			s.rod(pillow+Vector3(side*.152,.067,-.083),pillow+Vector3(side*.152,.067,.083),.008,dye)
		var foot := Vector3(x,.314,-1.187)
		s.box(foot,Vector3(half*1.92,.052,.408),dye)
		for k in 5:
			var p := foot+Vector3((k-2)*half*.366,.027,0)
			s.box(p,Vector3(half*.337,.006,.316),dye.lerp(PAPER,.08+.12*((k+j)%3)))
			s.box(p+Vector3.UP*.006,Vector3(.068,.005,.068),PAPER,Basis(Vector3.UP,PI*.25))
		for side: int in [-1,1]:
			s.rod(foot+Vector3(-half*.96,.028,.183*side),foot+Vector3(half*.96,.028,.183*side),.009,HONEY)
	# A narrow tea stand on the wall opposite the book.
	var bench := Vector3(w-.36,.664,.58)
	s.box(bench,Vector3(.52,.061,.7),ROPE)
	for side: int in [-1,1]:
		s.box(bench+Vector3(0,-.318,.28*side),Vector3(.45,.633,.068),HEM)
	Art.Supper.cup(s,bench+Vector3(.061,.033,-.234),FERN,.78)
	for j in 7:
		var p := Vector3(w-.42,1.38,-.29)
		var q := p+Vector3(-.11*cos(j*2.4),.31+.17*sin(j*1.3),.13*sin(j*2.4))
		if r.local==2:
			s.rod(p,q,.008,FERN,.61,4)
			s.oval(q,Vector3(.036,.032,.037),HONEY if j%2 else PAPER,0,5)
	# A cotton valance above the bed. Leave the rear windows clear.
	var p := Vector3(0,2.115,-1.89)
	s.rod(p+Vector3.LEFT*(w-.1),p+Vector3.RIGHT*(w-.1),.021,HEM)
	for j in r.family.size():
		var x := ((j+.5)*2.-r.family.size())*half
		var v := p+Vector3.RIGHT*x
		var hue := people[r.family[j]].colour
		for k in 5:
			var tip := v+Vector3((k-2)*.079,-.096-.044*cos(k*2.1+j),.03)
			s.triangle(tip+Vector3(-.032,-tip.y+p.y,0),tip+Vector3(.032,-tip.y+p.y,0),tip,hue.lerp(PAPER,.13*k))
	s.place(r.root).visibility_range_end = 25.


static func fold(kind: int) -> Mesh:
	var s := Shape.new()
	match kind:
		0:
			# Two folded wings and a turned-up tail.
			for side: int in [-1,1]:
				var tip := Vector3(side*.14,.094,-.053)
				s.triangle(Vector3(0,-.034,.071),tip,Vector3(0,.014,-.086),Color.WHITE)
				s.triangle(Vector3(0,-.034,.071),tip,Vector3(side*.093,.016,.059),Color("e7cba4"))
			s.triangle(Vector3.ZERO,Vector3(0,.059,.144),Vector3(.026,-.022,.032),PAPER)
			s.rod(Vector3.FORWARD*.032,Vector3(0,.067,-.088),.018,Color.WHITE,.45)
		1:
			for j in 9:
				var a := -1.12+j*.249
				var b := a+.249
				var p := Vector3.UP.rotated(Vector3.BACK,a)*.154
				var q := Vector3.UP.rotated(Vector3.BACK,b)*.154
				p.z = .022 if j%2 else -.022
				q.z = -p.z
				s.triangle(Vector3.ZERO,p,q,Color.WHITE if j%2 else Color("dbc9a8"))
				s.rod(Vector3.DOWN*.037,p,.004,HONEY,.47,3)
		2:
			for j in 5:
				var d := Vector3.UP.rotated(Vector3.BACK,j*TAU/5.)
				var side := d.cross(Vector3.BACK)*.053
				s.quad(Vector3.ZERO,d*.061+side,d*.139+side*.46,d*.076-side*.21,Color.WHITE)
				s.triangle(Vector3.ZERO,d*.076-side*.21,d*.139+side*.46,Color("db9671"))
			s.oval(Vector3.FORWARD*.013,Vector3.ONE*.022,HONEY,0.,6)
		3:
			var q := Vector3(0,-.111,0)
			for side: int in [-1,1]:
				var v := Vector3(.105*side,.029,0)
				s.triangle(v,Vector3.UP*.12,Vector3.FORWARD*.028,Color.WHITE)
				s.triangle(v,q,Vector3.FORWARD*.028,PAPER)
				s.rod(q,q+Vector3(.048*side,-.11,.017),.009,HONEY,.46,3)
	return s.finish(Herb.foliage())


static func bundle() -> Mesh:
	var s := Shape.new()
	s.oval(Vector3.ZERO,Vector3(.16,.104,.117),Color.WHITE,0.,8)
	for side: int in [-1,1]:
		s.rod(Vector3(.13*side,.0,0),Vector3.UP*.114,.041,PAPER,.48,5)
		s.oval(Vector3(side*.042,.124,0),Vector3(.054,.021,.038),Color.WHITE,0.,6)
		s.rod(Vector3(.0,.0,side*.114),Vector3.UP*.094,.011,HONEY,1.,4)
	return s.finish()


static func tray() -> Mesh:
	var s := Shape.new()
	s.rod(Vector3.ZERO,Vector3.UP*.026,.162,HEM,1.08,14)
	s.rod(Vector3.UP*.028,Vector3.UP*.103,.086,PAPER,1.57,14)
	s.rod(Vector3.UP*.105,Vector3.UP*.121,.144,FERN,.96,14)
	s.oval(Vector3.UP*.124,Vector3(.134,.046,.134),Color.WHITE,0,9)
	s.oval(Vector3.UP*.172,Vector3(.031,.019,.031),HONEY,0,7)
	return s.finish()


static func light() -> Mesh:
	var s := Shape.new()
	s.oval(Vector3.ZERO,Vector3(.081,.118,.081),Color.WHITE,0,8)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	return s.finish(m)


static func thread() -> Mesh:
	var s := Shape.new()
	s.rod(Vector3.DOWN*.5,Vector3.UP*.5,.005,Color.WHITE,1.,4)
	return s.finish()
