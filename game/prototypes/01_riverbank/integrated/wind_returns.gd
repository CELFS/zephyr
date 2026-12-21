extends RefCounted

signal story_ready

const Life := preload("succession.gd")
const Days := preload("days_out.gd")
const Visit := preload("boat_visit.gd")
const Shapes := preload("shapes.gd")
const Stories := preload("workshop_stories.gd")
const Villages := preload("village_lanes.gd")
const Yards := preload("play_yards.gd")
const Paths := ["THREAD_SKETCH","THREAD_BOAT","THREAD_SEED","THREAD_COLORS","THREAD_SIGN","THREAD_WORKSHOP","THREAD_FAIR","THREAD_RELAY"]
const FAIR := 6
const Errands := preload("seasonal_errands.gd")
const WORKSHOP := 5
const SIGN := 4
const COLORS := 3
const BOAT := 1
const SEED := 2
const Flags := [
	{"stage":2,"key":"FLAG_SKETCH"},
	{"stage":2,"key":"FLAG_BOAT"},
	{"stage":1,"key":"FLAG_SEED"}
]
var flags: Dictionary[int,int] = {}
var ready_flag := -1
var painted := false
var colors: Array[int] = []
var _wheels: Dictionary[int,Yards.Yard] = {}
var _next_wheel := -1
const Notes := [["","THREAD_SEEN","THREAD_HUNG","THREAD_REPLY"],["","FIRST_SAIL","THREAD_LAUNCH","THREAD_WHEEL"],["","THREAD_ROOT","","THREAD_BLOOM"]]
const RELAY := FAIR+1
const GAMES := RELAY+1
var relay := preload("paper_relay.gd").new()
var games := preload("wind_games.gd").new()
var surprises := preload("unexpected.gd").new()
var letters := preload("wind_letters.gd").new()
var friends := preload("wind_friends.gd").new()
var selected := -1:
	set(value):
		if selected==GAMES and value!=GAMES: games.stop()
		selected = value
var stages := PackedInt32Array([0,0,0,0,0,0,0,0])
var target := Vector3.INF
var _life: Life
var _visit: Visit
var _note: Callable
var _portrait := PackedByteArray()
var _witness := -1
var _prints: Dictionary[Vector2i,PackedByteArray] = {}
var _remembered: Dictionary[int,int] = {}
var _garden_full := false
var _doors: Array[Vector2i] = []
var _sheets: Array[MeshInstance3D] = []
var _released := {}
var _flower := -1
var _birds: MeshInstance3D
var _gust := .0
var _next_pollen := .0
var _chime := .0
var _seed_site := Vector3.INF
var _search := 0.
var _seed_parts := {}
var _heads := {}
var _carrying := false
var _next_trick := .0
var _puffs_left := 0
var _puff: Life.Flow
var _pollen_hit := -INF


func setup(life: Life,visit: Visit,note: Callable) -> void:
	_life = life
	_visit = visit
	_note = note
	visit.get_parent().add_child(games)
	games.setup(visit.river,life.system,life.plants,life.habits.sound,note)
	games.walks.setup(games,life.outings.paths,life.system,life.habits.sound)
	games.weather.pools = life.pools
	games.weather.sound = life.habits.sound
	games.family.setup(life.play)
	life.add_child(surprises)
	surprises.setup(life,note)
	friends.setup(life,note)
	letters.setup(surprises)
	friends.petals_given.connect(letters.share)
	life.moves.find_walker = _near_walker
	life.company.sketched.connect(_seen)
	life.play.wheel_spun.connect(_spin)
	life.errands.changed.connect(note)
	life.habits.signs.changed.connect(note)
	life.habits.signs.stories.changed.connect(note)
	life.habits.signs.stories.prints.unfolded.connect(life.petals.wheel_petals)
	life.petals.garland_painted.connect(_painted)
	for y in life.play.courts:
		_wheels[y.room.route] = y
	relay.setup(life,_wheels,note)
	life.outings.home_arrival.connect(_arrived)
	life.system.dispersing.connect(_release)
	life.system.scattered.connect(_scatter)
	life.plants.rooted.connect(_rooted)
	visit.launched.connect(_launched)
	_birds = _folds().place(visit.yard,Vector3(2.47,1.61,4.16))
	_birds.visibility_range_end = 31.
	_birds.hide()


func journey_marks() -> Array[bool]:
	var returned := false
	for row: Dictionary in friends.records.values():
		if row.days>=2:
			returned = true
			break
	if not returned:
		for reply: Dictionary in letters.replies.values():
			if reply.open:
				returned = true
				break
	return [stages[0]>=3 or stages[BOAT]>=3 or stages[SEED]>=3,games.walks.has_ribbons(),returned]


func reset() -> void:
	selected = -1
	games.reset()
	surprises.restore({})
	friends.restore({})
	letters.restore({})
	relay.restore({})
	if _life: _life.moves.seek_until = .0
	stages.fill(0)
	for route in colors:
		_wheels[route].rotor.mesh = _wheels[route].paper
	colors.clear()
	for y in _wheels.values():
		y.invitation = ""
		y.flag.hide()
	flags.clear()
	painted = false
	ready_flag = -1
	if _life: _life.petals.wheel_inks.clear()
	_next_wheel = -1
	target = Vector3.INF
	_witness = -1
	_portrait = PackedByteArray()
	_doors.clear()
	_prints.clear()
	_remembered.clear()
	_garden_full = false
	for sheet in _sheets:
		sheet.hide()
		sheet.queue_free()
	_sheets.clear()
	_released.clear()
	_flower = -1
	_seed_site = Vector3.INF
	_search = .0
	_carrying = false
	_gust = .0
	_next_pollen = .0
	_next_trick = .0
	_puffs_left = 0
	_puff = null
	_pollen_hit = -INF
	_chime = .0
	if _birds: _birds.hide()


func _step(path: int,value: int) -> void:
	if value<=stages[path]: return
	stages[path] = value
	if stages[COLORS]==3 and ready_flag<0 and not flags.has(path) and value>=Flags[path].stage:
		_invitations()
		if selected!=COLORS: story_ready.emit()
	var entry: String = Notes[path][value]
	if not entry.is_empty(): _note.call(entry)
	if stages.slice(0,Notes.size()).count(3)==Notes.size(): _note.call("THREAD_ALBUM")


func _dyes() -> Array[Color]:
	var dyes: Array[Color] = []
	for route in colors: dyes.append(Yards.SITES[route][2])
	return dyes


func _painted() -> void:
	if painted: return
	painted = true
	_note.call("FLAG_RIVER")


func _invitations(preferred := -1) -> void:
	_next_wheel = -1
	ready_flag = -1
	for i in Flags.size():
		if stages[i]>=Flags[i].stage and not flags.has(i):
			if ready_flag<0 or preferred==i: ready_flag = i
	var request := "FLAG_INVITE" if ready_flag<0 else str(Flags[ready_flag].key)
	for route in _wheels:
		_wheels[route].invitation = "" if route in colors or flags.find_key(route)!=null else request
	if flags.size()==Flags.size():
		var palette := PackedColorArray(_dyes())
		for route in flags.values(): palette.append(Yards.SITES[route][2])
		_life.petals.wheel_inks = palette


func _hang_flag(motif: int,route: int) -> void:
	flags[motif] = route
	var y := _wheels[route]
	y.flag.mesh = Yards.Art.story_flag(motif,Yards.SITES[route][2])
	y.flag.rotation.x = .0
	y.flag.show()


func flag_hint() -> String:
	if flags.size()==Flags.size(): return "FLAG_FINISHED" if painted else "FLAG_PAINT"
	if ready_flag>=0: return str(Flags[ready_flag].key)
	for i in Flags.size():
		if not flags.has(i): return str(Flags[i].key)+"_FIND"
	return ""


func _spin(route: int) -> void:
	relay.spin(route)
	var y := _wheels[route]
	var p := y.rotor.global_position
	if colors.size()<3:
		if route in colors: return
		colors.append(route)
		_next_wheel = -1
		stages[COLORS] = 2 if colors.size()==3 else 1
		_note.call(["THREAD_FIRST_DYE","THREAD_SECOND_DYE","THREAD_RETURN_DYE"][colors.size()-1])
	elif route==colors[0]:
		var dyes := _dyes()
		if stages[COLORS]<3:
			stages[COLORS] = 3
			y.rotor.mesh = Yards.Art.pinwheel(dyes)
			_invitations()
			_note.call("THREAD_THREE_DYES")
		_life.petals.wheel_petals(p,dyes)
	elif stages[COLORS]==3 and route not in colors:
		if flags.find_key(route)==null:
			if ready_flag<0: return
			_hang_flag(ready_flag,route)
			_note.call(Flags[ready_flag].key)
			_invitations()
			if flags.size()==Flags.size(): _note.call("FLAG_GARLAND")
		_life.petals.wheel_petals(p,_dyes())
	else: return
	_life.habits.sound.hit(p,_life.habits.sound.Kind.FOLD,.32)


func _wheel_target(eye: Vector3) -> Vector3:
	if stages[COLORS]==3 and ready_flag<0:
		if flags.size()!=Flags.size() or painted: return Vector3.INF
		var valley := _life.outings.paths.land
		if valley.water_distance(eye)<-1.: return Vector3.INF
		var z := clampf(eye.z,-244.,151.)
		return Vector3(valley.stream_x(z),valley.waterline(z)+.34,z)
	if colors.size()==3 and stages[COLORS]<3: return _wheels[colors[0]].rotor.global_position
	# Keep a steady bearing until another unvisited wheel comes into view.
	var best := INF if _next_wheel<0 else 35.*35.
	for route in _wheels:
		if route in colors or flags.find_key(route)!=null: continue
		var gap := eye.distance_squared_to(_wheels[route].rotor.global_position)
		if gap<best:
			best = gap
			_next_wheel = route
	return _wheels[_next_wheel].rotor.global_position if _next_wheel>=0 else Vector3.INF


func wheel_place() -> String:
	if stages[COLORS]==3 and ready_flag<0: return "FLAG_HEADING"
	var route := colors[0] if colors.size()==3 and stages[COLORS]<3 else _next_wheel
	if route<0: return Paths[COLORS]
	if route>=Villages.FIRST: return "TITLE_"+str(Villages.PLACES[route-Villages.FIRST].key)
	return "THREAD_RIVER" if route==0 else "THREAD_COAST"


func palette() -> PackedColorArray:
	return _life.petals.wheel_inks


func wheel_color(i: int) -> Color:
	return Yards.SITES[colors[i]][2]


func _seen(a: Days.Local) -> void:
	_remembered[a.id] = hash(a.print_data)
	if _witness>=0: return
	_witness = a.id
	_portrait = a.print_data
	_step(0,1)


# A sketch may travel through a friend before the original observer gets home.
func _arrived(a: Days.Local,r: Days.Hearths.Room,_hour: float) -> void:
	if _portrait.is_empty() or r!=a.room: return
	var first := a.id==_witness and _sheets.is_empty()
	var data := _portrait if first else a.print_data
	if data.is_empty(): return
	if data!=_portrait and not _remembered.values().has(hash(data)): return
	var copied := _prints.values().has(data)
	var door := Vector2i(r.route,r.door)
	if _prints.has(door) and _prints[door]==data: return
	_hang(r,data)
	_step(0,2)
	if copied: _note.call("THREAD_NEIGHBOUR")


func _hang(r: Days.Hearths.Room,data: PackedByteArray) -> void:
	var door := Vector2i(r.route,r.door)
	var slot := _doors.find(door)
	if slot<0:
		var sheet := _life.home._cloth(r.root,Vector3(r.width*.59,1.79,2.28),Vector2(.78,.468))
		sheet.visibility_range_end = 42.
		slot = _sheets.size()
		_doors.append(door)
		_sheets.append(sheet)
	_prints[door] = data
	var texture := ImageTexture.create_from_image(Image.create_from_data(160,96,false,Image.FORMAT_RGB8,data))
	var mat := ShaderMaterial.new()
	mat.shader = preload("loom_linen.gdshader")
	mat.set_shader_parameter("print_map",texture)
	mat.set_shader_parameter("fibres",preload("grain.tres"))
	mat.set_shader_parameter("phase",r.route*.51+r.door)
	_sheets[slot].material_override = mat


func _launched() -> void:
	_step(1,2)


func _release(flow: Life.Interaction.Current,_drop: bool) -> void:
	if _flower>=0: return
	for part: Life.Parts.Part in _life.system._groups[flow]: _scatter(part)


func _scatter(part: Life.Parts.Part) -> void:
	if _flower<0 and (_seed_parts.has(part) or (_seed_parts.is_empty() and part in _life.plants.seeds.parts)):
		_released[part] = _life.system.field.elapsed+42.


func _rooted(part: Life.Parts.Part,index: int) -> void:
	if _flower>=0 or _released.get(part,-1.)<_life.system.field.elapsed: return
	_flower = index
	_released.clear()
	_step(2,1)


func _folds() -> Shapes:
	var s := Shapes.new()
	for side: float in [-1.,1.]:
		var at := Vector3(.23*side,-.19+.053*side,.018)
		s.rod(Vector3.ZERO,at,.004,Color("b97739"),1.,4)
		var paper := Color("ffe7ac") if side>0 else Color("8bd7c8")
		for k: float in [-1.,1.]:
			var tip := at+Vector3(.13*k,.082,.0)
			s.triangle(at,tip,at+Vector3(.055*k,.012,.067),paper)
			s.triangle(at,at+Vector3(.055*k,.012,.067),at+Vector3(0,-.041,.058),paper.darkened(.22))
		s.triangle(at,at+Vector3(.0,.051,-.102),at+Vector3(.025,.004,-.047),paper)
	return s


func _near_walker(eye: Vector3) -> Vector3:
	var best := INF
	var result := Vector3.INF
	for a in _life.outings.people:
		if a.pause>.0 or not _life.company._available(a): continue
		if _life.outings._clock-a.heart.last_line<.56 or a.social.quiet_until>_life.outings._clock: continue
		var distance := eye.distance_squared_to(a.body.position)
		if distance<best:
			best = distance
			result = a.body.position+Vector3.UP*1.42
	return result


func carries_seed(flow: Life.Interaction.Current) -> bool:
	if not flow: return false
	for part in _life.system._groups[flow]:
		if _seed_parts.has(part): return true
	return false


func nearby_seed(eye: Vector3) -> Vector3:
	_carrying = carries_seed(_life.system.active)
	if _carrying: return Vector3.INF
	if _search>_life.system.field.elapsed: return _seed_site
	_search = _life.system.field.elapsed+.86
	_seed_site = Vector3.INF
	var best := INF
	for head: Node3D in _heads:
		var p := head.global_position
		var distance := p.distance_squared_to(eye)
		if distance>=best: continue
		for seed: Life.Parts.Part in _heads[head]:
			if seed.state==Life.Parts.State.ATTACHED and not seed.dormant:
				_seed_site = p
				best = distance
				break
	return _seed_site


func errands() -> Errands:
	return _life.errands


func workshops() -> Stories:
	return _life.habits.signs.stories


func workshop_step(i: int) -> int:
	return _life.habits.signs.stories.progress[i]


func hint() -> String:
	if selected<0: return ""
	if selected==GAMES: return games.hint
	if selected==FAIR: return _life.errands.hint()
	if selected==WORKSHOP: return _life.habits.signs.workshop_hint()
	if selected==SIGN: return _life.habits.signs.hint()
	if selected==COLORS:
		if stages[COLORS]==3: return flag_hint()
		if colors.size()<3 and target.is_finite() and target.distance_squared_to(_life.system.field.player.position)<100.:
			return "THREAD_AIM"
		if colors.size()==2: return "THREAD_ONE_MORE"
	if selected==0 and stages[0]==0:
		if _life.system.active and not _life.system.active.design.is_empty():
			return "THREAD_SHOW" if target.is_finite() else "THREAD_QUIET"
		return "THREAD_MAKE"
	if selected==1 and stages[1]==1 and _visit.stage==Visit.Stage.WAIT:
		return "THREAD_LATE" if _visit.yard.land.daylight.night>=.55 else "THREAD_BUSY"
	if selected==2 and stages[2]==0:
		if _garden_full: return "THREAD_FULL"
		if _carrying: return "THREAD_SOW"
		if _life.system.active: return "THREAD_WRONG"
		if not target.is_finite(): return "THREAD_WAIT"
	return Paths[selected]+"_"+str(stages[selected])


func _blowing(eye: Vector3,at: Vector3) -> bool:
	return eye.distance_squared_to(at)<100. and _life.system.field.exposed(at).length_squared()>.0625


# Let drawings stir the same field used by the wheel, boat, seed heads and cloth.
func _tricks(eye: Vector3,time: float) -> void:
	if time<_next_trick: return
	var field := _life.system.field
	if _puffs_left>0 and not field.currents.has(_puff):
		_puffs_left = 0
		_puff = null
	for flow in field.currents:
		if flow.releasing or flow.style not in ["PUFF","STARTLE"]: continue
		if _puffs_left>0 and flow!=_puff: continue
		if _puffs_left==0 and time<flow.next_trick: continue
		if eye.distance_squared_to(flow.center)>144. or flow.breath.companion.mood in ["SLEEP","RAIN"]: continue
		var direction := -flow._orientation.z
		if flow.style=="PUFF":
			var best := 2.8*2.8
			var target := Vector3.INF
			var chosen := -1
			for j in _life.plants.sprouts.size():
				var bloom := _life.plants.sprouts[j]
				if bloom.age<3.2: continue
				var tip := bloom.stem.pivot.to_global(Vector3.UP*bloom.stem.length)
				var gap := tip.distance_squared_to(flow.center)
				if (gap<best or (j==_flower and gap<7.84)) and _life.company._clear_path(flow.center,tip):
					best = gap
					target = tip
					chosen = j
					if j==_flower: break
			if target.is_finite():
				if best>.01: direction = flow.center.direction_to(target)
				if _puffs_left==0:
					_puff = flow
					_puffs_left = 3
				if chosen==_flower:
					_pollen_hit = time
		else:
			if sin(flow._pulse*3.)<.62: continue
			direction = (direction+Vector3.UP*.52).normalized()
		field.emit_gust(flow.center,direction,3.8,2.2)
		flow.next_trick = time+2.1
		_puffs_left = maxi(0,_puffs_left-1)
		_next_trick = time+(.16 if _puffs_left>0 else .42)
		if _puffs_left==0: _puff = null
		return
	_puffs_left = 0
	_puff = null


func advance(dt: float,eye: Vector3) -> void:
	if _seed_parts.is_empty() and _life.plants._planted:
		for seed in _life.plants.seeds.parts:
			_seed_parts[seed] = true
			if not _heads.has(seed.carrier): _heads[seed.carrier] = []
			_heads[seed.carrier].append(seed)
	var field := _life.system.field
	var t := field.elapsed
	_tricks(eye,t)
	relay.advance(dt,eye,selected==RELAY or (selected<0 and friends.pinned<0 and friends.active<0))
	stages[RELAY] = relay.replies.size()
	target = _wheel_target(eye) if selected==COLORS else Vector3.INF
	if selected==RELAY: target = relay.target(eye)
	if selected==GAMES: target = games.target
	stages[SIGN] = _life.habits.signs.stage
	stages[WORKSHOP] = _life.habits.signs.stories.printed_count()
	stages[FAIR] = 4-_life.errands.thanks.count(0)
	if selected==FAIR: target = _life.errands.target()
	if selected==WORKSHOP: target = _life.habits.signs.workshop_target(eye)
	if selected==SIGN: target = _life.habits.signs.target()
	if stages[0]>=2 and not _sheets.is_empty():
		var nearest := INF
		for sheet in _sheets:
			var p := sheet.global_position
			var gap := eye.distance_squared_to(p)
			if gap<nearest and selected==0:
				nearest = gap
				target = p
			if gap>1764.: continue
			var answering := _blowing(eye,p)
			if answering:
				_step(0,3)
				if t>=_chime:
					_life.habits.sound.hit(p,_life.habits.sound.Kind.CLOTH,.34)
					_chime = t+1.4
			var mat := sheet.material_override as ShaderMaterial
			mat.set_shader_parameter("gust",.61 if answering else .05)
			var tilt := .47 if answering else .055+.044*minf(field.breeze.length(),1.4)
			var angle := lerpf(PI*.5-sheet.rotation.x,tilt*(1.+.38*sin(t*4.+p.x)),.56)
			sheet.rotation.x = PI*.5-angle
			# Keep the sleeve fixed along the lintel while the lower edge lifts.
			sheet.position.y = 2.024-.234*cos(angle)
			sheet.position.z = 2.28+.234*sin(angle)
	elif selected==0:
		if _witness>=0: target = _life.outings.people[_witness].body.position+Vector3.UP
		elif _life.system.active and not _life.system.active.design.is_empty(): target = _near_walker(eye)
	if _visit.cleared_bend or _visit.stage!=Visit.Stage.WAIT: _step(1,1)
	var wheel := _visit.yard.rotor
	if stages[BOAT]==2 and eye.distance_squared_to(wheel.global_position)<100. and field.player_wind(wheel.global_position).length_squared()>.0625:
		_step(1,3)
		_birds.show()
		_life.habits.sound.hit(wheel.global_position,_life.habits.sound.Kind.FOLD,.33)
		if _visit._child.global_position.distance_squared_to(wheel.global_position)<36.: _visit.greeting = 1.8
	if _birds.visible and eye.distance_squared_to(wheel.global_position)<1024.:
		_birds.rotation.y = wheel.rotation.z*.42
		_birds.rotation.x = .12*sin(t*2.8)
	if selected==1:
		target = _visit.river.boat.global_position if stages[1]==0 else (_visit._child.global_position+Vector3.UP if stages[1]==1 else wheel.global_position)
	if _flower>=0:
		var bloom := _life.plants.sprouts[_flower]
		var head := bloom.stem.pivot.to_global(Vector3.UP*bloom.stem.length)
		if selected==2: target = head
		if bloom.age>=3.2:
			_step(2,2)
			if _life.outings._clock>=_next_pollen and _blowing(eye,head):
				_gust += dt
				if _gust>=.36:
					_next_pollen = _life.outings._clock+6.
					_gust = .0
					_life.petals.lift_pollen(head,field.exposed(head))
					if _life.plants.sprouts.size()<_life.plants.GARDEN_SIZE:
						_life.plants._spread(bloom.stem.pivot.position)
					_step(2,3)
					if t-_pollen_hit<.54: _note.call("SEED_BREATH")
			else: _gust = .0
	elif selected==2:
		_garden_full = _life.plants.sprouts.size()>=_life.plants.GARDEN_SIZE
		if _garden_full:
			var distance := INF
			var index := -1
			for i in _life.plants.sprouts.size():
				var flower := _life.plants.sprouts[i]
				if flower.age<3.2: continue
				var p := flower.stem.pivot.to_global(Vector3.UP*flower.stem.length)
				if p.distance_squared_to(eye)<distance:
					distance = p.distance_squared_to(eye)
					target = p
					index = i
			if index>=0 and _blowing(eye,target):
				_flower = index
				_step(2,2)
		else: target = nearby_seed(eye)


func snapshot() -> Dictionary:
	# The same cloth can hang in several homes. Store the image only once.
	var album: Array[PackedByteArray] = []
	var slots := {}
	var rows := []
	for door in _doors:
		var print_data := _prints[door]
		var key := hash(print_data)
		if not slots.has(key):
			slots[key] = album.size()
			album.append(print_data.compress(FileAccess.COMPRESSION_DEFLATE))
		rows.append([door,slots[key]])
	return {"selected":-1 if selected==GAMES else selected,"games":games.snapshot(),"surprises":surprises.snapshot(),"relay":relay.snapshot(),"letters":letters.snapshot(),"friends":friends.snapshot(),"flags":flags.duplicate(),"ready_flag":ready_flag,"colors":colors.duplicate(),"stages":stages.duplicate(),"witness":_witness,"print":_portrait,"remembered":_remembered,"album":album,"sheets":rows,"flower":_flower,"pollen":_next_pollen}


func restore(data: Dictionary,notes: Array[String]) -> void:
	reset()
	games.restore(data.get("games",{}))
	surprises.restore(data.get("surprises",{}))
	letters.restore(data.get("letters",{}))
	friends.restore(data.get("friends",{}))
	relay.restore(data.get("relay",{}))
	stages[RELAY] = relay.replies.size()
	selected = clampi(data.get("selected",-1),-1,Paths.size()-1)
	var saved: PackedInt32Array = data.get("stages",PackedInt32Array([0,2 if notes.has("PAPER") else 0,0]))
	for i in mini(Notes.size(),saved.size()): stages[i] = saved[i]
	for route: int in data.get("colors",[]):
		if _wheels.has(route) and route not in colors: colors.append(route)
		if colors.size()==3: break
	if colors.size()==3:
		stages[COLORS] = 2
		if saved.size()>COLORS and saved[COLORS]==3:
			stages[COLORS] = 3
			_wheels[colors[0]].rotor.mesh = Yards.Art.pinwheel(_dyes())
			var hung: Dictionary = data.get("flags",{})
			for motif: int in hung:
				var route: int = hung[motif]
				if motif<0 or motif>=Flags.size() or stages[motif]<Flags[motif].stage: continue
				if _wheels.has(route) and route not in colors and flags.find_key(route)==null: _hang_flag(motif,route)
			_invitations(data.get("ready_flag",-1))
			painted = flags.size()==Flags.size() and notes.has("FLAG_RIVER")
	elif not colors.is_empty(): stages[COLORS] = 1
	stages[SIGN] = _life.habits.signs.stage
	stages[WORKSHOP] = _life.habits.signs.stories.printed_count()
	stages[FAIR] = 4-_life.errands.thanks.count(0)
	if stages[BOAT]>0:
		_visit.cleared_bend = true
		if stages[BOAT]>=2:
			_visit.stage = Visit.Stage.HOME
			_visit._paper.hide()
	_witness = data.get("witness",-1)
	_portrait = data.get("print",PackedByteArray())
	_flower = data.get("flower",-1)
	_next_pollen = data.get("pollen",.0)
	_remembered.assign(data.get("remembered",{}))
	var album: Array[PackedByteArray] = []
	for zipped: PackedByteArray in data.get("album",[]):
		album.append(zipped.decompress(160*96*3,FileAccess.COMPRESSION_DEFLATE))
	for row: Array in data.get("sheets",[]):
		for r in _life.outings.hearths.rooms:
			if Vector2i(r.route,r.door)==row[0]:
				_hang(r,album[row[1]])
				break
	_birds.visible = stages[1]==3
