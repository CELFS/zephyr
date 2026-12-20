extends Control

const Interaction := preload("res://systems/interaction/interaction_system.gd")
const Wind := preload("res://player/wind_input.gd")
const Flow := preload("res://systems/wind/holding_current.gd")
signal edit
const INK := Color("102d30ed")
const FOAM := Color("fff7df")
const JADE := Color("8de7c8")
const AMBER := Color("ffda88")
const TOOLS := ["BLOW","GATHER","LIFT","FORM","DRAW","PARK","SCATTER","RELEASE"]
const FORMS := ["LOOSE","WREATH","FISH","SPIRAL","WHALE","FLOWER","SWALLOW","SPIN"]
const SELF := ["AWAKEN","DIVIDE","REUNITE","INHABIT","CROSS","WANDER","COUNTER","MORE"]
const EXTRA := ["RAY","DRAGONFLY","FEATHER","LANTERN","HELIX","WAVE","MAPLE","MIRROR"]
const SIGNS := [
	[[-15,5,-10,-3,0,-7,9,-5,14,2,9,8,1,9,-4,4,0,0,5,2]],
	[[-14,0,-6,0,7,-10,14,-10],[-6,0,7,10,14,10],[9,-14,14,-10,9,-6],[9,6,14,10,9,14]],
	[[-14,-11,-6,-8,2,0,14,0],[-14,11,-6,8,2,0],[9,-5,14,0,9,5]],
	[[-16,0,-7,-8,6,-8,16,0,6,8,-7,8,-16,0],[0,-4,4,0,0,4,-4,0,0,-4]],
	[[-14,-6,13,-6,8,-11],[14,6,-13,6,-8,11]],
	[[-14,9,-8,12,4,7,2,-2,-4,-4,-6,1,-1,6,9,4,14,-9],[7,-8,14,-9,15,-2]],
	[[-14,0,-9,-9,1,-13,10,-9,14,0,9,9,0,12,-8,9],[-15,-8,-14,0,-6,-2]],
	[[0,-13,13,0,0,13,-13,0,0,-13],[-6,0,6,0],[0,-6,0,6]]
]
const SYMBOLS := [
	[[-14,-6,5,-6,10,-10,8,-14,4,-14],[-16,0,13,0],[-9,6,5,6,9,10,6,14,2,14]],
	[[-13,-12,-4,-3,-10,-3],[-4,-3,-4,-9],[13,-12,4,-3,10,-3],[4,-3,4,-9],[0,14,0,3,-5,8],[0,3,5,8]],
	[[-12,6,-8,11,0,13,8,11,12,6],[0,5,0,-14,-7,-7],[0,-14,7,-7]],
	[[-12,0,0,-12,12,0,0,12,-12,0],[-6,0,0,6,6,0]],
	[[-14,11,-10,2,5,-13,12,-6,-3,9,-14,11],[-9,1,-3,8],[2,12,14,12]],
	[[0,14,0,-13,13,-10,11,0,0,-2],[-8,14,8,14]],
	[[-11,-11,10,-11,0,-2,-11,-11],[-8,2,-10,6],[0,5,0,10],[8,2,10,6]],
	[[0,-13,0,7,-6,1],[0,7,6,1],[-12,12,12,12]]
]
var press: Callable
var impress: Callable
var control: Interaction
var wind: Wind
var face: Font
var opened := false
var forms := false
var second := false
var pointer := Vector2.ZERO
var index := -1
var _sticky := false
var _time := 0.
var _flash := 0.
var _message := ""
var _sample := Flow.new(Vector3.ZERO,.36)
var _seen := false
var _ground := Vector3.ZERO
var _floor_hit := false
var _hover := false
var _power := Vector2.ZERO
var _motion := 0.
var _scan := 0.


func setup(system: Interaction, input: Wind, font: Font) -> void:
	control = system
	wind = input
	face = font
	mouse_filter = MOUSE_FILTER_IGNORE
	wind.wind_sent.connect(func() -> void: _flash = .35)
	control.nothing_in_reach.connect(func() -> void: notice("ROSE_EMPTY"))


func notice(key: String) -> void:
	_message = key
	_motion = 1.65


func close() -> void:
	opened = false
	get_tree().paused = false
	wind.suspend_stroke()
	control._trace_time = 0.
	queue_redraw()


func handle(event: InputEvent) -> bool:
	var other := event.is_action(&"wind_self")
	var tab: bool = (event is InputEventKey and event.keycode==KEY_TAB) or other
	if not opened:
		if not tab or not event.is_pressed() or event.is_echo():
			return false
		opened = true
		second = other
		_seen = true
		forms = false
		_sticky = false
		pointer = Vector2.ZERO
		index = -1
		wind.suspend_stroke()
		get_tree().paused = true
		return true
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"look"):
		close()
	elif tab and not event.is_pressed() and not _sticky:
		if index<0:
			_sticky = true
		else:
			_apply()
	elif tab and event.is_pressed() and not event.is_echo() and _sticky:
		close()
	elif event is InputEventPanGesture and control.active:
		control.active.magnification = clampf(control.active.magnification-event.delta.y*.023,.45,1.8)
	elif event is InputEventMouseMotion:
		pointer = (pointer+event.relative/get_global_transform().get_scale()).limit_length(224.)
		index = -1 if pointer.length()<32. else posmod(roundi((pointer.angle()+PI*.5)*8./TAU),8)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode>=KEY_1 and event.keycode<=KEY_8:
			index = event.keycode-KEY_1
			_apply()
		elif event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_UP]:
			index = posmod(maxi(0,index)+(1 if event.keycode in [KEY_RIGHT,KEY_DOWN] else -1),8)
			pointer = _axis(index)*145.
		elif event.keycode==KEY_ENTER:
			_apply()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:
			_apply()
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and control.active:
			control.active.magnification = clampf(control.active.magnification+(.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -.1),.45,1.8)
	return true


func _available(i: int) -> bool:
	if second:
		return control.active!=null or (not forms and i==0)
	if forms:
		return control.active!=null
	match i:
		0: return true
		1: return control.active!=null or control.focus!=null
		2: return (control.active!=null and (not control.carrying or press.call())) or (not control.active and (control.focus!=null or _hover))
		5: return control.active!=null or _hover
		_: return control.active!=null


func _apply() -> void:
	if index<0:
		close()
		if not second and not forms: edit.emit()
		return
	if not _available(index):
		notice("SELF_FIRST" if second else ("ROSE_EMPTY" if index in [1,2,5] else "ROSE_NEED"))
		close()
		return
	if forms:
		control.drawing_tool = false
		if index==7 and second:
			control.queue_action(&"mirror")
		elif index==7:
			control.active.drift = not control.active.drift
		else:
			if second:
				control.queue_action(&"awaken_form")
			var chosen := index+(Flow.Form.RAY if second else 0)
			control.active.choose(chosen,control.camera.global_basis)
			control.form_changed.emit(chosen)
	elif second and index!=7:
		control.queue_action(StringName(SELF[index].to_lower()))
	elif index==3 or second:
		forms = true
		index = -1
		pointer = Vector2.ZERO
		_sticky = true
		return
	else:
		match index:
			0: wind.blow()
			1:
				control.queue_action(&"gather")
				control.queue_action(&"wrap")
			2:
				if control.carrying and press.call():
					impress.call()
					notice("ROSE_PRINTED")
				else:
					control.queue_action(&"context" if not control.active and _hover else &"wrap")
			4:
				if not control.carrying:
					control.queue_action(&"wrap")
				if not control.drawing_tool:
					control.active.add_layer()
				control.drawing_tool = not control.drawing_tool
				control.sowing = false
			5: control.queue_action(&"anchor")
			6:
				if not control.carrying:
					control.queue_action(&"wrap")
				control.sowing = not control.sowing
				control.drawing_tool = false
			7: control.queue_action(&"drop")
	close()


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	var tuning := Vector2(wind.strength,wind.radius)
	if _power!=Vector2.ZERO and _power!=tuning:
		notice("POWER")
	_power = tuning
	_hover = not control.active and control.recall!=null
	_scan -= delta
	if _scan>0.:
		return
	_scan = .10
	_floor_hit = false
	if control.active:
		var p := control.active.center
		var ray := PhysicsRayQueryParameters3D.create(p,p+Vector3.DOWN*15.,5)
		var hit := control.camera.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			_floor_hit = true
			_ground = hit.position


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if not opened and not get_tree().paused:
		_flash = maxf(0.,_flash-delta)
		_motion = maxf(0.,_motion-delta)
	queue_redraw()


func _axis(i: int) -> Vector2:
	return Vector2.UP.rotated(i*TAU/8.)


func _text(at: Vector2, label: String, px: int, color: Color) -> void:
	var width := face.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string(face,at+Vector2(-width*.5,px*.32),label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)


func _icon(at: Vector2,i: int,color: Color,shape: bool,zoom := 1.) -> void:
	if shape:
		if second and i==7:
			draw_line(at+Vector2.UP*14.*zoom,at+Vector2.DOWN*14.*zoom,color,1.5)
			for side: int in [-1,1]:
				var edge := at+Vector2.RIGHT*side*4.*zoom
				draw_polyline(PackedVector2Array([edge+Vector2.UP*10.*zoom,edge+Vector2.DOWN*10.*zoom,edge+Vector2.RIGHT*side*9.*zoom,edge+Vector2.UP*10.*zoom]),color,1.6,true)
			return
		if (i==0 and not second) or i==7:
			for j in 3:
				var a := j*TAU/3.+_time
				draw_arc(at,zoom*13.,a,a+1.44,12,color,2.,true)
				draw_circle(at+Vector2.from_angle(a)*13.*zoom,2.5,color)
			if i==7:
				draw_circle(at,4.,color)
			return
		_sample.form = (i+(Flow.Form.RAY if second else 0)) as Flow.Form
		_sample._pulse = _time
		var outline := PackedVector2Array()
		for k in 55:
			var p := _sample._figure(TAU*k/54.)
			outline.append(at+Vector2(p.x,-p.y+p.z*.61)*zoom*(11. if i==4 else 14.))
		draw_polyline(outline,color,2.,true)
	else:
		for line: Array in (SIGNS[i] if second and opened else SYMBOLS[i]):
			var points := PackedVector2Array()
			for j in range(0,line.size(),2):
				points.append(at+Vector2(line[j],line[j+1])*zoom)
			draw_polyline(points,color,2.,true)


func _label(i: int) -> String:
	if second:
		if forms:
			return EXTRA[i]
		if control.active:
			if i==0:
				return "SURGE"
			if i==3 and control.embodied:
				return "OUTSIDE" if (control.field.player as FlightPlayer).trailing else "FOLLOW"
			if i==5 and control.active.breath.recording:
				return "SEND"
		return SELF[i]
	if not forms:
		if i==2 and control.carrying and press.call():
			return "PRINT"
		if i==5 and not control.active:
			return "RECALL"
		if i==4 and control.drawing_tool or i==6 and control.sowing:
			return "FINISH"
	return FORMS[i] if forms else TOOLS[i]


func _draw() -> void:
	var center := size*.5
	if (control.field.player as FlightPlayer).listening:
		if _motion>.0:
			_text(Vector2(center.x,size.y-67.),tr(_message),18,FOAM)
		return
	if opened:
		draw_rect(Rect2(Vector2.ZERO,size),Color("061c234f"))
		draw_circle(center,233.,Color("0c2429c9"),true,-1.,true)
		for i in 8:
			var tint := AMBER if index==i else (FOAM if _available(i) else Color("91aba8"))
			var angle := _axis(i).angle()
			draw_arc(center,166.,angle-.375,angle+.375,22,Color("396d66") if index==i else INK,105.,true)
			draw_arc(center,220.,angle-.36,angle+.36,20,tint,3. if index==i else 1.,true)
			var at := center+_axis(i)*165.+Vector2.UP*14.
			if _label(i)=="PRINT":
				draw_rect(Rect2(at-Vector2(16,12),Vector2(32,24)),tint,false,1.7,true)
				_icon(at,5,tint,true,.59)
			else:
				_icon(at,i,tint,forms)
			_text(center+_axis(i)*165.+Vector2.DOWN*20.,tr("ROSE_"+_label(i)),15,tint)
		draw_circle(center,107.,INK)
		var title := "SHAPES" if forms else ("SELF" if second else "TOOLS")
		if index>=0:
			title = _label(index)
			_icon(center-Vector2.DOWN*28.,index,AMBER,forms,1.6)
		_text(center+Vector2.DOWN*10.,tr("ROSE_"+title),20,FOAM)
		var info := tr("ROSE_CHOOSE" if _sticky else "ROSE_MOVE")
		if index<0 and not second and not forms: info = tr("SH_CENTER")
		if index>=0 and not _available(index):
			info = tr("SELF_FIRST" if second else ("ROSE_EMPTY" if index in [1,2,5] else "ROSE_NEED"))
		_text(center+Vector2.DOWN*44.,info,13,JADE)
		if control.active:
			_text(center+Vector2.DOWN*72.,tr("ROSE_SCALE")%roundi(control.active.magnification*100.),13,FOAM)
		if index>=0:
			draw_circle(center+_axis(index)*219.,5.,AMBER)
			if not forms or second:
				var line := tr("TIP_"+_label(index))
				var span := face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
				var base := center+Vector2.DOWN*267.
				draw_line(base-Vector2.RIGHT*(span*.5+14.),base+Vector2.RIGHT*(span*.5+14.),INK,35.)
				_text(base,line,17,FOAM)
		return
	if wind.brush:
		var zoom := get_global_transform().get_scale()
		var nib := wind.nib/zoom
		var points := wind.ribbon
		for k in range(1,points.size()):
			var u := float(k)/points.size()
			draw_line(points[k-1]/zoom,points[k]/zoom,Color(INK,u*.73),6.*u+.8,true)
			draw_line(points[k-1]/zoom,points[k]/zoom,Color(FOAM,u),3.*u+.62,true)
		draw_circle(nib,7.,INK)
		draw_circle(nib,4.,AMBER)
		draw_arc(nib,13.+wind.radius*3.,0.,TAU,44,FOAM,1.5,true)
		if points.size()>2:
			var along := (nib-points[maxi(0,points.size()-6)]/zoom).normalized()
			for side: int in [-1,1]:
				draw_line(nib+along*21.,nib+along.rotated(.43*side)*12.,AMBER,2.6,true)
		return
	var camera := control.camera
	var tone := AMBER if _flash>0. else FOAM
	var field := control.field
	if field.eddy_time>0. and not camera.is_position_behind(field.eddy_center):
		var vortex := camera.unproject_position(field.eddy_center)/get_global_transform().get_scale()
		for arm in 3:
			var start := arm*TAU/3.+_time*signf(field.eddy_spin)*4.
			draw_arc(vortex,21.+arm*4.,start,start+1.5,16,Color(JADE,minf(.85,field.eddy_time)),2.,true)
	if wind.pressure>0.:
		draw_arc(center,10.,-PI*.5,TAU*wind.pressure-PI*.5,32,AMBER,2.,true)
	elif Input.is_action_pressed(&"brake"):
		draw_arc(center,7.,.0,TAU,24,JADE,1.5,true)
	draw_circle(center,3.,Color("102e337e"))
	draw_circle(center,1.7,tone)
	var i := 0
	if control.active:
		i = 4 if control.drawing_tool or control.active.drawing else (6 if control.sowing else 2)
		if _floor_hit and not camera.is_position_behind(_ground):
			var below := camera.unproject_position(_ground)/get_global_transform().get_scale()
			draw_arc(below,11.,0.,TAU,28,AMBER,1.4,true)
			draw_circle(below,2.,AMBER)
	elif _hover and control.recall:
		var marker := camera.unproject_position(control.recall.center)/get_global_transform().get_scale()
		draw_arc(marker,19.,.0,TAU,32,AMBER,1.6,true)
		i = 5
	elif control.focus and not camera.is_position_behind(control.focus.pose.origin):
		var target := camera.unproject_position(control.focus.pose.origin)/get_global_transform().get_scale()
		for k in 4:
			var a := k*PI*.5+_time*.29
			draw_arc(target,16.,a,a+.83,8,Color("133c39aa"),4.,true)
			draw_arc(target,16.,a,a+.83,8,JADE,2.,true)
		i = 1
	if _flash>0. or Input.is_action_pressed(&"toggle_look"):
		for j in 3:
			var r := (14.+j*7.+(.35-_flash)*48.)*wind.radius/2.8
			draw_arc(center,r,-2.15,-.99,24,Color(AMBER,.86-j*.19),2.,true)
	var pos := Vector2(58,57)
	draw_circle(pos,30.,INK)
	draw_arc(pos,28.,-PI*.5,TAU*wind.strength/3.-PI*.5,38,AMBER,2.4,true)
	_icon(pos,i,tone,false)
	var label := tr("ROSE_TAB") if not _seen else tr("ROSE_BLOW")
	if control.active:
		label = tr("ROSE_"+(TOOLS[i] if i!=2 or control.carrying else "GATHER"))+"  ·  "+str(control.held_count())
	elif _hover:
		label = tr("ROSE_RECALL")
	elif control.focus:
		label = tr("MAT_"+control.focus_kind)
	if control.active and control.active.breath.recording:
		label = tr("SELF_RECORD")
	elif control.active and control.active.breath.alive and control.held_count()==0:
		label = tr("ROSE_SELF")
	if (control.field.player as FlightPlayer).riding:
		label = tr("WIND_COAST")
	if control.active and not control.active.talent.is_empty():
		label = tr("ACT_USE")%tr(control.active.talent)
		var remaining := control.active.next_move-control.field.elapsed
		if remaining>0.:
			draw_arc(pos,33.,-PI*.5,-PI*.5+TAU*clampf(1.-remaining/1.1,0.,1.),36,JADE,2.5,true)
	if _motion>0.:
		label = tr(_message)%[wind.strength,wind.radius] if _message=="POWER" else tr(_message)
	if Input.is_action_pressed(&"toggle_look"):
		label = tr("ROSE_SWIPE")
	elif control.carrying and press.call():
		label = tr("ROSE_PRINT")
	var px := 16
	var available := size.x*.5-247.
	while px>11 and face.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>available: px -= 1
	var length := face.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_line(Vector2(85,57),Vector2(101+length,57),INK,34.)
	draw_circle(Vector2(101+length,57),17.,INK)
	_text(Vector2(94+length*.5,57),label,px,FOAM)
	if label!=tr("ROSE_TAB"):
		_text(pos+Vector2.DOWN*43.,tr("ROSE_SHORT"),14,FOAM)
