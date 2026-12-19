extends MultiMeshInstance3D

const Flow := preload("res://systems/wind/holding_current.gd")
const Rig := Flow.Rig
const LIMIT := 720
var _used := 0
var simple := false


func _ready() -> void:
	var bead := SphereMesh.new()
	bead.radius = 1.
	bead.height = 2.
	bead.radial_segments = 8
	bead.rings = 4
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.roughness = .48
	finish.rim_enabled = true
	finish.rim = .63
	finish.rim_tint = .42
	bead.material = finish
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = bead
	multimesh.instance_count = LIMIT
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func begin() -> void:
	_used = 0


func finish() -> void:
	if multimesh.visible_instance_count!=_used: multimesh.visible_instance_count = _used


func stroke(flow: Flow,index: int,a: Vector3,b: Vector3,tint: Color,u: float) -> void:
	if _used>=LIMIT: return
	var axis := b-a
	var length := axis.length()
	if length<.0001: return
	var part: Array = flow.design[index]
	var radius: float = part[Rig.RADIUS]*flow.magnification*flow.breath.extent()*flow.support
	if radius<.008: return
	var pigment: Color = part[Rig.TINT]
	if pigment.a>.0: tint = pigment.lerp(tint,.27)
	match part[Rig.ROLE]:
		Rig.Role.TAIL:
			radius *= 1.08-.53*smoothstep(.45,1.,u)
		Rig.Role.FIN, Rig.Role.WING:
			radius *= .72+.38*sin(u*PI)
		Rig.Role.FOOT:
			radius *= 1.+.27*smoothstep(.7,1.,u)
	var shade := .08+.055*sin(11.*u+index)
	var rotation := Basis(Quaternion(Vector3.BACK,axis/length))
	var size := Vector3(radius,radius,length*.74+.72*radius)
	multimesh.set_instance_transform(_used,Transform3D(rotation.scaled_local(size),(a+b)*.5))
	multimesh.set_instance_color(_used,tint.darkened(shade))
	_used += 1
