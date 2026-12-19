extends RefCounted

const Shape := preload("shapes.gd")
const Art := preload("garden_craft.gd")
const River := preload("river_craft.gd")
const Paint := preload("surfaces.gd")
const GLAZE := Color("3f8780")
const GOLD := Color("ecaa48")
const TOMATO := Color("d75338")
const TWINE := Color("dbc48a")
const TINT := [GOLD,Color("99d4ed"),TOMATO,Color("85ac49")]


static func cup(s: Shape,p: Vector3,dye: Color,scale_at := 1.) -> void:
	s.rod(p,p+Vector3.UP*.121*scale_at,.068*scale_at,dye,1.27,10)
	s.rod(p+Vector3.UP*.119*scale_at,p+Vector3.UP*.133*scale_at,.089*scale_at,Art.LINEN,.99,10)
	s.rod(p+Vector3.UP*.133*scale_at,p+Vector3.UP*.136*scale_at,.074*scale_at,Color("985129"),.98,10)


static func teapot(s: Shape,p: Vector3,dye: Color) -> void:
	s.oval(p+Vector3.UP*.147,Vector3(.18,.164,.18),dye)
	s.rod(p+Vector3.UP*.271,p+Vector3.UP*.315,.121,Art.LINEN,.79,10)
	s.oval(p+Vector3.UP*.332,Vector3.ONE*.037,dye,.0,6)
	s.rod(p+Vector3(.112,.119,0),p+Vector3(.323,.29,0),.067,dye,.53,8)
	var prev := p+Vector3(-.123,.23,0)
	for i in 9:
		var t := (i+1.)/9.
		var q := p+Vector3(-.124-.164*sin(t*PI),.235-.17*t,0)
		s.rod(prev,q,.021,TWINE)
		prev = q


static func dish(kind: int) -> Mesh:
	var dishware := Shape.new()
	var p := Vector3.UP*.025
	dishware.rod(Vector3.ZERO,p,.163,Art.LINEN,1.27,12)
	match kind:
		0:
			for j in 3:
				var bun := p+Vector3(.084*cos(j*2.1),.06,.084*sin(j*2.1))
				dishware.oval(bun,Vector3(.101,.074,.112),GOLD,.0,8)
				for k in 3:
					var v := bun+Vector3(.032*(k-1),.068,.0)
					dishware.rod(v+Vector3.LEFT*.016+Vector3.FORWARD*.026,v+Vector3.RIGHT*.016+Vector3.BACK*.026,.009,Art.LINEN)
		1:
			for j in 3:
				var fish := p+Vector3(0,.031,(j-1)*.096)
				dishware.oval(fish,Vector3(.134,.033,.044),Color("85a8ac"),.0,7)
				dishware.triangle(fish+Vector3.RIGHT*.087,fish+Vector3(.162,.011,-.044),fish+Vector3(.172,.017,.046),GLAZE)
				for k in 5:
					dishware.oval(fish+Vector3((k-2)*.032,.033,.013*cos(k)),Vector3.ONE*.009,Color.WHITE,0,4)
		2:
			for j in 3:
				dishware.rod(p+Vector3.UP*.051*j,p+Vector3.UP*(.051*j+.079),.107,GLAZE if j%2 else TOMATO,1.35,12)
				dishware.rod(p+Vector3.UP*(.051*j+.079),p+Vector3.UP*(.051*j+.088),.15,Art.LINEN,1.,12)
		3: teapot(dishware,p,GLAZE)
	return dishware.finish()


static func shelter(root: Node3D,kind: int,dye: Color,depth: float) -> void:
	var frame := Shape.new()
	var linen := Shape.new()
	var plate := Shape.new()
	frame.box(Vector3(0,-depth*.5,0),Vector3(3.63,depth,3.37),Color("8f8771"))
	for i in 9:
		frame.box(Vector3(0,.012,(i-4)*.373),Vector3(3.59,.046,.361),Art.REED.lightened(.018*(i%3)))
	for j in 5:
		frame.box(Vector3(0,.778,(j-2)*.207),Vector3(2.47,.092,.202),Art.OAK.lightened(.092*(j%3)))
	for side: int in [-1,1]:
		frame.box(Vector3(.89*side,.37,0),Vector3(.125,.74,.85),Art.OAK)
		frame.box(Vector3(0,.47,side*1.07),Vector3(2.23,.099,.42),Art.REED)
		for end: int in [-1,1]:
			frame.box(Vector3(.84*end,.24,side*1.07),Vector3(.14,.48,.32),Art.OAK)
			var foot := Vector3(1.67*end,.0,side*1.53)
			frame.rod(foot,foot+Vector3.UP*2.84,.059,Art.OAK)
			cup(plate,Vector3(.69*end,.844,.38*side),dye,.78)
		var edge := Vector3(1.67*side,2.83,1.53)
		frame.rod(edge,edge+Vector3.FORWARD*3.24,.049,Art.OAK)
		for k in 8:
			var a := Vector3(-1.87+.467*k,3.28,.0)
			var b := Vector3(a.x,2.76,1.78*side)
			var dx := Vector3.RIGHT*.469
			var shade := dye if k%3 else Art.LINEN
			linen.quad(a,a+dx,b+dx,b,shade)
			linen.triangle(b,b+dx,b+dx*.5-Vector3.UP*(.094+.09*(k%2)),shade)
	for j in 14:
		var edge := Vector3(-1.59+.245*j,2.69,-1.5)
		var end := edge-Vector3.UP*(.24+.17*sin(j*2.67))
		linen.rod(edge,end,.009,TWINE)
		match kind:
			0:
				for k in 4: linen.rod(end,end+Vector3(.055*(k-1.5),-.32,.0),.025,GOLD,.53)
			1:
				linen.oval(end,Vector3(.064,.207,.05),Color("9cbbc7"),.13,6)
				linen.triangle(end+Vector3.UP*.148,end+Vector3(.083,.24,0),end+Vector3(-.083,.24,0),GLAZE)
			2:
				linen.rod(end,end+Vector3.UP*.168,.093,Art.CLAY,.52,9)
				linen.rod(end-Vector3.UP*.077,end,.022,GOLD)
			3:
				for k in 3: linen.clump(end+Vector3(.06*cos(k*2.1),-.047*k,.0),Vector3(.077,.131,.071),Art.LEAF,k)
	linen.box(Vector3(0,.829,0),Vector3(2.48,.012,.621),dye.darkened(.19))
	for s: int in [-1,1]:
		linen.box(Vector3(0,.838,s*.264),Vector3(2.47,.01,.026),Art.LINEN)
		linen.box(Vector3(1.239*s,.704,0),Vector3(.011,.246,.62),dye)
	River.basket(plate,Vector3(1.01,.846,0),.14)
	frame.support(root,Paint.paint(Paint.Kind.TIMBER))
	linen.place(root).visibility_range_end = 84.
	plate.place(root).visibility_range_end = 36.


static func hand(kind: int) -> Mesh:
	var s := Shape.new()
	match kind:
		0: s.oval(Vector3.ZERO,Vector3(.079,.061,.077),GOLD)
		1,2: cup(s,Vector3.ZERO,GLAZE if kind==2 else Art.CLAY,.91)
		3: cup(s,Vector3.ZERO,Art.LINEN,.81)
	return s.finish()


static func tool(kind: int) -> Mesh:
	var s := Shape.new()
	match kind:
		0:
			s.rod(Vector3.ZERO,Vector3.FORWARD*.43,.033,Art.OAK)
			for j in 4:
				var tie := Vector3.FORWARD*(.225+j*.014)
				s.rod(tie,tie+Vector3.FORWARD*.011,.038,TWINE,.98,6)
			s.oval(Vector3.FORWARD*.45,Vector3(.147,.044,.183),Art.REED)
			s.clump(Vector3(0,.054,-.45),Vector3(.095,.042,.14),Art.LINEN,4.)
		1:
			s.rod(Vector3.BACK*.29,Vector3.FORWARD*.91,.025,Art.OAK)
			s.box(Vector3.FORWARD*.91,Vector3(.48,.116,.042),Art.REED)
			s.box(Vector3(0,-.044,-.914),Vector3(.49,.036,.053),Art.OAK)
			for side: int in [-1,1]:
				s.rod(Vector3.FORWARD*.706,Vector3(side*.166,.0,-.902),.015,Art.OAK,.83,5)
		2:
			s.rod(Vector3.ZERO,Vector3.UP*.29,.103,Art.CLAY,1.38,14)
			for j in 3:
				var base := Vector3.UP*(.174+.024*j)
				s.rod(base,base+Vector3.UP*.009,.127+.0034*j,GLAZE if j==1 else Art.LINEN,1.014,14)
			s.rod(Vector3.UP*.29,Vector3.UP*.41,.142,Art.CLAY,.44,10)
			s.rod(Vector3.UP*.41,Vector3.UP*.434,.082,Art.LINEN,1.,12)
			s.rod(Vector3.UP*.434,Vector3.UP*.436,.066,Art.CLAY.darkened(.69),1.,12)
		3:
			River.basket(s,Vector3.ZERO,.214)
			for j in 8:
				var pos := Vector3(.105*cos(j),.219+.026*sin(j*4.4),.105*sin(j))
				s.clump(pos,Vector3(.084,.058,.083),Art.LEAF.lightened(.055*(j%3)),j)
				var tip := pos+Vector3(.088*sin(j),.102,.08*cos(j))
				s.triangle(pos,tip,pos+Vector3(.073,.037,.0),Color("98b653"))
	return s.finish()
