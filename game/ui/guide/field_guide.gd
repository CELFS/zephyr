extends Control

signal title_requested
signal load_failed

const VillagePost := preload("res://prototypes/01_riverbank/integrated/flower_post.gd")

const RiverHours := preload("river_hours.gd")
const NightPost := preload("res://prototypes/01_riverbank/integrated/night_post.gd")
const House := preload("res://prototypes/01_riverbank/integrated/homestead.gd")
const Encounters := preload("res://prototypes/01_riverbank/integrated/encounters.gd")
const WindInput := preload("res://player/wind_input.gd")
const Interaction := preload("res://systems/interaction/interaction_system.gd")
const Visit := preload("res://prototypes/01_riverbank/integrated/boat_visit.gd")
const Plants := preload("res://prototypes/01_riverbank/lightweight_objects/riverbank_plants.gd")
const Paper := Color("fff7e1")
const Ink := Color("173c39")
const Moss := Color("437766")
const Gold := Color("ffda88")
const Dark := Color("102f31df")
const LEFT := ["ROSE", "TURN", "SUSTAIN", "CONTEXT", "STROKE", "MOVE", "VERTICAL", "SPEED", "STOP", "HOLD_COURSE", "STRENGTH", "SPAN", "AIR_WHEEL", "CRAFT_KEYS", "POCKET_MAP", "SENSE_KEYS"]
const RIGHT := ["GATHER", "PICK", "CARRY", "HEIGHT", "TRACE", "BRUSH", "PARK", "LET_GO", "DROP", "MUTE", "RESET", "GUIDE", "WIND_RIDE", "PIECE_KEYS", "STITCH_KEYS", "SHAPE_KEYS"]

@onready var encounters: Encounters = $"../../World/Encounters"
@onready var player: FlightPlayer = $"../../Player"
@onready var wind: WindInput = $"../../Player/WindInput"
@onready var control: Interaction = $"../../World/InteractionSystem"
@onready var visit: Visit = $"../../World/BoatVisit"
@onready var plants: Plants = $"../../World/Plants"
@onready var boat: RigidBody3D = $"../../World/PaperBoat"

var studio := preload("shape_book.gd").new()
var chart := preload("pocket_map.gd").new()
var card := preload("piece_card.gd").new()
var rose := preload("wind_rose.gd").new()
var _save := Rect2()
var _title := Rect2()
var _saved := ""
var _chapter := 0
var memory := preload("res://prototypes/01_riverbank/integrated/valley_memory.gd").new()
var _loaded := false
var entering := false
var hours := RiverHours.new()
var _font := SystemFont.new()
var _open := false
var _quiet_view := false
var _enabled := true
var _first_flight := true
var _bank_target := Vector3.INF
var _bank_hint := ""
var _let_go_at := -INF
var _sowing := false
var _carried := false
var _stroke := false
var _moved := false
var _looked := false
var _hint := ""
var _age := 0.0
var _tick := 0.0
var _opacity := 0.0
var _origin: Vector3
var _last_count := 0
var _notice := ""
var _reply := ""
var _reply_at := Vector3.ZERO
var _reply_until := .0
var _until := 0.0
var _wind_values := Vector2.ZERO
var _guide_button := Rect2()
var _build_button := Rect2()
var _resume_button := Rect2()
var _hint_button := Rect2()
var _threads_button := Rect2()
var _drawing := false
var _caption := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font.font_names = PackedStringArray(["Avenir Next", "Segoe UI", "PingFang SC", "Microsoft YaHei", "sans-serif"])
	player.free_flight = true
	control.direct = true
	wind.field.quiet_flight = true
	add_child(hours)
	hours.setup($"../../World", _font)
	memory.setup(hours,control)
	add_child(rose)
	rose.setup(control,wind,_font)
	control.feedback.connect(rose.notice)
	control.artwork.connect(_made)
	rose.edit.connect(_edit_shape)
	add_child(studio)
	studio.hide()
	studio.closed.connect(_leave_shape)
	add_child(chart)
	chart.setup(memory.life.outings.paths,wind.field,_font)
	chart.surprises = hours.threads.surprises
	memory.chart = chart
	hours.following.connect(_follow)
	memory.life.errands.changed.connect(func(key: String) -> void:
		if hours.threads.selected==hours.threads.FAIR: _notify(tr("TITLE_"+key),3.))
	memory.life.habits.signs.stories.changed.connect(func(key: String) -> void:
		if not hours.tracking: _notify(tr("CRAFT_PRINT" if key.begins_with("PRINT_") else key),4.6))
	memory.life.habits.signs.changed.connect(func(key: String) -> void:
		if not hours.tracking and key in ["SIGN_ASK","SIGN_DAWN","SIGN_SKETCH","SIGN_PUFF","SIGN_VISIT"]:
			_notify(tr(key),5.))
	hours.threads.story_ready.connect(func() -> void:
		if not hours.tracking: _notify(tr("FLAG_READY"),5.))
	hours.seeking.connect(_seek)
	add_child(card)
	card.setup(control,memory.life.traffic,_font)
	memory.life.self_wind.message.connect(rose.notice)
	memory.life.self_wind.released.connect(func(flow: Interaction.Current) -> void:
		_until = .0
		if flow.style.is_empty(): _notify(tr("PAL_LEARN"),6.)
		elif flow.motif in Interaction.Current.Catalogue.DUETS and not hours.notes.has("PUNCTUATION"):
			_notify(tr("SH_DUET_HINT"),5.))
	memory.life.company.playful_reply.connect(func(key: String,point: Vector3) -> void:
		_reply_at = point
		_reply = key
		_reply_until = wind.field.elapsed+3.6)
	memory.life.company.response.connect(func(key: String) -> void: _notify(tr(key),2.6))
	rose.press = hours.village.can_print
	rose.impress = hours.village.imprint
	wind.wind_sent.connect(_on_stroke)
	control.dispersing.connect(func(flow: Interaction.Current,drop: bool) -> void:
		if drop:
			_let_go_at = wind.field.elapsed
			_sowing = hours.threads.carries_seed(flow))
	control.nothing_in_reach.connect(_missed)
	control.form_changed.connect(_changed_shape)
	get_viewport().size_changed.connect(_resize)
	_resize()
	reset_simulation()


func _resize() -> void:
	var window := get_viewport_rect().size
	var factor := minf(window.x / 1100.0, window.y / 645.0)
	scale = Vector2.ONE * factor
	size = window / factor
	hours.resize_book(size)
	rose.size = size
	studio.position = size*.5-Vector2(480,280)
	card.position = Vector2(size.x-410.,82.)
	chart.position = Vector2(size.x-221.,size.y-226.)
	_threads_button = Rect2(Vector2(size.x*.5-125.,22.),Vector2(250.,38.))
	_title = Rect2(size*.5+Vector2(305,-278),Vector2(165,45))
	_save = Rect2(size*.5+Vector2(58,-278),Vector2(235,45))
	_guide_button = Rect2(size.x - 158, 22, 136, 38)
	_build_button = Rect2(size.x-414,22,102,38)
	_resume_button = Rect2(size * 0.5 + Vector2(260, 226), Vector2(185, 42))
	_hint_button = Rect2(size * 0.5 + Vector2(-445, 226), Vector2(285, 42))
	queue_redraw()


func reset_simulation() -> void:
	if hours.sky:
		memory.corner.restore({})
		memory.song.restore({})
		memory.flowers.restore({})
		hours.reset_book()
		memory.life.reset_simulation()
		chart.restore(PackedByteArray())
		chart.destination = Vector3.INF
		card.hide()
	_origin = (get_node("../../World/BankStart") as Marker3D).global_position
	_stroke = false
	_first_flight = true
	_bank_target = Vector3.INF
	_bank_hint = ""
	_let_go_at = -INF
	_sowing = false
	_carried = false
	_moved = false
	_looked = false
	_last_count = 0
	_until = 0.0
	_reply_until = .0
	_figure_until = 0.
	_age = 0.0
	_tick = 0.0
	_hint = ""
	_wind_values = Vector2(wind.strength, wind.radius)
	queue_redraw()


var _figure_until := 0.
var _figure_label := ""


func _seek() -> void:
	_follow(0 if hours.tracking or hours.threads.friends.pinned>=0 else -1)
	if hours.tracking: chart.destination = hours.tracking.center


func _follow(index: int) -> void:
	chart.follow(index>=0)
	chart.destination = Vector3.INF
	_age = .0
	_tick = .0


func _made(flow: Interaction.Current) -> void:
	_first_flight = false
	hours.remember_shape(flow.design)


func _edit_shape() -> void:
	_set_open(true)
	studio.open(control,_font)


func _leave_shape() -> void:
	studio.hide()
	_set_open(false)


func _changed_shape(index: int) -> void:
	_figure_label = tr(["FREE_FORM","WREATH","FISH_FORM","SPIRAL","WHALE_FORM","BLOOM_FORM","SWALLOW_FORM","ROSE_RAY","ROSE_DRAGONFLY","ROSE_FEATHER","ROSE_LANTERN","ROSE_HELIX","ROSE_WAVE","ROSE_MAPLE"][index])
	_figure_until = wind.field.elapsed+2.6


func _missed() -> void:
	_notify(tr("NEARER"), 3.5)


func _on_stroke() -> void:
	_stroke = true


func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not entering and not _open:
		if rose.opened:
			rose.close()
		_set_open(true)


func _set_open(value: bool, clock := false,journal := false) -> void:
	if value:
		if memory.corner.editing: memory.corner.edit(false)
		memory.life.senses.release_view(false)
		memory.life.stitches.pen(false)
	_quiet_view = false
	visible = true
	_open = value
	rose.visible = not value
	card.hide()
	_saved = ""
	hours.visible = not value or clock
	hours.expand(value and clock,journal)
	wind.suspend_stroke()
	if value:
		player.guide_opened()
	else:
		player.guide_closed()
	get_tree().paused = value
	queue_redraw()


func _input(event: InputEvent) -> void:
	if entering:
		return
	if studio.visible:
		if studio.typing(event): return
		studio.handle(event)
		get_viewport().set_input_as_handled()
		return
	if not _open and not rose.opened and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F2:
		if memory.corner.editing: memory.corner.edit(false)
		_quiet_view = not _quiet_view
		visible = not _quiet_view
		get_viewport().set_input_as_handled()
		return
	if _quiet_view and (event.is_action_pressed(&"field_guide") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pocket_map") or event.is_action_pressed(&"read_piece") or event.is_action_pressed(&"river_hours") or (event is InputEventKey and event.keycode in [KEY_G,KEY_TAB] and event.pressed)):
		_quiet_view = false
		visible = true
	if event.is_action_released(&"borrow"):
		memory.life.senses.release_view()
		return
	if memory.life.senses.busy():
		if event.is_action_pressed(&"wind_hold"): memory.life.senses.puff()
		if event is InputEventMouseMotion:
			memory.life.senses.turn(event.screen_relative)
		if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"field_guide"):
			memory.life.senses.release_view(false)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_released(&"wind_stitch"):
		memory.life.stitches.pen(false)
		return
	if not _open and not rose.opened:
		if not _quiet_view and not wind.brush and not player.listening and event is InputEventKey and event.pressed and not event.echo:
			var corner := memory.corner
			if event.keycode==KEY_3 or (corner.editing and event.keycode==KEY_ESCAPE):
				wind.suspend_stroke()
				card.hide()
				corner.edit(not corner.editing)
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if event.keycode==KEY_4:
				if corner.home.is_finite():
					chart.set_open(true)
					_notify(tr("NOOK_FIND")%roundi(player.global_position.distance_to(corner.home)),3.)
				else: _notify(tr("NOOK_NEW"),3.)
				get_viewport().set_input_as_handled()
				return
			if corner.editing and corner.handle(event.keycode):
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_2 and control.active and not control.active.design.is_empty():
			control.queue_action(&"perform")
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_1:
			_edit_shape()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed(&"borrow"):
			memory.life.stitches.pen(false)
			wind.suspend_stroke()
			card.hide()
			memory.life.senses.request()
			get_viewport().set_input_as_handled()
			return
		for action: StringName in [&"finer",&"wider",&"fold_line"]:
			if event.is_action_pressed(action):
				control.queue_action(action)
				get_viewport().set_input_as_handled()
				return
		if event.is_action_pressed(&"wind_stitch"):
			memory.life.stitches.pen(true,event is InputEventKey and event.shift_pressed)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed(&"pocket_map"):
			chart.set_open(not chart.enabled)
			chart.visible = chart.enabled
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed(&"read_piece"):
			if not card.inspect():
				rose.notice("NO_TRACE")
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed(&"join_piece") or event.is_action_pressed(&"weave_parts"):
			var action := &"weave_parts" if event.is_action_pressed(&"weave_parts") else &"join_piece"
			if action==&"join_piece" and event is InputEventKey and event.shift_pressed:
				action = &"unthread"
			control.queue_action(action)
			get_viewport().set_input_as_handled()
			return
	if not _open and rose.handle(event):
		card.hide()
		get_viewport().set_input_as_handled()
		return
	if not _open and (event.is_action_pressed(&"ride_wind") or event.is_action_pressed(&"send_wind")):
		control.queue_action(&"ride" if event.is_action_pressed(&"ride_wind") else &"send")
		get_viewport().set_input_as_handled()
		return
	if not _open and event.is_action_pressed(&"ui_cancel"):
		_set_open(true)
	elif _open and not hours.dial and (event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right")):
		_chapter = 1-_chapter
		queue_redraw()
	elif _open and not hours.dial and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_S:
		_save_valley()
	elif event.is_action_pressed(&"river_hours"):
		_set_open(not hours.reading,true,true)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_Y and not event.shift_pressed:
		_set_open(not hours.dial or hours.reading,true)
	elif event.is_action_pressed(&"field_guide"):
		_set_open(not _open or hours.dial)
	elif _open and event.is_action_pressed(&"ui_cancel"):
		_set_open(false)
	elif hours.dial:
		if hours.handle(event):
			_set_open(false)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"toggle_hints"):
		_toggle()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var point := get_local_mouse_position()
		if not _open and not player.looking and not memory.corner.editing and not memory.song.carry and _build_button.has_point(point):
			wind.suspend_stroke()
			card.hide()
			memory.corner.edit(true)
			queue_redraw()
		elif not _open and not memory.corner.editing and _offer_threads() and not player.looking and _threads_button.has_point(point):
			_set_open(true,true,true)
			if hours.threads.friends.pinned>=0: hours._visiting = true
			elif _offer_games(): hours.show_games(true)
			else: hours.choose(true)
		elif not _open and not player.looking and hours.over_clock(point):
			_set_open(true, true)
		elif _open and Rect2(size*.5+Vector2(-444,-231),Vector2(888,42)).has_point(point):
			_chapter = int(point.x>=size.x*.5)
			queue_redraw()
		elif _open and _title.has_point(point) and title_requested.has_connections():
			title_requested.emit()
		elif _open and _save.has_point(point):
			_save_valley()
		elif _open and _hint_button.has_point(point):
			_toggle()
		elif _open and _resume_button.has_point(point):
			_set_open(false)
		elif not _open and not player.looking and not memory.song.carry and _guide_button.has_point(point):
			_set_open(true)
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()


func _save_valley() -> void:
	_saved = "SAVED_WORLD" if memory.save() else "SAVE_FAILED"
	queue_redraw()


func _toggle() -> void:
	_enabled = not _enabled
	hours.show_notices = _enabled
	hours.queue_redraw()
	_age = 0.0
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _open or rose.opened:
		if memory.song.carry: memory.song.stop()
		return
	if not _loaded and plants._planted and hours.watch._ready_sites:
		_loaded = true
		if FileAccess.file_exists(memory.path):
			if memory.restore():
				_first_flight = hours.threads.stages[hours.threads.BOAT]==0 and not hours.notes.has("OWN_SHAPE")
				if hours.threads.selected>=0: _follow(hours.threads.selected)
				rose.notice("RESTORED_WORLD")
			else:
				rose.notice("LOAD_FAILED")
				load_failed.emit()
	var free := hours.threads.selected<0 and not hours.tracking and not entering
	var friends := hours.threads.friends
	memory.corner.answering = free and friends.pinned<0 and friends.active<0 and hours.threads.letters.carrying>=0
	if not entering: memory.corner.advance(delta)
	if _loaded and not entering and not player.listening and not memory.corner.editing:
		chart.travel(player.get_position_delta().length())
	chart.home = memory.corner.home
	friends.advance(delta,free)
	var roaming := free and friends.pinned<0 and friends.active<0 and not memory.corner.editing
	var music_free := roaming and _loaded and not player.listening and not control.active and not player.trailing
	memory.song.advance(delta,music_free,visit.cleared_bend,hours.sky.night)
	memory.flowers.advance(delta,music_free and not memory.song.carry and not wind.brush and not player.riding and not memory.song.hint in ["SONG_ANSWER","SONG_CHOOSE","SONG_FREE"],hours.sky.night,memory.song.carry,memory.song.score)
	chart.roots = memory.flowers.trail
	var places := hours.threads.surprises
	places.advance(delta,roaming)
	if roaming: hours.threads.letters.advance(places.new_loop,player.global_position,memory.life._now())
	else: hours.threads.letters.hint = ""
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.18
	hours.threads.advance(.18,player.global_position)
	chart.destination = hours.threads.target
	if music_free and memory.song.invited and memory.song.target>=0:
		chart.destination = memory.song.sites[memory.song.target].position
	if friends.pinned>=0: chart.destination = friends.target(friends.pinned)
	if hours.tracking:
		if not hours.tracking.breath.roaming or hours.tracking.releasing or not wind.field.currents.has(hours.tracking):
			hours.tracking = null
			_seek()
		else: chart.destination = hours.tracking.center
	var story := memory.life.passage
	var line := ""
	if _reply_until>wind.field.elapsed and player.global_position.distance_squared_to(_reply_at)<144.:
		line = tr(_reply)
	elif story.caption_time>0. and story.speaker.global_position.distance_to(player.global_position)<18.:
		line = tr("SAY_"+story.speech)
	if line!=_caption:
		_caption = line
		queue_redraw()
	_moved = _moved or player.global_position.distance_to(_origin) > 1.2
	_looked = _looked or player.looking
	var values := Vector2(wind.strength, wind.radius)
	if values != _wind_values:
		_wind_values = values
		_notify(tr("POWER") % [wind.strength, wind.radius], 2.4)
	var count := control.held_count()
	_carried = _carried or control.carrying
	_bank_hint = _bank_guidance() if _enabled and not entering else ""
	if count != _last_count or _drawing != Input.is_action_pressed(&"trace_current"):
		_last_count = count
		_drawing = Input.is_action_pressed(&"trace_current")
		queue_redraw()
	if not memory.song.hint.is_empty():
		_bank_hint = ""
		_bank_target = memory.song.focus
		if memory.song.carry: _caption = ""
		elif not memory.song.line.is_empty(): _caption = tr(memory.song.line)
	var next := _context() if _enabled and not entering else ""
	if next != _hint:
		_hint = next
		_age = 0.0
	queue_redraw()


func _notify(message: String, seconds: float) -> void:
	_notice = message
	_until = wind.field.elapsed + seconds


func _bank_guidance() -> String:
	_bank_target = Vector3.INF
	if control.active or control.recall or wind.brush or hours.tracking or hours.threads.friends.pinned>=0 or hours.threads.friends.active>=0: return ""
	var trail := hours.threads
	var pinned := trail.selected==trail.BOAT
	if not pinned and (trail.selected>=0 or not _first_flight or _carried): return ""
	var eye := player.global_position
	if not pinned and eye.distance_squared_to(_origin)>64.: return ""
	var elapsed := wind.field.elapsed
	if trail.stages[trail.BOAT]==1:
		if pinned: return ""
		if visit.stage==Visit.Stage.WAIT: return "SAIL_CLEAR"
		_bank_target = visit._child.global_position+Vector3.UP
		return "SAIL_FOLLOW"
	if trail.stages[trail.BOAT]>=2:
		if control.focus: return ""
		if not pinned and visit.stage==Visit.Stage.WATCH:
			_bank_target = visit.paper_position()
			return "SAIL_TWO"
		if not pinned and trail.stages[trail.SEED]==0 and plants.sprouts.size()<plants.GARDEN_SIZE:
			var tuft := trail.nearby_seed(eye)
			if eye.distance_squared_to(tuft)<144. and (not _moved or -player.camera.global_basis.z.dot(eye.direction_to(tuft))>.72):
				_bank_target = tuft
				return "BANK_SEED"
		return ""
	var hull := boat.global_position+Vector3.UP*.16
	var vector := hull-player.camera.global_position
	var facing := -player.camera.global_basis.z.dot(vector.normalized())
	if not pinned and facing<.92 and (control.focus or _moved): return ""
	_bank_target = hull
	if elapsed-visit.last_push<.85: return "SAIL_PUSH"
	var spread := wind.radius*(.44 if Input.is_action_pressed(&"brake") else 1.)
	if facing<.94 or vector.cross(player.camera.global_basis.z).length()>spread*.65: return "SAIL_AIM"
	if vector.length()>wind.field.gust_duration*wind.field.propagation_speed*.85: return "SAIL_NEAR"
	if not control._visible(hull): return "SAIL_BLOCKED"
	if elapsed-wind.field.last_blow<.75: return "SAIL_WIND"
	if visit.last_push>-INF: return "SAIL_MORE"
	return "SAIL_AIM" if _stroke else "FIRST"


func _context() -> String:
	if not memory.flowers.hint.is_empty(): return tr(memory.flowers.hint)
	if not memory.song.hint.is_empty(): return tr(memory.song.hint)
	var eye := player.global_position
	if hours.threads.selected==hours.threads.GAMES: return hours.trail_hint()
	if hours.threads.selected==hours.threads.RELAY: return hours.trail_hint()
	if _until > wind.field.elapsed and (not control.active or not control.active.style.is_empty()) and not hours.dial:
		return _notice
	if hours.tracking:
		if hours.tracking.center.distance_squared_to(eye)<25.: return tr("PAL_CALL")
		return tr("PAL_ROUTE")
	var friends := hours.threads.friends
	if not friends.hint.is_empty() and (friends.pinned>=0 or friends.active>=0 or (_bank_hint.is_empty() and hours.threads.surprises.hint.is_empty())):
		if friends.active>=0: return tr(friends.hint)+"   %d%%"%roundi(friends.progress*100.)
		return tr(friends.hint)
	if not hours.threads.letters.hint.is_empty(): return tr(hours.threads.letters.hint)
	var relay := hours.threads.relay
	if hours.threads.selected<0 and friends.pinned<0 and not memory.corner._focus.is_empty():
		return tr("NOOK_TITLE")%memory.corner._focus
	if hours.threads.selected<0 and friends.pinned<0 and relay.nearby>=0:
		if relay.nearby in relay.meals: return tr("RELAY_FEAST") if relay.step==relay.Step.DONE else hours.relay_hint()
		return hours.relay_hint()
	if hours.threads.selected<0 and not hours.threads.surprises.hint.is_empty(): return tr(hours.threads.surprises.hint)
	if not _bank_hint.is_empty(): return tr(_bank_hint)
	if hours.threads.selected>=0: return hours.trail_hint()
	if control.active and not control.active.style.is_empty() and not control.embodied:
		return tr("PLAY_"+control.active.style)
	if control.embodied and control.active and not control.active.design.is_empty(): return tr("SH_IN_FLIGHT")
	if control.active and not control.active.design.is_empty(): return tr("SH_HELD")
	if wind.brush: return tr("WIND_LOOP")
	if not control.active and wind.field.elapsed-_let_go_at<3.:
		if not _sowing: return tr("BANK_DROP")
		if hours.threads.stages[hours.threads.SEED]==0: return tr("BANK_SOIL")
	if control.recall and not control.active:
		if control.recall.breath.roaming and not control.recall.design.is_empty(): return tr("PAL_CALL")
		return tr("RETURN")
	if not control.active and not control.focus:
		var games := hours.threads.games
		var local := games.nearby(eye)
		if local>=0: return tr("WALK_NEAR")%tr(games.Keys[local])
	if _first_flight and eye.distance_squared_to(_origin)<100.:
		if control.carrying and hours.threads.stages[hours.threads.SEED]==0 and plants.sprouts.size()<plants.GARDEN_SIZE:
			if hours.threads.carries_seed(control.active): return tr("THREAD_SOW")
		if control.active: return tr("SH_INVITE")
		if control.focus: return tr("WIND_ONE" if Input.is_action_pressed(&"brake") else "SH_PICK")
		if _carried and not _moved: return tr("WIND_AGAIN")
		if visit.cleared_bend and not _moved: return tr("BANK_CHOICE")
		if not _moved: return tr("SH_FIND")
	if memory.life.verge.watching_blue(eye): return tr("BLUE_LEAD")
	var post := memory.life.highlands.hint(eye)
	if not post.is_empty(): return tr(post)
	if encounters.kite.celebration > 0.0:
		return tr("GIFT")
	var starlight := hours.watch.guidance(eye)
	var village := hours.village
	var chime := visit.chime
	if control.active and _figure_until>wind.field.elapsed:
		return _figure_label
	if village.correspondence.carrying():
		return tr("CARD_HOME")
	if not control.active and not village.correspondence.set_down and village.correspondence.stage==VillagePost.Stage.READY and eye.distance_to(plants.get_node("FlowerCard").parts[0].pose.origin)<4.6:
		return tr("CARD_DESK")
	if control.carrying and eye.distance_to(village.station.to_global(Vector3(2.09,.51,2.39)))<4.6 and village.correspondence.stage==VillagePost.Stage.EMPTY:
		for seed in plants.seeds.parts:
			if seed.current==control.active:
				return tr("CARD_SEED")
	if not control.active and eye.distance_to(chime.global_position)<3.6 and not chime.replied and hours.sky.night<.5:
		return tr("HEARD" if chime.waiting else "CHIME")
	if not control.active and village.route.working() and eye.distance_to(village.weaver.global_position)<4.5:
		return tr("FOLLOW_DYER")
	var near_table := eye.distance_to(village.shop.to_global(village.Houses.PRESS))<4.8
	if near_table:
		if control.active and control.carrying and starlight.is_empty():
			return tr("WASH_TABLE" if encounters.carrying_spray() else "PRINT_TABLE")
		if not control.active:
			return tr("TABLE_DONE" if village.ink>0 else "DYE_HINT")
	if not control.active and eye.distance_to(village.station.to_global(village.Houses.BELL))<4.4 and not village.reply_raised:
		return tr("QUAY_HINT")
	if control.active:
		if not control.carrying:
			return tr("LIFT")
		if _drawing:
			return tr("INK")
		if not starlight.is_empty():
			return tr(starlight)
		var has_cloth := hours.post.cloth.parts[0].current == control.active
		if encounters.carrying_paper() or has_cloth:
			if encounters.nearby_hint(eye) == "ROOM":
				return tr("WINDOW")
			var toward := encounters.kite.sail.global_position - eye
			var facing := -player.camera.global_basis.z
			var angle := facing.slide(Vector3.UP).signed_angle_to(toward.slide(Vector3.UP), Vector3.UP)
			if has_cloth:
				if absf(angle) < 0.38:
					return tr("CLOTH_FLY")
				return tr("CLOTH_LEFT" if angle > 0.0 else "CLOTH_RIGHT")
			if absf(angle) > 0.38:
				return tr("LEFT_KITE" if angle > 0.0 else "RIGHT_KITE")
			return tr("DRAWINGS")
		if hours.post.carrying_fish():
			return tr("CARP_BRUSH")
		if encounters.carrying_spray():
			return tr("SPRAY")
		if hours.pools.can_paint():
			return tr("POOL_BRUSH")
		return tr("TRAIL")
	if not starlight.is_empty():
		return tr(starlight)
	var landing := hours.post
	var tray := landing.to_global(NightPost.TRAY)
	if eye.distance_to(tray)<3.6 and (-player.camera.global_basis.z).dot(eye.direction_to(tray))>.85 and not landing.paper_fish.parts.is_empty():
		for part in landing.paper_fish.parts:
			if part.pose.origin.distance_squared_to(tray)<.36 and part.current == null:
				return tr("TRAY")
	if eye.distance_to(landing.to_global(NightPost.SIGNAL)) < 4.2:
		if landing.opened and not landing.paired:
			return tr("CLOTH_HINT")
		if landing.arrived and not landing.opened:
			return tr("MAIL_HINT")
		if landing.stage == NightPost.Stage.IDLE:
			return tr("BEACON_HINT")
		if landing.stage == NightPost.Stage.ARMED:
			return tr("WAIT_HINT")
		if landing.stage == NightPost.Stage.APPROACH:
			return tr("POST_HINT")
	var local := hours.house.to_local(eye)
	if local.distance_to(House.BOOK) < 1.4 and local.z < 1.94 and not hours.house.pressed:
		return tr("PRESS_HINT" if hours.house.turned else "BOOK_HINT")
	if visit.stage == Visit.Stage.WALK:
		return tr("FOLLOW")
	if not _moved:
		return tr("FLY")
	var nearby := encounters.nearby_hint(eye)
	if not _looked and nearby.is_empty():
		return tr("LOOK")
	if nearby.is_empty() and control.focus:
		return tr("COLLECT")
	if not nearby.is_empty():
		return tr(nearby)
	if eye.distance_to(boat.global_position) < 6.5:
		return tr("BOAT_LOOK" if player.looking else "BOAT")
	if eye.distance_to(visit.yard.rotor.global_position) < 5.0:
		return tr("YARD")
	if eye.y > 12.0:
		return tr("DIVE")
	return tr("SWITCH") if player.looking else tr("FIND")


func _offer_games() -> bool:
	var trails := hours.threads
	if trails.selected>=0: return trails.selected==trails.GAMES
	return not hours.tracking and trails.friends.pinned<0 and trails.stages[trails.BOAT]!=1


func _offer_threads() -> bool:
	if not memory.song.hint.is_empty(): return false
	return _enabled and (hours.tracking or hours.threads.friends.pinned>=0 or not _first_flight or visit.cleared_bend or _carried or hours.threads.selected>=0 or (_moved and _bank_hint.is_empty()))


func _process(delta: float) -> void:
	chart.visible = chart.enabled and not memory.song.carry and not player.listening and not entering and not _open and not rose.opened and not card.visible
	if _open or not _enabled or rose.opened:
		return
	_age += delta
	var target := 1.0 if not memory.flowers.hint.is_empty() or not memory.song.hint.is_empty() or not hours.threads.letters.hint.is_empty() or not _bank_hint.is_empty() or hours.tracking or hours.threads.friends.pinned>=0 or hours.threads.friends.active>=0 or hours.threads.selected>=0 or _age < (12. if _first_flight else 5.) else 0.0
	var next := move_toward(_opacity, target, delta * 3.0)
	if next != _opacity:
		_opacity = next
		queue_redraw()


func _pill(rect: Rect2, color: Color, radius := 19) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style, rect)


func _line(value: String, at: Vector2, px: int, tint: Color, width := -1.0) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if width > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(_font, at, value, align, width, px, tint)


func _draw() -> void:
	if _open:
		if not hours.dial and not studio.visible:
			_book()
		return
	if rose.opened:
		return
	if memory.corner.editing:
		_draw_corner()
		return
	var moves := memory.life.moves
	var seeking := _enabled and moves.seek_until>wind.field.elapsed and moves.audience.is_finite() and control.active and control.active.talent=="ACT_ASK"
	if seeking: _bearing(moves.audience)
	if _enabled and _bank_target.is_finite() and not entering:
		_bearing(_bank_target)
		var age := wind.field.elapsed-visit.last_push
		if age<.86 and not player.camera.is_position_behind(_bank_target) and not visit.cleared_bend:
			var at := get_global_transform_with_canvas().affine_inverse()*player.camera.unproject_position(_bank_target)
			var radius := 23.+age*33.
			for side in [0.,PI]:
				draw_arc(at,radius,side+.28,side+PI-.28,24,Color(Gold,1.-age/.86),2.2,true)
	if not _caption.is_empty() and (not _first_flight or _moved or not memory.song.line.is_empty()):
		var span := _font.get_string_size(_caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+48.
		var at := Vector2((size.x-span)*.5,size.y-153.)
		_pill(Rect2(at,Vector2(span,42)),Dark)
		_line(_caption,at+Vector2(0,28),18,Paper,span)
	if _offer_threads():
		var choice := hours.threads.selected
		var games := hours.threads.games
		var title := tr("PLAY_OFFER" if _offer_games() else "SAIL_TRAIL")
		if choice==hours.threads.GAMES:
			title = tr(games.Keys[games.mode])+"   "+str(games.progress)+" / "+str(games.total)
		elif choice>=0: title = tr(hours.threads.Paths[choice])
		if choice==hours.threads.COLORS: title = tr(hours.threads.wheel_place())
		if choice==hours.threads.FAIR:
			var errands := hours.threads.errands()
			var places := hours.threads.Villages.PLACES
			var q := errands.pinned if errands.pinned>=0 else errands.season
			var source: int = errands.Goods[q]
			title = tr("FAIR_NAME_"+errands.Tags[q])
			var route := errands.guide_route()
			if errands.roads.pinned_route>=0: title = tr("FAIR_RING_NAME")
			if errands.cloth.pinned>=0 or errands.carrying_cloth(): title = tr("FAIR_CLOTH_NAME")
			elif errands.pinned<0 and errands.returning(): title = tr("FAIR_BACK_NAME")
			title += " · "+tr("TITLE_"+str(places[route-hours.threads.Villages.FIRST if route>=0 else source].key))
		if choice==hours.threads.WORKSHOP:
			var prints := hours.threads.workshops().prints
			if prints.carrying>=0 and prints.suggested>=0:
				var places := hours.threads.Villages.PLACES
				title = tr("TITLE_"+str(places[prints.carrying].key))+" → "+tr("TITLE_"+str(places[prints.suggested].key))
		if hours.tracking: title = tr("PAL_"+hours.tracking.breath.companion.mood)
		if hours.threads.friends.pinned>=0: title = tr("BOND_NAME_"+str(hours.threads.friends.pinned))
		_pill(_threads_button,Dark)
		var width := _threads_button.size.x
		if choice==hours.threads.COLORS:
			width -= 72.
			for i in 3:
				var spot := _threads_button.position+Vector2(width+20.*i,19)
				draw_circle(spot,7.,Paper,false,1.4,true)
				if hours.threads.stages[choice]==3:
					if hours.threads.flags.has(i):
						draw_colored_polygon(PackedVector2Array([spot+Vector2(-4,-3),spot+Vector2(4,-3),spot+Vector2(0,5)]),Gold)
				elif i<hours.threads.colors.size(): draw_circle(spot,5.,hours.threads.wheel_color(i),true,-1.,true)
		_line(title,_threads_button.position+Vector2(0,25),16,Gold,width)
		var meter := games.weather.meter if games.weather.mode>=0 else games.walks.meter
		if games.family.mode>=0: meter = float(games.progress)/games.total
		if games.islands.mode>=0: meter = games.islands.meter
		if choice==hours.threads.GAMES and not games.finished and meter>=.0:
			var bar := _threads_button.position+Vector2(22.,32.)
			var span := Vector2(width-44.,0.)
			draw_line(bar,bar+span,Color(Paper,.24),2.)
			draw_line(bar,bar+span*meter,Gold,2.5)
		if not seeking and not _bank_target.is_finite() and (choice>=0 or hours.tracking or hours.threads.friends.pinned>=0) and chart.visible and chart.destination.is_finite():
			_bearing(chart.destination)
	if not memory.song.carry:
		_pill(_guide_button, Dark)
		_pill(_build_button, Dark)
		_line(tr("NOOK_OPEN"),_build_button.position+Vector2(0,25),16,Paper,_build_button.size.x)
		_line(tr("OPEN"), _guide_button.position + Vector2(0, 25), 16, Paper, _guide_button.size.x)
	if _enabled and not _hint.is_empty() and _opacity > 0.0:
		var px := 19
		var room := size.x-(474. if chart.visible else 52.)
		while px>12 and _font.get_string_size(_hint,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+56.>room: px -= 1
		var width := minf(room,_font.get_string_size(_hint,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+56)
		var corner := Vector2((size.x - width) * 0.5, size.y - 96)
		_pill(Rect2(corner, Vector2(width, 51)), Color(Dark, Dark.a * _opacity), 25)
		_line(_hint, corner + Vector2(0, 33), px, Color(Paper, _opacity), width)


func _draw_corner() -> void:
	var c := memory.corner
	var top := Vector2(size.x*.5,119.)
	var low := Vector2(size.x*.5,size.y-122.)
	var label := tr(c.Art.Keys[c.kind])
	var option := tr("NOOK_PALETTE")%(c.ink+1)
	if c.kind==c.Kind.BELL: option = tr(c.Art.Notes[c.ink])
	if c.kind==c.Kind.FRAME:
		option = tr("NOOK_SLOT")%(c.slot+1)
		if c._has_art(): option += "  "+str(control.pattern_names.get(c.slot,"")).left(14)
	if not c.moving.is_empty(): option = tr("NOOK_MOVING")
	_pill(Rect2(top-Vector2(301,0),Vector2(602,49)),Dark)
	_line("←  "+label+"  →",top+Vector2(-290,31),19,Gold,238)
	_line(option if not c.moving.is_empty() else "↑  "+option+"  ↓",top+Vector2(-49,31),16,Paper,242)
	_line("%d / %d"%[c.rows.size(),c.Limit],top+Vector2(198,31),15,Paper,96)
	_pill(Rect2(low-Vector2(326,0),Vector2(652,103)),Dark)
	_line(tr(c.message()),low+Vector2(-320,27),17,Gold,640)
	_line(tr("NOOK_KEYS"),low+Vector2(-320,57),16,Paper,640)
	_line(tr("NOOK_EDIT"),low+Vector2(-320,83),15,Paper,640)


func _book() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("09282792"))
	var origin := size * 0.5 - Vector2(482, 295)
	_pill(Rect2(origin, Vector2(964, 590)), Paper, 20)
	_line(tr("TITLE"), origin + Vector2(38, 51), 29, Ink)
	_pill(_save,Color("dce7ce"))
	_line(tr("SAVE_WORLD" if _saved.is_empty() else _saved),_save.position+Vector2(0,28),16,Ink,_save.size.x)
	if title_requested.has_connections():
		_pill(_title,Ink)
		_line(tr("FRONT_HOME"),_title.position+Vector2(0,28),16,Paper,_title.size.x)
	else:
		_line(tr("PAUSE"), origin + Vector2(787, 47), 14, Moss, 165)
	var rows: Array = LEFT if _chapter==0 else RIGHT
	for column in 2:
		var offset := origin+Vector2(38+column*448,0)
		var tab := Rect2(offset+Vector2(0,64),Vector2(440,42))
		_pill(tab,Ink if column==_chapter else Color("dce7ce"),12)
		_line(tr("FLIGHT" if column==0 else "MATERIAL"),offset+Vector2(0,91),17,Paper if column==_chapter else Ink,440)
		for i in 8:
			var key: String = rows[column*8+i]
			var pos := offset+Vector2(6,133+i*47)
			draw_line(pos+Vector2(0,22),pos+Vector2(425,22),Color("d7dfca"))
			_cell(tr(key+"_KEY"),pos,143.,Moss)
			_cell(tr(key),pos+Vector2(153,0),271.,Ink)
	_line(tr("CLOCK_HELP"), origin + Vector2(327, 537), 14, Moss, 403)
	_line(tr("JOURNAL_HELP"), origin + Vector2(327, 556), 14, Moss, 403)
	_pill(_hint_button, Color("dce7ce"))
	_line(tr("HINT_ON" if _enabled else "HINT_OFF"), _hint_button.position + Vector2(0, 27), 16, Ink, 285)
	_pill(_resume_button, Ink)
	_line(tr("RESUME"), _resume_button.position + Vector2(0, 27), 16, Paper, 185)


func _cell(value: String,at: Vector2,width: float,tint: Color) -> void:
	var flags := TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
	var px := 15
	var height := _font.get_multiline_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,width,px,-1,flags).y
	while height>43. and px>10:
		px -= 1
		height = _font.get_multiline_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,width,px,-1,flags).y
	draw_multiline_string(_font,at+Vector2(0,_font.get_ascent(px)-height*.5),value,HORIZONTAL_ALIGNMENT_LEFT,width,px,-1,tint,flags)


func _bearing(destination: Vector3) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera: return
	var offset := camera.global_basis.inverse()*(destination-camera.global_position)
	if offset.length_squared()<2.25: return
	var bearing := atan2(offset.x,-offset.z)
	var center := size*.5
	if absf(bearing)<.65 and not camera.is_position_behind(destination):
		var p := get_global_transform_with_canvas().affine_inverse()*camera.unproject_position(destination)
		if Rect2(Vector2(50,125),size-Vector2(100,294)).has_point(p):
			p.y -= 32.
			var points := PackedVector2Array([p+Vector2(-7,-5),p,p+Vector2(7,-5)])
			draw_polyline(points,Dark,6.,true)
			draw_polyline(points,Gold,2.6,true)
			return
	var direction := Vector2(signf(bearing),0.)
	if absf(bearing)<.65: direction = Vector2(0.,-signf(offset.y))
	var tip := center+direction*(size*.5-Vector2(62,165))
	var crossbar := direction.orthogonal()*8.
	draw_circle(tip,17.,Dark,true,-1.,true)
	draw_polyline(PackedVector2Array([tip-direction*4.+crossbar,tip+direction*5.,tip-direction*4.-crossbar]),Gold,2.4,true)
