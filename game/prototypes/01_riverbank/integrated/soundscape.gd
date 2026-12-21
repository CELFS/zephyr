extends Node3D

const WindSystem := preload("res://systems/wind/wind_system.gd")
const Meadow := preload("res://prototypes/01_riverbank/grass/meadow.gd")
const Daylight := preload("res://prototypes/01_riverbank/integrated/daylight.gd")
const Valley := preload("res://prototypes/01_riverbank/flight/valley.gd")
const NightPost := preload("night_post.gd")
const Encounters := preload("encounters.gd")
@onready var places: Encounters = $"../Encounters"
const Days := preload("days_out.gd")
var days: Days
var close := preload("close_sounds.gd").new()
var _indoors := false
var _crackle := .0
var _cloth_pull := .0
var _rain: AudioStreamPlayer3D
var _fabric: AudioStreamPlayer3D
var _canopy: AudioStreamPlayer3D
var _mill: AudioStreamPlayer3D
var _silk: AudioStreamPlayer3D
var _scull: AudioStreamPlayer3D
var _pages: AudioStreamPlayer3D
@onready var post: NightPost = $"../NightPost"
@onready var home: Node3D = $"../Homestead"
const WIND := preload("res://audio/riverbank/wind.wav")
const STREAM := preload("res://audio/riverbank/stream.wav")
const RUSTLE := preload("res://audio/riverbank/rustle.wav")
const PAPER := preload("res://audio/riverbank/paper.wav")

@export var field: WindSystem
@export var valley: Valley
@export var meadow: Meadow
@export var daylight: Daylight
@export var boat: RigidBody3D
@export var camera: Camera3D

var _air: AudioStreamPlayer3D
var _water: AudioStreamPlayer3D
var _shore: AudioStreamPlayer3D
var _ripples: AudioStreamPlayer3D
var _grass: AudioStreamPlayer3D
var _leaves: AudioStreamPlayer3D
var _paper: AudioStreamPlayer3D
var _cloth: AudioStreamPlayer3D
var _roots: Dictionary[Vector2i,PackedVector3Array] = {}
var _last_contact := -1.0
var _last_sample := -1.0
var _reed_gap := .0
var _bow_gap := .0
var _wash := .0
var _sources: Array[AudioStreamPlayer3D] = []
var _obscured: Dictionary[AudioStreamPlayer3D,bool] = {}
var _next_voice := 0
var _flutter_time := .0


func _ready() -> void:
	close.setup(self)
	_rain = _voice(preload("res://audio/riverbank/rain.wav"),&"Water",2.4,12.)
	_fabric = _voice(preload("res://audio/riverbank/cloth.wav"),&"Vegetation",1.6,8.)
	_scull = _voice(preload("res://audio/riverbank/shore.wav"), &"Water", 2.7, 18.0)
	_pages = _voice(PAPER, &"Contact", 1.5, 8.0)
	home.connect("page_opened", _turn.bind(home))
	post.connect("letter_opened", _turn.bind(post))
	_canopy = _voice(RUSTLE, &"Vegetation", 3.0, 16.0)
	_mill = _voice(preload("res://audio/riverbank/mill.wav"), &"Water", 2.4, 15.0)
	_silk = _voice(preload("res://audio/riverbank/cloth.wav"), &"Vegetation", 2.0, 10.0)
	_air = _voice(WIND, &"Wind", 1.65, 23.0)
	_water = _voice(STREAM, &"Water", 2.7, 21.0)
	_shore = _voice(preload("res://audio/riverbank/shore.wav"), &"Water", 4., 32.)
	_ripples = _voice(preload("res://audio/riverbank/shore.wav"), &"Water", 3.6, 14.0)
	_ripples.pitch_scale = 1.35
	_grass = _voice(preload("res://audio/riverbank/grass.wav"), &"Vegetation", 2.4, 13.0)
	_leaves = _voice(RUSTLE, &"Vegetation", 3.0, 17.0)
	_leaves.pitch_scale = 0.76
	_cloth = _voice(preload("res://audio/riverbank/cloth.wav"), &"Vegetation", 2.4, 12.0)
	_cloth.global_position = valley.get_node("Cottage").to_global(Vector3(-2.4, 1.68, 5.15))
	_paper = _voice(PAPER, &"Contact", 3.0, 14.0)
	_sources.assign([_water,_shore,_ripples,_leaves,_grass,_cloth,_canopy,_scull,_mill,_silk])
	boat.max_contacts_reported = 4
	boat.contact_monitor = true
	boat.body_entered.connect(_contact)
	_index_grass.call_deferred()


func _index_grass() -> void:
	for point in meadow.sample_roots:
		var p := meadow.to_global(point)
		var key := Vector2i(floori(p.x/10.),floori(p.z/10.))
		if not _roots.has(key): _roots[key] = PackedVector3Array()
		_roots[key].append(p)


func _voice(sound: AudioStreamWAV, bus: StringName, near_distance: float, reach: float) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = sound
	voice.bus = bus
	voice.unit_size = near_distance
	voice.max_distance = reach
	voice.volume_db = -80.0
	voice.max_db = -8.0
	add_child(voice)
	if sound != PAPER and DisplayServer.get_name() != "headless":
		voice.play(fposmod(get_child_count()*1.73,sound.get_length()))
	return voice


func reset_simulation() -> void:
	_reed_gap = .0
	_bow_gap = .0
	_wash = .0
	# Keep the ambience loops and bus mute state. Drop any contact from the old run.
	close.reset()
	_obscured.clear()
	_flutter_time = .0
	_next_voice = 0
	_cloth_pull = .0
	_paper.stop()
	_pages.stop()
	_last_contact = -1.0
	_last_sample = -1.0
	for voice: AudioStreamPlayer3D in get_children():
		voice.volume_db = -80.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_sound"):
		var bus := AudioServer.get_bus_index(&"Riverbank")
		AudioServer.set_bus_mute(bus, not AudioServer.is_bus_mute(bus))


func _turn(source: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_pages.global_position = source.global_position + Vector3.UP
	_pages.volume_db = -13.0
	_pages.pitch_scale = 1.33
	_pages.play()


func _contact(_body: Node) -> void:
	if DisplayServer.get_name() == "headless" or field.elapsed - _last_contact < 0.22:
		return
	_last_contact = field.elapsed
	_paper.global_position = boat.global_position
	_paper.volume_db = linear_to_db(clampf(boat.linear_velocity.length() * 0.65, 0.08, 0.75))
	_paper.play()


func _physics_process(_delta: float) -> void:
	var active := get_viewport().get_camera_3d()
	var ear := active.global_position if active else camera.global_position
	var dt := minf(field.elapsed - _last_sample, 0.1)
	if dt < 0.03:
		return
	_last_sample = field.elapsed
	if days:
		_indoors = days.hearths.inside(ear)
		var fall := field.climate.falling(ear)
		var wet := fall*(1.-field.climate.frost)
		var height := ear.y-field.climate.altitude(ear)
		close.advance(dt,ear,wet,_indoors,height)
		var front := field.climate.flow(ear).slide(Vector3.UP).limit_length(2.)
		_rain.global_position = ear+Vector3.UP*1.8-front*.76
		_rain.pitch_scale = .63 if _indoors else lerpf(1.,.72,field.climate.frost)
		_level(_rain,(wet+.18*(fall-wet))*(.19 if _indoors else .45),dt)
		_crackle -= dt
		var flutter := .0
		for r in days.hearths.rooms:
			if r.root.global_position.distance_squared_to(ear)>64.: continue
			if r.fire>.12 and _crackle<=.0:
				close.hit(r.flame.global_position,close.Kind.EMBERS,.43*r.fire)
				_crackle = .56+.47*(1.+sin(field.elapsed*3.41))
			var strength := r.stir/(1.+.11*r.curtain.global_position.distance_squared_to(ear))
			if strength>flutter:
				flutter = strength
				_fabric.global_position = r.curtain.global_position
		if flutter>.45 and _cloth_pull<=.45:
			close.hit(_fabric.global_position,close.Kind.CLOTH,.32)
		_cloth_pull = flutter
		_fabric.pitch_scale = .67+.32*flutter
		_level(_fabric,.46*flutter,dt)
		for a in days.people:
			if not a.body.visible or a.body.global_position.distance_squared_to(ear)>=49.: continue
			if a.gear.bicycle.visible or a.action==Days.Hobby.RIDE or a.lying>.0: continue
			var snow := .0 if a.indoors else field.climate.snow[field.climate.slot(a.body.position)]
			var damp := wet>.18 or valley.water_distance(a.body.position)<.32
			close.foot(a.body,a.body.stride,a.body.pace,snow,a.indoors,damp,a.indoors!=_indoors)
	_listen(ear,dt)
	_stream(ear, dt)
	var hull := post.skiff
	if hull.visible:
		_scull.global_position = hull.global_position
		_scull.pitch_scale = 0.75 + 0.06 * sin(field.elapsed * 3.55)
		_level(_scull, 0.48 * pow(maxf(0.0, sin(field.elapsed * 3.55)), 2.0), dt)
	else:
		_level(_scull, 0.0, dt)
	_wind(ear, dt)
	_rustle(ear, dt)
	if places.kite.sail:
		_canopy.global_position = places.grove.position + Vector3.UP * 1.4
		var shake := field.sample_at(_canopy.global_position).length()
		_canopy.pitch_scale = 0.68 + 0.16 * minf(shake, 3.0)
		_level(_canopy,.38*smoothstep(.42,2.7,shake),dt)
		_mill.global_position = places.bend + Vector3(3.36, 0.48, 1.98)
		_mill.pitch_scale = 0.74 + 0.1 * sin(field.elapsed * 3.8)
		_level(_mill, 0.29 + 0.045 * cos(field.elapsed * 5.6), dt)
		_silk.global_position = places.kite.sail.global_position
		_silk.pitch_scale = 1.62
		_level(_silk,.34*smoothstep(.5,2.6,field.sample_at(_silk.global_position).length()),dt)
	var tug := field.sample_at(_cloth.global_position).length()
	_cloth.pitch_scale = 0.52 + 0.16 * minf(tug, 3.0)
	_level(_cloth, 0.48 * smoothstep(.43,2.5,tug), dt)


# Check one active source per tick. Water and vegetation do not block sound.
func _listen(ear: Vector3,dt: float) -> void:
	var voice := _sources[_next_voice]
	_next_voice = (_next_voice+1)%_sources.size()
	var gap := ear.distance_squared_to(voice.global_position)
	if voice.volume_db> -58. and gap>.36 and gap<voice.max_distance*voice.max_distance:
		var ray := PhysicsRayQueryParameters3D.create(ear,voice.global_position+Vector3.UP*.12,1)
		_obscured[voice] = not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	else: _obscured[voice] = false
	_flutter_time -= dt
	if _flutter_time>.0 or _indoors: return
	_flutter_time = .16
	for flow in field.currents:
		if flow.releasing or flow.design.is_empty() or flow.center.distance_squared_to(ear)>64.: continue
		for part: Array in flow.design:
			if part[1]!=WindSystem.Current.Motion.BEAT: continue
			close.hit(flow.center,close.Kind.FLUTTER,.093+.071*minf(1.,flow.velocity.length()))
			_flutter_time = 1.36
			return


func _level(voice: AudioStreamPlayer3D, gain: float, dt: float) -> void:
	if _indoors and voice!=_rain and voice!=_fabric: gain *= .32
	if _obscured.has(voice):
		var behind := _obscured[voice]
		var cutoff := 1450. if behind else (3600. if _indoors else 11500.)
		voice.attenuation_filter_cutoff_hz = lerpf(voice.attenuation_filter_cutoff_hz,cutoff,1.-exp(-dt*11.))
		if behind: gain *= .47
	var level := db_to_linear(voice.volume_db)
	var rate := 26.0 if gain > level else 7.0
	voice.volume_db = linear_to_db(maxf(0.0001, lerpf(level, gain, 1.0 - exp(-rate * dt))))


func _stream(ear: Vector3, dt: float) -> void:
	# Project onto the bending centerline instead of following the camera's Z.
	var water := post.river
	if ear.z>172.:
		var coast := Vector2(ear.x,Valley.Country.shore(ear.x))
		var light := Vector2(Valley.Country.LIGHT.x,Valley.Country.LIGHT.z)
		var xz := Vector2(ear.x,ear.z)
		var axis := (xz-light).normalized().rotated(.42)
		var island := light+(axis/(axis/Vector2(36.,25.)).length()).rotated(-.42) if not axis.is_zero_approx() else light+Vector2(0,25)
		if island.distance_squared_to(xz)<coast.distance_squared_to(xz): coast = island
		if coast.distance_to(xz)<32.:
			var lap := .5+.5*sin(field.elapsed*1.32+coast.y*.42+coast.x*.16)
			_shore.global_position = Vector3(coast.x,Valley.Country.SEA,coast.y)
			_shore.pitch_scale = .92+.08*lap
			_level(_shore,.24+.19*lap,dt)
			_level(_water,0.,dt)
			_level(_ripples,.0,dt)
			return
	_level(_shore,0.,dt)
	var flow := .19+.055*sin(field.elapsed*.49+ear.z*.12)
	var route := water.nearest_channel(ear)
	if not is_equal_approx(route.x, valley.stream_x(ear.z)):
		_water.global_position = Vector3(route.x, valley.waterline(ear.z)+.05, ear.z)
		_level(_water, flow*.84, dt)
		_surface_ripples(ear, ear.z, dt, true)
		return
	var z := clampf(ear.z, -Valley.HALF_LENGTH, Valley.HALF_LENGTH)
	for i in 3:
		var slope := valley.stream_x(z + 0.5) - valley.stream_x(z - 0.5)
		var step := ((ear.x - valley.stream_x(z)) * slope + ear.z - z) / (1.0 + slope * slope)
		z = clampf(z + step, -Valley.HALF_LENGTH, Valley.HALF_LENGTH)
	_water.global_position = Vector3(valley.stream_x(z), valley.waterline(z)+.05, z)
	_level(_water, flow, dt)
	_surface_ripples(ear, z, dt)


func _surface_ripples(ear: Vector3, nearest: float, dt: float, side_stream := false) -> void:
	# Sample across the bend so a stroke that only clips the bank is audible there.
	var center := Vector3.ZERO
	var total := 0.0
	var peak := 0.0
	if field.count > 0 and absf(ear.y) < _ripples.max_distance:
		for row in range(-4, 5):
			var z := nearest + row * 1.5
			if absf(z) > Valley.HALF_LENGTH:
				continue
			var route := post.river.nearest_channel(Vector3(ear.x, 0, z)) if side_stream else Vector2(valley.stream_x(z), Valley.STREAM_HALF_WIDTH)
			var x := route.x
			for column in range(-3, 4):
				var point := Vector3(x + column * route.y * 0.3, valley.waterline(z), z)
				var distance := ear.distance_squared_to(point)
				if distance >= _ripples.max_distance * _ripples.max_distance:
					continue
				var speed := field.sample_at(point, false).length()
				var weight := speed * speed / (1.0 + distance * 0.05)
				center += point * weight
				total += weight
				peak = maxf(peak, speed)
	if total > 0.0:
		var blend := 1.0 - exp(-24.0 * dt) if _ripples.volume_db > -55.0 else 1.0
		_ripples.global_position = _ripples.global_position.lerp(center / total, blend)
	var pressure := peak / (1.0 + peak)
	_ripples.pitch_scale = 1.35 + 0.34 * pressure
	_level(_ripples, pressure * 0.52, dt)


func _wind(ear: Vector3, dt: float) -> void:
	var pilot := field.player as FlightPlayer
	var drift := field.player.get_real_velocity()
	if pilot.listening: drift = Vector3.ZERO
	var height := field.climate.altitude(ear)
	var exposed := smoothstep(8.,field.climate.CLOUD_TOP,height)
	var wind := field.breeze+field.climate.flow(ear)*(.18+.48*exposed)
	var center := ear-(wind-drift*.16).normalized()*1.5
	var weight := 0.12
	var peak := 0.0
	for i in field.count:
		var region := field.regions[i]
		var point := Vector3(region.x, region.y, region.z)
		var flow := field.flows[i]
		var force := absf(flow.w) * (0.5 if i < field.swirl_count else Vector3(flow.x, flow.y, flow.z).length())
		var amount := force / (1.0 + ear.distance_squared_to(point) * 0.06)
		weight += amount
		center = center.lerp(point, amount / weight)
		peak = maxf(peak, amount)
	_air.global_position = center
	var intensity := minf(1.0, peak / (3.5 + peak) + drift.length() * 0.028)
	var scale_air := pilot.scale_air
	_air.pitch_scale = clampf(.87+intensity*.32-.12*log(scale_air)+.16*exposed-.12*field.climate.mist,.58,1.58)
	_wash = lerpf(_wash,intensity,1.-exp(-dt*(6. if intensity>_wash else 2.3)))
	# Let still air fall silent between gusts. Keep flight and player strokes distinct.
	var gust := smoothstep(.48,2.6,wind.length())*(.12+.16*exposed)
	_level(_air,gust+_wash*.48,dt)
	_bow_gap -= dt
	if _bow_gap<=.0 and boat.global_position.distance_squared_to(ear)<81.:
		var speed := boat.linear_velocity.length()
		if speed>.17:
			close.hit(boat.global_position,close.Kind.LAP,minf(.34,.059+.25*speed))
			_bow_gap = 1.28/(.68+speed)+.17*sin(field.elapsed*3.)


func _rustle(ear: Vector3, dt: float) -> void:
	var origin := Vector3.ZERO
	var energy := 0.0
	var peak := 0.0
	var origin_cell := Vector2i(floori(ear.x/10.),floori(ear.z/10.))
	for x in range(-1,2):
		for z in range(-1,2):
			var cell := origin_cell+Vector2i(x,z)
			if not _roots.has(cell): continue
			for root in _roots[cell]:
				var distance := ear.distance_squared_to(root)
				if distance > 81.0:
					continue
				var speed := field.sample_at(root).length()
				var weight := speed * speed * (1.0 - distance / 81.0)
				origin += root * weight
				energy += weight
				peak = maxf(peak, speed)
	if energy > 0.0:
		_grass.global_position = origin / energy + Vector3.UP * 0.25
	var brush := (field.player as FlightPlayer).brush_drag
	var pressure := maxf(brush*.89,peak / (3.0 + peak))
	_reed_gap -= dt
	if energy>.13 and _reed_gap<=.0 and pressure>.31:
		close.hit(_grass.global_position,close.Kind.REEDS,pressure*.33)
		_reed_gap = 1.35-.59*pressure+.18*cos(ear.x)
	_grass.pitch_scale = 1.02 + 0.31 * pressure
	_level(_grass,.65*smoothstep(.15,.68,pressure)*smoothstep(.08,.65,energy),dt)
	var canopy := daylight.rustle_speed
	var rustle := canopy / (1.8 + canopy)
	_leaves.global_position = daylight.rustle_position
	_leaves.pitch_scale = 0.71 + 0.19 * rustle
	_level(_leaves,.34*smoothstep(.2,.74,rustle),dt)


func _exit_tree() -> void:
	for voice: AudioStreamPlayer3D in get_children():
		voice.stop()
