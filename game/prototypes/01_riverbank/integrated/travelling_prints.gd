extends RefCounted

signal changed(key: String)
signal unfolded(point: Vector3,dyes: Array[Color])

const Days := preload("days_out.gd")
const Shape := preload("shapes.gd")
const Places := preload("village_lanes.gd")
const TABLE := Vector3(0,.89,3.61)
const INK := Color("423335")
const PAPER := Color("ffedbf")
const BRASS := Color("f8bf58")

class Copy:
	var board: MeshInstance3D
	var home: int
	var line: PackedVector2Array
	var destination := -1
	var delivered := -1.
	var dawn := -1.
	var hung := false
	var seen := false
	var panel: MeshInstance3D
	var sway := .0

var copies: Dictionary[int,Copy] = {}
var pinned := -1
var carrying := -1
var focus := -1
var suggested := -1
var _days: Days
var _emblem: Callable
var _saved := {}
var _next := .0
var _scan := .0


func setup(days: Days,emblem: Callable) -> void:
	_days = days
	_emblem = emblem
	days.elapsed_step.connect(_work)
	days.print_dye = pigment


func reset() -> void:
	for c in copies.values():
		if c.panel:
			c.panel.hide()
			c.panel.queue_free()
	copies.clear()
	_saved.clear()
	pinned = -1
	carrying = -1
	focus = -1
	suggested = -1
	_next = .0
	_scan = .0


func snapshot() -> Dictionary:
	var rows := {}
	for i in copies:
		var c := copies[i]
		rows[i] = [c.destination,c.delivered,c.dawn,c.hung,c.seen]
	return {"rows":rows,"pinned":pinned,"carrying":carrying,"suggested":suggested}


func restore(data: Dictionary) -> void:
	_saved = data.get("rows",{}).duplicate(true)
	pinned = data.get("pinned",-1)
	carrying = data.get("carrying",-1)
	suggested = data.get("suggested",-1)


# Rebind the original board after household nodes have been rebuilt, including older saves.
func register(i: int,home: int,board: MeshInstance3D,line: PackedVector2Array) -> void:
	if i<0 or i>=Places.PLACES.size() or copies.has(i): return
	var c := Copy.new()
	copies[i] = c
	c.board = board
	c.home = home
	c.line = line.duplicate()
	if _saved.has(i):
		var row: Array = _saved[i]
		c.destination = row[0]
		c.delivered = row[1]
		c.dawn = row[2]
		c.hung = row[3]
		c.seen = row[4]
		if c.destination>=0: _mount(i,c)


func _allowed(i: int,j: int) -> bool:
	return i!=j and copies[i].home!=Places.FIRST+j


func _table(j: int) -> Vector3:
	return _days.villages.yards[j].root.to_global(TABLE)


func target(eye: Vector3) -> Vector3:
	focus = carrying
	if carrying>=0:
		var best := INF if suggested<0 else 14.*14.
		for j in _days.villages.yards.size():
			if not _allowed(carrying,j): continue
			var gap := eye.distance_squared_to(_table(j))
			if gap<best:
				best = gap
				suggested = j
		return _table(suggested)
	if pinned>=0 and copies.has(pinned) and copies[pinned].hung:
		focus = pinned
		return copies[pinned].panel.global_position
	var nearest := INF
	var point := Vector3.INF
	for i in copies:
		var c := copies[i]
		if c.destination>=0 and (not c.hung or c.seen): continue
		var p := c.board.global_position+Vector3.DOWN*.31 if c.destination<0 else c.panel.global_position
		var gap := eye.distance_squared_to(p)
		if gap<nearest:
			nearest = gap
			focus = i
			point = p
	return point


func hint() -> String:
	if carrying>=0: return "RUB_DELIVER"
	if focus>=0:
		return "RUB_TAKE" if copies[focus].destination<0 else "RUB_RETURN"
	for c in copies.values():
		if not c.hung: return "RUB_WAIT"
	return "RUB_FINISH" if copies.size()==Places.PLACES.size() else ""


func pigment(point: Vector3) -> Color:
	var best := .36
	var ink := Color.TRANSPARENT
	for i in copies:
		var c := copies[i]
		if not c.hung: continue
		var offset := point-c.panel.global_position
		var gap := (offset+Vector3.UP*.21).length_squared()
		if gap>=best or offset.dot(c.panel.global_basis.z)<-.04: continue
		best = gap
		var dye: Color = Places.PLACES[i].paint
		ink = dye.lerp(Places.PLACES[c.destination].paint,smoothstep(.05,.44,-offset.y))
	return ink


func _puff(p: Vector3) -> bool:
	var wind := _days._wind
	return p.distance_squared_to(wind.player.position)<36. and wind.sample_at(p,false,true,true,true).length_squared()>.16


func advance(dt: float,hour: float) -> void:
	if copies.is_empty(): return
	var wind := _days._wind
	_scan -= dt
	if _scan<=.0:
		_scan = .36
		_work(dt,hour)
	var active := wind.elapsed>=_next and wind.count>wind.swirl_count
	if active and carrying>=0:
		for j in _days.villages.yards.size():
			if not _allowed(carrying,j) or not _puff(_table(j)): continue
			var c := copies[carrying]
			c.destination = j
			c.delivered = hour
			_mount(carrying,c)
			carrying = -1
			suggested = -1
			focus = -1
			_next = wind.elapsed+1.2
			changed.emit("RUB_SENT")
			return
	var chosen := -1
	var best := INF
	for i in copies:
		var c := copies[i]
		if c.destination<0:
			if active and carrying<0 and _puff(c.board.to_global(Vector3(0,-.31,.052))):
				pinned = -1
				carrying = i
				suggested = -1
				_next = wind.elapsed+1.2
				changed.emit("RUB_TAKEN")
				return
			continue
		if not c.hung: continue
		var p := c.panel.global_position
		if wind.player.position.distance_squared_to(p)>400.: continue
		c.sway = move_toward(c.sway,.0,dt*.6)
		c.panel.rotation.x = -(.065+c.sway)*(.5+.5*sin(wind.elapsed*4.3+i))
		if not active or carrying>=0 or (pinned>=0 and pinned!=i) or not _puff(p+Vector3.DOWN*.18): continue
		# A broad puff can reach two flags. Give an unseen one its first turn.
		var score := p.distance_squared_to(wind.player.position)+(40. if c.seen else .0)
		if score<best:
			best = score
			chosen = i
	if chosen>=0: _unfold(chosen)


func _unfold(i: int) -> void:
	var c := copies[i]
	if pinned==i:
		pinned = -1
		focus = -1
	c.sway = .9
	_next = _days._wind.elapsed+1.6
	var dyes: Array[Color] = [Places.PLACES[i].paint,Places.PLACES[c.destination].paint,BRASS]
	unfolded.emit(c.panel.global_position,dyes)
	if c.seen: return
	c.seen = true
	focus = -1
	changed.emit("RUB_BLOOM")
	if copies.size()!=Places.PLACES.size(): return
	for other in copies.values():
		if not other.seen: return
	changed.emit("RUB_ALBUM")


func _work(_dt: float,hour: float) -> void:
	for i in copies:
		var c := copies[i]
		if c.destination<0 or c.hung or hour<c.delivered: continue
		if c.dawn<.0 or hour<c.dawn: continue
		c.hung = true
		_mount(i,c)
		changed.emit("RUB_DAWN")


func witness(j: int,hour: float) -> void:
	for i in copies:
		var c := copies[i]
		if c.destination==j and c.dawn<.0 and hour>=c.delivered:
			c.dawn = (floori(hour/24.)+1)*24.+6.


func _mount(i: int,c: Copy) -> void:
	var root := _days.villages.yards[c.destination].root
	if not c.panel:
		c.panel = MeshInstance3D.new()
		root.add_child(c.panel)
		c.panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.panel.visibility_range_end = 32.
	var x := .56*(i+1) if i<2 else -.56*(i-1)
	c.panel.position = Vector3(x,.71,3.53)
	var s := Shape.new()
	var dye: Color = Places.PLACES[i].paint
	var local: Color = Places.PLACES[c.destination].paint
	var p := Vector3(0,-.22,.018)
	s.rod(Vector3.LEFT*.21,Vector3.RIGHT*.21,.022,INK)
	if not c.hung:
		s.rod(Vector3.LEFT*.17+Vector3.DOWN*.065,Vector3.RIGHT*.17+Vector3.DOWN*.065,.054,PAPER,1.,8)
		s.rod(Vector3.DOWN*.065+Vector3.LEFT*.025,Vector3.DOWN*.065+Vector3.RIGHT*.025,.058,dye,1.,8)
	else:
		s.box(p-Vector3.BACK*.023,Vector3(.39,.43,.012),dye)
		for side: float in [-1.,1.]:
			var tip := Vector3(side*.185,-.56,.0)
			s.triangle(Vector3(0,-.43,0),tip,Vector3(side*.19,-.43,0),local)
			s.rod(Vector3(.178*side,-.01,.01),tip,.007,BRASS)
			s.oval(tip,Vector3.ONE*.018,BRASS,.0,4)
		if c.line.is_empty():
			_emblem.call(s,p,Places.PLACES[i].craft,1.)
		else:
			for k in range(1,c.line.size()):
				var a := c.line[k-1]
				var b := c.line[k]
				if a.distance_squared_to(b)>.00001:
					s.rod(p+Vector3(a.x,a.y,0),p+Vector3(b.x,b.y,0),.012,PAPER,1.,4)
	c.panel.mesh = s.finish()
