extends MultiMeshInstance3D

const Paths := preload("footpaths.gd")
const Trade := preload("river_trade.gd")
const Art := preload("garden_craft.gd")
const Shapes := preload("shapes.gd")
const ControlWind := preload("res://systems/interaction/interaction_system.gd")
const Year := preload("res://systems/wind/almanac.gd")
const LIMIT := 12
const LENGTH := 96

class Stroke:
	var points := PackedVector3Array()
	var tint := Color.WHITE
	var colors := PackedColorArray()

	func tone(i: int) -> Color:
		return colors[i] if i<colors.size() else tint
	var born := .0
	var watered := false
	var heat := .0
	var impulse := .0
	var orbit := Vector3.ZERO
	var center := Vector3.ZERO
	var radius := .0

	func measure() -> void:
		if not looped(): return
		center = bounds.get_center()
		var area := Vector3.ZERO
		var span := .0
		for i in points.size():
			var ray := points[i]-center
			area += ray.cross(points[(i+1)%points.size()]-center)
			span += ray.length()
		radius = span/points.size()
		if area.length()>.8*radius*radius: orbit = area.normalized()
	var silt := .0
	var spores := .0
	var perfume := Vector4.ZERO
	var delivered := false

	func looped() -> bool:
		return points.size()>7 and points[0].distance_squared_to(points[-1])<1.44 and bounds.size.length()>1.54
	var fertile := false
	var sprouted := 0
	var print_data := PackedByteArray()
	var bounds := AABB()

signal completed(line: Stroke)
var steep: Callable
var brush: Callable
var pigment: Callable
var indoors: Callable
var airborne: Callable
var lines: Array[Stroke] = []
var draft: Stroke
var _control: ControlWind
var _paths: Paths
var _trade: Trade
var _note: Callable
var _sow: Callable
var _refresh := .0
var _ending := false


func setup(control: ControlWind,paths: Paths,trade: Trade,note: Callable,sow: Callable) -> void:
	_control = control
	_paths = paths
	_trade = trade
	_note = note
	_sow = sow
	var shape := Shapes.new()
	for side: int in [-1,1]:
		shape.quad(Vector3(0,0,-.51),Vector3(side*.54,.12,-.11),Vector3(0,0,.51),Vector3(0,-.12,.0),Color.WHITE)
		shape.triangle(Vector3.ZERO,Vector3(side*.14,.06,.29),Vector3(.86*side,.42,.4),Color("ffe7ae"))
	var ink := StandardMaterial3D.new()
	ink.vertex_color_use_as_albedo = true
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = shape.finish(ink)
	multimesh.instance_count = (LIMIT+1)*LENGTH
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reset()


func reset() -> void:
	draft = null
	lines.clear()
	_ending = false
	_refresh = .0
	multimesh.visible_instance_count = 0


func pen(down: bool,undo := false) -> void:
	if undo:
		if draft: draft = null
		elif not lines.is_empty(): lines.pop_back()
		_ending = false
	elif down and not draft:
		draft = Stroke.new()
		var air := _control.field.climate
		draft.born = _trade._now
		var tone: int = [4,5,2,1][Year.quarter(air.clock)]
		if _control.active:
			var flow := _control.active
			draft.watered = flow.breath.water>.19
			if flow.breath.pollen>=0:
				tone = flow.breath.pollen
				draft.fertile = true
			for part: Trade.Parts.Part in _control._groups.get(flow,[]):
				if not part.matter: continue
				if part.matter.kind in [&"SEED",&"PETAL"] or part.matter.pollen>=0 or not part.matter.burr.is_empty(): draft.fertile = true
				if part.matter.stain>=0: tone = part.matter.stain
				if part.matter.moisture>.42: draft.watered = true
		draft.tint = Art.TONES[tone%Art.TONES.size()]
		_ending = false
	elif not down and draft:
		_ending = true
	_refresh = .0


func _dab(p: Vector3) -> void:
	if brush.is_valid(): brush.call(p,draft)
	if _control.active:
		var flow := _control.active
		var energy := minf(.024*flow.breath.warmth,1.-draft.heat)
		draft.heat += energy
		flow.breath.warmth -= energy
		var dust := minf(minf(flow.breath.spores,.028),1.-draft.spores)
		var mud := minf(minf(flow.breath.silt,.041),1.-draft.silt)
		flow.breath.spores -= dust
		flow.breath.silt -= mud
		draft.spores += dust
		draft.silt += mud
		for part: Trade.Parts.Part in _control._groups.get(flow,[]):
			if not part.matter or part.current!=flow: continue
			var m := part.matter
			var take := m.absorb(.0,-minf(.032,1.-draft.silt),-minf(.019,1.-draft.spores))
			draft.silt -= take.y
			draft.spores -= take.z
			if draft.silt>.95 and draft.spores>.95: break
	if steep.is_valid(): steep.call(p,draft)
	var ink := draft.tint if draft.colors.is_empty() else draft.colors[draft.colors.size()-1]
	if pigment.is_valid():
		var shade: Color = pigment.call(p)
		if shade.a>.0: ink = ink.lerp(shade,.52)
	if _paths.land.water_distance(p)<.0 and p.y-_paths.land.waterline(p.z)<1.45:
		draft.watered = true
		ink = ink.lerp(Color("72c2bf"),.21)
	for j in range(lines.size()-1,-1,-1):
		var other := lines[j]
		if not other.bounds.grow(.39).has_point(p): continue
		var k := -1
		var best := .39*.39
		for n in other.points.size():
			var d := other.points[n].distance_squared_to(p)
			if d<best:
				k = n
				best = d
		if k<0 or _surface(p,other.points[k])!=other.points[k]: continue
		ink = ink.lerp(other.tone(k),.37)
		var exchange := (other.heat-draft.heat)*.22
		draft.heat += exchange
		other.heat -= exchange
		var aroma := (other.perfume-draft.perfume)*.26
		other.perfume -= aroma
		draft.perfume += aroma
		draft.watered = draft.watered or other.watered
		draft.fertile = draft.fertile or other.fertile
		var share := minf(other.spores*.22,1.-draft.spores)
		draft.spores += share
		other.spores -= share
		var earth := minf(other.silt*.22,1.-draft.silt)
		draft.silt += earth
		other.silt -= earth
		_note.call("COLOURS_MEET")
		break
	if draft.spores>.03: ink = ink.lerp(Color("fac761"),.17*draft.spores)
	if draft.silt>.03: ink = ink.lerp(Color("b76841"),.14*draft.silt)
	if draft.perfume.length_squared()>.0004:
		ink = ink.lerp(preload("res://systems/wind/fragrance.gd").tint(draft.perfume),.35)
	draft.points.append(p)
	draft.colors.append(ink)


func _surface(start: Vector3,point: Vector3) -> Vector3:
	if start.distance_squared_to(point)<.0004: return point
	var ray := PhysicsRayQueryParameters3D.create(start,point,1)
	ray.hit_back_faces = true
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty(): return point
	return hit.position+point.direction_to(start)*.055


func _sample() -> void:
	var point := _control.active.center if _control.active else _control.camera.global_position-_control.camera.global_basis.z*2.27
	var ground := _paths.ground(Vector2(point.x,point.z))
	if _paths.land.water_distance(point)<0.: ground.y = _paths.land.waterline(point.z)
	if point.y-ground.y<2.5 and not (indoors.is_valid() and indoors.call(point)):
		if not airborne.is_valid() or not airborne.call(point): point.y = ground.y+.34
	if not _control.active: point = _surface(_control.camera.global_position,point)
	var count := draft.points.size()
	if count==0:
		_dab(point)
	else:
		var last := draft.points[count-1]
		var span := last.distance_to(point)
		if span>9. or (span>.22 and _surface(last,point)!=point): _ending = true
		elif span>.22:
			var steps := ceili(span/.42)
			for j in mini(steps,LENGTH-count):
				_dab(last.lerp(point,(j+1.)/steps))
	if draft.points.size()>=LENGTH: _ending = true
	if not _ending: return
	if draft.points.size()>=2:
		draft.print_data = _pattern(draft)
		draft.measure()
		if lines.size()==LIMIT: lines.pop_front()
		lines.append(draft)
		completed.emit(draft)
		_note.call("WIND_STITCH")
		if _control.active:
			for part: Trade.Parts.Part in _control._groups.get(_control.active,[]):
				if _trade.registry.has(part):
					var item: Trade.Belonging = _trade.registry[part]
					if item.inset:
						_trade.print_on(item,draft.print_data,draft.born)
	draft = null
	_ending = false


# Project onto the two widest axes and preserve gaps between separate strokes.
func portrait(design: Array) -> PackedByteArray:
	var line := Stroke.new()
	line.tint = Art.LINEN
	var breaks := PackedInt32Array()
	for layer: Array in design:
		breaks.append(line.points.size())
		line.points.append_array(layer[0])
		for j in layer[0].size(): line.colors.append(Art.TONES[int(layer[1])%Art.TONES.size()])
	return _pattern(line,breaks)


func _pattern(line: Stroke,breaks := PackedInt32Array()) -> PackedByteArray:
	var cloth := Image.create(160,96,false,Image.FORMAT_RGB8)
	cloth.fill(Color("213f52"))
	var box := AABB(line.points[0],Vector3.ZERO)
	for point in line.points: box = box.expand(point)
	line.bounds = box
	var axes := [0,2,1]
	axes.sort_custom(func(a: int,b: int) -> bool: return box.size[a]>box.size[b])
	var x: int = axes[0]
	var y: int = axes[1]
	var scale_at := minf(134./maxf(.01,box.size[x]),64./maxf(.01,box.size[y]))
	for j in 37:
		for side in [6,87]:
			cloth.fill_rect(Rect2i(j*4+6,side,2,2),line.tint)
	var prev := Vector2.ZERO
	for i in line.points.size():
		var delta := line.points[i]-box.get_center()
		var dot := Vector2(80,48)+Vector2(delta[x],-delta[y] if y==1 else delta[y])*scale_at
		if i==0 or breaks.has(i): prev = dot
		var n := maxi(1,ceili(dot.distance_to(prev)))
		for j in n:
			var p := Vector2i(prev.lerp(dot,(j+1.)/n))
			cloth.fill_rect(Rect2i(p.x-2,p.y-2,5,5),line.tone(i))
		if i%4==0: cloth.fill_rect(Rect2i(Vector2i(dot)-Vector2i.ONE,Vector2i(3,3)),Art.LINEN)
		prev = dot
	return cloth.get_data()


# Copy the crease in camera space. The original still carries its own soil and water.
func wings(eye: Vector3) -> Dictionary:
	var line := nearest(eye,5.)
	if not line or line.points.size()<2: return {}
	var frame := _control.camera.global_basis.inverse()
	var bounds := AABB(frame*(line.points[0]-eye),Vector3.ZERO)
	for p in line.points:
		bounds = bounds.expand(frame*(p-eye))
	var span := bounds.size[bounds.get_longest_axis_index()]
	if span<.04: return {}
	var path := PackedVector3Array()
	for p in line.points:
		var v := (frame*(p-eye)-bounds.get_center())*(1.54/span)
		v.x += .81
		path.append(v)
	return {"points":path,"ink":line.tone(line.points.size()/2)}


func nearest(p: Vector3,range_m: float) -> Stroke:
	for j in range(lines.size()-1,-1,-1):
		var line := lines[j]
		if not line.bounds.grow(range_m).has_point(p): continue
		var closest := range_m*range_m
		var anchor := Vector3.INF
		for point in line.points:
			var distance := p.distance_squared_to(point)
			if distance<closest:
				anchor = point
				closest = distance
		if anchor.is_finite() and _surface(p,anchor)==anchor: return line
	return null


# A stroke lends its tangent. The free end lets the wind escape into the valley.
func drift(p: Vector3,wind: Vector3,passenger: bool) -> Vector3:
	var combined := Vector3.ZERO
	var total := .0
	var reach := .0
	for line in lines:
		var spinning := line.orbit!=Vector3.ZERO
		if not line.bounds.grow(2.4).has_point(p): continue
		var points := line.points
		var n := points.size()
		if not spinning and (p-points[-1]).dot(points[-1]-points[-2])>0. and p.distance_squared_to(points[-1])<5.76: continue
		var closest := 5.76
		var anchor := points[0]
		var guide := Vector3.ZERO
		for i in (n if spinning else n-1):
			var end := points[(i+1)%n]
			if points[i].distance_squared_to(end)<.00001: continue
			var near := Geometry3D.get_closest_point_to_segment(p,points[i],end)
			var distance := p.distance_squared_to(near)
			if distance>=closest: continue
			closest = distance
			anchor = near
			var tangent := points[maxi(i-1,0)].direction_to(points[mini(i+2,n-1)])
			if spinning: tangent = points[(i+n-1)%n].direction_to(points[(i+2)%n])
			guide = tangent*(3.47+line.impulse)+(near-p)*1.46
		var weight := 1.-smoothstep(.86,5.76,closest)
		if spinning:
			# A tilted loop turns in its own plane. A second stroke can pull
			# a leaf out through a crossing, even at the closing seam.
			var ray := p-line.center
			var radial := ray.slide(line.orbit)
			var core := (1.-smoothstep(.45,1.06,radial.length()/line.radius))*(1.-smoothstep(.21,1.24,absf(ray.dot(line.orbit))))
			var spin := line.orbit.cross(radial)/line.radius
			var return_flow := spin*(4.21+line.impulse)-line.orbit*ray.dot(line.orbit)*1.74
			guide = guide.lerp(return_flow,core)
			weight = maxf(weight,core)
		if weight<=.0 or _surface(p,anchor)!=anchor: continue
		guide.y += line.heat*2.4
		combined += guide*weight
		total += weight
		reach = maxf(reach,weight)
	if total<=.0: return wind
	if passenger and reach>.92: _note.call("RIDE_STITCH")
	return wind.lerp(combined/total,reach)


func pass_time(hour: float) -> void:
	var season := Year.weights(hour)
	for line in lines:
		if hour<=line.born or line.sprouted>=4 or season.w>.54: continue
		var j := floori((line.sprouted+.5)*line.points.size()/4.)
		var p := line.points[j]
		if indoors.is_valid() and indoors.call(p):
			line.sprouted += 1
			continue
		var soil := _control.field.climate.sample(p)
		if not line.fertile and not line.watered and soil.w<.46 and line.silt<.04: continue
		if p.y-_paths.ground(Vector2(p.x,p.z)).y>2.6: continue
		var family := 2 if line.watered else 0
		var age := 1
		if line.spores>=.035 and (line.watered or soil.w>.44):
			family = 1
		elif line.silt>=.078 and line.fertile and line.watered:
			age = 3
		if _sow.call(p,family,age):
			if family==1: line.spores -= .035
			if age==3: line.silt -= .078
			if p.distance_squared_to(_control.field.player.position)<100.:
				_note.call("SPORE_LINE" if family==1 else "WOOD_LINE" if age==3 else "STITCH_BLOOM")
		line.sprouted += 1


func _draw_line(line: Stroke,offset: int,t: float) -> int:
	var eye := _control.field.player.position
	for i in line.points.size():
		var p := line.points[i]
		if p.distance_squared_to(eye)>4900.: continue
		var axis := line.points[mini(i+1,line.points.size()-1)]-line.points[maxi(i-1,0)]
		if axis.length_squared()<.0001: axis = Vector3.FORWARD*.2
		var up := Vector3.RIGHT if absf(axis.normalized().y)>.96 else Vector3.UP
		var basis := Basis.looking_at(axis,up)
		var pulse := sin(i*.56-t*(3.+line.impulse))
		var width := .086+.026*pulse
		var water := line.watered and p.y-_paths.land.waterline(p.z)<1.46 and _paths.land.water_distance(p)<-.025
		if water: width *= .46
		var breeze := _control.field.disturbance(p) if p.distance_squared_to(eye)<100. else Vector3.ZERO
		p += breeze.limit_length(3.)*.14+Vector3.UP*(.055*sin(t*2.+i*.31))
		var stretch := Vector3(width,width,clampf(axis.length()*.38,.115,.44))
		multimesh.set_instance_transform(offset,Transform3D(basis.scaled_local(stretch),p))
		var hue := line.tone(i).lerp(Art.LINEN,.31+.28*pulse)
		if line.heat>.0: hue = hue.lerp(Color("ffb052"),line.heat*.68)
		if water: hue = hue.lerp(Color("69bdb0"),.43).darkened(.16+.42*_control.field.climate.season.w)
		multimesh.set_instance_color(offset,hue)
		offset += 1
	return offset


func advance(dt: float) -> void:
	_refresh -= dt
	if _refresh>0.: return
	_refresh = .042 if draft else .085
	if draft: _sample()
	var n := 0
	for line in lines:
		line.heat = maxf(.0,line.heat-.0026*_refresh)
		line.impulse = move_toward(line.impulse,.0,_refresh*.51)
		if line.bounds.grow(9.).has_point(_control.field.player.position):
			for i in range(0,line.points.size(),3):
				var gust := _control.field.exposed(line.points[i])
				if gust.length_squared()<.12: continue
				var heading := line.points[i].direction_to(line.points[mini(i+1,line.points.size()-1)])
				line.impulse = clampf(line.impulse+gust.dot(heading)*.43,-4.9,3.6)
				break
		n = _draw_line(line,n,_control.field.elapsed)
	if draft: n = _draw_line(draft,n,_control.field.elapsed)
	multimesh.visible_instance_count = n


func snapshot() -> Array:
	var rows: Array = []
	for line in lines:
		rows.append([line.points,line.tint,line.born,line.watered,line.fertile,line.sprouted,line.colors,line.silt,line.spores,line.perfume,line.delivered,line.heat,line.impulse])
	return rows


func restore(rows: Array) -> void:
	reset()
	for row: Array in rows.slice(0,LIMIT):
		var line := Stroke.new()
		line.points = row[0]
		line.tint = row[1]
		line.born = row[2]
		line.watered = row[3]
		line.fertile = row[4]
		line.sprouted = row[5]
		if row.size()>6: line.colors = row[6]
		if row.size()>8:
			line.silt = row[7]
			line.spores = row[8]
		if row.size()>9: line.perfume = row[9]
		if row.size()>10: line.delivered = row[10]
		if row.size()>11: line.heat = row[11]
		if row.size()>12: line.impulse = row[12]
		line.print_data = _pattern(line)
		line.measure()
		lines.append(line)
