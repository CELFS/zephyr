@tool
extends RefCounted

enum Isle { GATES, MOON, OCHRE }
const EDGE := 640
const RADIUS := 54
const CENTRES := [Vector2(-174,492),Vector2(10,552),Vector2(204,478)]
const NAMES := ["BLACK_GATES","MOON_SAND","OCHRE_STEPS"]
const GATES := [Vector2(-3,-20),Vector2(4,0),Vector2(-3,20)]


static func at(p: Vector2) -> int:
	for i in CENTRES.size():
		var d: Vector2 = p-CENTRES[i]
		if absf(d.x)<=RADIUS and absf(d.y)<=RADIUS: return i
	return -1


static func channel(z: float) -> float:
	return .5+3.5*cos(z*PI/20.)


# Heights relative to still water. The southern opening in the sand spit
# runs all the way out to sea, including at the lowest point of the beach.
static func height(i: int,p: Vector2) -> float:
	var grain := sin(p.x*.35+p.y*.11)*cos(p.y*.27)+.6*sin(p.y*.62+p.x*.22)
	var rim := 42.-p.length()+grain*1.7
	match i:
		Isle.GATES:
			var x := absf(p.x-channel(p.y))
			var flank := minf(x-6.4,34.-x+grain*3.)
			return clampf(minf(rim,flank)*1.64,-5.,14.+grain*2.7)
		Isle.MOON:
			var hollow := (p-Vector2(0,27)).length()-26.
			var bank := minf(rim,hollow)
			return clampf(bank*.18,-5.,2.7)+smoothstep(4.,16.,bank)*(.54*grain+.74)
		_:
			var fold := rim+2.*sin(p.x*.15+p.y*.11)
			var steps := 4.*smoothstep(-1.,5.,fold)+5.*smoothstep(7.,10.,fold)+6.*smoothstep(14.,17.,fold)
			var top := 15.+clampf(-p.y*.16,-2.,2.)
			return lerpf(steps+clampf(.57*fold,-5.,.0)+.57*grain,top,smoothstep(18.,25.,fold))


static func reserved(p: Vector2,margin: float) -> bool:
	var i := at(p)
	if i<0: return false
	var q: Vector2 = p-CENTRES[i]
	match i:
		Isle.GATES: return absf(q.x-channel(q.y))<13.+margin
		Isle.MOON: return absf(q.x)<4.+margin and q.y> -16.-margin
		_: return absf(q.x)<6.+margin and absf(q.y)<10.+margin


static func sand(p: Vector2) -> float:
	# Follow the same two triangles as the beach collider.
	var a := (p*.5).floor()*2.
	var f := (p-a)*.5
	var b := a+2.*(Vector2.RIGHT if f.x>f.y else Vector2.DOWN)
	return height(Isle.MOON,a)*(1.-maxf(f.x,f.y))+height(Isle.MOON,b)*absf(f.x-f.y)+height(Isle.MOON,a+Vector2.ONE*2.)*minf(f.x,f.y)


static func relief(p: Vector2) -> float:
	var i := at(p)
	return height(i,p-CENTRES[i]) if i>=0 else -5.


static func shore(p: Vector2) -> float:
	var i := at(p)
	if i<0: return -40.
	return height(i,p-CENTRES[i])*(5.55 if i==Isle.MOON else 1.45)
