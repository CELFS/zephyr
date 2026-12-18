extends Node3D

const Air := preload("flower_air.gd")
const Days := preload("days_out.gd")
const Pen := preload("wind_stitches.gd")
const Flow := preload("res://systems/wind/holding_current.gd")
const Nest := preload("res://systems/wind/nursery.gd")
const Scent := preload("res://systems/wind/fragrance.gd")
const Art := preload("spring_art.gd")
const Layer := Art.Layer
const Trade := preload("river_trade.gd")
const MAX_ROOTS := 192
const MAX_FLIGHT := 72
const SAMPLE := .26

class Root:
	var p: Vector3
	var lineage := PackedInt32Array()
	var origin: int:
		get: return lineage[0] if not lineage.is_empty() else -1
	var mix: Vector4
	var size := .0
	var wet := .0
	var fungus := .0
	var age := 0
	var reserve := .0
	var tree := false
	var picked := -24.
	var route := -1
	var at := .0
	var wild := false

class Fall:
	var p: Vector3
	var v: Vector3
	var delay: float
	var root: Root
	var age := .0

signal splash(point: Vector3,root: Root)
var roots: Array[Root] = []
var falling: Array[Fall] = []
var art := Art.new()
const Birds := preload("river_birds.gd")
var birds: Birds
var _air: Air
var _days: Days
var _soil: Callable
var _sample := .0
var _draw := .0
var _time := .0
var _hour := .0
var _terraces: Dictionary[int,Array] = {}
var _beaks: Dictionary[int,Root] = {}
var _last_gift: Dictionary[int,float] = {}


func setup(air: Air,sow: Callable) -> void:
	_air = air
	_days = air._days
	_soil = sow
	art.setup(self)
	air._control.dispersing.connect(_release)
	air._pen.completed.connect(_trace)
	_days.passing.connect(_pass)
	_days.flower_visit.connect(_visit)
	air._post.unloaded.connect(_unpack)


func reset() -> void:
	roots.clear()
	falling.clear()
	_terraces.clear()
	_last_gift.clear()
	_beaks.clear()
	_time = .0
	_hour = _air._last
	_sample = .0
	_draw = .0
	art.begin()
	art.finish()
	# Each route starts with a small, uneven clutch outside one of its rain hollows.
	for j in range(0,_air.beds.size(),2):
		var b := _air.beds[j]
		var pool := _days.gardens.sites[j]
		for k in 8:
			var p := b.root.position+Vector3(.87+.12*k,0,0).rotated(Vector3.UP,j+k*2.4)
			if p.distance_squared_to(pool.root.position)<1.84: continue
			var r := Root.new()
			r.p = p
			r.mix = Scent.dose(b.kind,1.)
			r.lineage = _days.grove.packet(pool.bed)
			r.wet = pool.water
			r.size = .53+.39*sin(k*2.3+j)
			r.fungus = pool.fungus
			r.reserve = r.size*.55
			r.wild = true
			if _land(r):
				if k>=3: break


func _index(r: Root) -> void:
	if r.route<0: return
	if not _terraces.has(r.route): _terraces[r.route] = []
	_terraces[r.route].append(r)


func _land(r: Root) -> bool:
	var path := _days.paths
	if absf(r.p.x)>=path.land.HALF_WIDTH or absf(r.p.z)>=path.land.HALF_LENGTH: return false
	var p := path.ground(Vector2(r.p.x,r.p.z))
	if not path.land.plantable(p): return false
	for old in roots:
		if p.distance_squared_to(old.p)<.061: return false
	var near := 8.
	for j in path.tracks.size():
		var lane := path.tracks[j]
		var d := lane.get_closest_offset(p)
		var gap := lane.sample_baked(d).distance_squared_to(p)
		if gap<.62: return false
		if gap<near:
			r.route = j
			r.at = d
			near = gap
	if roots.size()>=MAX_ROOTS:
		var oldest := -1
		for j in roots.size():
			if roots[j].age<16 or roots[j].tree: continue
			if oldest<0 or roots[j].age>roots[oldest].age: oldest = j
		if oldest<0: return false
		_recycle(oldest)
	r.p = p
	roots.append(r)
	_index(r)
	return true


func _recycle(j: int) -> void:
	var r := roots[j]
	if r.route>=0: _terraces[r.route].erase(r)
	_days.gardens.decay(r.p,r.fungus*.024)
	roots.remove_at(j)


func _collect(flow: Air.ControlWind.Current,dt: float) -> void:
	var air := flow.breath
	var n := air.nursery
	var p := flow.center
	var pool := _days.gardens.nearest(p,1.53)
	if pool:
		var take := minf(pool.debris,minf(1.-n.humus,.065*dt))
		n.humus += take
		pool.debris -= take
		if n.stock<.01 and pool.cover>.14:
			n.lineage = _days.grove.packet(pool.bed)
			n.stock = .23
			pool.cover -= .043
			n.petals = Scent.dose(_days.grove.plots[pool.bed].variety%4,1.)
	for b in _air.beds:
		if p.distance_squared_to(b.tip())>1.98 or b.full<.16: continue
		var h := _days.gardens.sites[b.pool]
		var take := minf(1.-n.stock,dt*(.12+.21*b.open))
		if take>.0:
			if n.stock<.03: n.lineage = _days.grove.packet(h.bed)
			n.petals = n.petals.lerp(Scent.dose(b.kind,1.),take/(take+n.stock))
			n.stock += take
			b.full -= take*.17
		var wet := minf(1.-n.damp,minf(h.water,dt*.14*(1.-h.frost)))
		h.water -= wet
		n.damp += wet
		var mulch := minf(1.-n.humus,minf(h.debris,dt*.115))
		h.debris -= mulch
		n.humus += mulch
		break
	for piece: Trade.Parts.Part in _air._control._groups[flow]:
		var m := piece.matter
		if not m: continue
		if n.stock<.16 and (m.kind==&"SEED" or not m.burr.is_empty()):
			n.stock = .16
			n.lineage = m.burr.duplicate()
			n.petals = air.scent if Scent.amount(air.scent)>.12 else Scent.dose(0,1.)
		if (n.stock>.0 or air.spores>.02 or air.pollen>=0) and m.kind in [&"WOOD",&"BARK",&"PETAL",&"STRAW"]:
			var fibre := minf(1.-n.humus,minf(.012*dt,maxf(.0,1.-m.fibre)))
			n.humus += fibre
			m.fibre += fibre
		var wet := minf(1.-n.damp,minf(.018*dt,maxf(.0,m.moisture-m.ice)))
		n.damp += wet
		m.moisture -= wet
	if n.stock<.01 and air.pollen<0 and air.spores<.05: return
	if n.stock<.01 and air.silt>.035 and (air.pollen>=0 or air.spores>.05):
		n.stock = .13
		n.petals = Scent.dose(maxi(0,air.pollen)%4,1.)
		air.silt -= .035
	var drink := minf(air.water,minf(.11*dt,1.-n.damp))
	var earth := minf(air.silt,minf(.063*dt,1.-n.humus))
	var spores := minf(air.spores,minf(.071*dt,1.-n.fungus))
	n.damp += drink
	n.humus += earth
	n.fungus += spores
	air.water -= drink
	air.silt -= earth
	air.spores -= spores
	if n.stock<.01: return
	n.shelter = move_toward(n.shelter,minf(1.,.17+n.humus*.48+air.warmth*.8),dt*.14)
	_grow(flow,dt)
	if n.growth>.58:
		air.scent += Scent.absorb(air.scent,n.petals*dt*.036)
		if n.growth>.81 and air.pollen<0 and n.origin>=0:
			air.pollen = n.lineage[1]


func _grow(flow: Flow,seconds: float) -> void:
	var n := flow.breath.nursery
	if n.stock<.01: return
	var climate := _air._field.climate
	var frost := climate.cold(climate.sample(flow.center).x)
	var light := .34+.66*climate.sun
	var rate := minf(1.,minf(n.damp*6.,n.humus*9.))*(1.-frost*(1.-n.shelter))
	var gain := minf(1.-n.growth,minf(n.damp*5.,n.humus*8.))
	gain = minf(gain,seconds*rate*(.042+.082*light+.035*n.fungus))
	n.growth += gain
	n.damp -= gain*.18
	n.humus -= gain*.11
	if n.damp<.014: n.growth = maxf(.0,n.growth-.003*seconds)


func _take(n: Nest,amount: float) -> Root:
	var r := Root.new()
	r.mix = n.petals
	r.lineage = n.lineage.duplicate()
	r.size = n.growth*.42
	r.wet = minf(1.,n.damp+.18*n.shelter)
	r.fungus = n.fungus
	n.stock = maxf(.0,n.stock-amount)
	n.damp = maxf(.0,n.damp-amount*.18)
	n.humus = maxf(.0,n.humus-amount*.11)
	return r


func _toss(p: Vector3,r: Root,delay: float,drift: Vector3) -> void:
	var f := Fall.new()
	f.p = p
	f.v = drift
	f.delay = delay
	f.root = r
	falling.append(f)


func _tip(flow: Flow,angle: float) -> Vector3:
	if flow.trail_samples()>0 or flow._stroke.size()>1: return flow.spine(angle)
	return flow.center+Vector3(cos(angle),.24*sin(angle*3.),sin(angle))*flow.radius*flow.breath.extent()


func _release(flow: Flow,drop: bool) -> void:
	var n := flow.breath.nursery
	if n.stock<.035: return
	var count := mini(MAX_FLIGHT-falling.size(),ceili(n.stock*(11.+14.*n.growth)))
	if count<=0: return
	var portion := n.stock/count
	var across := flow._orientation.x.rotated(Vector3.UP,flow.turn)
	var forward := across.cross(Vector3.UP).normalized()
	for j in count:
		var angle := TAU*j/count
		var offset := _tip(flow,angle)-flow.center
		var p := flow.center+offset
		var drift := Vector3.ZERO
		if not drop:
			# Unfold the vertical part of a silhouette onto the slope.
			var shadow := offset.slide(Vector3.UP)+forward*offset.y
			drift = shadow.limit_length(4.)*1.46
		var r := _take(n,portion)
		r.tree = j%5==0 and n.growth>.72 and n.origin>=0
		_toss(p,r,.0 if drop else .046*j,drift)


func _trace(line: Pen.Stroke) -> void:
	var flow := _air._control.active
	if not flow: return
	var n := flow.breath.nursery
	if n.growth<.34 or n.stock<.09: return
	var count := mini(MAX_FLIGHT-falling.size(),mini(floori(n.stock/.045),ceili(line.points.size()/5.)))
	for j in count:
		var k := roundi((j+.5)*(line.points.size()-1)/count)
		var r := _take(n,.029)
		r.tree = n.growth>.86 and j%6==0 and n.origin>=0
		_toss(line.points[k],r,j*.067,Vector3.ZERO)
	if count>0: line.fertile = true


func _fall(dt: float) -> void:
	for j in range(falling.size()-1,-1,-1):
		var f := falling[j]
		f.delay -= dt
		if f.delay>.0: continue
		f.age += dt
		var wind := _air._field.sample_at(f.p)
		f.v = f.v.lerp(wind.limit_length(4.)*.32+Vector3.DOWN*minf(6.,1.65+f.age),1.-exp(-dt*1.27))
		f.p += f.v*dt
		var ground := _days.paths.ground(Vector2(f.p.x,f.p.z))
		var land := _days.paths.land
		var river := land.water_distance(f.p)<.0
		if f.p.y>maxf(ground.y,land.waterline(f.p.z) if river else -INF) and f.age<60.: continue
		falling.remove_at(j)
		if river:
			splash.emit(f.p,f.root)
			var pool := _days.gardens.nearest(f.p,9.)
			if pool: pool.debris = minf(1.,pool.debris+.018)
			continue
		var site := _days.gardens.nearest(ground,1.19)
		if site:
			site.cover = minf(1.,site.cover+.043)
			site.spores = minf(1.,site.spores+f.root.fungus*.035)
			continue
		f.root.p = ground
		_land(f.root)


func forage(index: int,from: Vector3) -> Vector3:
	if _beaks.has(index) or index%2==1: return Vector3.INF
	var best := 27.
	var dest := Vector3.INF
	for r in roots:
		if r.reserve<.32 or r.origin<0 or _hour-r.picked<1.: continue
		var tip := r.p+Vector3.UP*.12
		var gap := from.distance_to(tip)
		if gap<1. or gap>=best: continue
		var ray := PhysicsRayQueryParameters3D.create(from+Vector3.UP*.12,tip,Air.ControlWind.CarryPath.WORLD_MASK)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
		best = gap
		dest = tip
	return dest


func perch(index: int,p: Vector3,feeding_stop: bool) -> void:
	if not feeding_stop:
		if _beaks.has(index) and falling.size()<MAX_FLIGHT:
			_toss(p,_beaks[index],.0,_air._field.sample_at(p)*.69)
			_beaks.erase(index)
		return
	for r in roots:
		if r.p.distance_squared_to(p)>.058 or r.reserve<.24: continue
		r.reserve -= .24
		r.picked = _hour
		var seed := Root.new()
		seed.lineage = r.lineage.duplicate()
		seed.mix = r.mix
		seed.wet = r.wet*.6
		seed.size = .11
		seed.tree = true
		_beaks[index] = seed
		return


func _pass(a: Days.Local,previous: float,hour: float) -> void:
	if a.seed>=0 or a.crossing or a.pause>.0 or not _terraces.has(a.route): return
	if hour-_last_gift.get(a.id,-24.)<5.: return
	for r: Root in _terraces[a.route]:
		if r.at<minf(previous,a.at)-.55 or r.at>maxf(previous,a.at)+.55: continue
		if r.reserve<.28 or hour-r.picked<3. or r.origin<0: continue
		r.picked = hour
		r.reserve -= .28
		a.seed = r.origin
		a.packet = r.lineage.duplicate()
		a.glance = r.p+Vector3.UP*.25
		a.pause = 1.64
		a.tending_until = hour+.028
		_last_gift[a.id] = hour
		return


func _visit(a: Days.Local,room: Days.Hearths.Room,hour: float) -> void:
	if _days._bedtime(a) or a.seed>=0 or hour-_last_gift.get(a.id,-24.)<4.: return
	for flow in _air._field.currents:
		if flow.releasing or room.curtain.global_position.distance_squared_to(flow.center)>4.: continue
		var n := flow.breath.nursery
		if n.stock<.21 or n.growth<.74 or n.origin<0 or hour-n.last_shed<3.: continue
		a.seed = n.origin
		a.packet = n.lineage.duplicate()
		n.last_shed = hour
		n.stock -= .12
		_last_gift[a.id] = hour
		a.glance = flow.center
		room.soil = minf(3.,room.soil+.055)
		return


func _unpack(item: Trade.Belonging,stop: Air.Post.Stop,_clock: float) -> void:
	var m := item.piece.matter
	if m.burr.is_empty() or stop.moisture<.19: return
	var pool := _days.gardens.sites[stop.table.route*2+stop.visits%2]
	if _days.grove.exchange(pool.bed,m.burr[0],_air._field.climate.season,m.burr):
		m.burr = PackedInt32Array()
		stop.growth = minf(1.,stop.growth+.054)
		stop.moisture -= .033


func _contact(flow: Air.ControlWind.Current) -> void:
	var n := flow.breath.nursery
	for piece: Trade.Parts.Part in _air._control._groups[flow]:
		if not piece.matter: continue
		var m := piece.matter
		if not m.burr.is_empty() and n.origin<0:
			n.lineage = m.burr.duplicate()
		elif m.burr.is_empty() and n.origin>=0 and n.growth>.75 and n.stock>.19 and _hour-n.last_shed>.65:
			m.burr = n.lineage.duplicate()
			m.add(&"CLING",piece.pose.origin,_hour)
			n.stock -= .075
			n.last_shed = _hour
	for r in roots:
		if flow.center.distance_squared_to(r.p+Vector3.UP*.41)>1.72: continue
		var wet := minf(flow.breath.water,minf(.026,1.-r.wet))
		flow.breath.water -= wet
		r.wet += wet
		if r.reserve>.17 and n.stock<.4 and _hour-r.picked>1.:
			r.reserve -= .15
			r.picked = _hour
			if n.stock<.04: n.lineage = r.lineage.duplicate()
			n.petals = n.petals.lerp(r.mix,.15/(n.stock+.15))
			n.stock += .15
		if r.size>.5:
			flow.breath.scent += Scent.absorb(flow.breath.scent,r.mix*.037)


func _season(r: Root,hour: float) -> void:
	var climate := _air._field.climate
	var cell := climate.sample(r.p)
	var freeze := climate.cold(cell.x)
	r.age += 1
	r.wet = clampf(r.wet*.76+cell.w*.22+climate.rainfall(r.p)*.34-.038*climate.sun,.0,1.)
	var pool := _days.gardens.nearest(r.p,3.7)
	if pool:
		var share := minf(pool.water,.014*(1.-pool.frost)*(1.-r.wet))
		pool.water -= share
		r.wet = minf(1.,r.wet+share*4.)
		pool.cover = minf(1.,pool.cover+r.size*.002)
	r.fungus = clampf(r.fungus*.94+r.wet*.036-.011,.0,1.)
	r.size = clampf(r.size+(.05+.19*r.wet+.044*r.fungus)*(1.-freeze)-.053,.035,1.)
	if r.size>.63:
		r.reserve = minf(1.,r.reserve+.13*r.wet)
		if r.tree and r.age>=8 and r.wet>.17:
			if _soil.call(r.p+Vector3.UP*.35,0,3):
				r.size = .22
				r.tree = false
		if r.age%8==0 and pool and r.origin>=0 and r.reserve>.29:
			if _days.grove.exchange(pool.bed,r.origin,climate.season,r.lineage): r.reserve -= .29
		if r.age%4==0 and hour-r.picked>2. and r.reserve>.19:
			for item in _air._trade.goods:
				var p := item.piece
				if p.dormant or p.pose.origin.distance_squared_to(r.p)>1.24: continue
				if not p.matter.burr.is_empty() or r.origin<0: continue
				p.matter.burr = r.lineage.duplicate()
				p.matter.add(&"CLING",p.pose.origin,hour)
				p.matter.scent += Scent.absorb(p.matter.scent,r.mix*.29)
				r.picked = hour
				r.reserve -= .18
				break


func _clock(hour: float) -> void:
	# Settle an interrupted flight before applying hours of soil growth.
	if hour-_hour>.1 and not falling.is_empty():
		for j in 90:
			_fall(.72)
			if falling.is_empty(): break
	_hour = hour


func pass_time(hour: float) -> void:
	_clock(hour)
	for j in range(roots.size()-1,-1,-1):
		var r := roots[j]
		_season(r,hour)
		if r.wild and r.age>=24 and r.wet>.18:
			r.age = 0
		elif r.age>=(128 if r.tree else 56) or (r.age>18 and r.size<.09):
			_recycle(j)
	for flow in _air._field.currents:
		if flow.releasing: continue
		var n := flow.breath.nursery
		if n.stock<.01: continue
		_grow(flow,3.)
		if not flow.anchored: continue
		n.damp = clampf(n.damp+.19*_air._field.climate.rainfall(flow.center)-.021*(1.-n.shelter),.0,1.)
		if n.growth<.71 or n.stock<.16 or hour-n.last_shed<5.: continue
		var p := _tip(flow,fposmod(hour*2.4,TAU))
		var target := p+Vector3.RIGHT.rotated(Vector3.UP,hour*.46)*1.23
		var floor_p := _days.paths.ground(Vector2(target.x,target.z))
		if p.y-floor_p.y>8.: continue
		var r := _take(n,.067)
		r.p = target
		if _land(r): n.last_shed = hour


func _draw_garden(flow: Flow) -> void:
	var n := flow.breath.nursery
	if n.stock<.01: return
	var count := 2+floori(9.*n.stock)
	var size_m := clampf(sqrt(flow.breath.extent()),.34,1.52)
	var tint := Scent.tint(n.petals)
	for j in count:
		var t := TAU*j/count
		var p := _tip(flow,fposmod(t+_time*.31,TAU) if flow.trail_samples()==0 else t)
		p.y += .046*cos(_time*1.52+j)
		var frame := Basis(Vector3.UP,t)*Basis(Vector3.BACK,.14*sin(t+_time*2.))
		art.put(Layer.LOAM,p,frame,size_m*(.28+.41*n.humus))
		p.y += .029*size_m
		art.put(Layer.SHOOT,p,frame,size_m*(.16+.84*n.growth))
		if n.growth<.24: art.put(Layer.SEED,p+Vector3.UP*.07,frame,size_m)
		if j%3==1 and n.fungus>.054:
			art.put(Layer.CAP,p,frame,size_m*minf(.83,n.fungus*4.))
		else:
			art.put(Layer.FLOWERS,p,frame,size_m*smoothstep(.23,.92,n.growth),tint)
		if n.damp>.04:
			var spin := _time*.68+j
			var dab := Vector3(.12*cos(spin),.14+.082*sin(spin*2.),.12*sin(spin))
			art.put(Layer.DEW,p+dab*size_m,frame,size_m*minf(1.,n.damp*5.))


func advance(dt: float,hour: float) -> void:
	_clock(hour)
	_time += dt
	_sample -= dt
	_draw += dt
	if _draw<.032: return
	var elapsed := minf(.12,_draw)
	_draw = .0
	_fall(elapsed)
	var eye := _air._field.player.position
	var camera := get_viewport().get_camera_3d()
	if camera: eye = camera.global_position
	art.begin()
	for flow: Air.ControlWind.Current in _air._control._groups:
		if flow.releasing: continue
		if _sample<=.0:
			_collect(flow,SAMPLE)
			_contact(flow)
		if eye.distance_squared_to(flow.center)<1024.: _draw_garden(flow)
	if _sample<=.0: _sample = SAMPLE
	for index in _beaks:
		var bird := birds._finches[index].bird
		art.put(Layer.SEED,bird.to_global(Vector3(0,.16,-.18)),bird.global_basis,.72)
	for f in falling:
		if f.delay>.0 or f.p.distance_squared_to(eye)>1521.: continue
		art.put(Layer.SEED,f.p,Basis(Vector3.FORWARD,sin(f.age*6.)*.66),1.39)
	for r in roots:
		var d := r.p.distance_squared_to(eye)
		if d>3025.: continue
		var t := r.p.x*4.2+r.p.z
		var bend := .0
		if d<361.:
			bend = .055*sin(t+_time*2.7)+clampf(_air._field.sample_at(r.p+Vector3.UP*.42).x*.13,-.58,.58)
		var frame := Basis(Vector3.BACK,-bend)*Basis(Vector3.UP,t)
		var scale_m := .45+r.size*(1.+.27*sin(t))
		art.put(Layer.SHOOT,r.p,frame,scale_m)
		if r.tree and r.size>.43:
			art.put(Layer.TREE,r.p,frame,r.size*minf(1.52,.41+r.age*.078))
		elif r.size>.33:
			art.put(Layer.FLOWERS,r.p,frame,scale_m*smoothstep(.33,.72,r.size),Scent.tint(r.mix))
		if r.fungus>.17:
			art.put(Layer.CAP,r.p+frame.x*.16,frame,minf(1.24,r.fungus*2.6))
		if r.reserve>.26 and d<400.:
			art.put(Layer.SEED,r.p+frame.y*(.36*scale_m),frame,.89)
	art.finish()


func _row(r: Root) -> Array:
	return [r.p,r.lineage,r.mix,r.size,r.wet,r.fungus,r.age,r.reserve,r.tree,r.picked,r.route,r.at,r.wild]


func _root(row: Array) -> Root:
	var r := Root.new()
	r.p = row[0]
	r.lineage = row[1]
	r.mix = row[2]
	r.size = row[3]
	r.wet = row[4]
	r.fungus = row[5]
	r.age = row[6]
	r.reserve = row[7]
	r.tree = row[8]
	r.picked = row[9]
	r.route = row[10]
	r.at = row[11]
	r.wild = row[12]
	return r


func snapshot() -> Dictionary:
	var plots := []
	var seeds := []
	for r in roots: plots.append(_row(r))
	for f in falling: seeds.append([f.p,f.v,f.delay,f.age,_row(f.root)])
	var beaks := {}
	for index in _beaks: beaks[index] = _row(_beaks[index])
	return {"hour":_hour,"plots":plots,"seeds":seeds,"beaks":beaks,"picked":_last_gift}


func restore(data: Dictionary) -> void:
	if data.is_empty():
		reset()
		return
	roots.clear()
	falling.clear()
	_terraces.clear()
	_beaks.clear()
	for index: int in data.beaks: _beaks[index] = _root(data.beaks[index])
	_hour = data.hour
	_last_gift.assign(data.picked)
	for row: Array in data.plots:
		var r := _root(row)
		roots.append(r)
		_index(r)
	for row: Array in data.seeds:
		_toss(row[0],_root(row[4]),row[2],row[1])
		falling[-1].age = row[3]
