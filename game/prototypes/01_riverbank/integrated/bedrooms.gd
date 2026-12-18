extends RefCounted

const Shape := preload("shapes.gd")
const OAK := Color("78442b")
const PINE := Color("bf8654")
const LINEN := Color("fff0cd")
const PLASTER := Color("f4dfbb")
const TOP := -1.46
const BASE := 1.03

class Bed:
	var frame: Transform3D
	var path := PackedVector3Array()
	var blanket: MeshInstance3D
	var height := .0

	func cover(amount: float,breath: float) -> void:
		blanket.scale.y = .15+.85*amount+.018*amount*breath
		blanket.scale.z = .26+.74*amount
		blanket.position = frame*Vector3(0,.218,-.89+.64*blanket.scale.z)


static func storey(wall: Shape,wood: Shape,p: Vector3,w: float,h: float,dye: Color,count: int) -> void:
	var floor_p := p+Vector3.UP*h
	wall.box(floor_p+Vector3.UP*2.36,Vector3(2*w,.1,4.3),OAK)
	for side: int in [-1,1]:
		wall.box(floor_p+Vector3(side*w,1.18,0),Vector3(.13,2.36,4.3),PLASTER)
		wood.box(floor_p+Vector3(side*(w+.02),0,0),Vector3(.2,.19,4.46),OAK)
		wood.box(floor_p+Vector3(side*(w+.34)*.5,0,0),Vector3(w-.34,.1,4.21),PINE)
		var face := floor_p+Vector3.BACK*2.1*side
		wood.box(face,Vector3(2.*w+.39,.16,.28),OAK)
		wall.box(face+Vector3.UP*.37,Vector3(w*2.,.74,.13),PLASTER)
		wall.box(face+Vector3.UP*2.06,Vector3(w*2.,.6,.13),PLASTER)
		for j in 3:
			var x := (j-1)*w*.5
			var half := w*.49
			var width := .97 if j==1 else minf(.94,half-.12)
			var mid := face+Vector3(x,1.25,0)
			if j==1:
				wall.box(mid,Vector3(2.*(w*.53-width*.5),1.02,.13),PLASTER)
				continue
			x = (-1. if j==0 else 1.)*w*.53
			var end := signf(x)*w
			var outer := x+signf(x)*width*.5
			wall.box(face+Vector3((end+outer)*.5,1.25,0),Vector3(absf(end-outer),1.02,.13),PLASTER)
			for k: int in [-1,1]:
				wood.box(face+Vector3(x,1.25+k*.53,0),Vector3(width+.21,.09,.28),dye)
				wood.box(face+Vector3(x+k*width*.5,1.25,0),Vector3(.076,1.11,.18),OAK)
				wood.box(face+Vector3(x+k*(width*.5+.14),1.25,side*.104),Vector3(.21,.96,.053),dye.lightened(.09))
		if count>2 and side==1:
			wood.box(face+Vector3(0,.03,.41),Vector3(w*2.+.32,.094,.85),dye,Basis(Vector3.RIGHT,.14))
	for z in [Vector2(-2.1,TOP),Vector2(BASE,2.1)]:
		wood.box(floor_p+Vector3(0,0,(z.x+z.y)*.5),Vector3(.68,.1,z.y-z.x),PINE)
	var steps := ceili(h/.18)
	for k in steps:
		var y := h*(k+1.)/steps
		wood.box(p+Vector3(0,y-.045,lerpf(BASE,TOP,(k+.5)/steps)),Vector3(.69,.09,(BASE-TOP)/steps+.016),PINE)
	for side: int in [-1,1]:
		var a := p+Vector3(side*.34,.0,BASE)
		var b := p+Vector3(side*.34,h,TOP)
		wood.rod(a,b,.061,OAK,1.,6)
		wood.rod(a+Vector3.UP*.86,b+Vector3.UP*.86,.033,OAK)
		for j in 5:
			var post := a.lerp(b,j*.25)
			wood.rod(post,post+Vector3.UP*.86,.025,PINE)
		wood.rod(b+Vector3.UP*.76,floor_p+Vector3(side*.34,.76,BASE),.033,OAK)
		for k in 4:
			var rail := floor_p+Vector3(side*.34,0,lerpf(TOP,BASE,k/3.))
			wood.rod(rail,rail+Vector3.UP*.76,.028,OAK)


static func furnish(root: Node3D,w: float,h: float,count: int,dye: Color) -> Array[Bed]:
	var beds: Array[Bed] = []
	var wood := Shape.new()
	var cloth := Shape.new()
	var upstairs := mini(4,count)
	for i in count:
		var bed := Bed.new()
		beds.append(bed)
		var side := -1. if i%2==0 else 1.
		var cover := dye.lerp([Color("476e78"),Color("c5683c"),Color("768348"),LINEN][i%4],.52)
		bed.path.append(Vector3(.0,.03,1.61))
		if count==1 or i>=upstairs:
			var x := -w+(.71 if count>1 else 1.18)
			if count==1:
				bed.frame = Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(x,.03,-1.49))
				wood.box(Vector3(x,.98,-.88),Vector3(2.26,1.96,.068),PINE)
				bed.path.append(Vector3(.62,.03,.14))
				bed.path.append(Vector3(x+1.32,.03,-1.45))
			else:
				bed.frame = Transform3D(Basis(Vector3.UP,PI),Vector3(x,.03,-1.06))
				wood.box(Vector3(x+.62,1.,-1.56),Vector3(.081,2.,1.),PINE)
				wood.box(Vector3(x,1.,.0),Vector3(1.32,2.,.06),PINE)
				bed.path.append(Vector3(-.86,.03,1.32))
				bed.path.append(Vector3(-1.15,.03,-.53))
		else:
			var split := i>=2 or i+2<upstairs
			var z := (.98 if i>=2 else -.98) if split else (-.86 if side<0 else .79)
			var mid := side*(w-.49)
			var floor_y := h+.05
			bed.height = h
			bed.frame = Transform3D(Basis(Vector3.UP,PI if z<0 else .0),Vector3(mid,floor_y,z))
			bed.path.append(Vector3(0,.03,BASE+.11))
			bed.path.append(Vector3(0,floor_y,TOP))
			bed.path.append(Vector3(0,floor_y,-1.76))
			bed.path.append(Vector3(side*.685,floor_y,-1.77))
			bed.path.append(Vector3(side*.685,floor_y,z))
			var from := .0 if split and i>=2 else -2.05
			var to := .0 if split and i<2 else 2.05
			for pair: Vector2 in [Vector2(from,z-.41),Vector2(z+.41,to)]:
				wood.box(Vector3(side*1.025,floor_y+1.13,(pair.x+pair.y)*.5),Vector3(.062,2.26,pair.y-pair.x),PLASTER)
			wood.box(Vector3(side*1.025,floor_y+2.09,z),Vector3(.085,.37,.83),OAK)
			if split and i>=2:
				wood.box(Vector3(side*(w+1.025)*.5,floor_y+1.13,0),Vector3(w-1.025,2.26,.067),PLASTER)
			if not split:
				wood.box(Vector3(mid,floor_y+.31,-z),Vector3(.58,.62,.82),PINE)
				cloth.oval(Vector3(mid,floor_y+.68,-z),Vector3(.21,.086,.24),cover)
		var f := bed.frame
		# Stop at the bedside. The seated pose carries the hips onto the quilt.
		var bedside := Vector3(-side*.51,0,0) if count>1 else Vector3(.92,0,0)
		bed.path.append(f.origin+bedside)
		wood.box(f*(Vector3.UP*.079),Vector3(.73,.158,1.87),OAK,f.basis)
		cloth.box(f*(Vector3.UP*.181),Vector3(.706,.085,1.83),LINEN,f.basis)
		cloth.oval(f*Vector3(0,.269,.698),Vector3(.205,.079,.296) if count==1 else Vector3(.296,.079,.205),LINEN.lerp(cover,.19))
		var quilt := Shape.new()
		for j in 10:
			var shade := cover.lerp(LINEN,.12 if j%4 else .56)
			for k in 8:
				var a := PI*k/8.
				var b := PI*(k+1)/8.
				var p := Vector3(.358*cos(a),.476*sin(a),j*.132-.66)
				var q := Vector3(.358*cos(b),.476*sin(b),p.z)
				var edge := Vector3.BACK*.133
				quilt.quad(p,q,q+edge,p+edge,shade.lightened(.04*(k%2)))
		bed.blanket = quilt.place(root)
		bed.blanket.basis = f.basis
		bed.cover(.0,.0)
	wood.support(root)
	cloth.place(root).visibility_range_end = 37.
	return beds
