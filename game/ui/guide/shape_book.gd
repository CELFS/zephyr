extends Control

const Interaction := preload("res://systems/interaction/interaction_system.gd")
const Flow := preload("res://systems/wind/holding_current.gd")
const Rig := Flow.Rig
const VIEWS := ["SH_FRONT","SH_SIDE","SH_TOP","SH_ANGLE"]
const INK := Color("103335")
const PAPER := Color("fffaea")
const MINT := Color("95e5c3")
const SUN := Color("ffcf80")
const FOG := Color("afd1c7")
const PAD := Rect2(199,83,558,331)
const CENTER := Vector2(478,249)
const SCALE := 172.
const LIMIT := 12
const SLOTS := 6
const TOOLS := ["SH_TURN_L","SH_TURN_R","SH_STRETCH","SH_SQUASH","SH_COPY","SH_PAIR"]
var _tools := false
var _roles := false
var _still := false
var _future: Array = []
var _gallery := false
var _category := 0
var _cards: Array = []
var _hover := ""
var _refresh := .0
var _library := false
var _name_field := LineEdit.new()
var _orbit := Basis.IDENTITY
var _rotating := false
var _append := false
var _overwrite := -1
var _title := ""
const MOVES := ["SH_STILL","SH_SWAY","SH_BEAT","SH_BLOOM"]
const FINISH := {"SH_APPLY":&"shape","SH_FLY":&"fly_shape","SH_SEND":&"send_shape","SH_EXHIBIT":&"exhibit_shape"}
signal closed
var control: Interaction
var font: Font
var lines: Array = []
var selected := -1
var slot := 0
var _stock: Array[StringName] = []
var _buttons: Dictionary[String,Rect2] = {}
var _path := PackedVector3Array()
var _drag := -1
var _drag_started := false
var _from := Vector2.ZERO
var _clock := .0
var _rig := Rig.new()
var _view := 0
var _record := false
var _bend := -1
var _gesture := PackedVector3Array()
var _colours := {}
var _notice := ""
var _history: Array = []
var _canvas := Node2D.new()


func _ready() -> void:
	var mask := Control.new()
	mask.position = PAD.position
	mask.size = PAD.size
	mask.clip_contents = true
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mask)
	mask.add_child(_canvas)
	add_child(_name_field)
	_name_field.position = Vector2(222,333)
	_name_field.size = Vector2(354,42)
	_name_field.max_length = 24
	_name_field.add_theme_font_size_override("font_size",19)
	_name_field.text_submitted.connect(func(_value: String) -> void: _name_field.release_focus())
	_name_field.hide()
	_canvas.position = -PAD.position
	_canvas.draw.connect(_preview)


func open(system: Interaction,face: Font) -> void:
	control = system
	font = face
	position = (get_parent() as Control).size*.5-Vector2(480,280)
	size = Vector2(960,560)
	_stock = [&""]
	var materials := control.materials()
	_colours.clear()
	for kind: StringName in materials:
		_stock.append(kind)
		var colour := Color(0,0,0,0)
		for piece: Interaction.Parts.Part in materials[kind]: colour += piece.color
		_colours[kind] = colour/float(materials[kind].size())
	if control.active:
		for kind: StringName in Rig.COATINGS:
			var coating: Array = Rig.COATINGS[kind]
			if control.active.breath.get(coating[0])>.035:
				_stock.append(kind)
				_colours[kind] = coating[1]
	_record = false
	_gesture.clear()
	_view = 0
	_bend = -1
	lines = system.active.design.duplicate(true) if system.active else []
	_title = system.active.breath.companion.title if system.active else ""
	_history.clear()
	_future.clear()
	_roles = false
	_still = false
	_path.clear()
	_drag = -1
	_notice = ""
	_tools = false
	_gallery = false
	_cards.clear()
	_library = false
	_canvas.visible = true
	_name_field.hide()
	_append = false
	_rotating = false
	_overwrite = -1
	_orbit = Basis.IDENTITY
	slot = mini(SLOTS-1,control.patterns.size())
	for j in SLOTS:
		if not _filled(j):
			slot = j
			break
	if lines.is_empty():
		if system.active and system.active.form!=Flow.Form.FREE:
			var points := PackedVector3Array()
			for i in 65: points.append(system.active._figure(TAU*i/64.)*.82)
			_stroke(points,Flow.Motion.STILL)
		else: _preset(0)
	Rig.prepare(lines)
	selected = 0
	show()
	queue_redraw()
	_canvas.queue_redraw()


func _keep() -> void:
	_future.clear()
	if _history.size()>=18: _history.pop_front()
	_history.append([lines.duplicate(true),selected,_title])


func _rewind(back: bool) -> void:
	var source := _history if back else _future
	var dest := _future if back else _history
	if source.is_empty(): return
	dest.append([lines,selected,_title])
	var entry: Array = source.pop_back()
	lines = entry[0]
	selected = entry[1]
	_title = entry[2]
	_roles = false
	_notice = ""
	_canvas.queue_redraw()


func _stroke(points: PackedVector3Array,motion: int) -> void:
	var shape := Rig.resample(points,48)
	if shape.is_empty(): return
	lines.append([shape,motion,&""])
	Rig.prepare(lines)
	selected = lines.size()-1


func _preset(index: int) -> void:
	lines = []
	var body := PackedVector3Array()
	for i in 65:
		var a := TAU*i/64.
		match index:
			0: body.append(Vector3(-.23+.87*cos(a),.42*sin(a)*(.91-.31*cos(a)),.0))
			1: body.append(Vector3(.22*cos(a),.56*sin(a),.0))
			2: body.append(Vector3(.62*cos(a),.54*sin(a)-.11,0))
	_stroke(body,Flow.Motion.STILL)
	if index==0:
		_stroke([Vector3(.54,0,0),Vector3(1.16,.46,0),Vector3(1.,0,0),Vector3(1.16,-.46,0),Vector3(.54,0,0)],Flow.Motion.SWAY)
		_stroke([Vector3(-.33,.02,0),Vector3(.02,-.21,.17),Vector3(-.02,.06,0)],Flow.Motion.BEAT)
		_stroke([Vector3(-.81,.09,0),Vector3(-.73,.09,0)],Flow.Motion.STILL)
	elif index==1:
		for side: float in [-1.,1.]:
			var wing := PackedVector3Array()
			for i in 65:
				var a := PI+TAU*i/64.
				var reach := .59+.46*cos(a)+.14*sin(2.*a)-.22*pow(maxf(.0,cos(a)),8.)
				wing.append(Vector3(side*reach,.7*sin(a)*(.74+.42*cos(a)),0.))
			_stroke(wing,Flow.Motion.BEAT)
	else:
		for side: float in [-1.,1.]:
			_stroke([Vector3(.49*side,.21,0),Vector3(.54*side,.73,0),Vector3(.14*side,.41,0)],Flow.Motion.STILL)
			_stroke([Vector3(.33*side,.02,0),Vector3(.21*side,.02,0)],Flow.Motion.STILL)
		_stroke([Vector3(.49,-.42,0),Vector3(.91,-.54,0),Vector3(1.12,-.28,0),Vector3(1.09,.14,0),Vector3(.92,.16,0)],Flow.Motion.SWAY)
	for i in lines.size():
		lines[i][Rig.RADIUS] = .095 if i==0 else .054
		if i>0: lines[i][Rig.PARENT] = 0
		var points: PackedVector3Array = lines[i][0]
		for k in points.size():
			var u := k/47.
			if i==0: points[k].z = .17*sin(u*TAU*2.)
			elif index==2 and i in [2,4]: points[k].z = .23
			elif index==1: points[k].z = .23*sin(PI*u)
	lines[0][Rig.ROLE] = Rig.Role.BODY
	if index==0:
		lines[1][Rig.ROLE] = Rig.Role.TAIL
		lines[2][Rig.ROLE] = Rig.Role.FIN
		lines[3][Rig.ACTION] = "blink"
		for i in 3:
			var x := -.45+i*.21
			_stroke([Vector3(x,.19,.1),Vector3(x+.085,.04,.16),Vector3(x,-.14,.1)],Flow.Motion.STILL)
			lines[-1][Rig.PARENT] = 0
			lines[-1][Rig.RADIUS] = .022
			lines[-1][Rig.TINT] = Color("ffd591")
		lines[0][Rig.TINT] = Color("71dfdc")
		lines[1][Rig.TINT] = Color("ff9870")
	elif index==1:
		for j in [1,2]: lines[j][Rig.ROLE] = Rig.Role.WING
		for side: int in [-1,1]:
			_stroke([Vector3(0,.45,0),Vector3(side*.13,.67,.04),Vector3(side*.28,.71,.08)],Flow.Motion.STILL)
			lines[-1][Rig.PARENT] = 0
			lines[-1][Rig.RADIUS] = .025
			var wing := 1 if side<0 else 2
			lines[wing][Rig.TINT] = Color("89caff")
			for y: float in [-.21,.21]:
				_stroke([Vector3(side*.14,.0,0),Vector3(side*.44,y,.12),Vector3(side*.77,y*1.45,.19)],Flow.Motion.STILL)
				lines[-1][Rig.PARENT] = wing
				lines[-1][Rig.RADIUS] = .026
				lines[-1][Rig.TINT] = Color("ffca77")
	else:
		lines[-1][Rig.ROLE] = Rig.Role.TAIL
		lines[0][Rig.TINT] = Color("ffb77b")
		for j in [2,4]:
			lines[j][Rig.ACTION] = "blink"
			lines[j][Rig.TINT] = Color("405176")
		for side: int in [-1,1]:
			_stroke([Vector3(side*.22,-.56,0),Vector3(side*.23,-.73,.1),Vector3(side*.38,-.73,.1)],Flow.Motion.STILL)
			lines[-1][Rig.PARENT] = 0
			lines[-1][Rig.ROLE] = Rig.Role.FOOT
			lines[-1][Rig.ACTION] = "step" if side<0 else "stride"
			lines[-1][Rig.TINT] = Color("fff1cb")
		_stroke([Vector3(-.075,-.12,.24),Vector3(0,-.18,.24),Vector3(.075,-.12,.24)],Flow.Motion.STILL)
		lines[-1][Rig.PARENT] = 0
		lines[-1][Rig.TINT] = Color("ff887a")
	selected = 0


func _basis() -> Basis:
	if _view<0: return _orbit
	match _view:
		1: return Basis(Vector3.UP,PI*.5)
		2: return Basis(Vector3.RIGHT,-PI*.5)
		3: return Basis(Vector3.UP,.64)*Basis(Vector3.RIGHT,-.37)
	return Basis.IDENTITY


func _point(p: Vector2) -> Vector3:
	return _basis()*Vector3((p.x-CENTER.x)/SCALE,(CENTER.y-p.y)/SCALE,0.)


func _bounded(p: Vector2) -> Vector3:
	return _point(p).clamp(Vector3(-1.58,-.91,-.91),Vector3(1.58,.91,.91))


func _project(p: Vector3) -> Vector2:
	var q := _basis().transposed()*p
	return CENTER+Vector2(q.x,-q.y)*SCALE


func _pull(delta: Vector3) -> void:
	var points: PackedVector3Array = lines[selected][0]
	for k in points.size():
		var weight := 1.-smoothstep(.0,10.,absf(k-_bend))
		points[k] = (points[k]+delta*weight).clamp(Vector3(-1.58,-.91,-.91),Vector3(1.58,.91,.91))


func _transform(factor: float,delta: Vector3) -> void:
	var points: PackedVector3Array = lines[selected][0]
	var center := Vector3.ZERO
	for point in points: center += point
	center /= points.size()
	for j in points.size():
		var q := center+(points[j]-center)*factor+delta
		if absf(q.x)>1.58 or absf(q.y)>.91 or absf(q.z)>.91: return
	for j in points.size(): points[j] = center+(points[j]-center)*factor+delta


func typing(event: InputEvent) -> bool:
	if not _library: return false
	if event is InputEventMouseButton and event.pressed:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse()*event.position
		if _name_field.get_rect().has_point(p):
			_name_field.grab_focus()
			return true
		_name_field.release_focus()
	if not _name_field.has_focus(): return false
	if event.is_action_pressed(&"ui_cancel"):
		_name_field.release_focus()
		return true
	return true


func _filled(j: int) -> bool:
	return j<control.patterns.size() and not control.patterns[j].is_empty()


func _shelf(show_shelf: bool) -> void:
	_library = show_shelf
	_canvas.visible = not _library
	_name_field.visible = _library
	_name_field.placeholder_text = tr("SH_NAME")
	_name_field.add_theme_font_override("font",font)
	_name_field.text = control.pattern_names.get(slot,"")
	_overwrite = -1
	_notice = ""
	queue_redraw()


func _save_pattern() -> void:
	if lines.is_empty():
		_notice = "SH_EMPTY"
		return
	if _filled(slot) and _overwrite!=slot:
		if not _library: _shelf(true)
		_overwrite = slot
		_notice = "SH_REPLACE"
		return
	while control.patterns.size()<=slot: control.patterns.append([])
	control.patterns[slot] = lines.duplicate(true)
	if _library:
		control.pattern_names[slot] = _name_field.text.strip_edges()
		_shelf(false)
	_title = control.pattern_names.get(slot,"")
	_notice = "SH_SAVED"


func _tool(key: String) -> void:
	if selected<0: return
	if key in ["SH_COPY","SH_PAIR"]:
		if lines.size()+Rig.branch(lines,selected).size()>LIMIT:
			_notice = "SH_LIMIT"
			return
		_keep()
		selected = Rig.copy_branch(lines,selected,key=="SH_PAIR",LIMIT)
		return
	_keep()
	var turn := Basis.IDENTITY
	match key:
		"SH_TURN_L","SH_TURN_R": turn = Basis(Vector3.BACK,PI/18.*(1. if key=="SH_TURN_L" else -1.))
		"SH_STRETCH": turn = Basis.from_scale(Vector3(1.12,1.,1.))
		"SH_SQUASH": turn = Basis.from_scale(Vector3(1./1.12,1.,1.))
	if not Rig.reshape(lines,selected,_basis()*turn*_basis().transposed()):
		_history.pop_back()
		_notice = "SH_BOUND"


func _browse(value: bool) -> void:
	_gallery = value
	_canvas.visible = not value
	_cards.clear()
	_hover = ""
	if value:
		var catalogue := Flow.Catalogue.new()
		var group: Array = Flow.Catalogue.GROUPS.values()[_category]
		for key: String in group:
			_cards.append([key,catalogue.make(key),Rig.new()])
	queue_redraw()


func _browse_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_browse(false)
		return
	if not event is InputEventMouse: return
	var p: Vector2 = get_global_transform_with_canvas().affine_inverse()*event.position
	_hover = ""
	for code in _buttons:
		if not _buttons[code].has_point(p): continue
		if code.begins_with("card"): _hover = code.substr(4)
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			if code=="SH_BACK": _browse(false)
			elif code.begins_with("group"):
				_category = int(code.substr(5))
				_browse(true)
			elif not _hover.is_empty():
				_keep()
				lines = Flow.Catalogue.new().make(_hover)
				_title = ""
				_clock = .0
				selected = 0
				_tools = false
				_roles = false
				_view = 0
				_notice = "PLAY_"+Flow.Catalogue.STYLES[_hover]
				_browse(false)
		return


func handle(event: InputEvent) -> void:
	if _gallery:
		_browse_input(event)
		return
	if event.is_action_pressed(&"ui_cancel"):
		if _roles and not _library:
			_roles = false
			_notice = ""
			queue_redraw()
			return
		if _library:
			_shelf(false)
			return
		closed.emit()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		_click("SH_SAVE" if _library else "SH_APPLY")
		return
	if event is InputEventKey and event.pressed and not event.echo and not _library:
		if _drag>=0 or not _gesture.is_empty() or not _path.is_empty(): return
		if event.keycode==KEY_SPACE: _click("SH_PAUSE")
		elif event.keycode==KEY_Z and (event.ctrl_pressed or event.meta_pressed):
			_click("SH_REDO" if event.shift_pressed else "SH_UNDO")
		elif event.keycode in [KEY_DELETE,KEY_BACKSPACE] and selected>=0: _click("SH_REMOVE")
		return
	if not event is InputEventMouse: return
	var p := get_global_transform_with_canvas().affine_inverse()*(event as InputEventMouse).position
	if _library:
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			for key in _buttons:
				if _buttons[key].has_point(p):
					_click(key)
					return
		return
	if event is InputEventMouseMotion:
		if _rotating:
			var delta := (p-_from)*.009
			_orbit = (_orbit*Basis(Vector3.UP,-delta.x)*Basis(Vector3.RIGHT,-delta.y)).orthonormalized()
			_from = p
		elif not _gesture.is_empty():
			if _gesture.size()<240: _gesture.append((_point(p)-_point(_from)).limit_length(.88))
		elif not _path.is_empty():
			var next := _bounded(p)
			if PAD.grow(-10.).has_point(p) and _path.size()<320 and next.distance_to(_path[-1])>.022: _path.append(next)
		elif _drag>=0:
			if not _drag_started:
				_keep()
				_drag_started = true
			var delta := _rig.frames[selected].basis.inverse()*(_point(p)-_point(_from))
			if _bend>=0: _pull(delta)
			else: _transform(1.,delta)
			_from = p
	elif event is InputEventMouseButton:
		if event.pressed and (_drag>=0 or not _gesture.is_empty() or not _path.is_empty()): return
		if not event.pressed:
			if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE]: _rotating = false
			if event.button_index==MOUSE_BUTTON_LEFT:
				if not _gesture.is_empty():
					var path := Rig.resample(_gesture,32)
					if not path.is_empty():
						_keep()
						lines[selected][1] = Flow.Motion.STILL
						var previous: PackedVector3Array = lines[selected][Rig.GESTURE]
						if _append and not previous.is_empty():
							var last := previous[-1]
							for k in path.size(): path[k] = (last+path[k]).limit_length(.88)
							previous.append_array(path)
						else: lines[selected][Rig.GESTURE] = path
						_append = false
						_record = false
						_notice = "SH_REPLAY"
					_gesture.clear()
				if _path.size()>1:
					_keep()
					_stroke(_path,Flow.Motion.STILL)
				_path.clear()
				_drag = -1
				_canvas.queue_redraw()
			return
		_notice = ""
		if PAD.has_point(p) and (event.button_index==MOUSE_BUTTON_MIDDLE or (event.button_index==MOUSE_BUTTON_LEFT and event.shift_pressed)):
			_rotating = true
			_orbit = _basis()
			_view = -1
			_from = p
			return
		if event.button_index==MOUSE_BUTTON_LEFT:
			for key in _buttons:
				if _buttons[key].has_point(p):
					if key.begins_with("slot") and event.shift_pressed:
						slot = int(key.right(1))
						return
					_click(key)
					return
			if not PAD.grow(-10.).has_point(p): return
			if _record and selected>=0:
				_from = p
				_gesture = PackedVector3Array([Vector3.ZERO])
				return
			var best := 15.
			_bend = -1
			for j in lines.size():
				var stroke := _screen(lines[j],j)
				for k in stroke.size():
					var q := stroke[k]
					if q.distance_to(p)<best:
						best = q.distance_to(p)
						_drag = j
						_bend = k if event.ctrl_pressed or event.meta_pressed else -1
			if _drag>=0:
				selected = _drag
				_canvas.queue_redraw()
				_drag_started = false
				_from = p
			elif lines.size()<LIMIT: _path.append(_bounded(p))
			else: _notice = "SH_LIMIT"
		elif event.button_index==MOUSE_BUTTON_RIGHT: _click("SH_UNDO")
		elif selected>=0 and PAD.has_point(p) and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_keep()
			if event.shift_pressed:
				_thicken(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
			else: _transform(1.09 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.09,Vector3.ZERO)


func _thicken(direction: int) -> void:
	var part: Array = lines[selected]
	part[Rig.RADIUS] = clampf(part[Rig.RADIUS]+.018*direction,Rig.THIN,Rig.THICK)


func _click(key: String) -> void:
	queue_redraw()
	_canvas.queue_redraw()
	if key not in ["SH_RECORD","SH_APPEND"]:
		_record = false
		_append = false
	if key=="SH_GALLERY":
		_browse(true)
	elif key=="SH_LIBRARY":
		_shelf(not _library)
	elif key=="SH_TOOLS":
		_tools = not _tools
		_roles = false
	elif key=="SH_PAUSE":
		_still = not _still
	elif key=="SH_REDO":
		_rewind(false)
	elif key in TOOLS:
		_tool(key)
	elif key=="SH_ROLE" and selected>=0:
		_roles = not _roles
		_tools = false
		_notice = "SH_ROLE_HELP" if _roles else ""
	elif key.begins_with("role_") and selected>=0:
		_keep()
		var role := int(key.substr(5))
		Rig.assign(lines,selected,role)
		_roles = false
		_notice = Rig.ROLES[role]+"_TIP"
	elif key=="SH_APPEND" and selected>=0:
		if lines[selected][Rig.GESTURE].size()>=128:
			_notice = "SH_FULL_PATH"
			return
		_append = true
		_record = true
	elif key in ["SH_STAR","SH_LOAD"] and not _filled(slot):
		_notice = "SH_BLANK_SLOT"
	elif key=="SH_STAR" and _filled(slot):
		if control.favourites.has(slot): control.favourites.erase(slot)
		else: control.favourites[slot] = true
	elif key.begins_with("cell"):
		slot = int(key.right(1))
		_shelf(true)
	elif key=="SH_LOAD":
		_shelf(false)
		_click("slot"+str(slot))
	elif key=="SH_VIEW":
		_view = (_view+1)%VIEWS.size()
	elif key=="SH_RECORD" and selected>=0:
		_append = false
		_record = not _record
	elif key=="CLOSE":
		closed.emit()
	elif key in ["SH_FISH","SH_WINGS","SH_CAT","SH_CLEAR"]:
		_keep()
		_roles = false
		_title = ""
		if key=="SH_CLEAR":
			lines = []
			selected = -1
		else: _preset(["SH_FISH","SH_WINGS","SH_CAT"].find(key))
	elif key=="SH_UNDO":
		_rewind(true)
	elif key=="SH_SAVE":
		_save_pattern()
	elif key.begins_with("slot"):
		slot = int(key.right(1))
		if slot<control.patterns.size() and not control.patterns[slot].is_empty():
			_keep()
			lines = control.patterns[slot].duplicate(true)
			_title = control.pattern_names.get(slot,"")
			Rig.prepare(lines)
			selected = 0
	elif FINISH.has(key):
		if lines.is_empty():
			_notice = "SH_EMPTY"
			return
		control.draft = lines.duplicate(true)
		control.draft_title = _title
		control.queue_action(FINISH[key])
		closed.emit()
	elif key=="SH_NEXT" and selected>=0:
		selected = (selected+1)%lines.size()
	elif selected>=0:
		_keep()
		match key:
			"SH_REMOVE":
				_roles = false
				lines.remove_at(selected)
				for part: Array in lines:
					if part[Rig.PARENT]==selected: part[Rig.PARENT] = -1
					elif part[Rig.PARENT]>selected: part[Rig.PARENT] -= 1
				selected = mini(selected,lines.size()-1)
			"SH_MOVE":
				lines[selected][Rig.ACTION] = ""
				lines[selected][Rig.GESTURE] = PackedVector3Array()
				lines[selected][1] = (int(lines[selected][1])+1)%MOVES.size()
			"SH_LINK":
				var parent: int = lines[selected][Rig.PARENT]+1
				lines[selected][Rig.PARENT] = parent if parent<selected else -1
			"SH_LESS": _thicken(-1)
			"SH_MORE": _thicken(1)
			"SH_MAT":
				if _stock.size()==1: _notice = "SH_COLLECT"
				lines[selected][2] = _stock[(_stock.find(lines[selected][2])+1)%_stock.size()]
				lines[selected][Rig.TINT] = _colours.get(lines[selected][2],Color.TRANSPARENT)
				if Rig.COATINGS.has(lines[selected][2]): _notice = "SH_"+String(lines[selected][2])
			"SH_FLIP":
				var points: PackedVector3Array = lines[selected][0]
				for j in points.size(): points[j].x *= -1.


func _process(delta: float) -> void:
	if visible:
		if _library: return
		if _gallery:
			_clock += delta
			_refresh -= delta
			if _refresh<=0.:
				_refresh = .066
				queue_redraw()
			return
		var moving := _drag>=0 or _rotating or not _path.is_empty() or not _gesture.is_empty()
		if not _still and _drag<0 and not _rotating: _clock += delta
		_refresh -= delta
		if not moving and _refresh>0.: return
		_refresh = .033
		queue_redraw()
		if moving or not _still: _canvas.queue_redraw()


func _screen(line: Array,index := -1) -> PackedVector2Array:
	var result := PackedVector2Array()
	_rig.solve(lines,_clock)
	var frame := _rig.frames[index if index>=0 else lines.find(line)]
	for point: Vector3 in line[0]:
		result.append(_project(frame*point))
	return result


func _box(rect: Rect2,color: Color,radius := 12) -> void:
	var skin := StyleBoxFlat.new()
	skin.bg_color = color
	skin.set_corner_radius_all(radius)
	draw_style_box(skin,rect)


func _text(at: Vector2,label: String,width: float,px: int,tint: Color) -> void:
	while px>11 and font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width: px -= 1
	draw_string(font,at+Vector2(0,px*.35),label,HORIZONTAL_ALIGNMENT_CENTER,width,px,tint)


func _button(key: String,x: int,y: int,w: int,label := "",active := false) -> void:
	var rect := Rect2(x,y,w,40)
	_buttons[key] = rect
	var hover := rect.has_point(get_local_mouse_position())
	_box(rect,SUN if active else MINT if hover else Color("265052"))
	_text(Vector2(x+5,y+20),label if label!="" else tr(key),w-10,16,INK if active or hover else PAPER)


func _draw() -> void:
	_buttons.clear()
	draw_rect(Rect2(-position,(get_parent() as Control).size),Color("051e25a6"))
	_box(Rect2(Vector2.ZERO,size),INK,26)
	if _gallery:
		_draw_gallery()
		return
	if _library:
		_text(Vector2(26,41),tr("SH_TITLE"),163,23,PAPER)
		_draw_library()
		return
	_button("SH_GALLERY",26,22,148,"",true)
	_button("SH_TOOLS",199,22,137,"",_tools)
	_button("SH_LIBRARY",345,22,125)
	if selected>=0:
		_button("SH_ROLE",479,22,136,tr("SH_ASSIGN")%tr(Rig.ROLES[lines[selected][Rig.ROLE]]),_roles)
		_button("SH_APPEND",624,22,133,"",_append)
	_button("CLOSE",787,22,146)
	_box(PAD,Color("09272e"))
	for x in range(222,750,32):
		for y in range(106,404,32): draw_circle(Vector2(x,y),1.1,Color("375457"))
	if _roles:
		for i in Rig.ROLES.size():
			var label := tr(Rig.ROLES[i])+" · "+tr(Rig.TALENTS[i])
			_button("role_"+str(i),26,83+i*48,148,label,i==lines[selected][Rig.ROLE])
	else:
		_button("SH_VIEW",26,83,148,tr(VIEWS[_view] if _view>=0 else "SH_ORBIT"),true)
	if _tools:
		for j in TOOLS.size(): _button(TOOLS[j],26,130+j*48,148)
	elif not _roles:
		for j in 4: _button(["SH_FISH","SH_WINGS","SH_CAT","SH_CLEAR"][j],26,130+j*48,148)
		_button("SH_UNDO",26,322,71)
		_button("SH_REDO",103,322,71)
		_button("SH_RECORD",26,372,148,"",_record)
	_text(Vector2(780,102),tr("SH_PART")%[selected+1,lines.size()],153,15,FOG)
	_button("SH_NEXT",780,130,153)
	if selected>=0:
		_button("SH_MOVE",780,178,153,tr(MOVES[lines[selected][1]]) if lines[selected][Rig.GESTURE].is_empty() and lines[selected][Rig.ACTION]=="" else tr("SH_CUSTOM"))
		var material: StringName = lines[selected][2]
		if not _stock.has(material) and not Rig.COATINGS.has(material): material = &""
		_button("SH_MAT",780,226,153,tr("SH_MIX") if material==&"" else tr("MAT_"+String(material)))
		var parent: int = lines[selected][Rig.PARENT]
		_button("SH_LINK",780,274,153,tr("SH_ROOT") if selected==0 else (tr("SH_FREE") if parent<0 else tr("SH_PARENT")%(parent+1)))
		_button("SH_LESS",780,322,72,tr("SH_THIN"))
		_button("SH_MORE",861,322,72,tr("SH_THICK"))
		_button("SH_FLIP",780,372,72)
		_button("SH_REMOVE",861,372,72)
	_button("SH_PAUSE",26,428,148,tr("SH_PLAY" if _still else "SH_PAUSE"),_still)
	var message := tr("SH_DRAW_MOVE" if _record else (_notice if _notice!="" else ("SH_ORBIT_TIP" if _tools else "SH_HELP")))
	_text(Vector2(192,448),message,564,16,SUN if _notice!="" else FOG)
	var lead := Rig.lead(lines)
	if lead>=0:
		_text(Vector2(767,448),tr("SH_LEAD")%[lead+1,tr(Flow.Catalogue.talent(lines,lead))],178,16,SUN)
	for j in 3:
		var index := j+(3 if slot>=3 else 0)
		_button("slot"+str(index),26+j*52,485,44,str(index+1)+(" •" if _filled(index) else ""),slot==index)
	_button("SH_SAVE",190,485,132)
	_button("SH_APPLY",335,485,134)
	_button("SH_EXHIBIT",479,485,132)
	_button("SH_SEND",621,485,135)
	_button("SH_FLY",766,485,167,"",true)


func _draw_gallery() -> void:
	_text(Vector2(24,41),tr("SH_GALLERY"),160,22,PAPER)
	_text(Vector2(198,41),tr("SH_PICK_PRESET"),535,16,FOG)
	_button("SH_BACK",766,21,166)
	var groups := Flow.Catalogue.GROUPS.keys()
	for i in groups.size():
		_button("group"+str(i),26,87+i*52,150,tr("GROUP_"+groups[i]),i==_category)
	for i in _cards.size():
		var card: Array = _cards[i]
		var name_key: String = card[0]
		var parts: Array = card[1]
		var pose: Rig = card[2]
		var rect := Rect2(198+(i%3)*248,84+(i/3)*207,237,195)
		_buttons["card"+name_key] = rect
		var active := _hover==name_key
		_box(rect,Color("285758") if active else Color("09272e"),18)
		var center := rect.get_center()-Vector2(0,20)
		pose.solve(parts,_clock)
		for j in parts.size():
			var points := PackedVector2Array()
			var path: PackedVector3Array = parts[j][0]
			for k in range(0,path.size(),2):
				var point := pose.frames[j]*path[k]
				points.append(center+Vector2(point.x,-point.y)*76.)
			var tip := pose.frames[j]*path[-1]
			points.append(center+Vector2(tip.x,-tip.y)*76.)
			var tint: Color = parts[j][Rig.TINT]
			var width: float = parts[j][Rig.RADIUS]*125.
			draw_polyline(points,tint,width,true)
			draw_circle(points[0],width*.5,tint)
			draw_circle(points[-1],width*.5,tint)
		var title := tr("MOTIF_"+name_key)
		var move := tr(Flow.Catalogue.talent(parts,Rig.lead(parts)))
		_text(rect.position+Vector2(4,166),title+" · "+move,229,17,SUN if active else PAPER)
	_text(Vector2(30,521),tr("SH_GALLERY_TIP" if _hover.is_empty() else "PLAY_"+Flow.Catalogue.STYLES[_hover]),900,16,SUN)


func _draw_library() -> void:
	_button("SH_LIBRARY",735,22,185,tr("SH_BACK"))
	_text(Vector2(230,41),tr("SH_LIBRARY"),500,22,MINT)
	for j in SLOTS:
		var x := 44+(j%3)*296
		var y := 84+(j/3)*115
		_box(Rect2(x,y,278,104),Color("265052") if j==slot else Color("09272e"))
		var title: String = control.pattern_names.get(j,"")
		if title.is_empty(): title = tr("SH_SLOT")%(j+1)
		if _filled(j):
			for part: Array in control.patterns[j]:
				var points := PackedVector2Array()
				for p: Vector3 in part[0]: points.append(Vector2(x+139,y+36)+Vector2(p.x,-p.y)*33.)
				draw_polyline(points,MINT,2.,true)
			if control.favourites.has(j): _text(Vector2(x+8,y+20),"★",30,18,SUN)
		_button("cell"+str(j),x+4,y+61,270,title,j==slot)
	_button("SH_STAR",591,334,145,"",control.favourites.has(slot))
	_button("SH_LOAD",246,412,210)
	_button("SH_SAVE",484,412,230)
	_text(Vector2(40,496),tr(_notice if _notice!="" else "SH_SHELF_TIP"),880,16,SUN)


func _preview() -> void:
	_rig.solve(lines,_clock,true)
	for j in lines.size():
		var points := _screen(lines[j],j)
		var view := Transform3D(_basis().transposed(),Vector3.ZERO)*_rig.frames[j]
		var tint := SUN if j==selected else MINT
		var colour: Color = lines[j][Rig.TINT]
		if colour.a>.0: tint = colour.lerp(tint,.24 if j==selected else .08)
		var width: float = lines[j][Rig.RADIUS]*SCALE*2.
		for k in range(1,points.size()):
			var depth: float = (view*lines[j][0][k]).z
			var tone := tint.darkened(clampf(.35-depth*.31,.0,.76))
			_canvas.draw_line(points[k-1],points[k],tone,width,true)
			_canvas.draw_circle(points[k],width*.5,tone)
		_canvas.draw_polyline(points,tint,2.,true)
		if j==selected:
			for k in range(0,points.size(),4): _canvas.draw_circle(points[k],2.75,PAPER,true,-1.,true)
			if lines[j][Rig.PARENT]>=0:
				_canvas.draw_circle(points[0],6.,INK)
				_canvas.draw_arc(points[0],5.,0.,TAU,16,SUN,2.,true)
	for j in range(1,_path.size()):
		_canvas.draw_line(_project(_path[j-1]),_project(_path[j]),SUN,2.,true)
	for j in range(1,_gesture.size()):
		_canvas.draw_line(_from+_project(_gesture[j-1])-CENTER,_from+_project(_gesture[j])-CENTER,SUN,3.,true)
