extends RefCounted

const Meadow := preload("../grass/meadow.gd")
const Valley := preload("../flight/valley.gd")
const Country := preload("../flight/hill_country.gd")
const Villages := preload("village_lanes.gd")
const EXTENT := Vector2(800,800)
const SIDE_HOMES := {0:0,4:1}
var hamlets := PackedVector3Array()
var footbridge := -1
const SCALE := 2
var land: Valley
var occupants: Dictionary[Vector2i,int] = {}
var upland: Array[Curve3D] = []
var tracks: Array[Curve3D] = []
class Pass:
	var a: int
	var b: int
	var start: float
	var end: float
	var lane: Curve3D

	func other(route: int) -> int:
		return b if route==a else a

	func gate(route: int) -> float:
		return start if route==a else end

var passes: Array[Pass] = []
var water := PackedVector3Array()
var mask: Image
var map_paths: ImageTexture
var _rows: PackedFloat32Array
var _offsets: PackedFloat32Array
var _vertices: PackedVector3Array


func setup(valley: Valley,survey := false,surface := PackedVector3Array()) -> void:
	land = valley
	_rows = land._rows()
	_offsets = PackedFloat32Array(land._profile())
	_vertices = land.terrain.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] if surface.is_empty() else surface
	if not survey: mask = Image.create(1600,1600,false,Image.FORMAT_R8)
	# Both river walks start on a bank, then bend away from the marshes.
	_walk([Vector2(-4.87,0),Vector2(-8,2),Vector2(-15,5),Vector2(-24,3),Vector2(-34,6),Vector2(-43,14),Vector2(-58,20),Vector2(-73,28),Vector2(-91,22),Vector2(-111,12)],Vector2(-1,0))
	_walk([Vector2(land.stream_x(14.)+4.85,14),Vector2(19,13),Vector2(27,11),Vector2(35,14),Vector2(49,18),Vector2(65,16),Vector2(78,7),Vector2(96,5),Vector2(110,-7)],Vector2(land.stream_x(14.),14))
	var shore := Country.shore(-65.)
	_walk([Vector2(-65,shore-4.),Vector2(-69,shore-8.),Vector2(-82,Country.shore(-82.)-10.),Vector2(-98,Country.shore(-98.)-13.),Vector2(-116,Country.shore(-116.)-9.),Vector2(-133,Country.shore(-133.)-12.),Vector2(-151,Country.shore(-151.)-15.)],Vector2(-65,shore+2.))
	var island := Vector2(Country.LIGHT.x,Country.LIGHT.z)
	var edge := island
	while ground(edge).y>Country.SEA+.51 and edge.distance_to(island)<42.:
		edge += Vector2(-.31,.17)
	if land.island_landing.is_finite(): edge = Vector2(land.island_landing.x,land.island_landing.z)
	_walk([edge,edge.lerp(island,.19)+Vector2(-1,-3),island+Vector2(-16,4),island+Vector2(-12,9),island+Vector2(-6,11),island+Vector2(-3,6),island+Vector2(-6,-1),island+Vector2(-10,-8),island+Vector2(-3,-13),island+Vector2(9,-9)],edge+Vector2(-4,2))
	_walk([Vector2(114,Country.shore(114.)-4.),Vector2(111,Country.shore(111.)-8.),Vector2(102,Country.shore(102.)-11.),Vector2(90,Country.shore(90.)-12.),Vector2(76,Country.shore(76.)-14.),Vector2(65,235),Vector2(57,235)],Vector2(114,Country.shore(114.)+3.))
	var brook := land.stream_x(-13.)
	_walk([Vector2(brook-4.87,-13),Vector2(-16,-16),Vector2(-27,-15),Vector2(-42,-23),Vector2(-48,-33),Vector2(-67,-39),Vector2(-83,-33),Vector2(-102,-40)],Vector2(brook-1,-13))
	var edge_x := land.stream_x(-248.)+land.width_at(-248.)
	_walk([Vector2(edge_x+3.5,-248),Vector2(edge_x+10,-244),Vector2(64,-248),Vector2(76,-240),Vector2(81,-227),Vector2(100,-219),Vector2(117,-222),Vector2(132,-212)],Vector2(edge_x-3,-248))
	var arm := land.channel(64.,land.FORKS[1])
	_walk([Vector2(arm.x-arm.y-2.,64),Vector2(arm.x-arm.y-8.,60),Vector2(-39,63),Vector2(-52,75),Vector2(-67,77),Vector2(-83,72),Vector2(-98,80)],Vector2(arm.x,64))
	var bend := land.stream_x(130.)
	_walk([Vector2(bend+5.,130),Vector2(6,134),Vector2(21,131),Vector2(34,138),Vector2(50,140),Vector2(68,136),Vector2(77,144),Vector2(88,154),Vector2(104,153)],Vector2(bend+1.,130))
	# Branches meet the exact centreline of each existing trail.
	_join(0,.15,5,.29,[Vector2(-23,0),Vector2(-24,-5),Vector2(-32,-10)])
	_join(0,.54,7,.49,[Vector2(-58,29),Vector2(-65,40),Vector2(-62,53),Vector2(-55,61)])
	_join(7,.81,2,.39,[Vector2(-90,94),Vector2(-109,109),Vector2(-116,129),Vector2(-109,151),Vector2(-84,168),Vector2(-81,190),Vector2(-99,211)])
	_join(1,.59,6,.54,[Vector2(72,-6),Vector2(68,-29),Vector2(55,-49),Vector2(59,-72),Vector2(78,-93),Vector2(84,-116),Vector2(73,-135),Vector2(71,-155),Vector2(88,-180),Vector2(95,-208)])
	_join(1,.33,8,.49,[Vector2(45,31),Vector2(54,47),Vector2(52,69),Vector2(41,88),Vector2(39,115)])
	_join(8,.77,4,.22,[Vector2(86,168),Vector2(106,183),Vector2(111,201),Vector2(123,223),Vector2(124,242),Vector2(117,251)])
	for place: Dictionary in Villages.PLACES:
		var knots: Array = place.lane.duplicate()
		var cast := Vector2.INF
		if place.craft==Villages.Craft.SALT:
			var shore_x := -274.
			knots[0] = Vector2(shore_x,Country.shore(shore_x)-3.8)
			knots[1] = Vector2(-282,minf(Country.shore(-282.)-7.,knots[0].y-10.))
			cast = Vector2(shore_x,Country.shore(shore_x)+2.)
		_walk(knots,cast)
		var track := tracks[tracks.size()-1]
		hamlets.append(track.sample_baked(track.get_baked_length()*.46))
	for row: Array in Villages.CONNECTIONS:
		_join(row[0],row[1],row[2],row[3],row[4].duplicate())
	footbridge = passes.size()
	var x := land.stream_x(Valley.BRIDGE_Z)
	_join(0,.08,1,.17,[Vector2(-12,9),Vector2(-8,17),Vector2(x-10,24),Vector2(x-7,24),Vector2(x-5,24),Vector2(x+5,24),Vector2(x+7,24),Vector2(x+10,24),Vector2(25,20)])
	for fold: Dictionary in Country.FOLDS:
		var at: Vector2 = fold.at
		var road := tracks[fold.get("trail",fold.route)]
		# Take the mountain track between the houses and clear of the mill apron.
		var start := road.sample_baked(road.get_baked_length()*.607)
		var ends := Vector2(start.x,start.z)
		if land.fold_routes.size()>upland.size():
			var saved := land.fold_routes[upland.size()].duplicate()
			saved[0] = ends
			upland.append(_trace(saved))
			continue
		var path: Array = [ends]
		for k in range(1,8):
			var u := k/8.
			var point := ends.lerp(at,u)
			var across := (at-ends).normalized().orthogonal()
			var best := INF
			var turn_at := point
			for j in range(-3,4):
				var trial := point+across*(j*4.+6.*sin(k*2.4))
				var slope := absf(ground(trial).y-ground(path.back()).y)+absf(ground(trial).y-ground(point.lerp(at,.24)).y)*.42
				if slope+absf(j)*.76<best:
					best = slope+absf(j)*.76
					turn_at = trial
			path.append(turn_at)
		path.append(at)
		land.fold_routes.append(path)
		upland.append(_trace(path))
	if survey: return
	for i in hamlets.size():
		var lane := tracks[Villages.FIRST+i]
		for j in 5:
			var gate := doorstep(lane,j)
			var p := gate.origin
			var q := p+gate.basis.z*6.4
			_trace([Vector2(p.x,p.z),Vector2(q.x,q.z)])
	for route: int in SIDE_HOMES:
		var turn := doorstep(tracks[route],SIDE_HOMES[route])
		var tip := turn.origin+turn.basis.z*6.4
		_trace([Vector2(turn.origin.x,turn.origin.z),Vector2(tip.x,tip.z)])
	mask.generate_mipmaps()
	land.paths_mask = mask
	var paint := land.terrain.material_override as ShaderMaterial
	map_paths = ImageTexture.create_from_image(mask)
	paint.set_shader_parameter("footpaths",map_paths)
	var meadow := land.get_node("../Meadow") as Meadow
	meadow._material.set_shader_parameter("footpaths",map_paths)


# Interpolate on the same diagonal as the bank mesh, including its irregular rows.
# Extend the existing path mask under fitted floors, including side homes.
func clear_floor(root: Node3D,width: float) -> void:
	var reach := ceili((width+2.8)*SCALE)
	var p := root.global_position
	var center := Vector2i((Vector2(p.x,p.z)+EXTENT*.5)*SCALE)
	for y in range(-reach,reach+1):
		for x in range(-reach,reach+1):
			var cell := center+Vector2i(x,y)
			var q := (Vector2(cell)+Vector2(.5,.5))/SCALE-EXTENT*.5
			var here := root.to_local(Vector3(q.x,p.y,q.y))
			if absf(here.x)<width+.46 and absf(here.z)<2.58:
				mask.set_pixelv(cell,Color.WHITE)


func refresh_mask() -> void:
	mask.generate_mipmaps()
	map_paths.update(mask)


class GroundGradient:
	var weights: Dictionary[int,float] = {}


func on_tread(p: Vector3) -> bool:
	var at := Vector2i((Vector2(p.x,p.z)+EXTENT*.5)*SCALE)
	return at.x>=0 and at.y>=0 and at.x<mask.get_width() and at.y<mask.get_height() and mask.get_pixelv(at).r>.21


func overlaps_trail(p: Vector3,radius: float) -> bool:
	var center := Vector2i((Vector2(p.x,p.z)+EXTENT*.5)*SCALE)
	var span := ceili(radius*SCALE)+1
	var step := 1 if span<=2 else 2
	for y in range(-span,span+1,step):
		for x in range(-span,span+1,step):
			if x*x+y*y>span*span: continue
			var at := center+Vector2i(x,y)
			if at.x>=0 and at.y>=0 and at.x<mask.get_width() and at.y<mask.get_height() and mask.get_pixelv(at).r>.03: return true
	return false


func ground(p: Vector2,gradient: GroundGradient = null,sign_x := .0) -> Vector3:
	if p.y>land.HALF_LENGTH:
		return Vector3(p.x,Country.SEA+Country.Isles.relief(p),p.y)
	var r := clampi(_rows.bsearch(p.y)-1,0,_rows.size()-2)
	var v := inverse_lerp(_rows[r],_rows[r+1],p.y)
	var dx := p.x-lerpf(land.stream_x(_rows[r]),land.stream_x(_rows[r+1]),v)
	var d := maxf(0.,absf(dx)-land.STREAM_HALF_WIDTH)
	var col := clampi(_offsets.bsearch(d)-1,0,_offsets.size()-2)
	var u := clampf(inverse_lerp(_offsets[col],_offsets[col+1],d),0.,1.)
	var stride := _offsets.size()+1
	var i := (r+(_rows.size() if dx>0. else 0))*stride+col
	if gradient:
		var weights := gradient.weights
		weights[i] = weights.get(i,.0)+sign_x*(1.-maxf(u,v))
		var corner := i+(1 if u>v else stride)
		weights[corner] = weights.get(corner,.0)+sign_x*absf(u-v)
		var opposite := i+stride+1
		weights[opposite] = weights.get(opposite,.0)+sign_x*minf(u,v)
	var y := _vertices[i].y*(1.-maxf(u,v))+_vertices[i+stride+1].y*minf(u,v)
	y += _vertices[i+1].y*maxf(.0,u-v)+_vertices[i+stride].y*maxf(.0,v-u)
	return Vector3(p.x,y,p.y)


func gate_at(lane: Curve3D,j: int) -> float:
	return lane.get_baked_length()*[.193,.315,.515,.726,.865][j]


func doorstep(lane: Curve3D,j: int) -> Transform3D:
	var d := gate_at(lane,j)
	var p := lane.sample_baked(d)
	var forward := (lane.sample_baked(d+1.)-p).slide(Vector3.UP).normalized()
	var basis := Basis(forward,Vector3.UP,forward.cross(Vector3.UP))
	if j in [0,2,3]: basis = basis.rotated(Vector3.UP,PI)
	return Transform3D(basis,p)


func deck(p: Vector2) -> Vector3:
	var dx := p.x-land.stream_x(Valley.BRIDGE_Z)
	if absf(p.y-Valley.BRIDGE_Z)>.91 or absf(dx)>7.: return ground(p)
	return Vector3(p.x,.989+1.38*cos(dx*PI/13.6),p.y)


func _join(a: int,u: float,b: int,v: float,bends: Array) -> void:
	var link := Pass.new()
	link.a = a
	link.b = b
	link.start = tracks[a].get_baked_length()*u
	link.end = tracks[b].get_baked_length()*v
	var p := tracks[a].sample_baked(link.start)
	var q := tracks[b].sample_baked(link.end)
	bends.push_front(Vector2(p.x,p.z))
	bends.append(Vector2(q.x,q.z))
	link.lane = _trace(bends,passes.size()==footbridge)
	passes.append(link)


func _walk(knots: Array,cast: Vector2) -> void:
	tracks.append(_trace(knots))
	water.append(Vector3(cast.x,land.waterline(cast.y),cast.y) if cast.is_finite() else Vector3.INF)


func _trace(knots: Array,bridge := false) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = .26
	for j in knots.size()-1:
		var a: Vector2 = knots[j]
		var b: Vector2 = knots[j+1]
		var count := ceili(a.distance_to(b)*2.5)
		for k in count:
			var p := a.cubic_interpolate(b,knots[maxi(0,j-1)],knots[mini(j+2,knots.size()-1)],float(k)/count)
			curve.add_point(deck(p) if bridge else ground(p))
			if not mask: continue
			var center := (p+EXTENT*.5)*SCALE
			var width := 1.52+.24*cos(p.x*.75)+.22*sin(p.y*1.4)
			for x in range(-2,4):
				for z in range(-2,4):
					var pixel := Vector2i(center)+Vector2i(x,z)
					var ink := 1.-smoothstep(width-.83,width+.61,center.distance_to(Vector2(pixel)+Vector2(.5,.5)))
					if ink>0.:
						mask.set_pixelv(pixel,Color(maxf(ink,mask.get_pixelv(pixel).r),0,0))
	curve.add_point(ground(knots.back()))
	return curve


# Keep the back of the room above the bank even on a rising lane.
func floor_height(root: Node3D,width: float) -> float:
	return pad_height(root.global_transform.translated_local(Vector3(0,0,-2.62)),width+.07,2.17,.14)


# Reverse the vertical axis to find the lowest contact with the same triangle test.
func foundation(root: Node3D,base: Vector3,width: float,depth: float,minimum: float) -> float:
	var frame := root.global_transform.translated_local(base)
	frame.basis.y = Vector3.DOWN
	return pad_height(frame,width,depth,minimum)


func pad_height(frame: Transform3D,width: float,depth: float,minimum := .0) -> float:
	var level := minimum
	# A clipped triangle peaks at a floor corner, an interior vertex or an edge crossing.
	var half := Vector3(width,200.,depth)
	var bounds := AABB(-half,half*2.)
	var local := frame.affine_inverse()
	for x in [-half.x,half.x]:
		for z in [-half.z,half.z]:
			var p := frame*Vector3(x,0,z)
			level = maxf(level,(local*ground(Vector2(p.x,p.z))).y+.07)
	var radius := Vector2(half.x,half.z).length()
	var stride := _offsets.size()+1
	var bank := _rows.size()*stride if frame.origin.x>land.stream_x(frame.origin.z) else 0
	var first := maxi(0,_rows.bsearch(frame.origin.z-radius)-1)
	var last := mini(_rows.size()-1,_rows.bsearch(frame.origin.z+radius))
	for row in range(first,last+1):
		var dx := absf(frame.origin.x-land.stream_x(_rows[row]))-land.STREAM_HALF_WIDTH
		var drift := radius+land.ROW_SPACING
		for col in range(maxi(0,_offsets.bsearch(dx-drift)-1),mini(stride-1,_offsets.bsearch(dx+drift))+1):
			var index := bank+row*stride+col
			var a := local*_vertices[index]
			if bounds.has_point(a): level = maxf(level,a.y+.07)
			for step: int in [1,stride,stride+1]:
				if (row==last and step!=1) or (col==stride-1 and step!=stride): continue
				var b := local*_vertices[index+step]
				if maxf(a.y,b.y)+.07<=level: continue
				var high := a if a.y>b.y else b
				var hit: Variant = bounds.intersects_segment(high,b if a.y>b.y else a)
				if hit!=null: level = maxf(level,hit.y+.07)
	return level
