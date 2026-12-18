extends Node3D

const Days := preload("days_out.gd")
const Tables := preload("common_tables.gd")
const Trade := preload("river_trade.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const ControlWind := preload("res://systems/interaction/interaction_system.gd")
const Scent := preload("res://systems/wind/fragrance.gd")
const Pen := preload("wind_stitches.gd")
const Verge := preload("living_verge.gd")
const Post := preload("highland_post.gd")
const Art := preload("herb_art.gd")
const Homes := preload("fragrant_homes.gd")
const Trails := preload("scent_trails.gd")
const SCAN := .23

class Bed:
	var root := Node3D.new()
	var flowers := MeshInstance3D.new()
	var kind := 0
	var at := .0
	var route := 0
	var pool := -1
	var full := .0
	var open := .0
	var waiting := .0
	var visitor := -1
	var picked := -48.
	var mixing := Vector4.ZERO
	var harvests := 0

	func tip() -> Vector3:
		return root.position+Vector3.UP*.72

	func yield_scent() -> Vector4:
		return Scent.dose(kind,full*(.29+.71*open))

var beds: Array[Bed] = []
var homes := Homes.new()
var trails := Trails.new()
var _control: ControlWind
var _field: Wind
var _days: Days
var _post: Post
var _verge: Verge
var _pen: Pen
var _trade: Trade
var _art: Array[Mesh] = []
var _scan := .0
var _dt := .0
var _trail_time := .0
var _start := 0
var _step := 0
var _last := .0
var _around: Array[Bed] = []


func setup(days: Days,verge: Verge,post: Post,pen: Pen,control: ControlWind) -> void:
	_days = days
	_field = control.field
	_control = control
	_post = post
	_pen = pen
	_trade = days.tables._trade
	_verge = verge
	var basket := Art.basket()
	for k in 4: _art.append(Art.spray(k))
	var shelves: Array[Tables.Supper] = []
	for i in days.gardens.sites.size():
		var pool := days.gardens.sites[i]
		var bed := Bed.new()
		bed.route = pool.route
		bed.pool = i
		bed.at = pool.at
		bed.kind = (pool.route*3+i%2)%4
		var side := 1. if i%2==0 else -1.
		var best := INF
		for k in 10:
			var angle := k*.46-.92
			var offset := Vector3(1.68*side*cos(angle),0,1.53*sin(angle))
			var trial := pool.root.to_global(offset)
			var p := days.paths.ground(Vector2(trial.x,trial.z))
			var lane := days.paths.tracks[pool.route]
			var d := lane.get_closest_offset(p)
			var gap := p.distance_to(lane.sample_baked(d))
			var cost := absf(p.y-pool.root.position.y)+absf(gap-1.64)*.61
			if days.paths.land.water_distance(p)<.32: cost += 4.
			if cost<best:
				best = cost
				bed.root.position = p
				bed.at = d
		bed.root.basis = pool.root.basis
		beds.append(bed)
		add_child(bed.root)
		var base := MeshInstance3D.new()
		base.mesh = basket
		base.visibility_range_end = 54.
		bed.root.add_child(base)
		bed.root.add_child(bed.flowers)
		bed.flowers.position = Vector3.UP*.39
		bed.flowers.visibility_range_end = 54.
		var shelf := Tables.Supper.new(bed.root)
		shelf.route = bed.route
		shelf.local = [1,0,3,2][bed.kind]
		shelf.hook = Vector3(.32,.49,.09)
		shelves.append(shelf)
	_start = _trade.goods.size()
	days.tables.stock(shelves,3107)
	homes.setup(self,days)
	trails.setup(self,pen,_field,days.paths)
	days.passing.connect(_pick)
	post.unloaded.connect(_unload)
	pen.steep = _draw_scent
	verge.nectar = _nectar
	control.wind_choice.connect(_surge)


func reset(hour: float,fresh := true) -> void:
	_last = hour
	_scan = .0
	_dt = .0
	_trail_time = .0
	_step = 0
	_around.clear()
	homes.reset()
	trails.reset()
	for j in beds.size():
		var b := beds[j]
		b.kind = (b.route*3+j%2)%4
		b.flowers.mesh = _art[b.kind]
		b.full = .76+.19*cos(j*2.4)
		b.open = Scent.opening(b.kind,hour)
		b.waiting = .17*(j%5)
		b.visitor = -1
		b.picked = -48.
		b.mixing = Vector4.ZERO
		b.harvests = 0
	if not fresh: return
	for i in range(_start,_trade.goods.size()):
		var item := _trade.goods[i]
		for b in beds:
			if item.home.get_parent()==b.root:
				item.piece.matter.scent = Scent.dose(b.kind,.52)
				break


func _pick(a: Days.Local,previous: float,hour: float) -> void:
	var k := homes.people[a.id]
	if hour-k.gathered<4. or Scent.amount(k.bundle)>.66 or a.crossing: return
	for j in range(2*a.route,mini(beds.size(),2*a.route+2)):
		var b := beds[j]
		if b.at<minf(previous,a.at)-.52 or b.at>maxf(previous,a.at)+.52: continue
		if b.full<.37 or hour-b.picked<.34 or (b.visitor==a.id and hour-b.picked<12.): continue
		var preferred := (a.id+a.home)%4
		if b.kind!=preferred and k.familiar[b.kind]<.09 and a.action!=Days.Hobby.GATHER and b.open<.56: continue
		var gift := Scent.absorb(k.bundle,Scent.dose(b.kind,.36))
		k.bundle += gift
		k.familiar = k.familiar.lerp(k.bundle,.54)
		k.flowers += 1
		k.gathered = hour
		k.giver = -1
		b.full -= Scent.amount(gift)*.58
		b.harvests += 1
		b.visitor = a.id
		b.picked = hour
		a.glance = b.tip()
		a.pause = maxf(1.8,a.pause)
		a.tending_until = hour+.031
		return


func _unload(item: Trade.Belonging,stop: Post.Stop,_hour: float) -> void:
	var m := item.piece.matter
	var route := stop.table.route
	if m.scent.length_squared()>.001 and (m.pollen>=0 or not m.burr.is_empty() or m.spores>.04):
		var b := beds[route*2+stop.visits%2]
		var portion := Scent.absorb(b.mixing,m.scent*.33)
		m.scent -= portion
		b.mixing += portion
	if not stop.locals.is_empty():
		m.scent += Scent.absorb(m.scent,Scent.dose(stop.table.local,.26*stop.growth))


func _nectar(p: Vector3) -> float:
	return minf(1.,Scent.amount(trails.sample(p,2.6)))


func _source(p: Vector3) -> Vector4:
	var result := Vector4.ZERO
	for b in beds:
		var d := p.distance_squared_to(b.tip())
		if d<2.89: result += b.yield_scent()*(1.-d/2.89)
	if p.length_squared()<1024.:
		for h in _verge.patches:
			if p.distance_squared_to(h.petal)<1.44:
				result.x += h.bloom*.33
	for s in _post.stops:
		if s.crop and p.distance_squared_to(s.crop.global_position+Vector3.UP*.35)<3.61:
			result += Scent.dose(s.table.local,s.growth*.73)
	for j in homes.sills.size():
		var room := _days.hearths.rooms[j]
		if p.distance_squared_to(room.leaf.global_position)<2.25:
			result += homes.sills[j].bouquet*.53+homes.sills[j].wreath*.34
	return result/maxf(1.,Scent.amount(result))


func _draw_scent(p: Vector3,line: Pen.Stroke) -> void:
	var bloom := _source(p)+trails.sample(p,1.07)
	var air := _control.active
	if air:
		var carried := air.breath.scent*.072
		air.breath.scent -= carried
		bloom += carried*5.
		for piece: Trade.Parts.Part in _control._groups[air]:
			if piece.matter: bloom += piece.matter.scent*.18
	if bloom.length_squared()<.0001: return
	# A second flower can change a saturated line without increasing the total.
	line.perfume += bloom*.28
	line.perfume /= maxf(1.,Scent.amount(line.perfume))


func _surge(action: StringName) -> void:
	var flow := _control.active
	if action!=&"awaken" or not flow or flow.breath.scent.length_squared()<.001: return
	var axis := -_control.camera.global_basis.z
	var tint := flow.breath.scent
	flow.breath.scent *= .61
	for j in 5:
		var p := flow.spine(TAU*j/5.)
		var direction := (axis+_control.camera.global_basis.x*(j-2)*.13).normalized()
		trails.emit(p,tint*.49,direction*5.)
	_field.emit_gust(flow.center,axis,3.24,1.65)


func _imbue(item: Trade.Belonging,source: Vector4) -> void:
	var m := item.piece.matter
	var rate := (.027+.24*m.uptake)*(1.-m.ice*.69)
	m.scent += Scent.absorb(m.scent,source*rate)


func _flow() -> void:
	for flow: ControlWind.Current in _control._groups:
		if flow.releasing or not flow.breath.alive: continue
		var air := flow.breath
		var source := _source(flow.center)+trails.sample(flow.center,1.21)*.046
		if flow.trail_samples()>0:
			for j in 3:
				source += _source(flow.spine(TAU*(j+_step*.13-floorf(_step*.13))/3.))*.33
		air.scent += source*.19
		air.scent /= maxf(1.,Scent.amount(air.scent))
		for piece: Trade.Parts.Part in _control._groups[flow]:
			if not piece.matter: continue
			var m := piece.matter
			var share := (air.scent-m.scent)*(.064+.085*m.uptake)
			air.scent -= share
			m.scent += share
		if air.scent.length_squared()<.0009: continue
		if _step%3==0 and flow.center.distance_squared_to(_field.player.position)<900.:
			var tip := flow.spine(fposmod(air.angle,TAU))
			trails.emit(tip,air.scent*.48,flow.velocity*.26+_field.sample_at(tip))
		air.scent *= .994 if air.water>.1 else .989


func _weave(hour: float) -> void:
	for line in _pen.lines:
		if line.perfume.length_squared()<.001: continue
		var first := line.points[0]
		var end := line.points[-1]
		if _step%4==0 and line.bounds.grow(22.).has_point(_field.player.position):
			trails.emit(first,line.perfume*.76,first.direction_to(line.points[1]),line)
		if line.delivered: continue
		line.delivered = true
		if line.looped():
			var middle := line.bounds.get_center()
			for j in homes.sills.size():
				var room := _days.hearths.rooms[j]
				if middle.distance_squared_to(room.curtain.global_position)>9.: continue
				var sill := homes.sills[j]
				sill.wreath = line.perfume*.71
				sill.received += 1
				sill.last = hour
				break
		else:
			# An open stroke carries its mixture to the object at the far end.
			for item in _trade.goods:
				if not item.piece.dormant and item.piece.pose.origin.distance_squared_to(end)<1.44:
					_imbue(item,line.perfume*1.7)
			if line.fertile:
				for b in beds:
					if b.tip().distance_squared_to(end)>2.89: continue
					var pollen := line.perfume
					pollen[b.kind] = .0
					b.mixing += Scent.absorb(b.mixing,pollen*.51)
					break


func _windows(hour: float,eye: Vector3) -> void:
	for j in homes.sills.size():
		var r := _days.hearths.rooms[j]
		if r.root.global_position.distance_squared_to(eye)>400.: continue
		var s := homes.sills[j]
		var p := r.leaf.global_position
		var incoming := trails.sample(r.curtain.global_position,2.16)+trails.sample(p,1.66)
		for flow in _field.currents:
			if flow.releasing or p.distance_squared_to(flow.center)>3.61: continue
			incoming += flow.breath.scent*.36
		for item in _trade.goods:
			var part := item.piece
			if part.dormant or part.pose.origin.distance_squared_to(p)>1.37: continue
			_imbue(item,s.bouquet*.32+s.wreath*.23)
			incoming += part.matter.scent*.47
			if not part.current and part.state==Trade.Parts.State.RESTING and hour-s.last>.46:
				var gift := Scent.absorb(s.bouquet,part.matter.scent*.31)
				if Scent.amount(gift)>.025:
					s.bouquet += gift
					s.last = hour
					part.matter.scent -= gift
		var scent := incoming+s.bouquet*.62+s.wreath*.54
		if scent.length_squared()<.0025: continue
		if _step%5==0:
			trails.emit(p,scent*.36,-r.root.global_basis.z+Vector3.UP*(.36+r.flutter))
		for id in r.company:
			homes.inhale(_days.people[id],scent,p,hour)
		if r.cat: r.flick = maxf(r.flick,minf(.5,incoming.length()*.45))


func _sample(hour: float,eye: Vector3) -> void:
	_step += 1
	_around.clear()
	for b in beds:
		if b.root.position.distance_squared_to(eye)>900.: continue
		_around.append(b)
		var wet := _days.gardens.sites[b.pool]
		var sun := Scent.opening(b.kind,hour)
		b.open = sun*(1.-wet.frost*.87)
		var gust := _field.disturbance(b.tip())
		b.waiting -= SCAN*(1.+minf(4.,gust.length()))
		if b.waiting<=.0 and b.full>.12:
			var mix := b.yield_scent()
			trails.emit(b.tip(),mix*.64,Vector3.UP*.48+gust)
			b.waiting = 1.73-b.open*.95
		for item in _trade.goods:
			var p := item.piece
			if p.dormant or p.pose.origin.distance_squared_to(b.tip())>1.25: continue
			_imbue(item,b.yield_scent())
			if not p.current and p.state==Trade.Parts.State.RESTING and (p.matter.pollen>=0 or not p.matter.burr.is_empty() or p.matter.spores>.04):
				var foreign := p.matter.scent
				foreign[b.kind] = .0
				var take := Scent.absorb(b.mixing,foreign*.042)
				b.mixing += take
				p.matter.scent -= take
	_flow()
	_weave(hour)
	_windows(hour,eye)
	for a in _days.people:
		if a.indoors or a.body.position.distance_squared_to(eye)>576.: continue
		var face := a.body.position+Vector3.UP*1.43
		var mix := trails.sample(face,2.42)
		if mix.length_squared()>.005: homes.inhale(a,mix,face-_field.sample_at(face),hour)
	for item in _trade.goods:
		var p := item.piece
		if p.dormant or p.pose.origin.distance_squared_to(eye)>361.: continue
		if _step%3==0: _imbue(item,trails.sample(p.pose.origin,1.12))
		if _step%6==0 and p.matter.scent.length_squared()>.04:
			trails.emit(p.pose.origin,p.matter.scent*.29,Vector3.UP*.41)


func advance(dt: float,hour: float) -> void:
	_dt += dt
	if _dt<.032: return
	var elapsed := minf(.12,_dt)
	_dt = .0
	_scan -= elapsed
	var camera := get_viewport().get_camera_3d()
	var eye := camera.global_position if camera else _field.player.position
	if _scan<=.0:
		_scan = SCAN
		_sample(hour,eye)
	for b in _around:
		var leaf := b.flowers
		var push := _field.sample_at(b.tip())
		leaf.rotation.z = lerpf(leaf.rotation.z,-.12*push.dot(b.root.basis.x),minf(1.,elapsed*6.))
		leaf.rotation.x = lerpf(leaf.rotation.x,.12*push.dot(b.root.basis.z),minf(1.,elapsed*6.))
		leaf.scale = Vector3(.54+.46*b.open,.42+.59*b.full,.54+.46*b.open)*(1.-.74*_field.climate.season.w)
	homes.draw(elapsed,eye)
	_trail_time -= elapsed
	trails.advance(elapsed,_trail_time<=.0,eye)
	if _trail_time<=.0: _trail_time = .095


func pass_time(hour: float) -> void:
	var span := clampf(hour-_last,.0,3.)
	_last = hour
	homes.age()
	for b in beds:
		var pool := _days.gardens.sites[b.pool]
		b.open = Scent.opening(b.kind,hour)*(1.-pool.frost*.87)
		var water := minf(pool.water,.024*(1.-pool.frost))
		pool.water -= water
		b.full = clampf(b.full+water*(4.+pool.cover*2.)+.026*pool.fungus-.038-.06*pool.salt-.14*_field.climate.season.w,.04,1.)
		var other := Scent.dominant(b.mixing)
		if other>=0 and other!=b.kind and b.mixing[other]>.32 and b.full<.53 and pool.water>.22:
			b.kind = other
			b.flowers.mesh = _art[other]
			b.mixing *= .19
			pool.cover = minf(1.,pool.cover+.041)
		b.mixing *= .87
	for item in _trade.goods:
		var m := item.piece.matter
		m.scent *= exp(-span*(.024+.037*m.warmth+.062*m.moisture)*(1.18-.54*m.uptake))
	for flow in _field.currents:
		flow.breath.scent *= exp(-span*.058)
	for line in _pen.lines:
		line.perfume *= exp(-span*.092)


func snapshot() -> Dictionary:
	var rows := []
	for b in beds:
		rows.append([b.full,b.kind,b.visitor,b.picked,b.mixing,b.harvests])
	return {"beds":rows,"homes":homes.snapshot()}


func restore(data: Dictionary,hour: float) -> void:
	reset(hour,data.is_empty())
	if data.is_empty(): return
	var rows: Array = data.get("beds",[])
	for i in mini(rows.size(),beds.size()):
		var b := beds[i]
		var row: Array = rows[i]
		b.full = row[0]
		b.kind = row[1]
		b.open = Scent.opening(b.kind,hour)
		b.visitor = row[2]
		b.picked = row[3]
		b.mixing = row[4]
		b.harvests = row[5]
		b.flowers.mesh = _art[b.kind]
	homes.restore(data.get("homes",[]))
