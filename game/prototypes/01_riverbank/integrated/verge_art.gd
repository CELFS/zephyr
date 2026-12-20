extends RefCounted

const Shape := preload("shapes.gd")
const Paint := preload("surfaces.gd")
const HONEY := Color("efa637")
const STEM := Color("778735")
const IVORY := Color("fff5d9")


static func foliage() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mat.backlight_enabled = true
	mat.backlight = Color(.22,.19,.083)
	mat.roughness = .83
	return mat


# Fold the two sides about the midrib. Roots remain narrow even on broad leaves.
static func blade(s: Shape,p: Vector3,out: Vector3,h: float,w: float,colour: Color) -> void:
	var edge := out.normalized().cross(Vector3.UP)
	var last := p
	var width := Vector3.ZERO
	var crease := Vector3.ZERO
	for j in range(1,7):
		var u := j/6.
		var mid := p+Vector3.UP*h*(1.67*u-.67*u*u)+out*u*u
		var side := edge*w*pow(sin(PI*u),.71)
		var fold := Vector3.UP*w*.32*sin(PI*u)
		var c := colour.darkened(.46*(1.-u))
		s.quad(last,last+width+crease,mid+side+fold,mid,c)
		s.quad(last,mid,mid-side+fold,last-width+crease,c.lightened(.081))
		last = mid
		width = side
		crease = fold


static func plume() -> Mesh:
	var s := Shape.new()
	for j in 8:
		var d := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		blade(s,Vector3.ZERO,d*(.37+.14*cos(j)),.27+j*.065,.024,STEM.lerp(Color("bfc350"),j*.102))
	var last := Vector3.ZERO
	for k in range(1,14):
		var u := k/13.
		var p := Vector3(.24*u*u,.98*u-.12*u*u,0)
		s.rod(last,p,.006,Color("b7a255"),.91,4)
		if k>7:
			for j in 5:
				var v := Vector3.RIGHT.rotated(Vector3.UP,j*2.4+k*.41)
				var tip := p+v*(.029-.002*(k-8))+Vector3(.032,.046,0)
				s.rod(p,tip,.011,HONEY.lerp(IVORY,.19+.067*(k-8)),.12,4)
				s.triangle(tip,tip+v*.004,tip+Vector3(.042,.052,0)+v*.013,IVORY)
		last = p
	return s.finish(foliage())


static func daisy() -> Mesh:
	var s := Shape.new()
	s.rod(Vector3.ZERO,Vector3.UP*.48,.006,STEM,.63,5)
	for i in 5:
		blade(s,Vector3.UP*.027*i,Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.21,.18,.039,Color("779638"))
	var hub := Vector3.UP*.48
	for k in 15:
		var d := Vector3.RIGHT.rotated(Vector3.UP,TAU*k/15.)
		var side := d.cross(Vector3.UP)*.014
		var p := hub+d*.051+Vector3.UP*.009
		var tip := hub+d*(.081+.007*cos(k*2.4))+Vector3.UP*(.024+.013*sin(k*1.67))
		s.triangle(hub,p-side,p+side,Color("f8dfab"))
		s.quad(p-side,p+side,tip+side*.62,tip-side*.61,IVORY)
	s.oval(hub+Vector3.UP*.008,Vector3(.029,.019,.029),HONEY,0,7)
	return s.finish(foliage())


static func stones(parent: Node3D,points: PackedVector3Array) -> void:
	var rocks := Shape.new()
	var moss := Shape.new()
	for j in points.size():
		var p := points[j]
		var a := j*2.39996
		var r := .21+.108*sin(a)+.051*cos(a*.43)
		var toe := p-Vector3.UP*r*.31
		var size := Vector3(1.54,.94,1.21)*r
		rocks.clump(toe,size,Color("70695a").lerp(Color("a59c81"),.5+.46*sin(a*2.)),a)
		if j%3!=0:
			moss.clump(toe+Vector3.UP*.63*r,size*Vector3(.84,.39,.83),Color("75823c"),a)
		for k in 4:
			var d := Vector3.RIGHT.rotated(Vector3.UP,a+k*1.52)
			blade(moss,p+d*r*.71,d*.24,.14+.052*k,.043,Color("788d45"))
	rocks.place(parent,Vector3.ZERO,Paint.paint(Paint.Kind.STONE)).visibility_range_end = 92.
	moss.place(parent,Vector3.ZERO,foliage()).visibility_range_end = 43.


static func wing(blue := false) -> Mesh:
	var s := Shape.new()
	for k in 2:
		var root := Vector3(.008,0,.021*k)
		var center := Vector3(.051,0,-.023+.058*k)
		var radius := Vector3(.059-.018*k,.0,.041-.009*k)
		for j in 14:
			var a := j*TAU/14.
			var b := (j+1)*TAU/14.
			var p := center+radius*Vector3(cos(a),0,sin(a))
			var q := center+radius*Vector3(cos(b),0,sin(b))
			s.triangle(root,p,q,Color("452e28"))
			var shade := HONEY.lerp(Color("e36628"),.35*k+.12*(j%3))
			if blue: shade = Color("3272c1").lerp(Color("77ebda"),.37*k+.17*(j%3))
			s.triangle(root,root.lerp(p,.81)+Vector3.UP*.001,root.lerp(q,.79)+Vector3.UP*.001,shade)
			if blue and j%2==0:
				s.triangle(root+Vector3.UP*.0014,root.lerp(p,.78)+Vector3.UP*.0014,root.lerp(p.lerp(q,.11),.78)+Vector3.UP*.0014,Color("244777"))
			if j%2==0:
				s.oval(root.lerp(p,.89),Vector3.ONE*.0034,IVORY,0,4)
	return s.finish(foliage())
