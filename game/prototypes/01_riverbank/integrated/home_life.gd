extends RefCounted

signal yarn_moved(room: Room)
signal yarn_batted(room: Room)

const Bedrooms := preload("bedrooms.gd")
const Tables := preload("common_tables.gd")
const Walks := preload("shore_walks.gd")
const Art := preload("room_art.gd")
const Looms := preload("wayside_looms.gd")
const Shape := preload("shapes.gd")
const Paths := preload("footpaths.gd")
const Hill := preload("hillside_craft.gd")
const YEAR := preload("res://systems/wind/almanac.gd")

enum Addition { NONE = 0, EAVES = 1, GARDEN = 2, LANTERN = 4 }

class Room extends Tables.Supper:
	var additions := 0
	var built_with: Dictionary[int,float] = {}
	var goal := Addition.NONE
	var beds: Array[Bedrooms.Bed] = []
	var door := -1
	var width: float
	var lamp: MeshInstance3D
	var curtain: MeshInstance3D
	var leaf: MeshInstance3D
	var sun: MeshInstance3D
	var dust: MeshInstance3D
	var cat: MeshInstance3D
	var eyes: MeshInstance3D
	var paws: Array[MeshInstance3D] = []
	var kettle_mist: MeshInstance3D
	var wool: MeshInstance3D
	var roll := Vector3.ZERO
	var familiar := -1000.
	var welcome := -1000.
	var answering := -1
	var supper_guest := -1
	var playmate := -1
	var cat_fed := -1000.
	var keeper := -1
	var fish: MeshInstance3D
	var played := -1000.
	var cushion := Vector3.ZERO
	var pounce := .0
	var batting := .0
	var tail: MeshInstance3D
	var family := PackedInt32Array()
	var company := PackedInt32Array()
	var drying := .0
	var warmth := .0
	var stores := 0
	var pickers := PackedInt32Array()
	var fire := .0
	var vent := .5
	var basket: MeshInstance3D
	var flame: MeshInstance3D
	var page := .0
	var stir := .0
	var flutter := .0
	var flick := .0
	var settled := .0
	var whiskers: MeshInstance3D
	var ears: Array[MeshInstance3D] = []
	var stocked := -24.
	var seed := -1
	var lineage := PackedInt32Array()
	var sprout := .0
	var plant: MeshInstance3D
	var desk: Vector3
	const BOARD := preload("room_art.gd").BOARD
	var wind_knot: MeshInstance3D
	var wind_date := -96.
	var answered := false
	var at_board := -1
	var remembered := -1000.
	var washed := -1000.
	var folded := true
	var folding := .0
	var towel: MeshInstance3D

	func wind_memory(hour: float) -> float:
		var age := hour-remembered
		return 1.-smoothstep(48.,168.,age) if age>=.0 else .0

	func yarn_spot() -> Vector3:
		return Vector3(clampf(wool.position.x+.33,.69,width-.61),.03,clampf(wool.position.z-.24,.44,1.12))

	func linen_ready(hour: float) -> bool:
		return towel!=null and not folded and hour-washed>.6 and drying<.32 and at_board<0

	func by_window() -> Vector3:
		return Vector3(desk.x+.75,.03,1.52)

	func stand() -> Vector3:
		return desk+BOARD+Vector3(0,-.795,-.424)

	func board() -> Vector3:
		return root.to_global(desk+BOARD+Vector3.UP*.013)

	var saved_for := -1
	var cook := -1
	var dish := -1
	var set_at := -24.
	var served_late := 0
	var spoilt := 0
	var portions := 0
	var tea_for := -1
	var brewer := -1
	var poured := -48.

	func peg() -> Vector3:
		return root.to_global(Vector3(-width*.61+.29,2.24,2.22))

signal knot_stirred(room: Room,hour: float)
signal leaf_fell(point: Vector3)
signal letter_at_desk(room: Room,item: Tables.Trade.Belonging,hour: float)

var _rooms_paths: Paths
var rooms: Array[Room] = []
var tables: Tables
var looms: Looms
var _delay := .0
var _light := OmniLight3D.new()
var _basket := Art.winter_store()
var _stove := Art.brazier()
var _flame := Art.coals()
var _linen := Hill.linen()
var _cat := Art.cat()
var _eyes := Art.eyes()
var _paw := Art.paw()
var _kettle := Art.kettle()
var _steam := Art.simmer()
var _wool := Art.wool()
var _leaf := Art.leaf()
var _dishes: Array[Mesh] = []


func setup(walks: Walks,meals: Tables,cloth: Looms) -> void:
	_rooms_paths = walks.paths
	tables = meals
	walks.add_child(_light)
	_light.hide()
	_light.omni_range = 3.85
	_light.light_color = Color("ffbf77")
	_light.shadow_enabled = false
	looms = cloth
	for k in 4: _dishes.append(Art.Supper.dish(k))
	for route in walks.windows:
		_room(walks.windows[route],route,-1)
	for i in tables._hills.yards.size():
		var yard := tables._hills.yards[i]
		for j in yard.windows.size(): _room(yard.windows[j],i+Tables.FIRST,j)
	for route: int in Paths.SIDE_HOMES:
		var j: int = Paths.SIDE_HOMES[route]
		var lamp := Hill.dwelling(walks,walks.paths,walks.paths.tracks[route],j,Walks.TEAL,tables._lamps)
		_room(lamp,route,j)
	var sites: Array[Tables.Supper] = []
	sites.assign(rooms)
	tables.stock(sites,2512)


func _room(lamp: MeshInstance3D,route: int,door: int) -> void:
	var r := Room.new()
	rooms.append(r)
	r.lamp = lamp
	var house := lamp.get_parent() as Node3D
	var floor_size: Vector2 = house.get_meta(&"floor")
	r.width = floor_size.x
	house.add_child(r.root)
	r.root.position = Vector3(0,floor_size.y,-2.62)
	r.route = route
	r.door = door
	r.local = (tables.places[route].local+maxi(0,door))%4
	var dye: Color = Tables.PALETTE[r.local]
	var count: int = _rooms_paths.occupants.get(Vector2i(route,door),1)
	var chest_z := .47 if count==1 or count>4 else -.36
	Art.furnish(r.root,r.width,r.local,dye,count)
	r.beds = Bedrooms.furnish(r.root,r.width,house.get_meta(&"height"),count,dye)
	var x := r.width*.61
	r.desk = Vector3(-x,.825,1.42)
	if route>=Tables.FIRST:
		r.wind_knot = _prop(r,tables._hills._knot,Vector3(-x-.294,1.33,1.876))
		r.wind_knot.scale = Vector3.ONE*1.21
		r.wind_knot.hide()
		r.towel = _prop(r,_linen,Vector3(-x+.24,1.72,1.997))
		r.towel.hide()
	r.basket = _prop(r,_basket,Vector3(-r.width+.39,.706,chest_z-.22))
	var hearth := Vector3(r.width-.39,.04,-.48)
	_prop(r,_stove,hearth)
	r.flame = _prop(r,_flame,hearth+Vector3.UP*.345)
	_prop(r,_kettle,hearth+Vector3.UP*.584)
	r.kettle_mist = _prop(r,_steam,hearth+Vector3.UP*.94)
	r.kettle_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.kettle_mist.visibility_range_end = 13.
	r.kettle_mist.hide()
	r.hook = Vector3(-r.width+.39,.706,chest_z)
	var home := tables._trade._porch._story._home
	r.curtain = home._cloth(r.root,Vector3(-x-.31,1.64,1.956),Vector2(.42,1.24))
	(r.curtain.material_override as StandardMaterial3D).albedo_color = dye.lerp(Art.PAPER,.49)
	r.bunting = home._cloth(r.root,Vector3(0,1.51,-1.96),Vector2(1.11,.666))
	r.leaf = _prop(r,_leaf,r.desk+Vector3(.22,.126,.15))
	var beam := Shape.new()
	beam.quad(Vector3(-.42,0,.76),Vector3(.43,0,.76),Vector3(.63,0,-.76),Vector3(-.18,0,-.76),Color("ffda88"))
	var light := StandardMaterial3D.new()
	light.albedo_color = Color(1.,.83,.43,.28)
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	r.sun = beam.place(r.root,Vector3(x,.046,.94),light)
	r.sun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var motes := Shape.new()
	for i in 24:
		motes.oval(Vector3(.34*sin(i*7.),.7*cos(i*5.),.51*sin(i*2.)),Vector3.ONE*.008,Art.PAPER,0,4)
	r.dust = motes.place(r.root,Vector3(x,.89,1.03))
	if (route+door)%3==0 or (route==0 and door==0):
		r.cat = _prop(r,_cat,Vector3(x,.05,.95))
		r.eyes = _prop(r,_eyes,Vector3(-.21,.21,.234))
		r.eyes.reparent(r.cat,false)
		for j: int in [-1,1]:
			var paw := _prop(r,_paw,Vector3(-.18+j*.077,.093,.107))
			paw.reparent(r.cat,false)
			r.paws.append(paw)
		var treat := Shape.new()
		treat.rod(Vector3.ZERO,Vector3.UP*.042,.092,Art.HONEY,1.38,10)
		treat.oval(Vector3(0,.06,0),Vector3(.085,.023,.042),Art.PAPER)
		r.fish = treat.place(r.root,Vector3(.72,.034,1.36))
		r.fish.hide()
		r.wool = _prop(r,_wool,Vector3(.56,.114,1.22))
		var hairs := Shape.new()
		for side: int in [-1,1]:
			var ear := Shape.new()
			var a := Vector3(-.064,.0,.0)
			var b := Vector3(.064,.0,.0)
			var c := Vector3(side*.038,.145,-.048)
			ear.triangle(a,b,c,Art.HONEY)
			ear.triangle(a*.68+Vector3.BACK*.003,b*.68+Vector3.BACK*.003,c*.79+Vector3.BACK*.003,Color("cc8977"))
			r.ears.append(ear.place(r.cat,Vector3(-.21+.093*side,.302,.152)))
			for j in 4:
				var start := Vector3(side*.038,.009*j,0)
				hairs.rod(start,start+Vector3(side*(.174+.011*j),.032*(j-1),.061),.0026,Art.PAPER,.18,3)
		r.whiskers = hairs.place(r.cat,Vector3(-.21,.16,.222))
		var tail := Shape.new()
		tail.rod(Vector3.ZERO,Vector3(.08,.01,.265),.048,Art.HONEY)
		tail.rod(Vector3(.08,.01,.265),Vector3(-.13,.032,.329),.045,Art.PAPER)
		r.tail = tail.place(r.cat,Vector3(.223,.048,.04))
	var pot := Shape.new()
	pot.rod(Vector3.ZERO,Vector3.UP*.19,.104,Art.OAK,1.36,8)
	pot.place(r.root,Vector3(x,1.023,2.02)).visibility_range_end = 36.
	r.plant = _prop(r,Tables.Grove.Art.patch(false,route%3),Vector3(x,1.205,2.02))
	for k in 4:
		r.dishes.append(_prop(r,_dishes[k],r.desk+Vector3((k-1.5)*.307,.0,-.241)))
		var flower := _prop(r,Tables.Grove.Art.patch(false,k%3),Vector3(x+.18*k-.3,1.023,2.19))
		r.flowers.append(flower)


func _prop(r: Room,mesh: Mesh,at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.visibility_range_end = 32.
	r.root.add_child(node)
	return node


func reset() -> void:
	for room in rooms:
		for bed in room.beds: bed.cover(.0,.0)
	_delay = .0
	for r in rooms:
		r.company.clear()
		r.saved_for = -1
		r.cook = -1
		r.dish = -1
		r.set_at = -24.
		r.served_late = 0
		r.spoilt = 0
		r.portions = 0
		r.tea_for = -1
		r.brewer = -1
		r.poured = -48.
		r.pantry = Vector4(.43,.0,.21,.34)
		r.pantry[r.local] += 1.58
		r.donors.fill(-1)
		r.soil = .0
		r.bloom = 0
		r.cover = .0
		r.imports = 0
		r.served = 0
		r.last = -48.
		r.stocked = -24.
		r.at_board = -1
		r.answering = -1
		r.supper_guest = -1
		r.remembered = -1000.
		r.folding = .0
		r.washed = -1000.
		r.folded = true
		if r.towel: r.towel.hide()
		r.wind_date = -96.
		r.answered = false
		if r.wind_knot: r.wind_knot.hide()
		r.drying = .36
		r.warmth = .28
		r.stores = 0
		r.pickers.clear()
		r.fire = .0
		r.vent = .5
		r.stir = .0
		r.flutter = .0
		r.flick = .0
		r.settled = .0
		if r.cat:
			r.cat.position = Vector3(r.width*.61,.05,.95)
			r.wool.position = Vector3(.56,.114,1.22)
			r.roll = Vector3.ZERO
			r.familiar = -1000.
			r.welcome = -1000.
			r.playmate = -1
			r.keeper = -1
			r.cat_fed = -1000.
			r.fish.hide()
			r.played = -1000.
			r.cushion = Vector3.ZERO
			r.pounce = .0
			r.batting = .0
		r.page = .0
		r.seed = -1
		r.lineage.clear()
		r.sprout = .0
		r.plant.hide()
		r.painted = -1.
		r.pattern = PackedByteArray()
		r.bunting.hide()
		tables._show(r)


func hang(r: Room,data: PackedByteArray,date: float) -> void:
	if date<=r.painted or data.is_empty(): return
	r.painted = date
	r.pattern = data
	tables._trade._porch._story._home._show(r.bunting,data)


func pass_time(hour: float) -> void:
	var season := YEAR.weights(hour)
	for r in rooms:
		var t := tables.places[r.route]
		var rain := tables._trade._wind.climate.rainfall(r.root.global_position)
		r.drying = clampf(r.drying+rain*(.16 if r.additions&Addition.EAVES else .36)-.13-r.warmth*.16,.0,1.)
		r.fire *= .54
		r.warmth = maxf(r.fire,r.warmth*.68)
		var sky := tables._trade._wind.climate
		var local := sky.growing_season(r.root.global_position,hour)
		var warm := smoothstep(.37,.86,sky.sample(r.root.global_position).x)
		r.vent = clampf(.39+.41*local.y+.31*warm-.59*local.w-.48*rain,.08,1.)
		if r.stores>0 and local.x>.72:
			r.stores -= 1
			r.pickers.remove_at(0)
			r.soil = minf(3.,r.soil+.23)
		var decay := minf(r.soil,(.12+r.drying*.19)*(1.-season.w*.74))
		r.soil -= decay
		t.soil = minf(3.,t.soil+decay)
		r.cover = clampf(r.cover+decay*.68+.039*r.drying-.031-season.w*.079,.0,1.)
		r.bloom = mini(4,int(r.cover*5.))
		if r.seed>=0:
			r.sprout = minf(1.,r.sprout+(.078 if r.additions&Addition.GARDEN else .044)+r.drying*.17+r.warmth*.12)
			if r.sprout>=1.:
				var bed := r.route*Tables.Grove.CLUMPS+posmod(r.door+int(hour/24.),Tables.Grove.CLUMPS)
				if tables._grove.exchange(bed,r.seed,season,r.lineage):
					r.seed = -1
					r.lineage.clear()
					r.sprout = .0
		tables._show(r)


func pigment(point: Vector3) -> Color:
	for r in rooms:
		if point.distance_squared_to(r.root.global_position)>14.: continue
		if point.distance_squared_to(r.curtain.global_position)<1.48:
			return Tables.PALETTE[r.local]
		if r.bloom>0 and point.distance_squared_to(r.plant.global_position)<1.:
			return Art.Supper.TINT[3]
	return tables.pigment(point)


func drift(point: Vector3,wind: Vector3) -> Vector3:
	for r in rooms:
		if point.distance_squared_to(r.root.global_position)>18.: continue
		var p := r.root.to_local(point)
		if absf(p.z)<3.1 and absf(p.x+r.width*.61)<.54 and absf(p.y-1.59)<.64:
			var axis := r.root.global_basis.z
			return wind.lerp(axis*clampf(wind.dot(axis)*(.34+1.61*r.vent),-4.,4.)+Vector3.UP*r.warmth,.65)
	return wind


func _touch(r: Room,hour: float) -> void:
	var trade := tables._trade
	var line := looms._stitches.nearest(r.bunting.global_position,1.28)
	if line: hang(r,line.print_data,line.born)
	for item in trade.goods:
		var p := item.piece
		if p.dormant or p.pose.origin.distance_squared_to(r.root.global_position)>13.: continue
		var d := r.root.to_local(p.pose.origin)-r.desk
		if absf(d.x)>.69 or absf(d.z)>.54: continue
		if p.current and absf(d.y)<.81:
			if r.seed>=0 and r.sprout>.54 and p.matter.burr.is_empty() and p.matter.kind in [&"SILK",&"LINEN",&"STRAW",&"PAPER"]:
				p.matter.burr = tables._grove.packet(r.seed) if r.lineage.is_empty() else r.lineage
				p.matter.add(&"CLING",p.pose.origin,hour)
				r.lineage = PackedInt32Array()
				r.seed = -1
				r.sprout = .0
				tables._note.call("CLOTH_SEED")
			if tables.wrap_parcel(r,item,hour,-1): tables._note.call("TIED_UP")
		elif p.state==Tables.Trade.Parts.State.RESTING and absf(d.y)<.24:
			var m := p.matter
			if r.seed<0 and not m.burr.is_empty():
				r.seed = m.burr[0]
				r.lineage = m.burr
				r.sprout = .0
				m.burr = PackedInt32Array()
				m.add(&"SOWN",p.pose.origin,hour)
				tables._note.call("SEED_UNFOLDS")
			if m.silt>.012 or m.spores>.012:
				var soil := minf(.025,minf(m.silt,3.-r.soil))
				var spores := minf(.019,minf(m.spores,1.-r.cover))
				r.soil += soil
				r.cover += spores
				m.silt -= soil
				m.spores -= spores
				if r.seed>=0: r.sprout = minf(1.,r.sprout+soil*.26+spores*.13)
				if soil+spores>.01:
					m.add(&"SILT_DROP",p.pose.origin,hour)
					tables._note.call("WINDOW_SOIL")
			var lost := minf(maxf(.0,m.moisture-m.ice),.009+r.stir*.022+r.warmth*.012)
			m.moisture -= lost
			r.drying = minf(1.,r.drying+lost)
			if tables.open_parcel(r,item,hour): tables._note.call("BASKET_OPEN")
			if item.inset and item.design.is_empty() and not r.pattern.is_empty():
				trade.print_on(item,r.pattern,hour)
			elif not item.design.is_empty():
				hang(r,item.design,item.since)
				if not item.signatures.is_empty(): letter_at_desk.emit(r,item,hour)


static func awake(day: float) -> bool:
	return day>6. and day<20.5


func _follow_wool(r: Room,rest: Vector3,dt: float,hour: float) -> Vector3:
	var wind := tables._trade._wind
	var day := fposmod(hour,24.)
	var awake_now := awake(day)
	r.batting = maxf(.0,r.batting-dt)
	r.pounce = maxf(.0,r.pounce-dt)
	if awake_now and wind.count>wind.swirl_count:
		var gust := wind.sample_at(r.wool.global_position,false,true,true,true)
		if gust.length_squared()>.12:
			r.roll = (r.root.global_basis.inverse()*gust).slide(Vector3.UP).limit_length(1.72)
			if r.roll.length_squared()>.12: yarn_moved.emit(r)
			r.pounce = 4.8
			r.familiar = hour
	if not r.roll.is_zero_approx():
		var ball := r.wool.position+r.roll*dt
		if ball.x<.23 or ball.x>r.width-.42: r.roll.x *= -.62
		if ball.z<.24 or ball.z>1.51: r.roll.z *= -.62
		r.wool.position = ball.clamp(Vector3(.23,.114,.24),Vector3(r.width-.42,.114,1.51))
		r.wool.rotation.z -= r.roll.x*dt*11.
		r.wool.rotation.x += r.roll.z*dt*11.
		r.roll = r.roll.move_toward(Vector3.ZERO,dt*1.31)
	if not awake_now:
		r.pounce = .0
		return Vector3(r.width*.57,.05,.79)
	if hour-r.cat_fed<.16: return Vector3(.89,.05,1.1)
	if hour-r.welcome<.095 and r.pounce<=.0: return Vector3(.47,.05,1.41)
	if r.pounce<=.0 and fposmod(hour*60.+r.route*7.+r.door,51.)<1.:
		r.pounce = 3.52
	if r.pounce>.0:
		var to_ball := (r.wool.position-r.cat.position).slide(Vector3.UP)
		if to_ball.length()<.39 and r.batting<=.0 and r.roll.length()<.47:
			r.batting = .43
			yarn_batted.emit(r)
			r.roll = Vector3(1.24 if r.wool.position.x<r.width*.48 else -1.24,0,.73 if r.wool.position.z<.85 else -.73)
			r.flick = .95
		return r.wool.position-to_ball.normalized()*.32-Vector3.UP*.064
	if r.keeper>=0 and hour-r.cat_fed<120. and r.company.has(r.keeper) and hour-r.welcome<.19: return Vector3(.58,.05,1.25)
	if r.playmate>=0 and hour-r.played<48. and r.company.has(r.playmate): return r.cushion
	if hour-r.familiar<48. and r.sun.visible: return Vector3(r.width*.55,.05,1.41)
	return rest


func advance(dt: float,hour: float) -> void:
	var wind := tables._trade._wind
	var t := wind.elapsed
	var day := fposmod(hour,24.)
	var sun := wind.climate.sun*(1.-.78*wind.climate.cover)
	var closest := 81.
	_light.hide()
	_delay -= dt
	for r in rooms:
		r.lamp.visible = sun<.31 and (not r.company.is_empty() or hour-r.last<(3.4 if r.additions&Addition.LANTERN else 1.6) or r.saved_for>=0 or r.tea_for>=0)
		var dist := wind.player.position.distance_squared_to(r.root.global_position)
		r.root.visible = dist<44.*44.
		if not r.root.visible:
			r.folding = .0
			continue
		if r.wind_knot: r.wind_knot.visible = hour>=r.wind_date and hour-r.wind_date<48.
		if r.towel:
			r.folding = maxf(.0,r.folding-dt)
			r.towel.visible = not r.folded or r.folding>.0 or r.wind_memory(hour)>.0
			if r.towel.visible:
				var fold := 1.-smoothstep(.0,2.2,r.folding) if r.folded else .0
				var peg := Vector3(r.desk.x+.24,1.72,1.997)
				var shelf := r.desk+Vector3(.36,.064,-.15)
				r.towel.position = peg.lerp(shelf,fold)+Vector3(.22,.13,-.21)*sin(PI*fold)
				r.towel.rotation.x = lerpf(-.07-r.stir*.32*(.73+.27*sin(t*3.4+r.route)),PI*.5,fold)
				r.towel.scale = Vector3.ONE.lerp(Vector3(.74,.43,1.),fold)
		r.basket.visible = r.stores>0
		r.basket.scale = Vector3.ONE*(.57+.16*r.stores)
		r.flame.visible = r.fire>.12
		r.kettle_mist.visible = dist<169. and r.fire>.35
		if r.kettle_mist.visible:
			r.kettle_mist.rotation.z = .12*sin(t*3.+r.route)+r.stir*.42
			r.kettle_mist.rotation.y = .36*sin(t*2.)
			r.kettle_mist.scale.y = (.79+.2*sin(t*4.+r.door))*r.fire
		r.flame.scale.y = .16+r.fire*(.91+.19*sin(t*11.+r.route)+.09*sin(t*19.))
		r.curtain.position.x = -r.width*.61-.31+.26*(1.-r.vent)
		r.plant.visible = r.seed>=0
		r.plant.scale = Vector3.ONE*(.09+.56*r.sprout)
		if dist>18.*18.: continue
		if dist<closest:
			closest = dist
			_light.show()
			_light.global_position = r.root.to_global(Vector3(-.37,1.93,.77))
			_light.light_color = Color("ffbd75") if r.lamp.visible or r.fire>.12 else Color("ffdf9f")
			_light.light_energy = (1.04+.16*r.warmth+.038*sin(t*5.1)+.12*r.stir) if r.lamp.visible else .62*sun+r.fire*(.76+.09*sin(t*9.))
		if _delay<=0.:
			for flow in wind.currents:
				if flow.releasing or not flow.breath.alive: continue
				if r.fire>.12 and flow.center.distance_squared_to(r.flame.global_position)<1.:
					var heat := minf(r.fire*.04,maxf(.0,1.-flow.breath.warmth))
					flow.breath.warmth += heat
					r.fire -= heat
				if flow.center.distance_squared_to(r.plant.global_position)<1.44:
					var drink := minf(flow.breath.water,minf(.031,1.-r.drying))
					r.drying += drink
					if r.seed>=0: r.sprout = minf(1.,r.sprout+drink*.37)
					flow.breath.water -= drink
					if r.bloom>0: flow.breath.pollen = r.local
				if flow.center.distance_squared_to(r.curtain.global_position)<1.:
					var mist := minf(r.drying,minf(.018,1.-flow.breath.water))
					r.drying -= mist
					flow.breath.water += mist
					r.warmth = maxf(r.warmth,flow.breath.warmth*.57)
		var gust := wind.exposed(r.curtain.global_position)
		var pull := clampf(gust.dot(r.root.global_basis.z),-2.,2.)
		r.stir = lerpf(r.stir,minf(1.,gust.length()*.48),minf(1.,dt*5.))
		r.drying = maxf(.0,r.drying-dt*r.stir*.044)
		r.curtain.rotation.x = PI*.5-.42*pull*r.vent+.055*sin(t*2.1+r.route)
		r.curtain.position.z = 1.956+sin(r.curtain.rotation.x-PI*.5)*.61
		r.curtain.position.y = 2.26-sin(r.curtain.rotation.x)*.62
		if r.wind_knot and r.wind_knot.visible:
			r.wind_knot.position = r.curtain.position+Vector3(.0,-.29,.074)
			r.wind_knot.rotation.z = (.11+.41*r.stir)*sin(t*3.2+r.route)*r.vent
			if not r.answered and not r.company.is_empty() and gust.length_squared()>.09 and hour-r.wind_date>.12:
				if wind.sample_at(r.wind_knot.global_position,false,true,true,true).length_squared()>.09:
					knot_stirred.emit(r,hour)
		var turn := -wind.exposed(r.leaf.global_position).dot(r.root.global_basis.x)
		var previous := r.page
		r.page = clampf(r.page+dt*(turn*1.7-.94*cos(r.page)),.0,PI)
		r.flutter = move_toward(r.flutter,.0,dt*1.27)
		if r.flutter<.28 and ((previous<PI*.5 and r.page>=PI*.5) or (previous>=PI*.5 and r.page<PI*.5)):
			r.flutter = 1.
			leaf_fell.emit(r.leaf.global_position)
			var axis := -r.root.global_basis.x*signf(r.page-previous)
			wind.emit_gust(r.leaf.global_position,axis-Vector3.UP*.32,1.17,.64)
		r.leaf.rotation.z = r.page+.047*r.stir*sin(t*15.)
		r.sun.visible = sun>.08
		r.sun.position.x = r.width*.53+.49*cos((day-6.)*.26)
		r.sun.scale.x = .46+sun*.43+.24*r.stir
		r.dust.visible = r.sun.visible or r.lamp.visible
		r.dust.rotation.y += dt*(.16+r.stir*2.4)
		r.dust.position.y = .95+.12*sin(t*1.6)+.16*r.stir+.28*r.flutter+.13*r.flick
		r.dust.position.x = lerpf(r.sun.position.x,r.desk.x,.64*r.flutter)+.12*pull
		r.sun.position.z = .83+.53*sin((day-12.)*.31)
		r.sun.rotation.y = (day-12.)*.116
		r.sun.scale.z = 1.+.63*(1.-sun)
		if r.cat:
			r.fish.visible = hour-r.cat_fed<.16
			var rest := Vector3(r.sun.position.x,.05,.91) if r.sun.visible and r.stir<.42 else Vector3(.53,.05,.34)
			rest = _follow_wool(r,rest,dt,hour)
			var moving := r.cat.position.distance_squared_to(rest)>.004
			r.cat.position = r.cat.position.move_toward(rest,dt*(.94 if r.pounce>.0 else .37))
			r.cat.position.y = .05+.076*sin(PI*minf(1.,r.batting/.43)) if r.batting>0. else .05+(.019*absf(sin(t*9.)) if moving else .0)
			var breeze := wind.exposed(r.whiskers.global_position)
			r.flick = maxf(move_toward(r.flick,.0,dt*1.63),clampf(.48*breeze.length()+r.flutter*.86,.0,1.))
			r.settled = move_toward(r.settled,1. if r.cat.position.distance_to(rest)<.16 and r.flick<.24 else .0,dt*.46)
			r.cat.scale.y = 1.+.036*sin(t*2.32)+.11*r.stir-.12*r.settled
			r.cat.rotation.z = .11*r.settled+.029*sin(t*.92)*r.settled
			var yaw := .26*r.settled+.13*r.flick*sin(6.*t)
			if r.fish.visible:
				var food := r.fish.position-r.cat.position
				yaw = atan2(food.x,food.z)+.69
				r.cat.rotation.z += .07*sin(t*8.)
			elif r.pounce>.0:
				var direction := r.wool.position-r.cat.position
				yaw = atan2(direction.x,direction.z)+.69
			r.cat.rotation.y = lerp_angle(r.cat.rotation.y,yaw,1.-exp(-dt*8.))
			var blink := smoothstep(.0,.09,absf(fposmod(t+r.route,3.6)-.14))
			r.eyes.scale.y = maxf(.05,blink*(1.-r.settled if r.pounce<=.0 else 1.))
			var reach := r.cat.to_local(r.wool.global_position)
			var swipe := sin(PI*r.batting/.43)
			for j in 2:
				var paw := r.paws[j]
				var hit := swipe if (reach.x<-.18)==(j==0) else .0
				paw.rotation.x = -1.64*hit+(.31*sin(t*12.+PI*j) if moving else .0)
				paw.position.y = .093+.045*hit
				paw.position.z = .107+.082*hit
			r.whiskers.rotation.y = .16*breeze.dot(r.root.global_basis.x)+.14*sin(19.*t)*r.flick
			for j in 2:
				r.ears[j].rotation.z = (.18+.44*r.flick*sin(t*12.+j))*(1. if j==0 else -1.)
			r.tail.rotation.y = .26*sin(t*.97)+r.stir*sin(t*5.)+.57*r.flick
		if _delay<=0.: _touch(r,hour)
	if _delay<=0.: _delay = .23


func snapshot(album: Array[PackedByteArray]) -> Array:
	var rows := []
	for r in rooms:
		rows.append([r.pantry,r.donors,r.soil,r.cover,r.imports,r.served,r.last,r.stocked,r.drying,r.warmth,r.page,r.seed,r.lineage,r.sprout,looms.remember(r.pattern,album),r.painted,r.saved_for,r.cook,r.dish,r.set_at,r.served_late,r.spoilt,r.portions,r.tea_for,r.brewer,r.poured,r.stores,r.pickers,r.fire,r.vent,r.wind_date,r.answered,r.remembered,r.washed,r.folded,[r.familiar,r.welcome,r.wool.position,r.roll,r.cat.position,r.pounce,r.batting,r.playmate,r.played,r.cushion,r.cat_fed,r.keeper] if r.cat else []])
	return rows


func restore(rows: Array,album: Array) -> void:
	reset()
	for i in mini(rows.size(),rooms.size()):
		var r := rooms[i]
		var row: Array = rows[i]
		r.pantry = row[0]
		r.donors = row[1]
		r.soil = row[2]
		r.cover = row[3]
		r.bloom = mini(4,int(r.cover*5.))
		r.imports = row[4]
		r.served = row[5]
		r.last = row[6]
		r.stocked = row[7]
		r.drying = row[8]
		r.warmth = row[9]
		if row.size()>22:
			r.saved_for = row[16]
			r.cook = row[17]
			r.dish = row[18]
			r.set_at = row[19]
			r.served_late = row[20]
			r.spoilt = row[21]
			r.portions = row[22]
		if row.size()>25:
			r.tea_for = row[23]
			r.brewer = row[24]
			r.poured = row[25]
		if row.size()>29:
			r.stores = row[26]
			r.pickers = row[27]
			r.fire = row[28]
			r.vent = row[29]
		if row.size()>30: r.wind_date = row[30]
		if row.size()>31: r.answered = row[31]
		r.remembered = row[32] if row.size()>32 else (r.wind_date if r.answered else -1000.)
		r.washed = row[33] if row.size()>33 else -1000.
		r.folding = .0
		r.folded = row[34] if row.size()>34 else true
		if r.cat and row.size()>35 and not row[35].is_empty():
			var pet: Array = row[35]
			r.familiar = pet[0]
			r.welcome = pet[1]
			r.wool.position = pet[2]
			r.roll = pet[3]
			r.cat.position = pet[4]
			r.pounce = pet[5]
			r.batting = pet[6]
			if pet.size()>9:
				r.playmate = pet[7]
				r.played = pet[8]
				r.cushion = pet[9]
			if pet.size()>11:
				r.cat_fed = pet[10]
				r.keeper = pet[11]
		r.page = row[10]
		r.seed = row[11]
		r.lineage = row[12]
		r.sprout = row[13]
		hang(r,looms.picture(row[14],album),row[15])
		tables._show(r)


func near_window(point: Vector3) -> bool:
	for r in rooms:
		if r.root.global_position.distance_squared_to(point)>36.: continue
		if r.peg().distance_squared_to(point)<3.61: return true
	return false


func inside(point: Vector3) -> bool:
	for r in rooms:
		if r.root.global_position.distance_squared_to(point)>54.: continue
		var local := r.root.to_local(point)
		if absf(local.x)<r.width and absf(local.z)<2.16 and local.y>=0. and local.y<r.root.get_parent().get_meta(&"height")+(2.36 if r.beds.size()>1 else .0): return true
	return false


func warm(point: Vector3) -> bool:
	for r in rooms:
		if (r.lamp.visible or r.warmth>.46) and point.distance_squared_to(r.lamp.global_position)<10.: return true
	return false
