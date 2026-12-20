extends RefCounted

const Shape := preload("shapes.gd")
const Gait := preload("gait.gd")
const Tailoring := preload("tailoring.gd")
const Paint := preload("surfaces.gd")
const Honey := Color("cf9150")
const Wood := Color("83452e")
const Cream := Color("fff0c6")
const Teal := Color("278979")
const Red := Color("ce5031")
const Ink := Color("332838")
const SKIN := Color("e6a270")


static func child(second: bool,visitor := false) -> Node3D:
	var kid := Node3D.new()
	var dye := Color("576da2") if visitor else Teal if second else Red
	var hair := Color("513226") if second else Color("382c32")
	var s := Shape.new()
	Tailoring.garment(s,[Vector4(-.076,.209,.157,.016),Vector4(.066,.187,.151,.012),Vector4(.29,.16,.127,0),Vector4(.35,.181,.11,0),Vector4(.399,.084,.08,0)],dye,.036)
	var coat := s
	s = Shape.new()
	s.oval(Vector3(0,.559,-.02),Vector3(.176,.197,.169),SKIN,0,16)
	s.oval(Vector3(0,.607,.032),Vector3(.187,.186,.163),hair,0,14)
	coat.rod(Vector3.UP*.348,Vector3.UP*.395,.125,Cream,.82,12)
	coat.rod(Vector3.UP*.386,Vector3.UP*.437,.067,SKIN,.93,9)
	for i in 4: coat.oval(Vector3(0,.04+i*.075,-.14),Vector3.ONE*.013,Honey)
	coat.box(Vector3(.094,.104,-.117),Vector3(.089,.079,.018),dye.darkened(.14),Basis(Vector3.UP,-.4))
	var eyes := Shape.new()
	for j in 9:
		var angle := j*.34-1.36
		s.oval(Vector3(.164*sin(angle),.684+.02*sin(j*1.63),-.14*cos(angle)),Vector3(.045,.063,.051),hair.lightened(.046))
	for side: int in [-1,1]:
		var eye := Vector3(.066*side,.557,-.178)
		eye.y = 0.
		eyes.oval(eye,Vector3(.015,.019,.01),Ink)
		eyes.oval(eye+Vector3(.003,.006,-.009),Vector3.ONE*.005,Cream,0,5)
		eye.y = .557
		s.rod(eye+Vector3(-.016*side,.036,-.002),eye+Vector3(.023*side,.028,.012),.005,hair,.54,5)
		s.oval(eye+Vector3(.032*side,-.039,.023),Vector3(.029,.013,.015),Color("e58c69"))
		s.rod(Vector3(0,.492,-.18),Vector3(.033*side,.501,-.17),.005,Wood,.63)
		s.oval(Vector3(.166*side,.547,.0),Vector3(.029,.043,.029),SKIN)
		if second:
			s.oval(Vector3(.168*side,.679,.089),Vector3.ONE*.082,hair)
			s.rod(Vector3(.135*side,.642,.07),Vector3(.174*side,.664,.08),.067,Red)
	if not second:
		s.rod(Vector3.UP*.68,Vector3.UP*.713,.205,Honey,.95,14)
		s.oval(Vector3(0,.708,-.132),Vector3(.192,.016,.13),Honey)
		s.oval(Vector3(0,.702,.009),Vector3(.192,.115,.18),Honey)
	if visitor:
		s.rod(Vector3.UP*.641,Vector3.UP*.672,.195,Cream,1.,14)
		s.oval(Vector3(.117,.682,-.15),Vector3.ONE*.044,Red)
	var torso := coat.place(kid,Vector3.UP*.51,Paint.paint(Paint.Kind.WEAVE))
	for side: int in [-1,1]:
		var arm := Shape.new()
		arm.rod(Vector3.ZERO,Vector3.DOWN*.17,.077,dye,.81,8)
		arm.oval(Vector3.DOWN*.152,Vector3.ONE*.064,dye,0.,7)
		var shoulder := arm.place(torso,Vector3(.174*side,.327,0))
		var sleeve := Shape.new()
		sleeve.rod(Vector3.ZERO,Vector3.DOWN*.124,.063,dye,.84,8)
		sleeve.rod(Vector3.DOWN*.098,Vector3.DOWN*.135,.058,Cream,.99,8)
		sleeve.oval(Vector3(0,-.167,0),Vector3(.048,.061,.048),SKIN,0.,8)
		sleeve.oval(Vector3(-side*.036,-.16,-.027),Vector3(.022,.036,.02),SKIN,0.,6)
		sleeve.place(shoulder,Vector3.DOWN*.159)
		Gait.make(kid,side,.51,.095,Color("374960"),Wood)
	var neck := Node3D.new()
	torso.add_child(neck)
	neck.position = Vector3.UP*.399
	s.place(neck,-neck.position,Paint.paint(Paint.Kind.PORTRAIT))
	eyes.place(neck,Vector3.UP*.158)
	return kid


static func attention(kid: Node3D,point: Vector3,time: float,dt: float) -> void:
	var torso := kid.get_child(0) as Node3D
	var neck := torso.get_child(2) as Node3D
	var focus := torso.to_local(point)-neck.position
	var turn := clampf(atan2(-focus.x,-focus.z),-.61,.61)
	var pitch := clampf(atan2(focus.y,maxf(.2,focus.slide(Vector3.UP).length())),-.47,.31)
	var ease := 1.-exp(-dt*9.)
	neck.rotation.y = lerp_angle(neck.rotation.y,turn,ease)
	neck.rotation.x = lerp_angle(neck.rotation.x,pitch,ease)
	neck.rotation.z = .051*sin(time*1.91)
	var eyes := neck.get_child(1) as Node3D
	eyes.scale.y = .12+.88*smoothstep(.0,.096,absf(fposmod(time,3.73)-.12))


static func pup() -> Node3D:
	var dog := Node3D.new()
	var s := Shape.new()
	s.oval(Vector3(0,.327,0),Vector3(.16,.158,.296),Honey,0,12)
	s.oval(Vector3(0,.304,-.152),Vector3(.141,.151,.144),Cream)
	s.rod(Vector3(0,.38,-.191),Vector3(0,.427,-.215),.139,Teal,1.,12)
	s.oval(Vector3(0,.382,-.339),Vector3.ONE*.029,Red)
	for j in 7:
		var offset := Vector3((j-3)*.032,.462-.005*absf(j-3),.047)
		s.oval(offset,Vector3(.034,.028,.108-.017*absf(j-3)),Wood.lightened(.18),0,6)
	var trunk := s.place(dog)
	var face := Shape.new()
	face.oval(Vector3.ZERO,Vector3(.192,.176,.174),Honey,0,14)
	face.oval(Vector3(0,-.053,-.146),Vector3(.114,.087,.104),Cream)
	face.oval(Vector3(0,-.012,-.231),Vector3(.048,.031,.024),Ink)
	face.oval(Vector3(0,-.127,-.192),Vector3(.031,.039,.017),Color("e97a6b"))
	for side: int in [-1,1]:
		var eye := Vector3(.086*side,.024,-.156)
		face.oval(eye,Vector3.ONE*.023,Ink)
		face.oval(eye+Vector3(0,.045,.013),Vector3(.035,.016,.019),Cream,0,7)
		for j in 3:
			face.oval(Vector3((.039+.013*j)*side,-.051-.012*(j%2),-.241+.007*j),Vector3.ONE*.005,Wood,0,4)
		face.oval(eye+Vector3(.005,.009,-.019),Vector3.ONE*.007,Cream)
	var head := face.place(trunk,Vector3(0,.535,-.277))
	for side: int in [-1,1]:
		var ear := Shape.new()
		ear.oval(Vector3(.024*side,-.069,.0),Vector3(.061,.126,.089),Wood,.27*side)
		ear.oval(Vector3(.026*side,-.067,-.058),Vector3(.038,.079,.028),Color("b77355"),.21*side,7)
		ear.place(head,Vector3(.153*side,.112,.019))
	var tail := Shape.new()
	tail.rod(Vector3.ZERO,Vector3(0,.139,.17),.052,Honey,.72)
	tail.rod(Vector3(0,.139,.17),Vector3(0,.24,.185),.039,Cream,.45)
	tail.place(trunk,Vector3(0,.368,.227))
	for i in 4:
		var leg := Shape.new()
		leg.rod(Vector3.ZERO,Vector3.DOWN*.128,.064,Honey,.7,7)
		var joint := leg.place(trunk,Vector3(.093*(1 if i%2 else -1),.258,.178*(1 if i>1 else -1)))
		var paw := Shape.new()
		paw.rod(Vector3.UP*.012,Vector3.DOWN*.077,.046,Cream,.91,7)
		paw.oval(Vector3(0,-.091,-.016),Vector3(.054,.047,.073),Cream,0.,7)
		paw.place(joint,Vector3.DOWN*.123)
	return dog


static func pinwheel(dyes: Array[Color]) -> Mesh:
	var rotor := Shape.new()
	for i in 6:
		var edge := Vector3.UP.rotated(Vector3.BACK,i*TAU/6.)
		var tip := edge.rotated(Vector3.BACK,.82)
		var dye := dyes[i%dyes.size()]
		var fold := .218*edge+.083*tip+Vector3.BACK*.073
		var corner := .29*tip+Vector3.BACK*.015
		rotor.triangle(Vector3.ZERO,.276*edge,fold,dye)
		rotor.triangle(Vector3.ZERO,fold,corner,dye.darkened(.22))
		rotor.triangle(.32*edge,corner,fold,dye.lightened(.24))
		rotor.triangle(.32*edge,.276*edge,fold,Cream)
	rotor.oval(Vector3.BACK*.045,Vector3.ONE*.047,Honey)
	rotor.oval(Vector3.BACK*.084,Vector3.ONE*.018,Ink,.0,6)
	return rotor.finish()


static func story_flag(motif: int,dye: Color) -> Mesh:
	var s := Shape.new()
	var left := Vector3(-.39,0,0)
	var right := Vector3(.02,0,0)
	var hem := Vector3(-.182,-.49,.056)
	s.rod(left,right,.011,Honey)
	s.triangle(left,right,hem,Cream)
	s.triangle(left+Vector3(.023,-.011,.004),right+Vector3(-.023,-.011,.004),hem+Vector3(0,.034,.004),dye.darkened(.21))
	var p := Vector3(-.182,-.157,.034)
	match motif:
		0:
			for k: float in [-1.,1.]:
				s.triangle(p,p+Vector3(.094*k,.067,0),p+Vector3(.072*k,-.022,.004),Cream)
				s.triangle(p,p+Vector3(.056*k,-.082,.01),p+Vector3(.072*k,-.022,.004),Honey)
			s.rod(p+Vector3.DOWN*.05,p+Vector3.UP*.044,.009,Ink)
		1:
			s.quad(p+Vector3(-.102,0,0),p+Vector3(.102,0,0),p+Vector3(.05,-.054,.009),p+Vector3(-.05,-.054,.009),Cream)
			s.triangle(p+Vector3.UP*.094,p+Vector3(-.064,.012,0),p+Vector3(.064,.012,0),Honey)
		2:
			for i in 6:
				var d := Vector3.UP.rotated(Vector3.BACK,i*TAU/6.)
				var w := d.cross(Vector3.BACK)*.024
				s.quad(p,p+d*.055+w,p+d*.092,p+d*.055-w,Cream)
			s.oval(p,Vector3.ONE*.022,Honey,.0,5)
	return s.finish()


static func play_set() -> Node3D:
	var root := Node3D.new()
	var wheel := MeshInstance3D.new()
	wheel.name = "Wheel"
	wheel.position = Vector3(1.68,1.51,-.53)
	root.add_child(wheel)
	var ball := Shape.new()
	ball.oval(Vector3.ZERO,Vector3.ONE*.126,Red,0,12)
	ball.rod(Vector3.DOWN*.024,Vector3.UP*.024,.128,Cream,1.,12)
	ball.place(root,Vector3(-1.,.13,1.21)).name = "Ball"
	var frame := Shape.new()
	frame.rod(Vector3(1.68,-.09,-.61),Vector3(1.68,1.54,-.61),.038,Wood)
	for i in 7:
		var post := Vector3((i-3)*.53,0,-.92)
		frame.rod(post-Vector3.UP*.42,post+Vector3.UP*(.6+.047*sin(i)),.047,Honey)
		for j in 3:
			var stem := post+Vector3(.135*(j-1),0,.08)
			var bloom := stem+Vector3(.06*cos(i+j),.25+.117*sin(i+j*5.),.04)
			frame.rod(stem,bloom,.009,Color("719143"))
			frame.oval(bloom,Vector3(.045,.035,.042),Cream if j else Red,0,5)
	for height in [.21,.46]: frame.rod(Vector3(-1.59,height,-.92),Vector3(1.59,height,-.92),.033,Wood)
	frame.place(root,Vector3.ZERO,Paint.paint(Paint.Kind.TIMBER))
	for second in [false,true]:
		var kid := child(second)
		kid.name = "TealCoat" if second else "RedCoat"
		root.add_child(kid)
	var dog := pup()
	dog.name = "Puppy"
	root.add_child(dog)
	return root


static func seesaw(root: Node3D,frame: Shape) -> void:
	var beam := Shape.new()
	beam.box(Vector3.ZERO,Vector3(2.71,.085,.307),Honey)
	for side: int in [-1,1]:
		var dye := Teal if side>0 else Red
		beam.box(Vector3(side*1.062,.059,0),Vector3(.442,.052,.362),dye)
		beam.box(Vector3(side*1.28,.09,0),Vector3(.04,.016,.346),Cream)
		var grip := Vector3(.748*side,.31,0)
		beam.rod(Vector3(.748*side,0,0),grip,.034,Wood)
		beam.rod(grip+Vector3.BACK*.215,grip+Vector3.FORWARD*.215,.028,dye,1.,8)
	beam.place(root,Vector3.UP*.46,Paint.paint(Paint.Kind.TIMBER)).name = "Beam"
	for side: int in [-1,1]:
		var top := Vector3(0,.46,.211*side)
		for j: int in [-1,1]: frame.rod(top,Vector3(.32*j,0,.211*side),.051,Wood,1.26,7)
		frame.oval(top,Vector3.ONE*.067,Teal)
