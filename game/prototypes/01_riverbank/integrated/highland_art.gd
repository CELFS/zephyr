extends RefCounted

const Shape := preload("shapes.gd")
const Paths := preload("footpaths.gd")
const WOOD := Color("82503c")
const INK := Color("384947")
const STRAW := Color("e4b765")
const PAPER := Color("fff1cf")
const STONE := Color("897966")
const MOSS := Color("859654")


static func launch(parent: Node3D,dye: Color) -> void:
	var s := Shape.new()
	for j in 13:
		var a := j*TAU/13.
		var b := (j+1)*TAU/13.
		var v := Vector3(cos(a),0,sin(a))
		var w := Vector3(cos(b),0,sin(b))
		s.quad(v*1.28+Vector3.UP*.13,w*1.28+Vector3.UP*.13,w*1.06+Vector3.DOWN*.49,v*1.06+Vector3.DOWN*.49,WOOD.lightened(.035*(j%3)))
		s.rod(v*1.25+Vector3.UP*.14,w*1.25+Vector3.UP*.14,.061,STRAW)
		if j%3==0:
			s.rod(v*1.24,v*1.89+Vector3.UP*2.2,.031,WOOD)
		s.triangle(Vector3.UP*.1,v*1.28+Vector3.UP*.1,w*1.28+Vector3.UP*.1,INK)
	s.rod(Vector3.DOWN*.43,Vector3.UP*3.94,.065,WOOD)
	for side: float in [-1.,1.]:
		for k in 10:
			var u := k*.1
			var a := Vector3(side*(.26+u*3.66),3.71-1.47*u*u,-1.6+1.4*u*u)
			u += .1
			var b := Vector3(side*(.26+u*3.66),3.71-1.47*u*u,-1.6+1.4*u*u)
			var hem := Vector3(0,-.34,2.94)
			var mid := Vector3(0,.29,1.18)
			var c := dye if k%4<2 else PAPER
			s.quad(a,b,b+mid,a+mid,c)
			s.quad(a+mid,b+mid,b+hem,a+hem,c.darkened(.11))
			s.rod(a,b,.041,WOOD)
			s.rod(a+hem,b+hem,.036,STRAW)
			if k%2==1:
				s.triangle(b+hem,a+hem,a+hem+Vector3(side*.16,-.56,.27),dye)
		s.rod(Vector3(0,3.8,-1.6),Vector3(side*.26,3.71,-1.6),.04,WOOD)
		s.rod(Vector3(side*.68,0,.8),Vector3(side*.91,1.12,2.56),.044,WOOD)
		s.triangle(Vector3(0,.55,1.2),Vector3(side*.91,1.12,2.56),Vector3(0,1.67,2.37),dye)
	s.rod(Vector3(0,3.85,-1.6),Vector3(0,3.38,1.45),.055,WOOD)
	s.place(parent)


static func dock(parent: Node3D,dye: Color) -> void:
	var s := Shape.new()
	for side: float in [-1.,1.]:
		var p := Vector3(side*1.46,0,0)
		s.rod(p+Vector3.DOWN*1.4,p+Vector3.UP*3.47,.086,WOOD)
		s.oval(p+Vector3.UP*3.21,Vector3(.16,.25,.16),STRAW)
		s.rod(p,p+Vector3.UP*.97,.12,INK)
	for k in 9:
		var x := (k-4)*.34
		s.box(Vector3(x,.72,0),Vector3(.332,.09,.74),WOOD.lightened(.05*(k%3)))
		s.triangle(Vector3(x-.17,2.87,0),Vector3(x+.17,2.87,0),Vector3(x,2.45+.14*sin(k),.06),PAPER if k%2 else dye)
	s.rod(Vector3(-1.5,2.91,0),Vector3(1.5,2.91,0),.05,WOOD)
	var counter := s.place(parent)
	counter.visibility_range_end = 184.
	counter.create_trimesh_collision()


const BED := Vector3(4.44,0,-2.18)
const ROW_STEP := .76


static func garden(root: Node3D,dye: Color) -> MeshInstance3D:
	var border := Shape.new()
	var plants := Shape.new()
	for row in 2:
		var z := (row-.5)*.58
		border.box(BED+Vector3(0,.066,z),Vector3(3.08,.19,.52),Color("704632"))
		for j in 8:
			var seed := j+row*8
			var foot := Vector3((j-3.5)*ROW_STEP*.5,0,z+.041*sin(seed*3.7))
			var bud := foot+Vector3(.047*cos(seed),.38+.085*sin(seed*2.1),.026)
			plants.rod(foot,bud,.022,MOSS)
			for n in 5:
				var axis := Vector3.RIGHT.rotated(Vector3.UP,n*2.4+seed)
				var side := axis.cross(Vector3.UP)*.057
				var base := foot.lerp(bud,.13*n)
				var mid := base+axis*.092+Vector3.UP*.11
				plants.quad(base,mid+side,base+axis*.19+Vector3.UP*.14,mid-side,MOSS.darkened(n*.08))
			plants.clump(bud,Vector3(.072,.096,.072),dye.lerp(PAPER,.18),seed)
	for side: int in [-1,1]:
		border.box(BED+Vector3(0,.09,side*.59),Vector3(3.22,.22,.075),WOOD)
		border.box(BED+Vector3(side*1.57,.09,0),Vector3(.08,.22,1.12),WOOD)
	border.support(root)
	return plants.place(root,BED+Vector3.UP*.15)


static func frontage(j: int) -> Transform3D:
	var turn := Basis(Vector3.UP,-.94+j*.72+.11*cos(j*5.))
	return Transform3D(turn,turn*Vector3(0,0,-9.4-1.41*cos(j*1.7)))


static func village(root: Node3D,kind: int,dye: Color,paths: Paths) -> void:
	var s := Shape.new()
	var trim := Shape.new()
	for j in 4:
		var frame := frontage(j)
		var turn := frame.basis
		var p := frame.origin
		var w := 1.83+.42*sin(j*3.9)
		var h := 2.64+.31*cos(j)
		s.box(p,Vector3(w*2,.22,3.68),STONE,turn)
		if kind==2:
			trim.box(p+Vector3.UP*2.19-turn.z*.84,Vector3(2.61,.085,.09),WOOD,turn)
			for side: int in [-1,1]:
				var end := p+turn.x*side*1.23+Vector3.UP*2.19
				trim.rod(end-turn.z*1.68,end-turn.z*.84,.044,WOOD)
		for side: float in [-1.,1.]:
			var beam := turn.x*w*side
			for z: float in [-1.63,1.63]:
				var foot := p+beam+turn.z*z
				s.rod(foot-Vector3.UP*.31,foot+Vector3.UP*h,.11,WOOD)
			s.box(p+beam+Vector3.UP*.57,Vector3(.16,1.12,3.35),PAPER,turn)
			var apex := p+Vector3.UP*(h+1.04)
			var lip := p+beam*1.26+Vector3.UP*(h-.09)
			var eave := turn.z*2.41
			s.quad(apex-eave,apex+eave,lip+eave,lip-eave,dye.darkened(.08*j))
			for k in 11:
				var v := eave*(k*.2-1.)
				trim.rod(apex+v,lip+v,.038,STRAW if kind==1 else INK)
		s.box(p-turn.z*1.68+Vector3.UP*1.24,Vector3(w*2,2.48,.16),PAPER,turn)
		s.box(p+turn.z*1.67+Vector3.UP*2.17,Vector3(w*2,.23,.17),WOOD,turn)
		for k in 4:
			var shelf := p+turn.x*(k-1.5)*.61-turn.z*.84
			trim.box(shelf+Vector3.UP*.48,Vector3(.59,.79,.51),WOOD,turn)
			match kind:
				0:
					trim.oval(shelf+Vector3.UP*1.08,Vector3(.23,.26,.23),dye)
					trim.rod(shelf+Vector3.UP*1.24,shelf+Vector3.UP*1.4,.13,INK)
				1:
					for n in 3:
						trim.rod(shelf+Vector3.UP*(.87+n*.18),shelf+Vector3.UP*(1.02+n*.18),.25,STRAW.darkened(n*.09),.91,7)
				2:
					trim.box(shelf+Vector3.UP*.97,Vector3(.54,.21,.41),PAPER,turn)
					trim.box(shelf+Vector3.UP*1.75,Vector3(.44,.85,.022),PAPER.lerp(dye,k*.19),turn)
	s.place(root).create_trimesh_collision()
	trim.place(root).visibility_range_end = 68.
	var wild := Shape.new()
	for k in 96:
		var a := k*2.39996
		var offset := Vector3(cos(a),0,sin(a))*(16.+fposmod(k*7.1,25.))
		var q := root.to_global(offset)
		if paths.overlaps_trail(q,2.83 if kind==0 else 1.56): continue
		var p := root.to_local(paths.ground(Vector2(q.x,q.z)))
		if kind==0:
			var size := 1.2+1.04*cos(a*3.)
			wild.clump(p,Vector3(size,size*1.7,size),STONE.lerp(dye,.28),a)
		elif kind==1:
			wild.clump(p,Vector3(.85,.88,.96),MOSS,a)
			for n in 6:
				wild.clump(p+Vector3(.61*cos(n),.62,.61*sin(n)),Vector3.ONE*.23,STRAW,n)
		else:
			var tip := p+Vector3(.36*cos(a),4.3+2.*sin(a),.41*sin(a))
			wild.rod(p-Vector3.UP*.34,tip,.092,MOSS,.54)
			for n in 4:
				var v := tip-Vector3.UP*.53*n
				var blade := Vector3(cos(a+n),.23,sin(a+n))
				wild.triangle(v,v+blade*.74+Vector3.UP*.32,v+blade*1.68,Color("438072"))
	wild.place(root).visibility_range_end = 153.
	if kind==0:
		var arch := Shape.new()
		for n in 13:
			var a := PI*(n+.5)/13.
			arch.box(Vector3(5.6*cos(a),5.6*sin(a),12.),Vector3(2.44,1.5,2.8+.29*cos(n)),STONE.lightened(.04*(n%3)),Basis(Vector3.BACK,a))
		# Centre the opening on the actual approach, clear of both stone feet.
		var lane := paths.upland[kind]
		var entry := root.to_local(lane.sample_baked(lane.get_baked_length()-13.))
		arch.place(root,Vector3(entry.x,0,0)).create_trimesh_collision()


# The same axle supports three different ways of catching the air.
static func workshop(root: Node3D,craft: int,dye: Color) -> Array[MeshInstance3D]:
	var rack := Shape.new()
	var spindles: Array[MeshInstance3D] = []
	for j in 5:
		var at := Vector3(-6.1+.49*cos(j),2.23+.22*sin(j*2.),1.54*j-2.46)
		var spindle := Shape.new()
		match craft:
			2:
				rack.rod(at-Vector3.UP*2.7,at,.094,WOOD)
				rack.rod(at,at+Vector3.RIGHT*1.24,.065,STRAW)
				at += Vector3.RIGHT*1.12
				spindle.rod(Vector3.ZERO,Vector3.DOWN*.81,.014,INK)
				spindle.oval(Vector3.DOWN*.94,Vector3(.24,.32,.24),dye.lightened(j*.065))
				spindle.rod(Vector3.DOWN*1.12,Vector3.DOWN*1.38,.098,INK)
				spindle.triangle(Vector3(0,-1.27,0),Vector3(.31,-1.63,0),Vector3(-.14,-1.79,0),PAPER)
			0:
				rack.rod(at-Vector3.UP*2.7,at,.063,WOOD)
				at.x += .14
				for k in 6:
					var v := Vector3.UP.rotated(Vector3.RIGHT,k*PI/3.)
					var edge := v.cross(Vector3.RIGHT)
					spindle.quad(Vector3.ZERO,v*.42+edge*.24,v*.74,v*.51-edge*.14,dye if k%2 else PAPER)
					spindle.rod(Vector3.ZERO,v*.74,.021,WOOD)
				spindle.oval(Vector3.ZERO,Vector3.ONE*.112,INK)
			3:
				rack.rod(at-Vector3.UP*2.7,at,.071,WOOD)
				rack.rod(at-Vector3.BACK*.63,at+Vector3.BACK*.63,.042,WOOD)
				at.x += .06
				for k in 9:
					var a := Vector3(sin(k*.57)*.11,-.17*k,0)
					var b := Vector3(sin((k+1)*.57)*.11,-.17*(k+1),0)
					var h := Vector3.BACK*.56
					spindle.quad(a-h,a+h,b+h,b-h,PAPER.lerp(dye,.48 if k==7 else .04*j))
		spindles.append(spindle.place(root,at))
	var frame := rack.place(root)
	frame.visibility_range_end = 112.
	frame.create_trimesh_collision()
	return spindles
