extends Node

const Year := preload("res://systems/wind/almanac.gd")
const WindSystem := preload("res://systems/wind/wind_system.gd")

@export var field: WindSystem
@export var sun: DirectionalLight3D
@export var tree: Node3D
@export var crosswind := Vector3(-0.32, 0.0, 0.78)
@export_range(5.0, 60.0) var interval := 19.0

@export_range(90.0, 3600.0) var day_seconds := 1440.0
@export_range(0.0, 24.0) var start_hour := 15.5

var dusk := 0.0
var night := 0.0
var twilight := 0.0
var hour := 0.0
var day := 1
var _skipped := 0.0
var solar_axis := Vector3.UP
var lunar_axis := Vector3.DOWN
var stars := Basis.IDENTITY
var phase := .0
var _breeze: Vector3
var _sun_angle: Vector3
var _crowns: Dictionary[Node3D, Vector3] = {}
var _rates: Dictionary[Node3D, Vector3] = {}
var _lower_edges: Dictionary[Node3D, Vector3] = {}
var rustle_position := Vector3.ZERO
var rustle_speed := 0.0


func _ready() -> void:
	_breeze = field.breeze
	_sun_angle = sun.rotation
	_update_time()
	for crown: MeshInstance3D in [tree.get_node("LowerCrown"), tree.get_node("Crown"), tree.get_node("UpperCrown")]:
		_crowns[crown] = crown.position
		_rates[crown] = Vector3.ZERO
		_lower_edges[crown] = crown.basis * Vector3.UP * crown.get_aabb().position.y


func reset_simulation() -> void:
	field.breeze = _breeze
	_skipped = 0.0
	_update_time()
	rustle_speed = 0.0
	rustle_position = Vector3.ZERO
	for crown: Node3D in _crowns:
		crown.position = _crowns[crown]
		_rates[crown] = Vector3.ZERO


func _physics_process(delta: float) -> void:
	var time := field.elapsed
	_update_time()
	var passing := smoothstep(0.45, 1.0, -cos(time * TAU / interval))
	field.breeze = _breeze + crosswind * passing
	_sway(delta)


func wait_hours(hours: int) -> void:
	_skipped += clampi(hours, 0, Year.HOURS)
	_update_time()


func _update_time() -> void:
	var absolute := start_hour + field.elapsed * 24.0 / day_seconds + _skipped
	day = 1 + floori(absolute / 24.0)
	hour = fposmod(absolute, 24.0)
	var angle := Year.sun_angle(absolute)
	solar_axis = Vector3(-cos(angle), sin(angle) * 0.84, -0.54 * sin(angle)).rotated(Vector3.UP, _sun_angle.y - PI * 0.5).normalized()
	# The moon rises later on successive nights. Keep the sky continuous across midnight.
	var spin := absolute*TAU/24.
	phase = fposmod((absolute-24.)*TAU/(Year.YEAR*2.),TAU)
	var orbit := spin-phase
	lunar_axis = Vector3(sin(orbit),.89*cos(orbit),.43+.14*sin(phase)).rotated(Vector3.UP,_sun_angle.y-PI*.5).normalized()
	stars = Basis(Vector3(.17,.75,-.64).normalized(),spin+absolute*TAU/Year.YEAR)
	night = 1.0 - smoothstep(-0.33, 0.025, solar_axis.y)
	twilight = 1.0 - smoothstep(0.0, 0.41, absf(solar_axis.y))
	dusk = maxf(night, twilight)


static func stamp(value: float) -> String:
	var minutes := floori(value * 60.0) % 1440
	return "%02d:%02d" % [minutes / 60, minutes % 60]


static func period(value: float) -> String:
	if value < 5.0 or value >= 20.0:
		return "NIGHT"
	if value < 7.0:
		return "DAWN"
	if value < 12.0:
		return "MORNING"
	if value < 17.0:
		return "AFTERNOON"
	return "EVENING"


func _sway(delta: float) -> void:
	var center := Vector3.ZERO
	var total := 0.0
	rustle_speed = 0.0
	for crown: Node3D in _crowns:
		var rest := _crowns[crown]
		var edge := tree.to_global(rest + _lower_edges[crown])
		var air := field.sample_at(tree.to_global(rest))
		var low := field.sample_at(edge)
		var bend := tree.global_basis.inverse() * air.lerp(low, 0.55).limit_length(4.0) * rest.y * 0.036
		# The upper canopy lags behind lower foliage and springs back after the gust.
		var stiffness := 340.0 / rest.y
		_rates[crown] += ((rest + bend - crown.position) * stiffness - _rates[crown] * 9.0) * delta
		crown.position += _rates[crown] * delta
		var speed := maxf(low.length(), air.length()) + _rates[crown].length() * 0.45
		var weight := speed * speed
		center += edge * weight
		total += weight
		rustle_speed = maxf(rustle_speed, speed)
	if total > 0.0:
		rustle_position = center / total


func _process(delta: float) -> void:
	var time := field.elapsed
	var air := field.climate
	var cover := air.cover*(1.-smoothstep(air.CLOUD_BASE,air.CLOUD_TOP,air.altitude(field.player.position)))
	var shade := cover*smoothstep(-.33,.92,sin(time*.041)*cos(time*.024))
	var above := smoothstep(0.0, 0.31, solar_axis.y)
	var moon := night*smoothstep(.0,.32,lunar_axis.y)*(.58+.42*cos(phase))
	sun.light_energy = (1.89 - shade * .48) * above * (1.-cover*.41) + moon*.235*(1.-cover*.73)
	sun.shadow_opacity = lerpf(.97,.66,cover) * smoothstep(0.10, 0.41, solar_axis.y)
	sun.light_color = Color("ffe2b3").lerp(Color("ff9b59"), twilight).lerp(Color("a6bee1"), night)
	# Keep low sunlight warm without projecting the far ridge across the valley.
	var key := solar_axis if solar_axis.y >= 0.0 else lunar_axis
	key.y = maxf(0.46, key.y)
	sun.basis = Basis.looking_at(-key.normalized(), Vector3.UP)
