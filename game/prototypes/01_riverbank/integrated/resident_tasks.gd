extends RefCounted

const Body := preload("resident.gd")
const Craft := preload("village_lanes.gd").Craft
const TEMPO := [2.3,1.45,3.42,2.8]


# Solve in the resident's frame. Both the skinned sleeves and distant arms
# follow the same elbow, with a short extension from the wrist to the palm.
static func reach(body: Body,index: int,point: Vector3,weight: float) -> void:
	var arm := body.arms[index]
	var elbow := body.forearms[index]
	var palm := body.wrists[index]
	var d := point-arm.position
	var upper := -elbow.position.y
	var lower := -palm.position.y+.038
	var bend := acos(clampf((d.length_squared()-upper*upper-lower*lower)/(2.*upper*lower),-.96,1.))
	var flat := Vector2(d.x,d.z).length()
	var pitch := atan2(flat,-d.y)-atan2(lower*sin(bend),upper+lower*cos(bend))
	var yaw := atan2(-d.x,-d.z)
	var shoulder := Quaternion.from_euler(Vector3(pitch,yaw,0))
	var hinge := Quaternion(Vector3.RIGHT,bend)
	if weight>=1.:
		arm.quaternion = shoulder
		elbow.quaternion = hinge
	else:
		arm.quaternion = arm.quaternion.slerp(shoulder,weight)
		elbow.quaternion = elbow.quaternion.slerp(hinge,weight)
	palm.rotation = palm.rotation.lerp(Vector3(0.,.98 if index else -.98,.0),weight)


static func palm_at(body: Body,index: int) -> Vector3:
	return body.wrists[index].to_global(Vector3.DOWN*.038)


static func _lean(body: Body,pitch: float,turn: float,weight: float) -> void:
	body.chest.rotation.x = lerpf(body.chest.rotation.x,pitch,weight)
	body.chest.rotation.y = lerpf(body.chest.rotation.y,turn,weight)
	body.head.rotation.x = lerpf(body.head.rotation.x,-.31-pitch*.46,weight)
	for i in 2:
		body.arms[i].position = body.chest.transform*Vector3(.205*body._shoulders*(i*2-1),.36,0.)


static func craft(body: Body,tool: MeshInstance3D,kind: int,time: float,weight: float) -> void:
	var phase: float = time*TEMPO[kind]
	var sweep := sin(phase)
	var lift := cos(phase)
	if not body._skeleton._near:
		# Keep the working rhythm beyond the skinning range without two arm solves.
		body.chest.rotation.x = -.24-.09*sweep
		body.chest.rotation.y = sweep*(.46 if kind==Craft.SALT else .17)
		body.head.rotation.x = -.32
		for j in 2:
			body.arms[j].rotation.x = .59+.26*sweep
			body.forearms[j].rotation.x = .66+(.28 if j else -.28)*sweep
		tool.rotation = Vector3(-1.25+.31*sweep,phase*.63 if kind==Craft.CLAY else .0,.23*sweep)
		return
	var held := Vector3(-.12,.94,-.39)
	var support := Vector3(.12,.94,-.39)
	var tilt := Basis.IDENTITY
	match kind:
		Craft.MILL:
			# Dip the scoop, lift a measure and tip it to one side.
			var pour := smoothstep(.32,.98,lift)
			_lean(body,-.22+.14*lift,-.26*sweep,weight)
			held += Vector3(.096*sweep,.126*lift,-.06*sweep)
			tilt = Basis(Vector3.RIGHT,-.31+.31*lift)*Basis(Vector3.FORWARD,1.17*pour)
			support = held+tilt*Vector3(.12,.0,-.075)
		Craft.SALT:
			_lean(body,-.29-.14*sweep,.28*lift,weight)
			held = Vector3(-.116,.976-.037*sweep,-.12-.093*sweep)
			tilt = Basis(Vector3.UP,-.63+.14*lift)*Basis(Vector3.RIGHT,-.146+.039*sweep)
			support = held+tilt*Vector3.FORWARD*.25
		Craft.CLAY:
			_lean(body,-.23-.042*lift,.047*sweep,weight)
			held = Vector3(.0,.787,-.39)
			tilt = Basis(Vector3.UP,phase*.63)
			support = held+Vector3(.119,.177+.079*sweep,.0)
		Craft.TEA:
			_lean(body,-.19+.041*lift,.29*sweep,weight)
			held = Vector3(.0,.88+.048*lift,-.43-.064*sweep)
			tilt = Basis(Vector3.RIGHT,.23*sweep)*Basis(Vector3.FORWARD,.083*lift)
			support = held+tilt*Vector3(.187,.116,.0)
	var grip := held
	if kind==Craft.CLAY: grip += Vector3(-.116,.116+.052*lift,.0)
	elif kind==Craft.TEA: grip += tilt*Vector3(-.187,.116,.0)
	reach(body,0,grip,weight)
	reach(body,1,support,weight)
	body._skeleton.grip = Vector2(.32,.24) if kind==Craft.CLAY else Vector2(.77,.69)
	var contact := body.to_local(palm_at(body,0))
	tool.global_transform = body.global_transform*Transform3D(tilt,contact+held-grip)


static func stitch(body: Body,time: float,weight: float) -> void:
	var pull := smoothstep(-.67,.87,sin(time*3.))
	_lean(body,-.27+.11*pull,.15*pull,weight)
	if not body._skeleton._near:
		for j in 2:
			body.arms[j].rotation.x = .43+.12*sin(time*3.+PI*j)
			body.forearms[j].rotation.x = 1.13+.26*sin(time*4.+PI*j)
		return
	var seam := Vector3(-.067,.91,-.377)
	reach(body,0,seam,weight)
	reach(body,1,seam+Vector3(.057+.31*pull,.027+.18*pull,.045*pull),weight)
	body._skeleton.grip = Vector2(.54,.67)
	body.wrists[1].rotation.z = -.41*pull


static func offer(body: Body,center: Vector3,weight: float) -> void:
	var point := body.to_local(center)
	var lean := smoothstep(.31,.63,-point.z)
	_lean(body,-.12-.24*lean,clampf(-point.x*.64,-.44,.44),weight)
	for i in 2:
		var side := float(2*i-1)
		reach(body,i,point+Vector3(.145*side,.114,.032),weight)
		body._skeleton.grip[i] = lerpf(body._skeleton.grip[i],.61,weight)


static func bind_wrap(body: Body,tool: MeshInstance3D,time: float,weight: float) -> void:
	var pull := smoothstep(-.78,.86,sin(time*3.21))
	_lean(body,-.26+.11*pull,.11*(pull-.5),weight)
	if body._skeleton._near:
		reach(body,0,Vector3(-.094,.94,-.372),weight)
		reach(body,1,Vector3(.033+.24*pull,.956+.12*pull,-.39+.11*pull),weight)
		body._skeleton.grip = Vector2(.67,.42)
	else:
		body.arms[0].rotation.x = .46
		body.forearms[0].rotation.x = 1.13
		body.arms[1].rotation.x = .56+.22*pull
		body.forearms[1].rotation.x = .91
	var spindle := body.global_basis*Basis(Vector3.RIGHT,pull*2.82)
	tool.global_transform = Transform3D(spindle,palm_at(body,0)+body.global_basis.x*.066)


static func hold_sling(body: Body,handle: Vector3,weight: float) -> void:
	var point := body.to_local(handle)
	var side := 0 if point.x<.0 else 1
	reach(body,side,point,weight)
	body._skeleton.grip[side] = lerpf(body._skeleton.grip[side],.86,weight)
	body.chest.rotation.z = lerp_angle(body.chest.rotation.z,clampf(point.x*.21,-.09,.09),weight)
