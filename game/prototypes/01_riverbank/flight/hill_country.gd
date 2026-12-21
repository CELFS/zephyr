@tool
extends RefCounted

# Each ridge has a centre, two half spans, a bearing and a rise in metres.
# The low gap between the two western spurs frames the kite hill.
# Centre, floor, bearing and craft of the northern clearings.
const FOLDS := [
	{"key":"ECHO_GATE","at":Vector2(-272,-257),"floor":31.,"bearing":.53,"local":2,"route":9,"dye":Color("bd633c")},
	{"key":"CLOUD_COMB","at":Vector2(-112,-340),"floor":43.,"bearing":-.37,"local":0,"route":6,"trail":5,"dye":Color("d39239")},
	{"key":"MIST_PAPER","at":Vector2(239,-309),"floor":34.,"bearing":-.85,"local":3,"route":11,"dye":Color("378686")}
]
const SEA := -1.12
const Isles := preload("outer_isles.gd")
const PORT := Vector3(51.,1.24,233.)
const LIGHT := Vector3(-73.,9.5,353.)
const RIDGE := Vector3(-192.,48.,-74.)
const LAKE := Vector2(0.,-256.)


static func shore(x: float) -> float:
	return 237.+.17*absf(x)+24.*sin(x*.026)+9.*sin(x*.074)-27.*exp(-x*x*.002)


static func inlet(z: float) -> float:
	return 4.+smoothstep(144.,227.,z)*(.33*(z-139.)+3.*sin(z*.16))+smoothstep(218.,304.,z)*200.


static func island(p: Vector2) -> float:
	var q := (p-Vector2(LIGHT.x,LIGHT.z)).rotated(.42)
	return 1.-Vector2(q.x/36.,q.y/25.).length()+.067*sin(q.x*.36)*cos(q.y*.31)


static func coast(p: Vector2,h: float) -> float:
	var d := shore(p.x)-p.y
	var beach := SEA+clampf(d*.14,-5.,3.2)
	var level := lerpf(beach,h,smoothstep(4.,65.,d))
	# The old river mouth keeps its cut. Beyond it, low maritime terraces
	# descend inland of the coves, independently of every turn in the beach.
	if absf(p.x)>117. and p.y>105. and d>0.:
		var west := p.x<0.
		var end := 226. if west else 236.
		var low := SEA+2.8+.96*sin(p.x*.083+p.y*.029)
		var terrace := lerpf(h,low,smoothstep(133.,end,p.y))
		terrace = lerpf(beach,terrace,smoothstep(3.,19.,d))
		level = lerpf(level,terrace,smoothstep(117.,210.,absf(p.x)))
	var head := island(p)
	if head>-.23:
		level = maxf(level,SEA+clampf(14.*head,-4.,10.62))
	var quay := (p-Vector2(PORT.x,PORT.z)).length()
	level = lerpf(level,PORT.y,1.-smoothstep(13.,20.,quay))
	return level


const WEST := [
	[Vector2(-164,-274),Vector2(85,169),.31,39.],
	[Vector2(-95,-108),Vector2(53,89),-.61,16.],
	[Vector2(-209,-51),Vector2(86,125),.29,25.],
	[Vector2(-109,83),Vector2(67,109),-.52,23.],
	[Vector2(-184,248),Vector2(103,173),.52,42.],
	[Vector2(-63,335),Vector2(41,83),-.34,13.]
]
const EAST := [
	[Vector2(140,-341),Vector2(74,154),-.42,32.],
	[Vector2(81,-179),Vector2(57,99),.43,19.],
	[Vector2(214,-116),Vector2(98,175),-.18,37.],
	[Vector2(105,-21),Vector2(63,109),-.69,14.],
	[Vector2(174,104),Vector2(94,155),.41,31.],
	[Vector2(72,186),Vector2(49,81),.35,16.],
	[Vector2(197,337),Vector2(127,119),-.33,39.]
]
const LOOM := Vector3(23.4,4.,-6.7)
const QUAY_Z := 18.
const PIER_SECTIONS := 27
const PIER_WIDE := 23
const PIER_START := 4.
const PIER_STEP := 1.64
const LAKE_DECK := Vector3(-32.,0,-256.)


static func pier_width(section: int) -> float:
	return 4.3 if section<PIER_WIDE else 11.


static func open_shore(p: Vector3,margin: float) -> bool:
	var offset := p-PORT
	if offset.z>=PIER_START-margin and offset.z<=PIER_START+PIER_STEP*PIER_SECTIONS+margin:
		var section := floori((offset.z+margin-PIER_START)/PIER_STEP)
		if absf(offset.x)<pier_width(section)*.5+margin: return true
	offset = p-LAKE_DECK
	if absf(offset.z)<1.46+margin and offset.x>-.16-margin and offset.x<9.13+margin: return true
	# The beach material fades into grass above the low sand shelf.
	return p.z>181. and p.y<4.3+margin*.25


const FOREST := [
	Vector4(212,-68,48,121),Vector4(207,93,42,72),Vector4(-205,84,49,104),
	Vector4(-198,-148,38,86),Vector4(60,1,23,43),Vector4(-68,16,19,50),
	Vector4(-108,-285,62,132),Vector4(-175,-110,51,95),Vector4(-74,-61,46,27),
	Vector4(-127,37,82,33),Vector4(-73,126,32,67),Vector4(-178,240,72,114),
	Vector4(-49,324,34,84),Vector4(133,-329,78,86),Vector4(58,-178,30,102),
	Vector4(159,-98,69,69),Vector4(72,-40,55,31),Vector4(67,58,41,74),
	Vector4(166,154,71,105),Vector4(91,251,68,74),Vector4(173,347,68,112),
	Vector4(-334,-193,39,98),Vector4(-268,35,37,76),Vector4(-361,103,32,82),
	Vector4(311,-296,52,92),Vector4(249,-113,44,65),Vector4(354,14,32,86),Vector4(268,165,45,78)
]


static func upland(x: float,z: float) -> float:
	var point := Vector2(x,z)
	var y := 4.+28.*smoothstep(24.,217.,absf(x))
	var outer := smoothstep(217.,310.,absf(x))
	y += outer*(6.7*sin(x*.029+z*.018)+4.1*cos(z*.036-x*.014)+2.6*sin(z*.067+x*.041))
	y += 22.*smoothstep(343.,417.,absf(x))
	for ridge: Array in (WEST if x<0. else EAST):
		var uv := (point-Vector2(ridge[0])).rotated(ridge[2])/Vector2(ridge[1])
		var d := uv.length_squared()
		if d<4.:
			y += float(ridge[3])*exp(-1.48*d)*(1.-smoothstep(3.,4.,d))
	if z< -175.:
		for j in FOLDS.size():
			var spec: Dictionary = FOLDS[j]
			var q: Vector2 = point-spec.at
			if q.length_squared()>6400.: continue
			q = q.rotated(spec.bearing)
			var u := q.x+6.*sin(.094*q.y)
			var d := q.length()
			var rim := .0
			match j:
				0: rim = 27.*exp(-pow((absf(u)-32.)/10.,2.))*(.81+.19*cos(q.y*.34))
				1: rim = 4.7*floorf(maxf(.0,-q.y+.22*q.x+3.*sin(q.x*.17))/8.)-smoothstep(4.,52.,q.y)*12.
				2: rim = 23.*exp(-pow((d-44.)/13.,2.))*smoothstep(-28.,8.,q.x+q.y*.34)
			var floor_y: float = spec.floor
			var relief := rim+1.8*sin(q.x*.18)*cos(q.y*.14)
			var weight := 1.-smoothstep(46.,79.,d)
			y = lerpf(y,floor_y+relief*smoothstep(15.,26.,d),weight)
	return y


static func woodland(point: Vector2) -> float:
	var cover := 0.
	for belt: Vector4 in FOREST:
		var delta := point-Vector2(belt.x,belt.y)
		if absf(delta.y)>belt.w*1.27:
			continue
		delta.x += delta.y*.31
		var dist := (delta/Vector2(belt.z,belt.w)).length_squared()
		cover = maxf(cover,1.-smoothstep(.26,1.21,dist))
	return cover


# The skirt follows the actual boundary vertices, including the banks at both ends.
static func horizon(parent: Node3D, rim: PackedVector3Array, material: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := rim.size()
	for row in 27:
		var r := row/26.
		for j in count:
			var point := rim[j]
			var dir := Vector2(point.x,point.z).normalized()
			var distance := r*(168.+291.*r)
			var v := Vector2(point.x,point.z)+dir*distance
			var roll := 41.+29.*sin(v.x*.009+v.y*.006)+18.*cos(v.y*.013-v.x*.005)
			var spur := 14.*sin(v.x*.031+sin(v.y*.035))+8.*cos(v.y*.061-v.x*.017)
			var near_ridge := (distance-148.-spur)/78.
			var far_ridge := (distance-289.+spur*.6)/69.
			var rise := 26.+(roll+spur*.51)*exp(-near_ridge*near_ridge)
			rise += (74.+roll*.57+spur)*exp(-far_ridge*far_ridge)
			rise += smoothstep(231.,440.,distance)*(84.+31.*sin(v.x*.016+v.y*.011))
			var y := lerpf(point.y,rise,smoothstep(0.,105.,distance))
			var edge := 644.+46.*sin(dir.angle()*7.)+33.*cos(dir.angle()*11.)
			y = lerpf(y,SEA-9.,smoothstep(edge,edge+93.,v.length()))
			if v.y>126.:
				y = lerpf(y,coast(v,y),smoothstep(0.,16.,distance))
			if point.z>390.:
				y = minf(y,SEA-3.)
			surface.set_uv2(Vector2(SEA,0.))
			surface.add_vertex(Vector3(v.x,y,v.y))
			if row:
				var a := (row-1)*count+j
				var b := (row-1)*count+(j+1)%count
				for idx: int in [a,b,b+count,a,b+count,a+count]:
					surface.add_index(idx)
	surface.generate_normals()
	var hills := MeshInstance3D.new()
	hills.name = "OuterHills"
	hills.mesh = surface.commit()
	hills.material_override = material
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(hills)
	hills.create_trimesh_collision()
