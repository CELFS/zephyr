extends RefCounted

# A route belongs to the air, independently of the changing pieces inside it.
const LIMIT := 112
var drift := Vector3.ZERO
var weave := 0
var size_step := 0
var folded := false
var tint := Color.WHITE
var echo := Vector3.ZERO
var delay := .0
var rhythm := PackedVector3Array()
var beat := 0
var interval := .0
var impulse := Vector3.ZERO
const BEATS := 16


func learn(samples: PackedVector3Array) -> void:
	rhythm = samples.duplicate()
	beat = 0
	interval = .0
	impulse = Vector3.ZERO


func alternate(other: PackedVector3Array) -> void:
	if other.is_empty(): return
	if rhythm.is_empty():
		learn(other)
		return
	var duet := PackedVector3Array()
	for j in BEATS:
		var phrase := rhythm if j%2==0 else other
		duet.append(phrase[floori(float(j)/BEATS*phrase.size())])
	learn(duet)


func extent() -> float:
	return pow(2.0,size_step)

# Retain experiences in valley hours. Short reactions use the live simulation clock.
class Companion:
	var favourite := Vector3.INF
	var partner := -1
	var turns := 0
	var trust := 0
	var memories: Array = []
	var mood := "WANDER"
	var next_thought := .0
	var destination := Vector3.INF
	var away := false
	var last_loop := -1
	var follow_until := .0
	var shy_until := .0
	var last_call := -INF
	var last_meeting := -INF
	var title := ""
	var playmate := -1
	var played := ""
	var played_at := -INF

	func remember(event: String,hour: float) -> void:
		for previous: Array in memories:
			if hour-previous[1]<6. and previous[0]==event and event in ["PLACE","SLEEP","RAIN","SHY","HERON"]: return
		if not memories.is_empty() and memories.back()[0]==event and hour-memories.back()[1]<.25: return
		memories.append([event,hour])
		if memories.size()>6: memories.pop_front()

	func released(hour: float) -> void:
		destination = Vector3.INF
		next_thought = .0
		mood = "WANDER"
		away = false
		follow_until = .0
		shy_until = .0
		last_call = -INF
		remember("LAUNCH",hour)

	func snapshot() -> Dictionary:
		return {"place":favourite,"partner":partner,"turns":turns,"trust":trust,"notes":memories,"away":away,"meeting":last_meeting,"title":title,
			"playmate":playmate,"played":played,"played_at":played_at}

	func restore(data: Dictionary) -> void:
		favourite = data.get("place",Vector3.INF)
		partner = data.get("partner",-1)
		turns = data.get("turns",0)
		trust = data.get("trust",0)
		memories = data.get("notes",[])
		away = data.get("away",false)
		last_meeting = data.get("meeting",-INF)
		title = data.get("title","")
		playmate = data.get("playmate",-1)
		played = data.get("played","")
		played_at = data.get("played_at",-INF)

var companion := Companion.new()
var roost := Vector3.INF
var familiar := -1
var roaming := false
var alive := false
var identity := 0
var twin := 0
var water := .0
var spores := .0
var silt := .0
var nursery := preload("nursery.gd").new()
var scent := Vector4.ZERO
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
	return {"nursery":nursery.snapshot(),"scent":scent,"rhythm":rhythm,"beat":beat,"size":size_step,"folded":folded,"tint":tint,"weave":weave,"companion":companion.snapshot(),"roost":roost,"familiar":familiar,"roaming":roaming,"alive":alive,"id":identity,"twin":twin,"water":water,"spores":spores,"silt":silt,"pollen":pollen,"warmth":warmth,
		"spin":spin,"power":strength,"mirror":mirror,"path":path,"cursor":cursor,"step":step,"last":last,"angle":angle}


func restore(data: Dictionary) -> void:
	learn(data.get("rhythm",PackedVector3Array()))
	beat = clampi(data.get("beat",0),0,maxi(0,rhythm.size()-1))
	size_step = clampi(data.get("size",0),-3,2)
	folded = data.get("folded",false)
	tint = data.get("tint",Color.WHITE)
	weave = data.get("weave",0)
	companion.restore(data.get("companion",{}))
	roost = data.get("roost",Vector3.INF)
	familiar = data.get("familiar",-1)
	roaming = data.get("roaming",false)
	alive = data.alive
	identity = data.id
	twin = data.twin
	nursery.restore(data.get("nursery",[]))
	scent = data.get("scent",Vector4.ZERO)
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
