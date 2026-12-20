extends Node

# Each world owns its clock and sources. The grass shader reads the same spheres.
const Current := preload("res://systems/wind/holding_current.gd")
const CAPACITY := 24
const WAKE_INTERVAL := 0.08
enum Gesture { NONE, BLOW, BRUSH }

@export_range(0.0, 6.0) var full_reach_strength := 0.0
@export var player: CharacterBody3D
@export var breeze := Vector3(0.22, 0.0, -0.12)
@export_range(1.0, 30.0) var propagation_speed: float = 9.0
@export_range(0.2, 3.0) var gust_duration: float = 1.15
@export_range(0.1, 5.0) var wake_radius: float = 1.7

var climate := preload("air_mass.gd").new()
var quiet_flight := false
var column := Vector3.ZERO
var arch := Vector3.ZERO
var elapsed: float = 0.0
var regions := PackedVector4Array()
var flows := PackedVector4Array()
var previous_regions := PackedVector4Array()
var count: int = 0
var currents: Array[Current] = []
var swirl_count := 0
var _swirl_bounds := AABB()
var eddy_center := Vector3.ZERO
var eddy_time := 0.
var eddy_serial := 0
var eddy_teaches := false
var last_blow := -INF
var eddy_spin := .0
var eddy_radius := .0
const EDDY_SECONDS := 1.8
var _flight_wake := PackedByteArray()
var _calls := PackedByteArray()
var _wake_time: float = 0.0
var _sources: Array[Source] = []
var _origins := PackedVector3Array()
var _centers := PackedVector3Array()
var _velocities := PackedVector3Array()
var _radii_squared := PackedFloat32Array()


class Source:
	var origin: Vector3
	var velocity: Vector3
	var wind: Vector3
	var radius: float
	var duration: float
	var age: float = 0.0
	var stop := INF
	var call_from_player := false
	var brush_from_player := false


func _ready() -> void:
	regions.resize(CAPACITY)
	_flight_wake.resize(CAPACITY)
	_calls.resize(CAPACITY)
	flows.resize(CAPACITY)
	previous_regions.resize(CAPACITY)
	_origins.resize(CAPACITY)
	_centers.resize(CAPACITY)
	_velocities.resize(CAPACITY)
	_radii_squared.resize(CAPACITY)


func reset_simulation() -> void:
	elapsed = 0.0
	_wake_time = 0.0
	_sources.clear()
	eddy_time = 0.
	last_blow = -INF
	currents.clear()
	# The CPU and both shaders use the counts to delimit the reusable buffers.
	count = 0
	swirl_count = 0


func turn_air(point: Vector3, radius: float, spin: float,teaches := true) -> void:
	eddy_teaches = teaches
	eddy_serial += 1
	eddy_center = point
	eddy_radius = radius
	eddy_spin = spin
	eddy_time = EDDY_SECONDS


func emit_gust(origin: Vector3, direction: Vector3, strength: float, radius: float) -> Source:
	var travel := direction.normalized()
	var lifetime := gust_duration
	if full_reach_strength > 0.0:
		lifetime *= lerpf(0.16, 1.0, smoothstep(0.0, full_reach_strength, strength))
	return _add_source(origin, travel * propagation_speed, travel * strength, radius, lifetime)


func _add_source(origin: Vector3, velocity: Vector3, wind: Vector3, radius: float, duration: float) -> Source:
	var source := Source.new()
	source.origin = origin
	source.velocity = velocity
	source.wind = wind
	source.radius = radius
	source.duration = duration
	if _sources.size() == CAPACITY:
		_sources.pop_front()
	_sources.append(source)
	return source


func is_active(source: Source) -> bool:
	# The grass can still be recovering after the actual wind has passed.
	return source != null and source.age < source.duration and _sources.has(source)


func _physics_process(delta: float) -> void:
	elapsed += delta
	_wake_time += delta
	var motion := player.get_real_velocity()
	if _wake_time >= WAKE_INTERVAL and motion.length_squared() > (46.24 if quiet_flight else .01):
		_wake_time = 0.0
		var rush := smoothstep(6.0, 24.0, motion.length())
		_add_source(player.global_position, Vector3.ZERO, motion * (.24*smoothstep(6.8,16.,motion.length()) if quiet_flight else .42), wake_radius * (1.0 + 0.46 * rush), 0.55 + 0.23 * rush)

	# Persistent currents take the first slots so a gust cannot evict them.
	count = 0
	for current in currents:
		var radius := current.radius*sqrt(current.breath.extent())*3.
		# Free companions share one envelope per body. Keep stroke samples for the player's work.
		if current.breath.roaming and not current.design.is_empty():
			radius = maxf(radius,minf(radius*1.65,current.span*current.magnification*current.breath.extent()+.35))
		_swirl(current.center,radius,current.support*current.SPIN*current.breath.spin*current.breath.strength)
	# Let a drawn curve brush grass and water while keeping room for live strokes.
	for current in currents:
		if count >= CAPACITY - 8:
			break
		if current.breath.roaming and not current.design.is_empty(): continue
		var steps := mini(current.trail_samples(), CAPACITY - 8 - count)
		for i in steps:
			var point := current.spine(TAU * i / steps)
			_swirl(point, current.radius * sqrt(current.breath.extent()) * 3.65, current.support * current.SPIN * current.breath.spin * current.breath.strength * 0.82)
	eddy_time = maxf(.0,eddy_time-delta)
	if eddy_time>0. and count<CAPACITY-1:
		_swirl(eddy_center,eddy_radius,eddy_spin*smoothstep(.0,EDDY_SECONDS,eddy_time))
	swirl_count = count
	for i in range(_sources.size() - 1, -1, -1):
		var source := _sources[i]
		# Clip each travelling gust once, before sharing its path with grass and water.
		if source.age==0. and not source.velocity.is_zero_approx():
			var ray := PhysicsRayQueryParameters3D.create(source.origin,source.origin+source.velocity*source.duration,1)
			var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty():
				source.stop = maxf(.0,source.origin.distance_to(hit.position)-.04)/source.velocity.length()
				source.duration = minf(source.duration,source.stop+.18)
		source.age += delta
		var previous_age := source.age - 0.22
		if previous_age >= source.duration:
			_sources.remove_at(i)
			continue
		if count == CAPACITY:
			continue
		var center := source.origin + source.velocity * minf(source.age,source.stop)
		var t := source.age / source.duration
		var previous := source.origin + source.velocity * clampf(previous_age,.0,source.stop)
		var residual := smoothstep(0.0, 0.1, previous_age) * (1.0 - smoothstep(0.0, source.duration, previous_age))
		previous_regions[count] = Vector4(previous.x, previous.y, previous.z, residual)
		regions[count] = Vector4(center.x, center.y, center.z, source.radius)
		flows[count] = Vector4(source.wind.x, source.wind.y, source.wind.z, 1.0 - smoothstep(0.0, 1.0, t))
		# Cache the CPU sample terms once per source for all moving objects.
		_centers[count] = center
		_origins[count] = source.origin
		_flight_wake[count] = int(source.velocity.is_zero_approx())
		_calls[count] = Gesture.BLOW if source.call_from_player else (Gesture.BRUSH if source.brush_from_player else Gesture.NONE)
		_velocities[count] = source.wind * flows[count].w
		_radii_squared[count] = source.radius * source.radius
		count += 1


func _swirl(center: Vector3, radius: float, speed: float) -> void:
	# The same bounds serve all plant and water samples until the next physics tick.
	var extent := Vector3.ONE*radius
	var region := AABB(center-extent,extent*2.)
	_swirl_bounds = region if count==0 else _swirl_bounds.merge(region)
	regions[count] = Vector4(center.x, center.y, center.z, radius)
	previous_regions[count] = Vector4(center.x, center.y, center.z, 0.0)
	flows[count] = Vector4(0.0, 0.0, 0.0, speed)
	_centers[count] = center
	_origins[count] = center
	_radii_squared[count] = radius * radius
	count += 1


# Flight leaves a trail in grass and water. Only a directed gust should startle wildlife.
func disturbance(point: Vector3) -> Vector3:
	return sample_at(point,false,true)


# Check solid walls only for close interactions, not for every blade of grass.
func exposed(point: Vector3) -> Vector3:
	return sample_at(point,false,true,true)


func sample_at(point: Vector3, include_breeze := true, directed_only := false, check_walls := false, calls_only := false, accept_brush := false) -> Vector3:
	var wind := Vector3.ZERO
	if include_breeze:
		if quiet_flight:
			wind = airway(point)
			if climate.ready:
				wind += climate.velocity[climate.slot(point)]*.19
		wind += breeze * (0.75 + 0.25 * sin(elapsed * 1.7 + point.x * 0.42 + point.z * 0.31))
	var first := swirl_count if directed_only or (swirl_count>0 and not _swirl_bounds.has_point(point)) else 0
	if first==count: return wind
	for i in range(first,count):
		if directed_only and _flight_wake[i]!=0:
			continue
		if calls_only and _calls[i]!=Gesture.BLOW and not (accept_brush and _calls[i]==Gesture.BRUSH):
			continue
		var distance_squared := point.distance_squared_to(_centers[i])
		if distance_squared >= _radii_squared[i]:
			continue
		if check_walls and _origins[i].distance_squared_to(point)>.0004:
			var ray := PhysicsRayQueryParameters3D.create(_origins[i],point,1)
			ray.hit_back_faces = true
			if not player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
		var weight := 1.0 - distance_squared / _radii_squared[i]
		if i < swirl_count:
			var offset := point - _centers[i]
			wind += Vector3(-offset.z, 0.0, offset.x) * flows[i].w * weight * weight
		else:
			wind += _velocities[i] * weight * weight
	return wind


func player_wind(point: Vector3) -> Vector3:
	return sample_at(point,false,true,true,true,true)


func airway(point: Vector3) -> Vector3:
	var offset := point-column
	var r := offset.x*offset.x+offset.z*offset.z
	if r<81. and point.y>3. and point.y<32.:
		var strength := (1.-smoothstep(13.,81.,r))*smoothstep(3.,6.,point.y)*(1.-smoothstep(21.,32.,point.y))
		return Vector3(offset.z*.46,4.3+.69*sin(elapsed*.59),-offset.x*.46)*strength
	var local := point-arch
	if absf(local.x)<4. and absf(local.z)<9. and point.y<2.8:
		return Vector3.BACK*4.6*(1.-smoothstep(1.7,4.,absf(local.x)))*(1.-smoothstep(1.,9.,absf(local.z)))*(1.-smoothstep(1.2,2.8,point.y))
	return Vector3.ZERO
