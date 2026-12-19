extends RefCounted

# The first three fields belong to the original flat sketches. Attach only to
# earlier strokes so a single pass poses the entire family without cycles.
const RADIUS := 3
const GESTURE := 4
const PARENT := 5
const TINT := 6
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
		part[PARENT] = clampi(part[PARENT],-1,i-1)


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
			var v := sample(path,.5-.5*cos(t*2.8))
			if parent<0: drift = v
			else:
				var arm := points[points.size()/2]-pivot
				if arm.length_squared()<.001: arm = points[-1]-pivot
				if arm.length_squared()>.001 and (arm+v).length_squared()>.001:
					turn = Basis(Quaternion(arm.normalized(),(arm+v).normalized()))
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
