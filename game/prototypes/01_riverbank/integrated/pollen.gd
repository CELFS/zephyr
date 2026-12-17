extends MultiMeshInstance3D

const Plants := preload("../lightweight_objects/riverbank_plants.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Daylight := preload("daylight.gd")
const COUNT := 1650
const SUN := Color(1.64, 0.88, 0.25)
const ICE := Color(0.36, 1.45, 1.82)

class Burst:
	var point: Vector3
	var color: Color
	var age := 0.0
	var petals := false

@onready var plants: Plants = $"../Plants"
@onready var light: Daylight = $"../Daylight"
var _bursts: Array[Burst] = []
var _air: Array[Parts.Part] = []
var _index := 0
var _refresh := 0.0


func _ready() -> void:
	plants.planted.connect(_start.bind(false))
	plants.blooming.connect(_start.bind(true))
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var glow := ShaderMaterial.new()
	glow.shader = preload("pollen.gdshader")
	quad.material = glow
	batch.mesh = quad
	batch.instance_count = COUNT
	batch.visible_instance_count = 0
	multimesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _start(point: Vector3, luminous: bool, opening: bool) -> void:
	var burst := Burst.new()
	burst.point = point
	burst.color = ICE if luminous else SUN
	burst.petals = opening
	if _bursts.size() >= 46:
		_bursts.pop_front()
	_bursts.append(burst)


func reset_simulation() -> void:
	_air.clear()
	_bursts.clear()
	_refresh = 0.0
	multimesh.visible_instance_count = 0


func _spark(point: Vector3, size: float, color: Color) -> void:
	if _index >= COUNT:
		return
	multimesh.set_instance_transform(_index, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), point))
	multimesh.set_instance_color(_index, color)
	_index += 1


func _process(delta: float) -> void:
	_refresh -= delta
	var time := light.field.elapsed
	var eye := light.field.player.position
	if _refresh <= 0.0:
		_refresh = 0.09
		_air.clear()
		for part in plants.seeds.parts:
			if part.state == Parts.State.AIRBORNE and part.pose.origin.distance_squared_to(eye) < 900.0:
				_air.append(part)
	_index = 0
	for i in range(_bursts.size() - 1, -1, -1):
		var burst := _bursts[i]
		burst.age += delta
		var u := burst.age / (2.4 if burst.petals else 3.25)
		if u >= 1.0:
			_bursts.remove_at(i)
			continue
		if eye.distance_squared_to(burst.point) > 2601.0:
			continue
		var strength := 1.0 - smoothstep(0.54, 1.0, u)
		var root := burst.point + Vector3.UP * (0.11 if burst.petals else 0.16 + 0.86 * smoothstep(0.0,1.0,u))
		_spark(root, 0.74 * strength, burst.color)
		for j in 19:
			var angle := j * TAU / 19.0 + u * 3.0
			var spread := (0.12 + 0.56 * u) * (1.0 if burst.petals else 0.68)
			var shift := Vector3(cos(angle), 0.37 * sin(angle * 3.0), sin(angle)) * spread
			shift.y += u * (0.52 if burst.petals else 0.33) * sin(j * 2.4)
			_spark(root + shift, strength * (0.116 + 0.072 * cos(time * 7.1 + j)), burst.color)
	for part in _air:
		if part.state != Parts.State.AIRBORNE:
			continue
		var center := part.pose.origin + part.pose.basis.y * 0.104
		_spark(center, 0.215 if part.current == null else 0.104, Color(1.2,1.09,0.61))
		if part.current == null:
			_spark(center - part.velocity * 0.115, 0.084, SUN)
	for bloom in plants.sprouts:
		if bloom.age < 3.2:
			continue
		var at := bloom.stem.pivot.position + bloom.stem.pivot.basis.y * bloom.stem.length
		var amplitude := 0.81 + 0.19 * cos(time * 2.6 + bloom.first)
		if bloom.luminous:
			_spark(at, 0.68 * amplitude, ICE)
		elif light.night > 0.2:
			_spark(at, 0.28 * amplitude * light.night, SUN)
	for current in light.field.currents:
		for i in 22:
			var ratio := i / 22.0
			var angle := time * current.SPIN + TAU * ratio
			var point := current.spine(ratio * TAU)
			var shift := Vector3(cos(angle), sin(angle * 1.5) * 0.47, sin(angle)) * current.radius
			_spark(point + shift, 0.084 * current.support, ICE)
	multimesh.visible_instance_count = _index
