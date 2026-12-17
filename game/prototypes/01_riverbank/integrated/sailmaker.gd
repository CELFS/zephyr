extends RefCounted

const Home := preload("household.gd")
const Visit := preload("boat_visit.gd")
const Village := preload("village.gd")
const Dyer := preload("dyer_route.gd")
const Shapes := preload("shapes.gd")
const Flow := preload("res://systems/wind/holding_current.gd")
const DRAWING := Vector3(2.04,Visit.Yard.DESK_TOP+.039,4.57)
const STOOL := Vector3(1.98,.045,5.09)
enum Stage { IDLE, NOTICE, DRAW, OUT, CUT, RETURN, BANK, RELEASE, HOME }
var stage := Stage.IDLE
var _home: Home
var _child: Visit
var _village: Village
var _speak: Callable
var _note: Callable
var _leg := 0
var _clock := 0.
var _seen := 0.
var _outline := PackedByteArray()
var _source := Vector3.ZERO
var _sheet: MeshInstance3D
var _stencil := ImageTexture.new()
var _needle: MeshInstance3D
var _swatch: MeshInstance3D
var _rolled: MeshInstance3D
var _path := PackedVector3Array()
var _probe := PhysicsRayQueryParameters3D.new()
var _changed := false
var _work := 0.
var _last := -1
var _at := 0.


func build(home: Home,speak: Callable,note: Callable) -> void:
	_home = home
	_village = home.village
	_child = _village.child
	_speak = speak
	_note = note
	_sheet = home._cloth(_child.yard,DRAWING,Vector2(.57,.42))
	_stencil = ImageTexture.create_from_image(_village._cloth)
	(_sheet.material_override as StandardMaterial3D).albedo_texture = _stencil
	var pencil := Shapes.new()
	pencil.rod(Vector3.ZERO,Vector3(.069,.209,-.019),.012,Home.INK,.73,7)
	_needle = pencil.place(_child.yard)
	_swatch = home._cloth(_village.shop,_village.Houses.PRESS+Vector3.UP*.045,Vector2(1.43,.92))
	_swatch.rotation.x = 0.
	var roll := Shapes.new()
	roll.rod(Vector3.LEFT*.31,Vector3.RIGHT*.31,.089,Color("f4d296"),1.,12)
	for sign_x: int in [-1,1]:
		var mark := Vector3.RIGHT*sign_x*.189
		roll.rod(mark,mark+Vector3.RIGHT*.035,.093,Home.RED)
	_rolled = roll.place(_child._child,Vector3(0,.85,-.35))
	_probe.collision_mask = 1
	_path.append(_child.yard.to_global(Vector3(3.18,.05,5.09)))
	_path.append(_child.yard.to_global(Vector3(5.41,.05,4.28)))
	for j in range(Dyer.POINTS.size()-1,0,-1):
		_path.append(_village.shop.to_global(Dyer.POINTS[j]))
	_path.append(_village.shop.to_global(Vector3(2.41,.03,3.36)))
	reset()


func reset() -> void:
	stage = Stage.IDLE
	_last = -1
	_seen = 0.
	_child.errand = false
	_child._arms[1].rotation.y = 0.
	_village.sewing = false
	_home.in_hand = false
	_needle.hide()
	_sheet.hide()
	_swatch.hide()
	_rolled.hide()


func _start(next: Stage) -> void:
	stage = next
	_clock = 0.


func _now() -> float:
	return (_village.sky.day-1)*24.+_village.sky.hour


func _find(delta: float) -> void:
	if _home._last_day==_village.sky.day-1 or _last==_village.sky.day or not _child._available() or _village.route.working() or _village.sky.hour>19. or _village.sky.hour<6.:
		return
	var eye := _home.system.camera.global_position
	for flow in _home.system.field.currents:
		if not flow.anchored or flow.center.distance_to(_child._start)>26. or flow.center.distance_to(eye)>16.:
			continue
		_seen += delta
		if _seen<2.4:
			return
		if _home.launch>=0. and not _home.delivered:
			return
		_at = _now()
		_source = flow.center
		_outline = _home._pattern(flow,Home.INK)
		_home.in_hand = true
		_child.errand = true
		_changed = false
		_speak.call(_child._child,"CHILD_SEES")
		_start(Stage.NOTICE)
		return
	_seen = 0.


func _draw(u: float) -> void:
	var canvas := Image.create_from_data(160,96,false,Image.FORMAT_RGB8,_outline)
	var width := clampi(roundi(u*160.),0,160)
	if width<160:
		canvas.fill_rect(Rect2i(width,0,160-width,96),Color("ffe8ba"))
	_stencil.update(canvas)
	_sheet.rotation.x = 0.
	_sheet.position = DRAWING
	_sheet.show()
	_needle.show()
	_needle.position = DRAWING+Vector3((u-.5)*.32,.008,.093+.043*sin(u*29.))
	_child._coat.rotation.x = -.32
	_child._arms[0].rotation.x = 1.76
	_child._arms[1].rotation.x = 1.91+.08*sin(u*29.)
	_child._arms[1].rotation.y = (.66-u)*.77


func _walk_shore(delta: float,outward: bool) -> bool:
	var kid := _child._child
	var target := _child._shore if outward else _child._start
	var ground := kid.position.move_toward(Vector3(target.x,kid.position.y,target.z),1.74*delta)
	_probe.from = ground+Vector3.UP*4.
	_probe.to = ground-Vector3.UP*6.
	var hit := kid.get_world_3d().direct_space_state.intersect_ray(_probe)
	if not hit.is_empty():
		ground.y = hit.position.y
	_child.step_to(ground,target,delta,outward)
	_child._coat.position.y = .51-.026*absf(sin(_child._stride))
	return (target-kid.position).slide(Vector3.UP).length()<.07


func advance(delta: float) -> void:
	if stage==Stage.IDLE:
		_find(delta)
		return
	var kid := _child._child
	var yard := _child.yard
	var dyer := _village.weaver
	_clock += delta
	if _now()-_at>2.:
		if stage!=Stage.HOME:
			_home.launch_sail(_at+.12,_outline,true)
			_home.catch_up(_now())
		reset()
		_last = _village.sky.day
		kid.position = _child._start
		return
	match stage:
		Stage.NOTICE:
			_child.step_to(_child._start,_source,delta,false)
			_child._arms[1].rotation.x = 1.42
			if _clock>2.7:
				_start(Stage.DRAW)
		Stage.DRAW:
			if not _child.step_to(yard.to_global(STOOL),yard.to_global(DRAWING),delta,true):
				_clock = 0.
				return
			var gust := _village.sky.field.disturbance(yard.to_global(DRAWING))
			if gust.length()>1.05 and not _changed:
				_changed = true
				_outline = _home._pattern_from_print(_outline)
				_speak.call(kid,"CHILD_BLOT")
			_draw(minf(1.,_clock*.25))
			if _clock>=4.6:
				_needle.hide()
				_child._arms[1].rotation.y = 0.
				_leg = 0
				_speak.call(kid,"CHILD_SKETCH")
				_start(Stage.OUT)
		Stage.OUT:
			if _child.step_to(_path[_leg],dyer.global_position,delta,true):
				if _leg<_path.size()-1:
					_leg += 1
				elif not _village.route.working():
					_village.sewing = true
					_home._show(_swatch,_outline)
					_sheet.hide()
					_work = 0.
					_speak.call(dyer,"DYER_HEM")
					_start(Stage.CUT)
			if _sheet.visible:
				_sheet.global_transform = kid.global_transform*Transform3D(Basis(Vector3.RIGHT,-.43),Vector3(0,.88,-.34))
		Stage.CUT:
			var near := Vector3(1.39,.025,1.95)
			dyer.work(near,_village.Houses.PRESS,_clock,delta,false,false)
			if dyer.position.distance_to(near)>.081:
				return
			var draft := _village.sky.field.disturbance(_swatch.global_position).length()
			var before := _work
			_work += delta*(1.+minf(2.,draft*.53))
			if before<3.1 and _work>=3.1:
				_speak.call(kid,"CHILD_ISLAND")
			if before<6.7 and _work>=6.7:
				_speak.call(dyer,"DYER_BEACON")
			dyer.chest.rotation.x = -.47
			dyer.forearms[1].rotation.x = .9+.54*sin(_work*6.)
			_swatch.scale.x = 1.-.69*smoothstep(5.,9.,_work)
			_swatch.rotation.z = .036*sin(_work*2.)+minf(.45,draft*.09)
			if _work>=10.:
				_home._show(_home._scrap,_outline)
				_swatch.hide()
				_village.sewing = false
				_rolled.show()
				_start(Stage.RETURN)
		Stage.RETURN:
			if _child.step_to(_path[_leg] if _leg>=0 else _child._start,_child._shore,delta,true):
				_leg -= 1
				if _leg< -1:
					_start(Stage.BANK)
		Stage.BANK:
			if _walk_shore(delta,true):
				_speak.call(kid,"CHILD_PUSH")
				_start(Stage.RELEASE)
		Stage.RELEASE:
			var loaded := _clock<2.
			_child._coat.rotation.x = -sin(PI*minf(1.,_clock/4.))*.91
			if not loaded and _rolled.visible:
				_home.in_hand = false
				_rolled.hide()
				_home.launch_sail(_now(),_outline,true)
				_home.side = 2.85
				_note.call("PATTERN")
			if _clock>4.:
				_start(Stage.HOME)
		Stage.HOME:
			if _walk_shore(delta,false):
				reset()
				_last = _village.sky.day
				kid.rotation.y = yard.rotation.y
