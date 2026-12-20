extends Node3D

signal garland_painted

const Spring := preload("flying_garden.gd")
const Pools := preload("shallows.gd")
const Pen := preload("wind_stitches.gd")
const Days := preload("days_out.gd")
const Seeds := preload("seed_islands.gd")
const Art := preload("herb_art.gd")
const Herb := preload("verge_art.gd")
const Sounds := preload("close_sounds.gd")
const Memory := preload("social_memory.gd")
const Scent := preload("res://systems/wind/fragrance.gd")
const LIMIT := 88
const SECONDS := 52.
const RUSTLES := [Sounds.Kind.FLUTTER,Sounds.Kind.BEAD,Sounds.Kind.REEDS,Sounds.Kind.POWDER]

class Fleck:
	var p: Vector3
	var v := Vector3.ZERO
	var shade: Color
	var age := .0
	var phase := .0
	var stroke: Pen.Stroke
	var cursor := .0
	var seed: Spring.Root
	var scent := Vector4.ZERO
	var touched := false
	var airborne := false
	var source := -1
	var paper := false
	var season := 0

var pieces: Array[Fleck] = []
var wheel_inks := PackedColorArray()
var _garden: Spring
var _pools: Pools
var _sound: Sounds
var _seasonal: Array[MultiMesh] = []
var _timer := .0
var _listen := .0
var _next := .0
var _scatter := .0
var _hour := .0
var _eye := Vector3.ZERO
var _last: Dictionary[int,float] = {}


func setup(garden: Spring,pools: Pools,sound: Sounds) -> void:
	_garden = garden
	_pools = pools
	_sound = sound
	var shape := Herb.Shape.new()
	for j in 5:
		var d := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/5.)
		var w := d.cross(Vector3.UP)*.026
		var tip := d*.082+Vector3.UP*(.015+.011*cos(j))
		var fold := tip*.54+Vector3.UP*.012
		for sign_x: float in [-1.,1.]:
			var edge := tip*.62+w*sign_x
			shape.triangle(Vector3.ZERO,edge,fold,Color("ffedc6"))
			shape.triangle(fold,edge,tip,Color.WHITE)
	shape.oval(Vector3.UP*.014,Vector3(.024,.018,.024),Color("ffbf53"),.0,5)
	_seasonal.append(Art.batch(self,shape.finish(Herb.foliage()),LIMIT))
	var drop := Herb.Shape.new()
	drop.oval(Vector3.ZERO,Vector3(.048,.074,.048),Color.WHITE,.0,6)
	_seasonal.append(Art.batch(self,drop.finish(Herb.foliage()),LIMIT))
	_seasonal.append(Art.batch(self,Seeds.samara(),LIMIT))
	var ice := Herb.Shape.new()
	for j in 6:
		var ray := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/6.)
		var side := ray.cross(Vector3.UP)*.021
		ice.quad(Vector3.ZERO,ray*.05+side,ray*.096,ray*.05-side,Color.WHITE)
	_seasonal.append(Art.batch(self,ice.finish(Herb.foliage()),LIMIT))
	garden._air._pen.completed.connect(_paint)
	garden.splash.connect(_splash)
	garden.birds.landed.connect(_flutter)
	pools.drift_target = _shoal
	garden._days.float_near.connect(_float_near)


func reset() -> void:
	pieces.clear()
	_scatter = .0
	_last.clear()
	for batch in _seasonal: batch.visible_instance_count = 0
	_timer = .0
	_listen = .0
	_next = .0
	_hour = _garden._air._last


func _new(p: Vector3,tone: Color) -> Fleck:
	var f := Fleck.new()
	f.p = p
	f.p.y = _pools.river.height_at(p)+.021
	f.shade = tone
	f.phase = fposmod(p.x*1.4+p.z*3.41+pieces.size()*2.4,TAU)
	pieces.append(f)
	return f


func _paint(line: Pen.Stroke) -> void:
	var first := true
	var painted := 0
	var garland := not wheel_inks.is_empty() and line.looped()
	var stride := maxi(1,ceili(line.points.size()/26.))
	for j in range(0,line.points.size(),stride):
		if pieces.size()>=LIMIT-16: break
		var p := line.points[j]
		if not _water(p) or p.y-_pools.valley.waterline(p.z)>1.46: continue
		var tone := wheel_inks[painted%wheel_inks.size()] if garland else line.tone(j)
		var f := _new(p,tone.lerp(Herb.IVORY,.16 if garland else .32))
		painted += 1
		f.stroke = line
		f.cursor = j
		f.scent = line.perfume*.24
		if first: _lap(f.p,.29)
		first = false
	if garland and painted>=wheel_inks.size(): garland_painted.emit()


func _water(p: Vector3) -> bool:
	return absf(p.x)<400. and absf(p.z)<400. and _pools.valley.water_distance(p)<-.025


func _splash(p: Vector3,r: Spring.Root) -> void:
	if pieces.size()>=LIMIT:
		var remove := -1
		for j in pieces.size():
			if not pieces[j].seed:
				remove = j
				break
		if remove<0: return
		pieces.remove_at(remove)
	var tone := Scent.tint(r.mix) if r.mix.length_squared()>.001 else Herb.IVORY
	var f := _new(p,tone)
	f.seed = r
	f.scent = r.mix*.28
	_lap(p,.43)


func _lap(p: Vector3,radius: float) -> void:
	if _listen>.0: return
	var ear := get_viewport().get_camera_3d()
	if not ear or p.distance_squared_to(ear.global_position)>196.: return
	_listen = .16
	_pools._ring(p,radius)
	_sound.hit(p,Sounds.Kind.LAP,.21)


func _flutter(_index: int,p: Vector3,feeding: bool) -> void:
	if p.distance_squared_to(_pools.river.field.player.position)<64.:
		_sound.hit(p,Sounds.Kind.FLUTTER,.17 if feeding else .095)


func _shoal(p: Vector3,home: Vector3,best: float) -> Vector3:
	var target := Vector3.INF
	for f in pieces:
		if f.airborne: continue
		if absf(f.p.z-p.z)>4.5 or absf(f.p.z-home.z)>6.: continue
		var score := f.p.distance_squared_to(p)*(1.-minf(.44,f.scent.length()))
		if score<best:
			best = score
			target = f.p
	return target


func _float_near(a: Days.Local,p: Vector3,hour: float) -> void:
	if a.social.quiet_until>hour or hour-_last.get(a.id,-24.)<.32: return
	for f in pieces:
		if f.airborne or f.p.distance_squared_to(p)>.62: continue
		_last[a.id] = hour
		a.glance = f.p
		if f.stroke and f.stroke.born>a.learned:
			_garden._days._learn(a,f.stroke.print_data,f.stroke.born)
		if f.scent.length_squared()>.003:
			_garden._air.homes.inhale(a,f.scent,f.p,hour)
		if f.seed and a.seed<0 and f.seed.origin>=0:
			a.seed = f.seed.origin
			a.packet = f.seed.lineage.duplicate()
			f.seed = null
		for other in _garden._days.people:
			if other==a or other.indoors or other.route!=a.route or other.social.quiet_until>hour: continue
			if other.body.position.distance_squared_to(a.body.position)>7.84: continue
			if hour-_last.get(other.id,-24.)<1.: continue
			other.glance = p
			other.pause = maxf(other.pause,1.16)
			_last[other.id] = hour
			a.social.remember(other.id,Memory.Moment.RIPPLES,a.route,hour,.058)
			other.social.remember(a.id,Memory.Moment.RIPPLES,a.route,hour,.058)
			break
		_lap(p,.68)
		break


func _guide(f: Fleck,dt: float) -> Vector3:
	var line := f.stroke
	var j := mini(floori(f.cursor),line.points.size()-2)
	var length_m := maxf(.095,line.points[j].distance_to(line.points[j+1]))
	f.cursor += dt*.66/length_m
	if f.cursor>=line.points.size()-1:
		if not line.looped():
			f.stroke = null
			return Vector3.ZERO
		f.cursor = .0
	j = floori(f.cursor)
	var goal := line.points[j].lerp(line.points[j+1],f.cursor-j)
	if not _water(goal) or goal.distance_squared_to(f.p)>4.:
		f.stroke = null
		return Vector3.ZERO
	return (goal-f.p).slide(Vector3.UP)*3.4


func _move(f: Fleck,dt: float) -> bool:
	var river := _pools.river
	var gust := river.field.disturbance(f.p)
	var drift := river.current_at(f.p)+river.field.breeze*.18
	if f.stroke:
		if gust.length_squared()>2.56 or not _garden._air._pen.lines.has(f.stroke):
			f.stroke = null
		else:
			drift = drift*.16+_guide(f,dt)
	var delta := (f.p-river.boat.position).slide(Vector3.UP)
	if delta.length_squared()<.94:
		drift += delta.normalized()*(1.-delta.length())*1.48+river.boat.linear_velocity*.36
		if not f.touched:
			f.touched = true
			_lap(f.p,.39)
	f.v = f.v.lerp((drift+gust*.58).slide(Vector3.UP).limit_length(3.),1.-exp(-dt*3.7))
	f.age += dt
	var next := f.p+f.v*dt
	if not _water(next):
		if f.seed:
			var step := f.v.normalized()
			f.seed.wet = minf(1.,f.seed.wet+.31)
			for j in 4:
				f.seed.p = next+step*(.28+.23*j)
				if _garden._land(f.seed): break
		return false
	f.p = next
	f.p.y = river.height_at(f.p)+.022
	if f.age<SECONDS: return true
	if f.seed and _pools.valley.water_distance(f.p)>-1.58:
		_pools.root_pad(f.p,f.seed.size>.27,f.phase)
	return false


# A brush along the bank can carry a flower to another plant or onto the water.
func _scatter_bank() -> void:
	var field := _pools.river.field
	var verge := _garden._air._verge
	var air := field.climate
	var budget := mini(12,LIMIT-16-pieces.size())
	var heard := false
	for j in verge.patches.size():
		if budget<=0: break
		var h := verge.patches[j]
		if h.base.distance_squared_to(_eye)>196.: continue
		var local := air.growing_season(h.base,air.clock)
		var slot := air.slot(h.base)
		var ready := Vector4(local.x*h.bloom,local.y*h.wet,local.z*h.seed_head,local.w*air.snow[slot])
		var season := ready.max_axis_index()
		if ready[season]<.007: continue
		var start := h.petal if season==0 else h.tip
		var push := field.disturbance(start)
		if not verge._pen.lines.is_empty(): push = verge._pen.drift(start,push,false)
		var force := push.length()
		if force<.26: continue
		var available := h.bloom
		match season:
			1: available = h.wet
			2: available = h.seed_head
			3: available = air.snow[slot]
		var cost := .008 if season==3 else .029
		var count := mini(budget,mini(1+int(force*1.8),floori(available/cost)))
		if count<=0: continue
		match season:
			0: h.bloom -= cost*count
			1: h.wet -= cost*count
			2: h.seed_head -= cost*count
			3: air.snow[slot] -= cost*count
		if not heard:
			_sound.hit(start,RUSTLES[season],.13)
			heard = true
		budget -= count
		for k in count:
			var tint: Color = [Color("ffdedb"),Color("bfefff"),Color("ffac39"),Color("eafaff")][season]
			var f := _new(start,tint)
			f.airborne = true
			f.source = j
			f.season = season
			f.p = start+Vector3.RIGHT.rotated(Vector3.UP,f.phase)*.11
			f.v = push.limit_length(5.)+Vector3.UP*(.81+.46*cos(f.phase))
			if season==0: f.scent.x = .18


func shelter_petals(hub: Vector3,dyes: Array[Color],quarter: int) -> void:
	_sound.hit(hub,RUSTLES[quarter],.18)
	wheel_petals(hub,dyes,quarter)


# A flower grown by the player shares the same airborne pollen budget as the verge.
func wheel_petals(hub: Vector3,dyes: Array[Color],quarter := 0) -> void:
	for i in mini(9,maxi(0,LIMIT-pieces.size())):
		var f := _new(hub,dyes[i%dyes.size()])
		f.paper = true
		f.season = quarter
		f.p = hub
		f.v = Vector3.RIGHT.rotated(Vector3.UP,f.phase)*1.6+Vector3.UP*1.8
		f.airborne = true


func lift_pollen(head: Vector3,push: Vector3) -> void:
	for i in mini(7,maxi(0,LIMIT-pieces.size())):
		var f := _new(head,Herb.HONEY.lerp(Herb.IVORY,.47))
		f.p = head+Vector3.RIGHT.rotated(Vector3.UP,f.phase)*.074
		f.v = push.limit_length(4.)+Vector3.UP*(.78+.42*sin(f.phase))
		f.airborne = true
		f.scent.x = .18
	_sound.hit(head,Sounds.Kind.LEAF,.21)


func _airborne(f: Fleck,dt: float) -> bool:
	var river := _pools.river
	var verge := _garden._air._verge
	var breeze := river.field.sample_at(f.p)
	if not verge._pen.lines.is_empty(): breeze = verge._pen.drift(f.p,breeze,false)
	var wave := f.phase+f.age*4.
	var sink: float = [.39,1.76,.58,.32][f.season]
	var flutter := Vector3(.27*cos(wave),.19*sin(wave),.21*sin(wave*.71))
	f.v = f.v.lerp(breeze+flutter-Vector3.UP*sink,1.-exp(-dt*2.6))
	f.p += f.v*dt
	f.age += dt
	# Paper cutouts fade in flight, without fertilising beds or skimming the river.
	if f.paper: return f.age<2.4 and f.p.distance_squared_to(_eye)<2304.
	if f.age>14.: return false
	if _water(f.p):
		if f.p.y>river.height_at(f.p)+.025: return true
		_lap(f.p,.19)
		f.airborne = false
		return f.season==0 or f.season==2
	var closest := -1
	var radius := .79
	for j in verge.patches.size():
		var h := verge.patches[j]
		var distance := h.petal.distance_squared_to(f.p)
		if distance<radius:
			closest = j
			radius = distance
	if closest>=0:
		var bed := verge.patches[closest]
		if closest!=f.source and radius<.19:
			match f.season:
				0: bed.pollen = minf(1.,bed.pollen+.09)
				1,3: bed.wet = minf(1.,bed.wet+.026)
				2: bed.buried = minf(1.,bed.buried+.029)
			return false
		if f.p.y<bed.base.y:
			if f.season==2: bed.buried = minf(1.,bed.buried+.029)
			return false
	elif f.p.y<_garden._days.paths.ground(Vector2(f.p.x,f.p.z)).y:
		return false
	return true


func _shed() -> void:
	if pieces.size()>=LIMIT-16: return
	var verge := _garden._air._verge
	for h in verge.patches:
		if h.bloom<.32 or h.petal.distance_squared_to(_pools.river.field.player.position)>484.: continue
		var wind := _pools.river.field.sample_at(h.petal)
		var p := h.petal+wind.slide(Vector3.UP).limit_length(3.)*.92
		if not _water(p): continue
		var f := _new(p,Herb.IVORY)
		f.v = wind.slide(Vector3.UP)*.46
		f.scent.x = h.bloom*.34
		h.bloom -= .023
		_lap(f.p,.27)
		break


func advance(dt: float,hour: float) -> void:
	if hour-_hour>.1:
		for f in pieces:
			if f.seed and _pools.valley.water_distance(f.p)>-1.58:
				_pools.root_pad(f.p,f.seed.size>.27,f.phase)
		pieces.clear()
	_hour = hour
	_timer += dt
	if _timer<.047: return
	var span := minf(.14,_timer)
	_timer = .0
	_listen -= span
	_next -= span
	if _next<=.0:
		_next = 1.18
		_shed()
	var camera := get_viewport().get_camera_3d()
	_eye = camera.global_position if camera else _pools.river.field.player.position
	_scatter -= span
	if _scatter<=0. and _eye.length_squared()<1600.:
		_scatter = .064
		_scatter_bank()
	var used := Vector4i.ZERO
	for j in range(pieces.size()-1,-1,-1):
		var f := pieces[j]
		if not (_airborne(f,span) if f.airborne else _move(f,span)):
			pieces.remove_at(j)
			continue
		if f.p.distance_squared_to(_eye)>2304.: continue
		var frame := Basis(Vector3.UP,f.phase+f.age*.42)*Basis(Vector3.RIGHT,.12*sin(f.phase+f.age*3.))
		var size_m := (.86+.25*sin(f.phase))*(1.-smoothstep(46.,SECONDS,f.age))
		if f.paper: size_m *= 1.-smoothstep(1.5,2.4,f.age)
		if f.airborne:
			frame = Basis(Vector3.UP,f.phase+f.age*2.4)*Basis(Vector3.RIGHT,f.phase+f.age*3.6)
			size_m *= [.84,.31,.64,.43][f.season]
		var batch := _seasonal[f.season]
		batch.set_instance_transform(used[f.season],Transform3D(frame.scaled_local(Vector3.ONE*size_m),f.p))
		batch.set_instance_color(used[f.season],f.shade)
		used[f.season] += 1
	for k in _seasonal.size(): _seasonal[k].visible_instance_count = used[k]


func snapshot() -> Dictionary:
	var rows := []
	for f in pieces:
		if f.paper: continue
		var id := _garden._air._pen.lines.find(f.stroke) if f.stroke else -1
		rows.append([f.p,f.v,f.age,f.shade,f.phase,f.scent,id,f.cursor,_garden._row(f.seed) if f.seed else [],f.touched,f.airborne,f.source,f.season])
	return {"rows":rows,"last":_last,"hour":_hour}


func restore(data: Dictionary) -> void:
	reset()
	if data.is_empty(): return
	_hour = data.hour
	_last.assign(data.last)
	var lines := _garden._air._pen.lines
	for row: Array in data.rows:
		var f := _new(row[0],row[3])
		f.v = row[1]
		f.age = row[2]
		f.phase = row[4]
		f.scent = row[5]
		if row[6]>=0 and row[6]<lines.size(): f.stroke = lines[row[6]]
		f.cursor = row[7]
		if not row[8].is_empty(): f.seed = _garden._root(row[8])
		f.touched = row[9]
		if row.size()>12:
			f.airborne = row[10]
			f.source = row[11]
			f.season = row[12]
			if f.airborne: f.p = row[0]
