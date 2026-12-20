extends RefCounted

signal changed(key: String)

const Stories := preload("workshop_stories.gd")
const Days := preload("days_out.gd")
const Pen := preload("wind_stitches.gd")
const Shape := preload("shapes.gd")
const Art := preload("room_art.gd")
const HINGE := Vector3(.78,1.91,2.29)
const FACE := Vector3(0,-.31,.052)
const DYES := [Color("276f71"),Color("b44932"),Color("56639b"),Color("6b763b")]
enum Stage { SEEK, ASK, DRY, HUNG }

var stories := Stories.new()
var stage := Stage.SEEK
var host := -1
var motif := 0
var due := .0
var visited := false
var drawing := PackedVector2Array()
var _days: Days
var _salt := 0
var _last_day := -1
var _board: MeshInstance3D
var _finished := {}
var _boards: Array[MeshInstance3D] = []
var _sway := .0
var _next_look := .0
var _next_walk := .0
var _listener := -1


func setup(days: Days) -> void:
	_days = days
	stories.setup(days)
	days.stitches.completed.connect(_stroke)
	reset()


func reset() -> void:
	stories.reset()
	for board in _boards:
		board.hide()
		board.queue_free()
	_boards.clear()
	_finished.clear()
	_board = null
	stage = Stage.SEEK
	host = -1
	visited = false
	drawing.clear()
	_salt = RandomNumberGenerator.new().randi()
	_last_day = -1
	_sway = .0
	_next_look = .0
	_next_walk = .0
	_listener = -1
	due = .0


func target() -> Vector3:
	return _board.to_global(FACE) if _board else Vector3.INF


func follow_up() -> bool:
	return motif>=Stories.OFFSET and (stage==Stage.ASK or stage==Stage.HUNG and not visited)


func hint() -> String:
	if stage==Stage.ASK:
		if target().distance_squared_to(_days._wind.player.position)<36.: return "SIGN_CLOSE"
		if floori(_days._clock/24.)==floori(due/24.): return "SIGN_TODAY"
	if stage==Stage.HUNG and visited: return "SIGN_SEEN"
	return "THREAD_SIGN_"+str(stage)


func _address(a: Days.Local) -> Vector2i:
	return Vector2i(a.room.route,a.room.door)


func _place(a: Days.Local) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.position = HINGE
	node.visibility_range_end = 26.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.room.root.add_child(node)
	_boards.append(node)
	return node


# One roll per walker and valley day. Looking away or loading a save keeps the same roll.
func can_offer(hour: float) -> bool:
	if stage!=Stage.SEEK and not (stage==Stage.HUNG and hour>=due+48.): return false
	var time := fposmod(hour,24.)
	return time>=8. and time<18.5 and floori(hour/24.)>_last_day


func _free(a: Days.Local,hour: float) -> bool:
	if a.action!=Days.Hobby.WALK or a.homeward or a.returning or a.heading_out or a.crossing or a.doorstep>.0: return false
	if a.route!=a.home or a.pause>.0 or a.social.partner>=0 or a.social.visit>=0 or a.social.quiet_until>hour: return false
	if a.hook or a.package or a.source_bed>=0 or a.dish>=0 or a.rhythm.harvest>0 or a.rhythm.bundle>=0: return false
	if a.rhythm.expected>=0 or a.rhythm.gesture>.0 or a.hunger>.68 or a.tired>.7 or _days._bedtime(a): return false
	return not a.indoors and not a.freight and not a.unpacking and not _finished.has(_address(a))


func workshop_target(eye: Vector3) -> Vector3:
	if follow_up() and stories.prints.carrying<0 and stories.prints.pinned<0: return target()
	var goal := stories.target(eye)
	if goal.is_finite() or not can_offer(_days._clock):
		_listener = -1
		return goal
	if _days._wind.elapsed>=_next_walk:
		_next_walk = _days._wind.elapsed+.86
		_listener = -1
		var best := INF
		for id in stories.listeners():
			var person := _days.people[id]
			var gap := person.body.position.distance_squared_to(eye)
			if gap>=best or not _free(person,_days._clock): continue
			if _days._wind.climate.rainfall(person.body.position)>.36: continue
			best = gap
			_listener = id
	return _days.people[_listener].body.position+Vector3.UP*1.28 if _listener>=0 else Vector3.INF


func workshop_hint() -> String:
	if follow_up() and stories.prints.carrying<0 and stories.prints.pinned<0: return hint()
	if _listener>=0: return "RUB_LISTENER"
	return stories.hint()


func offer(a: Days.Local,hour: float) -> bool:
	if not _free(a,hour) or _days._quiet>.0 or _days._homes._trade._porch._story.caption_time>.0: return false
	var day := floori(hour/24.)
	var roll := hash(Vector3i(_salt,day,a.id))
	var craft := stories.request(a.id)
	if craft<0 and roll%5>=3: return false
	var point := a.body.position+Vector3.UP*1.28
	var eye := _days._wind.player.position
	if absf(eye.y-point.y)>3. or _days._wind.climate.rainfall(point)>.36: return false
	if not a.body.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(point,eye,1)).is_empty(): return false
	if stage==Stage.HUNG:
		_board.rotation.x = .0
		_clear()
	host = a.id
	motif = Stories.OFFSET+craft if craft>=0 else (roll>>5)%2
	stage = Stage.ASK
	_last_day = day
	due = day*24.+43.
	_board = _place(a)
	_board.mesh = _carve(a,motif,drawing,false)
	a.glance = eye
	a.pause = 2.6
	if craft>=0:
		_days._say(a,"COPY_"+str(Stories.Places.PLACES[craft].key))
	else:
		_days._say(a,"SIGN_BIRD" if motif==0 else "SIGN_BLOOM")
	changed.emit("SIGN_ASK")
	return true


func _stroke(line: Pen.Stroke) -> void:
	if stage!=Stage.ASK or line.points.size()<3 or _days._clock>=due: return
	var p := target()
	if not _in_front(p): return
	var near := false
	var box := AABB(line.points[0],Vector3.ZERO)
	for point in line.points:
		if point.distance_squared_to(p)<1.44: near = true
		box = box.expand(point)
	if not near or box.size.length_squared()<.16: return
	var center := box.get_center()
	var frame := _board.get_parent_node_3d().global_basis.inverse()
	var extent := .0
	var count := mini(25,line.points.size())
	for i in count:
		var v := line.points[roundi(float(i)*(line.points.size()-1)/(count-1))]-center
		var local := frame*v
		var projected := Vector2(local.x,local.y)
		extent = maxf(extent,maxf(absf(projected.x),absf(projected.y)))
		drawing.append(projected)
	if extent<.1:
		drawing.clear()
		return
	for i in drawing.size(): drawing[i] *= .15/extent
	_answer(_days._clock)


func _in_front(p: Vector3) -> bool:
	var eye := _days._wind.player.position
	if eye.distance_squared_to(p)>36. or _board.get_parent_node_3d().to_local(eye).z<2.24: return false
	return _board.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye,p,1)).is_empty()


func _answer(hour: float) -> void:
	stage = Stage.DRY
	due = (floori(hour/24.)+1)*24.+6.
	_sway = .78
	_board.mesh = _carve(_days.people[host],motif,drawing,false)
	changed.emit("SIGN_SKETCH" if not drawing.is_empty() else "SIGN_PUFF")


func advance(dt: float,hour: float) -> void:
	stories.advance(dt,hour)
	if stage==Stage.SEEK: return
	if stage==Stage.ASK and hour>=due:
		_board.hide()
		_boards.erase(_board)
		_board.queue_free()
		_clear()
		return
	if stage==Stage.DRY and hour>=due:
		stage = Stage.HUNG
		var a := _days.people[host]
		_finished[_address(a)] = [host,motif,drawing.duplicate()]
		_board.mesh = _carve(a,motif,drawing,true)
		a.rhythm.know_wind(due,"SIGN_THANKS")
		changed.emit("SIGN_DAWN")
		if motif>=Stories.OFFSET:
			stories.prints.register(motif-Stories.OFFSET,a.home,_board,drawing)
			stories.hung(motif-Stories.OFFSET)
	if stage==Stage.HUNG and visited and floori(hour/24.)>floori(due/24.):
		_board.rotation.x = .0
		_clear()
		return
	var p := target()
	var wind := _days._wind
	if wind.player.position.distance_squared_to(p)>144.: return
	if wind.count>wind.swirl_count and wind.sample_at(p,false,true,true,true).length_squared()>.16:
		if stage==Stage.ASK and _in_front(p): _answer(hour)
		_sway = .78
	_sway = move_toward(_sway,.0,dt*.53)
	_board.rotation.x = -(.035+_sway)*(.5+.5*sin(wind.elapsed*5.6))
	if stage==Stage.HUNG and not visited and wind.elapsed>=_next_look:
		_next_look = wind.elapsed+.23
		if _in_front(p):
			visited = true
			changed.emit("SIGN_VISIT")


func _clear() -> void:
	stage = Stage.SEEK
	host = -1
	_board = null
	drawing.clear()
	visited = false
	_sway = .0


func snapshot() -> Dictionary:
	return {"workshops":stories.snapshot(),"salt":_salt,"day":_last_day,"stage":stage,"host":host,"motif":motif,"due":due,"seen":visited,"line":drawing.duplicate(),"finished":_finished.duplicate(true)}


func restore(data: Dictionary) -> void:
	reset()
	if data.is_empty(): return
	stories.restore(data.get("workshops",{}))
	_salt = data.salt
	_last_day = data.day
	stage = data.stage
	host = data.host
	motif = data.motif
	due = data.due
	visited = data.seen
	drawing = data.line.duplicate()
	_finished = data.finished.duplicate(true)
	for key in _finished:
		var row: Array = _finished[key]
		var a := _days.people[row[0]]
		var board := _place(a)
		board.mesh = _carve(a,row[1],row[2],true)
		if row[1]>=Stories.OFFSET: stories.prints.register(row[1]-Stories.OFFSET,a.home,board,row[2])
		if stage==Stage.HUNG and host==a.id: _board = board
	if stage==Stage.ASK or stage==Stage.DRY:
		var a := _days.people[host]
		_board = _place(a)
		_board.mesh = _carve(a,motif,drawing,false)


func _carve(a: Days.Local,kind: int,line: PackedVector2Array,finished: bool) -> Mesh:
	var s := Shape.new()
	var dye: Color = DYES[a.room.local]
	for side: float in [-1.,1.]:
		var end := Vector3(.15*side,-.127,0)
		s.rod(Vector3.ZERO,end,.009,Art.OAK)
		s.rod(end,end+Vector3(0,0,.05),.018,Art.HONEY)
	s.box(FACE-Vector3.BACK*.05,Vector3(.46,.41,.068),Art.OAK)
	s.box(FACE-Vector3.BACK*.012,Vector3(.414,.368,.019),dye if finished else Art.HONEY)
	var ink := Art.PAPER if finished else Art.INK
	if not line.is_empty():
		for i in range(1,line.size()):
			if line[i].distance_squared_to(line[i-1])<.00001: continue
			s.rod(FACE+Vector3(line[i-1].x,line[i-1].y,0),FACE+Vector3(line[i].x,line[i].y,0),.012,ink,1.,4)
	elif kind>=Stories.OFFSET:
		var place: Dictionary = Stories.Places.PLACES[kind-Stories.OFFSET]
		Stories.emblem(s,FACE,place.craft,1.)
	elif kind==0:
		for k: float in [-1.,1.]:
			s.triangle(FACE,FACE+Vector3(k*.175,.116,0),FACE+Vector3(k*.078,-.046,0),ink)
		s.triangle(FACE,FACE+Vector3(-.062,-.12,0),FACE+Vector3(.062,-.12,0),ink)
	else:
		for i in 6:
			var d := Vector3.UP.rotated(Vector3.BACK,i*TAU/6.)
			var w := d.cross(Vector3.BACK)*.04
			s.quad(FACE,FACE+d*.083+w,FACE+d*.155,FACE+d*.083-w,ink)
	if finished:
		for side in [-1,1]:
			var top := Vector3(.12*side,-.51,0)
			s.rod(top,top+Vector3.DOWN*.085,.008,Art.OAK)
			s.oval(top+Vector3.DOWN*.092,Vector3(.032,.045,.032),Art.HONEY,.0,6)
	return s.finish()
