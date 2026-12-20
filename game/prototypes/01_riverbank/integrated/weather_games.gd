extends RefCounted

const Pools := preload("shallows.gd")
const Art := preload("wind_game_art.gd")
const Sounds := preload("close_sounds.gd")
const Valley := preload("../flight/valley.gd")
const Keys := ["SKY_SHOWER","SKY_SHOAL"]
const Units := ["PLAY_SECONDS","PLAY_SECONDS"]
const Effects := [Sounds.Kind.BEAD,Sounds.Kind.LAP]
const Plots := [Vector2(-27,13),Vector2(-18,9),Vector2(-43,7),Vector2(-31,17)]
const PoolsAt := [10.,-35.,34.,21.]
const Pads := preload("pool_shapes.gd")
enum Game { SHOWER, SHOAL }
var pools: Pools
var sound: Sounds
var mode := -1
var target := Vector3.INF
var hint := ""
var progress := 0
var total := 3
var meter := -1.
var result := 0
var _timer := .0
var _wait := .0
var _goal: Vector3
var _cloud: Vector3
var _token: MeshInstance3D
var _mark: MeshInstance3D
var _drops: MultiMeshInstance3D
var _school: Pools.School
var _pod := Vector3.ZERO
var _speed := Vector3.ZERO
var _turn := 0
var _pushed := .0
var _cold := false


func stop() -> void:
	if _school: _school.lure = Vector3.INF
	_school = null
	_token = null
	_mark = null
	_drops = null
	mode = -1
	meter = -1.


func start(index: int,parent: Node3D,wins: int) -> void:
	mode = index
	_timer = .0
	_wait = .0
	_pushed = .0
	result = 0
	progress = 0
	hint = Keys[mode]+"_HOW"
	var land := pools.valley
	var air := pools.river.field.climate
	if mode==Game.SHOWER:
		var z := float(6+wins%3*3)
		target = Vector3(land.stream_x(z),land.waterline(z)+.11,z)
		_mark = Art.wreath(parent,target,1.28)
		_goal = land.fitted_ground.call(Plots[wins%Plots.size()])
		_cloud = Vector3(Valley.KITE_HILL.x,0.,Valley.KITE_HILL.y)
		_cloud.y = air.CLOUD_BASE+6.-air.altitude(_cloud)
		_token = Art.bloom(parent,_goal,Art.Gold)
		_token.scale = Vector3.ONE*.43
		_drops = _spray(parent)
	else:
		_turn = Pools.REACHES.find(PoolsAt[wins%PoolsAt.size()])
		_school = pools._schools[_turn]
		_pod = _school.center
		_pod.y = land.waterline(_pod.z)+.053
		_speed = Vector3.ZERO
		var z: float = Pools.REACHES[_turn]+5.7
		_goal = Vector3(land.stream_x(z),land.waterline(z)+.045,z)
		_mark = Art.wreath(parent,_goal,1.25)
		_token = Art.bloom(parent,_pod,Art.Gold)
		_token.scale = Vector3.ONE*.38
		var pad := Pads.rosette(false)
		for j in 5:
			var lily := MeshInstance3D.new()
			lily.mesh = pad
			lily.position = _goal+Vector3.RIGHT.rotated(Vector3.UP,j*.57+.43)*1.04
			lily.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(lily)
		target = _pod


func _spray(parent: Node3D) -> MultiMeshInstance3D:
	var shape := Art.Shapes.new()
	shape.oval(Vector3.ZERO,Vector3(.041,.081,.041),Color("a2e5fb"),.0,5)
	var node := MultiMeshInstance3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = shape.finish()
	node.multimesh.instance_count = 32
	node.hide()
	parent.add_child(node)
	return node


func _trace(center: Vector3,falling: bool) -> void:
	var t := pools.river.field.elapsed
	_drops.position = center
	_drops.show()
	for j in _drops.multimesh.instance_count:
		var f := fposmod(j*.618+t*(.45 if falling else .34),1.)
		var radius := (.41+.93*f) if falling else 1.2+.31*sin(j)
		var axis := Vector3.RIGHT.rotated(Vector3.UP,j*2.4+t*(.31 if falling else 2.))
		var p := axis*radius+Vector3.UP*(3.6*(1.-f) if falling else f*1.85-.86)
		var scale := Vector3(1.,.64 if falling and _cold else 1.54,1.)*sin(PI*f)
		_drops.multimesh.set_instance_transform(j,Transform3D(Basis.from_scale(scale),p))


func advance(eye: Vector3,dt: float) -> void:
	if result: return
	if progress>0: _timer += dt
	if mode==Game.SHOWER: _shower(eye,dt)
	else: _shoal(eye,dt)


func _shower(eye: Vector3,dt: float) -> void:
	var field := pools.river.field
	var air := field.climate
	match progress:
		0:
			if eye.distance_squared_to(target)>81. or field.player_wind(target).length_squared()<.24: return
			pools._ring(target,1.58)
			sound.hit(target,Sounds.Kind.LAP,.48)
			progress = 1
			_mark.position = _cloud
			_mark.scale = Vector3.ONE*3.2
			target = _cloud
		1:
			_trace(eye,false)
			var radius := Vector2(eye.x-_cloud.x,eye.z-_cloud.z).length()
			hint = "SKY_CLIMB" if radius<7. else "SKY_HILL"
			meter = clampf(air.altitude(eye)/(air.CLOUD_BASE+6.),.0,1.)
			if radius>6. or air.altitude(eye)<air.CLOUD_BASE or air.altitude(eye)>air.CLOUD_TOP:
				if air.altitude(eye)>air.CLOUD_TOP: hint = "SKY_LOWER"
				_wait = .0
				return
			hint = "SKY_HOLD"
			_wait += dt
			meter = clampf(_wait/1.2,.0,1.)
			if _wait<1.2: return
			_wait = .0
			progress = 2
			target = _goal+Vector3.UP*.43
			_mark.hide()
			sound.hit(eye,Sounds.Kind.BEAD,.48)
		2:
			_trace(eye,false)
			hint = "SKY_RETURN"
			meter = -1.
			if eye.distance_squared_to(target)>49.: return
			hint = "SKY_RELEASE"
			if field.player_wind(target).y>-.24: return
			var i := air.slot(_goal)
			var cell := air.state[i]
			_cold = air.cold(cell.x)>.5
			if _cold:
				air.snow[i] = minf(1.,air.snow[i]+.16)
			else:
				cell.w = minf(1.,cell.w+.15)
				air.state[i] = cell
				pools.plants.water_soil(_goal)
			progress = 3
			hint = "SKY_SNOW" if _cold else "SKY_RAIN"
			_trace(_goal,true)
		3:
			_wait += dt
			_trace(_goal,true)
			_token.scale = Vector3.ONE*(.43+.45*smoothstep(.0,1.4,_wait))
			if _wait>=1.85:
				_drops.hide()
				result = maxi(1,roundi(_timer*10.))


func _shoal(eye: Vector3,dt: float) -> void:
	var river := pools.river
	var land := pools.valley
	if eye.distance_squared_to(_goal)>34.*34.:
		_school.lure = Vector3.INF
		return
	var wind := river.field.player_wind(_pod).slide(Vector3.UP)
	if progress==0:
		_pod = _school.center
		_pod.y = land.waterline(_pod.z)+.053
		target = _pod
		_token.position = _pod
		if wind.z<.24: return
		progress = 1
	var gap := _school.center.distance_to(_pod)
	var swept := wind.limit_length(3.4)
	_pushed += maxf(.0,swept.z)*dt
	var drift := river.current_at(_pod)*.61
	var advance := swept*1.38+drift if gap<3.25 else (_school.center-_pod).slide(Vector3.UP).limit_length(.77)
	if _pod.distance_to(_goal)<1.08 and swept.length_squared()<.15: advance = (_goal-_pod)*.8
	_speed = _speed.lerp(advance,1.-exp(-dt*3.65))
	_pod += _speed*dt
	_pod.z = clampf(_pod.z,_goal.z-9.,_goal.z+1.)
	var lane := river.nearest_channel(_pod)
	_pod.x = clampf(_pod.x,lane.x-lane.y*.51,lane.x+lane.y*.51)
	_pod.y = land.waterline(_pod.z)+.056+.012*sin(river.field.elapsed*3.)
	_token.position = _pod
	_token.rotation.y += _speed.length()*dt
	_school.lure = _pod
	target = _pod
	meter = clampf(1.-_pod.distance_to(_goal)/6.,.0,1.)
	hint = "SKY_LEAD"
	if _school.panic>.0 or gap>=3.25: hint = "SKY_WAIT"
	if _pod.distance_to(_goal)>1.25 or _pushed<.68:
		_wait = .0
		if _pod.distance_to(_goal)<1.25: hint = "SKY_NUDGE"
		return
	progress = 2
	hint = "SKY_SETTLE"
	target = _goal
	if _school.panic>.0 or _school.center.distance_to(_goal)>1.55 or wind.length_squared()>.12:
		_wait = .0
		return
	_wait += dt
	meter = minf(1.,_wait/1.25)
	if _wait<1.25: return
	_school.lure = Vector3.INF
	_school.alarm = maxf(.0,_school.alarm-.23)
	pools._ring(_goal,1.45)
	pools.root_pad(_goal,true,river.field.elapsed)
	result = maxi(1,roundi(_timer*10.))
