extends Node3D

const Flow := preload("res://systems/wind/holding_current.gd")
const Days := preload("days_out.gd")
const Habits := preload("household_habits.gd")
const Pen := preload("wind_stitches.gd")
const Sounds := preload("close_sounds.gd")
const Art := preload("wayside_knots.gd")
const Face := preload("expressions.gd")
const Moment := Days.Moment
const Hobby := Days.Hobby
const LIFETIME := 36.
const LIMIT := 18
const Mask := preload("res://systems/interaction/carry_path.gd")

signal sketched(person: Days.Local)
signal answered_call(flow: Flow)
signal response(key: String)
signal playful_reply(key: String,point: Vector3)

class Knot:
	var maker := -1
	var to := -1
	var route := -1
	var born := .0
	var tint := Color.WHITE
	var p: Vector3
	var v := Vector3.ZERO
	var air := -1.

	func pack() -> Array:
		return [maker,to,route,born,tint,p,v,air]

const Birds := preload("river_birds.gd")
const Valley := preload("../flight/valley.gd")
var birds: Birds
var land: Valley
var days: Days
var habits: Habits
var faces := Face.new()
var art := Art.new()
var knots: Array[Knot] = []
var waits := 0
var doubts := 0
var reconciled := 0
var carried := 0
var delivered := 0
var cared := 0
var lingered := 0
var sketches := 0
var wishes := 0
var poured := 0
var drunk := 0
var woven := 0
var _hour := .0
var _ear: Vector3
var _watch_cursor := 0
var _breath := .0
var _delay := .0
var _step := .0


func setup(outings: Days,manners: Habits) -> void:
	days = outings
	habits = manners
	faces.setup(self,days.people.size())
	art.setup(self,days)
	days.flower_visit.connect(_tea)
	days.reconsider.connect(_think)
	days.at_bench.connect(_wait)
	days.missed.connect(_miss)
	days.encounter.connect(_encounter)
	days.travelled.connect(_pass)
	days.stitches.completed.connect(_drawn)


func reset() -> void:
	_hour = days._clock
	_watch_cursor = 0
	knots.clear()
	waits = 0
	doubts = 0
	reconciled = 0
	carried = 0
	delivered = 0
	cared = 0
	lingered = 0
	sketches = 0
	wishes = 0
	poured = 0
	drunk = 0
	woven = 0
	_step = .0
	_delay = .0
	_breath = .0
	art.clear()
	faces.clear()


func _cool(r: Days.Hearths.Room,hour: float) -> void:
	if r.tea_for<0 or hour-r.poured<6.: return
	r.soil = minf(3.,r.soil+.045)
	r.drying = minf(1.,r.drying+.06)
	r.tea_for = -1
	r.brewer = -1


func _tea(a: Days.Local,r: Days.Hearths.Room,hour: float) -> void:
	_cool(r,hour)
	if a.heading_out or a.room!=r or a.bed_step>0: return
	if r.tea_for==a.id:
		var other := days.people[r.brewer]
		var warm := 1.-smoothstep(.0,2.4,hour-r.poured)
		a.tired *= .82-.24*warm
		a.heart.ease = maxf(a.heart.ease,.52+.41*warm)
		a.heart.regard(other.id,hour,.81)
		a.social.remember(other.id,Moment.FAVOUR,r.route,hour,.14+.09*warm)
		a.thank = other.id
		_ease(a,other,hour,.39)
		habits._hand(a,Habits.Gesture.WARM)
		r.tea_for = -1
		r.brewer = -1
		drunk += 1
	elif r.tea_for<0 and hour-r.poured>4. and r.pantry.w>=.12 and not days._bedtime(a):
		var need := .51
		var choice := -1
		for id in r.family:
			if id==a.id: continue
			var kin := days.people[id]
			var weight := kin.tired*.51+a.rhythm.care*.21+a.heart.pull(id)
			if kin.homeward and kin.route==r.route: weight += .28
			if r.saved_for==id: weight += .27
			if weight>need:
				need = weight
				choice = id
		if choice<0: return
		r.tea_for = choice
		r.brewer = a.id
		r.poured = hour
		r.pantry.w -= .12
		r.warmth = maxf(r.warmth,.76)
		days.tables._show(r)
		a.heart.waiting_for = choice
		a.heart.back_at = hour
		habits._hand(a,Habits.Gesture.SERVE)
		poured += 1
	else: return
	if a.body.visible and habits._near(r.root.global_position):
		habits.sound.hit(r.root.to_global(Vector3(r.width-.48,.82,.81)),Sounds.Kind.BOWL,.17)


func _think(a: Days.Local,hour: float) -> void:
	var h := a.heart
	if hour-h.thought<1.6: return
	var elapsed := minf(48.,hour-h.thought)
	h.thought = hour
	if h.sender>=0 and hour-h.folded>LIFETIME: h.sender = -1
	if hour-h.back_at>5.: h.waiting_for = -1
	if h.sender<0: h.recipient = -1
	if h.hurt>=0:
		h.doubt = maxf(.0,h.doubt-elapsed*(.006+.009*a.rhythm.patience))
		if h.doubt<.04: h.hurt = -1
	if h.regret>=0 and days.people[h.regret].heart.hurt!=a.id: h.regret = -1
	if a.social.quiet_until>hour or a.social.partner>=0 or days._bedtime(a): return
	var best := .23
	var choice := -1
	for id in a.social.warmth:
		if id==a.id: continue
		var gap := hour-a.social.last[id]
		if gap<4. or gap>144.: continue
		var familiar := a.social.feeling(id,hour)
		var pull := familiar*smoothstep(4.,19.,gap)*(.54+a.lonely*.51+a.rhythm.care*.33)
		if h.shared==id and hour-h.shared_at<52.: pull += .21
		if h.hurt==id: pull -= h.doubt
		if pull>best:
			best = pull
			choice = id
	if choice!=h.missing and choice>=0: wishes += 1
	h.missing = choice
	h.longing = minf(.97,best) if choice>=0 else .0
	if choice>=0 and a.room==days.people[choice].room:
		h.waiting_for = choice
		h.back_at = hour


func _wait(a: Days.Local,hour: float) -> void:
	var friend := a.rhythm.expected
	var h := a.heart
	if friend<0 or h.waiting==friend or hour<a.rhythm.rendezvous-.34: return
	h.waiting = friend
	h.arrived = hour
	waits += 1
	a.glance = days.walks.rests[a.route]+Vector3.UP*1.42
	habits._hand(a,Habits.Gesture.LISTEN)


func _miss(a: Days.Local,b: Days.Local,hour: float) -> void:
	var h := a.heart
	if h.waiting!=b.id: return
	h.waiting = -1
	if hour-h.arrived<.12 or hour-a.rhythm.part_at>4.: return
	if b.met.get(a.id,-48.)>=h.arrived: return
	var weather := days._wind.climate.rainfall(days.walks.rests[a.home])
	if weather>.31: days.wet_wait.emit(a,weather)
	h.doubt = clampf(.72+.16*a.social.reserve-.34*a.rhythm.patience-.42*weather,.13,.83)
	h.hurt = b.id
	h.since = hour
	h.regard(b.id,hour,-.84)
	a.social.remember(b.id,Moment.ABSENCE,a.home,hour,-.32*h.doubt)
	a.friends[b.id] = maxf(.0,a.friends.get(b.id,.0)-.19*h.doubt)
	doubts += 1
	_leave_knot(a,b.id,hour)


func _leave_knot(a: Days.Local,id: int,hour: float) -> void:
	if knots.size()>=LIMIT: return
	for item in knots:
		if item.route==a.home and item.air<.0 and hour-item.born<LIFETIME: return
	var knot := Knot.new()
	knot.route = a.home
	knot.maker = a.id
	knot.to = id
	knot.born = hour
	knot.tint = a.colour.lerp(Color("ffcf84"),.27)
	knot.p = days.walks.seats[knot.route]*Vector3(.71,1.01,.26)
	knots.append(knot)
	habits._hand(a,Habits.Gesture.FOLD)


func _ease(a: Days.Local,b: Days.Local,hour: float,amount: float) -> void:
	var h := a.heart
	if h.hurt!=b.id: return
	h.doubt = maxf(.0,h.doubt-amount)
	if h.doubt>.12: return
	h.hurt = -1
	h.doubt = .0
	if b.heart.regret==a.id: b.heart.regret = -1
	h.regard(b.id,hour,1.)
	habits._bond(a,b,hour,Moment.PEACE,.24)
	habits._hand(a,Habits.Gesture.WAVE)
	reconciled += 1


func _receive(a: Days.Local,maker: int,hour: float) -> void:
	var b := days.people[maker]
	a.social.remember(maker,Moment.KNOT,a.route,hour,.16)
	a.heart.regard(maker,hour,.58)
	a.rhythm.remember(maker,hour)
	if b.heart.hurt==a.id:
		a.heart.regret = maker
		a.heart.missing = maker
		a.heart.longing = .78
	_ease(a,b,hour,.36)
	habits._hand(a,Habits.Gesture.EXAMINE)
	delivered += 1


func _take(a: Days.Local,k: Knot,hour: float) -> bool:
	if a.id==k.maker or a.package or a.hook or a.crossing or a.action==Hobby.RIDE: return false
	if a.social.quiet_until>hour or days._bedtime(a): return false
	var h := a.heart
	if a.id==k.to or k.to<0:
		_receive(a,k.maker,hour)
	elif h.sender<0 and (a.social.feeling(k.to,hour)>.18 or a.room==days.people[k.to].room):
		h.sender = k.maker
		h.recipient = k.to
		h.folded = hour
		h.regard(k.maker,hour,.48)
		habits._hand(a,Habits.Gesture.EXAMINE)
		carried += 1
	else: return false
	a.glance = k.p
	a.pause = maxf(a.pause,1.83)
	return true


func _pass(a: Days.Local,previous: float,hour: float,rain: float) -> void:
	if knots.is_empty() or a.crossing or a.homeward or rain>.84: return
	if a.spot<minf(previous,a.at)-.42 or a.spot>maxf(previous,a.at)+.42: return
	for k in knots:
		if k.air>=.0 or k.route!=a.route or hour-k.born>LIFETIME: continue
		if _take(a,k,hour):
			knots.erase(k)
			return


func _encounter(a: Days.Local,b: Days.Local,hour: float) -> void:
	for person: Days.Local in [a,b]:
		var friend := b if person==a else a
		var h := person.heart
		if h.waiting_for==friend.id: h.waiting_for = -1
		if h.recipient==friend.id and h.sender>=0 and hour-h.folded<LIFETIME:
			_receive(friend,h.sender,hour)
			h.recipient = -1
			h.sender = -1
			habits._bond(person,friend,hour,Moment.FAVOUR,.09)
			habits._hand(person,Habits.Gesture.SERVE)
		var happy := h.missing==friend.id or h.shared==friend.id or h.waiting==friend.id
		var strained := h.hurt==friend.id
		h.regard(friend.id,hour,-.37 if strained else .94 if happy else .24+person.social.feeling(friend.id,hour)*.44)
		if strained:
			var understood := friend.heart.regret==person.id
			_ease(person,friend,hour,.41 if understood else .14)
			if h.hurt==friend.id: friend.heart.regret = person.id
		if h.sender<0 and hour-h.offered>12. and friend.heart.missing>=0 and friend.heart.missing!=person.id:
			var id := friend.heart.missing
			if friend.heart.longing>.46 and not friend.package and not person.package and friend.rhythm.care>.37 and person.social.feeling(id,hour)>.22 and hour-friend.heart.offered>16.:
				h.sender = friend.id
				h.recipient = id
				h.folded = hour
				h.offered = hour
				friend.heart.offered = hour
				habits._hand(friend,Habits.Gesture.FOLD)
				carried += 1
		var need := friend.tired>.61 or friend.heart.hurt>=0 or friend.hunger>.78
		if not need or hour-h.last_care<5. or person.rhythm.care<.41: continue
		if person.room!=friend.room and person.social.feeling(friend.id,hour)<.22: continue
		h.last_care = hour
		friend.tired *= .73
		friend.heart.ease = minf(1.,friend.heart.ease+.49)
		habits._bond(person,friend,hour,Moment.FAVOUR,.106)
		habits._hand(person,Habits.Gesture.LISTEN,3.1)
		friend.glance = person.body.position+Vector3.UP*1.48
		_ease(friend,person,hour,.28)
		cared += 1


func _together(a: Days.Local,b: Days.Local,hour: float,kind: Days.Moment) -> void:
	habits._bond(a,b,hour,kind,.133)
	for person: Days.Local in [a,b]:
		var other := b if person==a else a
		var h := person.heart
		h.shared = other.id
		h.shared_at = hour
		h.regard(other.id,hour,.91)
		if person.action!=Hobby.RIDE:
			person.pause = maxf(person.pause,1.72)
			person.glance = other.body.position+Vector3.UP*1.46
			habits._hand(person,Habits.Gesture.LISTEN)
		_ease(person,other,hour,.31)


func _drawn(line: Pen.Stroke) -> void:
	var first: Days.Local
	var hour := days._clock
	for a in days.people:
		if not a.body.visible or a.crossing or a.social.quiet_until>hour or days._bedtime(a): continue
		var p := a.body.position+Vector3.UP*1.13
		if not line.bounds.grow(2.25).has_point(p) or hour-a.heart.last_line<.42: continue
		for pt in line.points:
			if pt.distance_squared_to(p)>4.: continue
			if first==null:
				first = a
				break
			if first.route!=a.route or first.indoors!=a.indoors: break
			if a.indoors and days._residence(a)!=days._residence(first): break
			if a.body.position.distance_squared_to(first.body.position)>81.: break
			a.heart.last_line = hour
			first.heart.last_line = hour
			_together(first,a,hour,Moment.DRAWING)
			art.scatter(first.body.position+Vector3.UP,a.body.position+Vector3.UP,line.tint)
			sketches += 1
			first = null
			break
	if first and line.looped() and hour-first.heart.offered>4. and knots.size()<LIMIT:
		var maker := first.heart
		var id := maker.regret if maker.regret>=0 else maker.missing
		if id<0 and maker.attention!=first.id: id = maker.attention
		var knot := Knot.new()
		knot.maker = first.id
		knot.to = id
		knot.born = hour
		knot.route = first.route
		knot.tint = first.colour.lerp(line.tint,.57)
		knot.p = first.body.position+Vector3.UP*1.21
		knot.v = knot.p.direction_to(line.points[0])*1.8+Vector3.UP*.71
		knot.air = .0
		knots.append(knot)
		maker.offered = hour
		maker.last_line = hour
		habits._hand(first,Habits.Gesture.FOLD)
		woven += 1
	for k in knots:
		if k.air>=.0 or not line.bounds.grow(2.).has_point(k.p): continue
		for p in line.points:
			if p.distance_squared_to(k.p)<3.61:
				k.air = .0
				k.v = Vector3.UP*1.42
				break

func _quiet(a: Days.Local,dt: float,hour: float) -> void:
	var h := a.heart
	h.ease = maxf(.0,h.ease-dt*.043)
	var p := a.body.position+Vector3.UP*1.37
	if not a.body.visible or p.distance_squared_to(_ear)>12.25 or a.pace>.68 or days._bedtime(a):
		h.quiet = .0
		return
	var wind := days._wind.exposed(p)
	if wind.length_squared()>2.56 or days._wind.player.velocity.length_squared()>.24:
		h.quiet = .0
		return
	h.quiet += dt
	if h.quiet<3.4+a.social.reserve*2. or hour-h.noticed<1.3: return
	var ray := PhysicsRayQueryParameters3D.create(_ear,p,Mask.WORLD_MASK)
	if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		h.quiet = .0
		return
	h.noticed = hour
	h.ease = 1.
	a.tired *= .86
	if a.social.quiet_until<=hour:
		a.glance = _ear
		habits._hand(a,Habits.Gesture.LISTEN,2.7)
	if _breath<=.0:
		_breath = 3.7
		habits.sound.hit(p,Sounds.Kind.EXHALE,.37)
		art.scatter(p,p+days._wind.sample_at(p)*.47+Vector3.UP*.38,Color("fff0bb"))
	lingered += 1
	for b in days.people:
		if b==a or b.indoors!=a.indoors or b.heart.quiet<2. or b.route!=a.route: continue
		if a.indoors and days._residence(a)!=days._residence(b): continue
		if b.body.position.distance_squared_to(a.body.position)>10.: continue
		if a.social.quiet_until>hour or b.social.quiet_until>hour: continue
		if b.heart.shared==a.id and hour-b.heart.shared_at<1.: continue
		_together(a,b,hour,Moment.STILLNESS)
		break


func _float(k: Knot,dt: float,hour: float) -> bool:
	if hour-k.born>LIFETIME:
		days.gardens.decay(k.p,.0)
		return false
	if k.air<.0 and k.p.distance_squared_to(_ear)>625.: return true
	var wind := days._wind.exposed(k.p)
	if k.air<.0:
		if wind.length_squared()<2.25: return true
		k.air = .0
		k.v = wind.limit_length(3.8)+Vector3.UP*.77
	if k.air==.0 and k.p.distance_squared_to(_ear)<100.:
		habits.sound.hit(k.p,Sounds.Kind.GRASS_KNOT,.36)
	k.air += dt
	var drift := days._wind.sample_at(k.p)*.72+wind*.68-Vector3.UP*.34
	if k.air<9.: drift = days.stitches.drift(k.p,drift,false)
	k.v = k.v.lerp(drift.limit_length(5.),1.-exp(-dt*3.))
	var next := k.p+k.v*dt
	var ray := PhysicsRayQueryParameters3D.create(k.p,next,Mask.WORLD_MASK)
	var impact := get_world_3d().direct_space_state.intersect_ray(ray)
	if not impact.is_empty():
		var normal: Vector3 = impact.normal
		next = impact.position+normal*.034
		k.v = k.v.slide(normal)
	k.p = next
	for a in days.people:
		if a.body.position.distance_squared_to(k.p)>6.25: continue
		var hand := a.body.position+Vector3.UP*1.19
		if hand.distance_squared_to(k.p)>1.92: continue
		ray.from = k.p
		ray.to = hand
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty() and _take(a,k,hour): return false
	if k.air>19. or k.p.y<days.paths.ground(Vector2(next.x,next.z)).y+.043:
		days.gardens.decay(k.p,.0)
		return false
	return true


# Stop to watch a passing creation only when there is a clear view and a free moment.
func _available(a: Days.Local) -> bool:
	return a.body.visible and not (a.indoors or a.homeward or a.crossing or a.package or a.hook) and a.action in [Hobby.WALK,Hobby.GATHER,Hobby.REST] and not days._bedtime(a)


func released(flow: Flow) -> void:
	var mind := flow.breath.companion
	mind.released(days._clock)
	mind.last_loop = days._wind.eddy_serial
	if mind.favourite.distance_squared_to(flow.center)>49.: mind.favourite = Vector3.INF


func _clear_path(a: Vector3,b: Vector3) -> bool:
	if a.distance_squared_to(b)<.001: return true
	var ray := PhysicsRayQueryParameters3D.create(a,b,Mask.WORLD_MASK)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _notice_player(flow: Flow,time: float) -> void:
	var wind := days._wind
	var mind := flow.breath.companion
	var gap := flow.center.distance_squared_to(wind.player.global_position)
	if gap>256.:
		mind.away = true
		return
	if gap>49.: return
	if mind.away and _clear_path(flow.center,wind.player.global_position):
		mind.away = false
		mind.remember("REUNION",days._clock)
		response.emit("PAL_REUNION")
		mind.follow_until = time+3.+mind.trust
		mind.next_thought = .0
	if wind.eddy_teaches and wind.eddy_time>0. and mind.last_loop!=wind.eddy_serial and flow.center.distance_to(wind.eddy_center)<wind.eddy_radius+.7 and _clear_path(flow.center,wind.eddy_center):
		# Count a closed stroke once, regardless of its duration or frame rate.
		mind.last_loop = wind.eddy_serial
		var direction := int(signf(wind.eddy_spin))
		mind.turns = clampi(mind.turns+direction,-3,3) if signi(mind.turns)==direction else direction
		mind.follow_until = time+4.
		mind.shy_until = .0
		mind.next_thought = .0
		mind.trust = mini(4,mind.trust+1)
		if absi(mind.turns)==2:
			var turn := "CLOCKWISE" if direction>0 else "COUNTER"
			mind.remember(turn,days._clock)
			response.emit("PAL_"+turn)
		elif absi(mind.turns)==1: response.emit("PAL_AGAIN")
	# Brush strokes and autonomous wakes are not a call from the player.
	if time-wind.last_blow>1.1: return
	var gust := wind.sample_at(flow.center,false,true,true,true).length_squared()
	if gust>24. and time>mind.shy_until:
		mind.shy_until = time+3.
		mind.trust = maxi(0,mind.trust-1)
		mind.next_thought = .0
		mind.remember("SHY",days._clock)
		response.emit("PAL_SHY")
	elif gust>.38 and gust<10. and time>mind.shy_until and time-mind.last_call>1.5:
		mind.last_call = time
		mind.follow_until = time+3.+mind.trust
		mind.trust = mini(4,mind.trust+1)
		mind.next_thought = .0
		if mind.trust>=2: answered_call.emit(flow)


func _place(flow: Flow) -> Vector3:
	var home := flow.breath.roost
	var wet := flow.fins+flow.coatings.y*flow.breath.water
	var high := flow.wings+flow.coatings.x*flow.breath.water
	var low := flow.foothold+flow.coatings.z*flow.breath.silt
	if flow.style=="SKIM": wet += 2.
	if flow.style=="SOAR": high += .64
	if flow.style in ["STEP","PEEK","REST"]: low += 2.
	var choice := home
	var best := -INF
	for j in 8:
		var point := home+Vector3.RIGHT.rotated(Vector3.UP,j*TAU/8.+flow.breath.identity)*4.3
		var water := land.water_distance(point)<-.25
		var score := .0
		if water:
			point.y = land.waterline(point.z)+.86
			score = wet*3.-low
		else:
			var ground := days.paths.ground(Vector2(point.x,point.z))
			if not ground.is_finite(): continue
			if flow.style=="PEEK" and days.paths.on_tread(ground): continue
			point.y = ground.y+1.1+high*2.1
			score = high+low
		if absf(point.y-home.y)>4.: continue
		score += .23*sin(j*1.74+flow.breath.identity)
		if score>best and _clear_path(home,point):
			best = score
			choice = point
	return choice


func _company(flow: Flow) -> Vector3:
	var air := flow.breath
	var mind := air.companion
	var partner: Flow
	var best := 16.
	for other in days._wind.currents:
		if other==flow or other.releasing or not other.breath.roaming or other.design.is_empty(): continue
		var peer := other.breath.companion
		if peer.mood in ["SLEEP","RAIN","SHY","FOLLOW"] or (peer.mood in ["PAIR","DUET"] and peer.partner!=air.identity): continue
		if other.center.distance_squared_to(air.roost)>30. or flow.center.distance_squared_to(other.breath.roost)>30.: continue
		var distance := other.center.distance_squared_to(flow.center)
		if mind.partner==other.breath.identity: distance *= .66
		if distance<best and _clear_path(flow.center,other.center):
			best = distance
			partner = other
	if not partner: return Vector3.INF
	var peer := partner.breath.companion
	var center := (partner.center+flow.center)*.5
	if mind.partner!=partner.breath.identity or peer.partner!=air.identity:
		mind.partner = partner.breath.identity
		peer.partner = air.identity
		mind.remember("PAIR",days._clock)
		peer.remember("PAIR",days._clock)
	var now := days._wind.elapsed
	if Flow.Catalogue.DUETS.has(flow.motif) and Flow.Catalogue.DUETS[flow.motif]==partner.motif and now>=maxf(flow.next_duet,partner.next_duet) and center.distance_squared_to(_ear)<100.:
		var camera := (days._wind.player as FlightPlayer).camera
		var frame := camera.global_basis.orthonormalized()
		var spacing := frame.x*(.79 if flow.style=="STARTLE" else -.79)
		if _clear_path(flow.center,center+spacing) and _clear_path(partner.center,center-spacing):
			for actor in [flow,partner]:
				actor.breath.companion.mood = "DUET"
				actor.breath.companion.remember("DUET",days._clock)
				actor.breath.companion.next_thought = now+4.2
				actor._orientation = frame
				actor.next_duet = now+18.
			peer.destination = center-spacing
			days._note.call("PUNCTUATION")
			response.emit("TITLE_PUNCTUATION")
			return center+spacing
	mind.mood = "PAIR"
	peer.mood = "PAIR"
	peer.destination = center
	peer.next_thought = days._wind.elapsed+1.2
	return center


func _decide(flow: Flow,time: float,near: bool) -> Vector3:
	var air := flow.breath
	var mind := air.companion
	var wind := days._wind
	var sky := wind.climate
	var home := air.roost
	var player := wind.player.global_position
	var hour := fposmod(days._clock,24.)
	var raining := sky.rain[sky.slot(flow.center)]>.09
	if time<mind.shy_until:
		mind.mood = "SHY"
		return home+(flow.center-player).normalized()*2.
	if near and time<mind.follow_until and player.distance_squared_to(home)<42. and _clear_path(flow.center,player):
		mind.mood = "FOLLOW"
		var eye := (wind.player as FlightPlayer).camera
		var ahead := eye.global_position-eye.global_basis.z*clampf(2.75+flow.span*flow.magnification,3.,5.)
		if _clear_path(flow.center,ahead): return ahead
		return home
	if raining or hour<5. or hour>20.5:
		mind.mood = "RAIN" if raining else "SLEEP"
		return home
	if time<flow.audience_until and flow.audience>=0 and flow.audience<days.people.size():
		var walker := days.people[flow.audience]
		# Keep the sign on the viewer's side of the walker, clear of low branches.
		var facing := (_ear-walker.body.position).slide(Vector3.UP).normalized()
		var above := walker.body.position+Vector3.UP*2.5+facing*.98
		if _available(walker) and above.distance_squared_to(home)<36. and _clear_path(flow.center,above):
			mind.mood = "ASK"
			if walker.pause>0.: walker.glance = flow.center
			return above
	var phase := posmod(floori(time/5.)+air.identity,4)
	if near and phase!=3 and air.familiar>=0 and air.familiar<days.people.size() and days._clock-mind.last_meeting>.25:
		var friend := days.people[air.familiar]
		var eye := friend.body.position+Vector3.UP*1.48
		if eye.distance_squared_to(home)<36. and _available(friend) and _clear_path(flow.center,eye):
			mind.mood = "VISIT"
			return eye
	if near and phase<2:
		var pair := _company(flow)
		if pair.is_finite(): return pair
	if near and phase!=1 and birds.heron.visible and birds.wing_wake.length_squared()<.1:
		var perch := birds.heron.global_position+Vector3.UP*1.24
		if perch.distance_squared_to(home)<36. and _clear_path(flow.center,perch):
			mind.mood = "HERON"
			return perch+(home-perch).normalized()*1.65
	if not mind.favourite.is_finite(): mind.favourite = _place(flow)
	mind.mood = "WANDER" if phase==3 else "PLACE"
	var goal := home if phase==3 else mind.favourite
	if flow.style in ["STEP","PEEK"] and land.water_distance(goal)>.0:
		var ground := days.paths.ground(Vector2(goal.x,goal.z))
		var height := .78 if flow.style=="STEP" else .54
		if ground.is_finite() and absf(ground.y+height-home.y)<4. and _clear_path(flow.center,ground+Vector3.UP*height):
			mind.mood = flow.style
			return ground+Vector3.UP*height
	if flow.style=="SKIM" and land.water_distance(goal)<-.25: mind.mood = "SKIM"
	if flow.style=="SOAR" and phase!=3: mind.mood = "SOAR"
	return goal


func visit(flow: Flow,breeze: Vector3,time: float) -> Vector3:
	var air := flow.breath
	var mind := air.companion
	if not air.roost.is_finite(): air.roost = flow.center
	var distance := flow.center.distance_to(air.roost)
	if distance>8.:
		mind.mood = "HOME"
		mind.next_thought = .0
		return (air.roost-flow.center).normalized()*2.
	var near := flow.center.distance_squared_to(_ear)<625.
	_notice_player(flow,time)
	if mind.mood=="DUET":
		var together := false
		for peer in days._wind.currents:
			if peer.breath.identity==mind.partner and peer.breath.roaming and not peer.releasing and peer.breath.companion.mood=="DUET":
				together = true
				break
		if not together: mind.next_thought = .0
	if time>=mind.next_thought or not mind.destination.is_finite():
		mind.destination = _decide(flow,time,near)
		if mind.mood!="DUET": mind.next_thought = time+(.48 if near else 2.4)
	var spin := signi(mind.turns) if absi(mind.turns)>=2 else 1
	var phase := time*(.74+.36*flow.wings)*spin+air.identity
	var orbit := Vector3(cos(phase),(.28+.35*flow.wings)*sin(phase*2.),sin(phase))
	var radius := 1.22
	match mind.mood:
		"SLEEP","RAIN":
			radius = .19
			breeze = Vector3.ZERO
		"DUET":
			breeze = Vector3.ZERO
			radius = .0
		"ASK":
			radius = .55
			orbit = (days._wind.player as FlightPlayer).camera.global_basis*Vector3(cos(phase),.14*sin(phase*2.),.18*sin(phase))
			breeze *= .08
		"PEEK":
			radius = .32
			orbit.y = .38*maxf(.0,sin(time*2.1))
			breeze *= .06
		"STEP","SKIM":
			orbit.y = .035*sin(time*5.)
			radius = .72
			breeze *= .08
		"SOAR":
			orbit.y += .54
		"HERON": radius = .38
		"FOLLOW":
			var basis := (days._wind.player as FlightPlayer).camera.global_basis
			orbit = basis.x*cos(phase)-basis.y*sin(phase)*.62
			radius = .92
			breeze *= .18
		"PAIR":
			phase = time*1.16+(.0 if air.identity<mind.partner else PI)
			orbit = Vector3(cos(phase),sin(phase)*.36,sin(phase))
			radius = 1.68
			breeze *= .25
		"PLACE":
			radius = .81
			if flow.fins>0.: orbit.y *= .23
	if flow.center.distance_squared_to(mind.destination)<2.56 and mind.mood in ["HERON","PLACE","SLEEP","RAIN"]:
		mind.remember(mind.mood,days._clock)
	if mind.mood in ["PLACE","WANDER","VISIT"]:
		match flow.style:
			"GRIN": orbit.x *= 1.4
			"SWEAT": radius = .34+.12*sin(time*7.)
			"WAIT": orbit *= smoothstep(.1,.7,sin(phase))
			"WARM","REST": radius = .34
			"STARTLE": orbit.y += .38*pow(maxf(.0,sin(time*3.)),4.)
			"TURN": orbit.z = sin(2.*phase)*.72
	var goal := mind.destination+orbit*radius
	if near and mind.mood!="DUET":
		var eye := (days._wind.player as FlightPlayer).camera.global_position
		var offset := goal-eye
		var clearance := clampf(1.55+flow.span*flow.magnification,2.,3.6)
		if offset.length_squared()<clearance*clearance:
			goal = eye+offset.normalized()*clearance
	var wind := breeze.limit_length(1.6)*(1.-smoothstep(4.,8.,distance))
	return ((goal-flow.center)*1.35+wind).limit_length(2.35)


const REACTIONS := {
	"ASK":Habits.Gesture.PUZZLED,"STARTLE":Habits.Gesture.STARTLED,"GRIN":Habits.Gesture.WAVE,
	"SWEAT":Habits.Gesture.WARM,"PEEK":Habits.Gesture.EXAMINE,"WAIT":Habits.Gesture.LISTEN,
	"STEP":Habits.Gesture.EXAMINE,"SOAR":Habits.Gesture.SHADE,"SKIM":Habits.Gesture.EXAMINE,
	"GREET":Habits.Gesture.WAVE,"WARM":Habits.Gesture.WARM,"REST":Habits.Gesture.FOLD,
	"PUFF":Habits.Gesture.SHADE,"TURN":Habits.Gesture.EXAMINE
}


func _play_along(flow: Flow,a: Days.Local,hour: float) -> void:
	var now := days._wind.elapsed
	var mind := flow.breath.companion
	var familiar := mind.playmate==a.id and mind.played==flow.motif and hour-mind.played_at>=12.
	mind.playmate = a.id
	mind.played = flow.motif
	mind.played_at = hour
	flow.audience_until = now+4.
	match flow.style:
		"ASK":
			flow.audience = a.id
			flow.audience_until = now+7.
			flow.breath.companion.next_thought = .0
			a.pause += 1.6
		"STARTLE":
			a.pause = 1.65
			a.heart.smile = .16
		"GRIN","GREET":
			a.heart.smile = 1.
			a.heart.ease = maxf(a.heart.ease,.68)
		"WARM","SWEAT","REST":
			a.heart.ease = maxf(a.heart.ease,.84)
			a.pause += .84
		"WAIT": a.pause += 2.
		"PEEK":
			a.heart.smile = .33
			a.pause += 1.2
	habits._hand(a,REACTIONS[flow.style],a.pause)
	mind.remember("PLAY_AGAIN" if familiar else "ENCOUNTER",hour)
	if familiar:
		a.heart.smile = 1.
		habits._hand(a,Habits.Gesture.WAVE,a.pause)
	var line := "PLAY_"+flow.motif
	if flow.style=="PEEK" and mind.mood!="PEEK": line = "PLAY_LOOK"
	if familiar: line = "PLAY_AGAIN"
	days._say(a,line,"ENCORE" if familiar else "WIND_GAME")
	if a.body.position.distance_squared_to(_ear)<64.: playful_reply.emit("SAY_OUT_"+line,a.body.position)


func perform_for_neighbour(flow: Flow) -> bool:
	return _watch_shape(days._clock,flow)


func _watch_shape(hour: float,performer: Flow = null) -> bool:
	# Share one resident scan across all nearby drawings per observation tick.
	var currents := days._wind.currents
	for j in (1 if performer else currents.size()):
		if not performer: _watch_cursor = (_watch_cursor+1)%currents.size()
		var flow := performer if performer else currents[_watch_cursor]
		if flow.design.is_empty() or flow.releasing or flow.center.distance_squared_to(_ear)>625.: continue
		if flow.audience_until>days._wind.elapsed or flow.breath.companion.mood=="DUET": continue
		var a: Days.Local
		var best := 42.25
		for walker in days.people:
			if walker.pause>.0 or not _available(walker): continue
			if hour-walker.heart.last_line<.56 or walker.social.quiet_until>hour: continue
			var eye := walker.body.position+Vector3.UP*1.42
			var gap := eye.distance_squared_to(flow.center)
			if gap>=best or not _clear_path(eye,flow.center): continue
			a = walker
			best = gap
		if not a: break
		a.glance = flow.center
		a.pause = 1.47+1.8*a.rhythm.curiosity
		a.heart.last_line = hour
		a.heart.smile = .74
		days._learn(a,days.stitches.portrait(flow.design),hour)
		if a.learned==hour: sketched.emit(a)
		var air := flow.breath
		var playing := REACTIONS.has(flow.style)
		if playing: _play_along(flow,a,hour)
		else: habits._hand(a,Habits.Gesture.WAVE,a.pause)
		if air.roaming and air.familiar==a.id:
			air.companion.last_meeting = hour
			air.companion.remember("VISIT",hour)
			if playing: days._note.call("WIND_FRIEND")
			else: days._say(a,"FAMILIAR","WIND_FRIEND")
		else:
			if air.roaming and air.familiar<0:
				air.familiar = a.id
				air.companion.remember("WAVE",hour)
			if playing: days._note.call("SEEN_STITCH")
			else: days._say(a,"SKETCH","SEEN_STITCH")
		return true
	return false


func advance(dt: float,hour: float) -> void:
	_step += dt
	_delay -= dt
	_breath -= dt
	var camera := get_viewport().get_camera_3d()
	_ear = camera.global_position if camera else days._wind.player.position
	if _delay<=.0:
		var elapsed := .18-_delay
		_delay = .18
		if not days._wind.currents.is_empty(): _watch_shape(hour)
		for r in days.hearths.rooms: _cool(r,hour)
		for a in days.people: _quiet(a,elapsed,hour)
	if _step>=.032:
		for j in range(knots.size()-1,-1,-1):
			var k := knots[j]
			if k.air>=.0 and hour-_hour>.14:
				days.gardens.decay(k.p,.0)
				knots.remove_at(j)
			elif not _float(k,minf(_step,.08),hour): knots.remove_at(j)
		_hour = hour
		_step = .0
	faces.advance(days,dt,hour,_ear)
	art.begin(dt,_ear)
	for k in knots:
		art.knot(k.p,k.tint,k.air,days.walks.seats[k.route].basis if k.air<.0 else Basis.IDENTITY)
	for a in days.people:
		if a.heart.sender<0 or not a.body.visible: continue
		art.knot(a.body.chest.to_global(Vector3(-.14,.342,-.151)),days.people[a.heart.sender].colour,-2.,a.body.chest.global_basis)
	art.finish()


func snapshot() -> Dictionary:
	var rows := []
	for k in knots: rows.append(k.pack())
	return {"knots":rows,"counts":[waits,doubts,reconciled,carried,delivered,cared,lingered,sketches,wishes,poured,drunk,woven]}


func restore(data: Dictionary) -> void:
	reset()
	if data.is_empty(): return
	for row: Array in data.knots:
		var k := Knot.new()
		k.maker = row[0]
		k.to = row[1]
		k.route = row[2]
		k.born = row[3]
		k.tint = row[4]
		k.p = row[5]
		k.v = row[6]
		k.air = row[7]
		knots.append(k)
	waits = data.counts[0]
	doubts = data.counts[1]
	reconciled = data.counts[2]
	carried = data.counts[3]
	delivered = data.counts[4]
	cared = data.counts[5]
	lingered = data.counts[6]
	sketches = data.counts[7]
	wishes = data.counts[8]
	if data.counts.size()>11:
		poured = data.counts[9]
		drunk = data.counts[10]
		woven = data.counts[11]
