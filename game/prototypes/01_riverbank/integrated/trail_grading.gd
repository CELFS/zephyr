extends RefCounted

const Paths := preload("footpaths.gd")
const Valley := preload("../flight/valley.gd")
var paths := Paths.new()
var _points := PackedVector3Array()
var _distance := PackedFloat32Array()
var _target := PackedFloat32Array()
var _width := PackedFloat32Array()
var _main := PackedByteArray()
var _street := PackedByteArray()
var _weights := PackedFloat32Array()


# Follow the old corridors so the lake, ferry stops and household order stay put.
func fit(land: Valley) -> PackedFloat32Array:
	paths.setup(land,true)
	var lengths := PackedFloat32Array()
	var arrays := land.terrain.mesh.surface_get_arrays(0)
	_points = arrays[Mesh.ARRAY_VERTEX]
	_distance.resize(_points.size())
	_distance.fill(INF)
	_target.resize(_points.size())
	_width.resize(_points.size())
	_weights.resize(_points.size())
	_street.resize(_points.size())
	for i in paths.tracks.size():
		var lane := paths.tracks[i]
		lengths.append(lane.get_baked_length())
		_grade(lane,i)
		if i==Paths.Villages.FIRST-1:
			for k in _points.size(): _street[k] = int(_distance[k]<_width[k]+1.)
	_main.resize(_points.size())
	for i in _points.size(): _main[i] = int(_distance[i]<_width[i]+1.)
	for link in paths.passes:
		lengths.append(link.lane.get_baked_length())
		if link!=paths.passes[paths.footbridge]: _grade(link.lane,-1)
	for spur in paths.upland: _grade(spur,-1)
	land.island_landing = paths.tracks[3].sample_baked(.0)

	for i in _points.size():
		if _distance[i]==INF:
			var v := _points[i]
			if absf(v.x)>383. or absf(v.z)>385.: continue
			if v.y>8. and v.y<94. and absf(v.x)>32. and not land.cultivated(v,3.):
				var spine := sin(v.x*.093+v.z*.043+sin(v.z*.07)*1.7)
				var cut := absf(sin(v.z*.083-v.x*.054+.71*spine))
				var rise := smoothstep(8.,41.,v.y)*smoothstep(32.,111.,absf(v.x))
				_points[i].y += rise*(1.26*spine+1.94*(cut-.64))
			continue
		var p := _points[i]
		var blend := 1.-smoothstep(_width[i],_width[i]+5.,_distance[i])
		blend *= smoothstep(11.,29.,Vector2(p.x,p.z).length())
		if p.z>320.:
			blend *= smoothstep(4.,7.,Vector2(p.x-Valley.Country.LIGHT.x,p.z-Valley.Country.LIGHT.z).length())
		if p.z>218. and p.z<247.:
			blend *= smoothstep(11.,17.,Vector2(p.x-Valley.Country.PORT.x,p.z-Valley.Country.PORT.z).length())
		p.y = lerpf(p.y,_target[i]/_weights[i],blend)
		_points[i] = p
	_round_shoulders()
	# Re-sample junctions after the first cut, before fitting their shoulders.
	paths = Paths.new()
	paths.setup(land,true,_points)
	_blend_junctions()
	_level_treads()
	_fit_clearings()
	_fit_quay(land.quay())
	arrays[Mesh.ARRAY_VERTEX] = _points
	# Keep row-major indices for ground queries and every culled river strip.
	# SurfaceTool.generate_normals reorders the first two rows of each bank.
	var columns := paths._offsets.size()+1
	var bank_size := paths._rows.size()*columns
	var normals := PackedVector3Array()
	normals.resize(_points.size())
	for i in _points.size():
		var col := i%columns
		var index := i%bank_size
		var across := _points[i+int(col<columns-1)]-_points[i-int(col>0)]
		var along := _points[i+columns*int(index<bank_size-columns)]-_points[i-columns*int(index>=columns)]
		normals[i] = along.cross(across).normalized()*(1. if i>=bank_size else -1.)
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	land.terrain.mesh = mesh
	paths._vertices = _points
	paths.upland.clear()
	paths.tracks.clear()
	paths.passes.clear()
	land.fitted_ground = paths.ground
	return lengths


# Bring each approach up to the fitted street over a walking distance.
# The survey endpoints can move several metres when the street is cut.
func _blend_junctions() -> void:
	for link in paths.passes:
		if link==paths.passes[paths.footbridge] or maxi(link.a,link.b)<Paths.Villages.FIRST: continue
		var lane := link.lane
		var length_m := lane.get_baked_length()
		for end: float in [.0,length_m]:
			var gate := lane.sample_baked(end)
			if absf(gate.x)<80.: continue
			var route := link.a if end==.0 else link.b
			var approach := route<Paths.Villages.FIRST
			var dir := 1. if end==.0 else -1.
			if approach:
				# A shallow fork already shares a street bed. Recutting the
				# approach there would shear the street along its length.
				var street := paths.tracks[route]
				var at := link.gate(route)
				var along := street.sample_baked(at+2.)-street.sample_baked(at-2.)
				var turn := lane.sample_baked(end+dir*4.)-gate
				if absf(along.slide(Vector3.UP).normalized().dot(turn.slide(Vector3.UP).normalized()))>.76: continue
			var span := minf(32.,length_m*.43)
			var tip := lane.sample_baked(end+dir*span)
			var slope := clampf((tip.y-gate.y)/span,-.19,.19)
			for j in ceili(span):
				var p := lane.sample_baked(end+j*dir)
				var row := paths._rows.bsearch(p.z-4.)
				var stride := paths._offsets.size()+1
				while row<paths._rows.size() and paths._rows[row]<p.z+4.:
					var dx := p.x-paths.land.stream_x(paths._rows[row])
					var d := absf(dx)-Valley.STREAM_HALF_WIDTH
					var base := (row+(paths._rows.size() if dx>0. else 0))*stride
					for col in range(paths._offsets.bsearch(d-5.),paths._offsets.bsearch(d+5.)):
						var i := base+col
						var q := _points[i]
						if q.y<=paths.land.waterline(q.z)+.05: continue
						var dist := Vector2(q.x-p.x,q.z-p.z).length()
						var weight := (1.-smoothstep(1.,5.,dist))*(1.-smoothstep(span*.54,span,j))
						if approach and dist<3. and j>2: _street[i] = 0
						_points[i].y = lerpf(q.y,gate.y+j*slope,.38*weight)
					row += 1


# Wide triangles can tilt a narrow tread even after grading its centre.
# Limit crossfall and rise together so a level bend does not become a step.
func _level_treads() -> void:
	var all: Array[Curve3D] = paths.upland.duplicate()
	for link in paths.passes:
		if maxi(link.a,link.b)>=Paths.Villages.FIRST: all.append(link.lane)
	var links := all.size()
	var crossings: Array[Dictionary] = []
	var main_start := 0
	var bounds := PackedFloat32Array()
	var banks := PackedByteArray()
	banks.resize(_points.size())
	all.append_array(paths.tracks)
	for number in all.size():
		var lane := all[number]
		var remote := number<links
		if number==links: main_start = crossings.size()
		var pairs: Array[Dictionary] = []
		var limits := PackedFloat32Array()
		for step in range(2,floori(lane.get_baked_length()*2.)-1,2 if remote else 1):
			var j := step*.5
			var p := lane.sample_baked(j)
			if p.length_squared()<144. or (remote and absf(p.x)<43.): continue
			var along := (lane.sample_baked(j+1.)-lane.sample_baked(j-1.)).slide(Vector3.UP).normalized()
			var normal := along.cross(Vector3.UP)
			for direction: Vector3 in [normal*.76,-normal*.76,along*.93]:
				var gradient := Paths.GroundGradient.new()
				var edge := p+direction
				paths.ground(Vector2(edge.x,edge.z),gradient,1.)
				paths.ground(Vector2(p.x,p.z),gradient,-1.)
				pairs.append(gradient.weights)
				limits.append(.21 if direction.dot(along)>.5 else .034)
		# Constrain the triangle edges too, including vertices between samples.
		var stride := paths._offsets.size()+1
		var nodes: Dictionary[int,bool] = {}
		for pair in pairs:
			for i: int in pair:
				if pair[i]!=.0: nodes[i] = true
		for i in nodes:
			for n: int in [i+1,i+stride,i+stride+1]:
				if not nodes.has(n): continue
				var span := (_points[i]-_points[n]).slide(Vector3.UP).length()
				pairs.append({i:1.,n:-1.})
				limits.append(span*.24)
		# Long spans distribute a steep change across a bend instead of
		# forcing the last pair of triangles to absorb it at a junction.
		if remote:
			for j in range(1,floori(lane.get_baked_length())-5):
				var start := lane.sample_baked(j)
				var end := lane.sample_baked(j+5)
				if absf(start.x)<43.: continue
				var g := Paths.GroundGradient.new()
				paths.ground(Vector2(start.x,start.z),g,-1.)
				paths.ground(Vector2(end.x,end.z),g,1.)
				pairs.append(g.weights)
				limits.append(.155*(end-start).slide(Vector3.UP).length())

		for i in nodes:
			if _points[i].y<=paths.land.waterline(_points[i].z)+.05:
				banks[i] = 1
		crossings.append_array(pairs)
		bounds.append_array(limits)

	# Finish the connected paths together, including both ends of each pass.
	for sweep in 23:
		if sweep in [4,8,12,16]: _smooth_rows(.62)
		var first := main_start if sweep>=21 else 0
		var last := main_start if sweep<11 else crossings.size()
		for k in range(first,last):
			var row := crossings[k]
			var dy := .0
			var norm := .0
			for i: int in row:
				var w: float = row[i]
				dy += _points[i].y*w
				norm += w*w
			if absf(dy)<=bounds[k]+.005: continue
			var amount := clampf((dy-signf(dy)*bounds[k])*.83/maxf(.08,norm),-.63,.63)
			for i: int in row:
				if not banks[i] and (k>=main_start or not _street[i]):
					_points[i].y -= row[i]*amount


func _smooth_rows(amount: float) -> void:
	# The far hills have 5 m columns but still use the river's half-metre rows.
	# Filter along those narrow triangles, preserving the banks and door pads.
	var stride := paths._offsets.size()+1
	var rows := paths._rows.size()
	var source := _points.duplicate()
	for i in source.size():
		var p := source[i]
		if _street[i] or absf(p.x)<43. or absf(p.z)>114. or _distance[i]>_width[i]+3.: continue
		var row := (i/stride)%rows
		var total := .0
		var height := .0
		for j in range(maxi(0,row-12),mini(rows,row+13)):
			var dist := absf(paths._rows[j]-p.z)
			if dist>=4.: continue
			var w := 1.-dist/4.
			height += source[i+(j-row)*stride].y*w
			total += w
		_points[i].y = lerpf(p.y,height/total,amount*smoothstep(43.,62.,absf(p.x)))


# Relax steep triangles across a junction while preserving low banks.
func _round_shoulders() -> void:
	var stride := paths._offsets.size()+1
	var bank := stride*paths._rows.size()
	var starts := PackedInt32Array()
	var ends := PackedInt32Array()
	var rise := PackedFloat32Array()
	for i in _points.size():
		if _street[i] or _distance[i]>_width[i]+4. or absf(_points[i].x)<80.: continue
		if i%stride>=stride-2 or i%bank>=bank-stride: continue
		for j: int in [i+1,i+stride,i+stride+1]:
			if _street[j] or minf(_points[i].y,_points[j].y)<-.5 or _distance[j]>_width[j]+4.: continue
			starts.append(i)
			ends.append(j)
			rise.append(.17*(_points[i]-_points[j]).slide(Vector3.UP).length())
	for sweep in 14:
		for k in starts.size():
			var i := starts[k]
			var j := ends[k]
			var dy := _points[j].y-_points[i].y
			if absf(dy)<=rise[k]: continue
			var shift := .5*(dy-signf(dy)*rise[k])
			_points[i].y += shift
			_points[j].y -= shift


func _grade(lane: Curve3D,route: int) -> void:
	var length_m := lane.get_baked_length()
	var count := ceili(length_m/1.25)
	var line := PackedVector3Array()
	for i in count+1: line.append(lane.sample_baked(length_m*i/count))
	# Limit rise in both directions, then round the crests and hollows.
	var lo := line.duplicate()
	var hi := line.duplicate()
	for pass_id in 2:
		lo.reverse()
		hi.reverse()
		for i in range(1,line.size()):
			var span := (lo[i]-lo[i-1]).slide(Vector3.UP).length()
			var rise := span*(.23 if route>=0 else .205)
			lo[i].y = minf(lo[i].y,lo[i-1].y+rise)
			hi[i].y = maxf(hi[i].y,hi[i-1].y-rise)
	for i in line.size():
		var from_start := (line[i]-line[0]).slide(Vector3.UP).length()
		var balanced := lerpf(lo[i].y,hi[i].y,.45)
		var cap := .38
		line[i].y = minf(balanced,line[0].y+cap*from_start) if i>0 else line[0].y
	if route==3:
		# The lighthouse and keeper's cottage share an existing summit platform.
		var summit := Valley.Country.LIGHT
		var ascent := lane.get_closest_offset(summit+Vector3(-3,0,6))
		for i in line.size():
			var along := length_m*i/count
			line[i].y = lerpf(line[0].y,summit.y,minf(1.,along/ascent))
			if along>ascent: line[i].y = summit.y-2.1*smoothstep(ascent+7.,length_m-4.,along)
	for sweep in 3:
		var original := line.duplicate()
		for i in range(1,count):
			line[i].y = (original[i-1].y+original[i+1].y+2.*original[i].y)*.25
	for i in line.size():
		var p := line[i]
		if route>=0 and route!=4 and i>=count-4: p.y = line[count-3].y
		if route<0 and absf(p.x)<43. and mini(i,count-i)<9: continue
		_stamp(p,.0,route<0)
	if route<0: return
	if route!=4:
		var end := line[count]
		end.y = line[count-3].y
		var out := (end-line[count-1]).slide(Vector3.UP).normalized()
		_stamp(end,3.3)
		_stamp(end+out*3.1,4.4)
	for j in 5:
		if route<Paths.Villages.FIRST and Paths.SIDE_HOMES.get(route,-1)!=j: continue
		var gate := paths.doorstep(lane,j)
		var center := gate.origin
		center.y = line[roundi(paths.gate_at(lane,j)*count/length_m)].y
		for k in 8: _stamp(center+gate.basis.z*(k*1.31),3.9 if k>=4 else .0)


# Work only along the irregular mesh rows beneath the tread and its shoulders.
func _stamp(p: Vector3,pad: float,link := false) -> void:
	var rows := paths._rows
	var offsets := paths._offsets
	var stride := offsets.size()+1
	var reach := 10.5+pad
	var first := rows.bsearch(p.z-reach)
	var last := rows.bsearch(p.z+reach)
	for row in range(first,last):
		var dx := p.x-paths.land.stream_x(rows[row])
		var d := absf(dx)-Valley.STREAM_HALF_WIDTH
		var base := (row+(rows.size() if dx>0. else 0))*stride
		for col in range(offsets.bsearch(d-reach),offsets.bsearch(d+reach)):
			var i := base+col
			var q := _points[i]
			if q.y<paths.land.waterline(q.z)+.05 and (p.z<320. or Vector2(q.x-p.x,q.z-p.z).length_squared()>14.): continue
			if link and _street[i]: continue
			var width := 1.8 if offsets[col]<34. else (3.1 if offsets[col]<80. else 5.5)
			var dist := Vector2(p.x-q.x,p.z-q.z).length()
			if dist>width+5.+pad: continue
			var weight := exp(-dist*dist/(width*(3.6 if p.z>320. else 1.72)))*(1.+pad*2.)
			if link and _main[i]: weight *= .28
			_distance[i] = minf(_distance[i],dist-pad)
			_width[i] = width
			_target[i] += p.y*weight
			_weights[i] += weight


# Match the whole clearing to the approach after grading. The outer bank
# triangles span five metres, so the level area extends beyond the walls.
func _fit_clearings() -> void:
	paths._vertices = _points
	for j in Valley.Country.FOLDS.size():
		var centre: Vector2 = Valley.Country.FOLDS[j].at
		var lane := paths.upland[j]
		var entry := lane.sample_baked(lane.get_baked_length()-18.)
		var height := paths.ground(Vector2(entry.x,entry.z)).y
		_terrace(centre,height,18.,32.)
	for i in Paths.Villages.PLACES.size():
		var lane := paths.tracks[Paths.Villages.FIRST+i]
		var at := lane.get_baked_length()*Paths.Villages.WORK
		var p := lane.sample_baked(at)
		var side := (lane.sample_baked(at+1.)-p).cross(Vector3.UP).normalized()
		var site := p+side*Paths.Villages.WORK_OFFSET
		_terrace(Vector2(site.x,site.z),paths.ground(Vector2(p.x,p.z)).y,7.,12.)
	var beacon := Valley.Country.LIGHT
	_terrace(Vector2(beacon.x+2.2,beacon.z),beacon.y,10.,15.)
	var port := Valley.Country.PORT
	# Keep the apron on land, leaving the water below the jetty.
	_terrace(Vector2(port.x,port.z-5.),port.y,14.,19.,port.z)


func _terrace(centre: Vector2,height: float,inner: float,outer: float,shore := INF) -> void:
	var stride := paths._offsets.size()+1
	var bank := paths._rows.size() if centre.x>0. else 0
	var first := paths._rows.bsearch(centre.y-outer)
	var last := paths._rows.bsearch(centre.y+outer)
	for row in range(first,last):
		var start := (row+bank)*stride
		for i in range(start,start+stride):
			var p := _points[i]
			var distance := Vector2(p.x,p.z).distance_to(centre)
			if distance<outer:
				var blend := smoothstep(inner,outer,distance)
				if p.z>shore: blend = maxf(blend,smoothstep(shore,shore+4.,p.z))
				_points[i].y = lerpf(height,p.y,blend)


# The quay faces west. Cut the bank under the rear wall after grading the nearby path.
func _fit_quay(site: Vector3) -> void:
	var stride := paths._offsets.size()+1
	var first := paths._rows.bsearch(site.z-2.72)-1
	var last := paths._rows.bsearch(site.z+2.72)
	for row in range(first,last+1):
		var start := (paths._rows.size()+row)*stride
		for col in stride:
			var i := start+col
			var dx := _points[i].x-site.x
			if dx>4.: break
			if dx< -4.: continue
			var blend := 1.-smoothstep(2.75,4.,dx)
			_points[i].y = minf(_points[i].y,lerpf(_points[i].y,site.y-.1,blend))
