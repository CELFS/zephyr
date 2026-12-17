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
