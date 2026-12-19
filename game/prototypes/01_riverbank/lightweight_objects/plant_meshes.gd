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
		var tip := tuft + spoke * 0.046 + Vector3.UP * (0.022 + 0.009 * (i % 3))
		var width := spoke.cross(Vector3.UP) * (0.006 if simple else 0.004)
		if simple:
			_triangle(surface,tuft,tip-width,tip+width,Color("fff5db"))
			continue
		var joint := tuft.lerp(tip,.64)-Vector3.UP*.007
		var silk := Color("fff5d5")
		_triangle(surface,tuft,joint-width*.56,joint+width*.56,silk)
		_triangle(surface,joint-width*.56,tip,joint+width*.56,Color("fffdf2"))
		if i%3==0:
			_triangle(surface,joint-width*.32,tip+spoke*.008+width*2.,joint+width*.32,silk)
	return _finish(surface)


static func petal(simple := false) -> ArrayMesh:
	if simple: return _blade(.113,.039,[.08,.83,1.,.23],.024)
	return _blade(0.113, 0.039, [0.08, 0.56, 0.93, 1.0, 0.79, 0.24], 0.024)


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
			var mid := Vector3(0.0, curve * t * t, length * t)
			var edge := mid + Vector3(side * width, width * 0.29, 0.0) * profile[i]
			if i > 0:
				var tint := Color.WHITE.darkened((1.0 - t) * 0.33 + (side + 1) * 0.045)
				# Interpolate from a pale central fold to the darker outside edge.
				for point: Vector3 in [last_mid,last_edge,edge,last_mid,edge,mid]:
					surface.set_color(tint.lightened(.32) if point.x==.0 else tint.darkened(.054))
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
	material.backlight = Color(0.68, 0.68, 0.56)
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	surface.set_material(material)
	surface.generate_normals()
	return surface.commit()
