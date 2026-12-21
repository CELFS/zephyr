extends Node3D

const Art := preload("supper_art.gd")
const Trade := preload("river_trade.gd")
const Paths := preload("footpaths.gd")
const Hills := preload("village_days.gd")
const Grove := preload("year_grove.gd")
const Shape := preload("shapes.gd")
const Year := preload("res://systems/wind/almanac.gd")
const CRAFT := Hills.Craft
const FIRST := Hills.FIRST
const YARD_COST := .54
const TABLE_COST := .74
const RESERVE := 1.
const WORK_TARGET := RESERVE+YARD_COST
signal wrapped(route: int,item: Trade.Belonging,hour: float)
signal opened(route: int,item: Trade.Belonging,hour: float,fresh: bool,before: float)
signal supplied(source: int,route: int,carrier: int,hour: float)
signal dispatched(source: int,route: int,carrier: int,hour: float)
var seasonal: Callable
var gathering: Callable
var paper_meal: Callable
var partners: Callable
var road_priority: Callable
const SEATS := 4
const PALETTE := [Color("be7346"),Color("46888b"),Color("a34d37"),Color("639759")]
const ORIGINS := [0,1,4,4,4,0,0,2,3,0,4,1,3]
const WRAPS := [&"SeedRafts",&"SilkBands",&"ClayBottles",&"BarkFans"]

class Supper:
	var root: Node3D
	var route: int
	var at: float
	var local: int
	var depth := 1.
	var hook := Vector3(1.04,.879,.31)
	var pantry := Vector4.ZERO
	var dishes: Array[MeshInstance3D] = []
	var seats := PackedInt32Array([-1,-1,-1,-1])
	var donors := PackedInt32Array([-1,-1,-1,-1])
	var imports := 0
	var sent := -96.
	var courier := -1
	var bound_for := -1
	var served := 0
	var last := -48.
	var soil := .0
	var bloom := 0
	var flowers: Array[MeshInstance3D] = []
	var hearth: MeshInstance3D
	var bunting: MeshInstance3D
	var visiting_flag: MeshInstance3D
	var pattern := PackedByteArray()
	var painted := -1.
	var cover := .0
	var steam := .0

	func _init(anchor: Node3D = null) -> void:
		root = anchor if anchor else Node3D.new()

var currents := preload("workshop_air.gd").new()
var places: Array[Supper] = []
var hands: Array[Mesh] = []
var tools: Array[Mesh] = []
var _trade: Trade
var _hills: Hills
var _grove: Grove
var _note: Callable
var _delay := .0
var _lamps := StandardMaterial3D.new()
var _vapour := MultiMesh.new()
var _moths := MultiMesh.new()


func setup(paths: Paths,trade: Trade,hills: Hills,grove: Grove,note: Callable) -> void:
	_trade = trade
	_hills = hills
	_grove = grove
	_note = note
	_lamps.emission_enabled = true
	_lamps.emission = Color("ffac56")
	_lamps.albedo_color = Color("ffdd95")
	var dishes: Array[Mesh] = []
	var buds: Array[Mesh] = []
	for k in 4:
		hands.append(Art.hand(k))
		tools.append(Art.tool(k))
		dishes.append(Art.dish(k))
		buds.append(Grove.Art.patch(false,k%3))
	for i in paths.tracks.size():
		var t := Supper.new()
		t.route = i
		t.local = i-FIRST if i>=FIRST else (1 if i in [2,3,4,7] else 3 if i in [1,6] else 0)
		places.append(t)
		add_child(t.root)
		var lane := paths.tracks[i]
		t.at = lane.get_baked_length()*(.137 if i==0 else .584 if i>=FIRST else .46)
		_site(t,paths,lane)
		Art.shelter(t.root,t.local,PALETTE[t.local],t.depth)
		var glow := Shape.new()
		for sign_x: int in [-1,1]:
			glow.oval(Vector3(1.54*sign_x,2.38,1.44),Vector3(.118,.215,.118),Art.GOLD,0,8)
		t.hearth = glow.place(t.root,Vector3.ZERO,_lamps)
		t.hearth.visibility_range_end = 84.
		t.bunting = trade._porch._story._home._cloth(t.root,Vector3(0,2.32,-1.45),Vector2(1.54,.66))
		t.bunting.visibility_range_end = 54.
		for j in 4:
			var dish := MeshInstance3D.new()
			dish.mesh = dishes[j]
			dish.position = Vector3(-.78+.458*j,.847,.0)
			dish.visibility_range_end = 43.
			t.root.add_child(dish)
			t.dishes.append(dish)
			var tuft := MeshInstance3D.new()
			tuft.mesh = buds[(i+j)%4]
			var p := t.root.to_global(Vector3(2.24 if j%2 else -2.24,0,(j-1.5)*.78))
			tuft.position = paths.ground(Vector2(p.x,p.z))
			add_child(tuft)
			tuft.visibility_range_end = 42.
			t.flowers.append(tuft)
	add_child(currents)
	currents.setup(hills,note)
	stock(places,2412)
	var bead := Shape.new()
	bead.oval(Vector3.ZERO,Vector3.ONE,Color.WHITE,0,5)
	var wing := Shape.new()
	wing.quad(Vector3.ZERO,Vector3(.41,.0,-.68),Vector3(.97,.0,-.43),Vector3(.78,.0,.26),Color.WHITE)
	wing.triangle(Vector3.ZERO,Vector3(.69,.0,.09),Vector3(.52,.0,.61),Art.GOLD)
	_batch(_vapour,bead.finish(),13*12)
	_batch(_moths,wing.finish(),13*8)
	reset()


# Check both verges. Leave the forks, door approaches and orchard roots clear.
func _site(t: Supper,paths: Paths,lane: Curve3D) -> void:
	var preferred := t.at
	var best := INF
	for k in 46:
		var d := preferred+(-1. if k%2 else 1.)*ceili(k*.5)*.88
		if d<6. or d>lane.get_baked_length()-5.: continue
		var mid := lane.sample_baked(d)
		for sign_x: int in [-1,1]:
			var dir := (lane.sample_baked(d+.65)-mid).slide(Vector3.UP).normalized()*sign_x
			var side := dir.cross(Vector3.UP)
			var spot := mid-side*3.19
			var center := paths.ground(Vector2(spot.x,spot.z))
			var low := center.y
			var high := center.y
			var penalty := 9. if paths.overlaps_trail(center,1.79) else .0
			for corner: Vector2 in [Vector2(-1.86,1.76),Vector2(1.86,1.76),Vector2(-1.86,-1.76),Vector2(1.86,-1.76)]:
				var q := center+dir*corner.x+side*corner.y
				var xz := Vector2(q.x,q.z)
				var height := paths.ground(xz).y
				low = minf(low,height)
				high = maxf(high,height)
				if paths.land.water_distance(q)<.55 or paths.mask.get_pixelv(Vector2i((xz+Paths.EXTENT*.5)*Paths.SCALE)).r>.09: penalty += 6.
			for b in _grove.plots:
				if b.position.distance_squared_to(center)<10.: penalty += 4.
			for stall in _hills.yards:
				if stall.root.position.distance_squared_to(center)<50.: penalty += 6.
			var score := high-low+absf(mid.y-high)*.47+absf(d-preferred)*.032+penalty
			if score>=best: continue
			best = score
			t.at = d
			t.depth = maxf(.34,high-low+.32)
			center.y = high+.018
			t.root.transform = Transform3D(Basis(dir,Vector3.UP,side),center)
	var lift := paths.pad_height(t.root.global_transform,1.82,1.69)
	t.root.position.y += lift
	t.depth = paths.foundation(t.root,Vector3.ZERO,1.815,1.685,t.depth+lift)
	var rise := t.root.position.y-lane.sample_baked(t.at).y
	if rise>.14:
		var steps := Shape.new()
		var count := ceili(rise/.18)
		for j in count:
			steps.box(Vector3(.0,-.54-rise*(j+1.)/count,1.69+.98*(j+.5)/count),Vector3(1.68,1.08,1./count),Art.TWINE)
		steps.support(t.root)


func _batch(batch: MultiMesh,mesh: Mesh,count: int) -> void:
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = count
	batch.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.multimesh = batch
	add_child(node)


func stock(sites: Array[Supper],seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for k in 4:
		var batch := _trade._river.plants.get_node(NodePath(WRAPS[k])) as Trade.Parts
		for t in sites:
			if t.local!=k: continue
			var hook := Marker3D.new()
			t.root.add_child(hook)
			hook.position = t.hook
			batch.attach(hook,Transform3D.IDENTITY,Color.WHITE,rng)
			_trade._register(batch,batch.parts.size()-1,_trade.registry[batch.parts[0]].use,-1,ORIGINS[t.route])
		batch.prepare(batch.multimesh.mesh,_trade._wind.player)


func reset() -> void:
	_delay = .0
	_moths.visible_instance_count = 0
	_vapour.visible_instance_count = 0
	for t in places:
		t.seats.fill(-1)
		t.donors.fill(-1)
		t.pantry = Vector4.ZERO
		t.pantry[t.local] = 2.
		if t.local==CRAFT.CLAY: t.pantry.x = .91
		if t.route==0: t.pantry.w = 1.
		t.imports = 0
		t.sent = -96.
		t.courier = -1
		t.bound_for = -1
		t.served = 0
		t.last = -48.
		t.soil = .0
		t.cover = .0
		t.steam = .0
		t.bloom = 0
		t.hearth.hide()
		t.pattern = PackedByteArray()
		t.painted = -1.
		t.bunting.hide()
		_show(t)


func _show(t: Supper) -> void:
	for k in 4:
		t.dishes[k].visible = t.pantry[k]>.09
		t.dishes[k].scale = Vector3.ONE*(.74+.086*minf(3.,t.pantry[k]))
		t.flowers[k].visible = k<t.bloom


func seat(route: int,id: int) -> int:
	var t := places[route]
	var old := t.seats.find(id)
	if old>=0: return old
	var slot := t.seats.find(-1)
	if slot>=0: t.seats[slot] = id
	return slot


func position_at(t: Supper,slot: int) -> Vector3:
	return t.root.to_global(Vector3(.55 if slot%2 else -.55,.0,1.075 if slot<2 else -1.075))


func supply(route: int) -> float:
	var t := places[route]
	return minf(1.,(t.pantry.x+t.pantry.y+t.pantry.w)*.55)


func can_serve(route: int) -> bool:
	var food := places[route].pantry
	return maxf(food.x,maxf(food.y,food.w))>=.16


func desire(route: int,kind: int) -> float:
	var t := places[route]
	if kind<0: return .0
	var complement := t.pantry[(kind+2)%4]
	var familiar: bool = partners.is_valid() and partners.call(route,kind)
	return (1.-smoothstep(.0,1.6,t.pantry[kind]))*(.53+.26*minf(1.,complement)+(.32 if familiar else .0))


func _can_spare(t: Supper) -> bool:
	var stock := _hills.yards[t.local].stock
	var food := t.pantry[t.local]
	return stock>=WORK_TARGET or food>=RESERVE+TABLE_COST or (food>=RESERVE and stock>=YARD_COST)


func trade_pull(source: int,route: int,hour: float) -> float:
	if source<FIRST or route<FIRST or source==route: return .0
	var t := places[source]
	var k := t.local
	if hour-t.sent<24. or places[route].pantry[k]>=TABLE_COST or not _can_spare(t): return .0
	var invitation: float = road_priority.call(source,route,hour) if road_priority.is_valid() else .0
	return desire(route,k)+invitation


func dispatch(source: int,route: int,item: Trade.Belonging,hour: float,id: int) -> bool:
	if trade_pull(source,route,hour)<=.0: return false
	var t := places[source]
	if not pack(source,item,hour,id): return false
	t.sent = hour
	t.courier = id
	t.bound_for = route
	dispatched.emit(source,route,id,hour)
	return true


func pack(route: int,item: Trade.Belonging,hour: float,id := -1) -> bool:
	var m := item.piece.matter
	if m.provision>=0 or hour-m.shared_at<.47: return false
	var t := places[route]
	if route>=FIRST and id>=0 and not _can_spare(t): return false
	var packed := wrap_parcel(t,item,hour,id,route>=FIRST and _hills.draw_stock(route,YARD_COST))
	if packed and id<0: wrapped.emit(route,item,hour)
	return packed


func wrap_parcel(t: Supper,item: Trade.Belonging,hour: float,id: int,from_yard := false) -> bool:
	var m := item.piece.matter
	if m.provision>=0 or hour-m.shared_at<.47: return false
	var k := t.local
	if not from_yard:
		if t.pantry[k]<1.45: return false
		t.pantry[k] -= TABLE_COST
		_show(t)
	m.provision = k
	m.packed_at = hour
	m.packed_by = id
	m.add(&"WRAPPED",item.piece.pose.origin,hour)
	return true


func unpack(route: int,item: Trade.Belonging,hour: float,carrier := -1) -> bool:
	return open_parcel(places[route],item,hour,carrier)


func open_parcel(t: Supper,item: Trade.Belonging,hour: float,carrier := -1) -> bool:
	var m := item.piece.matter
	var k := m.provision
	if k<0: return false
	if t.pantry[k]>2.9: return false
	var before := t.pantry[k]
	var age := hour-m.packed_at
	var preserved := m.salt>.12 or k in [CRAFT.CLAY,CRAFT.SALT]
	var fresh := age<36. or preserved
	if fresh:
		t.pantry[k] = minf(4.,t.pantry[k]+(.76 if m.moisture>.7 and not preserved else 1.08))
		t.donors[k] = carrier if carrier>=0 else m.packed_by
		if k!=t.local: t.imports += 1
		if carrier>=0 and carrier==m.packed_by and t.route>=FIRST and t.route<places.size() and places[t.route]==t:
			var source := places[FIRST+k]
			if source.courier==carrier and source.bound_for==t.route and source.sent==m.packed_at:
				source.courier = -1
				supplied.emit(source.route,t.route,carrier,hour)
	else:
		t.soil = minf(3.,t.soil+.92)
	m.add(&"UNWRAPPED" if fresh else &"MULCH",item.piece.pose.origin,hour)
	m.shared_at = hour
	m.provision = -1
	m.packed_by = -1
	if t.route>=0 and t.route<places.size() and t==places[t.route]: opened.emit(t.route,item,hour,fresh,before)
	_show(t)
	return true


func contribute(route: int,kind: int,id: int,amount: float) -> bool:
	var t := places[route]
	if t.pantry[kind]>2.54: return false
	t.pantry[kind] = minf(3.,t.pantry[kind]+amount)
	t.donors[kind] = id
	_show(t)
	return true


func eat(t: Supper,preference: int,hour: float) -> int:
	var best := .0
	var picked := -1
	for k in [CRAFT.MILL,CRAFT.SALT,CRAFT.TEA]:
		if t.pantry[k]<.16: continue
		var score: float = minf(t.pantry[k],.8)+(.57 if preference==k else .0)+(.22 if t.local!=k else .0)
		if partners.is_valid() and partners.call(t.route,k): score += .17
		if score>best:
			best = score
			picked = k
	if picked<0: return -1
	t.pantry[picked] = maxf(.0,t.pantry[picked]-.37)
	if t.pantry.z>.0: t.pantry.z = maxf(.0,t.pantry.z-.046)
	t.soil = minf(3.,t.soil+.18)
	t.served += 1
	t.last = hour
	t.steam = 1.
	_show(t)
	return picked


func pass_time(hour: float) -> void:
	var season := Year.weights(hour)
	for t in places:
		if t.route>=FIRST and t.pantry[t.local]<1. and _hills.draw_stock(t.route,.36):
			t.pantry[t.local] += .64
		if supply(t.route)<.53:
			var source := t.route*Grove.CLUMPS+1
			if _grove.exchange(source,-1,season): t.pantry.x += .52
		var b := _grove.plots[t.route*Grove.CLUMPS+2]
		var decay := minf(t.soil,(.14+.23*b.damp)*(1.-season.w*.88))
		b.loam = minf(1.,b.loam+.37*decay)
		t.soil -= decay
		t.cover = clampf(t.cover+decay*.49+b.damp*.034-season.w*.102-.042,.0,1.)
		t.bloom = clampi(floori(t.cover*4.9),0,4)
		if t.bloom>1 and b.buds>.21 and not b.visited:
			b.visited = true
			b.fruit = minf(1.,b.fruit+.09*t.bloom)
			if b.position.distance_squared_to(_trade._wind.player.position)<100.: _note.call("AFTER_CRUMBS")
		if hour-t.last>10.:
			var spoil := minf(.043,t.pantry.x)+minf(.031,t.pantry.w)
			t.soil = minf(3.,t.soil+spoil)
			t.pantry.x = maxf(.0,t.pantry.x-.043)
			t.pantry.w = maxf(.0,t.pantry.w-.031)
		_show(t)


func pigment(point: Vector3) -> Color:
	for t in places:
		if t.root.position.distance_squared_to(point)>8.: continue
		var best := 2.8
		var dye := Color.TRANSPARENT
		for k in 4:
			var d := point.distance_squared_to(t.dishes[k].global_position)
			if d<best and t.dishes[k].visible:
				dye = Art.TINT[k]
				best = d
		return dye
	return currents.pigment(point)


func _touch(hour: float) -> void:
	var eye := _trade._wind.player.position
	for item in _trade.goods:
		var p := item.piece
		if p.dormant or p.pose.origin.distance_squared_to(eye)>196.: continue
		if p.current and p.matter.provision<0:
			for i in _hills.yards.size():
				var counter := _hills.yards[i].root.to_global(Vector3(0,1.08,3.14))
				if p.pose.origin.distance_squared_to(counter)<2.5 and pack(i+FIRST,item,hour):
					_note.call("TIED_UP")
					break
			if p.matter.provision<0:
				for t in places:
					if p.pose.origin.distance_squared_to(t.root.position+Vector3.UP)<2.89 and pack(t.route,item,hour):
						_note.call("TIED_UP")
						break
		elif not p.current and p.state==Trade.Parts.State.RESTING and (p.matter.provision>=0 or item.inset):
			for t in places:
				if p.pose.origin.distance_squared_to(t.root.position+Vector3.UP)>4.: continue
				var local := t.root.to_local(p.pose.origin)
				if absf(local.x)>1.32 or absf(local.z)>.62 or absf(local.y-.88)>.24: continue
				if item.inset and not t.pattern.is_empty() and item.design.is_empty():
					_trade.print_on(item,t.pattern,hour)
				elif not item.design.is_empty() and item.design!=t.pattern and item.since>t.painted:
					t.pattern = item.design
					t.painted = hour
					_trade._porch._story._home._show(t.bunting,t.pattern)
				if unpack(t.route,item,hour):
					_note.call("BASKET_OPEN")
					break


func advance(dt: float,hour: float) -> void:
	currents.advance(dt)
	_delay -= dt
	if _delay>.0: return
	var step := .066-_delay
	_delay = .066
	var field := _trade._wind
	var eye := field.player.position
	var now := field.elapsed
	var haze := 0
	var wings := 0
	_touch(hour)
	for t in places:
		var p := t.root.position
		t.steam = maxf(.0,t.steam-step*.024)
		var night := field.climate.sun<.21
		t.hearth.visible = night and hour-t.last<3.
		if eye.distance_squared_to(p)>2500.: continue
		var line := _hills._brush.nearest(p+Vector3.UP,2.86)
		if line and line.born>t.painted:
			t.painted = line.born
			t.pattern = line.print_data
			_trade._porch._story._home._show(t.bunting,t.pattern)
			if eye.distance_squared_to(p)<100.: _note.call("SUPPER_CLOTH")
		var wind := (field.sample_at(p+Vector3.UP)+field.climate.flow(p)*.36).limit_length(4.)
		t.bunting.rotation.x = PI*.5+.045*wind.length()*sin(now*3.+t.route)
		if t.visiting_flag and eye.distance_squared_to(p)<1444.:
			var gust := wind.dot(t.root.global_basis.x)
			t.visiting_flag.rotation.x = PI*.5+.033*gust*sin(now*3.4+t.route)
		if t.steam>.0 or t.pantry.w>.34:
			for j in 12:
				var u := fposmod(j/12.+now*.48,1.)
				var pot := t.root.to_global(Vector3(.59,1.13,.0))
				var q := pot+Vector3(sin(j+now*2.)*.044,u*.83,cos(j+now)*.054)+wind*u*u*.31
				var r := (.011+.027*u)*(.65+.35*t.steam)
				_vapour.set_instance_transform(haze,Transform3D(Basis.from_scale(Vector3(r,r*1.63,r)),q))
				_vapour.set_instance_color(haze,Color("fff0cf").lerp(Color("c8dfe3"),u))
				haze += 1
		for j in t.bloom:
			var stem := t.flowers[j].position
			var phase := now*(1.42+j*.08)+j*3.7
			var q := stem.lerp(p+Vector3.UP*.9,.5+.46*sin(phase*.44))
			q += Vector3(.32*cos(phase),.76+.26*sin(phase*2.),.41*sin(phase))+wind*.19
			for side: int in [-1,1]:
				var basis := Basis(Vector3.UP,phase)*Basis(Vector3.BACK,side*(.53+.69*sin(now*18.+j)))
				_moths.set_instance_transform(wings,Transform3D(basis.scaled_local(Vector3(.093*side,.09,.078)),q))
				_moths.set_instance_color(wings,Art.TINT[(t.local+j)%4] if not night else Color("fff4b8"))
				wings += 1
	_vapour.visible_instance_count = haze
	_moths.visible_instance_count = wings


func snapshot() -> Array:
	var rows: Array = []
	for t in places:
		rows.append([t.pantry,t.donors,t.served,t.last,t.imports,t.soil,t.cover,t.bloom,t.pattern,t.painted,t.sent,t.courier,t.bound_for])
	return rows


func restore(rows: Array) -> void:
	for i in mini(rows.size(),places.size()):
		var t := places[i]
		var row: Array = rows[i]
		t.pantry = row[0]
		t.donors = row[1]
		t.served = row[2]
		t.last = row[3]
		t.imports = row[4]
		t.soil = row[5]
		t.cover = row[6]
		t.bloom = row[7]
		t.pattern = row[8]
		t.painted = row[9]
		t.sent = row[10] if row.size()>10 else -96.
		t.courier = row[11] if row.size()>11 else -1
		t.bound_for = row[12] if row.size()>12 else -1
		_trade._porch._story._home._show(t.bunting,t.pattern)
		_show(t)
