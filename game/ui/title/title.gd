extends Control

const Guide := preload("../guide/field_guide.gd")
const Memory := preload("../../prototypes/01_riverbank/integrated/valley_memory.gd")
const Art := preload("estuary.gd")
const BRAND := preload("../brand/zephyr.png")
const LETTERING := preload("../brand/lettering.png")
const ARRIVAL := 1.36
const Graphics := preload("graphics.gd")
const GAME := "res://main.tscn"
const PREFS := "user://zephyr.cfg"
const LANG := ["","en","zh_CN"]
const TYPE := ["Baskerville","Georgia","Songti SC","SimSun","serif"]
const FACE := ["Avenir Next","Segoe UI","PingFang SC","Microsoft YaHei","sans-serif"]
enum Page { INTRO, HOME, LOAD, NEW, REPLACE, OPTIONS, RETURN, LOADING, FLIGHT }
var _page := Page.HOME
var _intro_time := .0
var _reply := -1.
var _reveal := -1.
var _art := Art.new()
var _face := SystemFont.new()
var _type := SystemFont.new()
var _clock := 0.
var _arrival := .0
var _slot := 0
var _paths: Array[String] = ["user://riverbank-v1.save","user://riverbank-2.save","user://riverbank-3.save"]
var _latest := -1
var _labels: Array[String] = []
var _valid: Array[bool] = []
var _items: Array[String] = []
var _cursor := 0
var _error := ""
var _scene: Node
var _guide: Guide
var _config := ConfigFile.new()
var _language := 0
var _volume := 100
var _speed := 100
var _base_speed := 0.
var _quality := 1
var _resolution := 2
var _window := 1
var _full := false
var _selected := StyleBoxFlat.new()
var _credits := "© 2026 CELFS   ·   v%s   ·   celfs@qq.com" % ProjectSettings.get_setting("application/config/version")


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_selected.bg_color = Color("102e3a99")
	_selected.set_corner_radius_all(7)
	_face.font_names = PackedStringArray(FACE)
	_type.font_names = PackedStringArray(TYPE)
	_config.load(PREFS)
	_language = clampi(int(_config.get_value("play","language",0)),0,2)
	_volume = clampi(int(_config.get_value("play","volume",100)),0,100)
	_speed = clampi(int(_config.get_value("play","look",100)),30,250)
	var light := OS.get_name()=="Windows"
	_quality = clampi(int(_config.get_value("play","quality",0 if light else 1)),0,Graphics.PROFILES.size()-1)
	_resolution = clampi(int(_config.get_value("play","render",1 if light else 2)),0,Graphics.SCALES.size()-1)
	_window = clampi(int(_config.get_value("play","window",1)),0,Graphics.SIZES.size()-1)
	_full = bool(_config.get_value("play","fullscreen",false))
	_apply(true)
	_show(Page.HOME)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _apply(resize := false) -> void:
	var locale := OS.get_locale() if _language==0 else String(LANG[_language])
	TranslationServer.set_locale("zh_CN" if locale.begins_with("zh") else "en")
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,_volume*.01)))
	AudioServer.set_bus_mute(0,_volume==0)
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if _full else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.get_name()!="headless" and _full!=(DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN):
		DisplayServer.window_set_mode(mode)
	if resize and not _full and DisplayServer.get_name()!="headless":
		_fit_window.call_deferred()
	if _guide:
		_guide.player.degrees_per_pixel = _base_speed*_speed*.01


func _fit_window() -> void:
	var screen := DisplayServer.screen_get_usable_rect(get_window().current_screen)
	var target: Vector2i = Graphics.SIZES[_window]
	if target.x>screen.size.x or target.y>screen.size.y-32:
		target = Vector2i(Vector2(target)*minf(float(screen.size.x)/target.x,float(screen.size.y-32)/target.y))
	get_window().size = target
	get_window().position = screen.position+(screen.size-target)/2


func _scan() -> void:
	_latest = -1
	_labels.clear()
	_valid.clear()
	var newest := -1
	for i in _paths.size():
		var path: String = _paths[i]
		var exists := FileAccess.file_exists(path)
		var data := Memory.read_slot(path) if exists else {}
		_valid.append(not data.is_empty())
		if data.is_empty():
			_labels.append(tr("LOAD_FAILED" if exists else "FRONT_EMPTY"))
			continue
		var stamp := FileAccess.get_modified_time(path)
		if stamp>newest:
			newest = stamp
			_latest = i
		var local := stamp+int(Time.get_time_zone_from_system()["bias"])*60
		var date := Time.get_datetime_string_from_unix_time(local,true).left(16)
		_labels.append((tr("FRONT_DAY")%data.day)+"    ·    "+date)


func _show(next: Page) -> void:
	_page = next
	_cursor = 0
	_error = ""
	match next:
		Page.HOME:
			_scan()
			_items.assign(["NEW","LOAD","FLIGHT","PREFS","QUIT"])
			if _latest>=0:
				_items.push_front("CONTINUE")
		Page.FLIGHT:
			_items.assign(["NEW","BACK"])
		Page.NEW,Page.LOAD:
			_scan()
			_items.assign(["0","1","2","BACK"])
			for i in _paths.size():
				if (_valid[i] if next==Page.LOAD else not FileAccess.file_exists(_paths[i])):
					_cursor = i
					break
			if next==Page.LOAD and _latest<0:
				_cursor = 3
		Page.OPTIONS:
			_items.assign(["LANGUAGE","VOLUME","LOOK","DISPLAY","WINDOW_SIZE","QUALITY","RENDER","BACK"])
		Page.REPLACE:
			_items.assign(["BACK","START"])
		Page.RETURN:
			_items.assign(["KEEP","RESUME","PREFS","LEAVE"])
		_:
			_items.clear()
	queue_redraw()


func _change(key: String,step: int) -> void:
	match key:
		"LANGUAGE": _language = posmod(_language+step,LANG.size())
		"VOLUME": _volume = clampi(_volume+step*5,0,100)
		"LOOK": _speed = clampi(_speed+step*10,30,250)
		"DISPLAY": _full = not _full
		"WINDOW_SIZE":
			_window = posmod(_window+step,Graphics.SIZES.size())
			_full = false
		"QUALITY": _quality = posmod(_quality+step,Graphics.PROFILES.size())
		"RENDER": _resolution = posmod(_resolution+step,Graphics.SCALES.size())
		_: return
	_apply(key in ["DISPLAY","WINDOW_SIZE"])
	if _scene and key in ["QUALITY","RENDER"]: Graphics.apply(_scene,_quality,_resolution)
	_config.set_value("play","quality",_quality)
	_config.set_value("play","render",_resolution)
	_config.set_value("play","window",_window)
	_config.set_value("play","language",_language)
	_config.set_value("play","volume",_volume)
	_config.set_value("play","look",_speed)
	_config.set_value("play","fullscreen",_full)
	_error = "" if _config.save(PREFS)==OK else tr("FRONT_WRITE")


func _back() -> void:
	match _page:
		Page.RETURN: _resume()
		Page.REPLACE: _show(Page.NEW)
		Page.OPTIONS: _show(Page.RETURN if _scene else Page.HOME)
		Page.LOAD,Page.NEW,Page.FLIGHT: _show(Page.HOME)


func _choose(step := 1) -> void:
	var key := _items[_cursor]
	match key:
		"0","1","2":
			_slot = _cursor
			if _page==Page.NEW and FileAccess.file_exists(_paths[_slot]):
				_show(Page.REPLACE)
			elif _page==Page.NEW or _valid[_slot]:
				_enter(_page==Page.NEW)
		"START": _enter(true)
		"CONTINUE":
			_slot = _latest
			_enter(false)
		"FLIGHT": _show(Page.FLIGHT)
		"LOAD": _show(Page.LOAD)
		"NEW": _show(Page.NEW)
		"PREFS": _show(Page.OPTIONS)
		"BACK": _back()
		"QUIT": get_tree().quit()
		"RESUME": _resume()
		"KEEP":
			if _guide.memory.save():
				_leave()
			else:
				_error = tr("SAVE_FAILED")
		"LEAVE": _leave()
		_: _change(key,step)


func _enter(fresh: bool) -> void:
	if fresh:
		_intro_time = .0
		_reply = -1.
		_reveal = -1.
		_show(Page.INTRO)
		return
	_show(Page.LOADING)
	_load_world(false)


func _load_world(fresh: bool) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var world := load(GAME) as PackedScene
	if not world:
		_failed()
		return
	_scene = world.instantiate()
	_guide = _scene.get_node("Guide/FieldGuide") as Guide
	_guide.memory.path = _paths[_slot]
	_guide.entering = true
	_guide._loaded = fresh
	_guide.title_requested.connect(_pause)
	_guide.load_failed.connect(_failed,CONNECT_DEFERRED)
	get_tree().current_scene.add_child(_scene)
	Graphics.apply(_scene,_quality,_resolution)
	_base_speed = _guide.player.degrees_per_pixel
	_guide.player.degrees_per_pixel *= _speed*.01
	while _guide and (not _guide.plants._planted or not _guide.hours.watch._ready_sites or not _guide._loaded):
		await get_tree().process_frame
	if not _guide:
		return
	if fresh:
		get_tree().paused = true
		_guide.set_physics_process(false)
		_reveal = .0
		return
	_play()


func _play() -> void:
	_guide.entering = false
	_guide.set_physics_process(true)
	get_tree().paused = false
	hide()
	if not get_window().has_focus():
		_guide._set_open(true)


func _pause() -> void:
	_guide.set_process_input(false)
	show()
	_show(Page.RETURN)


func _resume() -> void:
	hide()
	_guide.set_process_input(true)
	_guide._set_open(false)


func _failed() -> void:
	if _scene:
		_leave()
	else:
		_show(Page.HOME)
	_error = tr("LOAD_FAILED")


func _leave() -> void:
	get_tree().paused = false
	_scene.get_parent().remove_child(_scene)
	_scene.queue_free()
	_scene = null
	_guide = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	_show(Page.HOME)


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	_arrival = minf(ARRIVAL,_arrival+minf(delta,.05))
	if _page==Page.INTRO:
		var step := minf(delta,.08)
		_intro_time += step
		if _reply>=.0:
			var before := _reply
			_reply += step
			if before<1.12 and _reply>=1.12:
				_load_world(true)
		if _reveal>=.0:
			_reveal += step
			_guide.modulate.a = smoothstep(1.62,2.26,_reveal)
			if _reveal>=2.26:
				_play()
				return
	queue_redraw()


func _row(i: int) -> Rect2:
	var height := 67. if _page in [Page.LOAD,Page.NEW] else (43. if _page==Page.OPTIONS else 54.)
	var top := 488. if _page==Page.FLIGHT else 273.
	return Rect2(113.,top+i*height,417.,height-3.)


func _zoom() -> float:
	return minf(size.x/1120.,size.y/720.)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	var key := event as InputEventKey
	var click := event as InputEventMouseButton
	var pressed := click and click.pressed and click.button_index==MOUSE_BUTTON_LEFT
	if _arrival<ARRIVAL and (pressed or (key and key.pressed)):
		_arrival = ARRIVAL
		return
	if _page==Page.INTRO:
		if _reply<.0 and (pressed or (key and key.pressed and not key.echo and key.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE])):
			_reply = .0
		return
	if _page==Page.LOADING:
		return
	if key and key.pressed:
		match key.keycode:
			KEY_UP,KEY_DOWN,KEY_TAB:
				_cursor = posmod(_cursor+(-1 if key.keycode==KEY_UP or key.shift_pressed else 1),_items.size())
			KEY_LEFT,KEY_RIGHT:
				if _page==Page.OPTIONS:
					_change(_items[_cursor],1 if key.keycode==KEY_RIGHT else -1)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
				if not key.echo:
					_choose()
			KEY_ESCAPE: _back()
	elif event is InputEventMouseMotion or pressed:
		var point := get_local_mouse_position()/_zoom()-Vector2(0.,(size.y/_zoom()-720.)*.5)
		for i in _items.size():
			if _row(i).has_point(point):
				_cursor = i
				if pressed:
					_choose(-1 if point.x<429. else 1)
				return


func _text(value: String,p: Vector2,px: int,color: Color,font: Font,width := -1.) -> void:
	draw_string(font,p,value,HORIZONTAL_ALIGNMENT_CENTER if width>0. else HORIZONTAL_ALIGNMENT_LEFT,width,px,color)


func _option(key: String) -> String:
	match key:
		"LANGUAGE": return [tr("FRONT_SYSTEM"),"English","简体中文"][_language]
		"VOLUME": return str(_volume)+"%"
		"LOOK": return str(_speed)+"%"
		"QUALITY": return tr(Graphics.PROFILES[_quality].name)
		"WINDOW_SIZE":
			var dims: Vector2i = Graphics.SIZES[_window]
			return "%d × %d" % [dims.x,dims.y]
		"RENDER": return "%d%%" % roundi(100.*Graphics.SCALES[_resolution])
		"DISPLAY": return tr("FRONT_FULL" if _full else "FRONT_WINDOW")
	return ""


func _draw() -> void:
	if _page!=Page.INTRO:
		_art.paint(self,_clock,1.)
	var z := _zoom()
	draw_set_transform(Vector2(0,(size.y-z*720.)*.5),0.,Vector2.ONE*z)
	var width := size.x/z
	if _page==Page.INTRO:
		var veil := 1.-smoothstep(.48,1.86,_reveal)
		var ink := 1.-smoothstep(.13,1.13,_reveal)
		var quote := smoothstep(.0,.84,_intro_time)
		var answer := smoothstep(.03,1.1,_reply)
		_art.prologue(self,Rect2(0.,(720.-size.y/z)*.5,width,size.y/z),_intro_time,answer,veil)
		var line := tr("FRONT_QUOTE")
		var px := mini(28,floori(28.*(width-116.)/maxf(1.,_type.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x)))
		_text(line,Vector2(0,339.+6.*(1.-quote)),px,Color(Art.PAPER,quote*ink),_type,width)
		if answer>.0:
			_text(tr("FRONT_ENTER"),Vector2(0,406.+8.*(1.-answer)),21,Color(Art.LIGHT,answer*ink),_type,width)
		return
	if _page==Page.LOADING:
		draw_rect(Rect2(-size/z,size*3./z),Color(Art.DEEP,.77))
		_art.ripples(self,Vector2(width*.5,365.),_clock,1.)
		return
	var title := "NAME"
	match _page:
		Page.FLIGHT:
			title = "FLIGHT"
			for i in 5:
				var line := tr("FRONT_FLIGHT_"+str(i))
				var px := 20
				while px>14 and _face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width-260.: px -= 1
				_text(line,Vector2(131,293+i*40),px,Art.PAPER,_face)
		Page.NEW: title = "NEW"
		Page.LOAD: title = "LOAD"
		Page.OPTIONS: title = "PREFS"
		Page.REPLACE: title = "REPLACE"
		Page.RETURN: title = "RETURN"
	var small := _page in [Page.REPLACE,Page.RETURN]
	if _page!=Page.HOME:
		_text(tr("FRONT_"+title),Vector2(127,219),27 if small else 48,Art.PAPER,_type)
	draw_line(Vector2(130,246),Vector2(330,246),Color(Art.LIGHT,.63),1.5,true)
	draw_circle(Vector2(338,246),2.6,Art.LIGHT)
	for i in _items.size():
		var key := _items[i]
		var rect := _row(i)
		var selected := _cursor==i
		var slot := key.is_valid_int()
		var color := Art.LIGHT if selected else Art.PAPER
		if slot and _page==Page.LOAD and not _valid[i]:
			color.a = .49
		if selected:
			draw_style_box(_selected,rect)
			var p := rect.get_center()-Vector2(218.+sin(_clock*2.)*3.,0)
			draw_polyline([p+Vector2(-9,-5),p,p+Vector2(-9,5)],Art.LIGHT,2.,true)
		if slot:
			_text(tr("FRONT_SLOT")%(i+1),rect.position+Vector2(19,25),20,color,_face)
			_text(_labels[i],rect.position+Vector2(19,49),16,color,_face)
		else:
			_text(tr("FRONT_"+key),rect.position+Vector2(19,27 if _page==Page.OPTIONS else 33),21,color,_face)
			if _page==Page.OPTIONS and key!="BACK":
				_text("‹   "+_option(key)+"   ›",rect.position+Vector2(221,27),18,color,_face,190)
	if not _error.is_empty():
		_text(_error,Vector2(131,634 if _page==Page.OPTIONS else 586),18,Art.LIGHT,_face)
	_text(tr("FRONT_HINT"),Vector2(131,654),15,Color(Art.PAPER,.79),_face)
	if _page==Page.HOME:
		_text(tr("FRONT_DEMO")+"   ·   "+_credits,Vector2(131,686),14,Color(Art.PAPER,.73),_face)
		_draw_brand(z,width)


func _draw_brand(z: float,width: float) -> void:
	var drift := smoothstep(.25,ARRIVAL,_arrival)
	var fade := smoothstep(.46,1.27,_arrival)
	var extent := minf(544./z,width*.84)
	var span := lerpf(extent,392.,drift)
	var pos := Vector2(width*.5,360.).lerp(Vector2(317.,146.),drift)
	pos.y -= 22.*sin(PI*drift)
	var scale_m := span/BRAND.get_width()
	var box := Rect2(pos-BRAND.get_size()*scale_m*.5,BRAND.get_size()*scale_m)
	if fade<1.:
		var paper: Color = ProjectSettings.get_setting("application/boot_splash/bg_color")
		draw_rect(Rect2(-size/z,size*3./z),Color(paper,1.-fade))
	draw_texture_rect(BRAND,box,false)
	if fade>.0:
		var ink := Rect2(box.position+Vector2.RIGHT*648.*scale_m,LETTERING.get_size()*scale_m)
		draw_texture_rect(LETTERING,ink,false,Color(Art.PAPER,fade))
