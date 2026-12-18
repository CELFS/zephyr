extends RefCounted

const Shape := preload("shapes.gd")
const Wild := preload("verge_art.gd")
const Scent := preload("res://systems/wind/fragrance.gd")
const RUSH := Color("c09056")
const INK := Color("4b4831")
const JADE := Color("608455")


static func basket() -> ArrayMesh:
	var s := Shape.new()
	for j in 13:
		var v := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/13.)
		s.rod(v*.26-Vector3.UP*.085,v*.405+Vector3.UP*.42,.018,RUSH.darkened(.04*(j%3)),.69)
		for k in 6:
			var tip := v*(.262+.026*k)+Vector3.UP*(.041+.062*k)
			s.rod(tip,tip.rotated(Vector3.UP,TAU/13.),.038,RUSH.lightened(.032*(k%3)),1.,4)
	s.oval(Vector3.UP*.365,Vector3(.38,.068,.38),INK,0.,8)
	var last := Vector3.LEFT*.38+Vector3.UP*.37
	for j in 12:
		var a := PI*(j+1)/12.
		var next := Vector3(-.38*cos(a),.37+.64*sin(a),.045*sin(a*2.))
		s.rod(last,next,.022,RUSH.lightened(.19))
		last = next
	return s.finish()


static func floret(s: Shape,p: Vector3,kind: int,scale_m: float,phase: float) -> void:
	var n: int = [11,5,6,7][kind]
	var colour: Color = Scent.TONES[kind]
	for j in n:
		var d := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/n+phase)
		var side := d.cross(Vector3.UP)
		var tip := p+(d*(.081+.012*sin(phase+j)) + Vector3.UP*(.036+.021*cos(phase+j)))*scale_m
		var mid := p.lerp(tip,.54)-Vector3.UP*.012*scale_m
		var w := side*(.142/n)*scale_m
		s.triangle(p,mid-w,mid+w,colour.darkened(.14))
		s.quad(mid-w,mid+w,tip+w*.53,tip-w*.53,colour.lightened(.16+.18*cos(j*2.4)))
	s.oval(p+Vector3.UP*.014*scale_m,Vector3(.024,.021,.024)*scale_m,Color("f2bd54"),.0,5)


static func spray(kind: int) -> ArrayMesh:
	var s := Shape.new()
	for k in 8:
		var d := Vector3.RIGHT.rotated(Vector3.UP,k*2.4)
		var root := d*.091
		var p := d*(.22+.09*sin(k*1.75))+Vector3.UP*(.32+.102*cos(k*1.4))
		s.rod(root,p,.008,JADE,.51,4)
		Wild.blade(s,root,d*.29,.12+.04*sin(k),.062,JADE.lightened(.12*(k%3)))
		Wild.blade(s,root.lerp(p,.39),d.rotated(Vector3.UP,1.2)*.132,.074,.035,JADE)
		var count: int = [1,4,2,1][kind]
		for j in count:
			var bud := p+Vector3.UP*j*.047
			if j>0: s.rod(bud-Vector3.UP*.048,bud,.005,JADE,.75,4)
			floret(s,bud,kind,.96/sqrt(count),k*2.4+j)
	return s.finish(Wild.foliage())


static func posy() -> ArrayMesh:
	var s := Shape.new()
	for j in 5:
		var tip := Vector3(.066*sin(j*2.4),.118+.04*cos(j),.066*cos(j*2.4))
		s.rod(Vector3.DOWN*.116,tip,.006,JADE,.56,4)
		for k in 5:
			var d := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/5.)*.046
			s.triangle(tip,tip+d+Vector3.UP*.014,tip+d.rotated(Vector3.UP,.83)+Vector3.UP*.025,Color.WHITE)
		s.oval(tip,Vector3.ONE*.014,Color("fff3be"),0.,4)
	s.rod(Vector3.DOWN*.027,Vector3.UP*.012,.022,RUSH)
	return s.finish(Wild.foliage())


static func mote() -> ArrayMesh:
	var s := Shape.new()
	for k in 3:
		var side := Vector3.UP.rotated(Vector3.FORWARD,PI*k/3.)
		s.quad(Vector3.FORWARD*.54,side*.18,Vector3.BACK*.46,-side*.18,Color.WHITE)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	return s.finish(mat)


static func batch(root: Node3D,mesh: Mesh,capacity: int) -> MultiMesh:
	var node := MultiMeshInstance3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	var data := MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.use_colors = true
	data.mesh = mesh
	data.instance_count = capacity
	data.visible_instance_count = 0
	node.multimesh = data
	return data
