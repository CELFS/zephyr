extends RefCounted

signal petals_given(colour: Color,days: int)

const Life := preload("succession.gd")
const Days := preload("days_out.gd")
const Habits := preload("household_habits.gd")
const Art := preload("hidden_places.gd")
const Shape := preload("shapes.gd")
const Moments := ["BOND_WALK","BOND_REST","BOND_BIRD","BOND_PETALS"]
enum TimeTogether { WALK, REST, BIRD, PETALS }
var records := {}
var pinned := -1
var active := -1
var hint := ""
var progress := .0
var _life: Life
var _note: Callable
var _bird: Node3D
var _badges: Dictionary[int,Node3D] = {}
var _scan := .0
var _next := .0
var _hour := -100.
var _eddy := -1
var _call := -INF
var _time := .0
var _walk := .0
var _rest := .0
var _last := Vector3.ZERO
var _eye := Vector3.ZERO
var _launch := Vector3.ZERO
var _catch := Vector3.ZERO
var _flight := .0
var _line := ""
var _until := .0
var _free := false
var _resting := false
var _can_ask := false


func setup(life: Life,note: Callable) -> void:
	_life = life
	_note = note
	_bird = Art.paper(life)
	_bird.hide()
	life.system.dispersing.connect(_offer)


func person(id: int) -> Days.Local:
	return _life.outings.people[id]


func target(id: int) -> Vector3:
	var a := person(id)
	return a.body.global_position+Vector3.UP*1.26 if not a.indoors else _life.outings._residence(a).root.to_global(Vector3(0,1.,2.65))


func _available(a: Days.Local) -> bool:
	if a.indoors or a.homeward or a.returning or a.crossing or a.heading_out or a.doorstep>0.: return false
	if a.action not in [Days.Hobby.WALK,Days.Hobby.REST,Days.Hobby.GATHER]: return false
	if a.freight or a.unpacking or a.hook or a.package or a.dish>=0 or a.source_bed>=0: return false
	if a.social.partner>=0 or a.rhythm.expected>=0 or a.rhythm.bundle>=0 or a.rhythm.harvest>0: return false
	return a.hunger<.8 and not _life.outings._bedtime(a) and _life.system.field.climate.rainfall(a.body.position)<.62


func status(id: int) -> String:
	var a := person(id)
	if a.indoors: return "BOND_HOME"
	if not _available(a): return "BOND_GIFT" if records.has(id) and not _life.outings._bedtime(a) else "BOND_BUSY"
	return "BOND_READY"


func preference(id: int) -> int:
	var a := person(id)
	if a.tired>.52 or a.rhythm.patience>maxf(a.rhythm.curiosity,a.rhythm.care): return TimeTogether.REST
	if a.rhythm.curiosity>a.rhythm.care: return TimeTogether.BIRD
	return TimeTogether.WALK


func contacts() -> Array[int]:
	var rows: Array[int] = []
	var eye := _life.system.field.player.position
	var nearest := INF
	var newcomer := -1
	for a in _life.outings.people:
		if records.has(a.id) or a.id==pinned or a.rhythm.wind_days>0:
			rows.append(a.id)
		elif _available(a):
			var gap := eye.distance_squared_to(a.body.position)
			if gap<nearest:
				newcomer = a.id
				nearest = gap
	rows.sort_custom(func(x: int,y: int) -> bool: return person(x).rhythm.wind_seen>person(y).rhythm.wind_seen)
	if newcomer>=0: rows.append(newcomer)
	return rows


func snapshot() -> Dictionary:
	return records.duplicate(true)


func restore(data: Dictionary) -> void:
	if not _life: return
	_end()
	pinned = -1
	_call = _life.system.field.last_blow
	_eddy = _life.system.field.eddy_serial
	_next = .0
	_until = .0
	_hour = -100.
	_scan = .0
	for badge in _badges.values(): badge.queue_free()
	_badges.clear()
	records.clear()
	for id: int in data:
		if id<0 or id>=_life.outings.people.size(): continue
		records[id] = data[id].duplicate(true)
		_pin(person(id))


func _pin(a: Days.Local) -> void:
	var days: int = records[a.id].days
	if days<2: return
	if _badges.has(a.id): _badges[a.id].queue_free()
	var s := Shape.new()
	for j in 5:
		var ray := Vector3.RIGHT.rotated(Vector3.BACK,j*TAU/5.)
		s.oval(ray*.028,Vector3(.022,.022,.011),a.colour.lightened(.46),.0,5)
	s.oval(Vector3.FORWARD*.012,Vector3.ONE*.018,Art.Bloom,0,6)
	for j in mini(3,days-1):
		var p := Vector3((j-1)*.023,-.018,.0)
		s.triangle(p,p+Vector3(.022,.0,0),p+Vector3(.012,-.078-.014*j,0),[Art.Shell,Art.Foam,Art.Bloom][j])
	var badge := s.place(a.body.chest,Vector3(.103,.264,-.159))
	badge.visibility_range_end = 11.
	badge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_badges[a.id] = badge


func _end() -> void:
	active = -1
	_resting = false
	_can_ask = false
	progress = .0
	hint = ""
	_flight = .0
	_bird.hide()


func _answer(a: Days.Local,key: String) -> void:
	if _available(a):
		a.glance = _life.system.field.player.position
		a.heart.attention = -1
		_life.habits._hand(a,Habits.Gesture.WAVE,1.38)
	a.heart.seen = _hour
	a.heart.smile = .72+.25*a.rhythm.care
	_life.outings.reply(a,key)


func _offer(flow: Life.Interaction.Current,drop: bool) -> void:
	if not drop or not _free or not records.has(pinned) or _life.system.field.elapsed<_next: return
	var a := person(pinned)
	if a.indoors or not a.body.visible or _life.outings._bedtime(a): return
	var p := target(pinned)
	if p.distance_squared_to(flow.center)>2.56 or not _visible(flow.center,p): return
	for piece: Life.Parts.Part in _life.system._groups[flow]:
		if piece.current==flow and piece in _life.plants.petals.parts:
			_hour = _life._now()
			_finish(a,TimeTogether.PETALS)
			return


func _finish(a: Days.Local,kind: int) -> void:
	var row: Dictionary = records.get(a.id,{"days":0,"last":-100.,"history":[]})
	var fresh := floori(_hour/24.)!=floori(row.last/24.)
	if fresh: row.days += 1
	var key: String = Moments[kind]
	if fresh or row.history.back()[0]!=key:
		row.history.append([key,_hour])
		if row.history.size()>5: row.history.pop_front()
	row.last = _hour
	records[a.id] = row
	a.rhythm.know_wind(_hour,key)
	a.rhythm.wind_greeted = _hour
	if fresh:
		a.lonely = maxf(.0,a.lonely-.23*a.rhythm.care)
		if kind==TimeTogether.REST: a.tired = maxf(.0,a.tired-.08)
		if row.days<=4: _pin(a)
	if kind==TimeTogether.PETALS: petals_given.emit(a.colour,row.days)
	_answer(a,key+"_DONE")
	_note.call(key)
	if fresh and row.days==2: _note.call("BOND_PIN")
	_end()
	_next = _life.system.field.elapsed+6.
	_until = _next
	_line = "BOND_PINNED" if fresh and row.days==2 else "BOND_SAVED"


func _visible(p: Vector3,q: Vector3) -> bool:
	if p.distance_squared_to(q)<.01: return true
	var ray := PhysicsRayQueryParameters3D.create(p,q,1)
	ray.hit_back_faces = true
	return _life.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _meet(eye: Vector3) -> void:
	var wind := _life.system.field
	var forward := -_life.system.camera.global_basis.z
	var best := .88
	var id := -1
	for a in _life.outings.people:
		if pinned>=0 and a.id!=pinned: continue
		if not a.body.visible or eye.distance_squared_to(a.body.position)>42. or not _available(a): continue
		var p := target(a.id)
		var aim := forward.dot(eye.direction_to(p))
		if aim>best and _visible(eye,p):
			best = aim
			id = a.id
	if id<0: return
	hint = "BOND_HELLO"
	if wind.last_blow<=_call or wind.elapsed-wind.last_blow>1.15: return
	if wind.sample_at(target(id),false,true,true,true).length_squared()<.12: return
	_call = wind.last_blow
	var a := person(id)
	active = id
	_last = a.body.position
	_eye = eye
	_walk = .0
	_rest = .0
	_time = .0
	var row: Dictionary = records.get(id,{})
	var greeting: String = Moments[preference(id)]+"_ASK"
	if not row.is_empty():
		greeting = row.history.back()[0] if floori(row.last/24.)<floori(_hour/24.) else "BOND_AGAIN"
	elif a.rhythm.recognises(_hour): greeting = a.rhythm.wind_story
	a.rhythm.wind_greeted = _hour
	a.rhythm.wind_search = _hour
	_answer(a,greeting)


func _together(dt: float,eye: Vector3,loop: bool) -> void:
	var a := person(active)
	var p := target(active)
	var gap := p.distance_to(eye)
	_time += dt
	if not _available(a) or gap>10. or _time>42.:
		_end()
		_line = "BOND_LATER"
		_until = _life.system.field.elapsed+2.5
		_next = _until
		return
	var step := a.body.position-_last
	var travel := eye-_eye
	_last = a.body.position
	_eye = eye
	var wind := _life.system.field
	if _bird.visible:
		_flight += dt
		var u := minf(1.,_flight/2.)
		_bird.global_position = _launch.lerp(_catch,u)+Vector3.UP*sin(u*PI)*.74
		for j in 2: (_bird.get_child(j) as Node3D).rotation.z = (1-2*j)*.53*sin(u*PI*7.)
		hint = "BOND_CATCH"
		progress = u
		if u>.44 and eye.distance_squared_to(_bird.global_position)<.84 and eye.distance_to(_launch)>2.:
			_finish(a,TimeTogether.BIRD)
		elif _flight>5.:
			_bird.hide()
			_flight = .0
		return
	if gap>4.8 or not _visible(eye,p):
		hint = "BOND_NEAR"
		_rest = .0
		return
	if wind.elapsed-wind.last_blow>.35: _can_ask = true
	if _can_ask and not _resting and wind.last_blow>_call+1.1 and gap<3.2 and wind.sample_at(p,false,true,true,true).length_squared()>.12:
		_call = wind.last_blow
		_resting = true
		a.pause = maxf(a.pause,6.2)
		a.glance = eye
		_life.habits._hand(a,Habits.Gesture.LISTEN,4.8)
	if loop and wind.eddy_center.distance_squared_to(p)<9.:
		var ray := (eye-p).slide(Vector3.UP).normalized()
		if ray.is_zero_approx(): ray = Vector3.RIGHT
		_launch = p+Vector3.UP*.17
		_catch = _launch+ray.rotated(Vector3.UP,signf(wind.eddy_spin)*.81)*3.46
		_catch.y = maxf(_catch.y,_life.outings.paths.ground(Vector2(_catch.x,_catch.z)).y+1.)
		if _visible(_launch,_catch):
			_bird.global_position = _launch
			_bird.look_at(_catch)
			_bird.show()
			a.pause = maxf(a.pause,2.)
			_life.habits._hand(a,Habits.Gesture.SERVE,1.6)
			_life.habits.sound.hit(p,Habits.Sounds.Kind.PAPER_WIND,.48)
			return
	var distance := step.slide(Vector3.UP).length()
	if distance>.001 and distance<dt*3.:
		_rest = .0
		_walk += minf(distance,maxf(.0,travel.dot(step.normalized())))
		progress = minf(1.,_walk/4.)
		hint = "BOND_STEP"
		if _walk>=4.: _finish(a,TimeTogether.WALK)
	else:
		if travel.length()<dt*.42 and gap<3.2 and wind.elapsed-wind.last_blow>.7:
			_rest += dt
		else: _rest = .0
		progress = minf(1.,_rest/4.)
		hint = "BOND_PAUSE"
		if _rest>=4.: _finish(a,TimeTogether.REST)


func _welcome(eye: Vector3) -> void:
	if records.is_empty() or _life.outings._quiet>0. or _life.outings._homes._trade._porch._story.caption_time>0.: return
	for id: int in records:
		if pinned>=0 and pinned!=id: continue
		var a := person(id)
		var rhythm := a.rhythm
		if not a.body.visible or not rhythm.recognises(_hour): continue
		if floori(maxf(rhythm.wind_search,rhythm.wind_greeted)/24.)>=floori(_hour/24.): continue
		if eye.distance_squared_to(a.body.position)>36. or not _available(a): continue
		if a.pause>0. or rhythm.gesture>0. or a.social.quiet_until>_hour or not _visible(eye,target(id)): continue
		rhythm.wind_search = _hour
		_answer(a,records[id].history.back()[0])
		return


func advance(dt: float,free: bool) -> void:
	var wind := _life.system.field
	_free = free
	var now := _life._now()
	if not free or absf(now-_hour)>.14:
		_end()
		_call = wind.last_blow
		_until = .0
		_next = .0
	_hour = now
	var loop := _eddy!=wind.eddy_serial and wind.eddy_teaches and wind.eddy_time>.0
	_eddy = wind.eddy_serial
	if not free: return
	if active>=0:
		_together(dt,wind.player.position,loop)
		return
	if wind.elapsed<_until:
		hint = _line
		return
	_scan -= dt
	if _scan>.0: return
	_scan = .06 if wind.elapsed-wind.last_blow<1.15 else .21
	hint = ""
	if pinned>=0:
		hint = status(pinned)
		if target(pinned).distance_squared_to(wind.player.position)>49.: return
	if wind.elapsed>=_next and not _life.system.active:
		if wind.elapsed-wind.last_blow>1.15: _welcome(wind.player.position)
		_meet(wind.player.position)
