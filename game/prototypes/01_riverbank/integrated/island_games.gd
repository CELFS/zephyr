extends RefCounted

const Art := preload("island_art.gd")
const Isles := Art.Isles
const Isle := Isles.Isle
const Shape := Art.Shape
const Sounds := preload("close_sounds.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const Keys := ["ISLE_SURF","ISLE_TURTLE","ISLE_WATER"]
const Units := ["PLAY_SECONDS","PLAY_SECONDS","PLAY_MOVES"]
const Effects := [Sounds.Kind.LAP,Sounds.Kind.REEDS,Sounds.Kind.WET_STEP]
const LIFT := 5.
const CLEAR := 1.64
var mode := -1
var target := Vector3.INF
var hint := ""
var progress := 0
var total := 0
var meter := -1.
var result := 0
var sites: Array[Node3D] = []
var _keepsakes: Array[Node3D] = []
var _sound: Sounds
var _wind: Wind
var _props: Node3D
var _time := .0
var _started := false
var _previous_win := false
var _prev := Vector3.ZERO
var _sign := 1
var _charge := .0
var _gates: Array[Vector3] = []
var _logs: Array[Node3D] = []
var _turtles: Array[Node3D] = []
var _lane := .0
var _along := .0
var _hide := .0
var _drift := Vector3.ZERO
var _cleared := 0
var _levers: Array[Node3D] = []
var _streams: Array[Node3D] = []
var _buds: Array[Node3D] = []
var _switches := 0
var _beds := 0
var _moves := 0
var _quiet := .0
var _flow := .0


func setup(parent: Node3D,wind: Wind,sound: Sounds,terrain: StaticBody3D) -> void:
	_wind = wind
	_sound = sound
	for i in Keys.size():
		var base := Art.island(parent,terrain,i)
		sites.append(base)
		var gift := Node3D.new()
		base.add_child(gift)
		_keepsakes.append(gift)
		gift.hide()
		if i==Isle.OCHRE:
			for j in 4: Art.flowers(gift,j).visibility_range_end = 74.
		else:
			var s := Shape.new()
			var q := Vector2(9,-20) if i==Isle.GATES else Vector2(5,-9)
			var p := Art.point(q,Isles.height(i,q)-.8)
			s.rod(p,p+Vector3.UP*5.,.092,Art.WOOD,.65)
			for j in 3:
				var tip := p+Vector3.UP*(4.9-.81*j)
				s.triangle(tip,tip+Vector3(1.71,-.26,.31),tip-Vector3.UP*.65,[Art.RED,Art.MILK,Art.GOLD][j])
			s.place(gift).visibility_range_end = 152.


func detail(distance_m: float) -> void:
	for site in sites:
		var fringe := site.get_node("Fringe") as MeshInstance3D
		fringe.visibility_range_end = distance_m


func restore(wins: PackedInt32Array,offset: int) -> void:
	for i in _keepsakes.size(): _keepsakes[i].visible = wins[offset+i]>0


func nearby(eye: Vector3) -> int:
	if eye.z<400.: return -1
	var i := Isles.at(Vector2(eye.x,eye.z))
	return i if i>=0 and sites[i].global_position.distance_squared_to(eye)<52.*52. else -1


func stop() -> void:
	if mode>=0 and result==0: _keepsakes[mode].visible = _previous_win
	mode = -1
	_props = null
	_logs.clear()
	_turtles.clear()
	_gates.clear()
	_levers.clear()
	_streams.clear()
	_buds.clear()


func start(index: int,parent: Node3D,wins: int) -> void:
	mode = index
	_props = parent
	_props.global_position = sites[mode].global_position
	_previous_win = wins>0
	_keepsakes[mode].hide()
	_time = .0
	_started = false
	_prev = _wind.player.global_position
	progress = 0
	result = 0
	hint = Keys[mode]+"_HOW"
	meter = .0
	match mode:
		Isle.GATES:
			_sign = 1 if wins%2==0 else -1
			_charge = .0
			for q: Vector2 in Isles.GATES:
				_gates.append(_props.to_global(Art.point(q,3.4)))
			if _sign<0: _gates.reverse()
			total = _gates.size()
			target = _approach()
		Isle.MOON:
			_lane = [0.,1.6,-1.6][wins%3]
			_along = -13.
			_hide = .0
			_drift = Vector3.ZERO
			_cleared = 0
			for j in 3:
				var log := Shape.new()
				var edge := Vector3(.22,0,.86)
				log.rod(-edge,edge,.17,Art.WOOD,.72,9)
				log.rod(Vector3.ZERO,Vector3(-.48,.34,.14),.113,Art.WOOD,.39)
				log.rod(-edge,-edge*1.02,.139,Art.MILK,1.,9)
				log.rod(Vector3.UP*.066,Vector3.UP*.72,.024,Art.WOOD)
				log.triangle(Vector3.UP*.71,Vector3(-.39,.57,.06),Vector3.UP*.42,Art.GOLD)
				_logs.append(log.place(parent,_sand(_lane,-10.+j*4.)+Vector3.UP*.17))
				_turtles.append(Art.hatchling(parent))
			total = _logs.size()+1
			target = _logs[0].global_position
			_crawl(.0)
		Isle.OCHRE:
			_switches = (wins*5+2)%8
			_beds = 0
			_moves = 0
			_quiet = .0
			_flow = .0
			total = 4
			_channels()
			target = _levers[0].global_position


func advance(eye: Vector3,dt: float) -> void:
	if _started: _time += dt
	if eye.distance_squared_to(_props.global_position)>78.*78.:
		_props.hide()
		hint = "ISLE_FAR"
		if mode==Isle.GATES:
			_charge = .0
			target = _approach()
		meter = -1.
		_prev = eye
		return
	_props.show()
	match mode:
		Isle.GATES: _surf(eye,dt)
		Isle.MOON: _rescue(dt)
		Isle.OCHRE: _water(dt)
	_prev = eye
	if progress==total:
		result = _moves if mode==Isle.OCHRE else maxi(1,roundi(_time*10.))
		_keepsakes[mode].show()
		if mode==Isle.OCHRE: _props.hide()


func _approach() -> Vector3:
	var p := _gates[progress]-Vector3.BACK*12.*_sign
	p.x = _props.global_position.x+Isles.channel(p.z-_props.global_position.z)
	p.y = _props.global_position.y+1.2
	return p


func _surf(eye: Vector3,dt: float) -> void:
	var gate := _gates[progress]
	var before := (eye.z-gate.z)*_sign
	var step := (eye.z-_prev.z)*_sign
	var height := eye.y-_props.global_position.y
	var local := eye-_props.global_position
	var inside := absf(local.x-Isles.channel(local.z))<5.1
	var low := inside and before>=-22. and before<.0 and height>.0 and height<2.2
	if low and step>.0 and step<=dt*65.:
		_started = true
		if _charge<LIFT and _charge+step>=LIFT:
			(_wind.player as FlightPlayer).afterglow = Vector3.UP*1.95
			_sound.hit(eye,Sounds.Kind.LAP,.38)
		_charge = minf(LIFT,_charge+step)
	elif before>2. or not inside: _charge = .0
	meter = _charge/LIFT
	var ready := _charge>=LIFT
	target = gate if ready else _approach()
	if not ready and inside and before>=-15. and before< -LIFT+_charge:
		target.z = eye.z+4.*_sign
		target.x = _props.global_position.x+Isles.channel(target.z-_props.global_position.z)
	hint = "ISLE_RISE" if ready else "ISLE_SURF_HOW"
	if not ready and before<.0 and before>=-LIFT+_charge: hint = "ISLE_RETRY"
	if before>=.0:
		if ready and step>before and step<=dt*65.:
			var hit := eye.lerp(_prev,before/step)
			if absf(hit.x-gate.x)<3.93 and hit.y>=gate.y-1.2 and hit.y<=gate.y+1.7:
				progress += 1
				_sound.hit(gate,Sounds.Kind.EXHALE,.46)
				(_wind.player as FlightPlayer).afterglow = Vector3.BACK*3.*_sign
				_charge = .0
				if progress<total: target = _approach()
				return
		hint = "ISLE_RETRY" if _started else "ISLE_START"
		_charge = .0
		target = _approach()


func _sand(x: float,z: float) -> Vector3:
	return Vector3(x,maxf(.0,Isles.sand(Vector2(x,z))),z)


func _crawl(dt: float) -> void:
	var swimming := _along>=.0
	for j in _turtles.size():
		var kid := _turtles[j]
		var beat := _time*9.+j*2.
		var pos := _sand(_lane+.47*(j-1)+.054*sin(beat*.54),_along-.63*abs(j-1))
		pos.y += .016+.019*absf(sin(beat))
		kid.position = pos
		kid.scale.y = move_toward(kid.scale.y,.62 if _hide>.0 else 1.,dt*4.)
		for k in 2:
			var fin := kid.get_child(2*k) as Node3D
			fin.rotation.y = (.64 if _hide>.0 else (.54 if swimming else .37)*sin(beat))*(1-2*k)


func _rescue(dt: float) -> void:
	var front := _turtles[1].global_position
	_hide = maxf(.0,_hide-dt)
	if _wind.player_wind(front+Vector3.UP*.17).length_squared()>.38: _hide = .82
	hint = "ISLE_TURTLE_HOW"
	var limit := 3.
	for i in _logs.size():
		if _cleared&(1<<i): continue
		var item := _logs[i]
		var aim := item.global_position+Vector3.UP*.12
		var gust := _wind.player_wind(aim)
		if gust.length_squared()>.13:
			if absf(gust.x)<.37:
				hint = "ISLE_SIDE"
			else:
				_started = true
				_drift[i] = clampf(_drift[i]+gust.x*dt*5.,-4.3,4.3)
		var shift := _drift[i]*dt
		item.position.x += shift
		item.rotation.y += shift*.14
		item.position.y = _sand(item.position.x,item.position.z).y+.17
		_drift[i] = move_toward(_drift[i],.0,dt*3.1)
		var fraction := absf(item.position.x-_lane)/CLEAR
		if fraction>=1.:
			_sound.hit(item.global_position,Sounds.Kind.BOARD,.33)
			_cleared |= 1<<i
			progress += 1
		elif limit==3.:
			target = aim
			meter = fraction
			limit = item.position.z-1.65
	if progress==_logs.size():
		target = front
		meter = inverse_lerp(-13.,3.,_along)
		hint = "ISLE_SWIM"
	if _hide>.0: hint = "ISLE_STILL"
	elif _started: _along = move_toward(_along,limit,dt*1.46)
	_crawl(dt)
	if _along>=3.: progress = total


func _channels() -> void:
	for j in 3:
		var blade := Shape.new()
		blade.rod(Vector3.ZERO,Vector3.UP*1.15,.052,Art.WOOD)
		blade.box(Vector3(0,.82,0),Vector3(.86,.63,.1),Art.RED)
		for side: float in [-.066,.066]:
			blade.triangle(Vector3(-.39,.56,side),Vector3(.39,.82,side),Vector3(-.39,1.08,side),Art.GOLD)
		var lever := blade.place(_props,Art.FORKS[j])
		_levers.append(lever)
		for k in 2:
			var to: Vector3 = Art.FORKS[1+k] if j==0 else Art.bed((j-1)*2+k)
			var stream := Shape.new()
			var side: Vector3 = (to-Art.FORKS[j]).cross(Vector3.UP).normalized()*.154
			var a: Vector3 = Art.FORKS[j]+Vector3.UP*.05
			var b := to+Vector3.UP*.05
			stream.quad(a-side,a+side,b+side,b-side,Art.WATER)
			_streams.append(stream.place(_props))
	for j in 4:
		_buds.append(Art.flowers(_props,j))
		_buds[j].scale.y = .06
	_display()


func _display() -> void:
	var branch := _switches&1
	for j in 3:
		var right := (_switches>>j)&1
		_levers[j].rotation.y = PI if right==0 else .0
		for k in 2: _streams[j*2+k].visible = (j==0 or j==branch+1) and k==right


func _water(dt: float) -> void:
	var choice := -1
	var peak := .21
	for j in 3:
		var push := _wind.player_wind(_levers[j].global_position+Vector3.UP*.81).length_squared()
		if push>peak:
			choice = j
			peak = push
	if choice<0: _quiet += dt
	else:
		if _quiet>=.19:
			if choice==0 or choice==1+(_switches&1): _started = true
			_moves += 1
			_switches ^= 1<<choice
			_flow = .0
			_display()
			_sound.hit(_levers[choice].global_position,Sounds.Kind.BOARD,.4)
		_quiet = .0
	var branch := _switches&1
	var j := branch+1
	var pot := 2*branch+((_switches>>j)&1)
	var wet := (_beds>>pot)&1
	if _started and wet==0:
		_flow = minf(1.,_flow+dt*.92)
		_buds[pot].scale.y = .06+.94*_flow
		if _flow>=1.:
			_beds |= 1<<pot
			progress += 1
			_sound.hit(_buds[pot].global_position,Sounds.Kind.WET_STEP,.42)
	for k in _buds.size():
		if k!=pot and (_beds&(1<<k))==0: _buds[k].scale.y = move_toward(_buds[k].scale.y,.06,dt)
	meter = _flow
	var full := ((_beds>>(branch*2))&3)==3
	target = _levers[0 if full else j].global_position+Vector3.UP*.81
	hint = "ISLE_WATER_HOW" if not _started else ("ISLE_FILL" if wet==0 else "ISLE_SPLIT" if full else "ISLE_LOWER")
