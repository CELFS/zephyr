extends Control

const StarWatch := preload("res://prototypes/01_riverbank/integrated/star_watch.gd")
const Shallows := preload("res://prototypes/01_riverbank/integrated/shallows.gd")
const Village := preload("res://prototypes/01_riverbank/integrated/village.gd")
var village: Village
var pools: Shallows
var watch: StarWatch
const Daylight := preload("res://prototypes/01_riverbank/integrated/daylight.gd")
const NightPost := preload("res://prototypes/01_riverbank/integrated/night_post.gd")
const House := preload("res://prototypes/01_riverbank/integrated/homestead.gd")
const Ink := Color("122d37")
const Milk := Color("fff4d8")
const Brass := Color("efc980")
const Silver := Color("a3c4c7")
const Dark := Color("102830e8")
const RADIUS := 167.0

var sky: Daylight
var post: NightPost
var house: House
var font: Font
var dial := false
var reading := false
var threads := preload("res://prototypes/01_riverbank/integrated/wind_returns.gd").new()
var _switch := Rect2()
const Endings := ["WIND_BANK","WIND_ROADS","WIND_HOME"]
var _journey := false
var _memory := 0
var _journey_button := Rect2()
var choosing := false
var playing := false
var _games_button := Rect2()
var _game_tabs: Array[Rect2] = []
var _game_rows: Array[Rect2] = []
var _game := 0
var _leave_game := Rect2()
const Flow := preload("res://systems/wind/holding_current.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
var field: Wind
var tracking: Flow:
	set(value):
		tracking = value
		threads.friends.pinned = -1
var _people: Array[int] = []
var _friends: Array[Flow] = []
var _friend := 0
var _visiting := false
var _friends_button := Rect2()
signal seeking
var _paths_button := Rect2()
var _choices: Array[Rect2] = []
var _pin := Rect2()
var _cursor := 0
signal following(index: int)
var _minute := -1
var show_notices := true
var offset := 0
var page := 0
var keepsake: Array = []
var notes: Array[String] = []
var times: Array[String] = []
var sightings: Dictionary[String,String] = {}
var _sighting := -1
var _nearby_button := Rect2()
var _moon := false
var _pointer := Vector2.ZERO
var _toast := 0.0
var _badge: Rect2
var _center: Vector2
var _return: Rect2
var _apply: Rect2
var _left: Rect2
var _right: Rect2
var _less: Rect2
var _more: Rect2
var _season: Rect2


func setup(world: Node, face: Font) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	field = world.get_node("WindSystem")
	sky = world.get_node("Daylight") as Daylight
	post = world.get_node("NightPost") as NightPost
	house = world.get_node("Homestead") as House
	font = face
	village = world.get_node("Village") as Village
	var garden := world.get_node("FerryGarden")
	garden.connect("sown",remember.bind("TROUGH"))
	garden.connect("boarded",remember.bind("PASSENGER"))
	garden.connect("planted",remember.bind("BOX"))
	garden.connect("visited",remember.bind("MOTH"))
	world.get_node("Pollen").connect("scent_arrived",remember.bind("SCENT"))
	world.get_node("Birds").connect("flew_home",remember.bind("BESIDE"))
	village.child.chime.response.connect(remember.bind("THIRD"))
	village.route.hung.connect(remember.bind("LINE"))
	village.route.collection_full.connect(remember.bind("THREE_PRINTS"))
	village.plants.paired.connect(remember.bind("PAIR"))
	village.plants.descendant.connect(remember.bind("SPROUT"))
	village.correspondence.writing.connect(remember.bind("KEEPER"))
	village.correspondence.posted.connect(remember.bind("CARD"))
	village.child.mailbox.delivered.connect(remember.bind("MAILBOX"))
	village.child.mailbox.read.connect(remember.bind("PICKUP"))
	village.child.mailbox.handed.connect(remember.bind("BY_HAND"))
	village.correspondence.on_porch.connect(remember.bind("PORCH_NOTE"))
	village.correspondence.on_table.connect(remember.bind("ON_TABLE"))
	village.correspondence.on_sill.connect(remember.bind("ON_SILL"))
	world.get_node("InteractionSystem").connect("whale_fell",remember.bind("FALL"))
	village.imprinted.connect(remember.bind("WIND_PRINT"))
	village.watched.connect(remember.bind("PORTRAIT"))
	village.saluted.connect(remember.bind("WREATH"))
	village.met_weaver.connect(remember.bind("DYER"))
	village.first_print.connect(remember.bind("LINEN"))
	village.station_seen.connect(remember.bind("QUAY"))
	village.boat_seen.connect(remember.bind("RECEIPT"))
	village.answered.connect(remember.bind("FLAGS"))
	village.washed.connect(remember.bind("RINSE"))
	pools = world.get_node("Shallows") as Shallows
	pools.followed.connect(remember.bind("SCALES",true))
	pools.water_garden.connect(remember.bind("PADS"))
	pools.frogs_returned.connect(remember.bind("RETURN"))
	watch = world.get_node("StarWatch") as StarWatch
	watch.plume_found.connect(remember.bind("PLUME",true))
	watch.dial_awake.connect(remember.bind("WATCH"))
	watch.sighting.connect(remember.bind("WHALE"))
	watch.star_garden.connect(remember.bind("CONSTELLATION"))
	house.page_opened.connect(remember.bind("LEDGER"))
	house.flower_pressed.connect(remember.bind("PRESS"))
	house.cat_woke.connect(remember.bind("TABBY"))
	post.school_launched.connect(remember.bind("CARP"))
	post.signalled.connect(remember.bind("LANTERN"))
	post.delivered.connect(remember.bind("ARRIVAL"))
	post.letter_opened.connect(remember.bind("LETTER"))
	post.sail_raised.connect(remember.bind("TWO"))
	post.places.kite.drawing_received.connect(remember.bind("SKETCH"))
	reset_book()


func resize_book(bounds: Vector2) -> void:
	size = bounds
	_badge = Rect2(Vector2(size.x - 302, 22), Vector2(134, 38))
	_center = size * 0.5 + Vector2(0, -6)
	_return = Rect2(size * 0.5 + Vector2(207, -252), Vector2(145, 38))
	_switch = Rect2(size*.5+Vector2(-352,-252),Vector2(166,38))
	_journey_button = Rect2(size*.5+Vector2(-155,-192),Vector2(310,36))
	_paths_button = Rect2(size*.5+Vector2(-176,-252),Vector2(185,38))
	_friends_button = Rect2(size*.5+Vector2(19,-252),Vector2(178,38))
	_nearby_button = Rect2(size*.5+Vector2(178,-192),Vector2(172,36))
	_games_button = Rect2(size*.5+Vector2(-350,-192),Vector2(166,36))
	_layout_games()
	_leave_game = Rect2(size*.5+Vector2(175,183),Vector2(160,44))
	_game_rows.clear()
	var rows := 0
	for group: Array in threads.games.Pages: rows = maxi(rows,group.size())
	for i in rows:
		_game_rows.append(Rect2(size*.5+Vector2(-322,-145+i*62),Vector2(644,57)))
	_choices.clear()
	for i in threads.Paths.size():
		_choices.append(Rect2(size*.5+Vector2(-322,-158+i*42),Vector2(644,40)))
	_pin = Rect2(size*.5+Vector2(-146,182),Vector2(292,46))
	_season = Rect2(_center + Vector2(-157,-263),Vector2(314,36))
	_apply = Rect2(_center + Vector2(-99, 198), Vector2(198, 39))
	_less = Rect2(_center + Vector2(-160, 198), Vector2(48, 39))
	_more = Rect2(_center + Vector2(112, 198), Vector2(48, 39))
	_left = Rect2(size * 0.5 + Vector2(-306, 192), Vector2(162, 39))
	_right = Rect2(size * 0.5 + Vector2(144, 192), Vector2(162, 39))
	queue_redraw()


func remember_shape(lines: Array) -> void:
	var i := notes.find("OWN_SHAPE")
	if i>=0:
		notes.remove_at(i)
		times.remove_at(i)
	keepsake = lines.duplicate(true)
	remember("OWN_SHAPE")


func remember(key: String,nearby := false) -> void:
	if notes.has(key) or (nearby and sightings.has(key)):
		return
	var stamp := tr("DATE") % sky.day + "   /   " + Daylight.stamp(sky.hour)
	if nearby:
		sightings[key] = stamp
		return
	sightings.erase(key)
	notes.append(key)
	times.append(stamp)
	page = notes.size() - 1
	_toast = 4.0 if sky.field.elapsed>12. else .0
	queue_redraw()


func reset_book() -> void:
	_journey = false
	threads.reset()
	tracking = null
	_friends.clear()
	_visiting = false
	_people.clear()
	keepsake = []
	notes.clear()
	sightings.clear()
	_sighting = -1
	times.clear()
	remember("ON_BANK")
	_toast = 0.0
	_moon = sky.night > 0.48
	offset = 0


func _process(delta: float) -> void:
	if not visible:
		return
	if dial:
		if get_local_mouse_position() != _pointer:
			_pointer = get_local_mouse_position()
			queue_redraw()
		return
	var moon := sky.night > 0.48
	if _toast > 0.0:
		_toast -= delta
		if _toast <= 0.0:
			queue_redraw()
	var minute := floori(sky.hour*60.)
	if _moon != moon or _minute!=minute:
		_minute = minute
		_moon = moon
		queue_redraw()


func over_clock(point: Vector2) -> bool:
	return _badge.has_point(point)


func expand(value: bool,journal := false) -> void:
	_journey = false
	playing = false
	_sighting = -1
	choosing = false
	reading = value and journal
	_visiting = false
	_friends.clear()
	if reading:
		page = maxi(0,notes.size()-1)
		for flow in field.currents:
			if flow.breath.roaming and not flow.releasing and not flow.design.is_empty(): _friends.append(flow)
		_people = threads.friends.contacts()
		_friend = maxi(0,_friends.find(tracking))
		if _people.has(threads.friends.pinned): _friend = _friends.size()+_people.find(threads.friends.pinned)
	dial = value
	offset = 0
	_toast = 0.0
	queue_redraw()


func handle(event: InputEvent) -> bool:
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	if click and _return.has_point(get_local_mouse_position()): return true
	if click and _switch.has_point(get_local_mouse_position()):
		expand(true,not reading)
		return false
	if reading and ((click and not _visiting and _games_button.has_point(get_local_mouse_position())) or event.is_action_pressed(&"wind_self")):
		show_games(not playing)
		return false
	if reading and _count_friends()>0 and ((click and _friends_button.has_point(get_local_mouse_position())) or event.is_action_pressed(&"anchor")):
		playing = false
		_journey = false
		_visiting = not _visiting
		choosing = false
		queue_redraw()
		return false
	if reading and ((click and _paths_button.has_point(get_local_mouse_position())) or (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_TAB)):
		choose(not choosing)
		return false
	if reading:
		var journal := not (playing or choosing or _visiting) and _sighting<0
		if (journal and click and _journey_button.has_point(get_local_mouse_position())) or (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_L):
			playing = false
			choosing = false
			_visiting = false
			_sighting = -1
			_journey = not _journey
			_memory = maxi(0,threads.journey_marks().find(false))
			queue_redraw()
			return false
		if _journey:
			_handle_journey(event,click)
			return false
	if playing:
		if threads.games.mode>=0 and click and _leave_game.has_point(get_local_mouse_position()):
			_stop_game()
			return true
		var games := threads.games
		var group := games.page(_game)
		var start := games.first(group)
		var count: int = games.Pages[group].size()
		if event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right"):
			var direction := -1 if event.is_action_pressed(&"ui_left") else 1
			_game = games.first(posmod(group+direction,games.Pages.size()))
		if event.is_action_pressed(&"ui_up"): _game = start+posmod(_game-start-1,count)
		if event.is_action_pressed(&"ui_down"): _game = start+(_game-start+1)%count
		if click:
			for i in _game_tabs.size():
				if _game_tabs[i].has_point(get_local_mouse_position()): _game = games.first(i)
			for i in count:
				if _game_rows[i].has_point(get_local_mouse_position()): _game = start+i
		if event.is_action_pressed(&"ui_accept") or (click and _pin.has_point(get_local_mouse_position())):
			_play(_game)
			return true
		queue_redraw()
		return false
	if _visiting:
		if event.is_action_pressed(&"ui_left") or (click and _left.has_point(get_local_mouse_position())): _friend = posmod(_friend-1,_count_friends())
		if event.is_action_pressed(&"ui_right") or (click and _right.has_point(get_local_mouse_position())): _friend = (_friend+1)%_count_friends()
		if event.is_action_pressed(&"ui_accept") or (click and _friend_pin().has_point(get_local_mouse_position())):
			threads.workshops().prints.pinned = -1
			threads.errands().pinned = -1
			if _friend<_friends.size():
				tracking = null if tracking==_friends[_friend] else _friends[_friend]
			else:
				var id := _people[_friend-_friends.size()]
				var stop := threads.friends.pinned==id
				tracking = null
				threads.friends.pinned = -1 if stop else id
			threads.selected = -1
			threads.target = Vector3.INF
			seeking.emit()
			return true
		queue_redraw()
		return false
	if choosing:
		if event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"ui_left"): _cursor = posmod(_cursor-1,_choices.size())
		if event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"ui_right"): _cursor = (_cursor+1)%_choices.size()
		if click:
			for i in _choices.size():
				if _choices[i].has_point(get_local_mouse_position()): _cursor = i
		if event.is_action_pressed(&"ui_accept") or (click and _pin.has_point(get_local_mouse_position())):
			_clear_trail()
			threads.selected = -1 if threads.selected==_cursor else _cursor
			threads.target = Vector3.INF
			following.emit(threads.selected)
			return true
		queue_redraw()
		return false
	if reading:
		if click and not sightings.is_empty() and _nearby_button.has_point(get_local_mouse_position()):
			_sighting = sightings.size()-1 if _sighting<0 else -1
			queue_redraw()
			return false
		if _sighting>=0:
			if event.is_action_pressed(&"ui_left",true) or event.is_action_pressed(&"ui_up",true) or (click and _left.has_point(get_local_mouse_position())):
				_sighting = maxi(0,_sighting-1)
			if event.is_action_pressed(&"ui_right",true) or event.is_action_pressed(&"ui_down",true) or (click and _right.has_point(get_local_mouse_position())):
				_sighting = mini(sightings.size()-1,_sighting+1)
			queue_redraw()
			return false
		if event.is_action_pressed(&"ui_accept") or (click and _friend_pin().has_point(get_local_mouse_position())):
			var origin := _print_page()
			var q := _gift_page()
			if q>=0 or _cloth_page():
				tracking = null
				threads.workshops().prints.pinned = -1
				threads.errands().pinned = q
				if _cloth_page(): threads.errands().cloth.pinned = threads.errands().cloth.last
				threads.errands().roads.pinned_route = threads.errands().roads.latest.x if _garland_page() else -1
				threads.selected = threads.FAIR
				threads.target = Vector3.INF
				following.emit(threads.selected)
				return true
			if _can_return(origin):
				threads.errands().pinned = -1
				tracking = null
				threads.workshops().prints.pinned = origin
				threads.selected = threads.WORKSHOP
				threads.target = Vector3.INF
				following.emit(threads.selected)
				return true
		var previous := event.is_action_pressed(&"ui_left",true) or event.is_action_pressed(&"ui_up",true)
		var next := event.is_action_pressed(&"ui_right",true) or event.is_action_pressed(&"ui_down",true)
		if previous or (click and _left.has_point(get_local_mouse_position())): page = maxi(0,page-1)
		if next or (click and _right.has_point(get_local_mouse_position())): page = mini(notes.size()-1,page+1)
		queue_redraw()
		return false
	var confirm := event.is_action_pressed(&"ui_accept")
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_Y and event.shift_pressed:
		offset = 0 if offset==Daylight.Year.HOURS else Daylight.Year.HOURS
	elif event.is_action_pressed(&"ui_left", true):
		offset = clampi(offset - 1,0,23)
	elif event.is_action_pressed(&"ui_right", true):
		offset = mini(23, offset + 1)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point := get_local_mouse_position()
		if _return.has_point(point):
			return true
		if _season.has_point(point):
			offset = 0 if offset==Daylight.Year.HOURS else Daylight.Year.HOURS
		elif _apply.has_point(point):
			confirm = true
		elif _less.has_point(point):
			offset = clampi(offset - 1,0,23)
		elif _more.has_point(point):
			offset = mini(23, offset + 1)
		elif absf(point.distance_to(_center) - RADIUS) < 44.0:
			var target := fposmod((point - _center).angle() / TAU * 24.0 + 6.0, 24.0)
			offset = posmod(roundi(target - sky.hour), 24)
	else:
		if not confirm:
			return false
	queue_redraw()
	if confirm:
		sky.wait_hours(offset)
	return confirm


func _label(value: String, center: Vector2, px: int, color := Milk) -> void:
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, center + Vector2(-0.5 * width, px * 0.34), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _panel(rect: Rect2, color: Color, rounding := 16) -> void:
	var shape := StyleBoxFlat.new()
	shape.set_corner_radius_all(rounding)
	shape.bg_color = color
	draw_style_box(shape, rect)


func _button(rect: Rect2, value: String, primary := false) -> void:
	var hover := rect.has_point(get_local_mouse_position())
	_panel(rect, Brass if primary else Color("385c62") if hover else Color("23444e"), 14)
	var px := 16
	while px>12 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>rect.size.x-10.: px -= 1
	_label(value, rect.get_center(), px, Ink if primary else Milk)


func _orbit(hour: float) -> Vector2:
	return Vector2.UP.rotated(hour * TAU / 24.0)


func _symbol(at: Vector2, dark: bool, radius: float) -> void:
	if dark:
		draw_circle(at, radius, Milk, true, -1.0, true)
		draw_circle(at + Vector2(0.39, -0.28) * radius, radius * 0.84, Ink, true, -1.0, true)
	else:
		draw_circle(at, radius * 0.61, Brass, true, -1.0, true)
		for i in 10:
			var ray := Vector2.UP.rotated(i * TAU / 10.0)
			draw_line(at + ray * radius * 0.87, at + ray * radius * 1.19, Brass, 1.5, true)


func _draw() -> void:
	if not sky:
		return
	if not dial:
		_panel(_badge, Dark, 19)
		_symbol(_badge.position + Vector2(23, 19), _moon, 10)
		_label(tr("HOUR_BADGE") % Daylight.stamp(sky.hour), _badge.position + Vector2(83, 19), 15, Milk)
		if show_notices and _toast > 0.0:
			var text := tr("LOGGED") % tr("TITLE_" + notes.back())
			var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 42
			_panel(Rect2(size.x * 0.5 - width * 0.5, 79, width, 35), Dark)
			_label(text, Vector2(size.x * 0.5, 96), 16, Brass)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("07182294"))
	_panel(Rect2(size * 0.5 - Vector2(377, 279), Vector2(754, 558)), Color("102935f9"), 24)
	_button(_return,tr("CLOSE"))
	_button(_switch,tr("OPEN_TIME" if reading else "OPEN_BOOK"))
	if reading:
		_button(_paths_button,tr("THREAD_BOOK" if choosing else "THREAD_OPEN"))
		if _count_friends()>0: _button(_friends_button,tr("PAL_BACK" if _visiting else "PAL_OPEN"))
		if not _visiting: _button(_games_button,tr("PLAY_BOOK" if playing else "PLAY_OPEN"))
		if playing: _draw_games()
		elif _visiting: _draw_friend()
		elif choosing: _draw_choices()
		elif _journey: _draw_journey()
		else: _journal()
		return
	var value := fposmod(sky.hour + offset, 24.0)
	var days := sky.day + floori((sky.hour + offset) / 24.0)
	var absolute := (days-1)*24.+value
	var season := Daylight.Year.quarter(absolute)
	_button(_season,tr("STAY_HERE" if offset==Daylight.Year.HOURS else "SEASON_AHEAD"))
	_label(tr("HOURS")+"  ·  "+tr(Daylight.Year.NAMES[season]), _center + Vector2(0, -201), 19)
	draw_circle(_center, RADIUS - 12.0, Ink, true, -1, true)
	for i in 96:
		var h := i * 0.25
		var tint := Color("7396bb") if sin(Daylight.Year.sun_angle((days-1)*24.+h))<=0. else Brass
		draw_line(_center + _orbit(h) * (RADIUS - (12 if i % 4 == 0 else 6)), _center + _orbit(h) * RADIUS, tint, 1.8, true)
		if i % 12 == 0:
			_label("%02d" % int(h), _center + _orbit(h) * (RADIUS - 33), 14, tint)
	draw_arc(_center, RADIUS + 5, 0, TAU, 128, Color("537584"), 1.4, true)
	if offset > 0:
		draw_arc(_center, RADIUS + 5, _orbit(sky.hour).angle(), _orbit(sky.hour).angle() + mini(offset,24) * TAU / 24.0, 128, Brass, 3.5, true)
	draw_circle(_center + _orbit(sky.hour) * (RADIUS + 5), 4, Silver, true, -1, true)
	draw_circle(_center + _orbit(value) * (RADIUS + 5), 7, Brass, true, -1, true)
	_symbol(_center + Vector2(0, -65), sin(Daylight.Year.sun_angle(absolute))<=0., 17)
	_label(Daylight.stamp(value), _center - Vector2(0, 10), 43)
	_label(tr("DATE") % days + "   ·   " + tr(Daylight.period(value)), _center + Vector2(0, 34), 16, Brass)
	_label(tr("LATER") % offset, _center + Vector2(0, 72), 15, Silver)
	_label(tr("VALLEY_YEAR") % (1+floori(absolute/Daylight.Year.YEAR)),_center+Vector2(0,99),14,Silver)
	_button(_less, "−")
	_button(_more, "+")
	_button(_apply, tr("WAIT" if offset else "GO_BACK"), true)


func trail_hint() -> String:
	if threads.selected==threads.RELAY: return relay_hint()
	if threads.selected==threads.GAMES:
		var game := threads.games
		if game.finished:
			var score := tr("PLAY_NEW" if game.best else "PLAY_DONE")%_score(game.mode,game.score)
			var walk := game.walks
			if walk.region>=0 and walk.visited(walk.region):
				var other := walk.partner(walk.region)
				return score+" · "+(tr("PAIR_TIED") if walk.visited(other) else "→ "+tr(walk.Keys[other]))
			return score
		return tr(game.hint)
	var key := threads.hint()
	if key=="FAIR_STIR":
		var errands := threads.errands()
		var span: Vector2 = errands.Gatherings[errands.Year.quarter((sky.day-1)*24.+sky.hour)]
		return tr(key)%[int(span.x),int(span.y)]
	if key=="FAIR_FIND" and threads.errands().next_relay()>=0: return tr("FAIR_TRACK")
	if key=="FAIR_SUPPER":
		var errands := threads.errands()
		var span: Vector2 = errands.Gatherings[errands.season]
		if errands.guide_route()==errands.last_table and sky.hour<span.y:
			return tr("FAIR_WAIT")%[int(span.x),int(span.y)]
	return tr(key)


func _relay_place(route: int) -> String:
	if route>=threads.Villages.FIRST: return _village_name(route)
	return tr("THREAD_RIVER" if route==0 else "THREAD_COAST")


func relay_hint() -> String:
	var r := threads.relay
	match r.step:
		r.Step.FOLD,r.Step.TRAVEL:
			var where := _relay_place(r.origin if r.step==r.Step.FOLD else r.away)
			return tr("RELAY_TODAY" if floori(r.ready/24.)<sky.day else "RELAY_WAIT")%where
		r.Step.CHOOSE:
			if r.replies.size()==1: return tr("RELAY_OTHER")%_relay_place(r.choices[1-r.choices.find(r.replies[0])])
			return tr("RELAY_PICK")%[_relay_place(r.choices[0]),_relay_place(r.choices[1])]
		r.Step.VISIT: return tr("RELAY_VISIT")%_relay_place(r.away)
		r.Step.RETURN: return tr("RELAY_RETURN")%_relay_place(r.origin)
		r.Step.DONE: return tr("RELAY_DONE")%_relay_place(r.origin)
	return tr("RELAY_START")


func _village_name(route: int) -> String:
	return tr("TITLE_"+str(threads.Villages.PLACES[route-threads.Villages.FIRST].key))


func _road_record(note: Vector2) -> void:
	var errands := threads.errands()
	var road := errands.latest
	var last := errands.last_relay
	if road.x>=0:
		_label(tr("FAIR_LATEST")%[_village_name(road.x),_village_name(road.y)],note+Vector2(0,96),16,Milk)
	if last.x>=0:
		_label(tr("FAIR_LAST_RELAY")%[_village_name(last.x),_village_name(last.y),_village_name(last.z)],note+Vector2(0,121),16,Milk)
	_label(tr("FAIR_COUNTS")%[errands.carried,errands.joined],note+Vector2(0,146),15,Silver)
	var route := errands.next_relay()
	var next := tr("FAIR_REST")
	if errands.roads.origin>=0 and errands.returning():
		next = tr("FAIR_FOUR_BACK")%_village_name(last.z)
	elif route>=0:
		next = tr("FAIR_NEXT")%[_village_name(threads.Villages.FIRST+errands.Goods[errands.season]),_village_name(route)]
	_label(next,note+Vector2(0,171),16,Brass)


func _garland_page() -> bool:
	return notes[page] in ["FAIR_GARLAND","FAIR_ALL_ECHOES","FAIR_REPLY"] or notes[page].begins_with("FAIR_ECHO_")


func _four_record(note: Vector2) -> void:
	var errands := threads.errands()
	var roads := errands.roads
	var hour := (sky.day-1)*24.+sky.hour
	var line := tr("FAIR_REST")
	if _garland_page() and roads.latest.x>=0:
		line = tr("FAIR_AT")%[_village_name(roads.latest.x),roads.finishes,roads.replies]
	else:
		for source: int in roads.requests:
			var dest: int = roads.requests[source].to
			if roads.open(source,dest,hour):
				line = tr("FAIR_ONWARD")%[_village_name(source),_village_name(dest)]
				break
		for route: int in errands._imports:
			if errands._invited_dish(route,hour)>=0:
				line = tr("FAIR_DINING")%_village_name(route)
				break
	_label(line,note+Vector2(0,95),16,Milk)
	for q in errands.Tags.size():
		var col := note+Vector2((q-1.5)*146,125)
		var span: Vector2 = errands.Gatherings[q]
		_label(tr("FAIR_NAME_"+errands.Tags[q]),col,15,errands.Tints[q].lightened(.28))
		_label("%02d–%02d"%[int(span.x),int(span.y)],col+Vector2(0,21),14,Silver)
		_label(tr("FAIR_VISITS")%roads.visits[q],col+Vector2(0,42),14,Brass)


func _cloth_page() -> bool:
	return notes[page].begins_with("FAIR_CLOTH") and threads.errands().cloth.last>=0 and not threads.errands().parcel


func _cloth_record(note: Vector2) -> void:
	var errands := threads.errands()
	var cloth := errands.cloth
	if cloth.last<0: return
	var row: Dictionary = cloth.panels[cloth.last]
	var frame := Rect2(note+Vector2(-294,80),Vector2(160,96))
	draw_texture_rect(cloth.texture(),frame,false)
	draw_rect(frame,Brass,false,1.5)
	var middle := note+Vector2(84,91)
	_label(tr("FAIR_CLOTH_HERE")%_village_name(cloth.last),middle,16,Milk)
	for i in threads.Villages.PLACES.size():
		var spot := middle+Vector2((i-1.5)*103,33)
		var route := threads.Villages.FIRST+i
		var reached := (int(row.seen)&(1<<i))!=0
		draw_circle(spot-Vector2(0,8),5.,Brass if reached else Silver,reached,-1. if reached else 1.3,true)
		_label(_village_name(route),spot+Vector2(0,9),14,Milk if reached else Silver)
	var q := errands.Year.quarter((sky.day-1)*24.+sky.hour)
	var span: Vector2 = errands.Gatherings[q]
	_label(tr("FAIR_CLOTH_TOTAL")%[cloth.journeys,cloth.seasons.size()-cloth.seasons.count(0),int(span.x),int(span.y)],middle+Vector2(0,72),14,Brass)


func _gift_page() -> int:
	if not notes[page].begins_with("FAIR_"): return -1
	var errands := threads.errands()
	if errands.parcel: return -1
	if _garland_page(): return errands.roads.latest.y
	for q in errands.Tags.size():
		if notes[page]=="FAIR_"+errands.Tags[q] and errands.gifts[q]>=0: return q
	return -1


func _print_page() -> int:
	for i in threads.Villages.PLACES.size():
		if notes[page]=="PRINT_"+str(threads.Villages.PLACES[i].key): return i
	return -1


func _can_return(origin: int) -> bool:
	if origin<0: return false
	var prints := threads.workshops().prints
	return prints.carrying<0 and prints.copies.has(origin) and prints.copies[origin].hung


func _print_record(origin: int,center: Vector2) -> void:
	var stories := threads.workshops()
	var totals := stories.readership(origin)
	var counts := tr("RUB_COUNTS")%[totals.x,totals.y,totals.z]
	var prints := stories.prints
	var route := tr("TITLE_"+str(threads.Villages.PLACES[origin].key))
	var status := "RUB_LOCAL"
	var shade: Color = threads.Villages.PLACES[origin].paint
	if prints.copies.has(origin):
		var c := prints.copies[origin]
		status = "RUB_CARRIED" if prints.carrying==origin else "RUB_BOARD"
		if c.destination>=0:
			route += "   →   "+tr("TITLE_"+str(threads.Villages.PLACES[c.destination].key))
			status = "RUB_POSTED" if c.dawn<0 else "RUB_MAKING" if not c.hung else "RUB_FLYING"
	_panel(Rect2(center-Vector2(303,47),Vector2(606,94)),Ink)
	draw_circle(center-Vector2(273,18),9.,shade.lightened(.25),true,-1.,true)
	_label(route,center-Vector2(0,25),18,Brass)
	_label(tr(status),center+Vector2(0,1),16,Milk)
	_label(counts,center+Vector2(0,25),15,Silver)


func _pennant_mark(p: Vector2,craft: int) -> void:
	match craft:
		threads.Villages.Craft.MILL:
			for j in 4:
				var d := Vector2.UP.rotated(j*PI*.5+.27)
				draw_colored_polygon(PackedVector2Array([p,p+d*19.,p+d*15.+d.orthogonal()*8.]),Milk)
		threads.Villages.Craft.SALT:
			for j in 6:
				var d := Vector2.UP.rotated(j*TAU/6.)
				draw_colored_polygon(PackedVector2Array([p+d*5.,p+d*19.,p+d.rotated(.52)*12.]),Milk)
		threads.Villages.Craft.CLAY:
			draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-14),p+Vector2(7,-14),p+Vector2(15,0),p+Vector2(9,15),p+Vector2(-9,15),p+Vector2(-15,0)]),Milk)
			draw_line(p+Vector2(-10,-14),p+Vector2(10,-14),Brass,3.)
		threads.Villages.Craft.TEA:
			for side in [-1,1]:
				draw_colored_polygon(PackedVector2Array([p+Vector2(0,6),p+Vector2(5*side,-10),p+Vector2(18*side,-15),p+Vector2(12*side,0)]),Milk)
			draw_line(p,p+Vector2(0,15),Brass,2.)
	draw_circle(p,3.,Brass)


func _pennants(center: Vector2) -> void:
	var prints := threads.workshops().prints
	var places := threads.Villages.PLACES
	for i in places.size():
		if not prints.copies.has(i): continue
		var c := prints.copies[i]
		if c.destination<0: continue
		var pos := center+Vector2((i-(places.size()-1)*.5)*106.,.0)
		var dye: Color = places[i].paint
		var trim: Color = places[c.destination].paint
		draw_colored_polygon(PackedVector2Array([pos+Vector2(-26,0),pos+Vector2(26,0),pos+Vector2(26,38),pos+Vector2(0,25),pos+Vector2(-26,38)]),trim)
		draw_rect(Rect2(pos-Vector2(26,29),Vector2(52,52)),dye)
		draw_line(pos+Vector2(-31,-29),pos+Vector2(31,-29),Brass,3.,true)
		if c.line.size()>=2:
			var stroke := PackedVector2Array()
			for v in c.line: stroke.append(pos+Vector2(v.x,-v.y)*125.)
			draw_polyline(stroke,Milk,2.,true)
		else:
			_pennant_mark(pos,places[i].craft)
		_label(tr("TITLE_"+str(places[c.destination].key)),pos+Vector2(0,54),14,Silver)


func _last_page() -> int:
	for key: String in Endings:
		if notes.has(key): return notes.find(key)
	return -1


func _memory_row(i: int) -> Rect2:
	return Rect2(size*.5+Vector2(-318,-131+i*84),Vector2(636,76))


func _handle_journey(event: InputEvent,click: bool) -> void:
	if event.is_action_pressed(&"ui_up"): _memory = posmod(_memory-1,3)
	if event.is_action_pressed(&"ui_down"): _memory = (_memory+1)%3
	if click:
		for i in 3:
			if _memory_row(i).has_point(get_local_mouse_position()): _memory = i
	if event.is_action_pressed(&"ui_accept") or (click and _pin.has_point(get_local_mouse_position())):
		var last := _last_page()
		if last>=0:
			page = last
			_journey = false
		elif not threads.journey_marks().has(false):
			remember(Endings[_memory])
			_journey = false
		elif _memory==0:
			choose(true)
			_cursor = threads.BOAT
			for i in threads.Notes.size():
				if threads.stages[i]>threads.stages[_cursor]: _cursor = i
		elif _memory==1:
			show_games(true)
			_game = _next_walk()
		else:
			_visiting = _count_friends()>0
			for i in _people.size():
				if threads.friends.records.has(_people[i]):
					_friend = _friends.size()+i
					break
			_journey = false
	queue_redraw()


func _draw_journey() -> void:
	_button(_journey_button,tr("JOURNEY_BACK"))
	var marks := threads.journey_marks()
	var ready := not marks.has(false)
	var last := _last_page()
	for i in 3:
		var box := _memory_row(i)
		_panel(box,Color("315a58") if i==_memory else Color("183b43"))
		var center := box.get_center()
		_stamp([1,2,0][i],center-Vector2(270,0),Brass if marks[i] else Silver)
		var key: String = Endings[i]
		_label(tr("TITLE_"+key),center+Vector2(18,-15),19,Brass if marks[i] else Milk)
		var line := tr(("KEPT_" if marks[i] else "FIND_")+key)
		var px := 16
		while px>12 and font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>510.: px -= 1
		_label(line,center+Vector2(24,13),px,Milk)
		draw_circle(center+Vector2(292,0),7.,Brass,marks[i],-1. if marks[i] else 1.5,true)
	var action: String = "JOURNEY_READ" if last>=0 else ("JOURNEY_WRITE" if ready else "GO_"+Endings[_memory])
	if _memory==2 and not ready and last<0 and _count_friends()==0: action = "JOURNEY_BACK"
	_label(tr("JOURNEY_CHOOSE" if ready and last<0 else "JOURNEY_STAY"),size*.5+Vector2(0,148),16,Silver)
	_button(_pin,tr(action),true)


func _journal() -> void:
	var note := size*.5
	if not sightings.is_empty(): _button(_nearby_button,tr("BANK_NEWS" if _sighting<0 else "BANK_MINE"))
	var key: String = sightings.keys()[_sighting] if _sighting>=0 else notes[page]
	if _sighting>=0: _label(tr("BANK_NEWS"),note+Vector2(0,-186),17,Brass)
	else: _button(_journey_button,tr("JOURNEY_OPEN")%threads.journey_marks().count(true))
	_label(sightings[key] if _sighting>=0 else times[page],note+Vector2(0,-139),16,Silver)
	var title := tr("TITLE_"+key)
	var px := 29
	while px>14 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>640.: px -= 1
	_label(title,note-Vector2(0,99),px)
	draw_line(note+Vector2(-38,-61),note+Vector2(38,-61),Brass,1.4)
	_button(_left,tr("EARLIER"))
	_button(_right,tr("NEXT_NOTE"))
	if _sighting>=0:
		_entry_text(key,note,187.)
		_label("%d   /   %d" % [_sighting+1,sightings.size()],note+Vector2(0,212),15,Silver)
		return
	if notes[page]=="OWN_SHAPE" and not keepsake.is_empty():
		for stroke: Array in keepsake:
			var path := PackedVector2Array()
			for point: Vector3 in stroke[0]:
				path.append(note+Vector2(0,112)+Vector2(point.x,-point.y)*58.)
			draw_polyline(path,Brass if stroke[1]==0 else Silver,2.5,true)
	if key.begins_with("RELAY_"):
		var r := threads.relay
		_label(relay_hint(),note+Vector2(0,105),16,Brass)
		for i in r.choices.size():
			var route := r.choices[i]
			var point := note+Vector2((i-.5)*285,149)
			draw_circle(point-Vector2(104,5),7.,threads.Yards.SITES[route][2],route in r.replies,-1. if route in r.replies else 2.,true)
			_label(_relay_place(route),point,18,Milk)
			if route in r.meals: _label(tr("RELAY_DINED"),point+Vector2(0,24),14,Silver)
	elif notes[page].begins_with("FAIR_CLOTH"):
		_cloth_record(note)
	elif _garland_page() or notes[page] in ["FAIR_FOUR","FAIR_FOUR_ARRIVED"]:
		_four_record(note)
	elif notes[page] in ["FAIR_ROAD","FAIR_TRAIL","FAIR_BRAID"] or notes[page].begins_with("FAIR_FEAST_"):
		_road_record(note)
	elif notes[page].begins_with("FAIR_"):
		var errands := threads.errands()
		for q in 4:
			var col := note+Vector2((q-1.5)*146,122)
			_label(tr("FAIR_NAME_"+errands.Tags[q]),col-Vector2(0,14),16,errands.Tints[q].lightened(.28))
			_label(tr("FAIR_TOTAL")%[errands.delivered[q],errands.thanks[q]],col+Vector2(0,9),14,Milk)
			_label(tr("FAIR_PAIR")%errands.shared[q],col+Vector2(0,30),14,Silver)
			_label(tr("FAIR_TRIPS")%errands.round_trips[q],col+Vector2(0,50),14,Brass)
	if notes[page]=="RUB_ALBUM": _pennants(note+Vector2(0,111))
	if notes[page]=="FLAG_RIVER":
		var inks := threads.palette()
		for i in inks.size():
			var ray := Vector2.UP.rotated(i*TAU/inks.size())
			var side := ray.orthogonal()*8.
			var p := note+Vector2(0,140)
			draw_colored_polygon(PackedVector2Array([p,p+ray*16.+side,p+ray*30.,p+ray*16.-side]),inks[i])
	if notes[page]=="FLAG_GARLAND":
		for i in threads.Flags.size(): _stamp(i,note+Vector2((i-1)*88,140),Brass)
	if notes[page]=="THREAD_THREE_DYES": _stamp(threads.COLORS,note+Vector2(0,136),Brass)
	if notes[page]=="THREAD_ALBUM":
		for i in threads.Notes.size():
			_stamp(i,note+Vector2((i-1)*88,129),Brass)
	var origin := _print_page()
	if origin>=0: _print_record(origin,note+Vector2(0,124))
	_entry_text(key,note,84. if origin>=0 or key=="RUB_ALBUM" or key.begins_with("FAIR_") or key.begins_with("RELAY_") else 187.)
	if _cloth_page(): _button(_friend_pin(),tr("FAIR_CLOTH_PIN"),true)
	elif _gift_page()>=0: _button(_friend_pin(),tr("FAIR_PIN_RING" if _garland_page() else "FAIR_PIN"),true)
	elif _can_return(origin): _button(_friend_pin(),tr("RUB_PIN"),true)
	else: _label("%d   /   %d" % [page+1,notes.size()],note+Vector2(0,212),15,Silver)


func _entry_text(key: String,note: Vector2,height: float) -> void:
	var entry := tr("TEXT_"+key)
	var flags := TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
	var px := 21
	while px>13 and font.get_multiline_string_size(entry,HORIZONTAL_ALIGNMENT_CENTER,614.,px,-1,flags).y>height: px -= 1
	draw_multiline_string(font,note+Vector2(-307,-12),entry,HORIZONTAL_ALIGNMENT_CENTER,614.,px,-1,Milk,flags)


func _friend_pin() -> Rect2:
	return Rect2(size*.5+Vector2(-127,192),Vector2(254,39))


func _count_friends() -> int:
	return _friends.size()+_people.size()


func _resident_page(id: int) -> void:
	var friends := threads.friends
	var a := friends.person(id)
	var row: Dictionary = friends.records.get(id,{})
	var center := size*.5
	_label(tr("BOND_NAME_"+str(id))+"    %d / %d"%[_friend+1,_count_friends()],center+Vector2(0,-170),21,Brass)
	var crest := center+Vector2(-195,-46)
	for j in 5:
		draw_circle(crest+Vector2.RIGHT.rotated(TAU*j/5.)*24.,19.,a.colour)
	draw_circle(crest,16.,Brass)
	_label(tr("BOND_DAYS")%int(row.get("days",0)),center+Vector2(-195,38),17,Milk)
	_label(tr("TITLE_"+str(friends.Moments[friends.preference(id)])),center+Vector2(-195,66),15,Brass)
	var note := "BOND_NEW" if a.rhythm.wind_days==0 else "BOND_KNOWN"
	if not row.is_empty():
		for j in row.history.size():
			var event: Array = row.history[-1-j]
			var stamp := tr("DATE")%(floori(event[1]/24.)+1)+"   "+Daylight.stamp(fposmod(event[1],24.))
			_label(stamp,center+Vector2(13,-106+j*37),15,Silver)
			_label(tr("TITLE_"+str(event[0])),center+Vector2(176,-106+j*37),16,Milk)
	else:
		_label(tr(note),center+Vector2(91,-46),16,Milk)
	_label(tr(friends.status(id)),center+Vector2(0,103),16,Brass)
	_label(tr("BOND_GUIDE"),center+Vector2(0,136),15,Silver)
	_button(_left,tr("PAL_PREV"))
	_button(_right,tr("PAL_NEXT"))
	_button(_friend_pin(),tr("THREAD_STOP" if friends.pinned==id else "PAL_FIND"),true)


func _draw_friend() -> void:
	if _friend>=_friends.size():
		_resident_page(_people[_friend-_friends.size()])
		return
	var flow := _friends[_friend]
	var mind := flow.breath.companion
	var center := size*.5
	var title := mind.title if not mind.title.is_empty() else tr("PAL_NAME")%flow.breath.identity
	if mind.title.is_empty() and not flow.motif.is_empty(): title = tr("MOTIF_"+flow.motif)
	var heading := title+"    %d / %d"%[_friend+1,_count_friends()]
	var px := 21
	while px>13 and font.get_string_size(heading,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>670.: px -= 1
	_label(heading,center+Vector2(0,-170),px,Brass)
	for part: Array in flow.design:
		var path := PackedVector2Array()
		for p: Vector3 in part[0]: path.append(center+Vector2(-200,-44)+Vector2(p.x,-p.y)*78.)
		draw_polyline(path,Brass if part[1]==0 else Silver,3.,true)
	_label(tr("PAL_"+mind.mood),center+Vector2(-200,63),16,Milk)
	_label(tr(flow.talent),center+Vector2(-200,89),15,Brass)
	var row := 0
	for j in range(mind.memories.size()-1,-1,-1):
		var event: Array = mind.memories[j]
		var hour: float = event[1]
		var at := center+Vector2(-56,-110+row*34)
		draw_string(font,at,tr("DATE")%(floori(hour/24.)+1)+"  "+Daylight.stamp(fposmod(hour,24.)),HORIZONTAL_ALIGNMENT_LEFT,146,14,Silver)
		draw_string(font,at+Vector2(150,0),tr("PAL_"+event[0]),HORIZONTAL_ALIGNMENT_LEFT,262,15,Milk)
		row += 1
	_label(tr("PAL_LEARN" if absi(mind.turns)<2 else "PAL_GREET"),center+Vector2(0,133),16,Brass)
	_button(_left,tr("PAL_PREV"))
	_button(_right,tr("PAL_NEXT"))
	_button(_friend_pin(),tr("THREAD_STOP" if tracking==flow else "PAL_FIND"),true)


func suggested() -> int:
	if threads.selected>=0 and threads.selected<threads.GAMES: return threads.selected
	if threads.workshops().prints.carrying>=0: return threads.WORKSHOP
	if threads.stages[threads.SIGN] in [1,3]: return threads.SIGN
	if threads.stages[threads.BOAT]<3: return threads.BOAT
	return threads.COLORS if threads.flags.size()<threads.Flags.size() else 0


func choose(value: bool) -> void:
	_journey = false
	playing = false
	_visiting = false
	choosing = value
	_cursor = suggested()
	queue_redraw()


func _layout_games() -> void:
	_game_tabs.clear()
	var room := 528.
	var widths := PackedFloat32Array()
	for key: String in threads.games.Titles:
		var width := font.get_string_size(tr(key),HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+16.
		widths.append(width)
		room -= width
	var x := -176.
	for width in widths:
		var span := width+room/widths.size()
		_game_tabs.append(Rect2(size*.5+Vector2(x,-192),Vector2(span-6.,36)))
		x += span


func _next_walk() -> int:
	var games := threads.games
	var first := games.first(games.Page.SEASONS)
	var walks := games.walks
	if walks.region>=0 and walks.started_turn==walks.turn():
		var next := walks.partner(walks.region)
		if not games.finished: return games.mode
		if not walks.visited(next): return first+next
	for i in walks.Keys.size():
		if not walks.visited(i) and walks.visited(walks.partner(i)): return first+i
	return first


func show_games(value: bool) -> void:
	_journey = false
	if value: _layout_games()
	playing = value
	_visiting = false
	choosing = false
	var walks := threads.games.walks
	if threads.games.finished and walks.region>=0 and walks.visited(walks.region) and not walks.visited(walks.partner(walks.region)):
		_game = _next_walk()
	elif threads.games.mode>=0:
		_game = threads.games.mode
	elif value:
		var local := threads.games.nearby(field.player.global_position)
		if local>=0: _game = local
	queue_redraw()


func _stop_game() -> void:
	threads.selected = -1
	threads.target = Vector3.INF
	following.emit(threads.selected)


func _clear_trail() -> void:
	tracking = null
	threads.workshops().prints.pinned = -1
	threads.errands().pinned = -1


func _play(index: int) -> void:
	_clear_trail()
	var game := threads.games
	if index==game.mode and not game.finished:
		_stop_game()
		return
	threads.selected = threads.GAMES
	game.start(index)
	threads.target = game.target
	following.emit(threads.selected)


func _score(i: int,value: int) -> String:
	var unit: String = threads.games.Units[i]
	if unit=="PLAY_SECONDS": return tr(unit)%(value*.1)
	return tr(unit)%value


func _draw_games() -> void:
	var games := threads.games
	var group := games.page(_game)
	var start := games.first(group)
	var count: int = games.Pages[group].size()
	var season := games.walks.quarter()
	for i in _game_tabs.size():
		var tab := _game_tabs[i]
		_button(tab,tr(games.Titles[i]),group==i)
		var count_in_tab: int = games.Pages[i].size()
		var first_game := games.first(i)
		for j in count_in_tab:
			var mark := tab.get_center()+Vector2((j-(count_in_tab-1)*.5)*10.,23.)
			var won := games.wins[first_game+j]>0
			draw_circle(mark,2.6,Brass if won else Silver,won,-1. if won else 1.,true)
	for row in count:
		var i := start+row
		var box := _game_rows[row]
		var p := box.position
		_panel(box,Color("315a58") if i==_game else Color("183b43"))
		if i==_game: draw_line(p+Vector2(2,10),p+Vector2(2,47),Brass,4.,true)
		var mark := p+Vector2(33,28)
		var ink := Brass if games.wins[i]>0 else Silver
		draw_circle(mark,18.,Ink)
		draw_arc(mark,17.,-PI*.5,PI*1.5,32,ink,1.6,true)
		_label(str(i+1),mark,17,ink)
		draw_string(font,p+Vector2(65,23),tr(games.Keys[i]),HORIZONTAL_ALIGNMENT_LEFT,300,20,Brass if i==_game else Milk)
		var record := tr("PLAY_UNTRIED") if games.wins[i]==0 else tr("PLAY_BEST")%[_score(i,games.records[i]),games.wins[i]]
		if group==games.Page.SEASONS:
			var scores: Vector4i = games.walks.stamps.get(games.Keys[i],Vector4i.ZERO)
			var best := _score(i,scores[season]) if scores[season]>0 else tr("PLAY_UNTRIED")
			record = tr(Daylight.Year.NAMES[season])+"  ·  "+best
			for q in 4:
				var center := p+Vector2(302+q*18,17)
				draw_circle(center,5.,games.Walks.Art.Dyes[q],scores[q]>0,-1. if scores[q]>0 else 1.4,true)
				if q==season: draw_line(center+Vector2(-5,9),center+Vector2(5,9),Milk,1.5)
		if games.mode==i and not games.finished: record = tr("THREAD_ACTIVE")
		draw_string(font,p+Vector2(377,22),record,HORIZONTAL_ALIGNMENT_RIGHT,245,15,ink)
		var line := tr(games.Keys[i]+"_HOW")
		var px := 16
		while px>12 and font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>558.: px -= 1
		draw_string(font,p+Vector2(65,46),line,HORIZONTAL_ALIGNMENT_LEFT,558,px,Milk)
	if group in [games.Page.SKY,games.Page.FAMILY,games.Page.ISLANDS]:
		var path: String = games.Keys[_game]
		for j in 3:
			var y := 62.+j*41. if count==3 else 17.+j*49.
			var pos := size*.5+Vector2(-284.,y)
			draw_circle(pos,13.,Ink)
			_label(str(j+1),pos,15,Brass)
			var line := tr(path+"_STEP_"+str(j))
			var px := 17
			while px>12 and font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>562.: px -= 1
			draw_string(font,pos+Vector2(33,6),line,HORIZONTAL_ALIGNMENT_LEFT,562,px,Milk)
	elif group==games.Page.SEASONS:
		var found := 0
		for key: String in games.Walks.Keys:
			if games.walks.stamps.get(key,Vector4i.ZERO)[season]>0: found += 1
		_label(tr("WALK_PROGRESS")%[tr(Daylight.Year.NAMES[season]),found],size*.5+Vector2(0,115),16,Brass)
		_label(tr("WALK_WEATHER_"+str(season)),size*.5+Vector2(0,132),14,Milk)
		_label(tr("WALK_CALENDAR"),size*.5+Vector2(0,149),13,Silver)
		var walk := games.walks
		var local := _game-start
		var other := walk.partner(local)
		var line := tr("PAIR_START")%tr(walk.Keys[other])
		if walk.visited(local):
			line = tr("PAIR_TIED") if walk.visited(other) else tr("PAIR_NEXT")%tr(walk.Keys[other])
		elif walk.visited(other):
			line = tr("PAIR_GIFT_"+str(local))
		_label(line,size*.5+Vector2(0,167),14,Milk)
	var action := "PLAY_START"
	if games.mode==_game: action = "PLAY_AGAIN" if games.finished else "PLAY_STOP"
	_button(_pin,tr(action),true)
	if games.mode>=0 and action!="PLAY_STOP": _button(_leave_game,tr("PLAY_LEAVE"))


func _draw_choices() -> void:
	_label(tr("THREAD_HEADING"),size*.5+Vector2(0,-184),22,Milk)
	for i in _choices.size():
		var box := _choices[i]
		var point := box.position
		var stage := threads.stages[i]
		var key: String = threads.Paths[i]
		var sharing := i==threads.COLORS and stage==3
		_panel(box,Color("315a58") if i==_cursor else Color("183b43"))
		var active := i==threads.selected
		if i==_cursor: draw_line(point+Vector2(2,9),point+Vector2(2,37),Brass,4.,true)
		var total := threads.Villages.PLACES.size() if i in [threads.WORKSHOP,threads.FAIR] else 3
		if i==threads.RELAY: total = threads.relay.choices.size() if threads.relay.origin>=0 else 2
		draw_set_transform(point+Vector2(40,22),.0,Vector2.ONE*.71)
		_stamp(i,Vector2.ZERO,Brass if i==_cursor or stage==total else Silver)
		draw_set_transform(Vector2.ZERO)
		draw_string(font,point+Vector2(76,18),tr("FLAG_HEADING" if sharing else key),HORIZONTAL_ALIGNMENT_LEFT,305,20,Brass if i==_cursor else Milk)
		if active: _label(tr("THREAD_ACTIVE"),point+Vector2(466,14),15,Brass)
		for k in total:
			var dot := point+Vector2(610-(total-1-k)*21,14)
			if i==threads.FAIR:
				var errands := threads.errands()
				draw_circle(dot,7.,Brass if errands.thanks[k]>0 else Silver,false,1.4,true)
				if errands.delivered[k]>0: draw_circle(dot,5.,errands.Tints[k],true,-1.,true)
				continue
			if i==threads.WORKSHOP:
				var step := threads.workshop_step(k)
				var dye: Color = threads.Villages.PLACES[k].paint
				draw_circle(dot,7.,Brass if step==3 else Silver,false,1.4,true)
				if step>0: draw_circle(dot,5. if step>=2 else 2.,dye.lightened(.32),true,-1.,true)
				var prints := threads.workshops().prints
				if prints.copies.has(k) and prints.copies[k].hung:
					draw_polyline(PackedVector2Array([dot+Vector2(-4,0),dot+Vector2(-1,3),dot+Vector2(4,-3)]),Milk,1.7,true)
				continue
			var done := threads.flags.has(k) if sharing else stage>k
			draw_circle(dot,6.,Brass if done else Silver,done,-1. if done else 1.3,true)
		var line: String
		if i==threads.RELAY: line = relay_hint()
		elif i==threads.FAIR: line = tr("FAIR_INVITE_"+threads.errands().Tags[threads.errands().season])
		else: line = tr(threads.flag_hint()) if sharing else tr(key+"_"+str(stage))
		if i==threads.COLORS and threads.colors.size()==2: line = tr("THREAD_ONE_MORE")
		if active and (stage<3 or i in [threads.SIGN,threads.WORKSHOP,threads.FAIR]): line = trail_hint()
		var px := 16
		while px>12 and font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>542.: px -= 1
		draw_string(font,point+Vector2(76,35),line,HORIZONTAL_ALIGNMENT_LEFT,542,px,Milk)
	_button(_pin,tr("THREAD_STOP" if threads.selected==_cursor else "THREAD_PIN"),true)


func _stamp(index: int,p: Vector2,tint: Color) -> void:
	draw_circle(p,28.,Ink,true,-1.,true)
	match index:
		0:
			for side: float in [-1.,1.]:
				var wing := PackedVector2Array()
				for j in 33:
					var a := TAU*j/32.
					wing.append(p+Vector2(side*(10.+7.*cos(a)+2.*sin(2.*a)),sin(a)*(11.+5.*cos(a))))
				draw_polyline(wing,tint,2.,true)
			draw_line(p-Vector2(0,8),p+Vector2(0,10),tint,2.,true)
		1:
			draw_polyline(PackedVector2Array([p+Vector2(-20,-4),p+Vector2(-12,8),p+Vector2(12,8),p+Vector2(20,-4),p+Vector2(0,1),p+Vector2(-20,-4)]),tint,2.,true)
			draw_polyline(PackedVector2Array([p+Vector2(-9,-2),p+Vector2(1,-14),p+Vector2(9,-2)]),tint,2.,true)
			draw_line(p+Vector2(-13,13),p+Vector2(13,13),tint,1.5,true)
		2:
			var bud := p-Vector2(3,6)
			draw_line(bud,p+Vector2(4,18),tint,2.,true)
			for k in 11:
				var spoke := Vector2.RIGHT.rotated(k*TAU/11.)
				draw_line(bud,bud+spoke*11.,tint,1.,true)
				draw_circle(bud+spoke*11.,2.,tint)
			draw_line(p+Vector2(1,10),p+Vector2(14,4),tint,2.,true)
		threads.FAIR:
			draw_polyline(PackedVector2Array([p+Vector2(-18,-4),p+Vector2(-12,13),p+Vector2(12,13),p+Vector2(18,-4),p+Vector2(-18,-4)]),tint,2.4,true)
			draw_arc(p+Vector2(0,-4),12.,PI,TAU,14,tint,2.,true)
			for k in 4: draw_circle(p+Vector2(-9+6*k,4),2.5,threads.Errands.Tints[k])
		threads.WORKSHOP:
			for k in 4:
				var d := Vector2.UP.rotated(k*PI*.5+.31)
				draw_colored_polygon(PackedVector2Array([p,p+d*22.,p+d*17.+d.orthogonal()*9.]),tint)
			draw_circle(p,4.,Brass)
		threads.SIGN:
			draw_polyline(PackedVector2Array([p+Vector2(-13,-6),p+Vector2(0,-19),p+Vector2(13,-6)]),tint,2.,true)
			draw_rect(Rect2(p+Vector2(-14,-6),Vector2(28,21)),tint,false,2.)
			draw_polyline(PackedVector2Array([p+Vector2(-9,1),p+Vector2(0,8),p+Vector2(9,1)]),tint,2.,true)
		threads.RELAY:
			for side in [-1,1]:
				draw_arc(p+Vector2(side*9,0),11.,0.,TAU,24,tint,2.,true)
			draw_circle(p,3.,Brass)
		threads.COLORS:
			for k in 6:
				var ray := Vector2.UP.rotated(k*TAU/6.)
				var dye: Color = threads.wheel_color(k%3) if k%3<threads.colors.size() else tint
				draw_colored_polygon(PackedVector2Array([p,p+ray*21.,p+ray.rotated(.76)*16.]),dye)
			draw_circle(p,3.,Ink)
