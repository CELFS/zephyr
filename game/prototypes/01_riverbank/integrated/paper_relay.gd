extends RefCounted

const Life := preload("succession.gd")
const Yards := preload("play_yards.gd")
const Lanes := preload("village_lanes.gd")
const Art := preload("wind_game_art.gd")
const Shape := preload("shapes.gd")
enum Step { START, FOLD, CHOOSE, TRAVEL, VISIT, RETURN, DONE }
var step := Step.START
var origin := -1
var away := -1
var ready := .0
var replies: Array[int] = []
var choices: Array[int] = []
var nearby := -1
var _life: Life
var _yards: Dictionary[int,Yards.Yard]
var _note: Callable
var _rotors: Dictionary[int,MeshInstance3D] = {}
var _pieces: Array[MeshInstance3D] = []
var _ribbons: Array[MeshInstance3D] = []
var _speed := {}
var meals: Array[int] = []
var _last := -INF
var _suggested := -1


func setup(life: Life,yards: Dictionary[int,Yards.Yard],note: Callable) -> void:
	_life = life
	_yards = yards
	_note = note
	life.outings.tables.paper_meal = _meal
	life.outings.served_here.connect(_served)


func _served(a: Yards.Days.Local,_hour: float,_clay: bool) -> void:
	if not _meal(a.route) or a.route in meals: return
	for id in _life.outings.tables.places[a.route].seats:
		if id<0 or id==a.id: continue
		var guest := _life.outings.people[id]
		if guest.dish<0 or guest.route!=a.route: continue
		meals.append(a.route)
		for person in [a,guest]:
			if person.rhythm.wind_days>0: person.rhythm.wind_story = "RELAY_MEAL"
		_note.call("RELAY_MEAL")
		return


func _meal(route: int) -> bool:
	return origin>=0 and (route in replies or (step in [Step.VISIT,Step.RETURN] and route==away) or (route==origin and step>=Step.CHOOSE))


func _table(route: int) -> Node3D:
	return _life.outings.tables.places[route].root


func _options() -> void:
	choices.clear()
	var p := _table(origin).global_position
	for i in Lanes.PLACES.size():
		var route := i+Lanes.FIRST
		if route!=origin: choices.append(route)
	choices.sort_custom(func(a: int,b: int) -> bool: return p.distance_squared_to(_table(a).global_position)<p.distance_squared_to(_table(b).global_position))
	choices.resize(2)


func snapshot() -> Dictionary:
	return {"meals":meals.duplicate(),"origin":origin,"away":away,"step":step,"ready":ready,"replies":replies.duplicate()}


func restore(data: Dictionary) -> void:
	if origin>=0: _yards[origin].replies = 0
	_ribbons.clear()
	for piece in _pieces:
		piece.hide()
		piece.queue_free()
	_pieces.clear()
	_rotors.clear()
	_speed.clear()
	replies.clear()
	meals.clear()
	choices.clear()
	origin = -1
	away = -1
	nearby = -1
	_suggested = -1
	_last = -INF
	ready = .0
	step = Step.START
	if not _yards.has(int(data.get("origin",-1))): return
	origin = data.origin
	_options()
	step = clampi(data.step,Step.FOLD,Step.DONE)
	ready = data.ready
	for route: int in data.replies:
		if route in choices and route not in replies: replies.append(route)
	if step in [Step.TRAVEL,Step.VISIT,Step.RETURN]:
		if data.away in choices and data.away not in replies: away = data.away
		else: step = Step.CHOOSE
	for route: int in data.get("meals",[]):
		if _meal(route) and route not in meals: meals.append(route)
	if step>=Step.CHOOSE: _pair()
	for route in replies:
		_copy(route)
		_ribbon(route)
	if step in [Step.VISIT,Step.RETURN]: _copy(away)


func _dyes(route: int) -> Array[Color]:
	return [Yards.SITES[origin][2],Yards.SITES[route][2],Art.Silk]


func _mount(host: int,route: int,slot: int,side: int) -> void:
	var frame := _table(host)
	var hub := Vector3(side*1.06,2.04,1.71)
	var cord := Shape.new()
	cord.rod(Vector3(side*1.06,2.68,1.48),hub,.022,Art.Reed)
	cord.rod(hub,hub+Vector3.DOWN*.53,.012,Art.Red)
	cord.oval(hub+Vector3.DOWN*.49,Vector3(.054,.089,.054),Yards.SITES[route][2],0.,6)
	_pieces.append(Art.painted(cord,frame,Vector3.ZERO))
	var wheel := MeshInstance3D.new()
	wheel.mesh = Yards.Art.pinwheel(_dyes(route))
	wheel.position = hub+Vector3.BACK*.035
	wheel.scale = Vector3.ONE*1.27
	wheel.visibility_range_end = 48.
	wheel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.add_child(wheel)
	_pieces.append(wheel)
	_rotors[slot] = wheel
	_speed[slot] = .0


func _pair() -> void:
	for i in choices.size(): _mount(origin,choices[i],i,2*i-1)


func _copy(route: int) -> void:
	_mount(route,route,route,0)


func _ribbon(route: int) -> void:
	var shape := Shape.new()
	var d := float(2*choices.find(route)-1)
	var dyes := _dyes(route)
	var start := Vector3(0,-.34,0)
	for i in 4:
		var tip := start+Vector3(d*.13,-.14,.04*sin(i*2.))
		shape.rod(start,tip,.012,Art.Reed)
		shape.triangle(start,tip,tip+Vector3(d*.12,.11,.024),dyes[i%3])
		start = tip
	var ribbon := Art.painted(shape,_yards[origin].root,_yards[origin].rotor.position)
	ribbon.visibility_range_end = 42.
	_pieces.append(ribbon)
	_ribbons.append(ribbon)
	_yards[origin].replies = _ribbons.size()


func _tomorrow() -> float:
	return (floorf(_life._now()/24.)+1.)*24.+7.


func spin(route: int) -> void:
	if step==Step.START:
		origin = route
		_options()
		step = Step.FOLD
		ready = _tomorrow()
		_note.call("RELAY_FOLD")
	elif step==Step.RETURN and route==origin:
		replies.append(away)
		_ribbon(away)
		_life.petals.wheel_petals(_yards[origin].rotor.global_position,_dyes(away))
		away = -1
		step = Step.DONE if replies.size()==choices.size() else Step.CHOOSE
		_note.call("RELAY_BOTH" if step==Step.DONE else "RELAY_HOME")
	elif route==origin and not replies.is_empty():
		_life.petals.wheel_petals(_yards[origin].rotor.global_position,_dyes(replies.back()))


func target(eye: Vector3) -> Vector3:
	if step==Step.START:
		if _suggested<0:
			for route in _yards:
				if _suggested<0 or eye.distance_squared_to(_yards[route].rotor.global_position)<eye.distance_squared_to(_yards[_suggested].rotor.global_position): _suggested = route
		return _yards[_suggested].rotor.global_position
	if step in [Step.RETURN,Step.DONE]: return _yards[origin].rotor.global_position
	if step in [Step.TRAVEL,Step.VISIT]: return _table(away).to_global(Vector3(0,2.,1.74))
	if replies.size()==1: return _rotors[1-choices.find(replies[0])].global_position
	return _table(origin).to_global(Vector3(0,2.,1.74))


func advance(dt: float,eye: Vector3,interactive: bool) -> void:
	nearby = -1
	if origin<0: return
	if step==Step.FOLD and _life._now()>=ready:
		_pair()
		step = Step.CHOOSE
		_note.call("RELAY_PAIR")
	elif step==Step.TRAVEL and _life._now()>=ready:
		_copy(away)
		step = Step.VISIT
		_note.call("RELAY_ARRIVED")
	var wind := _life.system.field
	if not _ribbons.is_empty() and eye.distance_squared_to(_yards[origin].rotor.global_position)<42.*42.:
		var tilt := minf(.85,_yards[origin].air*.085)
		for i in _ribbons.size():
			_ribbons[i].rotation.x = tilt+(.08+tilt*.24)*sin(wind.elapsed*4.+i*2.)
	var hit := -1
	var best := .12
	for slot in _rotors:
		var wheel := _rotors[slot]
		var p := wheel.global_position
		var gap := eye.distance_squared_to(p)
		if gap>48.*48.: continue
		wheel.rotation.z += dt*(minf(1.6,wind.breeze.length())*.56+float(_speed[slot]))
		_speed[slot] = move_toward(_speed[slot],.0,dt*2.4)
		if gap>49.: continue
		nearby = origin if slot<choices.size() else slot
		if not interactive or wind.elapsed-_last<1.6 or wind.elapsed-wind.last_blow>1.: continue
		var force := wind.sample_at(p,false,true,true,true).length_squared()
		if force>best:
			best = force
			hit = slot
	if hit<0: return
	_last = wind.elapsed
	_speed[hit] = 7.
	var pos := _rotors[hit].global_position
	var dest := choices[hit] if hit<choices.size() else hit
	_life.habits.sound.hit(pos,_life.habits.sound.Kind.PAPER_WIND,.48)
	_life.petals.wheel_petals(pos,_dyes(dest))
	if step==Step.CHOOSE and hit<choices.size() and dest not in replies:
		away = dest
		ready = _tomorrow()
		step = Step.TRAVEL
		_note.call("RELAY_SENT")
	elif step==Step.VISIT and hit==away:
		step = Step.RETURN
		_note.call("RELAY_BACK")
