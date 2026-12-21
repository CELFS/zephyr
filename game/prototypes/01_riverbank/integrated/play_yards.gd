extends Node3D

signal wheel_spun(route: int)
signal ball_moved(yard: Yard)
signal ball_delivered(yard: Yard)

const Days := preload("days_out.gd")
const Rooms := preload("home_life.gd")
const Habits := preload("household_habits.gd")
const Sounds := preload("close_sounds.gd")
const Art := preload("play_art.gd")
const Shape := preload("shapes.gd")
const Gait := preload("gait.gd")
const Walk := preload("family_walk.gd")
const Ride := preload("playground_rides.gd")
const Kind := Ride.Kind
const SITES := {
	0:[0,Kind.SWING,Color("ed6846")],4:[1,Kind.SLIDE,Color("409cc1")],9:[0,Kind.SEESAW,Color("edb137")],
	10:[0,Kind.SLIDE,Color("9170be")],11:[0,Kind.SWING,Color("e57996")],12:[0,Kind.SEESAW,Color("40ad86")]
}
const BALL := Vector3(-1.,.13,1.21)

class Yard:
	var room: Rooms.Room
	var root: Node3D
	var ride := Ride.new()
	var walk := Walk.new()
	var kin := preload("family_keepsakes.gd").new()
	var plank: Node3D
	var greetings: Dictionary[int,float] = {}
	var family_time := -1000.
	var cheer := .0
	var bow := .0
	var greeting_for := -1
	var rotor: MeshInstance3D
	var paper: Mesh
	var flag: MeshInstance3D
	var invitation := ""
	var invited := -1000.
	var last_spin := -INF
	var replies := 0
	var ball: Node3D
	var dog: Node3D
	var children: Array[Node3D] = []
	var door: Vector3
	var stride := Vector3.ZERO
	var phase := .0
	var tilt := .0
	var speed := .0
	var air := .0
	var last := -1000.
	var helped := -1000.
	var greeting := -1000.
	var scan := .0
	var carrying := false
	var chasing := false
	var turn := 0
	var rest := .0
	var visitor := -1
	var called := .0
	var rolling := Vector3.ZERO
	var seated := .0
	var entry: Vector3
	var active := false
	var delay := .0
	var rain := .0
	var breeze := .0
	var kick := .0
	var recalled := -1000.
	var invite := -1000.

var courts: Array[Yard] = []
var days: Days
var habits: Habits


func setup(walks: Days,routines: Habits) -> void:
	days = walks
	habits = routines
	days.home_arrival.connect(_homecoming)
	days.flower_visit.connect(_arrange)
	var source := Art.play_set()
	for r in walks.hearths.rooms:
		if not SITES.has(r.route) or SITES[r.route][0]!=r.door: continue
		var y := Yard.new()
		y.room = r
		y.root = source if courts.is_empty() else source.duplicate()
		add_child(y.root)
		y.rotor = y.root.get_node("Wheel")
		y.ball = y.root.get_node("Ball")
		y.children = [y.root.get_node("RedCoat"),y.root.get_node("TealCoat")]
		y.dog = y.root.get_node("Puppy")
		courts.append(y)
	var lanes := days.paths.tracks.duplicate()
	lanes.append_array(days.paths.upland)
	for link in days.paths.passes: lanes.append(link.lane)
	for y in courts:
		var type: Kind = SITES[y.room.route][1]
		y.paper = Art.pinwheel([SITES[y.room.route][2],Art.Cream])
		y.rotor.mesh = y.paper
		y.flag = MeshInstance3D.new()
		y.flag.position = Vector3(1.68,1.13,-.61)
		y.flag.visibility_range_end = 26.
		y.flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		y.flag.hide()
		y.root.add_child(y.flag)
		Ride.build(y.root,type)
		y.ride.setup(y.root,type,y.children)
		y.plank = y.root.get_node_or_null("Beam")
		_place(y,lanes)
		y.walk.setup(y.root,y.room,y.children,y.dog)
		y.kin.setup(y.room,y.root)
		y.root.hide()


# Reserve the whole deck and its ramp before comparing slopes. The baked lanes
# are spaced at .26 m or less, including the passes between settlements.
func _clearance(at: Vector2,traffic: PackedVector2Array) -> float:
	var gate := at+Vector2(-signf(at.x)*2.,1.24)
	var door := Vector2(0,2.37)
	var gap := 4.
	for p in traffic:
		var d := p-at
		var edge := d.clamp(Vector2(-2.13,-1.3),Vector2(2.13,2.3))
		var ramp := Geometry2D.get_closest_point_to_segment(p,door,gate)
		gap = minf(gap,minf(d.distance_to(edge),p.distance_to(ramp)-.46))
		if gap<1.5: break
	return gap


func _place(y: Yard,lanes: Array) -> void:
	var r := y.room
	var traffic := PackedVector2Array()
	var local := r.root.global_transform.affine_inverse()
	for lane: Curve3D in lanes:
		for p in lane.get_baked_points():
			if absf(p.x-r.root.global_position.x)>16. or absf(p.z-r.root.global_position.z)>16.: continue
			var point := local*p
			traffic.append(Vector2(point.x,point.z))
	# Neighbours also walk between their front steps and the road.
	for other in days.hearths.rooms:
		if other==r or other.root.global_position.distance_squared_to(r.root.global_position)>24.*24.: continue
		for i in 37:
			var p := local*other.root.to_global(Vector3(0,0,2.2+i*.19))
			traffic.append(Vector2(p.x,p.z))
	var best := INF
	# Stay on the house side of the lane and choose the gentler shoulder.
	for side: int in [-1,1]:
		for x in [5.37,6.25,7.25]:
			for z in [2.35,2.75,3.1,3.8,4.55]:
				var at := Vector2(side*x,z)
				var gap := _clearance(at,traffic)
				if gap<1.5: continue
				var p := r.root.to_global(Vector3(at.x,0,at.y))
				var center := days.paths.ground(Vector2(p.x,p.z))
				var low := center.y
				var high := low
				for i in 6:
					for j in 5:
						var q := center+r.root.global_basis*Vector3(-2.13+.852*i,0,-1.3+.9*j)
						var h := days.paths.ground(Vector2(q.x,q.z)).y
						low = minf(low,h)
						high = maxf(high,h)
				var cost: float = high-low+absf(high-r.root.global_position.y)*.78+.15*x+.14*absf(z-2.)-.15*gap
				if cost>=best: continue
				best = cost
				center.y = high+.145
				y.root.global_transform = Transform3D(r.root.global_basis,center)
	assert(best<INF,"No clear playground site")
	y.door = y.root.to_local(r.root.to_global(Vector3(0,0,2.37)))
	y.entry = Vector3(signf(y.door.x)*2.,0,1.24)
	var court := Shape.new()
	for j: int in [-1,1]:
		for z in [-.96,-.18,.55,2.18]:
			var edge := Vector3(2.075*j,0,z)
			court.rod(edge,edge+Vector3.UP*.72,.046,Art.Wood,.93,7)
		var rail := Vector3(2.075*j,.68,-.96)
		court.rod(rail,rail+Vector3.BACK*(1.51 if j==signf(y.door.x) else 3.14),.036,Art.Honey)
	for i in 7:
		var edge := Vector3(2.075*(i-3)/3.,0,2.18)
		court.rod(edge,edge+Vector3.UP*.55,.033,Art.Wood)
		court.oval(edge+Vector3.UP*.56,Vector3.ONE*.045,Art.Teal)
	court.rod(Vector3(-2.075,.5,2.18),Vector3(2.075,.5,2.18),.033,Art.Honey)
	for i in 18:
		var z := (i-8.5)*.194+.52
		court.box(Vector3(0,-.048,z),Vector3(4.23,.096,.191),Color("b47c4f").lightened(.05*(i%3)))
	for i in 5:
		var x := (i-2)*.98
		court.box(Vector3(x,-.163,.52),Vector3(.146,.14,3.47),Art.Wood)
		for z in [-1.,.6,2.]:
			court.rod(Vector3(x,-.18,z),Vector3(x,-3.,z),.091,Art.Wood,1.22,7)
	for j: int in [-1,1]:
		court.box(Vector3(0,-.111,.52+j*1.73),Vector3(4.24,.219,.074),Art.Wood)
		court.box(Vector3(2.088*j,-.119,.52),Vector3(.072,.235,3.51),Art.Wood)
		for i in 7:
			var post := Vector3(.53*(i-3),-.082,.52+1.78*j)
			court.oval(post,Vector3.ONE*.024,Art.Honey,0,5)
	var span := y.entry-y.door
	var across := span.cross(Vector3.UP).normalized()
	var basis := Basis(across,Vector3.UP,across.cross(Vector3.UP))
	var count := ceili(span.length()/.24)
	for i in count:
		var here := y.door.lerp(y.entry,(i+.5)/count)
		court.box(here-Vector3.UP*.058,Vector3(.91,.115,.245),Art.Honey if i%3 else Color("b37941"),basis)
		if i%4==1:
			for j: int in [-1,1]:
				var post := here+across*.421*j
				court.rod(post-Vector3.UP*2.9,post+Vector3.UP*.61,.043,Art.Wood)
	for j: int in [-1,1]:
		var rail := across*.421*j+Vector3.UP*.58
		court.rod(y.door+rail,y.entry+rail,.035,Art.Wood)
	for i in 8:
		var angle := i*PI*.25
		court.box(Vector3(.38*cos(angle),.006,1.25+.38*sin(angle)),Vector3(.25,.008,.026),Art.Cream,Basis(Vector3.UP,PI*.5-angle))
	court.place(y.root,Vector3.ZERO,Art.Paint.paint(Art.Paint.Kind.TIMBER))
	# Only the deck and the approach obstruct flight. The slats share two simple shapes.
	var floor_body := StaticBody3D.new()
	y.root.add_child(floor_body)
	_surface(floor_body,Vector3(0,-.09,.52),Basis.IDENTITY,Vector3(4.22,.18,3.49))
	_surface(floor_body,(y.entry+y.door)*.5-Vector3.UP*.053,Basis.looking_at(span.normalized(),Vector3.UP),Vector3(.91,.106,span.length()))


func _surface(parent: StaticBody3D,center: Vector3,frame: Basis,size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var hit := CollisionShape3D.new()
	hit.shape = shape
	hit.transform = Transform3D(frame,center)
	parent.add_child(hit)


func reset() -> void:
	for y in courts:
		y.ride.restore([])
		y.kin.restore([],y.room)
		y.walk.restore([],days,y.room,y.root,y.entry)
		y.greetings.clear()
		y.family_time = -1000.
		y.cheer = .0
		y.bow = .0
		y.greeting_for = -1
		y.helped = -1000.
		y.greeting = -1000.
		y.last = -1000.
		y.root.hide()
		y.delay = .0
		y.recalled = -1000.
		y.invite = -1000.
		y.kick = .0
		y.active = false
		y.visitor = -1
		y.called = .0
		y.scan = .0
		y.phase = .0
		y.stride = Vector3.ZERO
		y.rotor.rotation.z = .0
		y.rotor.mesh = y.paper
		y.last_spin = -INF
		y.invited = -1000.
		y.invitation = ""
		y.flag.hide()


func snapshot() -> Dictionary:
	var rows := {}
	for y in courts:
		rows[y.room.route] = [y.helped,y.greeting,y.turn,y.carrying,y.chasing,y.ball.position,y.rolling,y.dog.position,y.tilt,y.speed,y.air,y.seated,y.children[0].position,y.children[1].position,y.rest,y.last,y.phase,y.stride,y.called,y.rotor.rotation.z,y.kick,y.recalled,y.invite,y.ride.save(),y.greetings.duplicate(),y.family_time,y.greeting_for,y.bow,y.walk.save(),y.kin.save(),y.invited]
	return rows


func restore(rows: Dictionary) -> void:
	reset()
	for y in courts:
		if not rows.has(y.room.route): continue
		var data: Array = rows[y.room.route]
		y.helped = data[0]
		y.greeting = data[1]
		y.turn = data[2]
		y.carrying = data[3]
		y.chasing = data[4]
		y.ball.position = data[5]
		y.rolling = data[6]
		y.dog.position = data[7]
		y.tilt = data[8]
		y.speed = data[9]
		y.air = data[10]
		y.seated = data[11]
		y.children[0].position = data[12]
		y.children[1].position = data[13]
		y.rest = data[14]
		y.last = data[15]
		y.active = true
		y.phase = data[16]
		y.stride = data[17]
		y.called = data[18]
		y.rotor.rotation.z = data[19]
		y.kick = data[20]
		y.recalled = data[21]
		y.invite = data[22] if data.size()>22 else -1000.
		if data.size()>=28:
			y.ride.restore(data[23])
			y.greetings.assign(data[24])
			y.family_time = data[25]
			y.greeting_for = data[26]
			y.bow = data[27]
			if data.size()>28: y.walk.restore(data[28],days,y.room,y.root,y.entry)
			if data.size()>29: y.kin.restore(data[29],y.room)
			if data.size()>30: y.invited = data[30]
		elif not y.plank:
			y.last = -1000.
		if y.plank: y.plank.rotation.z = y.tilt


func _say(who: Node3D,key: String) -> bool:
	var story := days._homes._trade._porch._story
	if story.caption_time<=.0 and days._quiet<=.0 and habits._near(who.global_position):
		story.say(who,"OUT_"+key)
		days._quiet = 4.3
		return true
	return false


func _praise(y: Yard,adult: Days.Local,i: int) -> void:
	adult.heart.smile = .92
	adult.lonely = maxf(.0,adult.lonely-.16)
	var line := "PLAY_PROUD"
	if y.ride.wind_day==y.ride.last_day[i]: adult.rhythm.know_wind(y.helped,"WIND_PLAY")
	if y.ride.shared[i]==2: line = "PLAY_BADGE"
	elif y.ride.wind_day==y.ride.last_day[i]: line = "PLAY_WIND_STORY"
	if adult.body.visible and habits._near(adult.body.position):
		if adult.indoors: days._say(adult,line)
		else: days.reply(adult,line)


func _arrange(a: Days.Local,r: Rooms.Room,hour: float) -> void:
	if a.room!=r or a.heading_out or a.freight or a.unpacking or a.dish>=0 or a.rhythm.gesture>.0 or a.source_bed>=0 or days._bedtime(a): return
	for y in courts:
		if y.room!=r: continue
		var trip := y.walk
		if trip.pressed<=trip.shown or hour-trip.pressed>20.: return
		if r.root.to_local(a.body.position).distance_squared_to(r.desk) > 2.12: return
		trip.shown = hour
		y.kin.hang_print()
		if floori(trip.thanked/24.)==floori(trip.picked/24.): a.rhythm.know_wind(hour,"WIND_FLOWERS")
		trip.vase.show()
		a.glance = trip.vase.global_position
		a.pause = 2.25
		a.heart.smile = .88
		habits._hand(a,Habits.Gesture.SERVE,2.18)
		if a.body.visible: days._say(a,"WALK_VASE")
		return


func _set_out(y: Yard,hour: float,time: float,playing: bool,outside: bool) -> void:
	var walk := y.walk
	if y.kin.served>y.kin.fed or y.kin.solo>.0 or y.kin.adult>=0: return
	if not outside or y.rain>.29 or y.carrying or y.chasing or y.called>.0 or walk.stage!=Walk.Stage.HOME: return
	if playing and y.seated<=.0 and y.ride.step==Ride.Step.FREE and walk.outing_day<floori(hour/24.):
		if (time>=9. and time<10.4) or (time>=15.35 and time<16.93):
			walk.start_walk(days,y.room,y.root,y.entry,hour,-1)
			_say(y.children[0],"WALK_TOGETHER")
			return
	if hour-walk.last_follow<2.5 or time>18.65: return
	var at_gate := days.paths.gate_at(days.paths.tracks[y.room.route],y.room.door)
	var companion := -1
	for id in y.room.family:
		var a := days.people[id]
		if a.indoors or a.homeward or a.crossing or a.route!=y.room.route or a.action!=Days.Hobby.WALK or a.package or a.freight: continue
		if absf(a.at-at_gate)>3.2 or a.stop-hour<.16 or a.rhythm.expected>=0 or a.social.partner>=0: continue
		if companion<0 or id==y.kin.best_friend: companion = id
	if companion>=0:
		walk.start_walk(days,y.room,y.root,y.entry,hour,companion)
		var chosen := days.people[companion]
		if chosen.body.visible: days._say(chosen,"PUP_FOLLOW")


func _walk(y: Yard,dt: float,hour: float,playing: bool,outside: bool,scan: bool) -> void:
	var w := y.walk
	var ready := false
	if w.stage==Walk.Stage.GATHER or w.stage==Walk.Stage.BACK and w.distance<=w.base:
		ready = y.dog.position.distance_squared_to(w.target(2))<.025
		if w.together():
			for i in 2: ready = ready and y.children[i].position.distance_squared_to(w.target(i))<.025
	var allowed := playing if w.together() else outside
	if allowed and scan:
		allowed = days._wind.climate.rainfall(y.dog.global_position)<.46
	var last_drink := w.drink
	var line := w.advance(days,y.room,dt,hour,ready,allowed)
	var drawing := y.kin.draw_together(days,w,hour)
	if not drawing.is_empty(): _say(y.kin.guest,drawing)
	if w.drink>last_drink and habits._near(w.water.global_position):
		habits.sound.hit(w.water.global_position,Sounds.Kind.LAP,.17)
	if w.stem.visible:
		w.stem.rotation.z = sin(y.phase*3.5)*(.09+.04*y.breeze)
	if w.scarf.visible: w.scarf.rotation.x = .06*sin(y.stride.z)+.018*y.breeze
	if w.stage==Walk.Stage.LOOK and days._wind.count>days._wind.swirl_count:
		var point := w.stem.global_position+Vector3.UP*.18
		if hour-w.thanked>1. and days._wind.sample_at(point,false,true,true,true).length_squared()>.16:
			w.thanked = hour
			y.helped = hour
			line = "WALK_BREEZE"
	if line.is_empty(): return
	if w.stage==Walk.Stage.CALL:
		var host := days.people[w.host]
		habits._hand(host,Habits.Gesture.WAVE,2.86)
		days._say(host,line)
	else: _say(y.children[0],line)


func _homecoming(a: Days.Local,r: Rooms.Room,hour: float) -> void:
	if a.room!=r or a.freight or a.package or days._bedtime(a) or a.rhythm.bundle>=0 or a.dish>=0 or a.heading_out: return
	for y in courts:
		if y.room!=r: continue
		y.greetings[a.id] = hour
		var meal := y.kin.serve_pet(days,a,hour)
		var refilled := y.walk.refill(hour)
		if meal or refilled:
			a.glance = y.kin.dog_food.global_position if meal else y.walk.water.global_position
			a.pause = 1.79
			habits._hand(a,Habits.Gesture.SERVE,1.65)
			if a.body.visible and habits._near(a.body.position):
				days._say(a,"PUP_FOOD" if meal else "PUP_WATER")
				habits.sound.hit(y.walk.water.global_position,Sounds.Kind.BOWL,.14)
			return
		if hour-y.family_time<.5 or y.ride.first<0: return
		var i := y.ride.share()
		if i<0: return
		y.family_time = hour
		a.glance = y.root.global_position+Vector3.UP
		a.pause = maxf(a.pause,1.63)
		_praise(y,a,i)
		return


func _notice(y: Yard,hour: float) -> void:
	y.visitor = -1
	var best := 34.
	for a in days.people:
		if a.route!=y.room.route or a.indoors or a.crossing or a.freight or a.package or not a.body.visible: continue
		if a.action not in [Days.Hobby.WALK,Days.Hobby.REST,Days.Hobby.GATHER] or a.social.visit>=0: continue
		var p := y.root.to_local(a.body.position)
		if p.z<2. or p.length_squared()>34.: continue
		var score := p.length_squared()
		if a.room==y.room: score -= 13.
		score -= minf(9.,y.kin.pet_days.get(a.id,0)*2.)
		if hour-y.greetings.get(a.id,-1000.)<96.: score -= 6.
		if score<best:
			best = score
			y.visitor = a.id
	if y.visitor<0: return
	var adult := days.people[y.visitor]
	if adult.pause>.0 or adult.rhythm.gesture>.0 or adult.rhythm.expected>=0 or adult.homeward or adult.social.partner>=0 or adult.source_bed>=0 or days._bedtime(adult): return
	var family := adult.room==y.room
	var watching := family and y.active and hour-y.family_time>1. and y.children[0].visible and y.children[1].visible
	if hour-y.greeting<2. and not watching: return
	var familiar: bool = hour-y.greetings.get(adult.id,-1000.)<96.
	y.greetings[adult.id] = hour
	y.greeting = hour
	y.greeting_for = adult.id
	adult.pause = 1.63
	adult.glance = y.dog.global_position
	adult.heart.smile = .78
	habits._hand(adult,Habits.Gesture.WAVE,1.58)
	if watching:
		y.family_time = hour
		y.cheer = 2.56
		var i := y.ride.share()
		adult.glance = y.children[maxi(i,0)].global_position+Vector3.UP
		adult.pause = y.cheer
		if i>=0:
			_praise(y,adult,i)
		else: days._say(adult,"PLAY_WATCH")
	else:
		days._say(adult,"PUP_KNOWS" if familiar else "PUP_HOME" if family else "PUP_PATH")


func _wind(y: Yard,hour: float,playing: bool,outside: bool) -> void:
	var wind := days._wind
	if wind.count<=wind.swirl_count: return
	var puff := wind.sample_at(y.rotor.global_position,false,true,true,true).length()
	if puff>.42:
		if wind.elapsed-y.last_spin>1.6:
			y.last_spin = wind.elapsed
			wheel_spun.emit(y.room.route)
		y.air = minf(9.,y.air+puff*.36)
		if playing and y.walk.stage==Walk.Stage.HOME and hour-y.helped>.12:
			y.ride.wind_day = floori(hour/24.)
			y.helped = hour
			if y.replies>0: _say(y.children[y.turn],"RELAY_TWO" if y.replies==2 else "RELAY_ONE")
			else: _say(y.children[y.turn],"SLIDE_SPIN" if y.ride.kind==Kind.SLIDE else "PLAY_SPIN")
	if not outside or y.walk.stage!=Walk.Stage.HOME: return
	if y.carrying:
		if wind.sample_at(y.ball.global_position,false,true,true,true).length_squared()>.16: y.called = 1.4
		return
	var flow := wind.sample_at(y.ball.global_position,false,true,true,true)
	if playing and flow.length_squared()>.16:
		y.rolling = (y.root.global_basis.inverse()*flow).slide(Vector3.UP).limit_length(2.8)
		if y.rolling.length_squared()>.12: ball_moved.emit(y)
		y.chasing = true
		if hour-y.helped>.12: _say(y.children[y.turn],"PLAY_FETCH")
		y.helped = hour
	elif wind.sample_at(y.dog.global_position+Vector3.UP*.39,false,true,true,true).length_squared()>.16:
		y.called = 2.4


# The bridge is the only way onto the deck. Pass the end of the beam before turning.
func _path(y: Yard,p: Vector3,goal: Vector3,leaving: bool) -> Vector3:
	var side := signf(y.entry.x)
	if p.x*side>2.001: return y.door if leaving else y.entry
	if leaving:
		if p.distance_squared_to(y.entry)<.002: return y.door
		if p.z<1.15: return Vector3(p.x,0,1.24)
		return y.entry
	if p.z>.74 and goal.z<.5 and absf(p.x-goal.x)>.13: return Vector3(goal.x,0,1.24)
	return goal


func _unshared_turn(y: Yard,i: int) -> bool:
	return y.last-y.family_time>.5 and y.ride.practice[i]>y.ride.shared[i] and y.ride.last_day[i]==floori(y.last/24.)


func _kid(y: Yard,i: int,dt: float,playing: bool,ride: bool) -> bool:
	var kid := y.children[i]
	var side := 2*i-1
	var taking_turn := y.ride.step!=Ride.Step.FREE
	if taking_turn and i==y.ride.rider and y.ride.step in [Ride.Step.MOUNT,Ride.Step.RIDING,Ride.Step.EXIT]:
		y.ride.pose(kid)
		return false
	var seat := y.plank.transform*Vector3(1.04*side,.086,0) if y.plank else Vector3.ZERO
	var goal := Vector3(seat.x,0,0) if ride else Vector3(1.39*side,0,1.23)
	var outing := y.walk.together()
	var supper := y.kin.adult>=0
	var indoors := y.room.root.to_local(kid.global_position).z<2.35
	if outing: goal = y.walk.target(i)
	elif taking_turn: goal = y.ride.mark(i)
	elif supper:
		var station := y.room.desk+y.room.BOARD+Vector3(.45*side,-.795,0)
		goal = y.root.to_local(y.room.root.to_global(station))
	elif not playing: goal = y.door
	var distance := kid.position.distance_to(goal)
	var was_visible := kid.visible
	kid.visible = supper or outing or playing or distance>.06
	if not kid.visible:
		if not playing and distance<=.06 and was_visible and _unshared_turn(y,i):
			for id in y.room.company:
				var adult := days.people[id]
				if not adult.indoors or adult.room!=y.room or adult.heading_out or adult.unpacking or adult.bed_step>0 or adult.dish>=0: continue
				_homecoming(adult,y.room,y.last)
				if y.family_time==y.last:
					habits._hand(adult,Habits.Gesture.WAVE,1.53)
					break
		return false
	var moving := distance>.025 and y.seated<=.0
	if playing and i==1 and y.rest>2.51 and kid.position==y.door:
		kid.hide()
		return false
	var waypoint := goal if outing or indoors else _path(y,kid.position,goal,not playing and not taking_turn)
	if supper and not indoors and kid.position.distance_squared_to(y.door)<.025: waypoint = goal
	if taking_turn and absf(kid.position.x)<=2.001:
		# Approach beside the ride and return along the outer rail.
		if i!=y.ride.rider and kid.position.z<1.55: waypoint = Vector3(kid.position.x,0,1.59)
		elif i==y.ride.rider and y.ride.step==Ride.Step.APPROACH and absf(kid.position.x-goal.x)>.09:
			waypoint = Vector3(goal.x,0,.77)
	var step := kid.position.move_toward(waypoint,dt*(1.45+.13*i)) if moving else kid.position
	var look := step-kid.position if moving else Vector3(-side,0,0)
	if not moving and outing:
		look = y.walk.stem.position-kid.position if y.walk.stage==Walk.Stage.LOOK else y.children[1-i].position-kid.position
	if outing and i==0 and y.walk.stage==Walk.Stage.CALL: look = y.root.to_local(y.kin.sketch.global_position)-step
	if not moving and supper: look = y.root.to_local(y.room.board())-step
	if not moving and taking_turn and i!=y.ride.rider:
		look = y.children[y.ride.rider].position-kid.position
	if look.slide(Vector3.UP).length_squared()>.00001:
		kid.rotation.y = lerp_angle(kid.rotation.y,atan2(-look.x,-look.z),1.-exp(-dt*10.))
	y.stride[i] += kid.position.distance_to(step)*8.
	kid.position = step
	var chest := kid.get_child(0) as Node3D
	chest.position.y = lerpf(.51,seat.y+.075,y.seated)+.011*sin(y.phase*3.+i)
	chest.rotation.x = -.1*y.seated+.048*sin(y.phase*3.+i)
	var sway := sin(y.stride[i]) if moving else .0
	chest.rotation.y = lerp_angle(chest.rotation.y,-.084*sway,1.-exp(-dt*11.))
	chest.rotation.z = lerp_angle(chest.rotation.z,.044*sway,1.-exp(-dt*11.))
	for j in 2:
		var leg := kid.get_child(j+1) as MeshInstance3D
		var arm := chest.get_child(j) as Node3D
		var phase := y.stride[i]+PI*j
		Gait.pose(leg,phase,1. if moving else .0,.51,.49,.0)
		var shin := leg.get_child(0) as Node3D
		leg.position.y = chest.position.y
		leg.rotation.x = lerpf(leg.rotation.x,1.43,y.seated)
		shin.rotation.x = lerpf(shin.rotation.x,-1.18+.13*sin(y.phase*3.+i),y.seated)
		if y.kick>.0 and y.turn==i and j==0:
			leg.rotation.x += .94*sin(PI*y.kick/.43)
		arm.rotation.x = lerpf(-.52*cos(phase) if moving else .17,1.05,y.seated)
		arm.rotation.z = .0
		if supper and not moving:
			chest.rotation.x = -.16
			arm.rotation.x = 1.18+.22*sin(y.phase*3.+i+j)
		elif outing and y.walk.stage==Walk.Stage.CALL and i==0:
			arm.rotation.x = 1.18+.31*sin(y.walk.timer*4.+PI*j)
			chest.rotation.x = -.22
		elif outing and j==1 and y.walk.flowers[i].visible: arm.rotation.x = 1.
		elif outing and not moving and y.walk.stage==Walk.Stage.LOOK:
			chest.rotation.x = -.47
			arm.rotation.x = .58
		elif not moving and y.seated<.1 and playing and j==1 and (y.walk.stage==Walk.Stage.CALL or taking_turn or y.cheer>.0 or y.called>.0 or y.visitor>=0 or i==y.turn and y.chasing):
			arm.rotation.x = 2.21+.31*sin(y.phase*6.)
		var elbow := arm.get_child(0) as Node3D
		var bend := .25+.13*cos(phase) if moving else .13
		if supper and not moving: bend = 1.04+.39*sin(y.phase*3.+i+j)
		elif arm.rotation.x>1.8: bend = .47+.21*cos(y.phase*6.)
		elif outing and j==1 and y.walk.flowers[i].visible: bend = .61
		elbow.rotation.x = lerp_angle(elbow.rotation.x,bend,1.-exp(-dt*11.))
	var focus := kid.global_position-kid.global_basis.z*1.6+Vector3.UP*1.01
	if supper: focus = y.room.board()
	elif y.called>.0 or y.cheer>.0: focus = days._wind.player.position
	elif not moving and playing and not outing:
		focus = y.ball.global_position if y.chasing or y.carrying or y.seated<.1 else y.children[1-i].global_position+Vector3.UP
	Art.attention(kid,focus,y.phase+i*1.7,dt)
	return distance<.04


func _dog(y: Yard,dt: float,playing: bool,outside: bool,hour: float) -> void:
	var dog := y.dog
	var target := Vector3(1.76,0,.47)
	var on_walk := y.walk.stage!=Walk.Stage.HOME
	var food := not on_walk and y.kin.served>y.kin.fed and not y.carrying and not y.chasing
	var play := not food and not on_walk and playing and y.seated<=.0 and y.ride.step==Ride.Step.FREE
	if play and not y.chasing and not y.carrying and y.rest<=.0 and y.children[y.turn].position.distance_to(y.ball.position)<.88:
		y.chasing = true
		y.kick = .43
		y.rolling = Vector3(2.74*(1-2*y.turn),0,.28)
		habits.sound.hit(y.ball.global_position,Sounds.Kind.CLOTH,.21)
	if not playing and outside and not food and not on_walk and y.visitor<0 and y.called<=.0 and hour-y.kin.last_game>1.3:
		y.kin.last_game = hour
		y.kin.solo = 8.
	if on_walk:
		target = y.walk.target(2)
	elif food:
		target = y.door
	elif y.kin.solo>.0 and outside:
		target = y.ball.position.slide(Vector3.UP)
		if dog.position.distance_squared_to(target)<.11 and y.rolling.length()<.14:
			y.rolling = Vector3(-1.84 if target.x>.0 else 1.84,0,.31 if target.z<1.24 else -.31)
	elif not outside:
		target = y.door
		y.carrying = false
		y.chasing = false
	elif y.carrying:
		target = Vector3(1.06*(2*y.turn-1),0,1.22)
	elif y.chasing:
		target = y.ball.position.slide(Vector3.UP)
	elif y.called>.0:
		target = y.root.to_local(days._wind.player.position).clamp(Vector3(-1.84,0,.71),Vector3(1.84,0,2.05))
	elif y.visitor>=0:
		var adult := days.people[y.visitor]
		var known: bool = adult.room==y.room or hour-y.greetings.get(adult.id,-1000.)<96.
		target = Vector3(clampf(y.root.to_local(adult.body.position).x,-1.78,1.78),0,2.04 if known else 1.58)
	elif fmod(y.phase,17.)<8.:
		target = Vector3(1.49*sin(y.phase*.76),0,1.83)
	var moving := dog.position.distance_squared_to(target)>(.0001 if on_walk else .012)
	y.kin.feed(dt,hour,food and not moving)
	if food and not moving:
		var dish := y.root.to_local(y.kin.dog_food.global_position)-dog.position
		dog.rotation.y = lerp_angle(dog.rotation.y,atan2(-dish.x,-dish.z),1.-exp(-dt*9.))
	elif y.walk.drink>.0:
		var pool := y.root.to_local(y.walk.water.global_position)-dog.position
		dog.rotation.y = lerp_angle(dog.rotation.y,atan2(-pool.x,-pool.z),1.-exp(-dt*9.))
	elif on_walk and not moving and y.walk.leader>=0:
		var owner := y.root.to_local(days.people[y.walk.leader].body.position)-dog.position
		dog.rotation.y = lerp_angle(dog.rotation.y,atan2(-owner.x,-owner.z),1.-exp(-dt*7.))
	dog.visible = food or on_walk or outside or moving
	if not dog.visible: return
	if moving:
		if not on_walk: target = _path(y,dog.position,target,food or not outside)
		var delta := target-dog.position
		dog.rotation.y = lerp_angle(dog.rotation.y,atan2(-delta.x,-delta.z),1.-exp(-dt*14.))
		var old := dog.position
		dog.position = old.move_toward(target,dt*(2.86 if on_walk else 2.73 if y.chasing or y.carrying else 1.24))
		y.stride.z += dog.position.distance_to(old)*10.
	elif y.carrying:
		y.carrying = false
		y.rest = 2.6+.85*(1.+sin(y.phase))
		y.ball.position = target+Vector3.UP*.13
		ball_delivered.emit(y)
		habits.sound.hit(y.ball.global_position,Sounds.Kind.EARTH,.22)
		if hour-y.helped<.16: _say(y.children[y.turn],"PUP_BACK")
		elif hour-y.helped>12. and hour-y.helped<48. and y.recalled<y.helped and habits._near(y.ball.global_position):
			y.recalled = hour
			_say(y.children[y.turn],"PUP_AGAIN")
	elif y.visitor>=0 and y.visitor==y.greeting_for and not y.chasing and outside and y.called<=.0 and hour-y.greeting<.085:
		y.greeting_for = -1
		y.bow = 1.28
		var friend := days.people[y.visitor]
		friend.heart.smile = .95
		friend.lonely = maxf(.0,friend.lonely-.09)
		dog.rotation.y = PI
	elif y.chasing and y.rolling.length()<.32:
		y.chasing = false
		y.rolling = Vector3.ZERO
		y.carrying = true
		y.turn = 1-y.turn

	var body := dog.get_child(0) as Node3D
	var head := body.get_child(0) as Node3D
	var tail := body.get_child(1) as Node3D
	var sniff := -.37 if y.chasing or not moving and not y.carrying else .09
	var nod := .057*sin(y.stride.z*2.-.65) if moving and not y.carrying else .0
	var bow := sin(PI*y.bow/1.28) if not moving else .0
	body.rotation.x = -.22*bow
	head.rotation.x = lerp_angle(head.rotation.x,sniff+nod+.49*bow,1.-exp(-dt*14.))
	if y.walk.drink>.0 or food and not moving:
		body.rotation.x = -.45
		head.rotation.x = -.64+.072*sin(y.phase*18.)
	head.rotation.z = .18*sin(y.phase*3.) if y.called>.0 or bow>.0 or on_walk and not moving else .0
	tail.rotation.y = sin(y.phase*11.)*(1.05 if y.called>.0 or y.kin.pet_days.has(y.visitor) or hour-y.greetings.get(y.visitor,-1000.)<96. else .46)
	body.position.y = .026*absf(sin(y.stride.z)) if moving else .006*sin(y.phase*3.)
	for j in 2:
		var ear := head.get_child(j) as Node3D
		var side := 2*j-1
		ear.rotation.z = side*(.12+.41*bow+(.42 if y.called>.0 else .0))
		ear.rotation.x = .34*sin(y.stride.z+.44*j) if moving else .073*sin(y.phase*3.+j)
	for j in 4:
		var leg := body.get_child(j+2) as Node3D
		leg.rotation.x = (.64 if j in [0,3] else -.64)*sin(y.stride.z) if moving else (.66*bow if j<2 else .0)
		var paw := leg.get_child(0) as Node3D
		var lift := maxf(.0,cos(y.stride.z)*(1. if j in [0,3] else -1.)) if moving else .0
		paw.rotation.x = -.54*leg.rotation.x+lift*(-.73 if j<2 else .76)
	if y.carrying: y.ball.global_position = head.to_global(Vector3(0,-.151,-.242))


static func playtime(time: float,rain: float) -> bool:
	return (time>=8. and time<12. or time>=14. and time<18.65) and rain<.46


func advance(delta: float,hour: float) -> void:
	var eye := days._wind.player.position
	for y in courts:
		var dist := eye.distance_squared_to(y.root.position)
		if y.kin.adult>=0 and (hour-y.kin.last_table>.21 or dist>=42.*42.): y.kin.close_table(y.room)
		if y.walk.shown>=.0: y.walk.vase.visible = hour>=y.walk.shown and hour-y.walk.shown<48.
		if y.walk.stage!=Walk.Stage.HOME:
			dist = minf(dist,eye.distance_squared_to(y.dog.global_position))
		if dist>=42.*42. and y.walk.stage==Walk.Stage.HOME:
			if y.root.visible: y.root.hide()
			continue
		if dist<42.*42. and not y.root.visible:
			y.root.show()
			y.scan = .0
		elif dist>=42.*42. and y.root.visible: y.root.hide()
		y.delay += delta
		if dist>18.*18. and y.delay<.1: continue
		var dt := minf(.12,y.delay)
		y.delay = .0
		var time := fposmod(hour,24.)
		y.scan -= dt
		if y.scan<=.0:
			y.rain = days._wind.climate.rainfall(y.root.position)
			y.breeze = days._wind.climate.flow(y.root.position).length()
		var rain := y.rain
		var outside := time>=6.6 and time<19.45 and rain<.58
		var playing := playtime(time,rain)
		var cycle := fposmod(hour*60.+y.room.route*5.,38.)
		if absf(hour-y.last)>.1:
			if y.walk.together() and floori(y.walk.picked/24.)!=y.walk.outing_day:
				y.walk.outing_day = -1
			y.walk.finish()
			y.kin.guest.hide()
			y.kin.sketch.hide()
			y.kin.solo = .0
			y.walk.vase.visible = hour>=y.walk.shown and hour-y.walk.shown<48.
			y.ride.stop()
			y.seated = .0
			y.called = .0
			y.visitor = -1
			y.air = .0
			y.tilt = .0
			y.speed = .0
			y.carrying = false
			y.chasing = false
			y.rolling = Vector3.ZERO
			y.ball.position = BALL
			y.turn = 0
			y.rest = 3.
			# On returning to a distant yard, resume the current part of the day.
			y.phase = cycle
			y.dog.position = Vector3(1.67,0,.65) if outside else y.door
			for i in 2:
				var kid := y.children[i]
				var side := 2*i-1
				kid.position = y.door
				if playing:
					kid.position = Vector3(1.04*side,0,0) if y.plank and cycle<18. else Vector3(1.39*side,0,1.23)
					kid.rotation.y = PI*.5*side
					y.seated = 1. if y.plank and cycle<18. else .0
		y.kin.solo = maxf(.0,y.kin.solo-dt) if not playing and outside and y.visitor<0 and y.called<=.0 else .0
		if not playing:
			if y.kin.solo<=.0: y.rolling = Vector3.ZERO
			if y.carrying: y.ball.position = BALL
			y.chasing = false
			y.carrying = false
		elif not y.active:
			y.rest = 3.
			y.ball.position = BALL
			y.turn = 0
		y.active = playing
		var ride := playing and cycle<18. and not y.carrying and not y.chasing
		y.last = hour
		y.phase += dt
		y.cheer = maxf(.0,y.cheer-dt)
		y.bow = maxf(.0,y.bow-dt)
		y.called = maxf(.0,y.called-dt)
		y.rest = maxf(.0,y.rest-dt)
		y.kick = maxf(.0,y.kick-dt)
		var scan := y.scan<=.0
		if scan:
			y.scan = .41
			var home := not playing and y.walk.stage==Walk.Stage.HOME and not y.children[0].visible and not y.children[1].visible
			y.kin.table(days,y.room,hour,home or y.kin.adult>=0 and not playing)
			_set_out(y,hour,time,playing,outside)
			if outside and dist<225. and y.walk.stage==Walk.Stage.HOME: _notice(y,hour)
			else: y.visitor = -1
		if y.walk.stage!=Walk.Stage.HOME:
			_walk(y,dt,hour,playing,outside,scan)
			if y.walk.together(): ride = false
		if dist<196.: _wind(y,hour,playing,outside)
		if y.flag.visible and dist<676.:
			var lift := minf(.96,.09*y.air+.064*y.breeze)
			y.flag.rotation.x = -lift*(.84+.16*sin(y.phase*6.))
		if dist<49. and playing and y.invitation.is_empty() and (y.seated>.95 or y.ride.step==Ride.Step.RIDING) and hour-maxf(y.invite,y.helped)>20.:
			if days._quiet<=.0 and days._homes._trade._porch._story.caption_time<=.0:
				y.invite = hour
				_say(y.children[1],"PLAY_INVITE")
		y.air = move_toward(y.air,.0,dt*1.26)
		y.rotor.rotation.z += dt*(.84*y.breeze+y.air)
		if not y.plank:
			var was := y.ride.step
			y.ride.advance(y.children,dt,hour,ride,y.air)
			if was==Ride.Step.EXIT and y.ride.step==Ride.Step.CLEAR:
				habits.sound.hit(y.children[y.ride.rider].global_position,Sounds.Kind.BOARD,.1)
				if y.ride.practice[y.ride.rider]==1 and y.ride.last_day[1-y.ride.rider]!=floori(hour/24.):
					_say(y.children[y.ride.rider],"PLAY_NEXT")
			ride = false
		var both := true
		for i in 2:
			if not _kid(y,i,dt,playing,ride): both = false
		if scan and dist<64. and playing and y.walk.stage==Walk.Stage.HOME and not y.invitation.is_empty() and hour-y.invited>=20.:
			var child := y.children[y.turn]
			if child.is_visible_in_tree() and _say(child,y.invitation):
				y.invited = hour
				y.invite = hour
		if y.plank:
			y.seated = move_toward(y.seated,1. if ride and both else .0,dt*2.47)
			var push := sin(y.phase*3.1)*y.seated*(1.53+minf(.64,y.air*.12))
			y.speed += (push-9.61*y.tilt-2.53*y.speed)*dt
			var angle := clampf(y.tilt+y.speed*dt,-.204,.204)
			if absf(angle)>=.204 and absf(y.tilt)<.204:
				habits.sound.hit(y.root.position,Sounds.Kind.BOARD,.15)
				y.speed *= -.14
			y.tilt = angle
			y.plank.rotation.z = angle
			if y.seated>.95 and absf(angle)>.13:
				for i in 2: y.ride.learn(i,hour)
		if not y.carrying and not y.rolling.is_zero_approx():
			y.ball.position += y.rolling*dt
			y.ball.rotation.z -= y.rolling.x*dt/.126
			y.ball.position = y.ball.position.clamp(Vector3(-1.78,.13,.76),Vector3(1.78,.13,2.))
			y.rolling = y.rolling.move_toward(Vector3.ZERO,dt*2.32)
		_dog(y,dt,playing,outside,hour)
