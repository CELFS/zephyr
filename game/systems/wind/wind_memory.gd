extends RefCounted

# A route belongs to the air, independently of the changing pieces inside it.
const LIMIT := 112
var drift := Vector3.ZERO
var weave := 0
var roaming := false
var alive := false
var identity := 0
var twin := 0
var water := .0
var spores := .0
var silt := .0
var pollen := -1
var warmth := .0
var spin := 1.
var strength := 1.
var mirror := false
var path := PackedVector3Array()
var cursor := 0
var step := -1
var recording := false
var last := Vector3.ZERO
var squeeze := 0.
var settle := .0
var wake := 0.
var cooldown := 0.
var tilt := 0.
var angle := 0.


func start(point: Vector3) -> void:
	path = PackedVector3Array([Vector3.ZERO])
	last = point
	cursor = 0
	step = -1
	recording = true


func mark(point: Vector3) -> void:
	var distance := last.distance_to(point)
	if distance<.22:
		return
	# Keep absolute samples during capture. Pin offsets to the last sample at rest.
	if path.size()==1:
		path[0] = last
	path.append(point)
	if path.size()>LIMIT:
		path.remove_at(0)
	last = point


func finish(point: Vector3) -> void:
	if not recording:
		return
	mark(point)
	recording = false
	if path.size()<2:
		path.clear()
		return
	for i in path.size():
		path[i] -= point
	last = Vector3.ZERO
	cursor = path.size()-2
	step = -1


func travel(dt: float,pressure: float) -> Vector3:
	if path.size()<2 or recording:
		return last
	var destination := path[cursor]
	var next := last.move_toward(destination,dt*pressure)
	if next.is_equal_approx(destination):
		if cursor==0:
			step = 1
		elif cursor==path.size()-1:
			step = -1
		cursor += step
	last = next
	return next


func snapshot() -> Dictionary:
	return {"weave":weave,"roaming":roaming,"alive":alive,"id":identity,"twin":twin,"water":water,"spores":spores,"silt":silt,"pollen":pollen,"warmth":warmth,
		"spin":spin,"power":strength,"mirror":mirror,"path":path,"cursor":cursor,"step":step,"last":last,"angle":angle}


func restore(data: Dictionary) -> void:
	weave = data.get("weave",0)
	roaming = data.get("roaming",false)
	alive = data.alive
	identity = data.id
	twin = data.twin
	water = data.water
	spores = data.get("spores",.0)
	silt = data.get("silt",.0)
	pollen = data.pollen
	warmth = data.warmth
	spin = data.spin
	strength = data.power
	mirror = data.mirror
	path = data.path
	cursor = data.cursor
	step = data.step
	last = data.last
	angle = data.angle
