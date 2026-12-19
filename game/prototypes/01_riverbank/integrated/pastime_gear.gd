extends Node3D

const Shapes := preload("shapes.gd")
const Body := preload("resident.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const CANE := Color("d9b068")
const DARK := Color("323737")
const GOLD := Color("fce6a8")
const CLOTH := Color("e54d31")
const RIM := Color("759399")
var body: Body
var basket: MeshInstance3D
static var _baskets: Dictionary[int,Mesh] = {}
var bicycle := Node3D.new()
var wheels: Array[Node3D] = []
const HUB := Vector3(0,.32,.024)
const SEAT := Vector3(0,.75,.143)
const HANDLE := Vector3(0,1.01,-.394)
const THROW := .139
const WHEEL_RADIUS := .312
var crank := .0
var _cranks: MeshInstance3D
var _pedals: Array[MeshInstance3D] = []
static var _lever_mesh: Mesh
static var _pedal_mesh: Mesh
var kite: MeshInstance3D
var rod: MeshInstance3D
var float_tip: MeshInstance3D
var fish: MeshInstance3D
var lines := MultiMeshInstance3D.new()
var string := PackedVector3Array()
var speed := Vector3.ZERO
var lift := .0
var ripple := .0
var _tint: Color
var _cursor := 0


func setup(person: Body,tint: Color) -> void:
	body = person
	_tint = tint
	add_child(bicycle)
	basket = MeshInstance3D.new()
	body.forearms[0].add_child(basket)
	basket.visibility_range_end = 34.
	load_basket(0)
	_cycle()
	_sail()
	_fishing()
	var segment := Shapes.new()
	segment.box(Vector3.ZERO,Vector3.ONE,Color.WHITE)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = segment.finish()
	batch.instance_count = 40
	batch.visible_instance_count = 0
	lines.multimesh = batch
	lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lines)
	clear()


# One shared mesh for each actual load. The handle pivots at the palm.
func load_basket(count: int) -> void:
	if not _baskets.has(count):
		var weave := Shapes.new()
		preload("river_craft.gd").basket(weave,Vector3.DOWN*.398,.155)
		var prev := Vector3(-.154,-.158,0.)
		for j in 12:
			var tip := Vector3(-.154*cos(PI*(j+1)/12.),-.158+.158*sin(PI*(j+1)/12.),0.)
			weave.rod(prev,tip,.012,CANE,1.,6)
			prev = tip
		weave.rod(Vector3(0,-.386,0),Vector3(0,-.378,0),.122,CANE.darkened(.26),1.,10)
		for i in count:
			var fruit := Vector3((i-.5*(count-1))*.12,-.194+.014*i,.018*cos(i))
			weave.oval(fruit,Vector3(.069,.077,.069),Color("ed8439") if i==0 else Color("c84d2c"),.0,7)
			weave.rod(fruit+Vector3.UP*.064,fruit+Vector3(.012,.097,.0),.006,DARK,.6,4)
		_baskets[count] = weave.finish()
	if basket.mesh!=_baskets[count]: basket.mesh = _baskets[count]


func _cycle() -> void:
	var frame := Shapes.new()
	var hub := HUB
	var seat := SEAT
	var fork := Vector3(0,.78,-.37)
	for p: Vector3 in [seat,fork]:
		frame.rod(hub,p,.036,_tint)
	frame.rod(seat,fork,.028,_tint)
	frame.box(seat,Vector3(.22,.074,.27),DARK)
	frame.rod(fork,HANDLE,.023,RIM)
	frame.rod(HANDLE-Vector3.RIGHT*.28,HANDLE+Vector3.RIGHT*.28,.018,DARK)
	for side: int in [-1,1]:
		var center := Vector3(0,WHEEL_RADIUS,.534*side)
		var wheel := Shapes.new()
		for j in 24:
			var d := Vector3.UP.rotated(Vector3.RIGHT,j*TAU/24.)
			var e := Vector3.UP.rotated(Vector3.RIGHT,(j+1)*TAU/24.)
			wheel.rod(d*.292,e*.292,.022,DARK)
			wheel.rod(d*.267,e*.267,.008,RIM)
			if j%2==0:
				wheel.rod(Vector3.ZERO,d*.267,.004,RIM)
		wheel.oval(Vector3.UP*.232,Vector3(.013,.037,.027),GOLD,0,5)
		wheels.append(wheel.place(bicycle,center))
		for s: int in [-1,1]:
			var axle := center+Vector3.RIGHT*.045*s
			frame.rod(axle,seat if side>0 else fork,.016,_tint)
			if side>0:
				frame.rod(axle,hub,.016,_tint)
	frame.place(bicycle)


func _sail() -> void:
	var diamond := Shapes.new()
	var ridge := Vector3.BACK*.093
	var tips := [Vector3.UP*.75,Vector3.RIGHT*.73,Vector3.DOWN*1.06,Vector3.LEFT*.73]
	for i in 4:
		var a: Vector3 = tips[i]
		var b: Vector3 = tips[(i+1)%4]
		diamond.triangle(ridge,a,b,_tint if i%2 else GOLD)
		diamond.rod(a,b,.015,CANE)
		diamond.rod(a,ridge,.013,DARK)
		diamond.triangle(a*.79,b*.24,a*.58,CLOTH)
	kite = diamond.place(self)
	string.resize(12)


func _fishing() -> void:
	var bamboo := Shapes.new()
	for j in 7:
		var start := Vector3.FORWARD*j*.345
		bamboo.rod(start,start+Vector3.FORWARD*.345,.024-j*.002,CANE if j else DARK,.88)
		bamboo.rod(start,start+Vector3.FORWARD*.031,.026-j*.002,DARK)
	rod = bamboo.place(self)
	var cork := Shapes.new()
	cork.oval(Vector3.ZERO,Vector3(.054,.091,.054),GOLD,0,7)
	cork.rod(Vector3.ZERO,Vector3.UP*.18,.022,CLOTH)
	float_tip = cork.place(self)
	var silver := Shapes.new()
	silver.oval(Vector3.ZERO,Vector3(.061,.092,.156),Color("6bafaf"),0,8)
	silver.triangle(Vector3.BACK*.12,Vector3(0,.086,.259),Vector3(0,-.076,.259),CLOTH)
	fish = silver.place(self)


func clear() -> void:
	basket.hide()
	bicycle.hide()
	kite.hide()
	rod.hide()
	float_tip.hide()
	fish.hide()
	lines.multimesh.visible_instance_count = 0
	speed = Vector3.ZERO
	lift = .0
	ripple = .0


func _begin() -> void:
	_cursor = 0
	lines.multimesh.visible_instance_count = 0


func _thread(a: Vector3,b: Vector3,w: float,tint: Color) -> void:
	var delta := b-a
	if delta.length_squared()<.000001 or _cursor>=40:
		return
	var rot := Basis(Quaternion(Vector3.FORWARD,delta.normalized()))
	lines.multimesh.set_instance_transform(_cursor,Transform3D(rot.scaled_local(Vector3(w,w,delta.length())),a.lerp(b,.5)))
	lines.multimesh.set_instance_color(_cursor,tint)
	_cursor += 1
	lines.multimesh.visible_instance_count = _cursor


func _hand() -> Vector3:
	return body.forearms[1].to_global(Vector3.DOWN*.264)


# The rotating arms share an axle. The boards stay level relative to the frame.
func _drive() -> void:
	if not _lever_mesh:
		var levers := Shapes.new()
		levers.rod(Vector3.LEFT*.079,Vector3.RIGHT*.079,.023,DARK)
		for side: int in [-1,1]:
			var axle := Vector3.RIGHT*.067*side
			var end := axle+Vector3.UP*THROW*side
			levers.rod(axle,end,.014,RIM,.8,6)
			levers.rod(end,end+Vector3.RIGHT*.05*side,.009,DARK)
		_lever_mesh = levers.finish()
		var board := Shapes.new()
		board.box(Vector3.ZERO,Vector3(.098,.024,.084),DARK)
		board.box(Vector3.ZERO,Vector3(.1,.013,.049),GOLD)
		_pedal_mesh = board.finish()
	_cranks = MeshInstance3D.new()
	_cranks.mesh = _lever_mesh
	_cranks.visibility_range_end = 32.
	_cranks.position = HUB
	bicycle.add_child(_cranks)
	for i in 2:
		var step := MeshInstance3D.new()
		step.mesh = _pedal_mesh
		step.visibility_range_end = 32.
		bicycle.add_child(step)
		_pedals.append(step)


func pedal(distance: float) -> void:
	if not _cranks: _drive()
	body._skeleton.grip = Vector2(.91,.91)
	bicycle.show()
	var grade := atan(body._incline)
	var tilt := Basis(Vector3.RIGHT,grade)
	bicycle.transform = body.transform*Transform3D(tilt,Vector3.ZERO)
	crank = fposmod(crank+distance/.48,TAU)
	_cranks.rotation.x = -crank
	for wheel in wheels:
		wheel.rotation.x -= distance/WHEEL_RADIUS
	body.chest.rotation = Vector3(grade-.26,0,.032*sin(crank))
	body.chest.position = tilt*(SEAT+Vector3(0,.142,-.021))
	for i in 2:
		var side := float(i*2-1)
		var pedal_at := HUB+_cranks.basis*Vector3(.108*side,THROW*side,0.)
		_pedals[i].position = pedal_at
		var thigh := body.legs[i]
		var shin := thigh.get_child(0) as Node3D
		var hip := SEAT+Vector3(.108*side,.107,0.)
		thigh.position = tilt*hip
		var span := hip-pedal_at-Vector3(0,.077,.068)
		var length_m := -shin.position.y
		var bend := acos(clampf(span.length()/(length_m*2.),0.,1.))
		thigh.rotation.x = grade+atan2(span.z,span.y)+bend
		shin.rotation.x = -2.*bend
		var boot := shin.get_child(0) as Node3D
		boot.rotation = Vector3(grade-thigh.rotation.x-shin.rotation.x,0,0)
		# Meet the bar with the centre of the palm even while climbing.
		var shoulder := body.arms[i]
		shoulder.position = body.chest.transform*Vector3(.205*body._shoulders*side,.36,0.)
		var grip := shoulder.position-tilt*HANDLE
		var upper := -body.forearms[i].position.y
		var lower := -body.wrists[i].position.y+.031
		var reach := Vector2(grip.y,grip.z)
		var elbow := acos(clampf((reach.length_squared()-upper*upper-lower*lower)/(2.*upper*lower),-1.,1.))
		shoulder.rotation = Vector3(reach.angle()-atan2(lower*sin(elbow),upper+lower*cos(elbow)),0,0)
		body.forearms[i].rotation = Vector3(elbow,0,0)
		body.wrists[i].rotation = Vector3(0.,side*1.24,0.)


func fly(field: Wind,dt: float,rain: float) -> float:
	_begin()
	body.arms[1].rotation.x = 1.22
	body.forearms[1].rotation.x = 1.01
	body.head.rotation.x = .44
	var hand := _hand()
	if not kite.visible:
		kite.position = hand+Vector3.UP*1.7
		string.fill(kite.position)
		kite.show()
	body._skeleton.grip = Vector2(.61,.79)
	var v := field.climate.flow(kite.position)+field.sample_at(kite.position)+field.disturbance(hand)*.64
	var across := Vector3(v.x,0,v.z)
	lift = lerpf(lift,clampf(.129+across.length()*.26+v.y*.16-rain*.62,.08,1.),1.-exp(-dt*1.8))
	var wanted := hand+across.limit_length(2.)*(1.27+1.55*lift)+Vector3.UP*(.61+lift*9.+.36*sin(field.elapsed*1.91))
	speed += (wanted-kite.position)*dt*4.
	speed *= exp(-dt*2.7)
	kite.position = hand+(kite.position+speed*dt-hand).limit_length(11.)
	kite.rotation = Vector3(-.41,atan2(-v.x,-v.z),clampf(speed.x*.15,-.59,.59)+.16*sin(field.elapsed*3.))
	var prev := hand
	for i in 9:
		var u := (i+1)/9.
		var point := hand.lerp(kite.position,u)-Vector3.UP*(.12+.31*(1.-lift))*sin(PI*u)
		_thread(prev,point,.012,GOLD)
		prev = point
	prev = kite.to_global(Vector3.DOWN*1.06)
	for i in string.size():
		var air := across*.19+Vector3(.25*sin(field.elapsed*4.-i*.71),-.68,.13*cos(i+field.elapsed*2.))
		var dir := string[i].lerp(prev+air,minf(1.,dt*6.))-prev
		string[i] = prev+dir.normalized()*.237
		_thread(prev,string[i],.043,CLOTH if i%2 else GOLD)
		prev = string[i]
	return v.length()


func angle_line(field: Wind,target: Vector3,t: float,bite: float,dt: float) -> void:
	_begin()
	var lift := smoothstep(.02,.81,bite)
	var check := smoothstep(.68,1.,sin(t*.73+body.position.x))
	body.arms[1].rotation.x = .72+.21*lift+.035*sin(t*1.66)
	body.forearms[1].rotation.x = .84+.27*lift+.063*check
	body.arms[0].rotation.x = .18+.43*check+.36*lift
	body.forearms[0].rotation.x = .62+.78*check+.51*lift
	body.chest.rotation.x = -.12-.051*check+.14*lift
	body.head.rotation.x = -.17-.094*check+.145*lift
	body.head.rotation.z += .063*check
	var hand := _hand()
	var air := field.sample_at(target)
	var bob := target+Vector3(air.x*.21,.025*sin(t*3.)-.14*bite,air.z*.21).limit_length(.69)
	float_tip.position = bob
	float_tip.show()
	rod.position = hand
	body._skeleton.grip.y = .94
	rod.show()
	rod.look_at(Vector3(target.x,hand.y+.61+.85*bite,target.z))
	var tip := rod.to_global(Vector3.FORWARD*2.415)
	var prev := tip
	for i in 7:
		var u := (i+1)/7.
		var p := tip.lerp(bob,u)+(air.limit_length(4.)*.11+Vector3.DOWN*.29)*sin(PI*u)
		_thread(prev,p,.009,GOLD)
		prev = p
	ripple = fposmod(ripple+dt*(.69+bite),1.)
	for i in 14:
		var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/14.)
		var b := a.rotated(Vector3.UP,TAU/14.)
		var center := Vector3(bob.x,target.y+.034,bob.z)
		_thread(center+a*ripple*.51,center+b*ripple*.51,.014*(1.-ripple),Color("c7efdf"))
	fish.visible = bite>.05
	fish.position = bob+Vector3(.13,.33*bite,.19)
	fish.rotation.x = bite*1.28
