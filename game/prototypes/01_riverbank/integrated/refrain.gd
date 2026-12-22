extends Node3D

const Art := preload("refrain_art.gd")
const Paths := preload("footpaths.gd")
const InputWind := preload("res://player/wind_input.gd")
const Names := ["SONG_BANK","SONG_SEA","SONG_PAPER"]
const Replies := ["SONG_HOME","SONG_FOG","SONG_LETTER"]
const REST := -1
const FREE := 4
signal memory(key: String)
var sites: Array[Art] = []
var swift := Art.piece(&"Swift")
var score := PackedInt32Array()
var target := 0
var first := 0
var hint := ""
var line := ""
var focus := Vector3.INF
var carry := false
var invited := false
var _heard := -1
var _age := .0
var _breath := -1
var _wait := .0
var _route := Curve3D.new()
var _distance := .0
var _pace := .0
var _paths: Paths
var _wind: InputWind
var _player: FlightPlayer
var _wing := ShaderMaterial.new()
var _last := Vector3.ZERO
var _encore := PackedInt32Array()
var _echo := .0
var _last_site := -1
var _release := false
var flock: Array[MeshInstance3D] = []
var _return := .0
var _stall := .0
var _hover := Vector3.INF


func setup(paths: Paths,wind: InputWind,mist: Node3D) -> void:
	_paths = paths
	_wind = wind
	_player = wind.field.player as FlightPlayer
	for j in 3:
		var site := Art.new()
		add_child(site)
		sites.append(site)
		match j:
			0:
				site.position = paths.ground(Vector2(-8.34,-2.27))
				site.rotation.y = PI*.5
			1: site.position = paths.ground(Vector2(-67.,357.))
			2: site.transform = mist.global_transform.translated_local(Vector3(-2.1,0,7.3))
		site.setup(j,paths)
	add_child(swift)
	_wing.shader = preload("paper_swift.gdshader")
	swift.material_override = _wing
	swift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j in 8:
		var bird := Art.piece(&"Swift")
		bird.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bird.material_override = _wing
		add_child(bird)
		flock.append(bird)
	restore({})


func snapshot() -> Dictionary:
	return {"melody":score.duplicate(),"first":first,"invited":invited,"target":target,"encore":_encore.duplicate()}


func valid(data: Variant) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	if not data.get("melody") is PackedInt32Array or not data.get("encore") is PackedInt32Array: return false
	if data.melody.size()>FREE or data.encore.size()>8 or not data.get("invited") is bool: return false
	for part: PackedInt32Array in [data.melody,data.encore]:
		for n in part:
			if n<0 or n>2: return false
	if data.melody.is_empty(): return data.get("first")==0 and data.get("target")==0
	if data.get("first") not in [1,2]: return false
	return data.get("target")==[0,data.first,3-data.first,0,-1][data.melody.size()]


func restore(data: Dictionary) -> void:
	stop()
	score = data.get("melody",PackedInt32Array())
	first = data.get("first",0)
	target = data.get("target",0)
	invited = data.get("invited",false)
	_encore = data.get("encore",PackedInt32Array())
	_echo = .0
	_last_site = -1
	_return = .0
	for bird in flock: bird.hide()
	_heard = -1
	_age = .0
	_breath = -1
	_wait = .0
	_release = true
	line = ""
	hint = ""
	focus = Vector3.INF
	swift.hide()
	for site in sites:
		site.music.clear()
		site.speed.fill(.0)
		site.glow = Vector3.ZERO
		for bell in site.bells: bell.rotation = Vector3.ZERO
	_tokens()


func _tokens() -> void:
	for site in sites:
		for i in 3:
			site.gifts[i].visible = i<score.size()
			if i<score.size():
				site.gifts[i].rotation.y = (score[i]-1)*.74+(.51 if first==1 else -.51)
				site.gifts[i].position.y = 2.08+.09*score[i]+(.13 if i==first else .0)


func stop() -> void:
	_player.song_draft = Vector3.ZERO
	carry = false
	_hover = Vector3.INF
	_pace = .0
	_stall = .0
	_route.clear_points()


func _say(key: String,seconds: float) -> void:
	line = key
	_age = seconds


func _answer(site: Art,note: int) -> void:
	site.strike(note)
	site.music.sound(note,site.kind)
	if score.size()>=FREE or site.kind!=target:
		if _last_site!=site.kind: _encore.clear()
		_last_site = site.kind
		_encore.append(note)
		if _encore.size()>8: _encore.remove_at(0)
		_echo = 1.75
		return
	var home := score.is_empty()
	score.append(note)
	if home:
		first = 1 if note==0 or (note==1 and _wind.field.climate.flow(site.position).z>=0.) else 2
		target = first
		_say("SONG_EAST" if first==2 else "SONG_SOUTH",5.)
	elif score.size()==2:
		target = 3-first
		_say(Replies[site.kind],5.5)
	elif score.size()==3:
		target = 0
		_say(Replies[site.kind],5.5)
	else:
		target = -1
		_say("SONG_HOME",7.)
		_return = 11.
		site.music.play(_variation(0),.86)
		swift.hide()
	_heard = site.kind if target<0 else -1
	_tokens()
	_release = true
	memory.emit("SONG_END_"+str(first) if target<0 else Names[site.kind])


func _homecoming(dt: float) -> void:
	if _return<=.0: return
	_return = maxf(.0,_return-dt)
	var host := sites[0]
	for j in flock.size():
		var bird := flock[j]
		var u := clampf((11.-_return-j*.43)/7.8,.0,1.)
		bird.visible = u>.0 and u<1.
		if not bird.visible: continue
		var heading := 1. if first==1 else -1.
		var angle := heading*(TAU*u+score[j%4]*.32)
		var radius := sin(u*PI)*2.45
		var at := Vector3(radius*cos(angle),2.19+u*3.72+sin(PI*u)*score[j%4]*.38,.41+radius*sin(angle))
		bird.position = host.to_global(at)
		bird.rotation = Vector3(-.22,host.rotation.y-angle+(PI if first==1 else .0),.47*heading)
		bird.scale = Vector3.ONE*.53*smoothstep(.0,.14,u)*(1.-smoothstep(.67,1.,u))


func _variation(kind: int) -> PackedInt32Array:
	var notes := PackedInt32Array([2,1,REST])
	notes.append_array(score)
	if kind==1:
		notes.reverse()
	elif kind==2:
		for i in notes.size():
			if notes[i]>=0: notes[i] = 2-notes[i]
	else:
		notes.append(REST)
		for n in score: notes.append(n+3 if first==1 else 5-n)
	return notes


func _dock(site: Art) -> Vector3:
	return site.to_global(Vector3(0,1.41,3.86))


# Fly along a sampled ridge profile. The climbing and braking envelopes meet
# above each crest. Actual motion still goes through the player's collision body.
func _depart() -> void:
	var a := _player.global_position
	var b := _dock(sites[target])
	var span := (b-a).slide(Vector3.UP)
	var side := span.cross(Vector3.UP).normalized()
	var count := maxi(8,ceili(span.length()/2.))
	var points := PackedVector3Array()
	for i in count+1:
		var u := float(i)/count
		var p := a.lerp(b,u)+side*(sin(TAU*u)*sin(PI*u)*minf(24.,span.length()*.09))
		if i>0 and i<count:
			var t := minf(u,1.-u)*span.length()
			var ground := _paths.ground(Vector2(p.x,p.z))
			p.y = maxf(p.y,ground.y+1.5+smoothstep(.0,22.,t)*(13.+5.*sin(11.*u)))
		points.append(p)
	for i in range(1,count):
		points[i].y = maxf(points[i].y,points[i-1].y-1.15)
	for i in range(count-1,0,-1):
		points[i].y = maxf(points[i].y,points[i+1].y-1.15)
	_route.clear_points()
	for p in points: _route.add_point(p)
	_distance = .0
	_pace = .0
	carry = true
	_last = a


func _fly(dt: float,t: float) -> void:
	var p := _player.global_position
	var length := _route.get_baked_length()
	var remaining := length-_distance
	_pace = move_toward(_pace,clampf(remaining*.97,2.6,24.),dt*12.)
	if p.distance_to(_route.sample_baked(_distance))<2.6:
		_distance = minf(length,_distance+_pace*dt)
		_stall = .0
	else:
		_stall += dt
		if _stall>1.25:
			stop()
			_release = true
			return
	var point := _route.sample_baked(minf(length,_distance+1.3))
	var delta := point-p
	var next := _route.sample_baked(minf(length,_distance+4.9))
	swift.position = next+Vector3.UP*(.26+.14*sin(t*3.6))
	if (next-_last).slide(Vector3.UP).length_squared()>.0001: swift.look_at(swift.position+next-_last,Vector3.UP)
	_last = next
	_player.song_draft = delta.limit_length(1.)*minf(_pace+3.,delta.length()*6.)
	var landing := sites[target].to_global(Vector3(0,1.19,0))
	var gaze := next.lerp(landing,1.-smoothstep(1.,9.,remaining))-p
	if gaze.slide(Vector3.UP).length_squared()>.01:
		var cam := _player.camera
		cam.global_basis = cam.global_basis.orthonormalized().slerp(Basis.looking_at(gaze.normalized()),1.-exp(-dt*3.1))
	if remaining<.35 and delta.length()<.65:
		stop()
		_release = true


func _pick(site: Art,eye: Vector3,look: Vector3) -> int:
	var selected := -1
	var nearest := .62
	for i in 3:
		var v := site.to_global(Vector3((i-1)*.97,1.27+.09*i,0))-eye
		var along := look.dot(v)
		if along<=.0 or along>9.: continue
		var miss := (v-look*along).length()
		if miss<nearest:
			nearest = miss
			selected = i
	return selected


func advance(dt: float,free: bool,passed: bool,night: float) -> void:
	_homecoming(dt)
	var t := _wind.field.elapsed
	var camera := _player.camera
	var eye := camera.global_position
	var look := -camera.global_basis.z
	var near := -1
	var closest := 100.
	for site in sites:
		site.advance(eye,t,dt,night)
		var gap := site.global_position.distance_squared_to(eye)
		if gap<closest:
			near = site.kind
			closest = gap
	_wait -= dt
	_age -= dt
	if _age<=.0: line = ""
	if _echo>.0:
		_echo -= dt
		if _echo<=.0 and _last_site>=0: sites[_last_site].music.play(_encore,.1)
	hint = ""
	focus = Vector3.INF
	if not _wind._holding:
		_release = false
		_breath = -1
	if not free or _player.listening or _wind.brush or _player.riding:
		if _wind._holding: _release = true
		if carry: stop()
		swift.hide()
		return
	var pressed := _wind._holding and not _release
	if passed: invited = true
	if carry:
		if not pressed or _player.song_override():
			stop()
			_release = true
		else:
			_fly(dt,t)
			hint = "SONG_GLIDE"
			return
	var here := near>=0 and (near==target or target<0)
	if here and (invited or closest<24. or _pick(sites[near],eye,look)>=0):
		_hover = Vector3.INF
		invited = true
		swift.hide()
		var site := sites[near]
		var at := site.to_global(Vector3(0,1.26,0))
		focus = at
		if _heard!=near:
			if _wind._holding: _release = true
			_heard = near
			if target<0 and near==0: _return = 11.
			site.music.play(PackedInt32Array([2,1]) if score.is_empty() else _variation(near))
			_say("SONG_AGAIN" if target<0 else Names[near],4.5)
		var note := _pick(site,eye,look)
		if note>=0 or look.dot((at-eye).normalized())>.18 or _age>0.:
			hint = "SONG_FREE" if target<0 else ("SONG_CHOOSE" if score.is_empty() else "SONG_ANSWER")
		else:
			focus = Vector3.INF
		if note>=0:
			focus = site.to_global(Vector3((note-1)*.97,1.27+.09*note,0))
			site.glow[note] = maxf(site.glow[note],.36)
			if pressed and not _release and note!=_breath and _wait<=.0:
				var ray := PhysicsRayQueryParameters3D.create(eye,focus,1)
				if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					_breath = note
					_wait = .23
					site.music.clear()
					_answer(site,note)
		return
	if near==-1: _heard = -1
	if not invited or target<0:
		swift.hide()
		return
	var destination := _dock(sites[target])
	var bearing := (destination-eye).normalized()
	if _hover.is_finite() and _hover.distance_squared_to(eye)>49.:
		# Leave an invitation at the instrument. A traveller can also rejoin by
		# facing the marked destination, without an escort following the camera.
		swift.hide()
		if look.dot(bearing)<.94: return
		_hover = Vector3.INF
	if not _hover.is_finite() or _hover.distance_squared_to(eye)<1.:
		_hover = eye+look*3.2+camera.global_basis.x*.83
	var point := _hover+Vector3.UP*(.22+.14*sin(t*3.1))
	var ray := PhysicsRayQueryParameters3D.create(eye,point,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty(): point = eye.lerp(hit.position,.73)
	swift.position = point
	if bearing.slide(Vector3.UP).length_squared()>.01: swift.look_at(point+bearing,Vector3.UP)
	swift.rotation.z = .26*sin(t*2.3)
	swift.show()
	if look.dot((point-eye).normalized())>.67 or _age>0.:
		hint = "SONG_FLY"
		focus = point
	if pressed and look.dot((swift.position-eye).normalized())>.988 and not _player.song_override():
		_depart()
