extends RefCounted

const Shapes := preload("shapes.gd")
const Surfaces := preload("surfaces.gd")
const OAK := Color("825031")
const REED := Color("e0b66e")
const INK := Color("293e48")
const LINEN := Color("fff1c3")
const LEAF := Color("638342")
const CLAY := Color("c46a44")
const TONES := [Color("ed7958"),Color("70afca"),Color("f4b53d"),Color("956ebf"),Color("e9678b"),Color("70b698")]
const HUB := Vector3(0,.53,.042)


static func letter() -> Mesh:
	var fold := Shapes.new()
	fold.box(Vector3(0,.022,0),Vector3(.286,.043,.191),LINEN)
	for side: int in [-1,1]:
		fold.triangle(Vector3(.145*side,.045,-.096),Vector3(.145*side,.045,.096),Vector3(0,.058,0),Color("e8cf99"))
		fold.rod(Vector3(.14*side,.046,-.095),Vector3(0,.062,.04),.006,INK)
	fold.triangle(Vector3(-.145,.047,-.096),Vector3(.145,.047,-.096),Vector3(0,.062,.04),LINEN)
	fold.rod(Vector3.UP*.059,Vector3.UP*.074,.033,CLAY,1.,10)
	for k in 5:
		var petal := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/5.)*.018
		fold.oval(Vector3.UP*.076+petal,Vector3(.009,.004,.009),LINEN,0,5)
	return fold.finish()


static func spindle() -> Mesh:
	var stick := Shapes.new()
	stick.rod(Vector3.ZERO,Vector3.UP*.555,.015,OAK,.84,7)
	stick.rod(HUB-Vector3.BACK*.076,HUB+Vector3.BACK*.076,.014,INK,1.,7)
	for k in 8:
		var p := Vector3.UP*(.044+k*.016)
		stick.rod(p,p+Vector3.UP*.016,.021,LINEN if k%2 else CLAY,1.,7)
	stick.oval(HUB+Vector3.BACK*.067,Vector3.ONE*.029,REED)
	return stick.finish()


static func wheel(tone: Color) -> Mesh:
	var paper := Shapes.new()
	for k in 6:
		var root := Vector3.RIGHT.rotated(Vector3.BACK,k*TAU/6.)
		var tip := root*.213
		var side := root.cross(Vector3.BACK)
		var fold := tip+side*.12
		var curl := tip*.56+side*.063+Vector3.BACK*.065
		var color := tone if k%2 else LINEN
		paper.triangle(Vector3.ZERO,tip,fold,color.darkened(.16))
		paper.triangle(fold,curl,Vector3.BACK*.039,color)
		paper.triangle(fold,Vector3.BACK*.039,Vector3.ZERO,color.lightened(.14))
		paper.rod(tip,fold,.005,REED,1.,4)
	return paper.finish()


static func shelf(parent: Node3D,tint: Color) -> void:
	var bench := Shapes.new()
	for j in 5:
		bench.box(Vector3(0,.751,(j-2)*.133),Vector3(1.95,.076,.127),OAK.lightened(.057*(j%3)))
	for side: int in [-1,1]:
		for foot: int in [-1,1]:
			var top := Vector3(side*.83,.74,foot*.243)
			bench.rod(top,top-Vector3.UP*1.17,.047,OAK,1.11,7)
		bench.box(Vector3(.82*side,.56,0),Vector3(.088,.091,.641),REED)
	bench.box(Vector3(0,.38,0),Vector3(1.79,.055,.59),OAK)
	bench.support(parent,Surfaces.paint(Surfaces.Kind.TIMBER))
	var things := Shapes.new()
	for j in 4:
		var foot := Vector3(-.62+j*.331,.412,.022)
		things.rod(foot,foot+Vector3.UP*.196,.088,CLAY.lightened(.067*j),1.36,10)
		things.rod(foot+Vector3.UP*.171,foot+Vector3.UP*.212,.13,LINEN if j%2 else tint,1.,10)
		things.rod(foot+Vector3.UP*.211,foot+Vector3.UP*.216,.109,OAK,1.,10)
	for k in 6:
		things.box(Vector3(.4+.069*k,.417,.0),Vector3(.064,.021,.446),REED.lightened(.047*(k%2)))
	for side: int in [-1,1]:
		things.box(Vector3(.57,.437,.226*side),Vector3(.43,.043,.022),tint)
	var pot := Vector3(-.687,.791,0)
	things.rod(pot,pot+Vector3.UP*.234,.164,CLAY,1.31,14)
	for j in 3:
		var rim := pot+Vector3.UP*(.171+j*.026)
		things.rod(rim,rim+Vector3.UP*.021,.223,tint if j==1 else LINEN,1.,14)
	things.rod(pot+Vector3.UP*.237,pot+Vector3.UP*.248,.198,Color("493725"),1.,14)
	var post := Vector3(-.901,0,.29)
	things.rod(post,post+Vector3.UP*1.842,.035,OAK,1.,7)
	var hut := post+Vector3.UP*1.67
	things.box(hut,Vector3(.29,.325,.27),REED)
	things.rod(hut-Vector3.BACK*.136,hut-Vector3.BACK*.142,.061,INK,1.,11)
	things.rod(hut+Vector3(0,-.095,-.135),hut+Vector3(0,-.095,-.295),.012,OAK)
	for side: int in [-1,1]:
		things.box(hut+Vector3(.103*side,.213,0),Vector3(.277,.035,.366),tint,Basis(Vector3.BACK,-side*.51))
	things.triangle(hut+Vector3(-.15,.155,-.133),hut+Vector3(.15,.155,-.133),hut+Vector3(0,.27,-.133),REED)
	things.place(parent).visibility_range_end = 62.


static func flowers(tone: Color) -> Mesh:
	var bush := Shapes.new()
	for k in 13:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,k*2.4)
		var root := axis*.039*sqrt(k)
		var top := root+axis*.134+Vector3.UP*(.34+.142*cos(k*2.68))
		bush.rod(root,top,.009,LEAF,.49,4)
		for j in 3:
			var p := root.lerp(top,.32+.19*j)
			var d := axis.rotated(Vector3.UP,j*2.4)*.156
			var spread := d.cross(Vector3.UP)*.26
			bush.quad(p,p+d*.42+spread,p+d+Vector3.UP*.057,p+d*.42-spread,LEAF.lightened(.09*j))
		for j in 7:
			var ray := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/7.)
			var edge := ray.cross(Vector3.UP)*.021
			var tip := top+ray*.076+Vector3.UP*(.014+.019*cos(j))
			bush.quad(top,top+ray*.047-edge,tip,top+ray*.047+edge,tone.lightened(.075*(j%3)))
		bush.oval(top,Vector3(.025,.021,.025),REED,0,6)
	return bush.finish()


static func bird(parent: Node3D,tone: Color) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	var dove := Shapes.new()
	dove.oval(Vector3.ZERO,Vector3(.102,.113,.217),Color("9baeb4"),.14)
	dove.oval(Vector3(0,.044,-.067),Vector3(.101,.129,.103),tone.darkened(.34))
	dove.oval(Vector3(0,.113,-.129),Vector3(.078,.086,.083),INK)
	dove.rod(Vector3(0,.123,-.19),Vector3(0,.099,-.271),.022,REED,.13)
	for i in 7:
		var p := Vector3(.017*(i-3),-.015,.14)
		dove.rod(p,p+Vector3(.012*(i-3),-.033,.186),.02,INK if i%2 else LINEN,.61)
	for side: int in [-1,1]:
		dove.oval(Vector3(.066*side,.131,-.166),Vector3.ONE*.013,REED,0,6)
		dove.oval(Vector3(.074*side,.131,-.17),Vector3.ONE*.008,INK,0,5)
		dove.rod(Vector3(side*.041,-.058,0),Vector3(side*.043,-.129,0),.009,CLAY)
		var wing := Shapes.new()
		var elbow := Vector3(side*.206,.052,-.067)
		wing.quad(Vector3.FORWARD*.117,elbow,elbow+Vector3.BACK*.2,Vector3.BACK*.112,Color("bdc7c2"))
		for j in 10:
			var base := elbow+Vector3.BACK*(j*.021)
			var tip := base+Vector3(side*(.259-.014*j),-.032,.036+j*.009)
			wing.rod(base,tip,.022,INK if j<4 else Color("879ba5"),.58)
			wing.rod(base.lerp(tip,.24),base.lerp(tip,.42),.022,LINEN,.84)
		wing.place(pivot,Vector3(.059*side,0,0))
	dove.place(pivot)
	pivot.hide()
	return pivot
