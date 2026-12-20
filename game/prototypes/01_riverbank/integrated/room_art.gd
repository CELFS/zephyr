extends RefCounted

const Shape := preload("shapes.gd")
const Supper := preload("supper_art.gd")
const Paint := preload("surfaces.gd")
const OAK := Color("875036")
const HONEY := Color("cd9154")
const PAPER := Color("ffebbc")
const LIME := Color("f3dbb3")
const INK := Color("424758")
const BOARD := Vector3(0,.0,-.65)


static func shell(wall: Shape,trim: Shape,p: Vector3,dye: Color,w: float,h: float,residents: int) -> void:
	if residents>1:
		preload("bedrooms.gd").storey(wall,trim,p,w,h,dye,residents)
	else:
		wall.box(p+Vector3.UP*h,Vector3(2*w,.1,4.3),OAK)
	var x := w*.61
	for side: int in [-1,1]:
		wall.box(p+Vector3(side*w,h*.5,0),Vector3(.13,h,4.3),LIME)
		var face := p+Vector3.BACK*2.1*side
		var bottom := 2.2 if side>0 else .0
		wall.box(face+Vector3.UP*((h+bottom)*.5),Vector3(1.14,h-bottom,.13),LIME)
		for j: int in [-1,1]:
			var mid := face+Vector3.RIGHT*j*(w+.57)*.5
			wall.box(mid+Vector3.UP*.49,Vector3(w-.57,.98,.13),LIME)
			wall.box(mid+Vector3.UP*(h+2.22)*.5,Vector3(w-.57,h-2.22,.13),LIME)
			for edge: float in [.57,w]:
				var outer := edge>.57
				var inner := x+(.51 if outer else -.51)
				wall.box(face+Vector3(j*(edge+inner)*.5,1.6,0),Vector3(absf(edge-inner),1.24,.13),LIME)
				trim.box(face+Vector3(j*inner,1.6,0),Vector3(.069,1.37,.18),OAK)
			for y: float in [.98,2.22]:
				trim.box(face+Vector3(x*j,y,0),Vector3(1.19,.08,.29),dye)
			trim.box(face+Vector3(j*.57,1.11,0),Vector3(.085,2.22,.18),OAK)
			trim.box(face+Vector3(j*(w-.08),h*.5,0),Vector3(.14,h,.21),OAK)
	# Shallow steps reach the same landing as the residents.
	var steps := maxi(2,ceili(p.y/.16))
	for i in steps:
		var rise := p.y*(steps-i)/steps
		wall.box(Vector3(0,rise*.5-.43,-.34+i*.245),Vector3(1.29,rise+.86,.25),HONEY)


static func furnish(root: Node3D,w: float,kind: int,dye: Color,count: int) -> void:
	var wood := Shape.new()
	var s := Shape.new()
	var x := w*.61
	for k in 16:
		s.box(Vector3(0,.012,(k-7.5)*.254),Vector3(w*2.-.12,.024,.251),HONEY.darkened(.06+.045*sin(k*3.71)))
	for j: int in [-1,1]:
		s.box(Vector3(j*(w-.09),.14,0),Vector3(.08,.23,4.1),OAK)
		s.box(Vector3(j*(w-.12),2.28,0),Vector3(.15,.17,4.1),OAK)
	for i in 3:
		if count>1 and i==1: continue
		s.box(Vector3(0,2.39,(i-1)*1.76),Vector3(2*w,.145,.14),OAK)
	var desk := Vector3(-x,.78,1.42)
	wood.box(desk,Vector3(1.26,.088,.91),OAK)
	# Keep the landing board clear of the cup, book and pantry dishes.
	var board := desk+BOARD
	wood.box(board,Vector3(.62,.078,.43),HONEY)
	for side: int in [-1,1]:
		wood.box(board+Vector3(side*.238,-.155,.097),Vector3(.046,.39,.046),OAK,Basis(Vector3.RIGHT,-.7))
		s.box(board+Vector3(side*.255,.045,0),Vector3(.044,.011,.39),dye)
		for j in 5:
			s.box(board+Vector3(side*.255,.052,(j-2)*.066),Vector3(.043,.005,.013),PAPER)
	s.box(board+Vector3(.0,.043,.0),Vector3(.464,.009,.39),PAPER.darkened(.1))
	for k in 9:
		var end := board+Vector3(.05*(k-4),.043,-.193)
		s.rod(end,end+Vector3(.004,-.021,-.048),.006,dye,.71,4)
	for j: int in [-1,1]:
		for k: int in [-1,1]:
			wood.box(desk+Vector3(.53*j,-.39,.36*k),Vector3(.082,.78,.082),OAK)
	Supper.cup(s,desk+Vector3(-.44,.044,.19),dye)
	s.box(desk+Vector3(.22,.059,.15),Vector3(.61,.03,.41),dye)
	s.box(desk+Vector3(.22,.094,.15),Vector3(.58,.051,.38),PAPER)
	for i in 7:
		s.box(desk+Vector3(.084,.121,.016+i*.044),Vector3(.15+.04*sin(i),.004,.009),INK)
	# Beds and quilts are fitted to individual rooms after the household is known.
	for i in 13:
		s.box(Vector3(.0,.031,(i-6)*.106),Vector3(1.52,.012,.105),dye if i%4 else PAPER)
	var chest := Vector3(-w+.39,.31,.47 if count==1 or count>4 else -.36)
	wood.box(chest,Vector3(.62,.62,.91),OAK)
	wood.box(chest+Vector3.UP*.34,Vector3(.66,.066,.94),HONEY)
	for i in 2:
		s.box(chest+Vector3(.32,(i-.5)*.266,0),Vector3(.031,.237,.83),dye)
		s.oval(chest+Vector3(.35,(i-.5)*.266,0),Vector3.ONE*.046,Supper.GOLD)
	var shelf := Vector3(w-.32,1.31,-.38)
	wood.box(shelf,Vector3(.47,.071,1.12),OAK)
	for i in 3:
		var pos := shelf+Vector3(0,.036,(i-1)*.33)
		match kind:
			0:
				s.oval(pos+Vector3.UP*.18,Vector3(.147,.23,.148),HONEY,0,7)
				for j in 5:
					var tip := pos+Vector3(.082*cos(j*2.4),.64+.14*sin(j),.104*sin(j*2.4))
					s.rod(pos,tip,.011,HONEY)
					s.oval(tip,Vector3(.031,.105,.032),Supper.GOLD,0,5)
			1:
				var top := pos+Vector3.UP*.73
				s.rod(pos,top,.01,HONEY)
				s.oval(top-Vector3.UP*.31,Vector3(.078,.23,.045),Color("739599"))
				s.triangle(top,top+Vector3(0,-.16,-.09),top+Vector3(0,-.16,.09),INK)
			2:
				s.oval(pos+Vector3.UP*.16,Vector3(.16,.19,.15),dye)
				s.rod(pos+Vector3.UP*.26,pos+Vector3.UP*(.4+.081*i),.07,PAPER,1.42,9)
			3:
				Supper.cup(s,pos,dye)
				for j in 7:
					var tip := pos+Vector3(.123*cos(j),.45+.12*sin(j),.124*sin(j))
					s.rod(pos,tip,.009,OAK)
					s.oval(tip,Vector3(.043,.095,.031),Color("7b9849"),j*.71,5)
	wood.support(root,Paint.paint(Paint.Kind.TIMBER))
	s.place(root).visibility_range_end = 42.


static func brazier() -> Mesh:
	var s := Shape.new()
	s.rod(Vector3.ZERO,Vector3.UP*.12,.18,INK,.74,10)
	s.rod(Vector3.UP*.12,Vector3.UP*.29,.14,Color("813f32"),1.68,14)
	s.rod(Vector3.UP*.29,Vector3.UP*.32,.245,INK,1.,14)
	for j in 5:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		var mid := Vector3.UP*(.32+.014*j)
		s.rod(mid-axis*.17,mid+axis*.17,.034,OAK.darkened(.42),.86)
	return s.finish()


static func coals() -> Mesh:
	var s := Shape.new()
	for j in 12:
		var p := Vector3(.047*sqrt(j),.0,0).rotated(Vector3.UP,2.4*j)
		var side := Vector3.RIGHT.rotated(Vector3.UP,j)*.046
		var tip := p*.61+Vector3.UP*(.14+.094*cos(j*4.3))
		s.triangle(p-side,p+side,tip,Color("ff6923"))
		s.triangle(p-side*.7,p+side*.7,tip*.63,Color("ffe98c"))
	var glow := StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo = true
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	return s.finish(glow)


static func winter_store() -> Mesh:
	var s := Shape.new()
	s.rod(Vector3.ZERO,Vector3.UP*.072,.156,HONEY,1.23,12)
	for j in 9:
		var p := Vector3(.048*sqrt(j),.17-.009*j,0).rotated(Vector3.UP,j*2.4)
		s.oval(p,Vector3(.055,.061,.056),Color("da5623").lerp(HONEY,j*.083),.0,6)
		s.rod(p,p+Vector3(.02,.083,0),.007,OAK)
	return s.finish()


static func simmer() -> Mesh:
	var s := Shape.new()
	for j in 2:
		var p := Vector3(.038*(2*j-1),0,0)
		for i in 7:
			var q := p+Vector3(.016*sin(i+j),.043,.012*cos(i+j))
			var side := Vector3(.011,.0,.008*(2*j-1))
			s.quad(p-side,p+side,q+side,q-side,PAPER)
			p = q
	var haze := StandardMaterial3D.new()
	haze.albedo_color = Color(1.,.94,.81,.24)
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.cull_mode = BaseMaterial3D.CULL_DISABLED
	return s.finish(haze)


static func kettle() -> Mesh:
	var s := Shape.new()
	for j: int in [-1,1]:
		s.rod(Vector3(j*.196,-.24,0),Vector3(j*.155,.04,0),.012,INK)
	Supper.teapot(s,Vector3.ZERO,Color("51807c"))
	return s.finish()


static func paw() -> Mesh:
	var s := Shape.new()
	s.rod(Vector3.ZERO,Vector3(0,-.094,.061),.046,Color("ce7940"))
	s.oval(Vector3(0,-.094,.09),Vector3(.058,.041,.066),PAPER)
	return s.finish()


static func eyes() -> Mesh:
	var s := Shape.new()
	for j: int in [-1,1]:
		var p := Vector3(j*.074,0,0)
		s.oval(p,Vector3(.024,.029,.012),INK)
		s.oval(p+Vector3(-.006,.009,.011),Vector3.ONE*.007,PAPER,0,5)
	return s.finish()


static func cat() -> Mesh:
	var s := Shape.new()
	var fur := Color("ce7940")
	s.oval(Vector3(0,.14,0),Vector3(.35,.164,.208),fur)
	s.oval(Vector3(-.21,.21,.095),Vector3(.162,.148,.149),PAPER)
	for j: int in [-1,1]:
		var cheek := Vector3(-.21+j*.074,.21,.223)
		s.oval(cheek+Vector3(-.024*j,-.039,.009),Vector3(.057,.034,.039),PAPER)
		s.rod(cheek+Vector3(-.031,.004,.004),cheek+Vector3(.031,.004,.004),.004,INK,.65,4)
	s.oval(Vector3(-.21,.185,.27),Vector3(.022,.014,.013),Color("b87065"))
	for i in 4:
		s.oval(Vector3(.026+i*.064,.274-.015*i,.047),Vector3(.021,.04,.114),OAK)
	return s.finish()


static func leaf() -> Mesh:
	var s := Shape.new()
	s.box(Vector3(.142,0,0),Vector3(.284,.005,.371),PAPER)
	for i in 6:
		s.box(Vector3(.138,.004,(i-3)*.045),Vector3(.164+.05*sin(i),.003,.009),INK)
	return s.finish()


static func wool() -> Mesh:
	var s := Shape.new()
	s.oval(Vector3.ZERO,Vector3.ONE*.081,Color("b6392a"),0,10)
	for j in 5:
		var axis := Basis(Vector3.UP,.72*j)*Basis(Vector3.RIGHT,.53*j)
		for i in 12:
			var a := axis*Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12.)
			var b := axis*Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/12.)
			s.rod(a*.082,b*.082,.005,Color("ef9760") if j%2 else PAPER,1.,4)
	return s.finish(Paint.paint(Paint.Kind.WEAVE))
