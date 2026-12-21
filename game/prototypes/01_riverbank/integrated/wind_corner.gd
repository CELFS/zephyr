extends RefCounted

signal displayed(lines: Array)
signal replayed(tune: PackedInt32Array)

const Art := preload("corner_art.gd")
const Kind := Art.Kind
const Life := preload("succession.gd")
const Limit := 24
const Span := 1.6
const Radius := 4
var answering := false
var editing := false
var home := Vector3.INF
var kind := Kind.BED
var ink := 0
var slot := 0
var turn := 0
var issue := ""
var rows := {}
var _nodes: Dictionary[Vector2i,MeshInstance3D] = {}
var _motion := {}
var _history: Array = []
var _life: Life
var _note: Callable
var _ghost: MeshInstance3D
var _ring: MeshInstance3D
var _cursor := Vector2i.ZERO
var _point := Vector3.INF
var _dirty := true
var _query := PhysicsShapeQueryParameters3D.new()
var _next := .0
var _beat := .0
var _message := ""
var _until := .0
var _recent: Array[Vector2i] = []
var _hush := .0
var moving := {}
var _from := Vector2i.ZERO
var _last_note := -INF
var _focus := ""
var tune := PackedInt32Array()
var _playback := PackedInt32Array()
var _speaker := Vector2i.ZERO
var _next_note := .0


func setup(life: Life,note: Callable) -> void:
	_life = life
	_note = note
	var box := BoxShape3D.new()
	box.size = Vector3(1.55,2.32,1.55)
	_query.shape = box
	_query.collision_mask = 1
	var outline := Art.Shape.new()
	for d in [-.78,.78]:
		outline.box(Vector3(d,.025,0),Vector3(.051,.03,1.6),Color.WHITE)
		outline.box(Vector3(0,.025,d),Vector3(1.6,.03,.051),Color.WHITE)
	_ring = outline.place(life,Vector3.ZERO)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring.material_override = paint
	_ring.hide()


func edit(value: bool) -> void:
	moving = {}
	editing = value
	_ring.hide()
	if _ghost: _ghost.hide()
	_dirty = true
	_message = ""
	issue = ""
	_point = Vector3.INF
	_next = .0
	if value: _select(0)


func _select(delta: int) -> void:
	var patterns := _life.system.patterns
	if patterns.is_empty():
		slot = 0
		return
	for i in patterns.size():
		slot = posmod(slot+delta,patterns.size())
		if not patterns[slot].is_empty(): return
		if delta==0: delta = 1


func _has_art() -> bool:
	return slot<_life.system.patterns.size() and not _life.system.patterns[slot].is_empty()


func _data() -> Dictionary:
	if not moving.is_empty():
		var copy := moving.duplicate()
		copy.point = _point
		copy.turn = turn
		return copy
	var item := {"kind":kind,"ink":ink,"turn":turn,"point":_point}
	if kind==Kind.FRAME:
		item.lines = _life.system.patterns[slot].duplicate(true) if _has_art() else []
		item.title = _life.system.pattern_names.get(slot,"")
	return item


func snapshot() -> Dictionary:
	return {"home":home,"rows":rows.duplicate(true),"tune":tune.duplicate()} if not rows.is_empty() else {}


func restore(data: Dictionary) -> void:
	edit(false)
	_history.clear()
	_recent.clear()
	_hush = .0
	_last_note = -INF
	_focus = ""
	_playback.clear()
	tune.clear()
	_beat = .0
	kind = Kind.BED
	turn = 0
	slot = 0
	ink = 0
	for key in _nodes.keys(): _remove(key)
	home = data.get("home",Vector3.INF)
	if not home.is_finite(): return
	for pitch: int in data.get("tune",[]):
		if pitch>=0 and pitch<Art.Notes.size() and tune.size()<3: tune.append(pitch)
	if tune.size()!=3: tune.clear()
	for key: Vector2i in data.get("rows",{}):
		var item: Dictionary = data.rows[key]
		if not _inside(key) or not item.point.is_finite() or item.kind<0 or item.kind>=Art.Keys.size(): continue
		if item.ink<0 or item.ink>=Art.Inks.size() or (item.kind==Kind.FRAME and item.get("lines",[]).is_empty()): continue
		_place(key,item)
		if rows.size()>=Limit: break
	if rows.is_empty(): home = Vector3.INF


func _model(item: Dictionary) -> MeshInstance3D:
	var parts := Art.build(item)
	var body := MeshInstance3D.new()
	body.mesh = parts[0]
	body.rotation.y = item.turn*PI*.5
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.visibility_range_end = 54.
	if parts[1]:
		var prop := MeshInstance3D.new()
		prop.mesh = parts[1]
		prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prop.visibility_range_end = 42.
		prop.position = Vector3(0,Art.Heights[item.kind],.135 if item.kind==Kind.WHEEL else .0)
		body.add_child(prop)
	_life.add_child(body)
	return body


func _place(key: Vector2i,item: Dictionary) -> void:
	var model := _model(item)
	model.global_position = item.point
	_nodes[key] = model
	rows[key] = item
	_motion[key] = [.0,-INF]


func _remove(key: Vector2i) -> void:
	_nodes[key].hide()
	_nodes[key].queue_free()
	_nodes.erase(key)
	rows.erase(key)
	_motion.erase(key)
	_recent.erase(key)
	if rows.is_empty(): home = Vector3.INF
	if _speaker==key: _playback.clear()


func _inside(cell: Vector2i) -> bool:
	return maxi(absi(cell.x),absi(cell.y))<=Radius


func _check(p: Vector2) -> String:
	var paths := _life.outings.paths
	if absf(p.x)>386. or absf(p.y)>386.: return "NOOK_LAND"
	var ground := paths.ground(p)
	_point = ground
	if home.is_finite() and not _inside(_cursor): return "NOOK_RANGE"
	if _life.system.camera.global_position.distance_squared_to(ground)>81.: return "NOOK_LOW"
	if rows.has(_cursor):
		_point = rows[_cursor].point
		return "NOOK_OCCUPIED" if moving.is_empty() else "NOOK_TAKEN"
	if paths.land.water_distance(ground)<1.18: return "NOOK_DRY"
	if paths.overlaps_trail(ground,.88): return "NOOK_PATH"
	var low := ground.y
	for x in [-.79,.79]:
		for z in [-.79,.79]:
			var h := paths.ground(p+Vector2(x,z)).y
			low = minf(low,h)
			_point.y = maxf(_point.y,h)
	if _point.y-low>.59: return "NOOK_SLOPE"
	_point.y += .12
	_query.transform = Transform3D(Basis.IDENTITY,_point+Vector3.UP*1.13)
	var space := _life.get_world_3d().direct_space_state
	if not space.intersect_shape(_query,1).is_empty(): return "NOOK_BLOCK"
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(_life.system.camera.global_position,_point+Vector3.UP*.19,1)).is_empty(): return "NOOK_BLOCK"
	if moving.is_empty():
		if rows.size()>=Limit: return "NOOK_FULL"
		if kind==Kind.FRAME and not _has_art(): return "NOOK_EMPTY"
	return ""


func _preview() -> void:
	var cam := _life.system.camera
	var ray := -cam.global_basis.z
	var at := cam.global_position+ray*3.2
	var p := Vector2(at.x,at.z)
	_cursor = Vector2i.ZERO
	if home.is_finite():
		var anchor := Vector2(home.x,home.z)
		_cursor = Vector2i(((p-anchor)/Span).round())
		p = anchor+Vector2(_cursor)*Span
	_point = Vector3.INF
	issue = _check(p)
	if _dirty:
		if _ghost:
			_ghost.hide()
			_ghost.queue_free()
		_ghost = _model(_data())
		_dirty = false
	_ring.visible = _point.is_finite() and issue not in ["NOOK_RANGE","NOOK_LOW"]
	_ghost.visible = _ring.visible and issue.is_empty()
	if _ring.visible:
		_ring.global_position = _point
		_ring.material_override.albedo_color = Color("88ffcd") if issue.is_empty() else Color("ff644a")
		_ghost.global_position = _point


func _tell(key: String) -> void:
	_message = key
	_until = _life.system.field.elapsed+1.3


func message() -> String:
	if issue in ["NOOK_OCCUPIED","NOOK_TAKEN"]: return issue
	if _life.system.field.elapsed<_until and not _message.is_empty(): return _message
	if issue.is_empty() and not moving.is_empty(): return "NOOK_MOVE"
	if issue.is_empty() and home.is_finite(): return "NOOK_ADD"
	return issue if not issue.is_empty() else "NOOK_AIM"


func handle(code: int) -> bool:
	_message = ""
	if not moving.is_empty() and code in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_DELETE,KEY_BACKSPACE]:
		if code==KEY_BACKSPACE: edit(true)
		else: _tell("NOOK_MOVE")
		return true
	match code:
		KEY_LEFT,KEY_RIGHT:
			kind = posmod(kind+(1 if code==KEY_RIGHT else -1),Art.Keys.size())
		KEY_UP,KEY_DOWN:
			var direction := 1 if code==KEY_UP else -1
			if kind==Kind.FRAME: _select(direction)
			else: ink = posmod(ink+direction,Art.Inks.size())
		KEY_TAB: turn = (turn+1)%4
		KEY_BACKSPACE:
			if _history.is_empty():
				_tell("NOOK_NONE")
				return true
			var last: Array = _history.pop_back()
			if last.size()==4:
				_remove(last[0])
				home = last[2]
				_place(last[3],last[1])
			elif last[1].is_empty(): _remove(last[0])
			else:
				home = last[2]
				_place(last[0],last[1])
			_tell("NOOK_UNDONE")
		KEY_ENTER,KEY_KP_ENTER,KEY_DELETE:
			if not _point.is_finite() or not _ring.visible: return true
			if code==KEY_DELETE:
				if not rows.has(_cursor): return true
				_history.append([_cursor,rows[_cursor],home])
				_remove(_cursor)
				_tell("NOOK_REMOVED")
			elif issue=="NOOK_OCCUPIED":
				_from = _cursor
				moving = rows[_from]
				kind = moving.kind
				ink = moving.ink
				turn = moving.turn
			elif not moving.is_empty():
				if not issue.is_empty(): return true
				var anchor := home
				_history.append([_cursor,moving,anchor,_from])
				_remove(_from)
				home = anchor
				_place(_cursor,_data())
				moving = {}
				_tell("NOOK_PLACED")
			else:
				if not issue.is_empty(): return true
				_history.append([_cursor,{},home])
				if rows.is_empty(): home = _point
				_place(_cursor,_data())
				_note.call("NOOK_FIRST")
				if kind==Kind.FRAME: _note.call("NOOK_SHOW")
				_tell("NOOK_PLACED")
			_life.habits.sound.hit(_point,_life.habits.sound.Kind.BOARD,.48)
			if _history.size()>32: _history.pop_front()
		_: return false
	_dirty = true
	_ring.hide()
	_point = Vector3.INF
	_next = .0
	return true


func _play(cell: Vector2i,item: Dictionary,at: Vector3,time: float) -> void:
	var sound := _life.habits.sound
	match item.kind:
		Kind.BELL:
			_playback.clear()
			sound.chime(at,item.ink)
			if time>_hush: _recent.clear()
			_hush = time+6.
			if cell not in _recent: _recent.append(cell)
			if _recent.size()>=3:
				tune.clear()
				for key in _recent: tune.append(rows[key].ink)
				_note.call("NOOK_SONG")
				_recent.clear()
				_life.petals.wheel_petals(at,[Art.Inks[item.ink],Art.Cream])
		Kind.BED,Kind.FRAME,Kind.WHEEL:
			if item.kind==Kind.FRAME and answering:
				displayed.emit(item.lines)
			if item.kind==Kind.WHEEL and not tune.is_empty() and _playback.is_empty() and time-_last_note>1.:
				_speaker = cell
				_playback = tune.duplicate()
				_next_note = time+.12
			sound.hit(at,sound.Kind.PAPER_WIND,.46)
			_life.petals.wheel_petals(at,[Art.Inks[item.ink],Art.Cream])


func advance(dt: float) -> void:
	_next -= dt
	if editing and _next<=.0:
		_preview()
		_next = .065
	_focus = ""
	if rows.is_empty(): return
	var field := _life.system.field
	var eye := field.player.global_position
	if eye.distance_squared_to(home)>32.*32.:
		_playback.clear()
		return
	if not _playback.is_empty() and field.elapsed>=_next_note:
		var pitch := _playback[0]
		_playback.remove_at(0)
		_next_note = field.elapsed+.36
		var hub: Vector3 = rows[_speaker].point+Vector3.UP*Art.Heights[Kind.WHEEL]
		_life.habits.sound.chime(hub,pitch)
		_life.petals.wheel_petals(hub,[Art.Inks[pitch]])
		_note.call("NOOK_REPLAY")
		if answering and _playback.is_empty(): replayed.emit(tune)
	_beat -= dt
	var check := _beat<=.0 and not editing and field.elapsed-field.last_blow<1.
	if check: _beat = .11
	var best := .0
	var bell := Vector2i.ZERO
	for key: Vector2i in rows:
		var item: Dictionary = rows[key]
		if item.kind not in [Kind.BED,Kind.BELL,Kind.FRAME,Kind.WHEEL]: continue
		var motion: Array = _motion[key]
		var at: Vector3 = item.point+Vector3.UP*Art.Heights[item.kind]
		if item.kind==Kind.FRAME and eye.distance_squared_to(at)<12. and -_life.system.camera.global_basis.z.dot(eye.direction_to(at))>.89:
			_focus = item.title
		if check and eye.distance_squared_to(at)<49. and (item.kind in [Kind.BELL,Kind.WHEEL] or field.elapsed-motion[1]>1.25) and field.sample_at(at,false,true,true,true).length_squared()>.16:
			if item.kind in [Kind.BELL,Kind.WHEEL] or (answering and item.kind==Kind.FRAME):
				var aim := -_life.system.camera.global_basis.z.dot(eye.direction_to(at))
				var score := aim-.002*at.distance_squared_to(eye)
				if aim>.85 and score>best:
					bell = key
					best = score
			else:
				motion[0] = 1.
				motion[1] = field.elapsed
				_play(key,item,at,field.elapsed)
		if item.kind==Kind.BED: continue
		var prop := _nodes[key].get_child(0) as MeshInstance3D
		if item.kind==Kind.WHEEL: prop.rotation.z += dt*(.35*field.breeze.length()+9.*motion[0])
		else: prop.rotation.x = sin(field.elapsed*4.+key.x)*(.032+.32*motion[0])
		motion[0] = move_toward(motion[0],.0,dt*.53)
	if best>.0 and field.last_blow-_last_note>.25 and field.elapsed-_motion[bell][1]>.45:
		if rows[bell].kind==Kind.BELL: _last_note = field.last_blow
		_motion[bell] = [1.,field.elapsed]
		_play(bell,rows[bell],rows[bell].point+Vector3.UP*Art.Heights[rows[bell].kind],field.elapsed)
