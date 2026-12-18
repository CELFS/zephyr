extends RefCounted

# Relative dry load, exposed area, water uptake, flotation, flexibility and heat response.
const STOCK := {
	&"PAPER":[.09,1.17,.94,.48,.38,.67],
	&"SILK":[.11,1.29,.76,.59,.96,.88],
	&"LINEN":[.19,1.05,1.,.52,.83,.53],
	&"CANE":[.23,.98,.21,1.19,.23,.41],
	&"CLAY":[.56,.63,.12,.34,.02,.16],
	&"BARK":[.25,.89,.39,1.08,.19,.29],
	&"STRAW":[.14,1.14,.44,1.12,.56,.72],
	&"PETAL":[.036,1.21,.61,.86,.74,.87],
	&"WOOD":[.31,.81,.24,.94,.08,.31],
	&"SEED":[.058,.82,.53,.71,.24,.65]
}
const CATALOG := {
	&"Fans":&"CANE", &"Posies":&"PETAL", &"Flasks":&"WOOD", &"Kerchiefs":&"LINEN",
	&"StrawHat":&"STRAW", &"SeedLetters":&"PAPER", &"Pinwheels":&"PAPER",
	&"SilkBands":&"SILK", &"BarkFans":&"BARK", &"SeedRafts":&"STRAW", &"ClayBottles":&"CLAY",
	&"Litter":&"BARK", &"Leaves":&"PETAL", &"Petals":&"PETAL", &"PearPetals":&"PETAL",
	&"Samaras":&"SEED", &"Seeds":&"SEED", &"Plumes":&"STRAW", &"PaperFish":&"PAPER"
}
const POST := [&"SeedLetters",&"Kerchiefs",&"SeedRafts",&"SilkBands"]
const FLOWERING := [&"Posies",&"SeedRafts"]
const MARKS := 12
var kind: StringName
var mass: float
var area: float
var uptake: float
var buoyancy: float
var flex: float
var thermal: float
var moisture := .0
var warmth := .38
var salt := .0
var stain := -1
var fibre := .0
var scent := Vector4.ZERO
var pollen := -1
var region := -1
var state := &""
var record: Array = []
var last_contact := -1.
var repaired := 0
var soaking := false
var ice := .0
var provision := -1
var packed_at := -1.
var packed_by := -1
var shared_at := -10.
var silt := .0
var spores := .0
var burr := PackedInt32Array()


func _init(stock: StringName) -> void:
	kind = stock
	var row: Array = STOCK[kind]
	mass = row[0]
	area = row[1]
	uptake = row[2]
	buoyancy = row[3]
	flex = row[4]
	thermal = row[5]


func load_mass() -> float:
	return mass+silt*.16+moisture*uptake*.32+salt*.04+ice*.21+(.083 if provision>=0 else .0)


func resistance() -> float:
	return clampf(.79+load_mass()*.98+(1.-area)*.35-fibre*.09,.71,1.86)


func advance(dt: float,temp: float,sun: float,breeze: float,water: bool,rain: float,coast: bool,frost := .0) -> void:
	var target := .28 if water else temp+.18*sun-.22*moisture
	warmth = lerpf(warmth,clampf(target,0.,1.),1.-exp(-dt*thermal*.24))
	var frozen := moisture*frost*(1.-salt*.71) if not water else .0
	ice = move_toward(ice,frozen,dt*(.082 if ice<frozen else .11+.22*warmth))
	var before := moisture
	if water or rain>.06:
		var rate := (.41 if water else rain*.16)*(.23+.77*uptake)
		moisture = minf(1.,moisture+dt*rate)
		if water and coast:
			salt = minf(1.,salt+dt*.032)
		else:
			salt = maxf(0.,salt-dt*rate*.61)
	else:
		moisture = maxf(minf(ice,moisture),moisture-dt*(.006+.036*warmth+.032*breeze)*(.68+.79*thermal))
	if moisture>.61:
		soaking = true
	if soaking and moisture<.2:
		soaking = false
		fibre = minf(1.,fibre+.14*uptake)
	if before>.1 and moisture<before and salt>.01:
		fibre = minf(1.,fibre+(before-moisture)*salt*.045)


static func zone(p: Vector3) -> int:
	if absf(p.x)>205.:
		var q := Vector2(p.x,p.z)
		if q.distance_squared_to(Vector2(-297,-94))<76.*76.: return 8
		if q.distance_squared_to(Vector2(-315,229))<73.*73.: return 9
		if q.distance_squared_to(Vector2(283,-66))<80.*80.: return 10
		if q.distance_squared_to(Vector2(304,105))<73.*73.: return 11
	if p.z>318.: return 6
	if p.z>208.: return 5
	if p.x< -95.: return 7
	if p.z>104.: return 4
	if p.z>39.: return 3
	if p.z>6.: return 2
	if p.z< -73.: return 0
	return 1


func add(event: StringName,point: Vector3,hour: float,who := -1) -> void:
	var place := zone(point)
	if not record.is_empty():
		var prev: Array = record.back()
		if prev[0]==event and prev[1]==place and prev[3]==who:
			return
	record.append([event,place,hour,who])
	if record.size()>MARKS:
		record.pop_front()


func visit(event: StringName,point: Vector3,hour: float) -> void:
	if state!=event or region!=zone(point):
		region = zone(point)
		state = event
		add(event,point,hour)


func snapshot() -> Array:
	return [warmth,salt,stain,fibre,pollen,region,state,record,last_contact,repaired,soaking,ice,burr,provision,packed_at,packed_by,shared_at,silt,spores,scent]


func restore(row: Array) -> void:
	warmth = row[0]
	salt = row[1]
	stain = row[2]
	fibre = row[3]
	pollen = row[4]
	region = row[5]
	state = row[6]
	record = row[7]
	last_contact = row[8]
	repaired = row[9]
	soaking = row[10]
	ice = row[11] if row.size()>11 else .0
	burr = row[12] if row.size()>12 else PackedInt32Array()
	provision = row[13] if row.size()>16 else -1
	packed_at = row[14] if row.size()>16 else -1.
	packed_by = row[15] if row.size()>16 else -1
	shared_at = row[16] if row.size()>16 else -10.
	silt = row[17] if row.size()>18 else .0
	spores = row[18] if row.size()>18 else .0
	scent = row[19] if row.size()>19 else Vector4.ZERO


# Only the liquid fraction can wick through a contact. Dry dust favours rough fibres.
func absorb(wet: float,minerals: float,dust: float) -> Vector3:
	var transfer := Vector3(clampf(wet,-maxf(.0,moisture-ice),1.-moisture),clampf(minerals,-silt,1.-silt),clampf(dust,-spores,1.-spores))
	moisture += transfer.x
	silt += transfer.y
	spores += transfer.z
	return transfer
