extends RefCounted

const Shapes := preload("shapes.gd")
static var _parts: Dictionary[Array,Array] = {}


static func make(body: Node3D, side: int, hip: float, width: float, cloth: Color, shoe: Color) -> MeshInstance3D:
	var key := [hip,width,cloth,shoe]
	if not _parts.has(key): _parts[key] = _sew(hip,width,cloth,shoe)
	var parent := body
	var thigh: MeshInstance3D
	for part: ArrayMesh in _parts[key]:
		var joint := MeshInstance3D.new()
		joint.mesh = part
		parent.add_child(joint)
		if not thigh:
			thigh = joint
			joint.position = Vector3(side*width,hip,0)
		else: joint.position = Vector3.DOWN*hip*.46
		parent = joint
	return thigh


# Residents share the sewn surfaces but keep their own hip, knee and ankle.
static func _sew(hip: float,width: float,cloth: Color,shoe: Color) -> Array[ArrayMesh]:
	var length := hip*.46
	var leg := Shapes.new()
	leg.rod(Vector3.ZERO,Vector3.DOWN*length,width,cloth,.81,9)
	leg.oval(Vector3.DOWN*length,Vector3.ONE*width*.81,cloth)
	var calf := Shapes.new()
	calf.rod(Vector3.ZERO,Vector3.DOWN*length,width*.79,cloth,.74,9)
	calf.rod(Vector3.DOWN*length*.76,Vector3.DOWN*length*.94,width*.69,cloth.lightened(.075),.97,9)
	var boot := Shapes.new()
	boot.oval(Vector3(0,0,-.063)*hip,Vector3(.108,.079,.191)*hip,shoe)
	boot.oval(Vector3(0,-.054,-.063)*hip,Vector3(.112,.028,.195)*hip,shoe.darkened(.38))
	boot.rod(Vector3.UP*hip*.012,Vector3.UP*hip*.106,hip*.091,shoe,.89,8)
	for j in 2:
		var edge := Vector3(0,.059,-.117-.037*j)*hip
		boot.rod(edge-Vector3.RIGHT*hip*.065,edge+Vector3.RIGHT*hip*.065,.006*hip,shoe.lightened(.36),1.,4)
	return [leg.finish(),calf.finish(),boot.finish()]


# Solve the knee from a ground-relative ankle path. Stance covers half a stride.
static func pose(thigh: MeshInstance3D, phase: float, pace: float, hip: float, stride: float, sink: float) -> void:
	var shin := thigh.get_child(0) as MeshInstance3D
	var boot := shin.get_child(0) as MeshInstance3D
	var u := fposmod(phase/TAU+.25,1.)
	var swing := maxf(0.,2.*u-1.)
	var reach := (u-.25 if u<.5 else .25-.5*smoothstep(0.,1.,swing))*stride*pace
	var lift := sin(PI*swing)*hip*.157*pace
	var drop := hip*.92-sink-lift
	var half_angle := acos(clampf(Vector2(drop,reach).length()/(hip*.92),0.,1.))
	thigh.position.y = hip-sink
	thigh.rotation.x = atan2(-reach,drop)+half_angle
	shin.rotation.x = -2.*half_angle
	boot.rotation.x = -thigh.rotation.x-shin.rotation.x-.32*sin(TAU*swing)*pace


# Local fore-aft offset, ankle height above level stance, pitch and roll.
static func footprint(frame: Transform3D,ground: Callable,side: float,phase: float,pace: float,length_m: float,grade: float) -> Vector4:
	var u := fposmod(phase/TAU+.25,1.)
	var swing := maxf(.0,2.*u-1.)
	var z := (u-.25 if u<.5 else .25-.5*smoothstep(.0,1.,swing))*length_m*pace
	# Clear the slope early on ascent and level the heel before landing.
	var arc := sin(PI*swing)
	var lift := arc*(.103+.14*absf(grade))*pace*(1.+grade*.54*cos(PI*swing))
	var ankle := frame*Vector3(side*.108,.0,z)
	var y := .0
	var pitch := .0
	var roll := .0
	if ground.is_valid():
		var toe := ankle-frame.basis.z*.19
		var outside := ankle+frame.basis.x*.094*side
		var sole: Vector3 = ground.call(Vector2(ankle.x,ankle.z))
		var front: Vector3 = ground.call(Vector2(toe.x,toe.z))
		var edge: Vector3 = ground.call(Vector2(outside.x,outside.z))
		y = clampf(sole.y-frame.origin.y,-.139,.139)
		pitch = clampf(atan2(front.y-sole.y,.19),-.48,.48)
		roll = clampf(atan2(edge.y-sole.y,.094)*side,-.24,.24)
	var toe_off := smoothstep(.39,.5,u)*(1.-smoothstep(.5,.64,u))*.17*pace
	return Vector4(z,y+lift+.12*toe_off,pitch-toe_off-.23*sin(TAU*swing)*pace,roll*(1.-.71*arc))


static func lower(foot: Vector4) -> float:
	return .727-sqrt(maxf(.0,.727*.727-foot.x*foot.x))-foot.y


static func plant(thigh: MeshInstance3D,foot: Vector4,sink: float) -> void:
	var shin := thigh.get_child(0) as MeshInstance3D
	var boot := shin.get_child(0) as MeshInstance3D
	var drop := .727-sink-foot.y
	var bend := acos(clampf(Vector2(drop,foot.x).length()/.7268,.0,1.))
	thigh.position.y = .79-sink
	thigh.rotation.x = atan2(-foot.x,drop)+bend
	shin.rotation.x = -2.*bend
	boot.rotation = Vector3(foot.z-thigh.rotation.x-shin.rotation.x,0,foot.w)
