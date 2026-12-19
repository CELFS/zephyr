extends Node

const Nursery := preload("../wind/nursery.gd")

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
var pattern: Callable
var companion: Callable
signal released(flow: Flow)
var _pressure := .0
var _wake_clock := .0
var _plunge := .0
var _previous_speed := .0
var _last_direction := Vector3.ZERO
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
	_pressure = .0
	_plunge = .0
	_wake_clock = .0
	_last_direction = Vector3.ZERO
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
	if action in [&"finer",&"wider",&"fold_line"]:
		var line := PackedVector3Array()
		var ink := Color.WHITE
		if action==&"fold_line":
			var stroke: Dictionary = pattern.call(player.global_position) if pattern.is_valid() else {}
			if stroke.is_empty():
				message.emit("NEED_LINE")
				return
			line = stroke.points
			ink = stroke.ink
		if not flow:
			_create()
			flow = control.active
		if not flow: return
		_awaken(flow)
		if not control.carrying: control._begin_carry()
		if line.size()>1:
			flow.choose(Flow.Form.FREE,player.camera.global_basis)
			flow.layers.append(line)
			var other := PackedVector3Array()
			for j in range(line.size()-1,-1,-1):
				other.append(line[j]*Vector3(-1,1,1))
			flow.layers.append(other)
			flow.breath.folded = true
			flow.breath.tint = ink
			flow.breath.weave = 0
			flow.breath.mirror = false
			flow.turn = .0
			flow.magnification = 1.
			message.emit("PAPER_WINGS")
		else:
			flow._snapshot()
			flow.breath.size_step = clampi(flow.breath.size_step+(1 if action==&"wider" else -1),-3,2)
			control.embodied = true
			message.emit(["AIR_DUST","AIR_SEED","AIR_LEAF","AIR_SELF","AIR_TREE","AIR_SKY"][flow.breath.size_step+3])
		flow.breath.settle = 1.1
		flow.breath.wake = 1.
		return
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
			flow.breath.roost = flow.center
			if not flow.design.is_empty(): released.emit(flow)
			flow.anchored = true
			flow.seasons = 0
			control._let_go()
			message.emit("WIND_RELEASED" if flow.design.is_empty() else "SH_NEARBY")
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
			var twin := _twin(flow)
			if twin and twin.anchored:
				var direction := -player.camera.global_basis.z
				if twin.breath.spin!=flow.breath.spin:
					direction += Vector3.UP*.39
				twin.breath.echo = direction.normalized()*flow.breath.strength
				twin.breath.delay = clampf(flow.center.distance_to(twin.center)/19.,.23,3.6)
				message.emit("OTHER_BREATH")
			else:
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


func _transfer_garden(dst: Nursery,src: Nursery,fraction: float) -> void:
	var take := minf(1.-dst.stock,src.stock*fraction)
	if take>.0:
		var ratio := take/(dst.stock+take)
		if take>dst.stock: dst.lineage = src.lineage.duplicate()
		dst.petals = dst.petals.lerp(src.petals,ratio)
		dst.growth = lerpf(dst.growth,src.growth,ratio)
		dst.shelter = lerpf(dst.shelter,src.shelter,ratio)
		dst.stock += take
		src.stock -= take
	var resources := Vector3(src.damp,src.humus,src.fungus)*fraction
	resources = resources.min(Vector3(1.-dst.damp,1.-dst.humus,1.-dst.fungus))
	dst.damp += resources.x
	dst.humus += resources.y
	dst.fungus += resources.z
	src.damp -= resources.x
	src.humus -= resources.y
	src.fungus -= resources.z
	dst.last_shed = maxf(dst.last_shed,src.last_shed)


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
	branch.breath.learn(flow.breath.rhythm)
	branch.breath.size_step = flow.breath.size_step
	branch.breath.folded = flow.breath.folded
	branch.breath.tint = flow.breath.tint
	branch.breath.weave = flow.breath.weave
	branch.breath.mirror = not flow.breath.mirror
	branch.breath.pollen = flow.breath.pollen
	branch.breath.warmth = flow.breath.warmth
	_transfer_garden(branch.breath.nursery,flow.breath.nursery,.5)
	flow.breath.scent *= .5
	branch.breath.scent = flow.breath.scent
	flow.breath.water *= .5
	branch.breath.water = flow.breath.water
	flow.breath.spores *= .5
	flow.breath.silt *= .5
	branch.breath.spores = flow.breath.spores
	branch.breath.silt = flow.breath.silt
	branch.breath.strength = flow.breath.strength*.79
	flow.breath.strength = branch.breath.strength
	branch.form = flow.form
	branch.design = flow.design.duplicate(true)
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
			if current.design.is_empty() and current.breath.weave==0 and current.form==Flow.Form.FREE and current.layers.is_empty() and current._stroke.size()<2:
				point = Vector3(cos(t),.36*sin(2.*t),sin(t))*.56*current.breath.extent()
			outline.append(point*.84+player.camera.global_basis.x*(.42 if current==peer else -.42))
		contours.append(outline)
	flow.choose(Flow.Form.FREE,player.camera.global_basis)
	flow.breath.alternate(peer.breath.rhythm)
	flow.breath.size_step = 0
	flow.breath.echo = Vector3.ZERO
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
	_transfer_garden(flow.breath.nursery,peer.breath.nursery,1.)
	var united := flow.breath.scent+peer.breath.scent
	flow.breath.scent = united/maxf(1.,preload("../wind/fragrance.gd").amount(united))
	flow.breath.water = minf(1.,flow.breath.water+peer.breath.water)
	flow.breath.silt = minf(1.,flow.breath.silt+peer.breath.silt)
	flow.breath.spores = minf(1.,flow.breath.spores+peer.breath.spores)
	flow.breath.warmth = maxf(flow.breath.warmth,peer.breath.warmth)
	if peer.breath.pollen>=0:
		flow.breath.pollen = peer.breath.pollen
	if control.embodied:
		player.afterglow = (-player.camera.global_basis.z*4.2 if same else Vector3.UP*3.7)
		player.velocity += player.afterglow
		player.glide_rate = 3.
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
		_plunge = .0
		_last_direction = Vector3.ZERO
	_scan -= delta
	var check := _scan<=0.
	if check:
		_scan = .12
	var space := player.get_world_3d().direct_space_state
	for flow: Interaction.Current in control._groups:
		var air := flow.breath
		if not air.alive or flow.releasing:
			continue
		if not air.rhythm.is_empty():
			air.interval -= delta
			if air.interval<=.0:
				air.interval += .32
				air.impulse = air.rhythm[air.beat]
				air.beat = posmod(air.beat+int(air.spin),air.rhythm.size())
				if air.impulse.length_squared()>.04 and control.field.count<Wind.CAPACITY-2:
					control.field.emit_gust(flow.center,air.impulse,air.impulse.length()*.64,.89*sqrt(air.extent()))
				air.wake = maxf(air.wake,air.impulse.length()*.17)
		if not air.echo.is_zero_approx():
			air.delay -= delta
			if air.delay<=.0:
				control.field.emit_gust(flow.center,air.echo,air.echo.length()*3.4,1.36*sqrt(air.extent()))
				air.wake = 1.
				air.echo = Vector3.ZERO
		air.settle = maxf(.0,air.settle-delta)
		air.wake = maxf(.0,air.wake-delta*.51)
		if check:
			var gust := control.field.disturbance(flow.center)
			if gust.length_squared()>.26:
				air.strength = minf(1.91,air.strength+.051*gust.length())
				air.wake = maxf(air.wake,.45)
		air.strength = lerpf(air.strength,.87+.14*air.warmth,1.-exp(-delta*.17))
		if flow.anchored and air.roaming:
			if not flow.design.is_empty() and companion.is_valid():
				# Stagger sight and shelter probes while keeping collision sweeps at the physics rate.
				var far := flow.center.distance_squared_to(player.global_position)>625.
				var interval := 32 if far else 8
				if (Engine.get_physics_frames()+air.identity)%interval==0 or not air.companion.destination.is_finite():
					var breeze := control.field.breeze if far else _ride(flow.center,flow)*(.46+.24*air.strength)
					air.drift = companion.call(flow,breeze,control.field.elapsed)
			elif check:
				air.drift = _ride(flow.center,flow)*(.46+.24*air.strength)
			var to := flow.center+(air.drift+air.impulse*.43)*delta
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
	var winged := flow.breath.folded or flow.form in [Flow.Form.SWALLOW,Flow.Form.RAY,Flow.Form.DRAGONFLY,Flow.Form.FEATHER]
	winged = winged or flow.wings>0.
	player.scale_air = flow.breath.extent()
	var reach := maxf(.24,flow.span) if not flow.design.is_empty() else (1.56 if winged or flow.form==Flow.Form.WHALE else .86)
	var width := player.scale_air*flow.magnification*reach
	if check:
		_resistance = 0.
		for piece: Parts.Part in control._groups[flow]:
			_resistance += piece.matter.load_mass() if piece.matter else _mass.get(piece,.012)
		_clearance = 0.
		_pressure = .0
		for side: int in [-1,1]:
			var start := player.global_position
			var end := start+eye.x*width*side+player.velocity.limit_length(8.)*.11
			var ray := PhysicsRayQueryParameters3D.create(start,end,Path.WORLD_MASK)
			var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty():
				var press := clampf(1.-start.distance_to(hit.position)/width,.0,1.)
				_clearance = maxf(_clearance,press)
				_pressure += side*press
	var air := flow.breath
	air.squeeze = lerpf(air.squeeze,smoothstep(.0,.64,_clearance),1.-exp(-dt*9.))
	air.tilt = lerpf(air.tilt,-.31*clampf(player.velocity.dot(eye.x)/6.,-1.,1.),1.-exp(-dt*5.))
	player.body_span = width
	var texture := flow.coatings*Vector3(air.water,air.water,air.silt)
	player.body_load = minf(1.,_resistance*.74+air.water*.37+air.squeeze*.82+texture.z*.32)
	player.body_glide = (1.-air.squeeze) if winged else .0
	if flow.wings>0.: player.body_glide *= .55+.45*flow.wings
	var draft := control.field.breeze*.32+Vector3.UP*air.warmth
	if winged:
		draft += Vector3.UP*(.91+texture.x)*player.body_glide*smoothstep(2.,10.,player.velocity.length())
	if flow.form==Flow.Form.WHALE:
		player.body_load += .41
	if flow.fins>0. or flow.form==Flow.Form.FISH or flow.form==Flow.Form.RAY:
		var origin := player.global_position
		var ray := PhysicsRayQueryParameters3D.create(origin,origin-Vector3.UP*1.32,4)
		var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			var depth := origin.distance_to(hit.position)
			draft += Vector3.UP*clampf((.55-depth)*5.,-1.3,2.4)
			draft -= eye.z*1.45
			if flow.fins>0.:
				var skim := (1.-smoothstep(.55,1.32,depth))*flow.fins
				draft -= eye.z.slide(Vector3.UP)*skim*(2.4+texture.y)
				draft.y -= player.velocity.y*skim*.38
	if flow.foothold>0. and Input.is_action_pressed(&"fly_forward"):
		# Only a wall within a limb's reach can support a climb.
		var start := player.global_position
		var end := start-eye.z*clampf(width+.32,.58,1.55)
		var wall := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start,end,1))
		if not wall.is_empty() and absf(wall.normal.y)<.36 and eye.z.dot(wall.normal)>.65:
			draft += Vector3.UP.slide(wall.normal)*flow.foothold*(3.6+texture.z)
	var velocity := player.velocity
	var speed := velocity.length()
	if Input.is_action_pressed(&"brake"):
		_plunge = .0
		if _previous_speed>3. and not player.listening:
			air.wake = maxf(air.wake,.84)
			if _wake_clock<=.0:
				_wake_clock = .24
				control.field.emit_gust(flow.center,velocity,minf(4.,speed*.4),clampf(width,.4,2.4))
	_previous_speed = speed
	var face := velocity.normalized()
	var bend := _last_direction.cross(face).y/maxf(dt,.001)
	_last_direction = face
	var roll := clampf(.12*_pressure+.046*bend,-.16,.16)*smoothstep(.8,6.,speed)
	player.banking = lerpf(player.banking,roll,1.-exp(-dt*4.))
	draft -= eye.x*_pressure*minf(2.,speed*.3)
	_plunge = maxf(_plunge-dt*3.,maxf(.0,-velocity.y))
	if winged and face.y>-.12:
		draft -= eye.z*minf(4.,_plunge*.39)*player.body_glide
		_plunge = maxf(.0,_plunge-dt*6.)
	_wake_clock -= dt
	if _wake_clock<=.0 and speed>2. and not player.listening:
		_wake_clock = .23
		var twin := _twin(flow)
		if twin and twin.anchored and twin.breath.echo.is_zero_approx():
			twin.breath.echo = (face-eye.x*face.dot(eye.x)*2.)*minf(1.16,speed*.077)
			twin.breath.delay = clampf(twin.center.distance_to(flow.center)/28.,.18,2.6)
		if winged or player.scale_air>1.:
			var spread := minf(4.5,width*(1.-air.squeeze*.69))
			for side: int in [-1,1]:
				var tip := player.global_position+eye.x*side*spread*.74
				var ray := PhysicsRayQueryParameters3D.create(player.global_position,tip,Path.WORLD_MASK,[player.get_rid()])
				if not player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
				var jet := face*.43-eye.y*.52-eye.x*side*.27*air.spin
				control.field.emit_gust(tip,jet,minf(4.,speed*.24),clampf(spread*.46,.23,2.))
	player.body_draft = draft+air.impulse*.58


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
