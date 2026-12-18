extends MultiMeshInstance3D

const Shape := preload("shapes.gd")
const Matter := preload("res://systems/interaction/matter.gd")
const CAP := 384
var _count := 0


func _ready() -> void:
	var bead := Shape.new()
	bead.oval(Vector3.ZERO,Vector3.ONE,Color.WHITE,0,6)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = bead.finish()
	batch.instance_count = CAP
	batch.visible_instance_count = 0
	multimesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _mark(pose: Transform3D,p: Vector3,scale_at: Vector3,tint: Color,angle := .0) -> void:
	if _count>=CAP:
		return
	var basis := Basis(Vector3.UP,angle).scaled_local(scale_at)
	multimesh.set_instance_transform(_count,pose*Transform3D(basis,p))
	multimesh.set_instance_color(_count,tint)
	_count += 1


func begin() -> void:
	_count = 0


func decorate(pose: Transform3D,m: Matter) -> void:
	var cloth := m.kind in [&"SILK",&"LINEN"]
	var flat := cloth or m.kind in [&"BARK",&"PAPER",&"CANE"]
	if m.provision>=0:
		var color: Color = preload("supper_art.gd").TINT[m.provision]
		var point := Vector3(.0,.077,.0) if flat else Vector3(.0,.165,.0)
		_mark(pose,point,Vector3(.109,.068,.085),color)
		_mark(pose,point+Vector3.UP*.011,Vector3(.016,.063,.092),Color("fff1b7"))
		_mark(pose,point+Vector3.UP*.068,Vector3(.067,.021,.019),Color("ffe8a9"),.27)
	for i in mini(6,ceili((m.silt+m.spores)*6.)):
		var angle := i*2.4
		var point := Vector3(.097*cos(angle),.068 if flat else .142,.064*sin(angle))
		_mark(pose,point,Vector3(.024,.009,.013),Color("efc878") if m.spores*7.>i else Color("9e5931"),angle)
	if not flat:
		return
	if not m.burr.is_empty():
		for j in 3:
			_mark(pose,Vector3(.086+j*.018,.061,.032+.014*sin(j*3.7)),Vector3(.013,.014,.021),Color("da8434") if j!=1 else Color("ffdf78"),j*1.2)
	for i in 9:
		var x := (i-4)*.031
		var z := .063*cos(i*2.491)
		var top := .032
		if m.kind==&"SILK":
			top = .045+.023*sin(12.*(x/.44+.5))
		elif m.kind==&"LINEN":
			top = .029+.018*sin((x+.234)*1.6/.039)
		var p := Vector3(x,top,z)
		if m.ice>i*.11+.036:
			_mark(pose,p,Vector3(.021,.011,.016),Color("d9f6ff"),i*.91)
		elif m.moisture>i*.12:
			_mark(pose,p,Vector3(.012,.008,.012),Color("9bd4e8"))
			_mark(pose,p+Vector3(.003,.006,.002),Vector3.ONE*.004,Color("fffbea"))
		if m.salt>i*.10+.055:
			_mark(pose,p+Vector3.BACK*.016,Vector3(.006,.004,.009),Color("fff4d5"),i*1.86)
		if cloth and m.repaired>0:
			_mark(pose,Vector3(x,top+.006,-.042+.013*sin(i)),Vector3(.006,.005,.021),Color("ffdb7b") if i%2 else Color("376958"),.51 if i%2 else -.51)


func finish() -> void:
	multimesh.visible_instance_count = _count
