extends RefCounted

const Flow := preload("res://systems/wind/holding_current.gd")
const ControlAir := preload("res://systems/interaction/interaction_system.gd")
const Plants := preload("../lightweight_objects/riverbank_plants.gd")
const Weather := preload("travelling_air.gd")
const Company := preload("quiet_company.gd")
const Sounds := preload("close_sounds.gd")
var _control: ControlAir
var _plants: Plants
var _weather: Weather
var _company: Company
var _sound: Sounds
var _note: Callable
var _check := .0
var audience := Vector3.INF
var seek_until := .0
var find_walker: Callable


func setup(system: ControlAir,flowers: Plants,weather: Weather,company: Company,sound: Sounds,note: Callable) -> void:
	_control = system
	_plants = flowers
	_weather = weather
	_company = company
	_sound = sound
	_note = note
	system.wind_choice.connect(_choice)
	company.answered_call.connect(_answer)


func _choice(action: StringName) -> void:
	if action!=&"perform": return
	var flow := _control.active
	if not flow or flow.design.is_empty(): return
	if flow.next_move>_control.field.elapsed:
		_control.feedback.emit("ACT_WAIT")
		return
	_control.feedback.emit(_perform(flow,_control.embodied,true))


func _answer(flow: Flow) -> void:
	if flow.next_move>_control.field.elapsed or flow.design.is_empty(): return
	_perform(flow,false,false)
	flow.breath.companion.remember("TRICK",_company.days._clock)
	_control.feedback.emit("PAL_TRICK")
	_note.call("FRIEND_TRICK")


func advance(delta: float) -> void:
	# Only a direct call can wake a stationary exhibit. Ignore its own wake.
	_check -= delta
	if _check>0.: return
	_check = .1
	var field := _control.field
	if field.elapsed-field.last_blow>1.2: return
	for flow in field.currents:
		if not flow.anchored or flow.breath.roaming or flow.releasing or flow.design.is_empty(): continue
		if flow.next_move>field.elapsed or field.player.global_position.distance_squared_to(flow.center)>144.: continue
		if field.sample_at(flow.center,false,true,true,true).length_squared()<.19: continue
		_perform(flow,false,false)
		flow.next_move = field.elapsed+2.5
		_note.call("LIVING_EXHIBIT")
		_control.feedback.emit("ACT_EXHIBIT")
		return


func _spring(player: FlightPlayer,v: Vector3) -> void:
	player.riding = false
	player.velocity = (player.velocity*.4+v).limit_length(player.fast_speed)
	player.glide_rate = maxf(player.glide_deceleration,player.velocity.length()/.66)
	player.afterglow = v*.58


func _perform(flow: Flow,worn: bool,direct: bool) -> String:
	var field := _control.field
	var player := field.player as FlightPlayer
	var p := player.global_position if worn else flow.center
	var frame := player.camera.global_basis if direct else flow._orientation
	var forward := -frame.z.slide(Vector3.UP).normalized()
	var sweep := flow.gesture
	var power := 1.+minf(.32,sweep.length()*.42)
	var air := flow.breath
	flow.next_move = field.elapsed+1.1
	flow.flourish = 1.
	air.wake = 1.
	match flow.talent:
		"ACT_LIFT":
			if worn:
				_spring(player,(Vector3.UP*6.4+forward*3.4)*power)
			field.emit_gust(p,Vector3.DOWN,2.8*power,1.5)
			_sound.hit(p,Sounds.Kind.FLUTTER,.42)
			return _pollinate(flow,p)
		"ACT_SURF":
			var land := _plants.valley
			var height := p.y-land.waterline(p.z)
			if height>=-.15 and height<1.48 and land.water_distance(p)<-.14:
				air.water = minf(1.,air.water+.42)
				if worn: _spring(player,(forward*10.+Vector3.UP*.7)*power)
				field.emit_gust(p,-forward,3.3,1.24)
				_sound.hit(p,Sounds.Kind.LAP,.52)
				return "ACT_FULL"
			if air.water<.13: return "ACT_DRY"
			if not _weather.sprinkle(flow,p): return "ACT_SOIL"
			_sound.hit(p,Sounds.Kind.BEAD,.55)
			if direct: _note.call("FIN_RAIN")
			return "ACT_RAIN"
		"ACT_POUNCE":
			var space := player.get_world_3d().direct_space_state
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*1.75,5))
			if hit.is_empty() or hit.collider==_plants.valley.get_node("Water"): return "ACT_GROUND"
			if worn: _spring(player,(forward*8.+Vector3.UP*4.4)*power)
			field.emit_gust(hit.position+Vector3.UP*.19,forward,3.8*power,1.5)
			_sound.hit(hit.position,Sounds.Kind.FOOT,.42)
			return "ACT_JUMP"
		"ACT_TWIRL":
			var spin := signf(sweep.x) if absf(sweep.x)>.06 else air.spin
			field.turn_air(p,2.15*power,spin*3.4,direct)
			_sound.hit(p,Sounds.Kind.LEAF,.41)
			return "ACT_LEFT" if spin<0 else "ACT_RIGHT"
		"ACT_ASK":
			if _company.perform_for_neighbour(flow): return "ACT_APPLAUSE"
			if direct and find_walker.is_valid():
				audience = find_walker.call(p)
				seek_until = field.elapsed+7.
				if audience.is_finite(): return "ACT_FOLLOW"
			return "ACT_BUSY"
		"ACT_POP":
			for i in 6:
				field.emit_gust(p,Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6.),3.4*power,1.16)
			_sound.hit(p,Sounds.Kind.FOLD,.52)
			_company.perform_for_neighbour(flow)
			return "ACT_BURST"
	# Free drawings perform their recorded stroke in the plane of the artwork.
	var direction := (frame*Vector3(sweep.x,sweep.y,-.38)).normalized()
	field.emit_gust(p,direction,3.4*power,1.65)
	_sound.hit(p,Sounds.Kind.CLOTH,.41)
	if _company.perform_for_neighbour(flow): return "ACT_APPLAUSE"
	return "ACT_DANCE"


func _pollinate(flow: Flow,p: Vector3) -> String:
	var near: Node3D
	var best := 1.7*1.7
	for head in _plants.nectar:
		if not head.is_visible_in_tree(): continue
		var gap := p.distance_squared_to(head.global_position)
		if gap<best and _company._clear_path(p,head.global_position):
			near = head
			best = gap
	if not near: return "ACT_SEEK" if flow.pollen_source.is_finite() else "ACT_UP"
	var root := _plants._heads[near].pivot.global_position
	if not flow.pollen_source.is_finite():
		flow.pollen_source = root
		return "ACT_DUST"
	if root.distance_squared_to(flow.pollen_source)<.09: return "ACT_SEEK"
	var count := _plants.sprouts.size()
	if count<_plants.GARDEN_SIZE: _plants._spread(root)
	if _plants.sprouts.size()==count: return "ACT_SPACE"
	flow.pollen_source = Vector3.INF
	_note.call("WING_GARDEN")
	return "ACT_BLOOM"
