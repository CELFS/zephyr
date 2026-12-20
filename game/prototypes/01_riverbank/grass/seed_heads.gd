extends RefCounted


# The plume and the stem share the same height coordinate as the grass blades.
static func mesh(material: ShaderMaterial,simple := false) -> Mesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	var segments := 6 if simple else 10
	var seeds := 10 if simple else 16
	for j in 2:
		var turn := Basis(Vector3.UP,j*2.63)
		var scale := Vector3(1.+.23*j,1.-.095*j,1.)
		for k in segments:
			var u := float(k)/segments
			var a := turn*(scale*_curve(u))
			var b := turn*(scale*_curve(float(k+1)/segments))
			var width := turn.z*(.006-.003*u)
			_face(surface,a-width,a+width,b+width,b-width)
			_face(surface,a-turn.x*.005,a+turn.x*.005,b+turn.x*.005,b-turn.x*.005)
		for k in seeds:
			var u := .63+k*.352/seeds
			var p := turn*(scale*_curve(u))
			var side := turn.z*(1. if k%2 else -1.)
			var splay := .64+.36*sin(k*PI/seeds)
			var d := (turn*(scale*_curve(u+.054))-p)+side*.026*splay
			var edge := (turn.y*.009+side*.006)*splay
			_face(surface,p,p+d*.42+edge,p+d,p+d*.56-edge)
			_face(surface,p+d*.71-edge*.26,p+d*.71+edge*.26,p+d*1.61+edge*.04,p+d*1.61-edge*.04)
	surface.index()
	return surface.commit()


static func _curve(t: float) -> Vector3:
	return Vector3(.515*t*t*t,1.48*t-.42*t*t*t,.103*t)


static func _face(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	for vertex: Vector3 in [a,b,c,a,c,d]:
		var side := .0 if vertex==a or vertex==d else 1.
		surface.set_uv(Vector2(side,clampf(vertex.y*.94,0.,1.)))
		surface.set_normal(Vector3.UP)
		surface.add_vertex(vertex)


static func scatter(parent: Node3D,material: ShaderMaterial,roots: PackedVector3Array) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = mesh(material)
	var points := PackedVector3Array()
	for root in roots:
		if absf(root.z)>24. or absf(root.x)>28.:
			continue
		var patch := sin(root.x*1.16+sin(root.z*.89))+cos(root.z*.92)
		var verge := Vector2(root.x+4.68,root.z-2.74)
		if verge.length_squared()<5. and absf(verge.x*.86+verge.y*.5)>.61:
			patch += 1.28
		if patch>.47:
			points.append(root)
	if points.is_empty():
		return null
	# A reduced draw count should thin every bank evenly.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1409
	for i in range(points.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var p := points[i]
		points[i] = points[j]
		points[j] = p
	points.resize(mini(350,points.size()))
	batch.instance_count = points.size()
	for i in points.size():
		var root := points[i]
		var size := .62+.39*absf(sin(root.x*6.34+root.z*1.29))
		var pose := Basis(Vector3.UP,root.x*.51+sin(i*.74)).scaled(Vector3.ONE*size)
		batch.set_instance_transform(i,Transform3D(pose,root))
		batch.set_instance_custom_data(i,Color(size,i*2.4,.38,1.65))
	var spikes := MultiMeshInstance3D.new()
	spikes.multimesh = batch
	spikes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spikes.extra_cull_margin = 1.6
	spikes.visibility_range_end = 74.
	parent.add_child(spikes)
	return batch
