extends RefCounted

const Flow := preload("res://systems/wind/holding_current.gd")
const Parts := preload("res://systems/interaction/part_batch.gd")
const Interaction := preload("res://systems/interaction/interaction_system.gd")
const Shapes := preload("shapes.gd")
const RANGE := 17.
const LIMIT := 12

class Crossing:
	var start: Flow
	var end: Flow
	var duration := 0.
	var age := 0.

var _system: Interaction
var _cargo: Dictionary[Parts.Part,Crossing] = {}
var _ends: Dictionary[Flow,Flow] = {}
var _traces := MultiMesh.new()
var _groups: Array[Parts] = []
var _scan := 0.
var _warm := 0.
var _note: Callable


func setup(node: Node3D, system: Interaction, note: Callable) -> void:
	_system = system
	_note = note
	for batch: String in ["Seeds","Leaves","Petals","Litter","Samaras","Spray","SeedLetters","Pinwheels","Fans","Posies","Flasks","Kerchiefs","StrawHat"]:
		_groups.append(system.plants.get_node(batch))
	var fleck := Shapes.new()
	fleck.quad(Vector3.FORWARD*.117,Vector3.RIGHT*.019,Vector3.BACK*.074,Vector3.LEFT*.019,Color("fff1b6"))
	fleck.triangle(Vector3.FORWARD*.074,Vector3.UP*.025,Vector3.BACK*.06,Color("f6c170"))
	_traces.transform_format = MultiMesh.TRANSFORM_3D
	_traces.mesh = fleck.finish()
	_traces.instance_count = LIMIT*13
	_traces.visible_instance_count = 0
	var stream := MultiMeshInstance3D.new()
	stream.multimesh = _traces
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(stream)


func reset() -> void:
	for part in _cargo:
		part.draft = Vector3.ZERO
	_ends.clear()
	_cargo.clear()
	_scan = 0.
	_warm = 0.
	_traces.visible_instance_count = 0


func next_wind(source: Flow) -> Flow:
	return _ends.get(source)


func find_links() -> void:
	_ends.clear()
	var currents := _system.field.currents
	for i in currents.size():
		var a := currents[i]
		if not a.anchored:
			continue
		var nearest := RANGE
		for j in range(i+1,currents.size()):
			var b := currents[j]
			var gap := a.center.distance_to(b.center)
			if b.anchored and gap>=2.1 and gap<=nearest:
				nearest = gap
				_ends[a] = b
		if _ends.size()>=LIMIT:
			break


func _catch() -> void:
	if _ends.is_empty() or _cargo.size()>=64:
		return
	for batch in _groups:
		for part in batch.parts:
			if part.dormant or part.current or part.state!=Parts.State.AIRBORNE or part.travelled:
				continue
			for a in _ends:
				if a.center.distance_squared_to(part.pose.origin)>3.24:
					continue
				var ride := Crossing.new()
				ride.start = a
				ride.end = _ends[a]
				ride.duration = a.center.distance_to(ride.end.center)*.29+.87
				part.travelled = true
				_cargo[part] = ride
				break
			if _cargo.size()>=64:
				return


func _path(a: Vector3,b: Vector3,u: float,phase: float) -> Vector3:
	var crosswind := (b-a).cross(Vector3.UP).normalized()
	var height := minf(2.6,.21*a.distance_to(b))
	return a.lerp(b,u)+(Vector3.UP*(height+.19*sin(u*TAU+phase))+crosswind*.48*cos(phase+u*TAU))*sin(u*PI)


func advance(delta: float) -> void:
	_scan -= delta
	if _scan<=0.:
		_scan = .14
		find_links()
		_catch()
	for part: Parts.Part in _cargo.keys():
		var ride := _cargo[part]
		ride.age += delta
		if not ride.start.anchored or not ride.end.anchored or part.current or part.state!=Parts.State.AIRBORNE or ride.age>=ride.duration:
			if ride.age>=ride.duration and not part.current and part.state==Parts.State.AIRBORNE:
				part.velocity = Vector3.DOWN*1.6
				if part.pose.origin.distance_to(_system.camera.global_position)<8.:
					_note.call("COURIER")
			part.draft = Vector3.ZERO
			_cargo.erase(part)
			continue
		var point := _path(ride.start.center,ride.end.center,minf(1.,(ride.age+.19)/ride.duration),part.phase)
		part.draft = (point-part.pose.origin).limit_length(1.18)*7.
	_warm += delta
	var count := 0
	for a in _ends:
		var b := _ends[a]
		if not a.anchored or not b.anchored:
			continue
		for j in 13:
			var u := fposmod(_warm/(a.center.distance_to(b.center)*.29+.87)+j*.618,1.)
			var p := _path(a.center,b.center,u,j*.38)
			var d := p.direction_to(_path(a.center,b.center,u+.01,j*.38))
			var pose := Basis(Quaternion(Vector3.FORWARD,d)).scaled(Vector3.ONE*maxf(.001,sin(PI*u)))
			_traces.set_instance_transform(count,Transform3D(pose,p))
			count += 1
	_traces.visible_instance_count = count
