extends RefCounted

const Yards := preload("play_yards.gd")
const Rooms := preload("home_life.gd")
const Sounds := preload("close_sounds.gd")
const Shape := preload("shapes.gd")
enum Game { FETCH, YARN }
const Keys := ["HOME_FETCH","HOME_YARN"]
const Units := ["PLAY_SECONDS","PLAY_SECONDS"]
const Effects := [Sounds.Kind.FOLD,Sounds.Kind.CLOTH]

var mode := -1
var target := Vector3.INF
var hint := ""
var progress := 0
var total := 0
var result := 0
var ribbons := {}
var _play: Yards
var _yard: Yards.Yard
var _room: Rooms.Room
var _time := .0
var _last_push := -INF
var _last_call := -INF
var _last_hour := .0
var _marks: Array[MeshInstance3D] = []


func setup(play: Yards) -> void:
	_play = play
	play.ball_moved.connect(_kick)
	play.ball_delivered.connect(_return_ball)
	play.wheel_spun.connect(_spin)
	play.days.hearths.yarn_moved.connect(_push)
	play.days.hearths.yarn_batted.connect(_bat)


func stop() -> void:
	mode = -1
	_room = null
	_yard = null


func start(index: int,eye: Vector3) -> void:
	mode = index
	total = 3 if mode==Game.FETCH else 4
	progress = 0
	result = 0
	_last_push = -INF
	_last_call = _play.days._wind.last_blow
	_last_hour = _play.days._clock
	var best := INF
	if mode==Game.FETCH:
		for y in _play.courts:
			var dist := eye.distance_squared_to(y.root.global_position)
			if dist<best:
				best = dist
				_yard = y
				_room = y.room
	else:
		for r in _play.days.hearths.rooms:
			if not r.cat: continue
			var dist := eye.distance_squared_to(r.root.global_position)
			if dist<best:
				best = dist
				_room = r
	advance(.0)


func _kick(y: Yards.Yard) -> void:
	if y==_yard and progress==0 and result==0 and _play.days._wind.last_blow>_last_call:
		progress = 1
		_time = .0


func _return_ball(y: Yards.Yard) -> void:
	if y==_yard and progress==1:
		progress = 2
		_last_call = _play.days._wind.last_blow
		y.cheer = 2.


func _spin(route: int) -> void:
	if _yard and _room.route==route and progress==2 and _play.days._wind.last_blow>_last_call: progress = 3


func _push(r: Rooms.Room) -> void:
	if mode!=Game.YARN or r!=_room or result>0: return
	var now := _play.days._wind.elapsed
	if progress%2==0 and now-_last_push>.35 and _play.days._wind.last_blow>_last_call and r.batting<=.0:
		if progress==0: _time = .0
		progress += 1
	_last_push = now


func _bat(r: Rooms.Room) -> void:
	if mode==Game.YARN and r==_room and progress%2==1:
		progress += 1
		_last_call = _play.days._wind.last_blow
		# Leave the ball for the player after the first tap.
		if progress==2: r.pounce = r.batting


func advance(dt: float) -> void:
	var hour := _play.days._clock
	var day := fposmod(hour,24.)
	if absf(hour-_last_hour)>.15: progress = 0
	_last_hour = hour
	if progress>0: _time += dt
	if progress==total:
		result = maxi(1,roundi(_time*10.))
		if _yard:
			if _yard.visitor>=0: _remember(_yard.visitor,hour)
		else:
			for id in _room.company: _remember(id,hour)
		var key := Vector2i(_room.route,_room.door)
		var flags: int = ribbons.get(key,0)
		if not (flags & (1<<mode)):
			ribbons[key] = flags | (1<<mode)
			_hang(_room,mode)
		return
	if mode==Game.FETCH:
		target = _yard.rotor.global_position if progress==2 else _yard.ball.global_position
		if not Yards.playtime(day,_yard.rain):
			progress = 0
			hint = "HOME_RAIN" if Yards.playtime(day,.0) else "HOME_HOURS"
		elif _yard.walk.stage!=Yards.Walk.Stage.HOME:
			progress = 0
			target = _yard.root.global_position
			hint = "HOME_OUT"
		elif progress==1 or (progress==0 and _yard.carrying):
			hint = "HOME_RETURN"
		else:
			hint = "HOME_SPIN" if progress==2 else "HOME_FETCH_HOW"
	else:
		target = _room.wool.global_position
		if not Rooms.awake(day) or hour-_room.cat_fed<.16:
			progress = 0
			hint = "HOME_NAP" if not Rooms.awake(day) else "HOME_FEED"
		elif progress%2==1 and _room.pounce<=.0:
			progress -= 1
			hint = "HOME_YARN_HOW"
		elif progress%2==1 or _room.batting>.0 or _play.days._wind.elapsed-_last_push<=.35:
			hint = "HOME_PAUSE"
		else:
			hint = "HOME_AGAIN" if progress==2 else "HOME_YARN_HOW"


func _remember(id: int,hour: float) -> void:
	var a := _play.days.people[id]
	if not a.body.visible or a.lying>.1 or a.indoors!=(_yard==null): return
	if a.body.global_position.distance_squared_to(target)>25.: return
	a.rhythm.know_wind(hour,Keys[mode])
	a.heart.smile = .85
	a.heart.seen = hour


func restore(saved: Dictionary) -> void:
	for mark in _marks: mark.queue_free()
	_marks.clear()
	ribbons.clear()
	if saved.is_empty(): return
	for r in _play.days.hearths.rooms:
		var key := Vector2i(r.route,r.door)
		if not saved.has(key): continue
		ribbons[key] = saved[key]
		for j in Keys.size():
			if saved[key] & (1<<j): _hang(r,j)


func _hang(r: Rooms.Room,index: int) -> void:
	var s := Shape.new()
	var dye := Color("db6242") if index==Game.FETCH else Color("318981")
	s.box(Vector3.ZERO,Vector3(.014,.32,.236),dye)
	s.box(Vector3(-.009,.12,0),Vector3(.018,.018,.262),Rooms.Art.HONEY)
	s.oval(Vector3(-.012,-.046,0),Vector3(.01,.041,.055),Rooms.Art.PAPER)
	for j in 3:
		s.oval(Vector3(-.012,.045-.018*abs(j-1),.053*(j-1)),Vector3(.01,.026,.019),Rooms.Art.PAPER)
	var wall := Vector3(r.width-.087,1.61,.65+index*.31)
	var sill := Vector3(r.width*.61+(index-.5)*.28,.98,2.25)-wall
	for side: int in [-1,1]:
		var tip := sill+Vector3(.053*side,-.136,.014)
		s.rod(sill,tip,.019,dye,.63)
		s.oval(tip,Vector3(.017,.032,.017),Rooms.Art.HONEY,.0,6)
	s.oval(sill,Vector3(.046,.042,.032),dye)
	_marks.append(s.place(r.root,wall))
