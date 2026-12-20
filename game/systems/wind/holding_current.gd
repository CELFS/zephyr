extends RefCounted

const SPIN := 2.7

var breath := preload("wind_memory.gd").new()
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
enum Form { FREE, WREATH, FISH, SPIRAL, WHALE, BLOSSOM, SWALLOW, RAY, DRAGONFLY, FEATHER, LANTERN, HELIX, WAVE, MAPLE }
# Each line keeps its own local coordinates, motion and preferred material.
enum Motion { STILL, SWAY, BEAT, BLOOM }
const Rig := preload("wind_rig.gd")
var rig := Rig.new()
var span := .0
var stroke_lengths := PackedFloat32Array()
var total_length := .0
var coatings := Vector3.ZERO
var fins := .0
var foothold := .0
var wings := .0
const Catalogue := preload("shape_catalogue.gd")
var motif := ""
var style := ""
var next_trick := .0
var audience_until := .0
var audience := -1
var next_duet := .0
var lead := -1
var talent := ""
var flourish := 0.
var next_move := .0
var pollen_source := Vector3.INF
var gesture := Vector3.ZERO
var design: Array = []:
	set(value):
		design = value
		Rig.prepare(design)
		lead = Rig.lead(design)
		talent = Catalogue.talent(design,lead)
		next_move = .0
		flourish = 0.
		pollen_source = Vector3.INF
		gesture = Vector3.ZERO
		if lead>=0:
			for sample: Vector3 in design[lead][Rig.GESTURE]:
				if sample.length_squared()>gesture.length_squared(): gesture = sample
		audience_until = .0
		audience = -1
		motif = design[0][Rig.PRESET] if not design.is_empty() else ""
		style = Catalogue.STYLES.get(motif,"")
		rig.solve(design,_pulse,true)
		span = .0
		coatings = Vector3.ZERO
		fins = .0
		foothold = .0
		wings = .0
		stroke_lengths.clear()
		total_length = .0
		for part: Array in design:
			var points: PackedVector3Array = part[0]
			var length := .0
			for j in range(1,points.size()):
				length += points[j].distance_to(points[j-1])
			stroke_lengths.append(length)
			total_length += length
			var size := clampf(float(part[Rig.RADIUS])/.105,.22,1.)
			if Rig.COATINGS.has(part[2]):
				coatings += Rig.COATINGS[part[2]][2]*size
			match part[Rig.ROLE]:
				Rig.Role.FIN: fins = minf(1.,fins+size)
				Rig.Role.FOOT: foothold = minf(1.,foothold+size)
				Rig.Role.WING: wings = minf(1.,wings+size)
				Rig.Role.FREE:
					if part[1]==Motion.BEAT: wings = 1.
			for p: Vector3 in part[0]:
				span = maxf(span,absf(p.x)+part[Rig.RADIUS])
		coatings = coatings.limit_length(1.)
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
	design = []
	breath.folded = false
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
		Form.RAY:
			var span := sin(phase)
			var edge := absf(span)
			return Vector3(1.71*span,.45*edge*edge*sin(3.6*_pulse-edge*2.),.65*cos(phase)+.83*edge*edge+1.1*pow(maxf(0.,cos(phase)),22.))
		Form.DRAGONFLY:
			var wing := sin(phase*2.)
			var beat := sin(_pulse*9.1)
			return Vector3(1.34*wing,.45*absf(wing)*beat,.29*sin(phase*4.)+.62*cos(phase)+.65*pow(maxf(0.,cos(phase)),14.))
		Form.FEATHER:
			var u := cos(phase)
			var vane := sin(phase)*(.32+.07*cos(phase*24.))
			return Vector3(u*1.46,vane+.21*u*u,.18*sin(phase+_pulse*1.36))
		Form.LANTERN:
			var h := cos(phase)
			var ring := .71*absf(sin(phase))+.09
			return Vector3(ring*cos(phase*9.),h+.09*sin(_pulse*1.61),ring*sin(phase*9.))
		Form.HELIX:
			var rise := phase/PI if phase<PI else 2.-phase/PI
			var twist := rise*TAU*1.75+_pulse+(.0 if phase<PI else PI)
			return Vector3(.61*cos(twist),2.64*(rise-.5),.61*sin(twist))
		Form.WAVE:
			return Vector3(1.53*(phase/PI-1.),.44*sin(phase*2.-_pulse*2.6),.16*cos(phase*2.-_pulse*2.6))
		Form.MAPLE:
			var blade := .52+.58*pow(absf(cos(phase*2.5)),3.)+.049*sin(phase*35.)
			return Vector3(sin(phase)*blade,cos(phase)*blade+.11-.77*pow(maxf(0.,-cos(phase)),64.),.14*sin(phase*3.+_pulse))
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
		design = []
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
	flourish = maxf(0.,flourish-delta)
	_pulse += delta*breath.spin*breath.strength*(1.+flourish*1.75)
	breath.angle = fposmod(breath.angle+delta*SPIN*breath.spin*breath.strength,TAU)
	if drift:
		turn = fposmod(turn+delta*.54*breath.spin,TAU)
	if _blend < 1.0:
		_blend = minf(1.0, _blend + delta)
		if _blend == 1.0:
			_previous.clear()


func _along(path: PackedVector3Array, phase: float) -> Vector3:
	var index := phase / TAU * (path.size() - 1)
	var i := mini(floori(index), path.size() - 2)
	return path[i].lerp(path[i + 1], index - i)


static func animate(point: Vector3,motion: int,u: float,t: float) -> Vector3:
	match motion:
		Motion.SWAY:
			point.y += .18*u*sin(t*3.6-u*3.)
			point.z += .31*u*sin(t*3.6-u*2.)
		Motion.BEAT:
			var flex := sin(t*4.6-absf(point.x)*.63)
			point.y += absf(point.x)*.27*flex
			point.z += absf(point.x)*.33*flex
		Motion.BLOOM:
			point *= .93+.16*sin(t*2.6)
	return point


func spine(phase: float) -> Vector3:
	var offset := _along(_stroke, phase) - _tip if _stroke.size() > 1 else Vector3.ZERO
	if form!=Form.FREE:
		var figure := _figure(phase)
		figure.x *= (-1. if breath.mirror else 1.)*(1.-.69*breath.squeeze)
		figure.y *= 1.-.21*breath.squeeze
		offset = _orientation*figure.rotated(Vector3.BACK,breath.tilt)
	elif not layers.is_empty():
		var tracks := layers.size()+int(_stroke.size()>1)
		var slot := clampi(floori(phase/TAU*tracks),0,tracks-1)
		var u := clampf(phase*tracks-slot*TAU,0.,TAU)
		offset = _along(layers[slot],u) if slot<layers.size() else _along(_stroke,u)-_tip
	if not design.is_empty():
		var cursor := clampf(phase/TAU*design.size(),.0,design.size()-.00001)
		var line: Array = design[floori(cursor)]
		var u := cursor-floorf(cursor)
		rig.solve(design,_pulse)
		offset = rig.frames[floori(cursor)]*Rig.sample(line[0],u)
		offset.x *= 1.-.73*breath.squeeze
		offset = _orientation*offset.rotated(Vector3.BACK,breath.tilt)
	if breath.folded and not layers.is_empty():
		var reach := absf(offset.x)
		offset.y += reach*.44*sin(_pulse*3.6-reach*1.7)
		offset.z += reach*.19*cos(_pulse*2.4+phase*2.)
		offset.x *= 1.-.73*breath.squeeze
		offset = _orientation*offset.rotated(Vector3.BACK,breath.tilt)
	if breath.weave>0:
		var empty := design.is_empty() and form==Form.FREE and layers.is_empty() and _stroke.size()<2
		var axis := _orientation
		var t := phase+_pulse*.29
		if empty:
			offset = axis*Vector3(cos(phase),sin(phase),0.)
		match breath.weave:
			1:
				offset += axis*Vector3(.21*cos(phase*7.+_pulse),.21*sin(phase*7.+_pulse),.45*cos(t*6.))
			2:
				offset *= .81+.34*sin(phase*8.+_pulse)
				offset += axis.z*.34*cos(phase*4.+_pulse)
			3:
				offset = offset.rotated(axis.y,.48*sin(t*2.))
				offset += axis*Vector3(.0,.4*cos(t*3.),.69*sin(t))
			4:
				offset = offset.rotated(axis.x,phase*3.+_pulse*.4)
				offset += axis.y*.21*cos(phase*5.)
	if form==Form.FREE and breath.mirror:
		offset.x *= -1.
	if not breath.rhythm.is_empty():
		offset += breath.impulse*.054*sin(phase*3.-_pulse)
	offset = offset.rotated(Vector3.UP,turn)*magnification*breath.extent()
	if _blend < 1.0:
		offset = _along(_previous, phase).lerp(offset, _blend)
	return center + offset


func trail_samples() -> int:
	if breath.weave>0 or form!=Form.FREE or not layers.is_empty() or not design.is_empty():
		return 5
	return mini(6, floori(_stroke.size() / 12.0))


func sample(point: Vector3, phase: float, elapsed: float) -> Vector3:
	# Each streamline has a slightly different radius and vertical phase.
	var angle := phase + (breath.angle if breath.alive else elapsed * SPIN)
	var ring := radius * breath.extent() * (0.71 + 0.28 * sin(phase * 3.0))
	var offset := Vector3(cos(angle) * ring, 0.10 * breath.extent() * sin(angle + phase), sin(angle) * ring)
	if not design.is_empty():
		var slot := clampi(floori(phase/TAU*design.size()),0,design.size()-1)
		var shell: float = design[slot][Rig.RADIUS]*magnification*breath.extent()
		offset = _orientation*Vector3(cos(angle),sin(angle),sin(angle*2.))*.79*shell
	elif form!=Form.FREE:
		offset *= .16
	elif _stroke.size() > 1 or not layers.is_empty():
		offset *= 0.34
	var tangent := Vector3(-offset.z, 0.0, offset.x) * SPIN * breath.spin * breath.strength
	return velocity + tangent + (spine(phase) + offset - point).limit_length(1.8) * 7.0
