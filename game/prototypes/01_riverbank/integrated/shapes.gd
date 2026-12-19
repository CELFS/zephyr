extends RefCounted

# Bake small painted parts into a single surface. Coordinates are local to the prop.
var surface := SurfaceTool.new()


func _init() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)


func triangle(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	surface.set_color(tint)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	triangle(a, b, c, tint)
	triangle(a, c, d, tint)


func rod(a: Vector3, b: Vector3, width: float, tint: Color, taper := 1.0, sides := 5) -> void:
	var axis := (b - a).normalized()
	var edge := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP).normalized() * width
	for i in sides:
		var next := edge.rotated(axis, TAU / sides)
		quad(a + edge, b + edge * taper, b + next * taper, a + next, tint)
		triangle(b, b + next * taper, b + edge * taper, tint)
		edge = next


func box(center: Vector3, size: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	var axes := [basis.x * size.x * 0.5, basis.y * size.y * 0.5, basis.z * size.z * 0.5]
	for i in 3:
		for side: int in [-1, 1]:
			var face: Vector3 = center + axes[i] * side
			var a: Vector3 = axes[(i + 1) % 3] * side
			var b: Vector3 = axes[(i + 2) % 3]
			quad(face - a - b, face - a + b, face + a + b, face + a - b, tint)


# The lower edge of each course overlaps the one below it. The raised roll
# covers the joint to its right, leaving a shadow under the drip edge.
func pantile(center: Vector3, pitch: Basis, side: int, width: float, length: float, clay: Color) -> void:
	var run := pitch.z*side*length*.5
	var edge := pitch.y*.022
	var last := center-pitch.x*width*.5+pitch.y*.035
	for bend: Vector2 in [Vector2(-.27,.014),Vector2(.18,.014),Vector2(.33,.036),Vector2(.42,.067),Vector2(.5,.035)]:
		var point := center+pitch.x*(bend.x*width)+pitch.y*bend.y
		var a := last-run
		var b := point-run
		var c := point+run+edge
		var d := last+run+edge
		var paint := clay.lightened(.07) if bend.y>.05 else clay
		if side>0: quad(a,b,c,d,paint)
		else: quad(b,a,d,c,paint)
		quad(d,c,c-edge*1.68,d-edge*1.68,clay.darkened(.36))
		last = point


func clump(center: Vector3, size: Vector3, tint: Color, seed_value: float) -> void:
	var top := center + Vector3(0.13, 1, -0.1) * size
	var bottom := center - Vector3(0.04, 0.78, 0.1) * size
	for i in 7:
		var a := _rim(i, seed_value) * size + center
		var b := _rim((i + 1) % 7, seed_value) * size + center
		var high_a := top.lerp(a, 0.68) + Vector3.UP * size.y * 0.32
		var high_b := top.lerp(b, 0.68) + Vector3.UP * size.y * 0.32
		quad(high_a, high_b, b, a, tint)
		triangle(top, high_b, high_a, tint.lightened(0.09 * absf(sin(i + seed_value))))
		triangle(bottom, a, b, tint.darkened(0.15))


func _rim(i: int, phase: float) -> Vector3:
	var angle := phase + TAU * i / 7.0
	return Vector3(cos(angle), 0.23 * sin(i * 8.1 + phase), sin(angle)) * (0.9 + 0.13 * cos(i * 4.2 + phase))


func finish(material: Material = null) -> ArrayMesh:
	if not material:
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.roughness = 0.88
		material = paint
	surface.set_material(material)
	surface.generate_normals()
	return surface.commit()


func place(parent: Node3D, offset := Vector3.ZERO, material: Material = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = finish(material)
	node.position = offset
	parent.add_child(node)
	return node


func support(parent: Node3D, material: Material = null) -> void:
	var item := place(parent,Vector3.ZERO,material)
	item.create_trimesh_collision()
	item.get_child(0).add_to_group(&"rest_surface")


# Elliptical rings for rounded bodies, with a separate belly and back tint.
func oval(center: Vector3, radii: Vector3, tint: Color, tilt := 0.0, count := 10) -> void:
	var pose := Basis(Vector3.RIGHT, tilt)
	for row in 5:
		var a := (float(row) / 5.0 - 0.5) * PI
		var b := a + PI / 5.0
		var paint := tint.darkened(0.052 * (4 - row))
		for i in count:
			var axis := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / count)
			var next := axis.rotated(Vector3.UP, TAU / count)
			var bottom := center + pose * (Vector3.UP * sin(a) * radii)
			var top := center + pose * (Vector3.UP * sin(b) * radii)
			var p0 := bottom + pose * (axis * radii * cos(a))
			var p1 := bottom + pose * (next * radii * cos(a))
			var p2 := top + pose * (next * radii * cos(b))
			var p3 := top + pose * (axis * radii * cos(b))
			if row > 0:
				triangle(p0, p2, p1, paint)
			if row < 4:
				triangle(p0, p3, p2, paint)


# Each section gives distance along the spine, height, half-width and half-depth.
func mantle(sections: Array[Vector4], coat: Color, bib: Color) -> void:
	for j in sections.size()-1:
		var a := sections[j]
		var b := sections[j+1]
		for k in 16:
			var angle := k*TAU/16.
			var u := Vector3(cos(angle),sin(angle),0)
			var v := u.rotated(Vector3.BACK,TAU/16.)
			var root := Vector3(0,a.y,a.x)
			var tip := Vector3(0,b.y,b.x)
			var span := Vector3(a.z,a.w,0)
			var end := Vector3(b.z,b.w,0)
			var tone := coat.lerp(bib,smoothstep(.63,.9,-(u.y+v.y)*.5))
			quad(root+u*span,root+v*span,tip+v*end,tip+u*end,tone.darkened(.14*maxf(u.y,0.)))


func flight_feathers(root: Vector3, length: float, side: int, primary: Color, edge: Color) -> void:
	for j in 9:
		var t := j/8.
		var base := root+Vector3(-.032*side*t,length*t*.32,.058*t)
		var end := base+Vector3(-side*.093,length*(.19-.26*t),length*(1.-.29*t))
		var mid := base.lerp(end,.49)+Vector3(.051*side,0,0)
		var width := Vector3(0,.063*length,0)
		var tint := primary.lerp(edge,t)
		triangle(base,mid+width,end,tint)
		triangle(base,mid-width,end,tint.darkened(.18))


# Sweep one connected cross-section through each bend so forks have no exposed caps.
func bough(path: Array[Vector3], widths: Array[float], tint: Color) -> void:
	var knots := path
	var sizes := widths
	path = [knots[0]]
	widths = [sizes[0]]
	for i in range(1,knots.size()):
		for j in range(1,4):
			var t := j/3.
			path.append(knots[i-1].cubic_interpolate(knots[i],knots[maxi(i-2,0)],knots[mini(i+1,knots.size()-1)],t))
			widths.append(lerpf(sizes[i-1],sizes[i],t))
	var axis := path[0].direction_to(path[1])
	var edge := axis.cross(Vector3.FORWARD if absf(axis.z)<.85 else Vector3.RIGHT).normalized()
	var ring := PackedVector3Array()
	for i in path.size():
		var tangent := path[maxi(0,i-1)].direction_to(path[mini(i+1,path.size()-1)])
		edge = (Quaternion(axis,tangent)*edge).normalized()
		axis = tangent
		var rim := PackedVector3Array()
		for j in 9:
			rim.append(path[i]+edge.rotated(axis,j*TAU/9.)*widths[i])
		if i>0:
			for j in 9:
				var next := (j+1)%9
				quad(ring[j],rim[j],rim[next],ring[next],tint.darkened(.045*(j%3)))
				if i==path.size()-1:
					triangle(path[i],rim[next],rim[j],tint)
		ring = rim
