extends RefCounted

const Places := preload("unexpected.gd")
const Corner := preload("corner_art.gd")
const Year := preload("res://systems/wind/almanac.gd")
const Sites := ["ROOT","REED","TIDE"]
const Hues := [Color("a7c85b"),Color("38aaaf"),Color("dc793e"),Color("98b4df")]
const Points := [Vector3(0,1.68,.52),Vector3(0,1.08,.64),Vector3(0,1.36,.38)]
var carrying := -1
var replies := {}
var hint := ""
var _places: Places
var _anchors: Array[MeshInstance3D] = []
var _marks: Dictionary[int,MeshInstance3D] = {}
var _last := -INF
var _playing := -1
var _beat := 0
var _next := .0


func setup(places: Places) -> void:
	_places = places


func snapshot() -> Dictionary:
	return {"carrying":carrying,"replies":replies.duplicate(true)}


func restore(data: Dictionary) -> void:
	for mark in _marks.values():
		mark.hide()
		mark.queue_free()
	_marks.clear()
	for anchor in _anchors:
		anchor.hide()
		anchor.queue_free()
	_anchors.clear()
	hint = ""
	_playing = -1
	_last = -INF
	replies = data.get("replies",{}).duplicate(true)
	carrying = data.get("carrying",-1)


func share(colour: Color,days: int) -> void:
	_send({"kind":"FRIEND","ink":colour,"days":mini(days,4)})


func exhibit(lines: Array) -> void:
	if carrying>=0: _send({"kind":"ART","lines":lines.duplicate(true)})


func sing(tune: PackedInt32Array) -> void:
	if carrying>=0: _send({"kind":"SONG","notes":tune.duplicate()})


func _send(reply: Dictionary) -> void:
	if carrying<0: return
	var hour := _places._life._now()
	reply.ready = (floori(hour/24.)+1)*24.+6.
	reply.season = Year.quarter(hour)
	reply.open = false
	replies[carrying] = reply
	_places._note.call("LETTER_SENT_"+Sites[carrying])
	carrying = -1


func _hang(i: int,row: Dictionary) -> void:
	var s := Corner.Shape.new()
	var ink: Color = Hues[row.season]
	var wood := Vector3(.56,.42,0)
	s.rod(-wood*Vector3(1,-1,1),wood,.024,Corner.Cedar,1.,6)
	for side: int in [-1,1]:
		s.rod(Vector3.UP*.68,Vector3(side*.49,.42,0),.009,Corner.Cream,1.,4)
	match row.kind:
		"ART":
			s.box(Vector3.ZERO,Vector3(1.32,1.04,.026),Corner.Cream)
			Corner._drawing(s,row.lines,ink)
		"FRIEND":
			for j in row.days:
				var p := Vector3(.22*(j-(row.days-1)*.5),-.11+.09*(j%2),0)
				s.rod(Vector3(p.x,.42,0),p,.009,ink,1.,4)
				for k in 5:
					s.oval(p+Vector3.RIGHT.rotated(Vector3.BACK,k*TAU/5.)*.07,Vector3(.057,.055,.03),row.ink,0,6)
				s.oval(p+Vector3.BACK*.03,Vector3.ONE*.041,Corner.Brass,0,6)
		"SONG":
			for j in 3:
				var p := Vector3(.28*(j-1),-.2+.07*row.notes[j],0)
				s.rod(Vector3(p.x,.42,0),p,.011,ink,1.,4)
				s.rod(p,p+Vector3.DOWN*.18,.064,Corner.Inks[row.notes[j]],1.36,8)
				s.oval(p+Vector3.DOWN*.2,Vector3.ONE*.04,Corner.Brass,0,6)
	s.triangle(wood,wood+Vector3.RIGHT*.19,wood+Vector3.DOWN*.28,ink)
	var hook: Vector3 = Points[i]+Vector3.UP*.68
	var support := Corner.Shape.new()
	if i==Places.Site.POOL:
		for side: int in [-1,1]:
			var base := Vector3(side*.86,-.3,hook.z)
			var top := Vector3(base.x,hook.y,hook.z)
			support.rod(base,top,.032,Places.Paint.Reed,1.,5)
			support.rod(top,hook,.024,Places.Paint.Reed,1.,5)
			support.oval(top,Vector3(.046,.16,.046),Corner.Wood,0,6)
	else:
		support.rod(hook,hook+Vector3.UP*.79,.012,Corner.Cream,1.,4)
	var anchor := Places.Paint.painted(support,_places.homes[i],Vector3.ZERO)
	anchor.visibility_range_end = 30.
	_anchors.append(anchor)
	var mark := Places.Paint.painted(s,_places.homes[i],Points[i])
	mark.visibility_range_end = 30.
	_marks[i] = mark


func advance(loop: bool,eye: Vector3,hour: float) -> void:
	hint = ""
	var i := _places._local
	if i<0 or not _places.found.has(Places.Keys[i]):
		_playing = -1
		return
	var wind := _places._wind
	var p := _places.homes[i].to_global(Points[i])
	var gap := eye.distance_squared_to(p)
	if gap>64.:
		_playing = -1
		return
	if not replies.has(i):
		if carrying>=0 and carrying!=i:
			hint = "LETTER_FULL"
			return
		if _places._open>0.: return
		hint = "LETTER_ROUTE" if carrying==i else "LETTER_TAKE"
		if loop and wind.eddy_center.distance_squared_to(p)<4. and _places._clear(eye,p):
			if carrying==i:
				carrying = -1
				hint = "LETTER_TAKE"
				return
			carrying = i
			_places._note.call("LETTER_"+Sites[i])
			_places._life.habits.sound.hit(p,Places.Calls[i],.52)
			hint = "LETTER_ROUTE"
		return
	var row: Dictionary = replies[i]
	if hour<row.ready:
		hint = "LETTER_WAIT"
		return
	if not _marks.has(i): _hang(i,row)
	var mark := _marks[i]
	mark.rotation.x = .09*sin(wind.elapsed*2.)+.24*maxf(.0,1.-(wind.elapsed-_last))
	mark.position = Points[i]+(Vector3.UP-mark.basis.y)*.68
	hint = "LETTER_READ"
	if _playing==i and wind.elapsed>=_next:
		_places._life.habits.sound.chime(p,row.notes[_beat])
		_beat += 1
		_next = wind.elapsed+.36
		if _beat==3: _playing = -1
	if gap>36. or wind.elapsed-_last<1.6 or wind.last_blow<=_last or wind.elapsed-wind.last_blow>1.: return
	if -_places._life.system.camera.global_basis.z.dot(eye.direction_to(p))<.82: return
	if wind.sample_at(p,false,true,true,true).length_squared()<.12: return
	_last = wind.elapsed
	if not row.open:
		row.open = true
		_places._note.call("LETTER_"+Sites[i]+"_"+row.kind)
	if row.kind=="SONG":
		_playing = i
		_beat = 0
		_next = _last
	else:
		_places._life.habits.sound.hit(p,Places.Calls[i],.6)
	_places._life.petals.wheel_petals(p,[Hues[row.season],row.get("ink",Corner.Cream)])
