extends Node3D

const Art := preload("hidden_places.gd")
const Paint := preload("wind_game_art.gd")
const Life := preload("succession.gd")
const ControlWind := preload("res://systems/interaction/interaction_system.gd")
const Sounds := preload("close_sounds.gd")
const Country := preload("../flight/hill_country.gd")
enum Site { POST, POOL, CAVE }
const Keys := ["LOST_POST","LOST_POOL","LOST_CAVE"]
const Calls := [Sounds.Kind.PAPER_WIND,Sounds.Kind.REEDS,Sounds.Kind.LAP]
const Beach := Vector2(0,27)
const Mouth := .87
const Foyer := 3.6
var new_loop := false
var homes: Array[Node3D] = []
var guests: Array[Node3D] = []
var gifts: Array[Node3D] = []
var found := {}
var hint := ""
var visitor := -1
var _life: Life
var _wind: ControlWind.WindSystem
var _note: Callable
var _random := RandomNumberGenerator.new()
var _doors: Array[Node3D] = []
var _gleam: Array[Node3D] = []
var _whirl: Node3D
var _last_bloom := -1
var _search := .0
var _intercept := false
var _previous_eye := Vector3.ZERO
var _drift := Vector3.ZERO
var _age := .0
var _last_seed := -100.
var _last_hour := -100.
var _serial := 0
var _local := -1
var _scan := .0
var _sound_at := .0
var _guest_age := .0
var _next := .0
var _start := Vector3.ZERO
var _phase := .0
var _path := .0
var _moving := .0
var _fright := .0
var _shells := Vector2.ZERO
var _rest := .0
var _open := .0
var _free := true


func setup(life: Life,note: Callable) -> void:
	_life = life
	_wind = life.system.field
	_note = note
	_random.randomize()
	var z := 80.
	var arm := life.land.channel(z,life.land.FORKS[1])
	for i in Keys.size():
		var root := Node3D.new()
		root.name = Keys[i]
		add_child(root)
		homes.append(root)
		match i:
			Site.POST:
				root.position = life.outings.paths.ground(Vector2(-26.,-26.))
				root.rotation.y = .49
				gifts.append(Art.post(root))
				guests.append(Art.paper(self))
			Site.POOL:
				root.position = Vector3(arm.x,life.land.waterline(z),z)
				gifts.append(Art.pool(root))
				var swarm := Art.spiral(self,9,Paint.Gold)
				Art.spiral(swarm,6,Paint.Silk)
				guests.append(swarm)
			Site.CAVE:
				root.position = _beach(Mouth,26.)
				root.position.y = Country.SEA
				root.rotation.y = PI*.5-Mouth
				gifts.append(Art.cave(root))
				guests.append(Art.crab(self))
				for side: int in [-1,1]:
					var p := Vector3(side*1.26,.56,0)
					var s := Art.S.new()
					s.rod(Vector3.DOWN*1.18,Vector3.ZERO,.19,Art.Stone,1.61,7)
					s.oval(Vector3.ZERO,Vector3(.29,.17,.34),Art.Shell)
					_doors.append(Paint.painted(s,root,p))
					var light := Art.S.new()
					light.oval(Vector3.ZERO,Vector3.ONE*.145,Art.Foam,0,8)
					_gleam.append(light.place(root,p+Vector3.UP*.19,Art.glow(Art.Foam)))
		guests[i].hide()
		gifts[i].hide()
	for gleam in _gleam: gleam.hide()
	_whirl = Art.spiral(self,17,Art.Shell)
	_whirl.hide()
	var seed := Art.S.new()
	seed.oval(Vector3.ZERO,Vector3.ONE*.088,Paint.Gold,0.,7)
	seed.place(_whirl,Vector3.ZERO,Art.glow(Paint.Gold))
	life.system.dispersing.connect(_scatter)


func _beach(angle: float,radius: float) -> Vector3:
	var q := Beach+Vector2(sin(angle),-cos(angle))*radius
	var p: Vector2 = Country.Isles.CENTRES[Country.Isles.Isle.MOON]+q
	return Vector3(p.x,Country.SEA+maxf(0.,Country.Isles.sand(q)),p.y)


func snapshot() -> Dictionary:
	return {"found":found.duplicate(),"seed":_last_seed,"bloom_day":_last_bloom,"rng":_random.state}


func restore(data: Dictionary) -> void:
	if not _life: return
	_cancel()
	found.clear()
	var discoveries: Dictionary = data.get("found",{})
	for i in Keys.size():
		if discoveries.has(Keys[i]): found[Keys[i]] = discoveries[Keys[i]]
		gifts[i].visible = found.has(Keys[i])
		gifts[i].scale = Vector3.ONE
	_last_seed = data.get("seed",-100.)
	for gleam in _gleam: gleam.visible = found.has(Keys[Site.CAVE])
	_last_bloom = data.get("bloom_day",-1)
	if data.has("rng"): _random.state = data.rng
	_search = .0
	_last_hour = -100.
	_whirl.hide()
	_scan = .0
	_next = .0
	_sound_at = .0
	_local = -1
	_serial = _wind.eddy_serial


func _cancel() -> void:
	if visitor>=0: guests[visitor].hide()
	for j in _gleam.size(): _gleam[j].visible = found.has(Keys[Site.CAVE])
	if _local>=0: gifts[_local].scale = Vector3.ONE
	visitor = -1
	_rest = .0
	_shells = Vector2.ZERO
	_open = .0
	hint = ""


func _call(i: int,p: Vector3) -> void:
	if _wind.elapsed<_sound_at: return
	_sound_at = _wind.elapsed+3.6
	_life.habits.sound.hit(p,Calls[i],.51)


func _clear(p: Vector3,q: Vector3) -> bool:
	if p.is_equal_approx(q): return true
	var ray := PhysicsRayQueryParameters3D.create(p,q,1)
	ray.hit_back_faces = true
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _invite(i: int,eye: Vector3,hour: float) -> void:
	if _wind.elapsed<_next or found.has(Keys[i]): return
	var day := fposmod(hour,24.)
	var rain := _wind.climate.rainfall(eye)
	var dest := homes[i].global_position
	var offset := eye-dest
	if offset.length()<5. or absf(offset.y)>10.: return
	var gust := _wind.climate.flow(eye)+_wind.breeze
	_phase = _random.randf_range(.0,TAU)
	match i:
		Site.POST:
			if rain>.46 or day<6. or day>19.8 or eye.x> -10. or eye.z> -5.: return
			var near := eye.lerp(dest,.22)+gust.slide(Vector3.UP).limit_length(2.)+Vector3.RIGHT*sin(_phase)
			_start = _life.outings.paths.ground(Vector2(near.x,near.z))
			_start.y = maxf(_start.y+1.3,minf(eye.y,_start.y+3.))
			if _life.land.water_distance(_start)<.0 or not _clear(eye,_start): return
		Site.POOL:
			if rain>.68 or _wind.climate.frost>.68: return
			var z := clampf(eye.z+3.*sin(_phase),44.,99.)
			var arm := _life.land.channel(z,_life.land.FORKS[1])
			_start = Vector3(arm.x+arm.y*.48*cos(_phase),_life.land.waterline(z)+1.23,z)
			if eye.distance_squared_to(_start)>17.*17.: return
		Site.CAVE:
			if sin(hour*TAU/12.4)>.57: return
			var q := Vector2(eye.x,eye.z)-Country.Isles.CENTRES[Country.Isles.Isle.MOON]-Beach
			_start = Vector3(clampf(atan2(q.x,-q.y)+sin(_phase)*.15,-.18,.61),27.6+cos(_phase),0.)
			if eye.distance_squared_to(_beach(_start.x,_start.y))>15.*15.: return
	visitor = i
	_next = _wind.elapsed+_random.randf_range(2.2,4.1)
	_guest_age = .0
	_path = .0
	_moving = .0
	_fright = .0
	var guest := guests[i]
	guest.position = _beach(_start.x,_start.y) if i==Site.CAVE else _start
	guest.scale = Vector3.ONE*.01
	guest.show()


func _guide(dt: float,eye: Vector3) -> void:
	var guest := guests[visitor]
	var pos := guest.global_position
	var dest := homes[visitor].global_position
	var d := eye.distance_to(pos)
	_guest_age += dt
	if _guest_age>55. or d>24.:
		_next = _wind.elapsed+8.
		_cancel()
		return
	var t := _phase+_guest_age
	var old := guest.position
	guest.scale = Vector3.ONE*maxf(.01,smoothstep(.0,.54,_guest_age))
	var puff := _wind.count>_wind.swirl_count and _wind.player_wind(pos).length_squared()>.12
	_fright = maxf(0.,_fright-dt)
	_moving = maxf(0.,_moving-dt)
	if d<8.: _call(visitor,pos)
	match visitor:
		Site.POST:
			if puff: _moving = 2.4
			if d<6.: hint = "LOST_PAPER_FLY" if _moving>.0 else "LOST_PAPER_PUFF"
			if _moving>.0:
				_path = minf(1.,_path+dt*4.2/maxf(1.,_start.distance_to(dest)))
			var side := signf(homes[visitor].to_local(_start).z)
			var entry := homes[visitor].to_global(Vector3(0,1.28,3.6*side))
			var p := _start.lerp(entry,minf(1.,_path/.78))
			if _path>.78: p = entry.lerp(dest,(_path-.78)/.22)
			var cross := (_wind.climate.flow(p)+_wind.breeze).slide(Vector3.UP).limit_length(2.)
			var lift := sin(minf(1.,_path/.78)*PI)
			p += cross*lift*.68
			p.y = _life.outings.paths.ground(Vector2(p.x,p.z)).y+1.31+.11*sin(t*3.)+lift*1.22
			guest.position = p
			for j in 2: (guest.get_child(j) as Node3D).rotation.z = (1-2*j)*(.26+.48*sin(t*(15. if _moving>.0 else 5.)))
		Site.POOL:
			if puff or d<1.12: _fright = 1.32
			if d<8.: hint = "LOST_FRIGHT" if _fright>.0 else "LOST_SWARM"
			if d<7.5 and _fright<=.0:
				_path = minf(1.,_path+dt*3.12/maxf(1.,_start.distance_to(dest)))
			var z := lerpf(_start.z,dest.z,_path)
			var arm := _life.land.channel(z,_life.land.FORKS[1])
			var sway := .49*sin(t*1.57)+_start.x-_life.land.channel(_start.z,_life.land.FORKS[1]).x
			guest.position = Vector3(arm.x+clampf(sway,-arm.y*.72,arm.y*.72)*(1.-_path),_life.land.waterline(z)+1.14+.23*sin(t*2.)+.64*_fright,z)
			guest.rotation.y = t*1.56
			guest.scale *= .86+.38*_fright
			var small := guest.get_child(0) as Node3D
			small.rotation.y = -t*3.13
			small.position.y = .18*sin(t*3.)
		Site.CAVE:
			if puff or d<.93: _fright = 1.46
			if d<7.: hint = "LOST_FRIGHT" if _fright>.0 else "LOST_CRAB"
			if d<6.6 and _fright<=.0:
				_path = minf(1.,_path+dt*2.42/((_start.y)*(Mouth-_start.x)))
			guest.position = _beach(lerpf(_start.x,Mouth,_path),lerpf(_start.y,26.,_path))
			guest.position.y += .025+.034*absf(sin(t*13.))
			for j in 2: (guest.get_child(j) as Node3D).rotation.y = (.89 if _fright>.0 else .42*sin(t*14.))*(1-2*j)
	if visitor!=Site.POOL:
		var face := (guest.position-old).slide(Vector3.UP)
		if face.length_squared()<.000001: face = (dest-pos).slide(Vector3.UP)
		if not face.is_zero_approx(): guest.rotation.y = atan2(-face.x,-face.z)
	if _path>=.99:
		guest.hide()
		visitor = -1
		_next = _wind.elapsed+32.


func _solve(i: int,hour: float) -> void:
	found[Keys[i]] = hour
	_cancel()
	gifts[i].show()
	gifts[i].scale = Vector3.ONE*.06
	_open = 1.
	_life.habits.sound.hit(homes[i].global_position,Sounds.Kind.FOLD,.58)
	_note.call(Keys[i])
	if found.size()==Keys.size(): _note.call("LOST_ATLAS")


func _inside(dt: float,eye: Vector3,hour: float,loop: bool) -> void:
	var i := _local
	var home := homes[i]
	var q := home.to_local(eye)
	var hub := home.global_position+Vector3.UP*.82
	if found.has(Keys[i]):
		if _open>.0:
			_open = maxf(.0,_open-dt)
			gifts[i].scale = Vector3.ONE*(.06+.94*smoothstep(.0,1.,1.-_open))
		if q.length_squared()<144.: gifts[i].rotation.y = .08*sin(_wind.elapsed*2.)
		return
	if i==Site.CAVE:
		for j in 2:
			_shells[j] = maxf(.0,_shells[j]-dt)
			_gleam[j].visible = _shells[j]>.0
	if absf(q.x)>Foyer or absf(q.z)>Foyer or q.y>3.9:
		_rest = .0
		return
	var inside := absf(q.x)<1.62 and absf(q.z)<2.12 and q.y<2.12 and q.y>.0
	if not inside:
		_rest = .0
		hint = "LOST_ENTER"
		return
	match i:
		Site.POST:
			hint = "LOST_MAIL"
			var letter := home.to_global(Vector3(0,.94,.42))
			if _wind.player_wind(letter).length_squared()>.14 or loop and _wind.eddy_center.distance_squared_to(letter)<2.56:
				_solve(i,hour)
		Site.POOL:
			hint = "LOST_STILL"
			var quiet := q.y<1.54 and _wind.player.velocity.length_squared()<.36 and _wind.player_wind(eye).length_squared()<.04
			if quiet: _rest += dt
			else: _rest = .0
			if _rest>2.6 or loop and _wind.eddy_center.distance_squared_to(hub)<3.24:
				_solve(i,hour)
		Site.CAVE:
			hint = "LOST_SHELL"
			for j in 2:
				var p := _doors[j].global_position
				var air := _wind.player_wind(p)
				var aimed := air.length_squared()>.13 and air.normalized().dot(eye.direction_to(p))>.76
				if aimed or loop and _wind.eddy_center.distance_squared_to(p)<(_wind.eddy_radius+.48)**2:
					if _shells[j]<=.0: _life.habits.sound.hit(p,Sounds.Kind.BEAD,.41)
					_shells[j] = 5.
				_gleam[j].visible = _shells[j]>.0
				if _shells[j]>.0: hint = "LOST_OTHER"
			if minf(_shells.x,_shells.y)>.0: _solve(i,hour)


func _scatter(flow: ControlWind.Current,_drop: bool) -> void:
	if not _free: return
	var p := flow.center
	var hour := _life._now()
	var paper := false
	var spray := false
	var petals := 0
	var pages := _life.plants.get_node("Drawings") as Life.Parts
	var drops := _life.plants.get_node("Spray") as Life.Parts
	for part: Life.Parts.Part in _life.system._groups[flow]:
		if part.current!=flow: continue
		if petals<3 and part in _life.plants.petals.parts: petals += 1
		if _local==Site.POST and part in pages.parts: paper = true
		if _local==Site.POOL and part in drops.parts: spray = true
		if paper or spray or (petals>=3 and _local<0): break
	if (paper or spray) and not found.has(Keys[_local]):
		var point := homes[_local].global_position+Vector3.UP*(.94 if paper else .32)
		if p.distance_squared_to(point)<1.35 and _clear(p,point):
			_solve(_local,hour)
			return
	if _whirl.visible or hour-_last_seed<1. or petals<3: return
	if _life._soil(p).is_finite(): _lift(p)


func _lift(p: Vector3) -> void:
	_age = .0
	_intercept = false
	_previous_eye = _wind.player.global_position
	_whirl.position = p
	_whirl.scale = Vector3.ONE*.01
	_whirl.show()
	_drift = Vector3.RIGHT.rotated(Vector3.UP,_random.randf_range(0.,TAU))*.84


# An old flower can cast another seed on a dry evening wherever it took root.
func _evening(eye: Vector3,hour: float) -> void:
	var day := floori(hour/24.)
	if day==_last_bloom or hour-_last_seed<1. or _life.system.active: return
	var time := fposmod(hour,24.)
	if time<17. or time>=21. or _wind.climate.rainfall(eye)>.4: return
	var near := 12.*12.
	var pick := Vector3.INF
	for bloom in _life.plants.sprouts:
		if not bloom.luminous or bloom.age<3.2: continue
		var p := bloom.stem.head.global_position
		var d := p.distance_squared_to(eye)
		if d<near and d>4.:
			pick = p
			near = d
	if pick.is_finite() and _clear(eye,pick):
		_last_bloom = day
		_lift(pick+Vector3.UP*.28)


func _windfall(dt: float,eye: Vector3,hour: float,loop: bool) -> void:
	var p := _whirl.global_position
	_age += dt
	_whirl.scale = Vector3.ONE*maxf(.01,smoothstep(.0,.48,_age)*(1.-smoothstep(12.,13.,_age)))
	if _age>13. or p.distance_squared_to(eye)>28.*28.:
		_whirl.hide()
		return
	var air := _wind.climate.flow(p)+_wind.breeze+_wind.player_wind(p)
	_drift = _drift.lerp(air.slide(Vector3.UP).limit_length(3.)*.91,1.-exp(-dt*.84))
	var next := p+_drift*dt
	next.y = move_toward(p.y,_life.outings.paths.ground(Vector2(next.x,next.z)).y+1.42+.29*sin(_age*3.),dt*2.6)
	if _clear(p,next): _whirl.global_position = next
	else: _drift = -_drift
	_whirl.rotation.y += dt*4.9
	var approach := (eye-_previous_eye).dot(_previous_eye.direction_to(p))
	_previous_eye = eye
	if _age<.74: return
	hint = "LOST_SPIRAL"
	var caught := loop and _wind.eddy_center.distance_squared_to(p)<3.24
	if eye.distance_squared_to(p)>.84: _intercept = true
	elif _intercept and approach>dt*.1 and approach<dt*65.: caught = true
	if not caught or not _clear(eye,p): return
	var ground := _life._soil(p)
	if not ground.is_finite() or not _life.plants.sow_light(ground):
		hint = "LOST_SOIL"
		return
	_whirl.hide()
	_last_seed = hour
	_life.habits.sound.hit(ground,Sounds.Kind.LEAF,.58)
	_note.call("LOST_FLOWER")


func advance(dt: float,free: bool) -> void:
	var hour := _life._now()
	var eye := _wind.player.global_position
	var loop := _wind.eddy_serial!=_serial and _wind.eddy_time>.0 and _wind.eddy_teaches
	new_loop = loop
	_serial = _wind.eddy_serial
	_free = free
	hint = ""
	if absf(_last_hour-hour)>.14 or not free:
		if visitor>=0 or _local>=0: _cancel()
		_local = -1
		_whirl.hide()
		_scan = .0
		_next = .0
	_last_hour = hour
	if not free: return
	_search -= dt
	if _search<=.0:
		_search = 1.
		if not _whirl.visible and visitor<0: _evening(eye,hour)
	_scan -= dt
	if _scan<=.0:
		_scan = .28
		var nearest := -1
		var reach := 39.*39.
		for i in homes.size():
			var d := eye.distance_squared_to(homes[i].global_position)
			if d<reach:
				nearest = i
				reach = d
		if nearest!=_local:
			_cancel()
			_local = nearest
			_next = .0
		if _local>=0 and visitor<0 and not _whirl.visible: _invite(_local,eye,hour)
	if _local>=0:
		if visitor>=0: _guide(dt,eye)
		_inside(dt,eye,hour,loop)
	if _whirl.visible: _windfall(dt,eye,hour,loop)
