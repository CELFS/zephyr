extends RefCounted

# The palm is in wrist space. Each digit has a knuckle and a folding fingertip.
const NAMES := ["Index","Middle","Ring","Little","Thumb"]
const LENGTH := [.056,.062,.058,.046,.048]
const SEGMENTS := 2
const SIDES := 6
const THUMB := 4


static func joint(side: float, digit: int) -> Vector3:
	if digit==THUMB: return Vector3(-side*.023,-.021,-.028)
	return Vector3(0.,-.062+.004*absf(digit-1.),(digit-1.5)*.021)


static func bind(rig: Skeleton3D, hand: int, label: String, side: float) -> void:
	for digit in NAMES.size():
		var first := rig.add_bone(label+NAMES[digit])
		rig.set_bone_parent(first,hand)
		rig.set_bone_rest(first,Transform3D(Basis.IDENTITY,joint(side,digit)))
		var tip := rig.add_bone(label+NAMES[digit]+"Tip")
		rig.set_bone_parent(tip,first)
		rig.set_bone_rest(tip,Transform3D(Basis.IDENTITY,Vector3.DOWN*LENGTH[digit]*.53))


static func bend(rig: Skeleton3D, start: int, side: float, amount: float) -> void:
	for digit in NAMES.size():
		var bone := start+SEGMENTS*digit
		var curl := amount*(.83+.056*digit)
		var spread := (1.5-digit)*(.16-.13*amount)
		if digit==THUMB:
			curl = .48-.69*amount
			spread = .61-.88*amount
		rig.set_bone_pose_rotation(bone,Quaternion.from_euler(Vector3(spread,0,-side*curl)))
		rig.set_bone_pose_rotation(bone+1,Quaternion(Vector3.BACK,-side*(.06+amount*(.52 if digit==THUMB else 1.14))))


static func sew(tool: SurfaceTool,offset: int,wrist: Vector3,hand: int,first: int,side: float) -> int:
	offset = _section(tool,offset,wrist,hand,hand,.074,.031,.045,true)
	for digit in NAMES.size():
		var bone := first+SEGMENTS*digit
		var radius := .014 if digit==THUMB else (.009 if digit==3 else .011)
		offset = _section(tool,offset,wrist+joint(side,digit),bone,bone+1,LENGTH[digit],radius,radius,false)
	return offset


static func _section(tool: SurfaceTool,offset: int,p: Vector3,base: int,tip: int,long_axis: float,rx: float,rz: float,palm: bool) -> int:
	var rings := [Vector2(-.14,.84),Vector2(.33,1.),Vector2(.76,.94),Vector2(1.,.51)] if palm else [Vector2(-.16,.85),Vector2(.22,1.),Vector2(.54,.92),Vector2(.88,.74),Vector2(1.,.16)]
	for j in rings.size():
		var ring: Vector2 = rings[j]
		var fold := .0 if palm else smoothstep(.29,.79,ring.x)
		for k in SIDES:
			var angle := TAU*k/SIDES
			var normal := Vector3(cos(angle),0,sin(angle))
			tool.set_normal((normal+Vector3.DOWN*maxf(0.,ring.x-.7)*2.).normalized())
			tool.set_bones(PackedInt32Array([base,tip,0,0]))
			tool.set_weights(PackedFloat32Array([1.-fold,fold,0.,0.]))
			tool.set_uv(Vector2(angle,ring.x))
			tool.set_uv2(Vector2(5.,float(palm)))
			tool.add_vertex(p+normal*Vector3(rx,0,rz)*ring.y+Vector3.DOWN*ring.x*long_axis)
			if j==0: continue
			var a := offset+(j-1)*SIDES+k
			var b := offset+(j-1)*SIDES+(k+1)%SIDES
			for index: int in [a,a+SIDES,b,b,a+SIDES,b+SIDES]: tool.add_index(index)
	return offset+SIDES*rings.size()
