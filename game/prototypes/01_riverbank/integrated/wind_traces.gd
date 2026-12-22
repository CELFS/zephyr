extends MeshInstance3D

# Render only the active fronts of a breath, using the physics centres after
# obstacle clipping. Passive weather and the pilot's wake leave no white lines.
const Wind := preload("res://systems/wind/wind_system.gd")
var _field: Wind
var _strokes := ImmediateMesh.new()
var _paint := StandardMaterial3D.new()
var _sample := .0


func setup(field: Wind) -> void:
	_field = field
	mesh = _strokes
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.vertex_color_use_as_albedo = true
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1.


func advance(dt: float,eye: Vector3,colour: Color,glide: bool) -> void:
	_sample -= dt
	if _sample>.0: return
	_sample = .028
	if _strokes.get_surface_count()>0: _strokes.clear_surfaces()
	if glide or _field.elapsed-_field.last_blow>1.42: return
	var drawn := 0
	for i in range(_field.swirl_count,_field.count):
		if _field._calls[i]!=Wind.Gesture.BLOW: continue
		var p := _field._centers[i]
		var axis := _field._velocities[i].normalized()
		var fade := _field.flows[i].w*smoothstep(.55,1.52,p.distance_to(eye))
		if fade<.034 or axis.is_zero_approx(): continue
		if drawn==0: _strokes.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_paint)
		var across := axis.cross(Vector3.UP if absf(axis.y)<.97 else Vector3.RIGHT).normalized()
		var tilt := axis.cross(across)
		var radius := minf(1.28,_field.regions[i].w*.37)
		var phase := _field.elapsed*2.1+drawn*2.4
		var prev_a := p
		var prev_b := p
		var prev := Color(colour,0.)
		for j in 10:
			var u := float(j)/9.
			var angle := phase+.84*u
			var normal := across*cos(angle)+tilt*sin(angle)
			var at := p-axis*(1.-u)*1.37+normal*radius*(.31+.29*u)
			var edge := normal.cross(axis).normalized()*.013*sin(PI*u)
			var tint := Color(colour,.51*fade*sin(PI*u))
			if j>0:
				_strokes.surface_set_color(prev)
				_strokes.surface_add_vertex(prev_a)
				_strokes.surface_add_vertex(prev_b)
				_strokes.surface_set_color(tint)
				_strokes.surface_add_vertex(at+edge)
				_strokes.surface_add_vertex(at+edge)
				_strokes.surface_add_vertex(at-edge)
				_strokes.surface_set_color(prev)
				_strokes.surface_add_vertex(prev_b)
			prev_a = at+edge
			prev_b = at-edge
			prev = tint
		drawn += 1
		if drawn>=6: break
	if drawn>0: _strokes.surface_end()
