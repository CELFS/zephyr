extends RefCounted

# The first three fields belong to the original flat sketches. Attach only to
# earlier strokes so a single pass poses the entire family without cycles.
const RADIUS := 3
const GESTURE := 4
const PARENT := 5
const TINT := 6
const ROLE := 7
const ACTION := 8
const PRESET := 9
const LEAD := 10
enum Role { FREE, BODY, HEAD, WING, FIN, FOOT, TAIL }
const TALENTS := ["ACT_SHOW","ACT_SHOW","ACT_SHOW","ACT_LIFT","ACT_SURF","ACT_POUNCE","ACT_TWIRL"]
const ROLES := ["SH_PLAIN","SH_BODY","SH_HEAD","SH_WING","SH_FIN","SH_FOOT","SH_TAIL"]
# River water and cloud droplets share the moisture that the current actually holds.
const COATINGS := {
	&"RiverWater":[&"water",Color("65c6e6"),Vector3(.0,.66,.0)],
	&"CloudDrops":[&"water",Color("e5f6f0"),Vector3(.68,.0,.0)],
	&"RiverSilt":[&"silt",Color("cd925d"),Vector3(.0,.0,.74)]
}
const BOUNDS := Vector3(1.58,.91,.91)
const THIN := .024
const THICK := .205
var frames: Array[Transform3D] = []
var _time := -INF


static func prepare(lines: Array) -> void:
	for i in lines.size():
		var part: Array = lines[i]
		if part.size()==3: part.append(.052)
		if part.size()==4: part.append(PackedVector3Array())
		if part.size()==5: part.append(-1)
		if part.size()==6: part.append(Color.TRANSPARENT)
		if part.size()==7: part.append(Role.FREE)
		if part.size()==8: part.append("")
		if part.size()==9: part.append("")
		if part.size()==10: part.append(false)
		part[PARENT] = clampi(part[PARENT],-1,i-1)


static func lead(lines: Array) -> int:
	for j in lines.size():
		if lines[j].size()>LEAD and lines[j][LEAD]: return j
	for role in [Role.WING,Role.FIN,Role.FOOT,Role.TAIL]:
		for j in lines.size():
			if lines[j][ROLE]==role: return j
	for j in lines.size():
		if lines[j][GESTURE].size()>1: return j
	return 0 if not lines.is_empty() else -1


static func assign(lines: Array,index: int,role: int) -> void:
	for part: Array in lines: part[LEAD] = false
	lines[index][ROLE] = role
	lines[index][LEAD] = true


# All descendants follow their parent in stroke order, including nested joints.
static func branch(lines: Array, root: int) -> Array[int]:
	var indices: Array[int] = [root]
	for j in range(root+1,lines.size()):
		if lines[j][PARENT] in indices: indices.append(j)
	return indices


static func copy_branch(lines: Array, root: int, mirror: bool, limit: int) -> int:
	var indices := branch(lines,root)
	if lines.size()+indices.size()>limit: return -1
	var low := BOUNDS.x
	var high := -BOUNDS.x
	for j in indices:
		for p: Vector3 in lines[j][0]:
			low = minf(low,p.x)
			high = maxf(high,p.x)
	var shift := minf(.09,BOUNDS.x-high) if high+low<=.0 else maxf(-.09,-BOUNDS.x-low)
	var copies := {}
	for j in indices:
		var line: Array = lines[j].duplicate(true)
		if line.size()>LEAD: line[LEAD] = false
		line[PARENT] = copies.get(line[PARENT],line[PARENT])
		var points: PackedVector3Array = line[0]
		for k in points.size():
			if mirror: points[k].x *= -1.
			else: points[k].x += shift
		if mirror:
			var path: PackedVector3Array = line[GESTURE]
			for k in path.size(): path[k].x *= -1.
		copies[j] = lines.size()
		lines.append(line)
	return copies[root]


static func reshape(lines: Array, root: int, axes: Basis) -> bool:
	var indices := branch(lines,root)
	var pivot: Vector3 = lines[root][0][0] if lines[root][PARENT]>=0 else Vector3.ZERO
	if lines[root][PARENT]<0:
		for point: Vector3 in lines[root][0]: pivot += point
		pivot /= lines[root][0].size()
	var change := Transform3D(axes,pivot-axes*pivot)
	for j in indices:
		for point: Vector3 in lines[j][0]:
			var p := (change*point).abs()
			if p.x>BOUNDS.x or p.y>BOUNDS.y or p.z>BOUNDS.z: return false
	for j in indices:
		lines[j][0] = change*lines[j][0]
		lines[j][GESTURE] = Transform3D(axes,Vector3.ZERO)*lines[j][GESTURE]
	return true


static func sample(path: PackedVector3Array,u: float) -> Vector3:
	var at := clampf(u,0.,1.)*(path.size()-1)
	var j := mini(floori(at),path.size()-2)
	return path[j].lerp(path[j+1],at-j)


func solve(lines: Array,t: float,force := false) -> void:
	if not force and _time==t and frames.size()==lines.size(): return
	_time = t
	frames.resize(lines.size())
	for i in lines.size():
		var line: Array = lines[i]
		var points: PackedVector3Array = line[0]
		var parent: int = line[PARENT]
		var frame := frames[parent] if parent>=0 else Transform3D.IDENTITY
		var pivot := points[0] if parent>=0 else (points[0]+points[points.size()/2])*.5
		var turn := Basis.IDENTITY
		var drift := Vector3.ZERO
		var path: PackedVector3Array = line[GESTURE]
		if path.size()>1:
			var v := sample(path,.5-.5*cos(t*2.8*32./path.size()))
			if parent<0: drift = v
			else:
				var arm := points[points.size()/2]-pivot
				if arm.length_squared()<.001: arm = points[-1]-pivot
				if arm.length_squared()>.001 and (arm+v).length_squared()>.001:
					turn = Basis(Quaternion(arm.normalized(),(arm+v).normalized()))
		elif line[ACTION]!="":
			var side := signf(points[0].x)
			var wave := sin(t*3.)
			var blink := pow(maxf(.0,cos(t*2.4)),32.)
			match line[ACTION]:
				"puzzle":
					turn = Basis(Vector3.BACK,.36*smoothstep(.0,.8,wave)-.09)
					drift.y = .06*cos(t*2.)
				"pop": drift.y = .2*pow(maxf(.0,wave),4.)
				"hop": drift.y = .14*maxf(.0,wave)
				"bob": drift.y = .063*wave
				"smirk": turn = Basis(Vector3.BACK,.14*sin(t*2.))
				"shake": drift.x = .034*sin(t*23.)
				"drip": drift.y = -.27*fposmod(t*1.15,1.)
				"blink","wink":
					pivot = (points[0]+points[points.size()/2])*.5
					turn = Basis.from_scale(Vector3(1.,1.-.89*blink,1.))
				"peek": drift.x = .115*clampf(sin(t*1.9)*2.,-1.,1.)
				"dot0","dot1","dot2": drift.y = .24*pow(maxf(.0,sin(t*4.-float(line[ACTION].right(1))*1.25)),5.)
				"step","stride":
					var phase := t*5.+(PI if line[ACTION]=="step" else .0)
					turn = Basis(Vector3.BACK,.35*sin(phase))
					drift.y = .08*maxf(.0,cos(phase))
				"flap": turn = Basis(Vector3.UP,side*.82*sin(t*5.))
				"fold": turn = Basis(Vector3.UP,side*(.62+.62*wave))
				"wag": turn = Basis(Vector3.BACK,.19*sin(t*4.+side))
				"wave": turn = Basis(Vector3.BACK,.37*sin(t*5.))
				"pulse": turn = Basis.from_scale(Vector3.ONE*(1.+.10*wave))
				"rock": turn = Basis(Vector3.BACK,.095*wave)
				"swim": turn = Basis(Vector3.UP,.39*wave)
				"bank": turn = Basis(Vector3.RIGHT,.39*wave)*Basis(Vector3.BACK,.16*wave)
				"pour": turn = Basis(Vector3.BACK,.48*smoothstep(.0,.8,wave))
				"roll":
					pivot = Vector3.ZERO
					turn = Basis(Vector3.RIGHT,t*.81)
				"spin":
					pivot = Vector3.ZERO
					turn = Basis(Vector3.BACK,t*.5)
				"drift":
					pivot = Vector3.ZERO
					turn = Basis(Vector3.UP,.62*sin(t*1.7))*Basis(Vector3.BACK,.3*wave)
		else:
			match line[1]:
				1: turn = Basis(Vector3.UP,.51*sin(t*3.6))*Basis(Vector3.BACK,.21*cos(t*3.6))
				2: turn = Basis(Vector3.UP,(1. if points[points.size()/2].x>pivot.x else -1.)*.79*sin(t*4.6))
				3: turn = turn.scaled(Vector3.ONE*(.93+.16*sin(t*2.6)))
		frames[i] = frame*Transform3D(turn,pivot-turn*pivot+drift)


static func resample(points: PackedVector3Array,count: int) -> PackedVector3Array:
	var result := PackedVector3Array()
	var distances := PackedFloat32Array([0.])
	for i in range(1,points.size()):
		distances.append(distances[-1]+points[i-1].distance_to(points[i]))
	if distances[-1]<.018: return result
	var j := 1
	for i in count:
		var target := distances[-1]*i/(count-1.)
		while j+1<points.size() and distances[j]<target: j += 1
		result.append(points[j-1].lerp(points[j],(target-distances[j-1])/maxf(.00001,distances[j]-distances[j-1])))
	return result
