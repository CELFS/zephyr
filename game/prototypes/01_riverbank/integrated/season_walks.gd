extends RefCounted

const Art := preload("season_walk_art.gd")
const Paths := preload("footpaths.gd")
const Garden := preload("garden_craft.gd")
const System := preload("res://systems/interaction/interaction_system.gd")
const Year := preload("res://systems/wind/almanac.gd")
const Sound := preload("close_sounds.gd")
const Paint := preload("surfaces.gd")
enum Region { FOREST, GORGE, MARSH, COAST }
const Keys := ["WALK_FOREST","WALK_GORGE","WALK_MARSH","WALK_COAST"]
const Units := ["PLAY_SECONDS","PLAY_MOVES","PLAY_SECONDS","PLAY_MOVES"]
const Sounds := [Sound.Kind.LEAF,Sound.Kind.BOARD,Sound.Kind.REEDS,Sound.Kind.LAP]
const Quarters := [
	{"drift":.82,"echo":3,"watch":1.35,"wave":5.6},
	{"drift":1.,"echo":4,"watch":1.6,"wave":6.4},
	{"drift":1.32,"echo":5,"watch":1.2,"wave":4.9},
	{"drift":.68,"echo":4,"watch":1.9,"wave":5.2}
]
var sites: Array[PackedVector3Array] = []
var stamps: Dictionary[String,Vector4i] = {}
var cycle := -1
var _visited := 0
var _colors := Vector4i.ZERO
var _ties: Array[Node3D] = []
var carried := false
var region := -1
var started_turn := -1
var season := 0
var target := Vector3.INF
var progress := 0
var total := 0
var hint := ""
var meter := -1.
var result := 0
var elapsed := .0
var _control: System
var _paths: Paths
var _sound: Sound
var _pieces: Array[Node3D] = []
var _order := PackedInt32Array()
var _timer := .0
var _gap := .0
var _quiet := .0
var _moves := 0
var _active := false
var _started := false
var _velocity := Vector3.ZERO
var _glow: StandardMaterial3D
var _replay := .0
var _flash := -1
var _foam: MeshInstance3D
var _bird: Node3D
var _from := Vector3.ZERO
var _scan := .0
var _visible := false


func setup(parent: Node3D,paths: Paths,control: System,sound: Sound) -> void:
	_paths = paths
	_control = control
	_sound = sound
	var land := paths.land
	var fold: Dictionary = Paths.Country.FOLDS[0]
	for r in Keys.size():
		var shape := Art.Shapes.new()
		var marks := PackedVector3Array()
		for j in 3:
			var tip: Vector3
			match r:
				Region.FOREST:
					var root := paths.ground(Vector2(-58.-6.*j,18.+3.*j))
					tip = root+Vector3(.67,2.16+.26*j,.38)
					Art.branch(shape,root,tip)
				Region.GORGE:
					var p: Vector2 = fold.at+Vector2(2.+j*4.,21.).rotated(-fold.bearing)
					var root := paths.ground(p)
					tip = root+Vector3.UP*2.08
					Art.cairn(shape,root,tip,j)
				Region.MARSH:
					var z := 56.+7.*j
					var arm := land.channel(z,land.FORKS[1])
					var root := Vector3(arm.x+arm.y*(.6 if j%2 else -.6),land.waterline(z),z)
					tip = root+Vector3.UP*(1.43+.18*j)
					Art.reeds(shape,root,tip,j)
					tip.y += .19
				Region.COAST:
					var x := -75.-6.*j
					var z := Paths.Country.shore(x)
					# Locate the strand on the triangulated beach, including graded slopes.
					var lo := z-4.
					var hi := z+4.
					for k in 9:
						var mid := (lo+hi)*.5
						if paths.ground(Vector2(x,mid)).y>Paths.Country.SEA: lo = mid
						else: hi = mid
					tip = paths.ground(Vector2(x,lo-.39))+Vector3.UP*.046
					Art.wrack(shape,paths.ground(Vector2(x,lo-1.42)),j)
			marks.append(tip)
		sites.append(marks)
		var patch := shape.place(parent,Vector3.ZERO,Paint.paint(Paint.Kind.VERGE))
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.visibility_range_end = 78.
		var knot := marks[1]-Vector3.UP*.35
		if r==Region.COAST: knot = paths.ground(Vector2(marks[1].x,marks[1].z-1.42))
		for q in 4:
			var tie := Art.ribbon(parent,knot,q,r==Region.COAST)
			tie.hide()
			_ties.append(tie)


func turn() -> int:
	return floori(_control.field.climate.clock/Year.HOURS)


# The three possible pairings rotate, including across the new year.
func partner(i: int) -> int:
	return i ^ (1+posmod(turn(),3))


func visited(i: int) -> bool:
	return cycle==turn() and (_visited & (1<<i))!=0


func has_ribbons() -> bool:
	return _colors!=Vector4i.ZERO


func snapshot() -> Dictionary:
	return {"turn":cycle,"visited":_visited,"colors":_colors}


func restore(data: Dictionary) -> void:
	cycle = data.get("turn",-1)
	_visited = int(data.get("visited",0)) & 15
	_colors = data.get("colors",Vector4i.ZERO)
	for i in _ties.size():
		_ties[i].visible = (_colors[i>>2] & (1<<(i%4)))!=0


func quarter() -> int:
	return Year.quarter(_control.field.climate.clock)


func nearby(eye: Vector3) -> int:
	for i in sites.size():
		if sites[i][1].distance_squared_to(eye)<14.*14.: return i
	return -1


func complete(q: int) -> bool:
	for key: String in Keys:
		if stamps.get(key,Vector4i.ZERO)[q]<=0: return false
	return true


func record() -> bool:
	if cycle!=turn():
		cycle = turn()
		_visited = 0
	_visited |= 1<<region
	var other := partner(region)
	if visited(other):
		for i: int in [region,other]:
			_colors[i] |= 1<<season
			_ties[i*4+season].show()
	var key: String = Keys[region]
	var row: Vector4i = stamps.get(key,Vector4i.ZERO)
	var best := row[season]==0 or result<row[season]
	if best: row[season] = result
	stamps[key] = row
	return best


func clear() -> void:
	meter = -1.
	_pieces.clear()
	_order.clear()
	_bird = null
	_foam = null
	_glow = null
	region = -1


func start(index: int,parent: Node3D,wins: int) -> void:
	clear()
	region = index
	carried = visited(partner(index)) and not visited(index)
	started_turn = turn()
	season = quarter()
	progress = 0
	total = 3
	_timer = 0.
	_quiet = .25
	_gap = 0.
	_replay = 0.
	_moves = 0
	_flash = -1
	_scan = 0.
	_visible = false
	result = 0
	elapsed = 0.
	_active = false
	_started = false
	hint = Keys[index]+"_HOW"
	meter = -1.
	var dye: Color = Art.Dyes[season]
	var marks := sites[region]
	var offset := (turn()+wins)%3
	var step := 1 if (turn()+wins)%2==0 else -1
	for i in 3: _order.append(posmod(offset+i*step,3))
	match index:
		Region.FOREST:
			for p in marks:
				var fruit := Art.key(parent,dye)
				fruit.position = p
				_pieces.append(fruit)
		Region.GORGE:
			total = Quarters[season].echo
			if total>3: _order.append(_order[1] if season==3 else _order[0])
			if total>4: _order.append(_order[2])
			_glow = preload("wind_game_art.gd").silk(true)
			for i in 3:
				var vane := Art.vane(parent,marks[i],i)
				vane.rotation.y = Paths.Country.FOLDS[0].bearing
				_pieces.append(vane)
		Region.MARSH:
			_bird = Garden.bird(parent,dye)
			_bird.position = marks[_order[0]]
			_bird.scale = Vector3.ONE*1.4
			_bird.show()
		Region.COAST:
			_foam = Art.foam(parent)
			for p in marks: _pieces.append(Art.shell(parent,p,dye))
	target = marks[1] if region==Region.GORGE else marks[_order[0]]
	if _foam: _foam.position = target+Vector3.BACK*2.


func advance(eye: Vector3,delta: float) -> void:
	if result>0: return
	meter = -1.
	var marks := sites[region]
	# Travelling across the valley costs no time. No remote wind or visibility probes.
	if eye.distance_squared_to(marks[1])>32.*32.:
		hint = Keys[region]+"_HOW"
		return
	if _started: elapsed += delta
	_gap = maxf(.0,_gap-delta)
	match region:
		Region.FOREST: _forest(eye,delta)
		Region.GORGE: _echo(eye,delta)
		Region.MARSH: _watch(eye,delta)
		Region.COAST: _surf(eye,delta)


func _credit(at: Vector3) -> void:
	progress += 1
	_timer = .0
	_active = region==Region.GORGE
	if progress==total:
		result = _moves if region in [Region.GORGE,Region.COAST] else maxi(1,roundi(elapsed*10.))
		target = Vector3.INF
		return
	_sound.hit(at,Sounds[region],.42)
	target = sites[region][1 if region==Region.GORGE else _order[progress]]


func _forest(eye: Vector3,dt: float) -> void:
	var i := _order[progress]
	var fruit := _pieces[i]
	var stem := sites[region][i]
	if not _active:
		hint = "WALK_MISS" if _gap>0. else "WALK_FOREST_HOW"
		var wind := _control.field.player_wind(stem)
		if wind.length_squared()<.21 or _gap>0.: return
		_started = true
		_active = true
		_velocity = wind.normalized()*2.8
		_velocity.y = maxf(1.48 if carried else .86,_velocity.y)
		_sound.hit(stem,Sound.Kind.LEAF,.46)
	_timer += dt
	var drift: float = Quarters[season].drift
	var p := fruit.position
	var air := _control.field.sample_at(p).limit_length(2.5)
	_velocity = _velocity.lerp((air*.56+Vector3(cos(_timer*3.),-.69,sin(_timer*3.)))*drift,1.-exp(-1.34*dt))
	fruit.position += _velocity*dt
	fruit.rotation.y += dt*(5.+drift*3.)
	target = fruit.position
	hint = "WALK_CATCH"
	meter = clampf(1.-_timer/5.,.0,1.)
	if _timer>.45 and target.distance_to(stem)>1.05 and eye.distance_to(target)<.97 and _control._visible(target):
		fruit.hide()
		_credit(target)
	elif _timer>5. or target.y<_paths.ground(Vector2(target.x,target.z)).y+.14:
		fruit.position = stem
		target = stem
		_active = false
		_gap = .85
		_timer = .0


func _shine(index: int) -> void:
	if index==_flash: return
	if _flash>=0:
		var old := _pieces[_flash] as MeshInstance3D
		old.material_override = null
		old.scale = Vector3.ONE
	_flash = index
	if index>=0:
		var piece := _pieces[index] as MeshInstance3D
		piece.material_override = _glow
		piece.scale = Vector3.ONE*1.38
		_sound.hit(piece.position,Sound.Kind.BOARD,.49)


func _echo(eye: Vector3,dt: float) -> void:
	var center := sites[region][1]
	if eye.distance_to(center)>12.:
		_shine(-1)
		_timer = .0
		_active = false
		hint = "WALK_GORGE_HOW"
		return
	_started = true
	if not _active:
		hint = "WALK_REPEAT" if _gap>0. else "WALK_LOOK"
		if _gap>0.: return
		_timer += dt
		var beat := 1.34 if carried else 1.03
		var i := progress+floori(_timer/beat)
		var on := fposmod(_timer,beat)*1.03/beat
		meter = minf(1.,(i+on)/total)
		_shine(_order[i] if i<total and on>.26 and on<.95 else -1)
		if i>=total:
			_active = true
			_quiet = .0
			_replay = .0
	else:
		hint = "WALK_REPLY"
		_replay += dt
		if _gap<=0.: _shine(-1)
		var picked := -1
		var power := .22
		for j in 3:
			var force := _control.field.player_wind(sites[region][j]).length_squared()
			if force>power:
				power = force
				picked = j
		if picked<0:
			_quiet += dt
			if _replay>9.:
				_active = false
				_timer = .0
		else:
			if _quiet>.18:
				_moves += 1
				_replay = .0
				_shine(picked)
				_gap = .36
				if picked==_order[progress]:
					_credit(sites[region][picked])
				else:
					_active = false
					progress = 0
					_timer = .0
					_gap = 1.15
			_quiet = .0
	if _flash>=0: _pieces[_flash].rotation.z += dt*6.


func _watch(eye: Vector3,dt: float) -> void:
	var point := sites[region][_order[progress]]
	if _gap>0.:
		var t := 1.-_gap/1.65
		_bird.position = _from.lerp(point,t)+Vector3.UP*(sin(t*PI)*2.1)
		for j in 2:
			(_bird.get_child(j) as Node3D).rotation.z = (2*j-1)*(.21+.8*sin(t*28.))
		hint = "WALK_SPOOK" if _from==point else "WALK_FLIGHT"
		return
	_bird.position = point
	for j in 2: (_bird.get_child(j) as Node3D).rotation.z = (2*j-1)*1.28
	var distance := eye.distance_to(point)
	if distance>9.:
		hint = "WALK_MARSH_HOW"
		_timer = 0.
		return
	_started = true
	if distance<(1.4 if carried else 2.) or _control.field.player_wind(point).length_squared()>.36:
		_timer = .0
		_from = point
		_gap = 1.65
		hint = "WALK_SPOOK"
		return
	var cam := _control.camera
	var aimed := (-cam.global_basis.z).dot(cam.global_position.direction_to(point))>.94
	_scan -= dt
	if _scan<=.0:
		_scan = .14
		_visible = _control._visible(point)
	if distance>6. or not aimed or not _visible or _control.field.player.velocity.length_squared()>.81:
		hint = "WALK_MARSH_HOW"
		_timer = maxf(.0,_timer-dt*2.)
		return
	hint = "WALK_STILL"
	_timer += dt
	meter = clampf(_timer/float(Quarters[season].watch),.0,1.)
	if _timer>=Quarters[season].watch:
		_from = point
		_credit(point)
		_gap = 1.65
		_scan = .0
		if not result: _bird.look_at(Vector3(target.x,point.y,target.z))


func _surf(eye: Vector3,dt: float) -> void:
	var i := _order[progress]
	var point := sites[region][i]
	var shell := _pieces[i]
	if _active:
		_timer += dt
		var u := clampf(_timer/.86,.0,1.)
		shell.position = point+Vector3(0.,.19*sin(PI*u)-.56*u,u*3.2)
		shell.rotation.x = u*1.9
		_foam.position.z = shell.position.z
		_foam.position.y = maxf(Paths.Country.SEA+.045,shell.position.y-.074)
		if u>=1.:
			shell.hide()
			_credit(point)
			_quiet = .0
			if result: _foam.hide()
		return
	_timer += dt
	var wave := .5+.5*cos(TAU*_timer/float(Quarters[season].wave))
	meter = 1.-wave
	_foam.position = Vector3(point.x,lerpf(point.y+.023,Paths.Country.SEA+.05,smoothstep(.0,.26,wave)),point.z+wave*2.81)
	var push := _control.field.player_wind(point)
	var opening := .42 if carried else .27
	hint = "WALK_PUSH" if wave<opening else "WALK_COAST_HOW"
	if _gap>0.: hint = "WALK_EARLY"
	if _quiet<.18 and push.length_squared()>=.18: hint = "WALK_RELEASE"
	if push.length_squared()<.18:
		_quiet += dt
		return
	if _quiet>.18 and eye.distance_to(point)<11.:
		_moves += 1
		if wave<opening and push.z>.27:
			_active = true
			_timer = .0
			_gap = .0
			_sound.hit(point,Sound.Kind.LAP,.58)
		else:
			_gap = 1.1
	_quiet = .0
