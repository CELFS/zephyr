extends Skeleton3D

# The simulation owns the action poses, including tools attached to the wrists.
# Only the close model needs deforming joints. Residents share each size and apron cut.
const Hands := preload("hand_skin.gd")
const FINGERS := 16
const PER_HAND := Hands.SEGMENTS*(Hands.THUMB+1)
const BENDS := FINGERS+2*PER_HAND
static var detail_distance := 14.
const PELVIS := 0
const SPINE := 1
const NECK := 2
const HEAD := 3
const ARM := 4
const LEG := 10
const LINKS := 3
const SIDES := ["Left","Right"]
const JOINTS := ["UpperArm","Forearm","Hand","Thigh","Shin","Foot"]
static var _cuts: Dictionary[Vector2i,ArrayMesh] = {}
var cut := 0
static var _bind: Skin
var _controls: Array[MeshInstance3D] = []
var _covered: Array[MeshInstance3D] = []
var _costume: MeshInstance3D
var _jacket: MeshInstance3D
var _expression: ShaderMaterial
var face_motion := Vector3.ZERO
var _last_face := Vector3.INF
var _skirt := false
var _linen: Color
var _cuff: Color
var _skin: Color
var _neck: Vector3
var _layers := PackedInt32Array()
var _near := false
var portrait: Mesh
var silhouette: Mesh
var reclining := false
var seated := .0
var _last_seat := .0
var grip := Vector2(.21,.21)
var _curl := Vector2.ZERO
var _last_curl := Vector2.INF


func fit(body: MeshInstance3D, head: MeshInstance3D, neck: Vector3, arms: Array[MeshInstance3D], legs: Array[MeshInstance3D], skirt: MeshInstance3D, linen: Color, coat: Color, skin_tone: Color) -> void:
	_neck = neck
	_linen = linen
	_cuff = coat
	_skin = skin_tone
	_skirt = skirt!=null
	_controls.assign([null,body,null,head])
	_covered.append(body)
	for pair in [arms,legs]:
		for start: MeshInstance3D in pair:
			var middle := start.get_child(0) as MeshInstance3D
			_controls.append(start)
			_controls.append(middle)
			_controls.append(middle.get_child(0))
			_covered.append(start)
			_covered.append(middle)
			if pair==arms: _covered.append(middle.get_child(0))
	if skirt: _covered.append(skirt)
	for mesh in _covered: _layers.append(mesh.layers)
	process_priority = 90
	visibility_changed.connect(_visibility)
	_visibility()


func _visibility() -> void:
	set_process(is_visible_in_tree())


func _joint(label: String, parent: int, at: Vector3) -> void:
	var bone := add_bone(label)
	if parent>=0: set_bone_parent(bone,parent)
	set_bone_rest(bone,Transform3D(Basis.IDENTITY,at))


func _bind_close() -> void:
	_joint("Pelvis",-1,Vector3.UP*.79)
	_joint("Spine",PELVIS,Vector3.UP*.04)
	_joint("Neck",SPINE,_neck)
	_joint("Head",NECK,Vector3.UP*.16)
	for limb: int in [ARM,LEG]:
		for i in 2:
			var sign_x := float(2*i-1)
			var base := limb+i*LINKS
			var start := Vector3(sign_x*.205,.36,0) if limb==ARM else Vector3(sign_x*.108,0,0)
			var label := 0 if limb==ARM else LINKS
			_joint(SIDES[i]+JOINTS[label],SPINE if limb==ARM else PELVIS,start)
			_joint(SIDES[i]+JOINTS[label+1],base,Vector3.DOWN*(.288 if limb==ARM else .3634))
			_joint(SIDES[i]+JOINTS[label+2],base+1,Vector3.DOWN*(.23 if limb==ARM else .3634))
	for i in 2:
		Hands.bind(self,ARM+LINKS*i+2,SIDES[i],float(2*i-1))
	# A half-angle joint keeps a rounded outside edge when the limb folds.
	for i in 2:
		_joint(SIDES[i]+"ElbowFold",ARM+LINKS*i,Vector3.DOWN*.288)
		_joint(SIDES[i]+"KneeFold",LEG+LINKS*i,Vector3.DOWN*.3634)
	reset_bone_poses()
	if not _bind: _bind = create_skin_from_rest_transforms()
	var key := Vector2i(cut,int(_skirt))
	if not _cuts.has(key): _cuts[key] = _sew(_skirt,cut)
	var paint := ShaderMaterial.new()
	paint.shader = preload("resident_cloth.gdshader")
	paint.set_shader_parameter("linen",_linen)
	paint.set_shader_parameter("cuff",_cuff)
	paint.set_shader_parameter("skin_tone",_skin)
	_costume = MeshInstance3D.new()
	_costume.mesh = _cuts[key]
	_costume.material_override = paint
	_costume.skin = _bind
	_costume.skeleton = NodePath("..")
	_costume.custom_aabb = AABB(Vector3(-1.,-.2,-1.),Vector3(2.,2.35,2.))
	add_child(_costume)
	_expression = portrait.surface_get_material(0).duplicate() as ShaderMaterial
	_controls[HEAD].material_override = _expression
	_bind_jacket()


func _bind_jacket() -> void:
	var chest := _controls[SPINE]
	var arrays := chest.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	bones.resize(points.size()*4)
	weights.resize(bones.size())
	var bind_origin := get_bone_global_rest(SPINE).origin
	var fit_scale := chest.scale
	for i in points.size():
		var p := points[i]
		# Belt and pocket stay with the hips as the shoulders turn towards a parcel.
		var follow := smoothstep(-.12,.235,p.y)
		bones[i*4] = PELVIS
		bones[i*4+1] = SPINE
		weights[i*4] = 1.-follow
		weights[i*4+1] = follow
		points[i] = bind_origin+p*fit_scale
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var jacket := ArrayMesh.new()
	jacket.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_jacket = MeshInstance3D.new()
	_jacket.mesh = jacket
	_jacket.material_override = chest.mesh.surface_get_material(0)
	_jacket.skeleton = NodePath("..")
	_jacket.skin = _bind
	_jacket.custom_aabb = _costume.custom_aabb
	add_child(_jacket)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera: return
	var eye := camera.global_position
	var reach := detail_distance
	var distance := eye.distance_squared_to(global_position)
	var close := distance<(reach+float(_near)*2.)**2
	if not reclining:
		var desired := silhouette if distance>625. else portrait
		if _controls[HEAD].mesh!=desired: _controls[HEAD].mesh = desired
	if close!=_near:
		_near = close
		if not _costume: _bind_close()
		_costume.visible = close
		_jacket.visible = close
		_controls[HEAD].material_override = _expression if close else null
		for i in _covered.size(): _covered[i].layers = 0 if close else _layers[i]
	if not close: return
	if _last_face.distance_squared_to(face_motion)>.0004:
		_expression.set_shader_parameter("face_motion",face_motion)
		_last_face = face_motion
	if _skirt and not is_equal_approx(_last_seat,seated):
		_last_seat = seated
		(_costume.material_override as ShaderMaterial).set_shader_parameter("seated",seated)
	var pelvis := (_controls[LEG].position+_controls[LEG+LINKS].position)*.5
	var chest := _controls[SPINE].transform
	var back := chest.orthonormalized()
	set_bone_pose_position(PELVIS,pelvis)
	set_bone_pose(SPINE,Transform3D(back.basis,back.origin-pelvis))
	set_bone_pose(NECK,Transform3D(Basis.IDENTITY,chest.basis*_neck))
	set_bone_pose_rotation(HEAD,_controls[HEAD].quaternion)
	var to_spine := back.inverse()
	_curl = _curl.lerp(grip,1.-exp(-delta*18.))
	for i in 2:
		if absf(_curl[i]-_last_curl[i])>.014:
			Hands.bend(self,FINGERS+i*PER_HAND,float(2*i-1),_curl[i])
			_last_curl[i] = _curl[i]
		var upper := ARM+LINKS*i
		var thigh := LEG+LINKS*i
		# Keep the elbow fold aligned with flexion while pronation follows the wrist.
		var elbow := _controls[upper+1].rotation
		set_bone_pose_rotation(BENDS+i*2,Quaternion.from_euler(Vector3(elbow.x*.5,elbow.y*.19,elbow.z*.5)))
		set_bone_pose_rotation(BENDS+i*2+1,Quaternion.IDENTITY.slerp(_controls[thigh+1].quaternion,.5))
		set_bone_pose(upper,to_spine*_controls[upper].transform)
		set_bone_pose(thigh,Transform3D(_controls[thigh].basis,_controls[thigh].position-pelvis))
		for j in range(1,LINKS):
			set_bone_pose(upper+j,_controls[upper+j].transform)
			set_bone_pose(thigh+j,_controls[thigh+j].transform)


# Rows are distance, two radii and the influence of the next joint.
# Bind coordinates are shared even when the wearer's proportions differ.
static func _tube(tool: SurfaceTool,offset: int,origin: Vector3,rows: Array[Vector4],bone: int,cloth: int,cut: int) -> int:
	const STEPS := 14
	for row in rows.size():
		var section := rows[row]
		var fullness := .094*cut*(1.-smoothstep(.33,.535,section.x)) if cloth!=3 else .108*cut*(1.-smoothstep(.37,.71,section.x))
		section.y *= 1.+fullness
		section.z *= 1.+fullness*.87
		for j in STEPS:
			var angle := TAU*j/STEPS
			var axis := Vector3(cos(angle),0,sin(angle))
			var pleat := .028*sin(5.*angle+section.x*19.) if cloth!=2 else .0
			# Cloth gathers on the inside of a bent elbow and behind the knee.
			if cloth==0 or cloth==3:
				var crease := .36 if cloth==3 else .278
				var inside := maxf(.0,axis.z if cloth==3 else -axis.z)
				var gather := 1.-smoothstep(.0,.105,absf(section.x-crease))
				pleat += gather*inside*.077*cos((section.x-crease)*91.+axis.x*2.)
			var ring := axis*Vector3(section.y,0,section.z)*(1.+pleat)
			var end_weight := .0
			if cloth==2: end_weight = smoothstep(.498,.548,section.x)*.68
			if cloth==3: end_weight = smoothstep(.68,.755,section.x)*.51
			# Anchor the inside of the sleeve to the chest and the trouser waist to the hips.
			var anchor := .0
			if cloth==0:
				anchor = (1.-smoothstep(-.05,.092,section.x))*(.39-.27*axis.x*signf(origin.x))
			elif cloth==3:
				anchor = .69*(1.-smoothstep(-.049,.087,section.x))
			var bend := BENDS+2*int(bone==ARM+LINKS or bone==LEG+LINKS)+int(cloth==3)
			var fold := .84*(1.-smoothstep(.0,.5,absf(section.w-.5))) if anchor==0. and end_weight==0. else .0
			if fold>.0:
				tool.set_bones(PackedInt32Array([bone,bone+1,bend,0]))
				tool.set_weights(PackedFloat32Array([(1.-section.w)*(1.-fold),section.w*(1.-fold),fold,0.]))
			else:
				tool.set_bones(PackedInt32Array([bone,bone+1,bone+2,PELVIS if cloth==3 else SPINE]))
				tool.set_weights(PackedFloat32Array([1.-section.w-anchor,section.w-end_weight,end_weight,anchor]))
			tool.set_uv(Vector2(angle,section.x))
			tool.set_uv2(Vector2(cloth,pleat))
			tool.set_normal(axis)
			tool.add_vertex(origin+ring-Vector3.UP*section.x)
			if row==0: continue
			var a := offset+(row-1)*STEPS+j
			var b := offset+(row-1)*STEPS+(j+1)%STEPS
			for index: int in [a,a+STEPS,b,b,a+STEPS,b+STEPS]: tool.add_index(index)
	return offset+rows.size()*STEPS


static func _apron(tool: SurfaceTool,offset: int) -> void:
	const STEPS := 32
	var rows: Array[Vector4] = [Vector4(.90,.206,.169,0),Vector4(.77,.244,.2,.1),Vector4(.64,.258,.225,.52),Vector4(.53,.271,.244,.74),Vector4(.46,.284,.258,.87),Vector4(.39,.297,.271,.95),Vector4(.32,.308,.282,1.)]
	for row in rows.size():
		var section := rows[row]
		for i in STEPS:
			var angle := TAU*i/STEPS
			var x := cos(angle)
			var z := sin(angle)
			var fold := .047*cos(angle*10.)*section.w
			var blend := smoothstep(-.62,.62,x)
			var follow := section.w*(.95-.12*maxf(0.,z))
			tool.set_bones(PackedInt32Array([SPINE,LEG,LEG+LINKS,PELVIS]))
			tool.set_weights(PackedFloat32Array([1.-follow,follow*(1.-blend),follow*blend,0.]))
			tool.set_uv(Vector2(x,section.x))
			tool.set_uv2(Vector2(4.,z))
			tool.set_normal(Vector3(x,.18,z).normalized())
			tool.add_vertex(Vector3(x*section.y*(1.+fold),section.x,z*section.z*(1.+fold)))
			if row==0: continue
			var a := offset+(row-1)*STEPS+i
			var b := offset+(row-1)*STEPS+(i+1)%STEPS
			for index: int in [a,a+STEPS,b,b,a+STEPS,b+STEPS]: tool.add_index(index)


static func _sew(skirt: bool,cut: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var offset := 0
	for i in 2:
		var sign_x := float(2*i-1)
		var arm := ARM+LINKS*i
		var leg := LEG+LINKS*i
		var shoulder := Vector3(sign_x*.205,1.19,0)
		offset = _tube(tool,offset,shoulder,[Vector4(-.052,.052,.062,0),Vector4(-.017,.085,.089,0),Vector4(.058,.094,.095,0),Vector4(.151,.081,.087,0),Vector4(.206,.078,.08,.03),Vector4(.237,.088,.09,.15),Vector4(.259,.079,.082,.27),Vector4(.286,.077,.081,.5),Vector4(.309,.077,.078,.78)],arm,0,cut)
		offset = _tube(tool,offset,shoulder,[Vector4(.296,.081,.084,.62),Vector4(.311,.085,.084,.85),Vector4(.343,.078,.079,1.),Vector4(.352,.079,.078,1.)],arm,1,cut)
		offset = _tube(tool,offset,shoulder,[Vector4(.327,.062,.067,1.),Vector4(.369,.067,.068,1.),Vector4(.428,.061,.058,1.),Vector4(.488,.045,.047,1.),Vector4(.494,.048,.05,1.),Vector4(.506,.048,.05,1.),Vector4(.536,.038,.043,1.)],arm,2,cut)
		offset = _tube(tool,offset,Vector3(sign_x*.108,.79,0),[Vector4(-.049,.075,.082,0),Vector4(.058,.086,.094,0),Vector4(.18,.088,.099,0),Vector4(.275,.081,.091,.05),Vector4(.33,.078,.091,.23),Vector4(.362,.079,.093,.49),Vector4(.392,.076,.082,.78),Vector4(.434,.079,.082,.96),Vector4(.51,.083,.082,1.),Vector4(.613,.07,.072,1.),Vector4(.657,.072,.074,1.),Vector4(.69,.064,.066,1.),Vector4(.744,.055,.057,1.)],leg,3,cut)
		offset = Hands.sew(tool,offset,shoulder+Vector3.DOWN*.518,arm+2,FINGERS+i*PER_HAND,sign_x)
	if skirt: _apron(tool,offset)
	return tool.commit()
