extends RefCounted

const SPIN := 2.7

var center: Vector3
var velocity := Vector3.ZERO
var radius: float
var support := 1.0
var releasing := false
var anchored := false
var seasons := 0
var family := 0


func _init(origin: Vector3, orbit_radius: float) -> void:
	center = origin
	radius = orbit_radius


func next_center(destination: Vector3, delta: float) -> Vector3:
	var step := (destination - center) * (1.0 - exp(-10.0 * delta))
	return center + step.limit_length(30.0 * delta)


func advance(position: Vector3, delta: float) -> void:
	velocity = (position - center) / delta
	center = position


# Store the stroke relative to its leading end so it can be carried or parked.
const MAX_SAMPLES := 80
enum Form { FREE, WREATH, FISH, SPIRAL, WHALE, BLOSSOM, SWALLOW }
var form := Form.FREE
var drawing := false
var _orientation := Basis.IDENTITY
var _pulse := 0.
var _stroke := PackedVector3Array()
var _tip: Vector3
var _previous := PackedVector3Array()
var _blend := 1.0
var magnification := 1.
var turn := 0.
var drift := false
var layers: Array[PackedVector3Array] = []


func change_form(view: Basis) -> void:
	choose((form+1)%Form.size(),view)


func choose(index: int,view: Basis) -> void:
	_snapshot()
	layers.clear()
	form = index as Form
	_orientation = view.orthonormalized()
	_pulse = 0.
	_stroke.clear()
	drawing = false


func _snapshot() -> void:
	var prior := PackedVector3Array()
	for j in 49:
		prior.append(spine(TAU*j/48.)-center)
	_previous = prior
	_blend = 0.


func _figure(phase: float) -> Vector3:
	var t := phase+_pulse*.52
	match form:
		Form.WREATH:
			var reach := .85+.063*sin(phase*7.)
			return Vector3(reach*cos(t),reach*sin(t),.094*sin(3.*t))
		Form.FISH:
			var u := cos(phase)
			var tail := smoothstep(.48,1.,u)
			var breadth := .49*(1.-smoothstep(.03,.57,u))+.066+tail*.69
			return Vector3(u*1.16,breadth*sin(phase),.36*tail*sin(_pulse*4.3)+.063*sin(phase*5.))
		Form.WHALE:
			var u := cos(phase)
			var tail := smoothstep(.24,.92,u)
			var fin := smoothstep(.68,.95,u)
			var back := sin(phase)*(.57-.46*tail)
			var lobes := sin(phase)*fin*1.74
			return Vector3(1.63*u,back+.16*tail+.27*tail*sin(_pulse*2.7)+.047*sin(_pulse),lobes+.15*tail*cos(_pulse*2.7))
		Form.BLOSSOM:
			var radius_at := .72+.32*cos(phase*5.)
			var angle := phase+_pulse*.16
			return Vector3(radius_at*cos(angle),radius_at*sin(angle),.29*cos(phase*5.)+.11*sin(_pulse*2.))
		Form.SWALLOW:
			var wing := sin(phase)
			var span := absf(wing)
			var fork := smoothstep(.89,.98,cos(phase))*.74
			return Vector3(wing*1.43,span*span*.68*sin(_pulse*4.-span)+.14*span,cos(phase)*(.32+.15*span)+span*span*.6+fork*(.6+span*3.))
		Form.SPIRAL:
			var r := .18+.84*phase/TAU
			return Vector3(r*cos(phase*2.64+_pulse),r*sin(phase*2.64+_pulse),.54-phase/TAU)
	return Vector3.ZERO


func grip(phase: float) -> float:
	if releasing and form==Form.WHALE:
		# The nose gives way first. A hard drop still lets everything go at once.
		return smoothstep(.0,.29,support-.35*(1.-cos(phase)))
	return support


func add_layer() -> void:
	if _stroke.size()>1:
		_snapshot()
		if layers.size()>=3:
			layers.pop_front()
		var layer := PackedVector3Array()
		for p in _stroke:
			layer.append(p-_tip)
		layers.append(layer)
		_stroke.clear()
		drawing = false


func trace() -> void:
	if not drawing:
		if form!=Form.FREE or _stroke.size()>1:
			_snapshot()
		form = Form.FREE
		_stroke = PackedVector3Array([center])
		_tip = center
		drawing = true
	while _tip.distance_to(center) >= 0.10:
		_tip = _tip.move_toward(center, 0.10)
		_stroke.append(_tip)
		if _stroke.size() > MAX_SAMPLES:
			_stroke.remove_at(0)


func reshape(delta: float) -> void:
	_pulse += delta
	if drift:
		turn = fposmod(turn+delta*.54,TAU)
	if _blend < 1.0:
		_blend = minf(1.0, _blend + delta)
		if _blend == 1.0:
			_previous.clear()


func _along(path: PackedVector3Array, phase: float) -> Vector3:
	var index := phase / TAU * (path.size() - 1)
	var i := mini(floori(index), path.size() - 2)
	return path[i].lerp(path[i + 1], index - i)


func spine(phase: float) -> Vector3:
	var offset := _along(_stroke, phase) - _tip if _stroke.size() > 1 else Vector3.ZERO
	if form!=Form.FREE:
		offset = _orientation*_figure(phase)
	elif not layers.is_empty():
		var tracks := layers.size()+int(_stroke.size()>1)
		var slot := clampi(floori(phase/TAU*tracks),0,tracks-1)
		var u := clampf(phase*tracks-slot*TAU,0.,TAU)
		offset = _along(layers[slot],u) if slot<layers.size() else _along(_stroke,u)-_tip
	offset = offset.rotated(Vector3.UP,turn)*magnification
	if _blend < 1.0:
		offset = _along(_previous, phase).lerp(offset, _blend)
	return center + offset


func trail_samples() -> int:
	if form!=Form.FREE or not layers.is_empty():
		return 5
	return mini(6, floori(_stroke.size() / 12.0))


func sample(point: Vector3, phase: float, elapsed: float) -> Vector3:
	# Each streamline has a slightly different radius and vertical phase.
	var angle := phase + elapsed * SPIN
	var ring := radius * (0.71 + 0.28 * sin(phase * 3.0))
	var offset := Vector3(cos(angle) * ring, 0.10 * sin(angle + phase), sin(angle) * ring)
	if form!=Form.FREE:
		offset *= .16
	elif _stroke.size() > 1 or not layers.is_empty():
		offset *= 0.34
	var tangent := Vector3(-offset.z, 0.0, offset.x) * SPIN
	return velocity + tangent + (spine(phase) + offset - point).limit_length(1.8) * 7.0
