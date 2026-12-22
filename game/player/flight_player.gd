class_name FlightPlayer
extends CharacterBody3D

@export_group("Flight")
@export_range(0.1, 20.0) var cruise_speed: float = 6.0
@export_range(1.0, 60.0) var fast_speed: float = 24.0
@export_range(1.0, 80.0) var acceleration: float = 18.0
@export_range(1.0, 80.0) var cruise_deceleration: float = 36.0
@export_range(0.0, 10.0) var steering_response: float = 5.5
@export_range(1.0, 30.0) var glide_deceleration: float = 10.0
@export_range(0.0, 3.0) var glide_seconds: float = 1.25
@export_range(1.0, 150.0) var brake_deceleration: float = 80.0
@export_group("Look")
@export_range(0.01, 0.5) var degrees_per_pixel: float = 0.14

@onready var camera: Camera3D = $Camera3D

var free_flight := false
var lift_flow := Vector3.ZERO
var wing := 0.
var _turn_lean := .0
var _settle := .0
var riding := false
var song_draft := Vector3.ZERO
var passage := Vector3.ZERO
var body_load := 0.
var body_glide := 0.
var body_draft := Vector3.ZERO
var body_span := 0.
var trailing := false
var _boom := 0.
var scale_air := 1.
var banking := .0
var listening := false
var brush_drag := .0
var touch_roll := .0
var afterglow := Vector3.ZERO
@onready var skin: CollisionShape3D = $CollisionShape3D
var _fit := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	skin.shape = skin.shape.duplicate()
	_fit.shape = SphereShape3D.new()
	_fit.exclude = [get_rid()]
	_fit.collision_mask = collision_mask


func _fit_skin() -> void:
	var target := .16*minf(1.,scale_air)
	var ball := skin.shape as SphereShape3D
	if is_equal_approx(target,ball.radius): return
	if target>ball.radius:
		(_fit.shape as SphereShape3D).radius = target
		_fit.transform = global_transform
		if not get_world_3d().direct_space_state.intersect_shape(_fit,1).is_empty(): return
	ball.radius = target
	camera.near = target*.25



func leave_body() -> void:
	scale_air = 1.
	banking = .0
	body_load = 0.
	body_glide = 0.
	body_draft = Vector3.ZERO
	body_span = 0.
	trailing = false
	_boom = 0.
	camera.position = Vector3.ZERO


func _follow(delta: float) -> void:
	var distance := (3.35*sqrt(scale_air)+body_span*1.38) if trailing else .0
	_boom = lerpf(_boom,distance,1.-exp(-6.4*delta))
	if _boom<.015:
		camera.position = Vector3.ZERO
		return
	var axis := (camera.global_basis.z+Vector3.UP*.19).normalized()
	var ray := PhysicsRayQueryParameters3D.create(global_position,global_position+axis*(_boom+.22),5)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		_boom = maxf(0.,global_position.distance_to(hit.position)-.22)
	camera.global_position = global_position+axis*_boom
var heading: Basis
var heading_locked: bool = false
var looking: bool = false
var _look_latched := false
var _dragging := false
var glide_rate: float = 0.0


func song_override() -> bool:
	return Input.is_action_pressed(&"brake") or not Input.get_vector(&"fly_left",&"fly_right",&"fly_forward",&"fly_back").is_zero_approx() or not is_zero_approx(Input.get_axis(&"fly_down",&"fly_up"))


func start_at(marker: Marker3D) -> void:
	song_draft = Vector3.ZERO
	leave_body()
	listening = false
	brush_drag = .0
	touch_roll = .0
	afterglow = Vector3.ZERO
	riding = false
	passage = Vector3.ZERO
	_look_latched = free_flight
	lift_flow = Vector3.ZERO
	wing = 0.
	_turn_lean = .0
	_settle = .0
	_dragging = false
	_update_look()
	heading_locked = false
	velocity = Vector3.ZERO
	glide_rate = 0.0
	global_position = marker.global_position
	camera.global_basis = marker.global_basis
	heading = camera.global_basis
	camera.fov = 65.0
	camera.make_current()
	reset_physics_interpolation()


func _unhandled_input(event: InputEvent) -> void:
	if free_flight and (event.is_action(&"toggle_look") or event.is_action(&"look") or Input.is_action_pressed(&"toggle_look")):
		return
	if event.is_action_pressed(&"toggle_look"):
		_look_latched = not _look_latched
		_update_look()
	elif event.is_action_pressed(&"look"):
		_dragging = true
		_update_look()
	elif event.is_action_released(&"look"):
		_dragging = false
		_update_look()
	elif looking and event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var change := motion.screen_relative * deg_to_rad(degrees_per_pixel)
		if free_flight:
			if Input.is_action_pressed(&"brake"): change *= .38
			elif Input.is_action_pressed(&"wind_hold"): change *= .78
			_turn_lean = clampf(_turn_lean+change.x*.23,-.088,.088)
		camera.rotation.y = wrapf(camera.rotation.y - change.x, -PI, PI)
		camera.rotation.x = clampf(camera.rotation.x - change.y, deg_to_rad(-89), deg_to_rad(89))


func _physics_process(delta: float) -> void:
	_fit_skin()
	if listening:
		velocity = Vector3.ZERO
		glide_rate = .0
		return
	brush_drag *= exp(-delta*4.3)
	touch_roll *= exp(-delta*5.)
	afterglow *= exp(-delta*.89)
	var pace := pow(scale_air,.78 if scale_air<1. else .24)
	var planar := Input.get_vector(&"fly_left", &"fly_right", &"fly_forward", &"fly_back")
	var vertical := Input.get_axis(&"fly_down", &"fly_up")
	var moving := not planar.is_zero_approx() or not is_zero_approx(vertical)
	var braking := Input.is_action_pressed(&"brake")

	# Keep the original travel axes until all movement keys are released.
	if not moving:
		heading_locked = false
	elif Input.is_action_pressed(&"free_look"):
		heading_locked = true
	if not heading_locked:
		heading = camera.global_basis

	if moving or braking:
		riding = false
	if braking:
		velocity = velocity.move_toward(Vector3.ZERO, brake_deceleration * delta)
	elif not moving and not song_draft.is_zero_approx():
		velocity = song_draft
		glide_rate = .0
	elif riding:
		var drift := (passage+body_draft*.46+afterglow)*pace/(1.+body_load*.32)
		velocity = velocity.lerp(drift,1.-exp(-delta*2.36))
		glide_rate = glide_deceleration
	elif moving:
		var direction := heading.x * planar.x + heading.z * planar.y + Vector3.UP * vertical
		var speed := fast_speed if Input.is_action_pressed(&"fly_fast") else cruise_speed
		var desired := direction.normalized()*speed*pace
		if free_flight:
			desired += (lift_flow+body_draft+afterglow)*pace
		_steer(desired.normalized(),desired.length(),delta)
	elif glide_seconds > 0.0 and glide_rate > 0.0:
		velocity = velocity.move_toward(Vector3.ZERO, glide_rate * delta)
		if body_glide>.0 and velocity.length_squared()>.1:
			velocity += (body_draft+afterglow).limit_length(2.2)*body_glide*delta*pace
	else:
		velocity = Vector3.ZERO

	if free_flight:
		var cruise := smoothstep(1.,cruise_speed,velocity.length())
		_turn_lean *= exp(-delta*4.8)
		_settle = move_toward(_settle,1. if not moving and velocity.length_squared()<.04 and not riding else .0,delta*(3.4 if braking else 1.63))
		velocity *= exp(-delta*brush_drag*.87)
		var roll := banking+touch_roll-cruise*(planar.x*.047+_turn_lean)
		wing = lerpf(wing,roll*(1.-_settle),1.-exp(-(8.2 if braking else 4.8)*delta))
		camera.rotation.z = wing
	move_and_slide()
	if free_flight:
		_follow(delta)
	var rush := smoothstep(cruise_speed, fast_speed, get_real_velocity().length())
	camera.fov = lerpf(camera.fov, 65.0 - brush_drag*1.65 + 4.*log(scale_air) + rush * 9.0, 1.0 - exp(-4.5 * delta))
	# A blocked input must not leave momentum pointing into the surface.
	for index in get_slide_collision_count():
		var normal := get_slide_collision(index).get_normal()
		if velocity.dot(normal) < 0.0:
			velocity = velocity.slide(normal)
	if moving or braking:
		# Short taps settle quickly. A fast coast can use the full glide time.
		glide_rate = glide_deceleration*pace
		if glide_seconds > 0.0:
			glide_rate = maxf(glide_rate, velocity.length() / glide_seconds)
		glide_rate *= 1.+body_load*.36-body_glide*.36
		if free_flight and not riding and body_glide<=0.:
			var speed := velocity.length()
			var coast := lerpf(.095,.24,smoothstep(2.1,cruise_speed,speed/pace))
			var precision := 1.-smoothstep(cruise_speed,cruise_speed*1.5,speed/pace)
			glide_rate = lerpf(glide_rate,maxf(glide_rate,speed/coast),precision)


func _steer(direction: Vector3, speed: float, delta: float) -> void:
	# Redirect momentum across the new heading without boosting straight flight.
	var along := maxf(0.0, velocity.dot(direction))
	var off_course := velocity - direction * along
	var rate := cruise_deceleration if along > speed else acceleration
	rate += off_course.length() * steering_response
	velocity = velocity.move_toward(direction * speed, rate * delta * minf(1.,sqrt(scale_air)) / (1.+maxf(.0,scale_air-1.)*.31+body_load*.62+body_glide*.21))


func _notification(what: int) -> void:
	if free_flight and what==NOTIFICATION_EXIT_TREE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		_look_latched = free_flight
		_dragging = false
		_update_look()


func guide_opened() -> void:
	_dragging = false
	_update_look()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func guide_closed() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if looking else Input.MOUSE_MODE_VISIBLE


func _update_look() -> void:
	var enabled := _look_latched or _dragging
	if looking == enabled:
		return
	looking = enabled
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if looking else Input.MOUSE_MODE_VISIBLE
