extends Node3D

const Art := preload("rain_garden_art.gd")
const Looms := preload("wayside_looms.gd")
const Grove := preload("year_grove.gd")
const Tables := preload("common_tables.gd")
const Trade := preload("river_trade.gd")
const Paths := preload("footpaths.gd")
const Stitches := preload("wind_stitches.gd")
const Year := preload("res://systems/wind/almanac.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const Flow := preload("res://systems/wind/holding_current.gd")
const STEP := .21
const WATER := Color("58a9aa")
const EARTH := Color("af6636")
const GOLD := Color("f3b751")
const FROST := Color("c2e4e9")

class Hollow:
	var root: Node3D
	var route: int
	var bed: int
	var at: float
	var water: float
	var salt: float
	var silt: float
	var spores: float
	var debris: float
	var fungus: float
	var cover: float
	var frost: float
	var downstream := -1
	var loss := .0
	var splash := .0
	var attended := -24.
	var scattered := -24.
	var helper := -1
	var partner := -1
	var turns := 0
	var pool: MeshInstance3D
	var ring: MeshInstance3D
	var caps: MeshInstance3D
	var fern: MeshInstance3D
	var flowers: MeshInstance3D
	var crust: MeshInstance3D
	var trail := PackedVector3Array()

var sites: Array[Hollow] = []
var _grove: Grove
var _tables: Tables
var _trade: Trade
var _field: Wind
var _paths: Paths
var _looms: Looms
var _note: Callable
var _sow: Callable
var _pool: Array[Mesh] = []
var _timer := .0
var _dust := MultiMesh.new()
var _wings := MultiMesh.new()
var _puffs := 0
var _flutter := 0


func setup(paths: Paths,tables: Tables,looms: Looms,note: Callable,sow: Callable) -> void:
	_paths = paths
	_looms = looms
	_tables = tables
	_grove = tables._grove
	_trade = tables._trade
	_field = _trade._wind
	_note = note
	_sow = sow
	for dye: Color in [WATER,EARTH,Color("719445"),FROST]: _pool.append(Art.pool(dye))
	var fern := Art.fern()
	var ring := Art.ring_mesh()
	var caps := Grove.Art.mushrooms()
	var salt := Art.Shape.new()
	for k in 17:
		var a := k*2.4
		salt.clump(Vector3(.78*cos(a),.0,.56*sin(a)),Vector3(.068,.031+.043*sin(k)*sin(k),.072),Art.Cream,k)
	var crust := salt.finish()
	var blooms: Array[Mesh] = []
	for colour: Color in Art.Art.TONES: blooms.append(Art.Art.flowers(colour))
	var shelves: Array[Tables.Supper] = []
	for i in _grove.plots.size():
		if i%Grove.CLUMPS not in [0,2]: continue
		var h := Hollow.new()
		var shelf := Tables.Supper.new()
		h.root = shelf.root
		h.route = floori(float(i)/Grove.CLUMPS)
		h.bed = i
		sites.append(h)
		add_child(h.root)
		_site(h)
		var depth := .34
		for j in 24:
			var corner := h.root.to_global(Vector3(1.29*cos(j*TAU/24.),0,.87*sin(j*TAU/24.)))
			depth = maxf(depth,corner.y-_paths.ground(Vector2(corner.x,corner.z)).y+.24)
		Art.hollow(h.root,i,depth)
		h.pool = Art.prop(h.root,_pool[0],Vector3.UP*.31)
		h.ring = Art.prop(h.root,ring,Vector3.UP*.35)
		h.caps = Art.prop(h.root,caps,Vector3(-.45,.55,-.57))
		h.fern = Art.prop(h.root,fern,Vector3(-.85,.35,.19))
		h.flowers = Art.prop(h.root,blooms[(h.route+i)%6],Vector3(.55,.37,.54))
		h.crust = Art.prop(h.root,crust,Vector3.UP*.36)
		shelf.route = h.route
		shelf.local = (h.route+int(i%4==0))%4
		shelf.hook = Vector3(.99,.534,-.26)
		shelves.append(shelf)
	tables.stock(shelves,2747)
	_connect_slopes()
	var bead := Art.Shape.new()
	bead.oval(Vector3.ZERO,Vector3.ONE,Color.WHITE,0,5)
	_batch(_dust,bead.finish(),384)
	_batch(_wings,Art.moth(),96)


func _batch(batch: MultiMesh,mesh: Mesh,capacity: int) -> void:
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = capacity
	batch.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


# Sample both verges, favour shallow ground with room for a low spillway.
func _site(h: Hollow) -> void:
	var lane := _paths.tracks[h.route]
	var bed := _grove.plots[h.bed]
	var best := INF
	for k in 23:
		var d := bed.at+(.82 if k%2 else -.82)*ceili(k*.5)
		if d<3. or d>lane.get_baked_length()-4.: continue
		var mid := lane.sample_baked(d)
		for side: int in [-1,1]:
			var x := (lane.sample_baked(d+.62)-mid).slide(Vector3.UP).normalized()*side
			var z := x.cross(Vector3.UP)
			var q := mid-z*(2.29+.22*cos(k))
			var p := _paths.ground(Vector2(q.x,q.z))
			var high := p.y
			var low := p.y
			var penalty := .0
			for j in 9:
				var edge := p+x*1.18*cos(j*.698)+z*.81*sin(j*.698)
				var v := Vector2(edge.x,edge.z)
				var y := _paths.ground(v).y
				high = maxf(y,high)
				low = minf(y,low)
				if _paths.land.water_distance(edge)<.21 or _paths.mask.get_pixelv(Vector2i((v+Paths.EXTENT*.5)*Paths.SCALE)).r>.12: penalty += 5.
			for b in _grove.plots:
				if b.position.distance_squared_to(p)<3.8: penalty += 6.
			for t in _tables.places:
				if t.root.position.distance_squared_to(p)<20.: penalty += 9.
			for y in _tables._hills.yards:
				if y.root.position.distance_squared_to(p)<63.: penalty += 9.
			for porch in _looms.stalls:
				if porch.center.distance_squared_to(p)<13.: penalty += 8.
			if _paths.land.cultivated(p,1.): penalty += 9.
			if absf(d-lane.get_baked_length()*(.54 if h.route==3 else .64))<2.8 and side<0: penalty += 5.
			var cost := penalty+(high-low)*1.4+absf(d-bed.at)*.107+absf(p.y-mid.y)*.38
			if cost>=best: continue
			best = cost
			h.at = d
			p.y = high-.036
			h.root.transform = Transform3D(Basis(x,Vector3.UP,z),p)


func _connect_slopes() -> void:
	for h in sites:
		var start := h.root.position
		var cost := INF
		for i in sites.size():
			var other := sites[i]
			var end := other.root.position
			var gap := end.distance_to(start)
			if end.y>=start.y-.18 or gap>96.: continue
			var score := gap/(.6+minf(.65,(start.y-end.y)/gap))
			if score>=cost: continue
			var clear := true
			for k in range(1,10):
				var p := start.lerp(end,k*.1)
				if _paths.ground(Vector2(p.x,p.z)).y>start.y+.27 or _paths.land.water_distance(p)<-.5:
					clear = false
					break
			if clear:
				cost = score
				h.downstream = i
		var heading := h.root.basis.z
		if h.downstream>=0: heading = start.direction_to(sites[h.downstream].root.position).slide(Vector3.UP).normalized()
		for k in 12:
			var tip := start+heading*(.84+.19*k)+heading.cross(Vector3.UP)*.17*sin(k*.67)
			h.trail.append(_paths.ground(Vector2(tip.x,tip.z))+Vector3.UP*.048)


func reset() -> void:
	_timer = .0
	_dust.visible_instance_count = 0
	_wings.visible_instance_count = 0
	for i in sites.size():
		var h := sites[i]
		h.water = .84-.12*(i%5)
		h.salt = .47 if h.root.position.z>210. else .02
		h.silt = .43+.11*(i%4)
		h.spores = .63 if i%3==0 else .04
		h.debris = .69-.14*(i%4)
		h.fungus = .73 if i%3==0 else .09
		h.cover = .32+.13*(i%5)
		h.frost = .0
		h.splash = .0
		h.ring.hide()
		h.loss = .0
		h.attended = -24.
		h.scattered = -24.
		h.helper = -1
		h.partner = -1
		h.turns = 0
		_paint(h)


func _paint(h: Hollow) -> void:
	h.pool.mesh = _pool[3 if h.frost>.46 else 1 if h.silt>.64 else 2 if h.cover>.67 else 0]
	h.pool.visible = h.water>.043
	h.pool.position.y = .22+.128*h.water
	h.pool.scale = Vector3.ONE*(.7+.28*h.water)
	h.caps.scale = Vector3.ONE*(.08+.79*h.fungus)
	h.caps.visible = h.fungus>.08
	h.fern.scale = Vector3.ONE*(.14+h.cover)
	h.flowers.scale = Vector3.ONE*(.13+.87*h.cover)
	h.flowers.visible = h.cover>.32 and h.frost<.32
	h.crust.visible = h.salt>.24 and h.water<.68


func _near(h: Hollow,key: String) -> void:
	if h.root.position.distance_squared_to(_field.player.position)<100.: _note.call(key)


func _touches(flow: Flow,p: Vector3) -> bool:
	var gap := flow.center.distance_squared_to(p)
	if gap<2.89*minf(1.,flow.breath.extent()): return true
	if gap>256. or flow.trail_samples()==0: return false
	for j in 8:
		if flow.spine(TAU*(j+.5)/8.).distance_squared_to(p)<1.21: return true
	return false


func pass_time(hour: float) -> void:
	# Both parked halves can carry a little of their surroundings into the next season.
	for flow in _field.currents:
		if not flow.anchored or flow.releasing or not flow.breath.alive: continue
		for basin in sites:
			if _touches(flow,basin.root.position+Vector3.UP*.36):
				_breathe(basin,flow)
		var air := flow.breath
		if air.twin<=air.identity: continue
		for peer in _field.currents:
			if not peer.anchored or peer.releasing or peer.breath.identity!=air.twin or peer.breath.twin!=air.identity: continue
			var other := peer.breath
			var rate := .24/(1.+flow.center.distance_to(peer.center)*.015)
			var scent := (air.scent-other.scent)*rate
			air.scent -= scent
			other.scent += scent
			var parcel := Vector3(air.water-other.water,air.silt-other.silt,air.spores-other.spores)*rate
			air.water -= parcel.x
			other.water += parcel.x
			air.silt -= parcel.y
			other.silt += parcel.y
			air.spores -= parcel.z
			other.spores += parcel.z
			break
	var s := Year.weights(hour)
	# A parcel left behind can keep exchanging material long after the camera moves on.
	for item in _trade.goods:
		var piece := item.piece
		if piece.dormant or piece.current or piece.state!=Trade.Parts.State.RESTING: continue
		if piece.pose.origin.distance_squared_to(_field.player.position)<576.: continue
		var held := nearest(piece.pose.origin,1.19)
		if held: _wash(held,item,hour)
	var delivery := PackedVector4Array()
	delivery.resize(sites.size())
	for h in sites:
		var b := _grove.plots[h.bed]
		var p := h.root.position
		var sky := _field.climate.sample(p)
		var rain := _field.climate.rainfall(p)
		var was := h.frost
		h.frost = _field.climate.cold(sky.x)
		var melt := maxf(.0,was-h.frost)*.23
		var shade := .38*b.growth+.31*h.cover
		var evaporation := (.045+.14*maxf(.0,sky.x))*(1.-shade)*(1.-h.frost)
		var wet := h.water+rain*.47+sky.w*.12+melt+(.067 if b.wet else .0)-evaporation
		var overflow := maxf(.0,wet-.84)*(1.-h.frost)
		h.water = clampf(wet-overflow,.0,1.)
		h.loss = overflow
		# Leaf mould retains water through the next dry spell.
		b.damp = minf(1.,b.damp+h.water*.086)
		if h.water>.23 and h.debris>.36:
			var bank := _field.climate.slot(p)
			_field.climate.state[bank].w = minf(1.,_field.climate.state[bank].w+.013*h.debris)
		if overflow>.0:
			var parcel := Vector4(overflow,h.silt*overflow*.32,h.salt*overflow*.51,h.spores*overflow*.27)
			h.silt -= parcel.y
			h.salt -= parcel.z
			h.spores -= parcel.w
			if h.downstream>=0: delivery[h.downstream] += parcel
			else:
				b.loam = minf(1.,b.loam+parcel.y)
				b.litter = minf(1.,b.litter+parcel.w)
				var cell := _field.climate.slot(p)
				_field.climate.state[cell].w = minf(1.,_field.climate.state[cell].w+overflow*.044)
		var mulch := minf(h.debris,(.027+.13*h.fungus)*h.water*(1.-h.frost))
		h.debris = clampf(h.debris-mulch+s.z*.083*b.growth,0.,1.)
		h.fungus = clampf(h.fungus+h.spores*h.water*(.11+h.debris*.23)-.057-.16*h.salt-.096*h.frost,.0,1.)
		h.spores = clampf(h.spores+.085*h.fungus+.047*mulch-.023*h.spores,0.,1.)
		h.silt = minf(1.,h.silt+mulch*.44)
		b.loam = minf(1.,b.loam+mulch*.71)
		h.cover = clampf(h.cover+h.water*(.044+h.silt*.13)-.057-h.salt*.14-h.frost*.16,0.,1.)
		if h.cover>.57 and h.frost<.34:
			b.visited = true
			b.fruit = minf(1.,b.fruit+.041*h.cover)
		if h.cover>.7 and b.visited and h.fungus>.14 and b.fruit>.57:
			var t := _tables.places[h.route]
			if t.pantry.x<1.56:
				b.fruit -= .17
				_tables.contribute(h.route,0,h.helper,.21)
				_near(h,"GARDEN_SUPPER")
		if h.salt>.33: b.growth = maxf(.035,b.growth-.039*h.salt)
		_grove._paint(b,s)
	for i in sites.size():
		var h := sites[i]
		var v := delivery[i]
		h.water = minf(1.,h.water+v.x)
		h.silt = minf(1.,h.silt+v.y)
		h.salt = minf(1.,h.salt+v.z)
		h.spores = minf(1.,h.spores+v.w)
		if v.x>.04: _near(h,"BELOW_RAIN")
		_paint(h)


func nearest(point: Vector3,radius: float) -> Hollow:
	for h in sites:
		if point.distance_squared_to(h.root.position+Vector3.UP*.37)<radius*radius: return h
	return null


func fallen(part: Trade.Parts.Part,_support: CollisionObject3D) -> void:
	if part.lasting or not part.matter: return
	var h := nearest(part.pose.origin,1.39)
	if not h: return
	var m := part.matter
	var value := m.mass*(.9+m.moisture)
	h.debris = minf(1.,h.debris+value)
	h.spores = minf(1.,h.spores+m.spores)
	h.silt = minf(1.,h.silt+m.silt)
	m.spores = .0
	m.silt = .0
	h.splash = .8
	_near(h,"LEAF_BED")


func _wash(h: Hollow,item: Trade.Belonging,hour: float) -> void:
	var p := item.piece
	var m := p.matter
	if not m or p.dormant or p.state==Trade.Parts.State.ATTACHED: return
	var q := h.root.to_local(p.pose.origin)
	if Vector2(q.x,q.z*1.33).length_squared()>1.01 or absf(q.y-.37)>.46: return
	var soak := (1.-h.frost)*m.uptake
	var wet := (h.water-m.moisture)*soak*.24
	var mud := (h.silt-m.silt)*soak*.19*minf(1.,h.water+m.moisture)
	var dust := (h.spores-m.spores)*(.07+.11*soak)
	var change := m.absorb(wet,mud,dust)
	h.water -= change.x
	h.silt -= change.y
	h.spores -= change.z
	var salt := (m.salt-h.salt)*soak*h.water*.14
	h.salt += salt
	m.salt -= salt
	if change.length_squared()>.0005:
		h.splash = .73
		m.add(&"SILT_PICKUP" if change.y+change.z>.0 else &"SILT_DROP",p.pose.origin,hour)
		_near(h,"MUD_COAT")
	if not m.burr.is_empty() and not p.current and p.state==Trade.Parts.State.RESTING and h.water>.29 and h.frost<.32:
		if _grove.exchange(h.bed,m.burr[0],_field.climate.season,m.burr):
			m.burr = PackedInt32Array()
			m.add(&"SOWN",p.pose.origin,hour)
			_near(h,"SEED_UNFOLDS")
	if m.pollen>=0 and h.water>.19 and h.cover<.65:
		h.cover += .11
		m.pollen = -1
		m.add(&"ROOT",p.pose.origin,hour)
	if m.salt>.17 and h.frost>.16:
		h.frost = maxf(.0,h.frost-.026)
		h.splash = .52


func _breathe(h: Hollow,flow: Flow) -> void:
	var air := flow.breath
	var wet := (h.water-air.water)*.19*(1.-h.frost)
	var mud := (h.silt-air.silt)*.15*maxf(air.water,h.water)
	var dust := (h.spores-air.spores)*.23
	air.water += wet
	air.silt += mud
	air.spores += dust
	h.water -= wet
	h.silt -= mud
	h.spores -= dust
	if absf(dust)>.033: _near(h,"SPORE_WIND")
	if air.warmth>.42 and h.frost>.0:
		var melt := minf(h.frost,.067*air.warmth)
		air.warmth -= melt
		h.frost -= melt
	if air.pollen>=0 and h.cover<.5:
		h.cover += .09
		air.pollen = -1
	elif h.cover>.61 and air.pollen<0:
		air.pollen = _grove.plots[h.bed].variety


func pigment(point: Vector3) -> Color:
	var h := nearest(point,1.37)
	if not h: return Color.TRANSPARENT
	if h.frost>.43: return FROST
	return WATER.lerp(EARTH,h.silt).lerp(GOLD,h.spores)


func brush(point: Vector3,line: Stitches.Stroke) -> void:
	var h := nearest(point,1.34)
	if not h or h.frost>.52: return
	var mud := minf(.055,minf(h.silt,1.-line.silt))
	var dust := minf(.061,minf(h.spores,1.-line.spores))
	h.silt -= mud
	h.spores -= dust
	line.silt += mud
	line.spores += dust
	if h.water>.23: line.watered = true
	if h.flowers.visible and h.cover>.56: line.fertile = true
	h.splash = .92


func _contact(h: Hollow,hour: float) -> void:
	var p := h.root.position+Vector3.UP*.36
	var push := _field.disturbance(p)
	var strength := minf(1.,push.length()*.32)
	if strength>.13 and h.frost<.52:
		h.splash = maxf(h.splash,strength)
		var b := _grove.plots[h.bed]
		var spray := minf(h.water,.056*strength)
		h.water -= spray
		b.damp = minf(1.,b.damp+spray)
		b.loam = minf(1.,b.loam+minf(h.silt,spray*.39))
		h.silt = maxf(.0,h.silt-spray*.39)
		var point := p+push.slide(Vector3.UP).normalized()*(1.2+strength*1.32)
		if h.spores>.18 and h.water>.21 and hour-h.scattered>.64:
			var floor_point := _paths.ground(Vector2(point.x,point.z))
			if _sow.call(floor_point,1,1):
				h.spores -= .12
				h.scattered = hour
				_near(h,"FUNGUS_RING")
		if spray>.0: _near(h,"RAIN_BOWL")
	for flow in _field.currents:
		if flow.breath.alive and not flow.releasing and _touches(flow,p):
			_breathe(h,flow)
	for item in _trade.goods:
		if item.piece.pose.origin.distance_squared_to(p)<2.25: _wash(h,item,hour)
	_paint(h)


func _speck(p: Vector3,scale_at: Vector3,dye: Color) -> void:
	if _puffs>=_dust.instance_count: return
	_dust.set_instance_transform(_puffs,Transform3D(Basis.IDENTITY.scaled(scale_at),p))
	_dust.set_instance_color(_puffs,dye)
	_puffs += 1


func _drift(h: Hollow,t: float) -> void:
	var p := h.root.position+Vector3.UP*.47
	var wind := (_field.climate.flow(p)*.22+_field.disturbance(p)).limit_length(4.)
	var level := h.splash
	var count := ceili(9*h.fungus+18*level)
	for i in count:
		var u := fposmod(i*.618+t*(.46+.33*level),1.)
		var a := i*2.4+t*.47
		var q := p+Vector3(.45*cos(a),.14,.31*sin(a))+wind*u*.61
		var droplet := i<18*level
		q.y += (u*(1.-u)*3.17 if droplet else u*.92)
		var radius := .024*sin(PI*u)
		_speck(q,Vector3(radius,radius*(1.43 if droplet else .72),radius),FROST if droplet else GOLD)
	if h.loss>.015 or level>.26:
		for k in 9:
			var u := fposmod(t*3.3+k*1.31,10.)
			var q := h.trail[int(u)].lerp(h.trail[int(u)+1],fmod(u,1.))
			_speck(q,Vector3(.049,.019,.053),WATER.lerp(EARTH,h.silt))
	for k in mini(4,int(h.cover*5.)):
		if _flutter+2>_wings.instance_count or h.frost>.34: break
		var a := k*2.4+t*(.77+k*.21)
		var q := p+Vector3(.65*cos(a),.46+.23*sin(2.*a),.56*sin(a))+wind*.11
		for side: int in [-1,1]:
			var basis := Basis(Vector3.UP,-a)*Basis(Vector3.BACK,side*.93*sin(t*15.+k))
			_wings.set_instance_transform(_flutter,Transform3D(basis.scaled_local(Vector3(.097*side,.086,.081)),q))
			_wings.set_instance_color(_flutter,Art.Art.TONES[(k+h.route)%6])
			_flutter += 1


func advance(dt: float,hour: float) -> void:
	_timer -= dt
	var tick := _timer<=.0
	if tick: _timer = STEP
	_puffs = 0
	_flutter = 0
	for h in sites:
		var distance := _field.player.position.distance_squared_to(h.root.position)
		if tick:
			if distance<576.: _contact(h,hour)
			else:
				for flow in _field.currents:
					if flow.center.distance_squared_to(h.root.position)<6.25:
						_contact(h,hour)
						break
		h.splash = maxf(.0,h.splash-dt*.67)
		if distance>1225.:
			h.ring.hide()
			continue
		var t := _field.elapsed
		var wave := fposmod(t*(.58+h.splash)+h.bed*.31,1.)
		h.ring.visible = h.pool.visible and h.frost<.46 and (h.splash>.01 or wave<.53)
		h.ring.position.y = h.pool.position.y+.029
		h.ring.scale = Vector3(.71,.1,.52)*(.12+.87*wave)
		h.fern.rotation.z = .17*h.splash*sin(t*6.)
		_drift(h,t)
	_dust.visible_instance_count = _puffs
	_wings.visible_instance_count = _flutter


func snapshot() -> Array:
	var rows := []
	for h in sites:
		rows.append([h.water,h.salt,h.silt,h.spores,h.debris,h.fungus,h.cover,h.frost,h.loss,h.attended,h.helper,h.partner,h.turns,h.scattered])
	return rows


func restore(rows: Array) -> void:
	for i in mini(rows.size(),sites.size()):
		var h := sites[i]
		var row: Array = rows[i]
		h.water = row[0]
		h.salt = row[1]
		h.silt = row[2]
		h.spores = row[3]
		h.debris = row[4]
		h.fungus = row[5]
		h.cover = row[6]
		h.frost = row[7]
		h.loss = row[8]
		h.attended = row[9]
		h.helper = row[10]
		h.partner = row[11]
		h.turns = row[12]
		h.scattered = row[13]
		_paint(h)


func shower(flow: Flow,point: Vector3,_hour: float) -> void:
	var air := flow.breath
	var h := nearest(point,2.4)
	if h:
		h.water = minf(1.,h.water+.079)
		h.splash = 1.
		return
	if air.spores>.095 and _sow.call(point,1,1):
		air.spores -= .095
		if point.distance_squared_to(_field.player.position)<100.: _note.call("SPORE_RAIN")
	elif air.silt>.14 and air.pollen>=0 and _sow.call(point,0,3):
		air.silt -= .14
		air.pollen = -1
		if point.distance_squared_to(_field.player.position)<100.: _note.call("WOOD_LINE")


func interest(route: int,at: float) -> float:
	var best := .0
	for h in sites:
		if h.route!=route: continue
		var need := (1.-h.water)*.51+h.fungus*.34+h.cover*.31
		best = maxf(best,need-absf(at-h.at)*.012)
	return best


func decay(point: Vector3,dust: float) -> void:
	var h := nearest(point,6.)
	if h:
		h.debris = minf(1.,h.debris+.086)
		h.spores = minf(1.,h.spores+dust)
		_near(h,"RETURN_TO_WOOD")
	for b in _grove.plots:
		if b.position.distance_squared_to(point)>64.: continue
		b.loam = minf(1.,b.loam+.065)
		b.litter = minf(1.,b.litter+.056)
		break
	var cell := _field.climate.slot(point)
	_field.climate.state[cell].w = minf(1.,_field.climate.state[cell].w+.017)
