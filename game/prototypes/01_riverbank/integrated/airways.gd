extends Node3D

const Valley := preload("../flight/valley.gd")
const SkyClock := preload("daylight.gd")
const Shapes := preload("shapes.gd")
const COUNT := 104
var thermal := Vector3.ZERO
var bridge := Vector3.ZERO
var _wisps := MultiMesh.new()
var _player: FlightPlayer
var _sky: SkyClock
var _land: Valley
var _ridge_lift := .0
var _current := Vector3.ZERO
var _probe := .0
signal rising
signal racing


func setup(player: FlightPlayer, clock: SkyClock, valley: Valley) -> void:
	_player = player
	_sky = clock
	_land = valley
	thermal = Vector3(Valley.KITE_HILL.x,0,Valley.KITE_HILL.y)
	bridge = Vector3(valley.stream_x(Valley.BRIDGE_Z),0,Valley.BRIDGE_Z)
	clock.field.column = thermal
	clock.field.arch = bridge
	var wisp := Shapes.new()
	var straw := Color("ffefbe")
	wisp.quad(Vector3.FORWARD*.46,Vector3.LEFT*.027,Vector3.BACK*.36,Vector3.RIGHT*.027,straw)
	wisp.quad(Vector3.FORWARD*.46,Vector3.UP*.014,Vector3.BACK*.36,Vector3.DOWN*.014,straw)
	_wisps.transform_format = MultiMesh.TRANSFORM_3D
	_wisps.mesh = wisp.finish()
	_wisps.instance_count = COUNT
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = _wisps
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)


func _updraft(eye: Vector3) -> float:
	var climate := _sky.field.climate
	if not climate.ready or not _land.fitted_ground.is_valid() or eye.y<3.: return .0
	if absf(eye.x)>Valley.HALF_WIDTH-5. or eye.z<5.-Valley.HALF_LENGTH or eye.z>Valley.Country.Isles.EDGE: return .0
	var center := Vector2(eye.x,eye.z)
	var ground: Vector3 = _land.fitted_ground.call(center)
	var clearance := eye.y-ground.y
	if clearance<.0 or clearance>22.: return .0
	var air := climate.flow(eye).slide(Vector3.UP)
	var upwind: Vector3 = _land.fitted_ground.call(center-Vector2(air.x,air.z).normalized()*5.)
	var rise := smoothstep(.51,3.2,ground.y-upwind.y)
	return rise*minf(1.65,air.length()*.72)*(1.-smoothstep(4.,22.,clearance))*smoothstep(.0,1.3,clearance)


func _physics_process(delta: float) -> void:
	var eye := _player.global_position
	var t := _sky.field.elapsed
	var flow := _sky.field.airway(eye)
	var air := _sky.field.climate
	_probe -= delta
	if _probe<=.0:
		_probe = .1
		_ridge_lift = _updraft(eye)
	var height := air.altitude(eye)
	var free := smoothstep(9.,air.CLOUD_BASE,height)
	var jet := air.flow(eye).limit_length(3.6)
	jet.y *= 1.-smoothstep(air.CLOUD_BASE,air.CLOUD_TOP,height)
	var drift := jet*free*(.34+.29*smoothstep(air.CLOUD_BASE,air.CLOUD_TOP,height))
	_current = _current.lerp(drift+Vector3.UP*_ridge_lift,1.-exp(-delta*4.2))
	_player.lift_flow = flow+_current
	var speed := _player.velocity.length()
	if speed>3.:
		if flow.y>2.:
			rising.emit()
		if flow.z>2.:
			racing.emit()
	var close := eye.distance_squared_to(thermal)<4900.
	var at_bridge := eye.distance_squared_to(bridge)<1200.
	var fast := smoothstep(8.,19.,speed)
	var visible_count := 0
	var first := 0 if close else (52 if at_bridge else 76)
	var last := COUNT if fast>.0 else (76 if at_bridge else 52)
	for j in range(first,last):
		var u := fposmod(j*.618034+t*(.099 if j<52 else .231),1.)
		var p: Vector3
		var v: Vector3
		var width := sin(PI*u)
		if j<52:
			if not close:
				continue
			var angle := j*2.4-t*.79
			var radial := Vector3(cos(angle),0,sin(angle))
			p = thermal+radial*(3.+1.38*sin(j*1.91)+u*2.)+Vector3.UP*(5.+u*22.)
			v = _sky.field.airway(p)
		elif j<76:
			if not at_bridge:
				continue
			p = bridge+Vector3(2.9*sin(j*3.92),.62+.39*cos(t+j),14.*u-7.)
			v = Vector3.BACK
		else:
			if fast<=.0:
				continue
			var side := Vector3(cos(j*2.4),sin(j*2.4),0.)
			p = eye+_player.camera.global_basis*(side*(1.3+.62*sin(j)) + Vector3.FORWARD*(7.5-7.*u))
			v = _player.velocity
			width *= fast*.45
		if v.length_squared()<.01:
			continue
		var basis := Basis(Quaternion(Vector3.FORWARD,v.normalized())).scaled_local(Vector3(width,width,width*(1.42 if j>=76 else .64)))
		_wisps.set_instance_transform(visible_count,Transform3D(basis,p))
		visible_count += 1
	_wisps.visible_instance_count = visible_count
