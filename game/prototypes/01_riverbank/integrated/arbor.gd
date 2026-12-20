extends RefCounted

# One asymmetric twig, with leaf blades, shadow halves and midribs painted into its mask.
const BUDS := [
	Vector4(98,212,-121,.91),Vector4(67,192,-94,.75),Vector4(42,184,-35,.77),
	Vector4(77,196,-20,.82),Vector4(102,209,14,.66),
	Vector4(161,184,117,.89),Vector4(184,165,82,1.12),Vector4(205,154,39,.78),
	Vector4(176,173,9,.81),Vector4(155,187,-15,.81),
	Vector4(91,145,-99,1.13),Vector4(67,129,-61,.95),Vector4(79,130,-9,1.02),
	Vector4(104,151,21,.81),Vector4(157,119,82,1.1),Vector4(167,95,51,1.08),
	Vector4(151,102,12,.92),Vector4(126,102,-69,.87),Vector4(118,78,-32,1.03),
	Vector4(126,65,7,.96)
]


static func texture() -> ImageTexture:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256"><path d="M126 256 Q148 197 125 146 Q111 94 129 46 M134 223 Q85 214 33 173 M136 198 Q189 178 218 142 M128 161 Q88 150 57 119 M120 127 Q163 120 176 81" fill="none" stroke="#574e36" stroke-width="3"/>'
	for i in BUDS.size():
		var bud: Vector4 = BUDS[i]
		var grey := int(147+96*(1.-bud.y/278.)+16.*sin(i*3.72))
		svg += '<g transform="translate(%f %f) rotate(%f) scale(%f)">' % [bud.x,bud.y,bud.z,bud.w]
		svg += '<path fill="rgb(%d,160,63)" d="M0 1 Q-27 -16 -9 -42 L-2 -58 Q0 -49 10 -41 Q26 -18 0 1Z"/>' % grey
		svg += '<path fill="rgb(%d,134,62)" d="M0 0 Q-25 -16 -9 -42 L-2 -57 Q6 -27 0 0Z"/>' % (grey-46)
		svg += '<path fill="none" stroke="#fff9be" stroke-opacity=".58" stroke-width="1.3" d="M0 1 Q4 -18 -2 -48 M1 -16 L-10 -27 M1 -23 L12 -33"/><path fill="none" stroke="#eee18c" stroke-opacity=".45" stroke-width=".67" d="M1 -8 L8 -14 M1 -11 L-8 -18 M1 -18 L13 -26 M1 -24 L-11 -34 M0 -30 L10 -38 M0 -34 L-7 -41"/></g>'
	var mask := Image.new()
	var result := mask.load_svg_from_string(svg+"</svg>",2.)
	assert(result==OK)
	mask.fix_alpha_edges()
	mask.generate_mipmaps()
	return ImageTexture.create_from_image(mask)


static func card(surface: SurfaceTool, root: Vector3, outward: Vector3, long_axis: Vector3, span: Vector3, paint: Color) -> void:
	var end := root+long_axis
	var normal := (outward+Vector3.UP*.71).normalized()
	surface.set_normal(normal)
	surface.set_color(paint.darkened(.31))
	surface.set_uv(Vector2(0,1))
	surface.add_vertex(root-span*.87)
	surface.set_uv(Vector2(1,1))
	surface.add_vertex(root+span*.87)
	surface.set_color(paint)
	surface.set_uv(Vector2(0,0))
	surface.add_vertex(end-span)
	surface.add_vertex(end-span)
	surface.set_color(paint.darkened(.31))
	surface.set_uv(Vector2(1,1))
	surface.add_vertex(root+span*.87)
	surface.set_color(paint)
	surface.set_uv(Vector2(1,0))
	surface.add_vertex(end+span)


# A low fork over the water, with paired side shoots along each bend.
static func overhang(tree: Node3D,leaves: ShaderMaterial,bark: Material) -> void:
	var limb := preload("shapes.gd").new()
	var spray := SurfaceTool.new()
	spray.begin(Mesh.PRIMITIVE_TRIANGLES)
	spray.set_material(leaves)
	var tip := Vector3(.0,2.59,.0)
	var spine: Array[Vector3] = [tip]
	for k in 7:
		var end := tip+Vector3(.19*cos(k*.98),.22*cos(k*.61)-.024,-.79)
		spine.append(end)
		if k==2 or k==4:
			var side := 1. if k==2 else -1.
			var fork := tip+Vector3(side*.83,.35,-.64)
			var reach := fork+Vector3(side*1.16,-.24,-.47)
			limb.bough([tip,fork,reach],[.084,.051,.013],Color("57402e"))
			for n in 4:
				var root := fork.lerp(reach,.24*n)
				var bud := root+Vector3(.26*side,.19*sin(n*4.),.48*cos(n*3.))
				limb.rod(root,bud,.021,Color("655034"),.24,4)
				for j in 7:
					var dir := Vector3.RIGHT.rotated(Vector3.UP,n+j*2.4)
					var span := dir.cross(Vector3.UP).rotated(dir,.61*cos(n+j))
					var tint := Color("244e39").lerp(Color("9cb848"),.49+.39*cos(n+j*4.))
					card(spray,bud,dir,dir*.53+Vector3.DOWN*(.19+.21*sin(j)),span*.24,tint)
		for j in 3:
			var start := tip.lerp(end,.31*j+.24)
			var angle := k*2.4+j*2.094
			var out := Vector3(cos(angle),.38*sin(angle),-.69).normalized()
			var bud := start+out*(.59+.19*cos(k+j))
			limb.rod(start,bud,.031,Color("684630"),.23,4)
			for l in 7:
				var dir := Vector3.RIGHT.rotated(Vector3.UP,l*2.4+angle)
				var span := dir.cross(Vector3.UP).rotated(dir,.52*sin(k*3.+l))
				var shade := Color("254d29").lerp(Color("8daa37"),.45+.41*sin(l*3.23+j+k))
				card(spray,bud,dir,dir*(.46+.16*cos(l)) + Vector3.UP*(.32*sin(l*4.2)-.144),span*.218,shade)
		tip = end
	limb.bough(spine,[.153,.133,.116,.094,.078,.056,.033,.012],Color("553c2a"))
	limb.place(tree,Vector3.ZERO,bark).visibility_range_end = 56.
	var fringe := MeshInstance3D.new()
	fringe.mesh = spray.commit()
	fringe.visibility_range_end = 56.
	tree.add_child(fringe)


static func crown(shade: Color, rng: RandomNumberGenerator, mat: Material, simple := false) -> ArrayMesh:
	var spray := SurfaceTool.new()
	spray.begin(Mesh.PRIMITIVE_TRIANGLES)
	spray.set_material(mat)
	for i in 39:
		var fraction := sqrt((i+.3)/39.)
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)
		var hub := axis*(fraction*2.16)+Vector3.UP*(1.22-2.18*fraction*fraction+rng.randf_range(-.3,.3))
		var tone := shade.lerp(Color("cad657") if shade.r<.67 else Color("ffc955"),rng.randf_range(.04,.33)).darkened(.23*fraction)
		for j in 13:
			var radial := Vector3.RIGHT.rotated(Vector3.UP,j*2.4+i)
			var y := 1.-(j+.4)/6.5
			var dir := (radial*sqrt(1.-y*y)+Vector3.UP*y).normalized()
			var reach := rng.randf_range(.61,.986)
			var base := hub+dir*Vector3(.42,.23,.42)
			var end := dir*reach+Vector3.DOWN*(.22+.19*fraction)
			var tangent := radial.cross(Vector3.UP).rotated(dir,rng.randf_range(-.94,.94))
			if simple and (j+i)%3==1:
				continue
			card(spray,base,dir,end,tangent*reach*(.63 if simple else .56),tone.lightened(.024*j/13.))
	return spray.commit()
