extends RefCounted

const Art := preload("play_art.gd")
const Shape := preload("shapes.gd")
enum Kind { SEESAW, SWING, SLIDE }
enum Step { FREE, APPROACH, MOUNT, RIDING, EXIT, CLEAR }
const TOP := Vector3(-.73,1.13,0)
const FOOT := Vector3(1.15,.23,0)
const PIVOT := Vector3(0,2.15,0)
const ROPE := 1.73
const SIDE := Vector3(1.53,0,.76)

var kind: Kind
var step := Step.FREE
var rider := 0
var age := .0
var angle := .0
var velocity := .0
var seat: Node3D
var practice := PackedInt32Array([0,0])
var last_day := PackedInt32Array([-1,-1])
var shared := PackedInt32Array([0,0])
var first := -1
var rest := .0
var wind_day := -1
var stars: Array[Node3D] = []


static func chute(u: float) -> Vector3:
	var p := TOP.lerp(FOOT,u)
	p.y = lerpf(TOP.y,FOOT.y,smoothstep(.0,1.,u))
	return p


static func build(root: Node3D,type: Kind) -> void:
	var wood := Shape.new()
	if type==Kind.SWING:
		var saddle := Shape.new()
		for i in 5:
			var tip := PIVOT+Vector3(0,-.11,(i-2)*.222)
			var a := tip+Vector3(0,0,-.094)
			var b := tip+Vector3(0,0,.094)
			wood.rod(a,b,.009,Art.Cream)
			wood.triangle(a,b,tip+Vector3(.025,-.158,0),[Art.Teal,Art.Red,Art.Cream][i%3])
		for side: int in [-1,1]:
			var joint := PIVOT+Vector3.BACK*.56*side
			for j: int in [-1,1]:
				var shoe := Vector3(.63*j,0,.56*side)
				wood.rod(shoe,joint,.067,Art.Wood,.82,8)
				wood.rod(shoe,shoe.lerp(joint,.13),.073,Art.Teal,1.,8)
			wood.rod(joint+Vector3(-.31,-.96,0),joint+Vector3(.31,-.96,0),.04,Art.Honey)
			var top := Vector3.BACK*.242*side
			wood.rod(PIVOT+top,PIVOT+top-Vector3.UP*.093,.037,Art.Red,1.,8)
			saddle.rod(top,top-Vector3.UP*ROPE,.015,Art.Cream,1.,6)
			for k in 4:
				var wrap := top-Vector3.UP*(ROPE-.32+.031*k)
				saddle.rod(wrap,wrap+Vector3.UP*.023,.021,Art.Red)
		wood.rod(PIVOT-Vector3.BACK*.74,PIVOT+Vector3.BACK*.74,.078,Art.Honey,1.,10)
		saddle.box(Vector3.DOWN*ROPE,Vector3(.32,.066,.546),Art.Teal)
		saddle.box(Vector3.DOWN*(ROPE-.033),Vector3(.29,.018,.46),Art.Honey)
		saddle.place(root,PIVOT).name = "Swing"
	elif type==Kind.SLIDE:
		for side: int in [-1,1]:
			var base := TOP+Vector3.BACK*.312*side
			wood.rod(base-Vector3.UP*TOP.y,base+Vector3.UP*.41,.052,Art.Wood,1.,7)
			wood.rod(base+Vector3.UP*.39,Vector3(-1.47,.38,base.z),.035,Art.Teal)
			wood.rod(base,Vector3(-1.47,0,base.z),.042,Art.Wood)
			wood.rod(Vector3(.72,0,base.z),Vector3(.72,.37,base.z),.047,Art.Wood)
		for side: int in [-1,1]:
			var post := TOP+Vector3.BACK*.322*side
			wood.rod(post,post+Vector3.UP*1.77,.036,Art.Wood)
			wood.rod(post+Vector3.UP*1.55,post+Vector3.UP*1.81,.053,Art.Teal)
		for j in 8:
			var x := (j-3.5)*.13
			var center := TOP+Vector3(x,1.81-.4*absf(x),0)
			wood.box(center,Vector3(.146,.052,1.),Art.Teal if j%2 else Art.Cream,Basis(Vector3.BACK,-signf(x)*.38))
		for j in 6:
			var rung := Vector3(-1.47,0,0).lerp(TOP,(j+1)/6.)
			wood.box(rung-Vector3.UP*.022,Vector3(.169,.044,.62),Art.Honey)
		for j in 16:
			var a := chute(j/16.)
			var b := chute((j+1)/16.)
			var axis := Basis(Vector3.BACK,atan2(b.y-a.y,b.x-a.x))
			var middle := (a+b)*.5
			wood.box(middle-Vector3.UP*.023,Vector3(a.distance_to(b)+.01,.052,.62),Art.Cream if j%2 else Color("f1c886"),axis)
			for side: int in [-1,1]:
				wood.box(middle+Vector3(0,.048,.31*side),Vector3(a.distance_to(b)+.026,.143,.045),Art.Red,axis)
	else:
		Art.seesaw(root,wood)
	wood.place(root,Vector3.ZERO,Art.Paint.paint(Art.Paint.Kind.TIMBER))


func setup(root: Node3D,type: Kind,kids: Array[Node3D]) -> void:
	kind = type
	seat = root.get_node_or_null("Swing")
	for kid in kids:
		var flower := Shape.new()
		for j in 5:
			var ray := Vector3.UP.rotated(Vector3.BACK,j*TAU/5.)
			flower.oval(ray*.027,Vector3.ONE*.019,Art.Cream,0,5)
		flower.oval(Vector3.FORWARD*.013,Vector3.ONE*.021,Art.Honey,0,6)
		var badge := flower.place(kid.get_child(0),Vector3(.082,.258,-.13))
		badge.hide()
		stars.append(badge)


func stop() -> void:
	step = Step.FREE
	age = .0
	angle = .0
	velocity = .0
	rest = .0
	if seat: seat.rotation.z = .0


func restore(data: Array) -> void:
	stop()
	rider = 0
	first = -1
	wind_day = -1
	practice.fill(0)
	shared.fill(0)
	last_day.fill(-1)
	if data.size()>=11:
		step = int(data[0]) as Step
		age = data[1]
		angle = data[2]
		velocity = data[3]
		rider = data[4]
		practice = data[5].duplicate()
		shared = data[6].duplicate()
		last_day = data[7].duplicate()
		first = data[8]
		rest = data[9]
		wind_day = data[10]
		if seat: seat.rotation.z = angle
	for i in 2: stars[i].visible = shared[i]>=2


func save() -> Array:
	return [step,age,angle,velocity,rider,practice.duplicate(),shared.duplicate(),last_day.duplicate(),first,rest,wind_day]


func learn(i: int,hour: float) -> void:
	var day := floori(hour/24.)
	if last_day[i]>=day: return
	last_day[i] = day
	practice[i] = mini(3,practice[i]+1)
	if first<0: first = i


func share() -> int:
	for n in 2:
		var i := (maxi(0,first)+n)%2
		if practice[i]<=shared[i]: continue
		shared[i] = practice[i]
		first = 1-i
		stars[i].visible = shared[i]>=2
		return i
	return -1


func _next(value: Step) -> void:
	step = value
	age = .0


func mark(i: int) -> Vector3:
	if i!=rider: return Vector3(-1.32,0,1.59)
	if step==Step.CLEAR: return SIDE
	return Vector3(-1.47,0,0) if kind==Kind.SLIDE else Vector3.ZERO


func advance(kids: Array[Node3D],dt: float,hour: float,ready: bool,air: float) -> void:
	age += dt
	rest = maxf(.0,rest-dt)
	match step:
		Step.FREE:
			if ready: _next(Step.APPROACH)
		Step.APPROACH:
			if not ready: stop()
			elif rest<=.0 and kids[rider].position.distance_squared_to(mark(rider))<.002 and kids[1-rider].position.distance_squared_to(mark(1-rider))<.005:
				_next(Step.MOUNT)
		Step.MOUNT:
			if age>=(1.98 if kind==Kind.SLIDE else .44): _next(Step.RIDING)
		Step.RIDING:
			if seat:
				# Pump in phase, then brake before either foot reaches the deck.
				var push := .47+.086*practice[rider]+minf(.21,air*.036)
				var pumping := ready and age<3.86
				var torque := cos(age*2.38)*push if pumping else .0
				velocity += (torque-5.67*sin(angle)-velocity*(.41 if pumping else 3.7))*dt
				angle = clampf(angle+velocity*dt,-.45,.45)
				seat.rotation.z = angle
				if not pumping and absf(angle)<.045 and absf(velocity)<.21: _next(Step.EXIT)
			elif age>=1.35: _next(Step.EXIT)
		Step.EXIT:
			if age>=.52:
				learn(rider,hour)
				if seat: seat.rotation.z = .0
				angle = .0
				velocity = .0
				_next(Step.CLEAR)
		Step.CLEAR:
			if kids[rider].position.distance_squared_to(SIDE)<.003:
				rider = 1-rider
				rest = .46
				_next(Step.FREE)


func pose(kid: Node3D) -> void:
	var torso := kid.get_child(0) as Node3D
	var sit := 1.
	var pump := .0
	if seat:
		var base := PIVOT+seat.transform.basis*Vector3.DOWN*ROPE
		if step==Step.MOUNT: sit = smoothstep(.0,.44,age)
		if step==Step.EXIT: sit = 1.-smoothstep(.0,.52,age)
		kid.position = Vector3.ZERO.lerp(base+Vector3.UP*.047,sit)
		pump = velocity*.34
	else:
		if step==Step.MOUNT:
			var u := minf(1.,age/1.68)
			kid.position = Vector3(-1.47,0,0).lerp(TOP,u)
			sit = smoothstep(1.68,1.98,age)
		elif step==Step.RIDING:
			kid.position = chute(smoothstep(.0,1.35,age))
		else:
			sit = 1.-smoothstep(.0,.52,age)
			kid.position = FOOT.lerp(Vector3(1.45,0,0),1.-sit)
	kid.rotation.y = -PI*.5
	torso.position.y = lerpf(.51,.084,sit)
	torso.rotation = Vector3(pump-.09*sit,0,0)
	for j in 2:
		var leg := kid.get_child(j+1) as MeshInstance3D
		var arm := torso.get_child(j) as Node3D
		var stride := age*TAU*3./1.68+j*PI
		Art.Gait.pose(leg,stride,1.-sit,.51,.31,.0)
		leg.position.y = torso.position.y
		leg.rotation.x = lerpf(leg.rotation.x,1.45+pump,sit)
		var shin := leg.get_child(0) as Node3D
		shin.rotation.x = lerpf(shin.rotation.x,(-1.23+pump if seat else -.29),sit)
		arm.rotation.x = 2.94-pump-angle if seat else lerpf(1.04+.48*cos(stride),.82,sit)
		arm.rotation.z = (.21 if seat else .42)*(2*j-1)
		(arm.get_child(0) as Node3D).rotation.x = .11 if seat else .31+.17*pump
	Art.attention(kid,kid.global_position-kid.global_basis.z*2.+Vector3.UP*(.68+pump),age,.033)
