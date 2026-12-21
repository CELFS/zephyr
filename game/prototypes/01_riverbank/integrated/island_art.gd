extends RefCounted

const Country := preload("../flight/hill_country.gd")
const Isles := Country.Isles
const Shape := preload("shapes.gd")
const Paint := preload("surfaces.gd")
const INK := Color("354959")
const GOLD := Color("ffbf45")
const MILK := Color("fff1c7")
const WOOD := Color("98603d")
const WATER := Color("68d8db")
const RED := Color("dc5237")
const FORKS := [Vector3(0,17.7,-6),Vector3(-3,16.3,0),Vector3(3,16.3,0)]
const POT := Vector3(-4.5,14.8,6)


static func point(q: Vector2,y: float) -> Vector3:
	return Vector3(q.x,y,q.y)


static func origin(i: int) -> Vector3:
	return point(Isles.CENTRES[i],Country.SEA)


static func bed(j: int) -> Vector3:
	return POT+Vector3.RIGHT*(3.*j)


static func island(parent: Node3D,terrain: StaticBody3D,i: int) -> Node3D:
	var base := Node3D.new()
	base.name = Isles.NAMES[i]
	parent.add_child(base)
	base.position = origin(i)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rock: Color = [Color("536370"),Color("e4c478"),Color("c16041")][i]
	var grass: Color = [Color("8c9951"),Color("a3b656"),Color("b3ae5e")][i]
	var n := Isles.RADIUS+1
	for z in n:
		for x in n:
			var q := Vector2(x*2,z*2)-Vector2.ONE*Isles.RADIUS
			var h := Isles.height(i,q)
			var cap := smoothstep(2.4,3.3,h) if i==Isles.Isle.MOON else smoothstep(12.,15.,h)
			var strata := sin(q.x*.31+sin(q.y*.47))*.57+sin(q.y*.16-q.x*.11)*.43
			var tint := rock.lerp(grass,cap).lightened(.07*sin(x*7.9+z*3.1))
			if i==Isles.Isle.GATES:
				tint = tint.lerp(Color("8d9555"),.34*smoothstep(.21,.88,strata)*smoothstep(3.,9.,h))
			elif i==Isles.Isle.MOON:
				var dune := smoothstep(.46,1.86,h)*(1.-cap)
				tint = tint.lerp(Color("f7ddad"),dune*(.37+.27*strata))
			tint = tint.darkened(.26*(1.-smoothstep(.13,1.13,h+.17*strata)))
			if i==Isles.Isle.OCHRE: tint = tint.lerp(Color("fac27a"),.52*pow(absf(sin(h*1.16)),6.))
			tint = tint.lerp(Color("306a72"),.62*(1.-smoothstep(-1.2,.67,h)))
			surface.set_color(tint)
			surface.add_vertex(point(q,h))
			if x>0 and z>0:
				var k := z*n+x
				for j: int in [k-n-1,k-n,k,k-n-1,k,k-1]: surface.add_index(j)
	surface.generate_normals()
	var ground := MeshInstance3D.new()
	ground.mesh = surface.commit()
	ground.material_override = Paint.paint(Paint.Kind.STONE)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(ground)
	# Seeds and spray identify soil by the terrain body. Rock arches stay separate.
	var collision := CollisionShape3D.new()
	collision.shape = ground.mesh.create_trimesh_shape()
	terrain.add_child(collision)
	collision.global_transform = ground.global_transform
	var high := Shape.new()
	var details := Shape.new()
	match i:
		Isles.Isle.GATES: _arches(high,details)
		Isles.Isle.MOON: _dunes(high,details)
		Isles.Isle.OCHRE: _steps(high,details)
	high.support(base,Paint.paint(Paint.Kind.STONE))
	var fringe := details.place(base,Vector3.ZERO,Paint.paint(Paint.Kind.VERGE))
	fringe.name = "Fringe"
	fringe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fringe.visibility_range_end = 106.
	return base


static func _arches(rock: Shape,s: Shape) -> void:
	for p: Vector2 in Isles.GATES:
		var foot := point(p,.0)
		for side: int in [-1,1]:
			for k in 5:
				var a := foot+Vector3(side*(6.52+1.13*k),-2.,.7*sin(k*2.2))
				var b := a+Vector3(-side*.68,9.7+1.54*k+sin(k*5.),.44)
				rock.rod(a,b,1.53,INK.lightened(.033*k),.89,7)
				rock.rod(b,b+Vector3.UP*.32,1.36,Color("85904b"),.97,7)
			var peg := foot+Vector3(side*4.74,4.2,-1.14)
			s.rod(peg,peg+Vector3.LEFT*side*.8,.05,WOOD)
			s.quad(peg,peg+Vector3.LEFT*side*.79,peg+Vector3(-side*.53,-1.24,.14),peg+Vector3(0,-1.,0),GOLD)
		for j in 11:
			var x := j-5
			var a := foot+Vector3(x,6.9-.087*x*x,0)
			rock.rod(a,a+Vector3(.2,2.29+.38*cos(j*4.),.13),1.13,INK.lightened(.073*(j%3)),1.14,7)
			for k in 3:
				var b := a+Vector3(.53*sin(k*2.),.73,-1.)
				s.rod(b,b+Vector3(.16,-.58-.63*sin(j+k),-.24),.084,Color("93a642"),.21)


static func _dunes(rock: Shape,s: Shape) -> void:
	for k in 28:
		var q := Vector2(35.*sin(k*2.4),-24.+8.*cos(k*1.07))
		var p := point(q,Isles.height(Isles.Isle.MOON,q)-.46)
		if p.y<.5: continue
		rock.clump(p,Vector3(1.6,1.48+.53*cos(k),1.28),Color("c89767"),k)
		if Isles.sand(q)<3.05 or Isles.reserved(q+Isles.CENTRES[Isles.Isle.MOON],1.): continue
		var stem := p+Vector3(1.,3.7+1.52*sin(k*2.),-.41)
		s.rod(p,stem,.18,WOOD,.54,7)
		for j in 7:
			var ray := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/7.+k)
			var side := ray.cross(Vector3.UP)*.4
			var mid := stem+ray*1.21+Vector3.UP*.44
			var tip := stem+ray*2.32-Vector3.UP*.57
			var leaf := Color("64904d").lightened(.06*(j%4))
			# The outer pinnae droop while the crown keeps a firm midrib.
			s.triangle(stem,mid+side*.42,mid-side*.42,leaf)
			for n in 5:
				var t := n*.2
				var root := mid.lerp(tip,t)+Vector3.UP*.19*sin(t*PI)
				var end := mid.lerp(tip,t+.2)+Vector3.UP*.19*sin((t+.2)*PI)
				for half: int in [-1,1]:
					var offset := side*half*(1.-t*.73)
					var edge := root+offset-Vector3.UP*(.19+.061*sin(n+j))
					s.triangle(root,edge,end,leaf.darkened(.09+.07*half))
					s.triangle(end,edge,edge+ray*.179,leaf.darkened(.21))
	for j in 84:
		var q := Vector2(33.*sin(j*7.15),-14.+12.*sin(j*4.3))
		if absf(q.x)<5.: continue
		var p := point(q,Isles.height(Isles.Isle.MOON,q)-.17)
		for k in 4:
			var tip := p+Vector3(.43*cos(k*3.),.52+.21*sin(j+k),.24)
			s.triangle(p-Vector3.RIGHT*.09,p+Vector3.RIGHT*.09,tip,Color("bfa954"))
			s.rod(tip,tip+Vector3(.09,.2,0),.037,MILK,.32)


static func _steps(rock: Shape,s: Shape) -> void:
	for j in 19:
		var q := Vector2(24.*sin(j*2.4),-22.+9.*cos(j*2.4))
		var p := point(q,Isles.height(Isles.Isle.OCHRE,q)-2.)
		var h := 4.3+2.61*(j%5)
		rock.rod(p,p+Vector3.UP*h,3.3,Color("aa533c"),.55,8)
		for k in 3:
			var rim := p+Vector3.UP*(h+k*.55)
			rock.rod(rim,rim+Vector3.UP*.58,2.48,Color("da8252") if k!=1 else Color("ffca88"),1.14,8)
	var tank := FORKS[0]+Vector3(0,.3,-1.42)
	rock.rod(tank-Vector3.UP*2.4,tank,1.26,WOOD,1.12,14)
	s.rod(tank,tank+Vector3.UP*.036,1.27,WATER,1.,14)
	s.rod(tank+Vector3.BACK*1.24,FORKS[0],.14,WATER)
	for j in 3:
		var from: Vector3 = FORKS[j]
		s.rod(from-Vector3.UP*2.,from,.12,WOOD)
		for k in 2:
			var to: Vector3 = FORKS[1+k] if j==0 else bed((j-1)*2+k)
			var side := (to-from).cross(Vector3.UP).normalized()*.21
			s.quad(from-side,from+side,to+side,to-side,WOOD)
			for rim: Vector3 in [side,-side]:
				s.rod(from+rim,to+rim,.065,Color("ddaa6d"))
	for j in 4:
		var p := bed(j)
		rock.rod(p-Vector3.UP*1.24,p,1.02,WOOD,1.08,14)
		s.rod(p,p+Vector3.UP*.06,1.,Color("65402f"),1.,14)
		for k in 8:
			var leaf := Vector3.RIGHT.rotated(Vector3.UP,k*2.4)
			s.rod(p+leaf*.23,p+leaf*.82+Vector3.UP*.36,.11,Color("63985a"),.16)


static func hatchling(parent: Node3D) -> Node3D:
	var s := Shape.new()
	s.oval(Vector3(0,.143,0),Vector3(.249,.153,.295),Color("4c7a61"))
	for j in 5:
		s.oval(Vector3(.132*sin(1.26*j),.253,.15*cos(1.26*j)),Vector3(.094,.044,.11),Color("8caa50"),0,6)
	s.oval(Vector3(0,.144,.31),Vector3(.116,.11,.133),Color("83b176"))
	var turtle := s.place(parent)
	for side: int in [-1,1]:
		var flipper := Shape.new()
		flipper.oval(Vector3(side*.138,0,0),Vector3(.184,.046,.08),Color("6c9557"))
		flipper.place(turtle,Vector3(side*.16,.075,.092))
		var eye := Shape.new()
		eye.oval(Vector3.ZERO,Vector3.ONE*.023,INK,0.,6)
		eye.place(turtle,Vector3(side*.088,.171,.39))
	return turtle


static func flowers(parent: Node3D,index: int) -> MeshInstance3D:
	var s := Shape.new()
	for j in 5:
		var q := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)*(.16+j*.13)
		var head := q+Vector3.UP*(.53+.19*sin(j*2.))
		s.rod(q,head,.032,Color("609255"))
		for k in 6:
			var ray := Vector3.RIGHT.rotated(Vector3.UP,k*PI/3.)
			s.oval(head+ray*.133,Vector3(.11,.054,.116),RED if index%2 else MILK,0,6)
		s.oval(head+Vector3.UP*.06,Vector3.ONE*.078,GOLD,0,6)
	return s.place(parent,bed(index))
