extends RefCounted

const Year := preload("res://systems/wind/almanac.gd")
const Lanes := preload("village_lanes.gd")
const SPAN := Year.HOURS*2
var requests := {}
var garlands := {}
var latest := Vector2i(-1,-1)
var finishes := 0
var replies := 0
var visits := PackedInt32Array([0,0,0,0])
var origin := -1
var pinned_route := -1
var _answers := {}
var _last := {}


func restore(data: Dictionary) -> void:
	requests = data.get("requests",{}).duplicate(true)
	garlands = data.get("garlands",{}).duplicate()
	latest = data.get("latest",Vector2i(-1,-1))
	finishes = data.get("finishes",0)
	replies = data.get("replies",0)
	visits = data.get("visits",PackedInt32Array([0,0,0,0])).duplicate()
	origin = data.get("origin",-1)
	pinned_route = data.get("pin",-1)
	_answers = data.get("answers",{}).duplicate()
	_last = data.get("last",{}).duplicate()


func snapshot() -> Dictionary:
	return {"requests":requests.duplicate(true),"garlands":garlands.duplicate(),"latest":latest,
		"finishes":finishes,"replies":replies,"visits":visits.duplicate(),"origin":origin,"pin":pinned_route,
		"answers":_answers.duplicate(),"last":_last.duplicate()}


# The first three stops have already exchanged goods. Only an existing road
# from the return table can carry the invitation to a fourth village.
func invite(first: int,second: int,source: int,hour: float) -> bool:
	if first<Lanes.FIRST or first==second or source==first or source==second: return false
	for road: Array in Lanes.CONNECTIONS:
		if source!=road[0] and source!=road[2]: continue
		var dest: int = road[2] if source==road[0] else road[0]
		if dest<Lanes.FIRST or dest==first or dest==second: continue
		if not open(source,dest,hour): requests[source] = {"to":dest,"since":hour}
		return true
	return false


func open(source: int,dest: int,hour: float) -> bool:
	if not requests.has(source): return false
	var row: Dictionary = requests[source]
	return row.to==dest and hour>=row.since and hour-row.since<SPAN


func priority(source: int,dest: int,hour: float) -> float:
	if open(source,dest,hour): return .74
	var since: float = _answers.get(Vector2i(source,dest),-INF)
	return .54 if hour>=since and hour-since<Year.HOURS else .0


func arrived(source: int,dest: int,sent: float,hour: float) -> bool:
	if not open(source,dest,sent) or hour<sent: return false
	requests.erase(source)
	return true


func returned(source: int,dest: int,sent: float,hour: float) -> bool:
	var road := Vector2i(source,dest)
	var since: float = _answers.get(road,-INF)
	if sent<since or sent-since>=Year.HOURS or hour<sent: return false
	_answers.erase(road)
	replies += 1
	return true


func finish(key: Vector2i,source: int) -> void:
	garlands[key] = source
	latest = key
	finishes += 1


func answer(key: Vector2i,hour: float) -> bool:
	if not garlands.has(key): return false
	var period := floori(hour/Year.HOURS)
	if _last.get(key,-1)==period: return false
	_last[key] = period
	visits[Year.quarter(hour)] += 1
	_answers[Vector2i(key.x,garlands[key])] = hour
	return true
