extends RefCounted

# Each person remembers their own side of an encounter.
enum Moment { ROAD, MEAL, WALK, SHELTER, GIFT, GUEST, DRAWING, REUNION, PARTING, CARE, BREEZE, FLOWERS, RIPPLES, SUPPER, BENCH, PAPER, COMPANY, MEND, HERBARIUM, ABSENCE, PEACE, FAVOUR, STILLNESS, KNOT }
const LIMIT := 12
var warmth: Dictionary[int,float] = {}
var last: Dictionary[int,float] = {}
var shared: Dictionary[int,int] = {}
var memories: Array = []
var reserve := .0
var company := .0
var ease := .0
var quiet_until := -1.
var introduced := -1
var introduction := -48.
var introduced_by := -1
var partner := -1
var together_until := -1.
var goodbye := -1.
var visit := -1
var last_call := -48.
var walks := 0
var calls := 0
var reunions := 0
var keepsakes := 0
var shared_line := -1.


func _init(id: int) -> void:
	reserve = .16+.69*fposmod(.61803399*(id+1),1.)


func advance(dt: float,alone: bool) -> void:
	company = maxf(.0,company-dt*(.008 if alone else .002))
	ease = move_toward(ease,.0,dt*.0013)


func feeling(id: int,hour: float) -> float:
	if not warmth.has(id): return .0
	var age := maxf(.0,hour-last[id])
	return warmth[id]*exp(-age/(54.+minf(168.,shared[id]*9.)))


func remember(id: int,kind: Moment,route: int,hour: float,value: float) -> void:
	var previous := feeling(id,hour)
	warmth[id] = clampf(previous+value*(1.-reserve*.23),-.62,1.)
	last[id] = hour
	shared[id] = mini(255,shared.get(id,0)+1)
	ease = clampf(ease+value,-1.,1.)
	if kind==Moment.WALK: walks += 1
	if kind==Moment.REUNION: reunions += 1
	if kind==Moment.DRAWING: keepsakes += 1
	if memories.size()==LIMIT: memories.pop_front()
	memories.append([id,kind,route,hour])


func meet(id: int,kind: Moment,route: int,hour: float,tired: float) -> bool:
	var reunion := last.has(id) and hour-last[id]>36. and warmth[id]>.23
	var familiar := introduced==id and hour-introduction<48.
	if familiar: introduced = -1
	var crowded := company+reserve*.4+tired*.26>1.16
	var value := .094 if kind==Moment.ROAD else .18
	if familiar: value += .19
	if reunion: value += .21
	if crowded and kind==Moment.ROAD:
		value = -.064
		quiet_until = hour+.46+reserve*.63
	company = minf(1.,company+.18+reserve*.13)
	remember(id,Moment.REUNION if reunion else kind,route,hour,value)
	return reunion


func introduce(other: int,via: int,hour: float) -> void:
	if hour-introduction<5. or warmth.has(other): return
	introduced = other
	introduced_by = via
	introduction = hour


func snapshot() -> Array:
	return [warmth,last,shared,memories,company,ease,quiet_until,introduced,introduction,introduced_by,partner,together_until,goodbye,visit,last_call,walks,calls,reunions,keepsakes,shared_line]


func restore(row: Array) -> void:
	warmth.assign(row[0])
	last.assign(row[1])
	shared.assign(row[2])
	memories = row[3]
	company = row[4]
	ease = row[5]
	quiet_until = row[6]
	introduced = row[7]
	introduction = row[8]
	introduced_by = row[9]
	partner = row[10]
	together_until = row[11]
	goodbye = row[12]
	visit = row[13]
	last_call = row[14]
	walks = row[15]
	calls = row[16]
	reunions = row[17]
	keepsakes = row[18]
	shared_line = row[19]


func pull(route: int,hour: float) -> float:
	var result := .0
	for row: Array in memories:
		if row[2]!=route: continue
		var weight := .16 if row[1] in [Moment.CARE,Moment.GIFT,Moment.DRAWING,Moment.GUEST,Moment.SUPPER,Moment.BENCH,Moment.PAPER,Moment.PEACE,Moment.KNOT,Moment.STILLNESS,Moment.FAVOUR] else .04
		result += weight*exp(-maxf(.0,hour-row[3])/36.)*feeling(row[0],hour)
	return clampf(result,-.24,.61)
