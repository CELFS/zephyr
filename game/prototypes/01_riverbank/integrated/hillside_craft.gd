extends RefCounted

const Shape := preload("shapes.gd")
const Art := preload("garden_craft.gd")
const House := preload("headlands.gd")
const Surfaces := preload("surfaces.gd")
const Paths := preload("footpaths.gd")
const Villages := preload("village_lanes.gd")
const Craft := Villages.Craft
const ROCK := Color("8c8373")
const CREAM := Color("f5e3b9")
const SLATE := Color("425663")
const RUST := Color("b45235")
const LIGHT := Color("ffd58b")


static func dwelling(parent: Node3D,paths: Paths,lane: Curve3D,j: int,tint: Color,glow: Material) -> MeshInstance3D:
	var turn := paths.doorstep(lane,j)
	var x := turn.origin+turn.basis.z*6.4
	var gate := paths.ground(Vector2(x.x,x.z))
	var root := Node3D.new()
	parent.add_child(root)
	var face := turn.basis.rotated(Vector3.UP,PI)
	root.transform = Transform3D(face,gate)
	var w := 2.23+.27*sin(j*2.43+gate.z)
	var h := 2.63+(.79 if j%3==1 else .0)
	var wall := Shape.new()
	var trim := Shape.new()
	var detail := Shape.new()
	var light := Shape.new()
	var level := paths.floor_height(root,w)
	root.set_meta(&"floor",Vector2(w,level))
	root.set_meta(&"height",h)
	var base := Vector3(0,level,-2.62)
	var dye := tint.lerp(SLATE,.17*(j%3))
	House._house(root,wall,trim,base,dye,w,h,true,paths.occupants.get(Vector2i(paths.tracks.find(lane),j),1))
	var depth := paths.foundation(root,base,w,2.155,3.09)
	wall.box(base-Vector3.UP*(depth*.5-.005),Vector3(w*2.,depth,4.31),ROCK)
	light.oval(base+Vector3(.73,1.92,2.32),Vector3(.115,.19,.115),LIGHT)
	for side: int in [-1,1]:
		var post := Vector3(side*(w+.43),.0,.24)
		trim.rod(post-Vector3.UP*1.4,post+Vector3.UP*2.54,.064,Art.OAK)
		for k in 4:
			var stone := post+Vector3.BACK*(.43*k)
			detail.clump(stone,Vector3(.29,.22,.28),ROCK.lightened(.044*k),k+side)
	var line := Vector3(-w-.43,2.34,.24)
	trim.rod(line,line+Vector3.RIGHT*(2.*w+.86),.019,Art.REED)
	for k in 4:
		var p := line+Vector3.RIGHT*(.41+.376*k)
		detail.rod(p-Vector3.UP*.19,p,.037,Art.OAK)
		detail.oval(p-Vector3.UP*.23,Vector3(.121,.163,.121),RUST if k%2 else CREAM,0,6)
	for k in 3:
		var pot := Vector3(w-.43*k,0,.13)
		detail.rod(pot-Vector3.UP*.29,pot+Vector3.UP*.37,.149,Art.CLAY,1.29,8)
		for n in 7:
			var a := Vector3.RIGHT.rotated(Vector3.UP,n*2.4)
			var stem := pot+Vector3.UP*.32
			detail.triangle(stem,stem+a*.21+Vector3.UP*.4,stem+a.cross(Vector3.UP)*.085+Vector3.UP*.12,Art.LEAF)
	wall.support(root,Surfaces.paint(Surfaces.Kind.LIME))
	trim.support(root,Surfaces.paint(Surfaces.Kind.TIMBER))
	detail.place(root).visibility_range_end = 58.
	var window := light.place(root,Vector3.ZERO,glow)
	window.visibility_range_end = 164.
	window.hide()
	return window


static func apron(root: Node3D,rise: float) -> void:
	var masonry := Shape.new()
	masonry.box(Vector3(0,-1.43,.15),Vector3(5.56,2.86,7.94),ROCK)
	var steps := maxi(1,ceili(rise/.195))
	for j in steps:
		var z := 4.12+(j+.5)*.89/steps
		var top := -rise*(j+1.)/steps
		masonry.box(Vector3(0,top-.39,z),Vector3(2.47,.78,.91/steps),ROCK.lightened(.045*(j%3)))
	for side: int in [-1,1]:
		var start := Vector3(2.64*side,.0,4.01)
		for k in 4:
			var post := start-Vector3.BACK*k*2.47
			masonry.rod(post,post+Vector3.UP*.78,.073,Art.OAK)
			if k>0:
				masonry.rod(post+Vector3.UP*.64,post+Vector3.UP*.64+Vector3.BACK*2.47,.046,Art.REED)
	masonry.support(root)


static func wheel(root: Node3D,kind: int,tint: Color) -> MeshInstance3D:
	var frame := Shape.new()
	var sail := Shape.new()
	var mill := kind==Craft.MILL
	var radius := 3.87 if mill else 1.17
	var hub := Vector3(0,5.69,2.25) if mill else Vector3(-2.31,2.83,.15)
	if mill:
		frame.rod(Vector3.DOWN*1.64,Vector3.UP*7.1,2.24,CREAM,.71,12)
		frame.rod(Vector3.UP*7.,Vector3.UP*9.14,2.07,tint,.04,12)
		frame.box(Vector3(0,1.15,2.12),Vector3(1.21,2.41,.17),Art.OAK)
		for j in 10:
			var p := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/10.)*1.97
			frame.rod(p+Vector3.UP*2.92,p+Vector3.UP*3.92,.074,Art.OAK)
			frame.rod(p+Vector3.UP*3.9,p.rotated(Vector3.UP,TAU/10.)+Vector3.UP*3.9,.052,Art.OAK)
	else:
		frame.rod(hub-Vector3.UP*3.96,hub,.092,Art.OAK)
	frame.rod(hub-Vector3.BACK*.81,hub,.138,Art.OAK)
	var count := 4 if mill else 7
	for i in count:
		var a := Vector3.UP.rotated(Vector3.BACK,TAU*i/count)
		var side := a.cross(Vector3.BACK)
		var u := a*radius
		var edge := side*radius*.214+Vector3.FORWARD*radius*.056
		sail.rod(Vector3.ZERO,u,.019*radius,Art.OAK,.77)
		sail.quad(u*.24,u*.26+edge*.64,u*.96+edge,u,CREAM if i%2==0 else tint.lightened(.26))
		for j in 6:
			var p := u*(.31+j*.127)
			sail.rod(p,p+edge*(.73+j*.055),radius*.008,Art.REED,.64,4)
	sail.rod(Vector3.ZERO,Vector3.BACK*.21,radius*.087,RUST,.7,8)
	frame.support(root)
	return sail.place(root,hub)


static func salt_terraces(root: Node3D,paths: Paths) -> PackedVector3Array:
	var pans := PackedVector3Array()
	for k in 4:
		var p := Vector3((k%2)*2.67-.93,.0,-1.4-floorf(k*.5)*2.52)
		for x in [-1.19,.0,1.19]:
			for z in [-1.11,.0,1.11]:
				var corner := root.to_global(p+Vector3(x,0,z))
				var ground := paths.ground(Vector2(corner.x,corner.z))
				p.y = maxf(p.y,ground.y-root.global_position.y)
		pans.append(p)
	return pans


static func yard(root: Node3D,kind: int,tint: Color,pans: PackedVector3Array) -> Array[MeshInstance3D]:
	var props := Shape.new()
	var stock: Array[MeshInstance3D] = []
	match kind:
		Craft.CLAY:
			props.rod(Vector3(1,-1.72,-2.),Vector3(1,.75,-2.),2.04,ROCK,.93,12)
			props.oval(Vector3(1,.69,-2.),Vector3(1.91,1.63,1.91),Art.CLAY,0,14)
			props.rod(Vector3(1,1.,-2.),Vector3(1,4.7,-2.),.57,RUST,.56,9)
			props.rod(Vector3(1,4.7,-2.),Vector3(1,4.84,-2.),.43,SLATE)
			props.oval(Vector3(1,.66,-.19),Vector3(.65,.75,.123),Color("4c3027"))
			for k in 9:
				var a := Vector3(cos(k*PI/8.),sin(k*PI/8.),0)
				props.box(Vector3(1,.59,-.12)+a*.789,Vector3(.24,.293,.21),RUST,Basis(Vector3.BACK,k*PI/8.))
		Craft.SALT:
			for k in pans.size():
				var p := pans[k]
				props.box(p-Vector3.UP*(.87+p.y*.5),Vector3(2.51,1.79+p.y,2.36),ROCK)
				for side: float in [-1.,1.]:
					props.box(p+Vector3(1.15*side,.072,0),Vector3(.1,.115,2.24),SLATE)
					props.box(p+Vector3(0,.072,1.11*side),Vector3(2.4,.115,.1),SLATE)
				props.box(p+Vector3.UP*.04,Vector3(2.21,.034,2.12),Color("80bdb5"))
				props.clump(p+Vector3(.41,.064,-.21),Vector3(.79,.41,.66),Color("efe9d4"),k)
		Craft.TEA:
			for k in 4:
				var post := Vector3((k%2)*3.65-1.1,0,-.51-floorf(k*.5)*3.18)
				props.rod(post-Vector3.UP*1.57,post+Vector3.UP*2.46,.104,Art.OAK)
			for side: int in [-1,1]:
				props.box(Vector3(.72,2.86,-2.13+side*.98),Vector3(4.69,.14,2.42),tint,Basis(Vector3.RIGHT,side*.42))
			props.rod(Vector3(.71,1.9,-.61),Vector3(.71,2.77,-.61),.039,Art.OAK)
			for k in 3:
				props.box(Vector3(.73,.46*k+.42,-1.62),Vector3(3.53,.065,1.26),Art.REED)
				props.box(Vector3(.73,.46*k+.48,-1.62),Vector3(3.2,.071,1.1),Art.LEAF)
	if kind!=Craft.MILL: props.support(root)
	var table := Shape.new()
	for j in 4:
		var board := Art.REED.darkened(.064*(j%3))
		table.box(Vector3(.0,.71,2.831+.206*j),Vector3(3.51,.094,.201),board)
	table.box(Vector3(0,.61,3.418),Vector3(3.26,.11,.059),Art.OAK)
	table.box(Vector3(0,.737,2.747),Vector3(3.51,.084,.035),Art.OAK)
	for side: int in [-1,1]:
		table.box(Vector3(side*1.4,-.27,3.14),Vector3(.13,1.99,.63),Art.OAK)
		table.box(Vector3(side*1.18,.426,3.38),Vector3(.082,.67,.084),Art.OAK,Basis(Vector3.BACK,.72*side))
		for k in 4:
			var peg := Vector3(side*1.4,.756,2.831+.206*k)
			table.rod(peg,peg+Vector3.UP*.006,.016,ROCK,.91,6)
	table.support(root,Surfaces.paint(Surfaces.Kind.TIMBER))
	for k in 6:
		var load := Shape.new()
		var p := Vector3.ZERO
		match kind:
			Craft.CLAY:
				load.rod(p,p+Vector3.UP*.29,.14,Art.CLAY,1.45,10)
				load.rod(p+Vector3.UP*.29,p+Vector3.UP*.47,.203,tint,.54,10)
				load.rod(p+Vector3.UP*.47,p+Vector3.UP*.51,.14,CREAM,1.,10)
			Craft.MILL:
				load.oval(p+Vector3.UP*.25,Vector3(.221,.317,.219),CREAM,.0,8)
				load.rod(p+Vector3.UP*.48,p+Vector3.UP*.56,.09,Art.REED,1.41)
			_:
				load.rod(p,p+Vector3.UP*.195,.173,Art.REED,1.25,10)
				load.clump(p+Vector3.UP*.216,Vector3(.21,.128,.21),Art.LEAF if kind==Craft.TEA else CREAM,k)
		var node := load.place(root,Vector3(-1.36+.54*k,.756,2.96),Surfaces.paint(Surfaces.Kind.WEAVE if kind==Craft.MILL else Surfaces.Kind.COAT))
		node.visibility_range_end = 67.
		stock.append(node)
	return stock


# The same leaf knot marks a wind-assisted load and the sail it came from.
static func wind_knot() -> Mesh:
	var tie := Shape.new()
	var green := Color("439c86")
	for side: int in [-1,1]:
		var edge := Vector3(.114*side,.064,.0)
		var fold := Vector3(.086*side,.011,.036)
		tie.triangle(Vector3.ZERO,edge,fold,green)
		tie.triangle(fold,edge,Vector3(.147*side,.021,.0),Color("a9d659"))
		tie.rod(Vector3.ZERO,edge,.008,CREAM,.39,4)
		var end := Vector3(side*.057,-.11,.013)
		tie.quad(Vector3.ZERO,Vector3.RIGHT*.04*side,end+Vector3.RIGHT*.023*side,end,green)
	tie.oval(Vector3.ZERO,Vector3(.028,.025,.023),Color("ffcb54"),0.,6)
	return tie.finish()


static func twine() -> Mesh:
	var roll := Shape.new()
	var left := Vector3.LEFT*.093
	var right := -left
	roll.rod(left,right,.076,CREAM,1.,10)
	for j in 7:
		var x := left+Vector3.RIGHT*(.018+.024*j)
		roll.rod(x,x+Vector3.RIGHT*.014,.081,Art.REED if j%3 else Color("e8bc64"),1.,9)
	for end: Vector3 in [left,right]:
		roll.rod(end,end*1.13,.089,Art.OAK,1.,9)
	return roll.finish(Surfaces.paint(Surfaces.Kind.WEAVE))


static func sling() -> Mesh:
	var tray := Shape.new()
	for i in 9:
		var x := (i-4)*.061
		tray.box(Vector3(x,-.019,0),Vector3(.06,.024,.48),CREAM if i%2 else Art.REED)
	for side: int in [-1,1]:
		var handle := Vector3(.323*side,.207,0)
		tray.rod(handle+Vector3.FORWARD*.135,handle+Vector3.BACK*.135,.022,Art.OAK,1.,8)
		for end: int in [-1,1]:
			var corner := Vector3(.266*side,.0,.218*end)
			tray.rod(corner,handle+Vector3.BACK*.113*end,.015,Art.REED,1.,6)
			if side==1: tray.rod(corner,corner*Vector3(-1,1,1),.018,RUST,1.,6)
			var wrap := handle+Vector3.BACK*.101*end
			tray.rod(wrap,wrap+Vector3.BACK*.024*end,.026,CREAM,1.,7)
	return tray.finish(Surfaces.paint(Surfaces.Kind.WEAVE))


static func linen() -> Mesh:
	var cloth := Shape.new()
	for side: int in [-1,1]:
		cloth.box(Vector3(.115*side,-.012,0),Vector3(.024,.062,.032),Art.OAK)
	for i in 10:
		var x := (i-4.5)*.032
		var z := sin(i*1.47)*.009
		var edge := Color("388779") if i in [1,8] else CREAM
		cloth.box(Vector3(x,-.19,z),Vector3(.033,.38,.012),edge)
		cloth.box(Vector3(x,-.337,z),Vector3(.033,.022,.016),RUST if i%2 else Art.REED)
		cloth.rod(Vector3(x,-.38,z),Vector3(x,-.406-.006*cos(i),z),.006,edge,.7,4)
	return cloth.finish(Surfaces.paint(Surfaces.Kind.WEAVE))
