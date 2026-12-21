extends Node3D

const Art := preload("wind_game_art.gd")
const Garden := preload("garden_craft.gd")
const Boat := preload("res://entities/paper_boat/paper_boat.gd")
const Hull := preload("res://entities/paper_boat/paper_boat.tscn")
const Parts := preload("res://systems/interaction/part_batch.gd")
const ControlAir := preload("res://systems/interaction/interaction_system.gd")
const River := preload("../water/riverbank_water.gd")
const Plants := preload("../lightweight_objects/riverbank_plants.gd")
const Sounds := preload("close_sounds.gd")
enum Game { SAIL, GLIDE, FLOWERS, DOVE, LIGHTS }
const Walks := preload("season_walks.gd")
const RiverKeys := ["PLAY_SAIL","PLAY_GLIDE","PLAY_FLOWERS","PLAY_DOVE","PLAY_LIGHTS"]
const Weather := preload("weather_games.gd")
const Family := preload("family_games.gd")
const Islands := preload("island_games.gd")
const Keys := RiverKeys+Walks.Keys+Weather.Keys+Family.Keys+Islands.Keys
const Units := ["PLAY_SECONDS","PLAY_SECONDS","PLAY_POINTS","PLAY_SECONDS","PLAY_MOVES"]+Walks.Units+Weather.Units+Family.Units+Islands.Units
const Effects := [Sounds.Kind.LAP,Sounds.Kind.EXHALE,Sounds.Kind.BEAD,Sounds.Kind.FLUTTER,Sounds.Kind.FOLD]+Walks.Sounds+Weather.Effects+Family.Effects+Islands.Effects
enum Page { RIVER, SEASONS, SKY, FAMILY, ISLANDS }
const Pages := [RiverKeys,Walks.Keys,Weather.Keys,Family.Keys,Islands.Keys]
const Titles := ["SKY_RIVER_PAGE","WALK_TITLE","SKY_TITLE","HOME_PAGE","ISLE_PAGE"]
var islands := Islands.new()
var family := Family.new()
var weather := Weather.new()
var walks := Walks.new()
const Radius := 2.2
const Pad := 1.55
const Span := 1.85
const Companion := 34.
var records := PackedInt32Array()
var wins := PackedInt32Array()
var mode := -1
var target := Vector3.INF
var hint := ""
var progress := 0
var total := 0
var finished := false
var score := 0
var clock := 0.
var best := false
var _river: River
var _control: ControlAir
var _plants: Plants
var _sound: Sounds
var _note: Callable
var _props: Node3D
var _marks := PackedVector3Array()
var _pieces: Array[MeshInstance3D] = []
var _last: Vector3
var _started := false
var _notice := ""
var _until := 0.
var _boat: Boat
var _berth: Vector3
var _push := -INF
var _released: Dictionary[Parts.Part,float] = {}
var _blossom: MeshInstance3D
var _scan := 0.
var _tuft := Vector3.INF
var _dove: Node3D
var _flight := 0.
var _fright := 0.
var _lit := 0
var _quiet := 0.
var _silk: Array[StandardMaterial3D] = []
var _moves := 0
var _coast := 0.
var _eligible: Dictionary[Parts.Part,bool] = {}


func setup(river: River,control: ControlAir,plants: Plants,sound: Sounds,note: Callable) -> void:
	_river = river
	_control = control
	_plants = plants
	_sound = sound
	_note = note
	islands.setup(self,river.field,sound,river.valley.get_node("Terrain"))
	control.dispersing.connect(_release)
	control.scattered.connect(_scatter)
	reset()


func page(index: int) -> int:
	for j in Pages.size():
		if index<Pages[j].size(): return j
		index -= Pages[j].size()
	return Page.RIVER


func first(group: int) -> int:
	var offset := 0
	for j in group: offset += Pages[j].size()
	return offset


func nearby(eye: Vector3) -> int:
	var i := islands.nearby(eye)
	if i>=0: return first(Page.ISLANDS)+i
	i = walks.nearby(eye)
	return first(Page.SEASONS)+i if i>=0 else -1


func reset() -> void:
	stop()
	walks.stamps.clear()
	walks.restore({})
	family.restore({})
	records.resize(Keys.size())
	records.fill(0)
	wins.resize(Keys.size())
	wins.fill(0)
	islands.restore(wins,first(Page.ISLANDS))


func restore(data: Dictionary) -> void:
	reset()
	var seasons: Dictionary = data.get("seasons",{})
	walks.restore(data.get("pairs",{}))
	family.restore(data.get("ribbons",{}))
	for key: String in Walks.Keys:
		if seasons.get(key) is Vector4i: walks.stamps[key] = seasons[key]
	for i in Keys.size():
		var result: Vector2i = data.get(Keys[i],Vector2i.ZERO)
		records[i] = maxi(0,result.x)
		wins[i] = maxi(0,result.y)
	islands.restore(wins,first(Page.ISLANDS))


func snapshot() -> Dictionary:
	var data := {"pairs":walks.snapshot(),"seasons":walks.stamps.duplicate(),"ribbons":family.ribbons.duplicate()}
	for i in Keys.size():
		if wins[i]>0: data[Keys[i]] = Vector2i(records[i],wins[i])
	return data


func stop() -> void:
	set_physics_process(false)
	walks.clear()
	weather.stop()
	family.stop()
	islands.stop()
	if mode==Game.FLOWERS: _control.preferred_batches.clear()
	if _props:
		_props.queue_free()
		_props = null
	_pieces.clear()
	_marks.clear()
	_released.clear()
	_eligible.clear()
	_silk.clear()
	_boat = null
	_blossom = null
	_dove = null
	mode = -1
	target = Vector3.INF


func _spot(z: float,height: float,side := 0.) -> Vector3:
	return Vector3(_river.valley.stream_x(z)+side,_river.valley.waterline(z)+height,z)


func start(index: int) -> void:
	stop()
	mode = index
	_props = Node3D.new()
	add_child(_props)
	_last = _river.field.player.global_position
	_started = false
	clock = 0.
	progress = 0
	score = 0
	best = false
	finished = false
	_until = 0.
	hint = Keys[mode]+"_HOW"
	var mirror := 1. if wins[mode]%2==0 else -1.
	match mode:
		Game.SAIL:
			_berth = _spot(-21.,.01)
			_boat = Hull.instantiate() as Boat
			_boat.water = _river
			_boat.position = _berth
			_boat.rotation.y = .19
			_boat.freeze = true
			_props.add_child(_boat)
			_push = -INF
			for i in 3:
				var center := _spot(-17.+i*4.,0.,mirror*(.75 if i==1 else -.55))
				_marks.append(center)
				for side in [-1,1]:
					_pieces.append(Art.buoy(_props,center+Vector3.RIGHT*Span*side,side))
			target = _berth
			total = _marks.size()
		Game.GLIDE:
			for p: Vector3 in [Vector3(0,4,8),Vector3(-3,8,18),Vector3(2,12,30),Vector3(-3,7,43),Vector3(1,5,55)]:
				_marks.append(_spot(p.z,p.y,p.x*mirror))
				_pieces.append(Art.halo(_props,_marks[-1],Radius))
			target = _marks[0]
			total = _marks.size()
		Game.FLOWERS:
			_berth = _spot(-6.8,.065)
			for batch: Parts in [_plants.petals,_plants.seeds,_plants.leaves]:
				_control.preferred_batches.append(batch)
				for part in batch.parts: _eligible[part] = true
			_scan = 0.
			_tuft = Vector3.INF
			_pieces.append(Art.wreath(_props,_berth,Pad))
			target = _berth
			total = 1
		Game.DOVE:
			_flight = 0.
			_fright = 0.
			_dove = Garden.bird(_props,Art.Jade)
			_dove.scale = Vector3.ONE*1.27
			_dove.position = _bird_path(0.)
			_dove.show()
			target = _dove.position
			total = int(Companion)
		Game.LIGHTS:
			_lit = [5,10,0,6,9][wins[mode]%5]
			_quiet = .2
			_moves = 0
			_silk = [Art.silk(false),Art.silk(true)]
			for i in 4:
				var at := _spot(14.,.02,(i-1.5)*1.65)
				_marks.append(at+Vector3.UP*.62)
				_pieces.append(Art.lantern(_props,at))
			total = _marks.size()
			_show_lights()
			target = _marks[1]
		_:
			if page(index)==Page.ISLANDS:
				islands.start(index-first(Page.ISLANDS),_props,wins[index])
				target = islands.target
				total = islands.total
			elif page(index)==Page.FAMILY:
				family.start(index-first(Page.FAMILY),_last)
				target = family.target
				total = family.total
				hint = family.hint
			elif page(index)==Page.SKY:
				weather.start(index-first(Page.SKY),_props,wins[index])
				target = weather.target
				total = weather.total
			else:
				walks.start(index-first(Page.SEASONS),_props,wins[index])
				target = walks.target
				total = walks.total
	set_physics_process(true)


func _flash(key: String,seconds := 1.2) -> void:
	_notice = key
	_until = clock+seconds


func _win(value: int,at: Vector3) -> void:
	score = maxi(1,value)
	finished = true
	progress = total
	best = wins[mode]==0 or (score>records[mode] if mode==Game.FLOWERS else score<records[mode])
	if best: records[mode] = score
	wins[mode] += 1
	_note.call(Keys[mode])
	if islands.mode>=0 and not wins.slice(first(Page.ISLANDS),first(Page.ISLANDS)+Islands.Keys.size()).has(0):
		_note.call("ISLE_ALBUM")
	if walks.region>=0:
		best = walks.record()
		if walks.complete(walks.season): _note.call("WALK_ALBUM_"+str(walks.season))
	_sound.hit(at,Effects[mode],.54)
	if mode==Game.FLOWERS: _control.preferred_batches.clear()
	target = Vector3.INF
	_released.clear()
	_eligible.clear()
	_coast = 0.
	if _boat: _boat.freeze = false
	if not _boat and not _dove and weather.mode<0: set_physics_process(false)


func _physics_process(delta: float) -> void:
	if finished:
		_coast += delta
		if _dove:
			_dove.position += (-_dove.basis.z*4.6+Vector3.UP*1.3)*delta
			_flap(_river.field.elapsed)
		if _coast>8.:
			set_physics_process(false)
			weather.stop()
			_props.queue_free()
			_props = null
			_dove = null
			_boat = null
		return
	var eye := _river.field.player.global_position
	if islands.mode>=0:
		islands.advance(eye,delta)
		target = islands.target
		progress = islands.progress
		hint = islands.hint
		if islands.result>0: _win(islands.result,target)
		return
	if family.mode>=0:
		family.advance(delta)
		target = family.target
		progress = family.progress
		hint = family.hint
		if family.result>0: _win(family.result,target)
		return
	if weather.mode>=0:
		weather.advance(eye,delta)
		target = weather.target
		progress = weather.progress
		hint = weather.hint
		if weather.result>0: _win(weather.result,weather.target)
		return
	if _started: clock += delta
	match mode:
		Game.SAIL: _sail()
		Game.GLIDE: _glide(eye,delta)
		Game.FLOWERS: _float_petals(eye,delta)
		Game.DOVE: _fly_with(eye,delta)
		Game.LIGHTS: _lights(eye,delta)
		_:
			if walks.started_turn!=walks.turn():
				start(mode)
				return
			walks.advance(eye,delta)
			target = walks.target
			progress = walks.progress
			hint = walks.hint
			if walks.result>0: _win(walks.result,eye)
	_last = eye
	if clock<_until: hint = _notice


func _sail() -> void:
	var p := _boat.global_position
	target = p+Vector3.UP*.16
	hint = "PLAY_SAIL_HOW"
	var gust := _river.field.player_wind(target)
	if gust.z>.32:
		_started = true
		_push = clock
		_boat.freeze = false
	if not _started: return
	var gate := _marks[progress]
	var past := p.z>=gate.z
	var late := clock-_push>2.6
	if (past and (absf(p.x-gate.x)>Span or late)) or p.z<_berth.z-2. or _river.valley.water_distance(p)>-.12:
		_boat.freeze = true
		_boat.global_position = _berth
		_boat.linear_velocity = Vector3.ZERO
		_boat.angular_velocity = Vector3.ZERO
		_boat.reset_physics_interpolation()
		_push = -INF
		_flash("PLAY_SAIL_RETRY",1.8)
	elif past:
		_pieces[progress*2].hide()
		_pieces[progress*2+1].hide()
		_berth = _spot(gate.z+.12,.01,gate.x-_river.valley.stream_x(gate.z))
		progress += 1
		if progress==total:
			_boat.freeze = true
			_win(roundi(clock*10.),p)
		else:
			_sound.hit(p,Sounds.Kind.LAP,.44)
			_flash("PLAY_SAIL_PASS")
	elif late:
		_boat.freeze = true
	elif not _boat.freeze:
		hint = "PLAY_SAIL_STEER"


func _glide(eye: Vector3,delta: float) -> void:
	var center := _marks[progress]
	_pieces[progress].rotate_z(delta*.59)
	target = center
	hint = "PLAY_GLIDE_BACK" if eye.z>center.z else "PLAY_GLIDE_HOW"
	# Intersect the flight segment with the opening even on a slow frame.
	if _last.z>=center.z or eye.z<center.z or _last.distance_squared_to(eye)>16.: return
	var hit := _last.lerp(eye,(center.z-_last.z)/(eye.z-_last.z))
	if hit.distance_squared_to(center)>Radius*Radius: return
	_started = true
	_pieces[progress].hide()
	progress += 1
	if progress==total:
		_win(roundi(clock*10.),hit)
	else:
		target = _marks[progress]
		var player := _river.field.player as FlightPlayer
		player.afterglow = hit.direction_to(target)*5.8
		_sound.hit(hit,Sounds.Kind.EXHALE,.41)
		_flash("PLAY_GLIDE_LIFT",.75)


func _release(flow: ControlAir.Current,_drop: bool) -> void:
	if mode!=Game.FLOWERS or finished: return
	for part in _control._groups[flow]: _scatter(part)


func _scatter(part: Parts.Part) -> void:
	if mode!=Game.FLOWERS or finished: return
	if _eligible.has(part):
		_released[part] = clock+8.
		_started = true


func _nearest_flower(eye: Vector3) -> Vector3:
	var nearest := Vector3.INF
	var distance := INF
	for batch: Parts in [_plants.petals,_plants.seeds,_plants.leaves]:
		for part in batch.parts:
			if part.dormant or part.state!=Parts.State.ATTACHED: continue
			var gap := eye.distance_squared_to(part.pose.origin)
			if gap<distance:
				distance = gap
				nearest = part.pose.origin
	return nearest


func _float_petals(eye: Vector3,delta: float) -> void:
	var center := _berth+Vector3.RIGHT*sin(_river.field.elapsed*.72)*.95
	_pieces[0].position = center
	_pieces[0].rotate_y(delta*.33)
	target = center
	if not _released.is_empty():
		hint = "PLAY_FLOWERS_DRIFT"
		var closest := Pad
		var winner: Parts.Part
		for part: Parts.Part in _released.keys():
			if (part.current and not part.current.releasing) or part.dormant or part.state==Parts.State.REGROWING or clock>_released[part]:
				_released.erase(part)
				continue
			if part.state!=Parts.State.RESTING: continue
			var gap := part.pose.origin.distance_to(center)
			if gap<closest and part in _river.floating_parts():
				closest = gap
				winner = part
		if winner:
			_blossom = Art.bloom(_props,center,winner.color)
			_win(roundi(100.*(1.-closest/Pad)),center)
		elif _released.is_empty(): _flash("PLAY_FLOWERS_MISS",2.)
	elif _control.active:
		hint = "PLAY_WRONG"
		for held in _control._groups[_control.active]:
			if _eligible.has(held):
				hint = "PLAY_FLOWERS_DROP"
				break
	else:
		_scan -= delta
		if _scan<=0.:
			_scan = .94
			_tuft = _nearest_flower(eye)
		target = _tuft
		hint = "PLAY_FLOWERS_HOW"


func _bird_path(run: float) -> Vector3:
	return _spot(-27.-run,4.6+sin(run*.31)*1.62,2.25*sin(run*.23))


func _fly_with(eye: Vector3,delta: float) -> void:
	var t := _river.field.elapsed
	var gap := eye.distance_to(_dove.position)
	if gap<10. and (_river.field.player_wind(_dove.position).length_squared()>1. or gap<1.55):
		_fright = 1.65
	_fright = maxf(0.,_fright-delta)
	var travelling := _fright<=0. and gap>=1.55 and gap<=7.
	if travelling:
		_started = true
		_flight = minf(Companion,_flight+delta*3.75)
		progress = int(_flight)
	hint = "PLAY_DOVE_SPACE" if _fright>0. else ("PLAY_DOVE_PACE" if travelling else "PLAY_DOVE_HOW")
	var p := _bird_path(_flight)
	p += Vector3(sin(t*1.9)*.58,.24*sin(t*3.6)+_fright*.93,cos(t*1.9)*.44)
	_dove.position = p
	_dove.look_at(_bird_path(_flight+2.)+Vector3.UP*_fright*.93,Vector3.UP)
	_flap(t)
	target = p
	if _flight>=Companion: _win(roundi(clock*10.),p)


func _flap(t: float) -> void:
	for i in 2:
		(_dove.get_child(i) as Node3D).rotation.z = (i*2-1)*(.14+.71*sin(t*16.))


func _show_lights() -> void:
	progress = 0
	for i in total:
		var on := (_lit>>i)&1
		progress += on
		_pieces[i].material_override = _silk[on]


func _lights(eye: Vector3,delta: float) -> void:
	target = (_marks[1]+_marks[2])*.5
	hint = "PLAY_LIGHTS_HOW"
	if eye.distance_squared_to(target)>144.:
		_quiet = .2
		return
	var strength := .27
	var index := -1
	for i in total:
		var push := _river.field.player_wind(_marks[i]).length_squared()
		if push>strength:
			index = i
			strength = push
	if index<0:
		_quiet += delta
		return
	if _quiet<.16:
		_quiet = 0.
		return
	_quiet = 0.
	_started = true
	_moves += 1
	_lit ^= (7<<index)>>1 & 15
	_show_lights()
	if progress==total:
		_win(_moves,_marks[index])
	else:
		_sound.hit(_marks[index],Sounds.Kind.FOLD,.42)
		_flash("PLAY_LIGHTS_TURN",.86)
