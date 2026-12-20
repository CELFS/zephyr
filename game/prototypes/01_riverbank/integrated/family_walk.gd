extends RefCounted

const Days := preload("days_out.gd")
const Room := preload("home_life.gd").Room
const Art := preload("play_art.gd")
const Shape := preload("shapes.gd")
enum Stage { HOME, GATHER, OUT, LOOK, CALL, BACK }
var stage := Stage.HOME
var leader := -1
var host := -1
var doorstep: Room
var distance := .0
var gate := .0
var base := .0
var lane_end := .0
var look_at_m := .0
var start := .0
var direction := 1.
var timer := .0
var outing_day := -1
var last_follow := -1000.
var picked := -1000.
var pressed := -1000.
var shown := -1000.
var visited := -1
var thanked := -1000.
var path := Curve3D.new()
var stem: MeshInstance3D
var flowers: Array[MeshInstance3D] = []
var vase: MeshInstance3D
var bags: Array[MeshInstance3D] = []
var scarf: MeshInstance3D
var water: MeshInstance3D
var threshold := .0
var supply := 2
var drink := .0
var drank := -1000.
var filled := -1000.


func setup(root: Node3D,room: Room,kids: Array[Node3D],dog: Node3D) -> void:
	var sprig := Shape.new()
	for i in 3:
		var tip := Vector3((i-1)*.075,.19+.06*sin(i*2.),.02*cos(i))
		sprig.rod(Vector3.ZERO,tip,.008,Color("69843a"),.68)
		for j in 5:
			var petal := Vector3.RIGHT.rotated(Vector3.BACK,j*TAU/5.)
			sprig.oval(tip+petal*.035,Vector3.ONE*.026,Art.Cream if i else Art.Red,0,5)
		sprig.oval(tip+Vector3.BACK*.016,Vector3.ONE*.024,Art.Honey,0,5)
	stem = sprig.place(root)
	stem.hide()
	for kid in kids:
		var bunch := MeshInstance3D.new()
		bunch.mesh = stem.mesh
		kid.get_child(0).get_child(1).get_child(0).add_child(bunch)
		bunch.position = Vector3(0,-.161,-.018)
		bunch.rotation.x = -1.
		bunch.hide()
		flowers.append(bunch)
		var satchel := Shape.new()
		var trim := Art.Teal if bags.is_empty() else Art.Red
		for side: int in [-1,1]:
			satchel.rod(Vector3(.103*side,.054,.15),Vector3(.115*side,.377,.031),.019,Art.Honey,1.,6)
		satchel.box(Vector3(0,.18,.175),Vector3(.283,.23,.112),Art.Wood)
		satchel.box(Vector3(0,.229,.229),Vector3(.298,.138,.029),trim)
		satchel.oval(Vector3(0,.187,.249),Vector3(.021,.027,.014),Art.Honey)
		for i in 6: satchel.box(Vector3((i-2.5)*.041,.082,.233),Vector3(.019,.01,.009),Art.Cream)
		var bag := satchel.place(kid.get_child(0),Vector3.ZERO,Art.Paint.paint(Art.Paint.Kind.WEAVE))
		bag.hide()
		bags.append(bag)
	var silk := Shape.new()
	for side: int in [-1,1]:
		var knot := Vector3(.134*side,.41,-.206)
		silk.triangle(knot,knot+Vector3(.009*side,-.078,.15),knot+Vector3(.025*side,-.17,.086),Art.Red)
		silk.rod(knot,knot+Vector3(.025*side,-.17,.086),.007,Art.Cream)
	scarf = silk.place(dog.get_child(0))
	scarf.hide()
	vase = MeshInstance3D.new()
	vase.mesh = stem.mesh
	room.root.add_child(vase)
	vase.position = room.desk+Vector3(-.44,.11,.19)
	vase.hide()
	var bowl := Shape.new()
	bowl.rod(Vector3.ZERO,Vector3.UP*.083,.133,Art.Teal,1.24,12)
	bowl.rod(Vector3.UP*.083,Vector3.UP*.096,.169,Art.Cream,1.,12)
	var dish := bowl.place(room.root,Vector3(-.42,.016,2.36))
	var pool := Shape.new()
	pool.rod(Vector3.ZERO,Vector3.UP*.006,.148,Color("83c9cc"),1.,12)
	pool.oval(Vector3(.059,.008,.062),Vector3(.055,.004,.016),Art.Cream,0,6)
	water = pool.place(dish,Vector3.UP*.098)


func refill(hour: float) -> bool:
	if supply>=2 or hour-filled<2. or drink>.0: return false
	supply = 2
	filled = hour
	water.show()
	return true


func _leave() -> void:
	if doorstep and doorstep.answering==host: doorstep.answering = -1
	doorstep = null


func finish() -> void:
	_leave()
	stage = Stage.HOME
	drink = .0
	leader = -1
	host = -1
	timer = .0
	distance = .0
	path.clear_points()
	stem.hide()
	for bunch in flowers: bunch.hide()
	for bag in bags: bag.hide()
	scarf.hide()


func save() -> Array:
	return [stage,leader,host,distance,timer,outing_day,last_follow,picked,pressed,shown,visited,thanked,direction,supply,drink,drank,filled]


func restore(data: Array,days: Days,room: Room,root: Node3D,entry: Vector3) -> void:
	finish()
	vase.hide()
	outing_day = -1
	last_follow = -1000.
	picked = -1000.
	pressed = -1000.
	shown = -1000.
	visited = -1
	thanked = -1000.
	direction = 1.
	supply = 2
	drank = -1000.
	filled = -1000.
	water.show()
	if data.size()<13: return
	stage = int(data[0]) as Stage
	leader = data[1]
	host = data[2]
	distance = data[3]
	timer = data[4]
	outing_day = data[5]
	last_follow = data[6]
	picked = data[7]
	pressed = data[8]
	shown = data[9]
	visited = data[10]
	thanked = data[11]
	direction = data[12]
	if data.size()>16:
		supply = data[13]
		drink = data[14]
		drank = data[15]
		filled = data[16]
		water.visible = supply>0
	if stage!=Stage.HOME:
		_trace(days,room,root,entry)
		if stage==Stage.CALL and host>=0:
			doorstep = days.people[host].room
			doorstep.answering = host
		_display()


func together() -> bool:
	return stage!=Stage.HOME and leader<0


func _available(a: Days.Local,r: Room,days: Days) -> bool:
	return a.room==r and a.indoors and not (a.heading_out or a.freight or a.unpacking or a.social.visit>=0 or a.bed_step>0 or a.dish>=0 or days._bedtime(a))


func _ground(days: Days,r: Room,p: Vector3) -> Vector3:
	var q := days.paths.ground(Vector2(p.x,p.z))
	var local := r.root.to_local(q)
	var height := r.root.position.y
	if absf(local.x)<.68 and height>.0:
		var depth := ceili(height/.16)*.245
		q.y = maxf(q.y,r.root.global_position.y-height*clampf((local.z-2.17)/depth,.0,1.))
	return q


func _porch(days: Days,r: Room,root: Node3D,reverse: bool) -> void:
	var turn := days.paths.doorstep(days.paths.tracks[r.route],r.door)
	for j in 17:
		var p := turn.origin+turn.basis.z*(.4*(16-j if reverse else j))
		path.add_point(root.to_local(_ground(days,r,p)))


func _trace(days: Days,r: Room,root: Node3D,entry: Vector3) -> void:
	path.clear_points()
	if leader<0: path.add_point(entry-Vector3.RIGHT*signf(entry.x)*1.56)
	path.add_point(entry)
	base = path.get_baked_length()
	path.add_point(root.to_local(r.root.to_global(Vector3(0,0,2.37))))
	threshold = path.get_baked_length()
	_porch(days,r,root,true)
	gate = path.get_baked_length()
	var lane := days.paths.tracks[r.route]
	start = days.paths.gate_at(lane,r.door)
	var end := clampf(start+direction*14.,0.,lane.get_baked_length())
	if host>=0: end = days.paths.gate_at(lane,days.people[host].room.door)
	var count := maxi(1,ceili(absf(end-start)/.56))
	for j in range(1,count+1):
		var q := lane.sample_baked(lerpf(start,end,float(j)/count))
		path.add_point(root.to_local(days.paths.ground(Vector2(q.x,q.z))))
	lane_end = path.get_baked_length()
	look_at_m = lerpf(gate,lane_end,.64)
	if host>=0: _porch(days,days.people[host].room,root,false)
	var shoulder := path.sample_baked(look_at_m)
	var axis := path.sample_baked(look_at_m+.34)-shoulder
	var spot := root.to_global(shoulder+axis.cross(Vector3.UP).normalized()*.69)
	stem.position = root.to_local(days.paths.ground(Vector2(spot.x,spot.z)))


func _display() -> void:
	scarf.show()
	for bag in bags: bag.visible = together()
	var found := picked>=.0 and floori(picked/24.)==outing_day
	stem.visible = together() and not found
	for i in 2: flowers[i].visible = together() and found and i==outing_day%2


func start_walk(days: Days,r: Room,root: Node3D,entry: Vector3,hour: float,with_adult: int) -> void:
	leader = with_adult
	if leader>=0:
		var a := days.people[leader]
		var at_gate := days.paths.gate_at(days.paths.tracks[r.route],r.door)
		direction = a.direction if absf(a.at-at_gate)<.2 else signf(a.at-at_gate)
		last_follow = hour
	else:
		outing_day = floori(hour/24.)
		direction = 1. if outing_day%2==0 else -1.
		var lane := days.paths.tracks[r.route]
		var nearest := 23.
		for other in days.hearths.rooms:
			if other==r or other.route!=r.route or other.door<0 or days.visiting_rooms.has(other): continue
			var gap := days.paths.gate_at(lane,other.door)-days.paths.gate_at(lane,r.door)
			if absf(gap)>nearest: continue
			for id in other.company:
				if not _available(days.people[id],other,days): continue
				host = id
				direction = signf(gap)
				nearest = absf(gap)
				break
	_trace(days,r,root,entry)
	stage = Stage.GATHER
	distance = base
	_display()


func target(index: int) -> Vector3:
	var trail := .0 if leader>=0 else .78*index
	var d := clampf(distance-trail,.0,path.get_baked_length())
	var p := path.sample_baked(d)
	if d>gate+.5 and d<lane_end-.5:
		var axis := path.sample_baked(d+.24)-p
		p += axis.cross(Vector3.UP).normalized()*(.24 if index==1 else -.24)
	return p


func advance(days: Days,r: Room,dt: float,hour: float,ready: bool,allowed: bool) -> String:
	timer += dt
	if not allowed or (leader>=0 and hour-last_follow>.68):
		stage = Stage.BACK
	match stage:
		Stage.GATHER:
			if ready:
				stage = Stage.OUT
				timer = .0
			elif timer>7.: stage = Stage.BACK
		Stage.OUT:
			if leader>=0:
				var a := days.people[leader]
				var ahead := (a.at-start)*direction
				if a.indoors or a.crossing or a.route!=r.route or a.homeward or a.action!=Days.Hobby.WALK or ahead<-.4 or ahead>15.:
					stage = Stage.BACK
				else:
					distance = move_toward(distance,minf(lane_end,gate+maxf(.0,ahead-.89)),dt*2.68)
			else:
				var goal := path.get_baked_length() if floori(picked/24.)==outing_day else look_at_m
				distance = move_toward(distance,goal,dt*1.28)
				if distance==goal:
					timer = .0
					if goal==look_at_m:
						stage = Stage.LOOK
						return "WALK_FLOWER"
					stage = Stage.BACK
					if host>=0:
						var a := days.people[host]
						if _available(a,a.room,days) and a.room.company.has(host) and not days.visiting_rooms.has(a.room):
							stage = Stage.CALL
							doorstep = a.room
							doorstep.answering = host
							a.stop = maxf(a.stop,hour+.1)
							a.glance = a.room.root.to_global(Vector3(0,1.,2.4))
							a.pause = 3.3
							a.heart.smile = .93
							a.lonely = maxf(.0,a.lonely-.18)
							var again := visited==host
							visited = host
							return "WALK_AGAIN" if again else "WALK_CALL"
						return "WALK_LATER"
		Stage.LOOK:
			if timer>2.4:
				picked = hour
				_display()
				stage = Stage.OUT
				timer = .0
		Stage.CALL:
			if timer>4.6 or not _available(days.people[host],days.people[host].room,days): stage = Stage.BACK
		Stage.BACK:
			_leave()
			var stop := threshold+(1.56 if leader<0 else .0)
			if drink>.0:
				drink = maxf(.0,drink-dt)
				if drink<=.0:
					supply -= 1
					water.visible = supply>0
					drank = hour
			else:
				var last := distance
				distance = move_toward(distance,base,dt*(1.51 if leader<0 else 2.17))
				if allowed and last>stop and distance<=stop and supply>0 and hour-drank>1.:
					distance = stop
					drink = 1.85
			if distance<=base and (ready or timer>90.):
				if together() and picked>pressed: pressed = hour
				finish()
	return ""
