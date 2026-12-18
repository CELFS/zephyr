extends Camera3D

const Parts := preload("res://systems/interaction/part_batch.gd")
const ControlWind := preload("res://systems/interaction/interaction_system.gd")
const Flight := preload("res://player/flight_player.gd")
const Birds := preload("river_birds.gd")
const Days := preload("days_out.gd")
const Memory := preload("res://systems/wind/wind_memory.gd")
const Path := preload("res://systems/interaction/carry_path.gd")

var control: ControlWind
var player: Flight
var birds: Birds
const Post := preload("highland_post.gd")
const Verge := preload("living_verge.gd")
const Spring := preload("flying_garden.gd")
var spring: Spring
var _drifter: Spring.Fall
var verge: Verge
var ear := AudioListener3D.new()
var post: Post
var days: Days
var notice: Callable
var host: Node3D
var kind := ""
var _piece: Parts.Part
var _chase := Basis.IDENTITY
var _puff := false
var _pending := false
var _score := INF
var _offset := Vector3.ZERO
var _last := Vector3.ZERO
var _motion := Vector3.ZERO
var _breath := Vector3.ZERO
var _age := .0
var _look := Vector2.ZERO
var _pulse := .0
var _sample := .0
var _phrase := PackedVector3Array()


func setup(system: ControlWind,flock: Birds,life: Days,tell: Callable) -> void:
	control = system
	player = system.field.player as Flight
	birds = flock
	days = life
	notice = tell
	near = .016
	far = player.camera.far
	cull_mask = player.camera.cull_mask
	add_child(ear)
	add_to_group(&"borrowed_view")
	current = false


func busy() -> bool:
	return _pending or host!=null


func request() -> void:
	_pending = true


func turn(change: Vector2) -> void:
	_look = (_look-change*deg_to_rad(player.degrees_per_pixel)).clamp(Vector2(-1.8,-.88),Vector2(1.8,.88))


func release_view(carry := true) -> void:
	_pending = false
	_piece = null
	_drifter = null
	_puff = false
	if not player or not player.listening: return
	if carry:
		player.afterglow = (_motion*.62+_breath).limit_length(5.)
		player.velocity = player.afterglow*minf(1.,player.scale_air)
		player.glide_rate = 2.8
		if control.active and control.active.breath.alive and _phrase.size()>=3:
			control.active.breath.learn(_phrase)
			control.active.breath.wake = 1.
			notice.call("AIR_LEARNED")
	player.listening = false
	player.camera.make_current()
	(player.camera.get_node("Listener") as AudioListener3D).make_current()
	host = null
	kind = ""


func _offer(node: Node3D,point: Vector3,label: String,angle: float) -> void:
	if not node or not node.is_visible_in_tree(): return
	var eye := player.camera.global_position
	var end := node.to_global(point)
	var axis := end-eye
	var d := axis.length()
	if d>16. or d<.05: return
	var off := 1.+axis.normalized().dot(player.camera.global_basis.z)
	var cost := off*27.+d*.12
	if off>.092 or cost>=_score: return
	var ray := PhysicsRayQueryParameters3D.create(eye,end,Path.WORLD_MASK,[player.get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): return
	_score = cost
	host = node
	_offset = point
	kind = label
	fov = angle


func puff() -> void:
	if (_piece or _drifter) and _pulse<=.0: _puff = true


func _follow_piece() -> void:
	var aim := player.camera.global_basis
	var eye := player.camera.global_position
	var selected: Parts.Part
	var owner: Parts
	var best := minf(_score,.59)
	for batch: Parts in [verge._plants.seeds,verge._plants.petals,verge._plants.leaves]:
		for part in batch.parts:
			if part.dormant or part.current or part.state==Parts.State.REGROWING: continue
			var gap := part.pose.origin-eye
			var span := gap.length_squared()
			if span>16. or span<.004: continue
			var off := 1.+gap.normalized().dot(aim.z)
			if off>.0036: continue
			var cost := off*86.+span*.016
			if cost>=best: continue
			selected = part
			owner = batch
			best = cost
	var seed: Spring.Fall
	for f in spring.falling:
		if f.delay>.0: continue
		var gap := f.p-eye
		var span := gap.length_squared()
		if span>16. or span<.004: continue
		var off := 1.+gap.normalized().dot(aim.z)
		var cost := off*86.+span*.016
		if off>.0036 or cost>=best: continue
		seed = f
		best = cost
	if not seed and not selected: return
	var point := seed.p if seed else selected.pose.origin
	var ray := PhysicsRayQueryParameters3D.create(eye,point,Path.WORLD_MASK,[player.get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): return
	_drifter = seed
	_piece = null if seed else selected
	_chase = aim.orthonormalized()
	host = spring if seed else owner
	_offset = host.to_local(point)
	kind = "EYE_SEED"
	fov = 59.


func _find() -> void:
	_pending = false
	_score = INF
	_offer(birds._neck,Vector3(0,.637,-.314),"EYE_HERON",76.)
	for f in birds._finches:
		_offer(f.bird,Vector3(0,.192,-.16),"EYE_FINCH",88.)
	for duck in birds._ducks:
		_offer(duck,Vector3(0,.393,-.33),"EYE_DUCK",72.)
	for b in verge.insects:
		_offer(b.body,Vector3(0,.028,-.065),"EYE_BUTTERFLY",86.)
	for a in post.sails:
		_offer(a.hull,Vector3(0,1.53,-.83),"EYE_SAIL",74.)
	for s in post.stops:
		for person in s.locals:
			_offer(person.head,Vector3(0,.66,-.235),"EYE_FRIEND",64.)
	for a in days.people:
		_offer(a.body.head,Vector3(0,.66,-.235),"EYE_FRIEND",64.)
	for room in days.hearths.rooms:
		_offer(room.cat,Vector3(-.21,.239,.261),"EYE_CAT",83.)
		_offer(room.leaf,Vector3(.23,.042,.0),"EYE_PAGE",79.)
	for h in days.gardens.sites:
		_offer(h.root,Vector3(0,.45,0),"EYE_POOL",81.)
	_follow_piece()
	if not host:
		notice.call("NO_EYES")
		return
	notice.call(kind)
	_last = host.to_global(_offset)
	_look = Vector2.ZERO
	_motion = Vector3.ZERO
	_pulse = .0
	_age = .0
	_sample = .0
	_phrase.clear()
	player.listening = true
	player.riding = false
	make_current()
	ear.make_current()


func _physics_process(dt: float) -> void:
	if _pending: _find()
	if not player or not player.listening: return
	if not is_instance_valid(host) or not host.is_visible_in_tree():
		release_view(false)
		return
	if _piece and (_piece.dormant or _piece.current or _piece.state==Parts.State.REGROWING):
		release_view()
		return
	if _drifter and not spring.falling.has(_drifter):
		release_view()
		return
	var eye := _drifter.p if _drifter else (_piece.pose.origin if _piece else host.to_global(_offset))
	if eye.distance_squared_to(_last)>16. or (kind!="EYE_SAIL" and eye.distance_squared_to(player.position)>1600.):
		release_view()
		return
	var frame := host.global_basis.orthonormalized()
	var t := control.field.elapsed
	var air := control.field.sample_at(eye).limit_length(3.)
	_motion = _motion.lerp(((eye-_last)/dt).limit_length(9.),1.-exp(-dt*5.))
	_last = eye
	var beat := sin(t*2.32)
	var roll := .0
	_breath = air*.33
	match kind:
		"EYE_SEED":
			frame = _chase
			_breath += (_drifter.v if _drifter else _piece.velocity).limit_length(2.)*.25
			roll = .036*clampf(air.dot(frame.x),-1.,1.)
		"EYE_BUTTERFLY":
			roll = .018*sin(t*8.)+.048*clampf(air.dot(frame.x),-1.,1.)
			_breath += Vector3.UP*(.55+.34*sin(t*5.))-frame.z*.57
		"EYE_SAIL":
			_breath -= frame.z*1.62
			roll = .025*sin(t*1.7)
		"EYE_CAT":
			frame = frame.rotated(frame.y,PI)
			roll = .043*air.dot(frame.x)
			_breath += frame.x*beat*.91+Vector3.UP*.39
		"EYE_PAGE":
			roll = .08*air.dot(frame.x)
			_breath += frame.y*(1.+.7*sin(t*4.))
		"EYE_HERON","EYE_FINCH":
			roll = .05*sin(t*(5. if kind=="EYE_HERON" else 13.))
			_breath += Vector3.UP*(1.47+roll*12.)
		"EYE_POOL","EYE_DUCK":
			roll = .033*sin(t*3.)
			_breath += air.slide(Vector3.UP)*.45-frame.z*1.5
			eye.y += .014*beat
		"EYE_FRIEND":
			_breath -= frame.z*(1.23+.54*beat)
			eye.y += .009*beat
	_sample -= dt
	if _sample<=.0:
		_sample += .16
		if _phrase.size()==Memory.BEATS: _phrase.remove_at(0)
		_phrase.append((_motion*.58+_breath).limit_length(4.))
	_pulse -= dt
	if not _piece and not _drifter and _pulse<=.0:
		_pulse = 1.65
		control.field.emit_gust(eye,-frame.z+_breath*.4,.82,.56)
	frame = frame*Basis(Vector3.UP,_look.x)*Basis(Vector3.RIGHT,_look.y)*Basis(Vector3.BACK,roll)
	if _piece or _drifter:
		if _puff:
			_puff = false
			_pulse = .36
			var axis := (-frame.z+Vector3.UP*.26).normalized()
			if _drifter: _drifter.v = (_drifter.v+axis*2.36).limit_length(6.)
			control.field.emit_gust(eye-axis*.16,axis,3.24,.38)
		var target := eye+frame.z*.38+Vector3.UP*.118
		var ray := PhysicsRayQueryParameters3D.create(eye,target,Path.WORLD_MASK,[player.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty(): target = eye.lerp(hit.position,.84)
		eye = target
	global_position = eye
	global_basis = frame if _age==.0 else global_basis.slerp(frame,1.-exp(-dt*11.))
	if _age==.0: reset_physics_interpolation()
	_age += dt
