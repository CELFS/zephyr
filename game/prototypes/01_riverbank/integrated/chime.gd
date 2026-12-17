extends Node3D

const Shapes := preload("shapes.gd")
const WINDWARD := Vector3(1.36,2.57,2.55)
const COPPER := Color("b2713b")
signal called
signal response
var _tongue: MeshInstance3D
var _impact := AudioStreamPlayer3D.new()
var _angle := 0.
var _speed := 0.
var _touch := false
var _age := 0.
var _knocks := 0
var waiting := false
var replied := false


func _ready() -> void:
	position = WINDWARD
	var shell := Shapes.new()
	shell.rod(Vector3.UP*.82,Vector3.ZERO,.011,Color("725035"))
	shell.rod(Vector3.ZERO,Vector3.DOWN*.057,.054,COPPER,1.48,14)
	for k in 18:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/18.)
		var next := axis.rotated(Vector3.UP,TAU/18.)
		var root := Vector3.DOWN*.054
		var lip := Vector3.DOWN*.239
		shell.quad(root+axis*.08,lip+axis*.144,lip+next*.144,root+next*.08,Color("468376"))
		shell.rod(lip+axis*.144,lip+next*.144,.012,COPPER,1.,5)
	shell.place(self)
	var tongue := Shapes.new()
	tongue.rod(Vector3.ZERO,Vector3.DOWN*.81,.008,Color("876b3f"))
	tongue.oval(Vector3.DOWN*.267,Vector3.ONE*.051,COPPER)
	for j in 6:
		var top := Vector3(0,-.74-j*.071,.017*sin(j))
		var foot := Vector3(.0,-.811-j*.071,.017*sin(j+1))
		tongue.quad(top-Vector3.RIGHT*.062,top+Vector3.RIGHT*.062,foot+Vector3.RIGHT*.062,foot-Vector3.RIGHT*.062,Color("d45733") if j!=4 else Color("f7d48b"))
	_tongue = tongue.place(self)
	add_child(_impact)
	_impact.bus = &"Vegetation"
	_impact.unit_size = 3.
	_impact.max_distance = 24.
	_impact.volume_db = -12.
	_impact.stream = _knock()


# One short ceramic impact with a dry wooden attack.
func _knock() -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 24000
	var samples := PackedByteArray()
	samples.resize(24000)
	var rng := RandomNumberGenerator.new()
	rng.seed = 812
	for i in 12000:
		var t := float(i)/sound.mix_rate
		var click := rng.randf_range(-1.,1.)*exp(-t*135.)
		var ring := .53*sin(9934.*t)*exp(-14.*t)+.27*sin(17438.*t)*exp(-24.*t)+.16*sin(25661.*t)*exp(-38.*t)
		samples.encode_s16(i*2,roundi(17500.*(click*.5+ring)))
	sound.data = samples
	return sound


func reset_simulation() -> void:
	_speed = 0.
	_angle = 0.
	_touch = false
	_age = 0.
	_knocks = 0
	waiting = false
	replied = false
	_tongue.rotation = Vector3.ZERO
	_impact.stop()


func advance(wind: Vector3, delta: float) -> void:
	_age += delta
	var force := wind.length()
	if force<.36:
		_touch = false
	if not _touch and not waiting and force>.89 and _age>.29:
		_touch = true
		_knocks = 1 if _age>4.7 else _knocks+1
		_age = 0.
		_strike()
		if _knocks==2:
			waiting = true
			called.emit()
	_speed += (-29.*_angle-2.38*_speed+clampf(wind.x*3.,-8.,8.))*delta
	_angle += _speed*delta
	_tongue.rotation.z = _angle
	_tongue.rotation.x = lerpf(_tongue.rotation.x,clampf(-wind.z*.18,-.75,.75),delta*4.)


func answer() -> void:
	_strike()
	_speed = -3.72
	waiting = false
	replied = true
	_age = 0.
	_knocks = 0
	response.emit()


func _strike() -> void:
	_speed = 4.2
	if DisplayServer.get_name()!="headless":
		_impact.play()
