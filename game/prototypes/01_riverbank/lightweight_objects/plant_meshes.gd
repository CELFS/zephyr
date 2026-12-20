extends RefCounted

# Local +Y points out of a seed head. Petals and leaves extend along +Z.
static func seed(simple := false) -> ArrayMesh:
	var surface := _begin()
	var tuft := Vector3.UP * 0.105
	_ribbon(surface, Vector3.ZERO, Vector3.UP * 0.023, 0.004, Color("815024"))
	_ribbon(surface, Vector3.UP * 0.022, tuft, 0.0017, Color("f6e8ba"))
	var spokes := 8 if simple else 16
	for i in spokes:
		var spoke := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / spokes)
		var cup := .5+.5*sin(i*3.7)
		var tip := tuft + spoke * (.054-.012*cup+.004*cos(i*2.7)) + Vector3.UP * (.013+.036*cup)
		var width := spoke.cross(Vector3.UP) * (.0046 if simple else .0033)
		if simple:
			_triangle(surface,tuft,tip-width,tip+width,Color("fff5db"))
			continue
		var joint := tuft.lerp(tip,.58)-Vector3.UP*.008+width*.61
		var silk := Color("fff8e3").lerp(Color("e3eff5"),cup*.48)
		_triangle(surface,tuft,joint-width*.56,joint+width*.56,silk)
		_triangle(surface,joint-width*.56,tip,joint+width*.56,Color("fffdf2"))
		if i%3==0:
			_triangle(surface,joint-width*.32,tip+spoke*.008+width*2.,joint+width*.32,silk)
	return _finish(surface)


static func petal(simple := false) -> ArrayMesh:
	if simple: return _blade(.113,.039,[.08,.69,1.,.29],.024)
	return _blade(.113,.039,[.08,.27,.54,.82,.97,1.,.83,.32],.024)


static func leaf(simple := false) -> ArrayMesh:
	if simple: return _blade(.32,.09,[.02,.64,1.,.74,.04],-.048)
	return _blade(0.32, 0.09, [0.02, 0.07, 0.73, 0.59, 1.0, 0.72, 0.81, 0.45, 0.49, 0.04], -0.048)


static func _blade(length: float, width: float, profile: Array[float], curve: float) -> ArrayMesh:
	var surface := _begin()
	for side: int in [-1, 1]:
		var last_mid := Vector3.ZERO
		var last_edge := Vector3.ZERO
		for i in profile.size():
			var t := float(i) / (profile.size() - 1)
			var mid := Vector3(0.,curve*t*t+.11*width*sin(PI*t),length*t)
			var turn := .23+.09*sin(t*PI+side*.64)
			var edge := mid + Vector3(side*width,width*turn,side*width*.044)*profile[i]
			if curve>0.:
				var flare := smoothstep(.57,1.,t)
				mid.y -= .016*flare
				edge.y += flare*(.004*side-.012)
				edge.z += .005*flare
			if i > 0:
				# Interpolate from a pale central fold to the darker outside edge.
				var quad := [last_mid,last_edge,edge,last_mid,edge,mid]
				if side<0: quad.reverse()
				for point: Vector3 in quad:
					var tint := Color.WHITE.darkened((1.-point.z/length)*.42)
					var fold := tint.lightened(.33) if point.x==.0 else tint.darkened(.063)
					if curve>0.:
						var heart := 1.-smoothstep(.0,.49,point.z/length)
						fold = fold.lerp(Color("ffc861"),heart*.61)
					surface.set_color(fold)
					surface.add_vertex(point)
			last_mid = mid
			last_edge = edge
	return _finish(surface)


static func _begin() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	surface.set_color(color)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


static func _ribbon(surface: SurfaceTool, start: Vector3, end: Vector3, width: float, color: Color) -> void:
	for axis: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		var half_width := axis * width
		_triangle(surface, start - half_width, start + half_width, end + half_width, color)
		_triangle(surface, start - half_width, end + half_width, end - half_width, color)


static func _finish(surface: SurfaceTool) -> ArrayMesh:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.backlight_enabled = true
	material.backlight = Color(0.39, 0.38, 0.29)
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	surface.set_material(material)
	surface.generate_normals()
	surface.index()
	return surface.commit()


# Unit height, with folded lanceolate leaves growing from alternating nodes.
static func stalk(simple: bool) -> ArrayMesh:
	var surface := _begin()
	var sides := 4 if simple else 6
	for i in sides:
		var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/sides)
		var b := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/sides)
		var base := Color("39532b")
		var tip := Color("97aa48")
		var upper := Vector3.UP+a*.006
		var next := Vector3.UP+b*.006
		for p: Vector3 in [a*.012,b*.012,next,a*.012,next,upper]:
			surface.set_color(base if p.y==0. else tip)
			surface.add_vertex(p)
	for i in (3 if simple else 5):
		var out := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var side := out.cross(Vector3.UP)
		var joint := Vector3.UP*(.16+i*.135)
		var scale := 1.-i*.112
		var mid := joint+(out*.113+Vector3.UP*.105)*scale
		var end := joint+(out*.235+Vector3.UP*.138)*scale
		for signum: int in [-1,1]:
			var edge := mid+(side*.035*signum-Vector3.UP*.016)*scale
			for p: Vector3 in [joint,mid,edge,edge,mid,end]:
				surface.set_color(Color("415b26") if p==joint else Color("9ab54b") if p==mid else Color("648535"))
				surface.add_vertex(p)
	return _finish(surface)


static func disk(simple: bool) -> ArrayMesh:
	var surface := _begin()
	var steps := 9 if simple else 18
	for i in steps:
		var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/steps)
		var b := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/steps)
		var rim := a*.72+Vector3.UP*(.42+.11*(i%2))
		var next := b*.72+Vector3.UP*(.42+.11*((i+1)%steps%2))
		_triangle(surface,Vector3.DOWN*.69,b,a,Color("758430"))
		_triangle(surface,a,b,rim,Color("c76a0c"))
		_triangle(surface,b,next,rim,Color("ffb52d"))
		_triangle(surface,rim,next,Vector3.UP*.68,Color("ffca42") if i%2 else Color("eb9017"))
	return _finish(surface)
