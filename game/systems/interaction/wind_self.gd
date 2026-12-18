extends Node

const Interaction := preload("interaction_system.gd")
const Parts := preload("part_batch.gd")
const Path := preload("carry_path.gd")
const Flow := preload("../wind/holding_current.gd")
const Flight := preload("res://player/flight_player.gd")
const Wind := preload("../wind/wind_system.gd")
signal message(key: String)
signal observed(key: String)

var control: Interaction
var player: Flight
var serial := 0
var slipstream: Callable
var _course := .0
var _miles := .0
var _last := Vector3.ZERO
var _path := Path.new()
var _probe := PhysicsShapeQueryParameters3D.new()
var _scan := .0
var _resistance := .0
var _clearance := .0
var _mass: Dictionary[Parts.Part,float] = {}


func setup(system: Interaction) -> void:
	control = system
	player = system.field.player as Flight
	control.wind_choice.connect(_choose)
	control.wind_step.connect(_advance)
	var ball := SphereShape3D.new()
	ball.radius = .19
	_probe.shape = ball
	_probe.collision_mask = Path.WORLD_MASK
	for batch in control.plants.get_children():
		if batch is Parts:
			for p: Parts.Part in batch.parts:
				_mass[p] = .27 if p.lasting else .012


func reset() -> void:
	serial = 0
	player.riding = false
	_course = 0.
	_miles = 0.
	_scan = .0
	_resistance = .0
	_clearance = .0
	control.embodied = false
	player.leave_body()


func _awaken(flow: Interaction.Current) -> void:
	if flow.breath.alive:
		return
	flow.breath.alive = true
	flow.breath.angle = fposmod(control.field.elapsed*Flow.SPIN,TAU)
	for other: Interaction.Current in control._groups:
		serial = maxi(serial,other.breath.identity)
	serial += 1
	flow.breath.identity = serial


func _room() -> bool:
	if control.field.currents.size()>=Wind.CAPACITY-1:
		message.emit("SELF_FULL")
		return false
	return true


func _create() -> void:
	if not _room():
		return
	var eye := player.global_position
	var p := _path.constrain(player.get_world_3d().direct_space_state,eye,eye-player.camera.global_basis.z*control.carry_distance,control.orbit_radius)
	var flow := Interaction.Current.new(p,control.orbit_radius)
	_awaken(flow)
	control.active = flow
	control._groups[flow] = []
	control.field.currents.append(flow)
	control._begin_carry()
	message.emit("SELF_BORN")


func _choose(action: StringName) -> void:
	var flow := control.active
	if action==&"join_piece":
		_join()
		return
	if action==&"unthread":
		if flow and not control._groups[flow].is_empty():
			var piece: Parts.Part = control._groups[flow].pop_back()
			piece.current = null
			piece.velocity = flow.velocity*.43+Vector3.DOWN*.62
			message.emit("UNTHREAD")
		return
	if action==&"weave_parts":
		if not flow:
			_create()
			flow = control.active
		if flow:
			_awaken(flow)
			flow._snapshot()
			flow.breath.weave = (flow.breath.weave+1)%5
			message.emit(["PLAIN_AIR","BRAID_AIR","BURST_AIR","SAIL_AIR","SHELL_AIR"][flow.breath.weave])
			if flow.breath.weave>0:
				observed.emit("WIND_WEAVING")
		return
	if action==&"ride":
		player.riding = not player.riding
		_course = 0.
		_miles = 0.
		_last = player.global_position
		message.emit("WIND_COAST" if player.riding else "WIND_OFF")
		return
	if action==&"send":
		if not flow:
			_create()
			flow = control.active
		if flow:
			_awaken(flow)
			flow.breath.finish(flow.center)
			flow.breath.path.clear()
			flow.breath.roaming = true
			flow.anchored = true
			flow.seasons = 0
			control._let_go()
			message.emit("WIND_RELEASED")
			observed.emit("WILD_HALF")
		return
	if not flow:
		if action==&"awaken":
			_create()
		return
	match action:
		&"awaken_form": _awaken(flow)
		&"divide": _divide(flow)
		&"reunite": _reunite(flow)
		&"cross": _cross(flow)
		&"inhabit":
			_awaken(flow)
			if not control.carrying:
				control._begin_carry()
			if not control.embodied:
				control.embodied = true
				player.trailing = false
				message.emit("SELF_INSIDE")
			elif not player.trailing:
				player.trailing = true
				message.emit("SELF_BEHIND")
			else:
				control.embodied = false
				player.leave_body()
				control._begin_carry()
				message.emit("SELF_AHEAD")
		&"wander":
			_awaken(flow)
			if flow.breath.recording:
				flow.breath.finish(flow.center)
				if flow.breath.path.size()<2:
					message.emit("SELF_SHORT")
					return
				flow.anchored = true
				flow.seasons = 0
				control._let_go()
				message.emit("SELF_TRAVELS")
				observed.emit("OLD_FOOTPATH")
			else:
				if not control.carrying:
					control._begin_carry()
				flow.breath.start(flow.center)
				message.emit("SELF_TRACK")
		&"counter":
			_awaken(flow)
			flow.breath.spin *= -1.
			flow.breath.wake = 1.
			message.emit("SELF_LEFT" if flow.breath.spin<0. else "SELF_RIGHT")
		&"mirror":
			_awaken(flow)
			flow._snapshot()
			flow.breath.mirror = not flow.breath.mirror
		&"awaken":
			_awaken(flow)
			flow.breath.strength = minf(1.8,flow.breath.strength+.46)
			flow.breath.wake = 1.
			message.emit("SELF_SURGE")


func _twin(flow: Interaction.Current) -> Interaction.Current:
	if flow.breath.twin>0:
		for peer: Interaction.Current in control._groups:
			if peer.breath.identity==flow.breath.twin and peer!=flow and not peer.releasing:
				return peer
	return null


func _join() -> void:
	var camera := control.camera
	var piece := control._target(camera.get_viewport().get_visible_rect().size*.5,true,true)
	if not piece:
		message.emit("ROSE_EMPTY")
		return
	if control.held_count()>=control.capacity:
		message.emit("SELF_ROOM")
		return
	if not control.active:
		_create()
	if not control.active:
		return
	var flow := control.active
	_awaken(flow)
	if not control.carrying:
		control._begin_carry()
	flow.material = null
	flow.breath.settle = .88
	control._lift(piece)
	message.emit("THREAD_ADDED")
	if control.held_count()>1:
		observed.emit("MIXED_AIR")


func _divide(flow: Interaction.Current) -> void:
	if not _room():
		return
	var space := player.get_world_3d().direct_space_state
	var side := player.camera.global_basis.x
	var point := _path.constrain(space,flow.center,flow.center+side*2.46,flow.radius)
	if point.distance_squared_to(flow.center)<1.:
		point = _path.constrain(space,flow.center,flow.center-side*2.46,flow.radius)
	if point.distance_squared_to(flow.center)<1.:
		message.emit("SELF_SPACE")
		return
	_awaken(flow)
	var old := _twin(flow)
	if old:
		old.breath.twin = 0
	var branch := Interaction.Current.new(point,flow.radius)
	_awaken(branch)
	branch.anchored = true
	branch.breath.settle = .82
	branch.breath.twin = flow.breath.identity
	flow.breath.twin = branch.breath.identity
	branch.breath.angle = flow.breath.angle
	branch.breath.spin = -flow.breath.spin
	branch.breath.weave = flow.breath.weave
	branch.breath.mirror = not flow.breath.mirror
	branch.breath.pollen = flow.breath.pollen
	branch.breath.warmth = flow.breath.warmth
	flow.breath.water *= .5
	branch.breath.water = flow.breath.water
	flow.breath.spores *= .5
	flow.breath.silt *= .5
	branch.breath.spores = flow.breath.spores
	branch.breath.silt = flow.breath.silt
	branch.breath.strength = flow.breath.strength*.79
	flow.breath.strength = branch.breath.strength
	branch.form = flow.form
	branch._orientation = flow._orientation
	branch._pulse = flow._pulse
	branch._stroke = flow._stroke.duplicate()
	branch._tip = flow._tip
	branch.layers.assign(flow.layers.duplicate(true))
	branch.turn = flow.turn
	branch.magnification = flow.magnification
	branch.drift = flow.drift
	branch.material = flow.material
	branch.breath.wake = 1.
	flow.breath.wake = 1.
	control.field.currents.append(branch)
	var members: Array = control._groups[flow]
	var moved: Array = []
	# Leave a sole piece intact. Prefer separating a material when the load is mixed.
	var selected: Parts
	for batch in control.plants.get_children():
		if not batch is Parts or members.size()<2 or not batch.parts.has(members[0]):
			continue
		for piece: Parts.Part in members:
			if not batch.parts.has(piece):
				selected = batch
				break
		break
	for j in range(members.size()-1,-1,-1):
		var part: Parts.Part = members[j]
		if part.current!=flow:
			continue
		if (selected and selected.parts.has(part)) or (not selected and j%2==1):
			members.remove_at(j)
			moved.append(part)
			part.lift(branch)
	control._groups[branch] = moved
	message.emit("SELF_TWO")
	observed.emit("TWO_BANKS")


func _reunite(flow: Interaction.Current) -> void:
	var best := 5.25
	var match_flow: Interaction.Current
	for peer: Interaction.Current in control._groups:
		if peer==flow or peer.releasing or not peer.anchored:
			continue
		var distance := peer.center.distance_to(flow.center)
		if distance>best:
			continue
		var ray := PhysicsRayQueryParameters3D.create(flow.center,peer.center,Path.WORLD_MASK)
		if player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			best = distance
			match_flow = peer
	if not match_flow:
		message.emit("SELF_CLOSE")
		return
	var peer := match_flow
	var cargo: Array = control._groups[flow]
	var arrivals: Array = control._groups[peer]
	if cargo.size()+arrivals.size()>control.capacity:
		message.emit("SELF_ROOM")
		return
	_awaken(flow)
	var same := flow.breath.spin==peer.breath.spin
	# Preserve both silhouettes as two editable freehand layers.
	var contours: Array[PackedVector3Array] = []
	for current: Interaction.Current in [flow,peer]:
		var outline := PackedVector3Array()
		for j in 65:
			var t := TAU*j/64.
			var point := current.spine(t)-current.center
			if current.breath.weave==0 and current.form==Flow.Form.FREE and current.layers.is_empty() and current._stroke.size()<2:
				point = Vector3(cos(t),.36*sin(2.*t),sin(t))*.56
			outline.append(point*.84+player.camera.global_basis.x*(.42 if current==peer else -.42))
		contours.append(outline)
	flow.choose(Flow.Form.FREE,player.camera.global_basis)
	flow.layers = contours
	flow.turn = 0.
	flow.magnification = 1.
	flow.breath.mirror = false
	flow.breath.weave = 0
	flow.material = null
	for part: Parts.Part in arrivals:
		if part.current==peer:
			part.lift(flow)
			cargo.append(part)
	var other := _twin(peer)
	if other:
		other.breath.twin = 0
	peer.anchored = false
	control.field.currents.erase(peer)
	control._groups.erase(peer)
	flow.breath.strength = clampf((flow.breath.strength+peer.breath.strength)*(.81 if same else .34),.52,1.92)
	flow.breath.wake = 1.
	flow.breath.water = minf(1.,flow.breath.water+peer.breath.water)
	flow.breath.silt = minf(1.,flow.breath.silt+peer.breath.silt)
	flow.breath.spores = minf(1.,flow.breath.spores+peer.breath.spores)
	flow.breath.warmth = maxf(flow.breath.warmth,peer.breath.warmth)
	if peer.breath.pollen>=0:
		flow.breath.pollen = peer.breath.pollen
	if not same:
		control.field.emit_gust(flow.center,Vector3.UP,3.86,2.56)
	message.emit("SELF_FAST" if same else "SELF_RISE")
	observed.emit("ONE_AGAIN")


func _cross(flow: Interaction.Current) -> void:
	var peer := _twin(flow)
	if not peer or not peer.anchored:
		message.emit("SELF_PAIR")
		return
	var space := player.get_world_3d().direct_space_state
	var destination := peer.center
	if not control.embodied:
		var behind := destination+player.camera.global_basis.z*control.carry_distance-Vector3.UP*peer.height
		var ray := PhysicsRayQueryParameters3D.create(destination,behind,Path.WORLD_MASK)
		if space.intersect_ray(ray).is_empty():
			destination = behind
	_probe.transform = Transform3D(Basis.IDENTITY,destination)
	if not space.intersect_shape(_probe,1).is_empty():
		message.emit("SELF_SPACE")
		return
	var worn := control.embodied or destination==peer.center
	flow.breath.finish(flow.center)
	flow.anchored = true
	flow.velocity = Vector3.ZERO
	control._let_go()
	player.global_position = destination
	player.velocity = Vector3.ZERO
	player.lift_flow = Vector3.ZERO
	player.glide_rate = 0.
	player.reset_physics_interpolation()
	peer.anchored = false
	peer.breath.roaming = false
	peer.velocity = Vector3.ZERO
	control.active = peer
	control.embodied = worn
	control._begin_carry()
	peer.breath.wake = 1.
	message.emit("SELF_ARRIVED")
	observed.emit("SAME_HOUR")


func _advance(delta: float) -> void:
	if player.riding:
		_course -= delta
		var here := player.global_position
		if _course<=0.:
			_course = .095
			player.passage = _ride(here)
			var step := _last.distance_to(here)
			if step<5.:
				_miles += step
			_last = here
			if _miles>35.:
				observed.emit("NO_OARS")
			if here.z>210. and player.passage.z<-.9:
				observed.emit("INLAND")
			if player.passage.y>1.7:
				observed.emit("SUN_LADDER")
	if not control.embodied and (player.trailing or player.body_span>0.):
		player.leave_body()
	_scan -= delta
	var check := _scan<=0.
	if check:
		_scan = .12
	var space := player.get_world_3d().direct_space_state
	for flow: Interaction.Current in control._groups:
		var air := flow.breath
		if not air.alive or flow.releasing:
			continue
		air.settle = maxf(.0,air.settle-delta)
		air.wake = maxf(.0,air.wake-delta*.51)
		if check:
			var gust := control.field.disturbance(flow.center)
			if gust.length_squared()>.26:
				air.strength = minf(1.91,air.strength+.051*gust.length())
				air.wake = maxf(air.wake,.45)
		air.strength = lerpf(air.strength,.87+.14*air.warmth,1.-exp(-delta*.17))
		if flow.anchored and air.roaming:
			if check:
				air.drift = _ride(flow.center,flow)*(.46+.24*air.strength)
			var to := flow.center+air.drift*delta
			flow.advance(_path.constrain(space,flow.center,to,flow.radius),delta)
		elif flow.anchored and air.path.size()>1:
			var before := air.last
			var target := flow.center+air.travel(delta,1.21*air.strength)-before
			var safe := _path.constrain(space,flow.center,target,flow.radius)
			if target.distance_squared_to(safe)>.0001:
				air.last = before+safe-flow.center
				air.step *= -1
				air.cursor = clampi(air.cursor+air.step,0,air.path.size()-1)
			flow.advance(safe,delta)
		if flow==control.active and control.embodied:
			_body(flow,delta,check)
		else:
			air.tilt = move_toward(air.tilt,0.,delta)
			air.squeeze = move_toward(air.squeeze,0.,delta*2.3)


func _body(flow: Interaction.Current,dt: float,check: bool) -> void:
	var eye := player.camera.global_basis.orthonormalized()
	flow._orientation = flow._orientation.slerp(eye,1.-exp(-dt*7.))
	var winged := flow.form in [Flow.Form.SWALLOW,Flow.Form.RAY,Flow.Form.DRAGONFLY,Flow.Form.FEATHER]
	var width := flow.magnification*(1.56 if winged or flow.form==Flow.Form.WHALE else .86)
	if check:
		_resistance = 0.
		for piece: Parts.Part in control._groups[flow]:
			_resistance += piece.matter.load_mass() if piece.matter else _mass.get(piece,.012)
		_clearance = 0.
		for side: int in [-1,1]:
			var start := player.global_position
			var end := start+eye.x*width*side+player.velocity.limit_length(8.)*.11
			var ray := PhysicsRayQueryParameters3D.create(start,end,Path.WORLD_MASK)
			var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty():
				_clearance = maxf(_clearance,1.-start.distance_to(hit.position)/width)
	var air := flow.breath
	air.squeeze = lerpf(air.squeeze,smoothstep(.0,.64,_clearance),1.-exp(-dt*9.))
	air.tilt = lerpf(air.tilt,-.31*clampf(player.velocity.dot(eye.x)/6.,-1.,1.),1.-exp(-dt*5.))
	player.body_span = width
	player.body_load = minf(1.,_resistance*.74+air.water*.37+air.squeeze*.82)
	player.body_glide = (1.-air.squeeze) if winged else .0
	var draft := control.field.breeze*.32+Vector3.UP*air.warmth
	if winged:
		draft += Vector3.UP*.91*player.body_glide*smoothstep(2.,10.,player.velocity.length())
	if flow.form==Flow.Form.WHALE:
		player.body_load += .41
	if flow.form==Flow.Form.FISH or flow.form==Flow.Form.RAY:
		var origin := player.global_position
		var ray := PhysicsRayQueryParameters3D.create(origin,origin-Vector3.UP*1.32,4)
		var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			var depth := origin.distance_to(hit.position)
			draft += Vector3.UP*clampf((.55-depth)*5.,-1.3,2.4)
			draft -= eye.z*1.45
	player.body_draft = draft


func _ride(p: Vector3,source: Flow = null) -> Vector3:
	var field := control.field
	var sky := field.climate
	var v := sky.flow(p)*1.62+field.breeze*.61+field.airway(p)+field.disturbance(p).limit_length(4.)*.61
	var ground := sky.terrain[sky.slot(p)].x
	var above := p.y-ground
	var high := smoothstep(10.,40.,above)
	v.x += high*(2.4+sin(sky.clock))
	v.y += .21*sin(field.elapsed*.42+p.x*.07)-smoothstep(33.,59.,above)*2.9
	if v.length()<.88:
		v += Vector3(.39,.12,1.04)
	# The edge of the valley turns the prevailing wind back towards the basin.
	v.x = lerpf(v.x,-signf(p.x)*3.7,smoothstep(354.,388.,absf(p.x)))
	v.z = lerpf(v.z,-signf(p.z)*3.7,smoothstep(351.,392.,absf(p.z)))
	for other in field.currents:
		if other==source or not other.anchored or other.releasing:
			continue
		var gap := p.distance_squared_to(other.center)
		if gap>16.:
			continue
		var reach := 1.-smoothstep(.32,16.,gap)
		if other.breath.path.size()>1:
			v = v.lerp(other.velocity.normalized()*2.1,.81*reach)
		elif not other.breath.roaming:
			var offset := p-other.center
			v += Vector3(-offset.z*other.breath.spin,1.1*other.breath.warmth,offset.x*other.breath.spin)*reach
	if slipstream.is_valid():
		v = slipstream.call(p,v,source==null)
	# Lift over low obstacles and slide along tall faces. Keep looking independent.
	var space := player.get_world_3d().direct_space_state
	var nose := v.normalized()*clampf(v.length()*.68,1.15,4.)
	var ray := PhysicsRayQueryParameters3D.create(p,p+nose,Path.WORLD_MASK)
	var hit := space.intersect_ray(ray)
	if not hit.is_empty():
		var normal: Vector3 = hit.normal
		v = v.slide(normal)+normal*.66+Vector3.UP*2.26
		if absf(normal.y)<.34:
			v += normal.cross(Vector3.UP)*1.61
	ray.from = p+nose*.35
	ray.to = ray.from-Vector3.UP*2.3
	hit = space.intersect_ray(ray)
	if not hit.is_empty():
		v.y = maxf(v.y,(1.46-ray.from.distance_to(hit.position))*2.)
	return v.limit_length(8.2)
