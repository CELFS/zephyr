extends RefCounted

signal changed(key: String)
signal rustled(point: Vector3,dyes: Array[Color],quarter: int)

const Days := preload("days_out.gd")
const ControlWind := preload("res://systems/interaction/interaction_system.gd")
const Tables := preload("common_tables.gd")
const Trade := preload("river_trade.gd")
const Year := Tables.Year
const Kind := Tables.CRAFT
const Goods := [Kind.TEA,Kind.SALT,Kind.MILL,Kind.CLAY]
const Tags := ["FIRST_TEA","SEA_SALT","NEW_GRAIN","WINTER_CUPS"]
const Gatherings := [Vector2(5,11),Vector2(11,16),Vector2(16,20),Vector2(17,23)]
const Tints := [Color("80b96a"),Color("68bace"),Color("e1a13d"),Color("cc6244")]
const Hook := Vector3(0,2.64,1.53)
var delivered := PackedInt32Array([0,0,0,0])
var thanks := PackedInt32Array([0,0,0,0])
var pending := {}
var gifts := PackedInt32Array([-1,-1,-1,-1])
var pinned := -1:
	set(value):
		pinned = value
		cloth.pinned = -1
		cloth.request = -1
		if value<0: roads.pinned_route = -1
var shared := PackedInt32Array([0,0,0,0])
var round_trips := PackedInt32Array([0,0,0,0])
var carried := 0
var joined := 0
var latest := Vector2i(-1,-1)
var last_relay := Vector3i(-1,-1,-1)
var roads := preload("road_invitations.gd").new()
var cloth := preload("travelling_cloth.gd").new()
var _imports := {}
var _leads := {}
var _promised := {}
var _braids := {}
var _pairs := {}
var _paired_meshes := {}
var _request := -1
var _offer := -1
var _return_kind := -1
var _waiting := -1
var _diners := {}
var parcel: Trade.Belonging
var season := 0
var destination := -1
var last_day := -1
var last_table := -1
var _invited := -1
var _next_rustle := .0
var _nearby: Array[Vector2i] = []
var _packed := -1.
var _days: Days
var _control: ControlWind
var _trade: Trade
var _meshes: Array[Mesh] = []
var _charms: Dictionary[Vector2i,MeshInstance3D] = {}
var _hint := "FAIR_FIND"
var _wrap: Trade.Belonging
var _search := .0
var _tick := .0


func setup(days: Days,control: ControlWind,trade: Trade) -> void:
	_days = days
	_control = control
	_trade = trade
	days.tables.wrapped.connect(_packed_by_wind)
	days.tables.opened.connect(_opened)
	days.tables.supplied.connect(_supplied)
	days.served_here.connect(_served)
	days.tables.seasonal = _menu
	days.tables.gathering = _interest
	days.tables.partners = _partners
	days.tables.road_priority = _road_priority
	cloth.setup(days,_charms,Tints)
	cloth.changed.connect(changed.emit)
	cloth.unfolded.connect(rustled.emit)
	for i in Goods.size(): _meshes.append(_charm(i))


func reset() -> void:
	for node in _charms.values():
		node.hide()
		node.queue_free()
	_charms.clear()
	delivered.fill(0)
	thanks.fill(0)
	pending.clear()
	gifts.fill(-1)
	shared.fill(0)
	round_trips.fill(0)
	carried = 0
	joined = 0
	latest = Vector2i(-1,-1)
	last_relay = Vector3i(-1,-1,-1)
	roads.restore({})
	cloth.restore({})
	_imports.clear()
	_leads.clear()
	_promised.clear()
	_braids.clear()
	_pairs.clear()
	_request = -1
	_offer = -1
	_return_kind = -1
	_waiting = -1
	_diners.clear()
	pinned = -1
	parcel = null
	_wrap = null
	_packed = -1.
	_search = .0
	_tick = .0
	destination = -1
	last_day = -1
	last_table = -1
	_invited = -1
	_next_rustle = .0
	_nearby.clear()
	_hint = "FAIR_FIND"
	season = Year.quarter(_days._clock)


func snapshot() -> Dictionary:
	var key := str(parcel.batch.name,parcel.index) if parcel else ""
	return {"counts":delivered.duplicate(),"thanks":thanks.duplicate(),"pending":pending.duplicate(true),
		"day":last_day,"table":last_table,"invited":_invited,"season":season,"to":destination,
		"gifts":gifts.duplicate(),"pinned":pinned,"shared":shared.duplicate(),"diners":_diners.duplicate(true),
		"pairs":_pairs.duplicate(),"trips":round_trips.duplicate(),"request":_request,
		"carried":carried,"joined":joined,"latest":latest,"last_relay":last_relay,"imports":_imports.duplicate(true),
		"roads":roads.snapshot(),
		"cloth":cloth.snapshot(),
		"leads":_leads.duplicate(true),"promised":_promised.duplicate(),"braids":_braids.duplicate(),
		"offer":_offer,"return_kind":_return_kind,"waiting":_waiting,
		"item":key,"packed":_packed,"charms":_charms.keys()}


func restore(data: Dictionary) -> void:
	reset()
	if data.is_empty(): return
	delivered = data.counts.duplicate()
	thanks = data.thanks.duplicate()
	pending = data.pending.duplicate(true)
	last_day = data.day
	last_table = data.table
	_invited = data.invited
	season = data.season
	destination = data.to
	_packed = data.packed
	_pairs = data.get("pairs",{}).duplicate()
	carried = data.get("carried",0)
	joined = data.get("joined",0)
	latest = data.get("latest",Vector2i(-1,-1))
	last_relay = data.get("last_relay",Vector3i(-1,-1,-1))
	roads.restore(data.get("roads",{}))
	_imports = data.get("imports",{}).duplicate(true)
	_leads = data.get("leads",{}).duplicate(true)
	_promised = data.get("promised",{}).duplicate()
	_braids = data.get("braids",{}).duplicate()
	round_trips = data.get("trips",round_trips).duplicate()
	_request = data.get("request",-1)
	_offer = data.get("offer",-1)
	_return_kind = data.get("return_kind",-1)
	_waiting = data.get("waiting",-1)
	for key: Vector2i in data.charms: _hang(key.x,key.y)
	gifts = data.get("gifts",gifts).duplicate()
	pinned = data.get("pinned",-1)
	cloth.restore(data.get("cloth",{}))
	shared = data.get("shared",shared).duplicate()
	_diners = data.get("diners",{}).duplicate(true)
	if not data.item.is_empty():
		for item in _trade.goods:
			if str(item.batch.name,item.index)==data.item:
				parcel = item
				break


func _eligible(route: int,kind: int) -> bool:
	return route>=Tables.FIRST and _days.tables.places[route].local!=kind and not pending.has(route) and _days.tables.places[route].pantry[kind]<=2.9


func _partners(route: int,kind: int) -> bool:
	if route<Tables.FIRST: return false
	var q := Goods.find(kind)
	var key := Vector2i(route,q)
	if _pairs.has(key) or _braids.has(key) or roads.garlands.has(key): return true
	for braid: Vector2i in _braids:
		if braid.x==route and _braids[braid]==q: return true
	return false


func _road_priority(source: int,route: int,hour: float) -> float:
	var urge := roads.priority(source,route,hour)
	if cloth.new_stop(source,route): urge += .81 if cloth.calling(source,hour) else .28
	return urge


func _supplied(source: int,route: int,carrier: int,hour: float) -> void:
	carried += 1
	latest = Vector2i(source,route)
	var sent := _days.tables.places[source].sent
	var onward := roads.arrived(source,route,sent,hour)
	var reply := roads.returned(source,route,sent,hour)
	_imports[route] = [source,carrier,hour,onward]
	if reply:
		var traveller := _days.people[carrier]
		traveller.rhythm.know_wind(hour,"FAIR_REPLY")
		changed.emit("FAIR_REPLY")
	if onward: changed.emit("FAIR_FOUR_ARRIVED")
	elif not reply: changed.emit("FAIR_ROAD")
	cloth.receive(source,route,hour)


func _share_import(a: Days.Local,hour: float,clay: bool) -> void:
	var route := a.route
	var row: Array = _imports[route]
	var k: int = row[0]-Tables.FIRST
	if hour<row[2] or hour-row[2]>=Year.HOURS or _days.tables.places[route].donors[k]!=row[1]:
		_imports.erase(route)
		return
	if a.dish!=k and not (k==Kind.CLAY and clay): return
	_imports.erase(route)
	if a.id!=row[1]: a.rhythm.remember(row[1],hour)
	if row.size()>3 and row[3]:
		var key := Vector2i(route,Goods.find(k))
		roads.finish(key,row[0])
		_hang(route,key.y)
		a.rhythm.know_wind(hour,"FAIR_GARLAND")
		a.heart.smile = .95
		changed.emit("FAIR_GARLAND")
		if a.body.visible and a.body.position.distance_squared_to(_days._wind.player.position)<100.:
			_days.reply(a,"FAIR_GARLAND")
		return
	if pending.has(route) or _leads.has(route): return
	_leads[route] = [row[0],hour]
	changed.emit("FAIR_TRAIL")
	if a.body.visible and a.body.position.distance_squared_to(_days._wind.player.position)<100.:
		_days.reply(a,"FAIR_TRAIL")


func relay(route: int,kind: int,hour: float,before := -1.) -> bool:
	if not _leads.has(route) or not _eligible(route,kind): return false
	var row: Array = _leads[route]
	var stock := before if before>=.0 else _days.tables.places[route].pantry[kind]
	return hour>=row[1] and hour-row[1]<Year.HOURS*2 and row[0]!=Tables.FIRST+kind and stock<.74


func _choose(kind: int) -> int:
	if _request>=0 and _invited==floori(_days._clock/24.) and _eligible(_request,kind) and _days.tables.places[_request].pantry[kind]<.37:
		return _request
	var best := INF
	var choice := -1
	for route in range(Tables.FIRST,_days.tables.places.size()):
		if not _eligible(route,kind): continue
		var table := _days.tables.places[route]
		var distance := table.root.global_position.distance_to(_days.villages.yards[kind].worker)
		var need := table.pantry[kind]+distance*.0001+(.1 if route==last_table else .0)+(.16 if _partners(route,kind) else .0)
		if relay(route,kind,_days._clock): need -= 1.2
		if table.pantry[kind]<Tables.TABLE_COST and cloth.new_stop(Tables.FIRST+kind,route): need -= .22
		if need<best:
			best = need
			choice = route
	return choice


func next_relay() -> int:
	var hour := _days._clock
	if _leads.is_empty() or last_day==floori(hour/24.) or _return_kind>=0 or carrying_cloth(): return -1
	var kind: int = Goods[season]
	var route := destination if parcel else _choose(kind)
	return route if relay(route,kind,hour) else -1


func _can_return(hour: float) -> bool:
	return _offer>=Tables.FIRST and last_day==floori(hour/24.) and _eligible(Tables.FIRST+Goods[season],_offer-Tables.FIRST)


func _packed_by_wind(route: int,item: Trade.Belonging,hour: float) -> void:
	if parcel or not _control.active or item.piece.current!=_control.active: return
	var kind := item.piece.matter.provision
	if route!=Tables.FIRST+kind: return
	if route==cloth.request and cloth.calling(route,hour) and cloth.destination(route)>=0:
		cloth.freight = route
		destination = cloth.destination(route)
	elif last_day==floori(hour/24.):
		if route!=_offer or not _can_return(hour): return
		_return_kind = kind
		destination = Tables.FIRST+Goods[season]
	else:
		season = Year.quarter(hour)
		if kind!=Goods[season]: return
		destination = _choose(kind)
		if destination<0: return
		_return_kind = -1
		_offer = -1
		roads.origin = -1
		_waiting = -1
	parcel = item
	cloth.pack(route)
	pinned = -1
	_packed = item.piece.matter.packed_at
	_wrap = null
	_search = .0
	if cloth.freight>=0: changed.emit("FAIR_CLOTH_PACKED")
	else: changed.emit("FAIR_BACK" if _return_kind>=0 else "FAIR_PACKED")


func _opened(route: int,item: Trade.Belonging,hour: float,fresh: bool,before: float) -> void:
	if not parcel or item!=parcel or item.piece.matter.packed_at!=_packed: return
	parcel = null
	destination = -1
	_search = .0
	var back := _return_kind
	_return_kind = -1
	var from_cloth := cloth.freight
	cloth.freight = -1
	if not fresh:
		changed.emit("FAIR_MULCH")
		return
	if from_cloth>=0:
		cloth.receive(from_cloth,route,hour,true)
		return
	if back>=0:
		if route!=Tables.FIRST+Goods[season] or pending.has(route): return
		pending[route] = [season,hour,back,roads.origin]
		_offer = -1
		roads.origin = -1
		_waiting = route
		changed.emit("FAIR_HOME")
		cloth.receive(Tables.FIRST+back,route,hour,true)
		return
	if route<Tables.FIRST or route==Tables.FIRST+Goods[season] or pending.has(route): return
	last_day = floori(hour/24.)
	last_table = route
	_request = -1
	delivered[season] += 1
	if relay(route,Goods[season],hour,before):
		_promised[route] = _leads[route][0]
		_leads.erase(route)
	pending[route] = [season,hour]
	changed.emit("FAIR_"+Tags[season])
	cloth.receive(Tables.FIRST+Goods[season],route,hour,true)


func _preference(route: int,hour: float) -> int:
	if not pending.has(route): return -1
	var row: Array = pending[route]
	if hour<row[1] or hour-row[1]>=Year.HOURS: return -1
	return row[2] if row.size()>2 else Goods[row[0]]


func _in_window(q: int,hour: float) -> bool:
	var time := fposmod(hour,24.)
	return Year.quarter(hour)==q and time>=Gatherings[q].x and time<Gatherings[q].y


func _interest(route: int,hour: float) -> float:
	if _preference(route,hour)>=0:
		var order: Array = pending[route]
		return .62 if order.size()==2 and _in_window(order[0],hour) else .34
	if _invited_dish(route,hour)>=0: return .52
	if cloth.dish(route,hour)>=0 and _in_window(Year.quarter(hour),hour): return .48
	if not _diners.has(route): return .0
	var row: Array = _diners[route]
	if hour<row[2] or hour-row[2]>1. or not _in_window(row[1],hour): return .0
	var host := _days.people[row[0]]
	return .68 if host.dish>=0 and _days.tables.places[route].seats.has(host.id) else .0


func _invited_dish(route: int,hour: float) -> int:
	if not _imports.has(route): return -1
	var row: Array = _imports[route]
	if row.size()<4 or not row[3] or hour<row[2] or hour-row[2]>=Year.HOURS: return -1
	var kind: int = row[0]-Tables.FIRST
	return kind if _days.tables.places[route].donors[kind]==row[1] else -1


func _menu(route: int,hour: float) -> int:
	var kind := _preference(route,hour)
	if kind<0: kind = _invited_dish(route,hour)
	return kind if kind>=0 else cloth.dish(route,hour)


func _served(a: Days.Local,hour: float,used_clay: bool) -> void:
	var q := Year.quarter(hour)
	if cloth.meal(a,hour,used_clay,_in_window(q,hour)):
		changed.emit("FAIR_CLOTH_"+Tags[q])
		if cloth.seasons[q]==1 and not cloth.seasons.has(0): changed.emit("FAIR_CLOTH_YEAR")
	if _diners.has(a.route): _company(a,hour)
	if _imports.has(a.route): _share_import(a,hour,used_clay)
	var kind := _preference(a.route,hour)
	if kind<0 or (a.dish!=kind and not (kind==Kind.CLAY and used_clay)): return
	var quarter: int = pending[a.route][0]
	var returning: bool = pending[a.route].size()>2
	var first: int = pending[a.route][3] if pending[a.route].size()>3 else -1
	pending.erase(a.route)
	if returning:
		round_trips[quarter] += 1
		_pair(Tables.FIRST+kind,quarter)
		_pair(a.route,Goods.find(kind))
		a.rhythm.know_wind(hour,"FAIR_REUNION")
		a.heart.smile = .95
		if a.body.visible and _days._wind.player.position.distance_squared_to(a.body.position)<100.: _days.reply(a,"FAIR_REUNION")
		changed.emit("FAIR_PAIRED")
		if roads.invite(first,Tables.FIRST+kind,a.route,hour): changed.emit("FAIR_FOUR")
		return
	thanks[quarter] += 1
	var linked := _promised.has(a.route)
	if a.route==last_table and last_day==floori(hour/24.) and season==quarter:
		_offer = a.route
		roads.origin = _promised.get(a.route,-1)
		_search = .0
	if linked:
		joined += 1
		last_relay = Vector3i(_promised[a.route],a.route,Tables.FIRST+kind)
		_braids[Vector2i(a.route,quarter)] = Goods.find(_promised[a.route]-Tables.FIRST)
		_promised.erase(a.route)
	_hang(a.route,quarter)
	gifts[quarter] = a.route
	a.rhythm.know_wind(hour,"FAIR_REMEMBER")
	a.heart.smile = .95
	if a.body.visible and _days._wind.player.position.distance_squared_to(a.body.position)<100.:
		_days.reply(a,"FAIR_SEND_"+Tags[Goods.find(a.route-Tables.FIRST)] if _can_return(hour) and a.route==_offer else "FAIR_"+Tags[quarter])
	changed.emit("FAIR_GIFT")
	if linked:
		a.rhythm.know_wind(hour,"FAIR_BRAID")
		changed.emit("FAIR_BRAID")
	_diners[a.route] = [a.id,quarter,hour,linked]
	_company(a,hour)
	if thanks[quarter]==1 and not thanks.has(0): changed.emit("FAIR_YEAR")


func _company(a: Days.Local,hour: float) -> void:
	var row: Array = _diners[a.route]
	var first := _days.people[row[0]]
	var table := _days.tables.places[a.route]
	if hour<row[2] or hour-row[2]>1. or first.dish<0 or not table.seats.has(first.id):
		_diners.erase(a.route)
		return
	for id in table.seats:
		if id<0 or id==first.id: continue
		var guest := _days.people[id]
		if guest.dish<0 or guest.route!=a.route or guest.indoors: continue
		_diners.erase(a.route)
		shared[row[1]] += 1
		for diner: Days.Local in [first,guest]:
			var friend := first if diner==guest else guest
			diner.rhythm.remember(friend.id,hour)
			diner.lonely *= .65
			diner.heart.smile = .92
		changed.emit("FAIR_TOGETHER")
		var q: int = row[1]
		if _in_window(q,hour):
			for diner: Days.Local in [first,guest]:
				diner.rhythm.know_wind(hour,"FAIR_MEAL_"+Tags[q])
				diner.tired *= .8
			changed.emit("FAIR_MEAL_"+Tags[q])
			if row.size()>3 and row[3]:
				first.friends[guest.id] = minf(1.,first.friends.get(guest.id,.0)+.12)
				guest.friends[first.id] = minf(1.,guest.friends.get(first.id,.0)+.12)
				changed.emit("FAIR_FEAST_"+Tags[q])
			if table.root.global_position.distance_squared_to(_days._wind.player.position)<144.:
				var hues: Array[Color] = [Tints[q],Tables.Art.GOLD,Tables.PALETTE[table.local]]
				rustled.emit(_marker(a.route,q)+Vector3.DOWN*.34,hues,q)
		return


func _invite(hour: float) -> void:
	var day := floori(hour/24.)
	if parcel or last_day==day or _invited==day or _days._quiet>.0 or _days._homes._trade._porch._story.caption_time>.0: return
	var kind: int = Goods[season]
	for route in range(Tables.FIRST,_days.tables.places.size()):
		var t := _days.tables.places[route]
		if t.root.global_position.distance_squared_to(_days._wind.player.position)>49.: continue
		if t.pantry[kind]>=.37 or not _eligible(route,kind): continue
		for seat in t.seats:
			if seat<0: continue
			var diner := _days.people[seat]
			if diner.dish<0 or diner.indoors or not diner.body.visible or diner.social.quiet_until>hour: continue
			if diner.route!=route or diner.body.position.distance_squared_to(t.root.global_position)>6.25: continue
			_request = route
			_invited = day
			_days._say(diner,"FAIR_NEED_"+Tags[season])
			changed.emit("FAIR_REQUEST")
			return
	var yard := _days.villages.yards[kind]
	if yard.worker.distance_squared_to(_days._wind.player.position)>64. or _choose(kind)<0: return
	if yard.stock<.54 and _days.tables.places[Tables.FIRST+kind].pantry[kind]<1.45: return
	for id in yard.crew:
		if id<0: continue
		var a := _days.people[id]
		if a.action!=Days.Hobby.TEND or a.route!=Tables.FIRST+kind or a.freight or a.social.quiet_until>hour: continue
		if not a.body.visible or a.body.position.distance_squared_to(yard.worker)>1.2: continue
		_days._say(a,"FAIR_OFFER_"+Tags[season])
		_invited = day
		return


func _stir(key: Vector2i,p: Vector3,hour: float) -> void:
	var dyes: Array[Color] = [Tints[key.y],Tables.Art.GOLD,Color("fff1ca")]
	var q := key.y
	if roads.garlands.has(key):
		q = Year.quarter(hour)
		dyes.clear()
		for i in Tints.size(): dyes.append(Tints[(i+q)%Tints.size()])
		var timely := _in_window(q,hour)
		if timely and roads.answer(key,hour):
			changed.emit("FAIR_ECHO_"+Tags[q])
			if roads.visits[q]==1 and not roads.visits.has(0): changed.emit("FAIR_ALL_ECHOES")
		elif not timely and pinned>=0:
			rustled.emit(p,dyes,q)
			return
	elif _braids.has(key):
		dyes[1] = Tints[_braids[key]]
		dyes[2] = Tints[Goods.find(key.x-Tables.FIRST)]
	elif _pairs.has(key): dyes[2] = Tints[Goods.find(key.x-Tables.FIRST)]
	rustled.emit(p,dyes,q)
	pinned = -1


func advance(dt: float,hour: float) -> void:
	var wind := _days._wind
	if pinned<0 and wind.elapsed>=_next_rustle and not cloth.panels.is_empty():
		if cloth.advance(hour):
			_next_rustle = wind.elapsed+1.8
			if cloth.request>=0: _search = .0
	for key in _nearby:
		var node := _charms[key]
		node.rotation.x = -.14+.12*sin(wind.elapsed*2.6+key.y)
		if cloth.pinned>=0: continue
		if pinned>=0 and key!=Vector2i(guide_route(),pinned): continue
		if wind.elapsed<_next_rustle or wind.count<=wind.swirl_count: continue
		var p := node.to_global(Vector3.DOWN*.34)
		if p.distance_squared_to(wind.player.position)>36. or wind.sample_at(p,false,true,true,true).length_squared()<.16: continue
		_next_rustle = wind.elapsed+1.8
		_stir(key,p,hour)
	_tick -= dt
	if _tick>.0: return
	_tick = .32
	if _invited!=floori(hour/24.): _request = -1
	_nearby.clear()
	for key in _charms:
		if _charms[key].global_position.distance_squared_to(wind.player.position)<324.: _nearby.append(key)
	if parcel:
		var m := parcel.piece.matter
		var cargo: int = _return_kind if _return_kind>=0 else Goods[season]
		if cloth.freight>=0: cargo = cloth.freight-Tables.FIRST
		if parcel.piece.dormant or m.provision!=cargo or m.packed_at!=_packed or hour-_packed>=Year.HOURS:
			parcel = null
			destination = -1
			_return_kind = -1
			cloth.freight = -1
		elif cloth.freight>=0:
			destination = cloth.destination(cloth.freight,true)
		elif _return_kind>=0:
			var home: int = Tables.FIRST+Goods[season]
			destination = home if _eligible(home,cargo) else -1
		elif not _eligible(destination,cargo): destination = _choose(cargo)
	if not parcel and last_day!=floori(hour/24.) and season!=Year.quarter(hour):
		season = Year.quarter(hour)
		_search = .0
	if cloth.request>=0:
		if not cloth.calling(cloth.request,hour) or cloth.destination(cloth.request)<0:
			cloth.request = -1
			_search = .0
	if not carrying_cloth(): _invite(hour)
	if not _leads.is_empty():
		for route in _leads.keys():
			if hour-_leads[route][1]>=Year.HOURS*2: _leads.erase(route)
	if not pending.is_empty():
		for route in pending.keys():
			if hour-pending[route][1]>=Year.HOURS:
				pending.erase(route)
				_promised.erase(route)


func _available(item: Trade.Belonging,hour: float) -> bool:
	var p := item.piece
	if p.dormant or p.current or item.holder>=0 or p.matter.provision>=0 or hour-p.matter.shared_at<.47: return false
	return p.state==Trade.Parts.State.RESTING or (p.state==Trade.Parts.State.ATTACHED and p.carrier==item.home)


func _marker(route: int,quarter: int) -> Vector3:
	return _days.tables.places[route].root.to_global(Hook+Vector3.RIGHT*(quarter-1.5)*.4)


func carrying_cloth() -> bool:
	return cloth.request>=0 or cloth.freight>=0


func returning() -> bool:
	return _return_kind>=0 or (not parcel and _can_return(_days._clock))


func guide_route() -> int:
	if cloth.pinned>=0: return cloth.pinned
	if cloth.request>=0: return cloth.request
	if pinned>=0: return roads.pinned_route if roads.pinned_route>=0 else gifts[pinned]
	if parcel: return Tables.FIRST+Goods[season] if _return_kind>=0 else destination
	if last_day==floori(_days._clock/24.):
		if _waiting>=0: return _waiting
		return last_table
	return Tables.FIRST+Goods[season]


func target() -> Vector3:
	if cloth.pinned>=0:
		_hint = "FAIR_CLOTH_PUFF"
		return cloth.target()
	if pinned>=0:
		var route := guide_route()
		_hint = "FAIR_STIR" if roads.garlands.has(Vector2i(route,pinned)) else "FAIR_RUSTLE"
		return _marker(route,pinned)+Vector3.DOWN*.34
	var hour := _days._clock
	var kind: int = Goods[season]
	if parcel:
		if parcel.piece.current and parcel.piece.current!=_control.active:
			_hint = "FAIR_ANCHOR"
			return parcel.piece.pose.origin
		if parcel.piece.current!=_control.active or not _control.active:
			_hint = "FAIR_RECLAIM"
			return parcel.piece.pose.origin
		if destination<0:
			_hint = "FAIR_FULL"
			return Vector3.INF
		_hint = "FAIR_RELAY" if cloth.freight<0 and _return_kind<0 and relay(destination,kind,hour) else "FAIR_DROP"
		return _days.tables.places[destination].root.to_global(Vector3(0,.98,.18))
	var back := _can_return(hour)
	if cloth.request>=0:
		kind = cloth.request-Tables.FIRST
	elif back:
		kind = _offer-Tables.FIRST
	elif last_day==floori(hour/24.):
		var route := guide_route()
		if pending.has(route):
			_hint = "FAIR_SUPPER"
			return _days.tables.places[route].root.global_position+Vector3.UP
		_hint = "FAIR_TOMORROW"
		if route==_waiting: return _marker(route,Goods.find(last_table-Tables.FIRST))+Vector3.DOWN*.34
		return _marker(last_table,season)+Vector3.DOWN*.34
	if cloth.request<0 and not back and _choose(kind)<0:
		_hint = "FAIR_FULL"
		return Vector3.INF
	var source := Tables.FIRST+kind
	var yard := _days.villages.yards[kind]
	var t := _days.tables.places[source]
	var counter := yard.root.to_global(Vector3(0,1.08,3.14))
	if yard.stock<.54 and t.pantry[kind]<1.45:
		_hint = "FAIR_SHORT"
		return yard.rotor.global_position
	if _control.active:
		for part in _control._groups.get(_control.active,[]):
			if _trade.registry.has(part) and part.matter.provision<0:
				_hint = "FAIR_LOAD"
				return counter
		_hint = "FAIR_HANDS"
		return counter
	if _days._wind.elapsed>=_search or (_wrap and not _available(_wrap,hour)):
		_search = _days._wind.elapsed+1.
		_wrap = null
		var best := INF
		for item in _trade.goods:
			var d := counter.distance_squared_to(item.piece.pose.origin)
			if d<best and _available(item,hour):
				best = d
				_wrap = item
	_hint = "FAIR_RETURN_FIND" if back else "FAIR_FIND"
	if back and roads.origin>=0: _hint = "FAIR_FOUR_FIND"
	if cloth.request>=0: _hint = "FAIR_CLOTH_FIND"
	return _wrap.piece.pose.origin if _wrap else counter


func hint() -> String:
	return _hint


func _pair(route: int,quarter: int) -> void:
	var key := Vector2i(route,quarter)
	if _pairs.has(key): return
	_pairs[key] = true
	_hang(route,quarter)


func _hang(route: int,quarter: int) -> void:
	var key := Vector2i(route,quarter)
	var node := _charms[key] if _charms.has(key) else MeshInstance3D.new()
	if roads.garlands.has(key):
		var style := Vector3i(quarter,Goods.find(route-Tables.FIRST),Goods.size())
		if not _paired_meshes.has(style): _paired_meshes[style] = _charm(quarter,style.y,-1,true)
		node.mesh = _paired_meshes[style]
	elif _pairs.has(key) or _braids.has(key):
		var local := Goods.find(route-Tables.FIRST)
		var third: int = _braids.get(key,-1)
		var style := Vector3i(quarter,local,third)
		if not _paired_meshes.has(style): _paired_meshes[style] = _charm(quarter,local,third)
		node.mesh = _paired_meshes[style]
	else:
		node.mesh = _meshes[quarter]
	if _charms.has(key): return
	node.visibility_range_end = 28.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Hook+Vector3.RIGHT*(quarter-1.5)*.4
	_days.tables.places[route].root.add_child(node)
	_charms[key] = node


func _charm(q: int,partner := -1,third := -1,garland := false) -> Mesh:
	var s := Tables.Shape.new()
	var dye: Color = Tints[q]
	var brass := Tables.Art.GOLD
	var p := Vector3.DOWN*.34
	s.rod(Vector3.ZERO,p,.009,Tables.Art.TWINE)
	s.oval(p+Vector3.UP*.14,Vector3.ONE*.037,brass,.0,5)
	if partner>=0:
		var knot := p+Vector3(0,.23,.02)
		for side: float in [-1.,1.]:
			var silk: Color = Tints[partner if side<0 else q]
			var edge := knot+Vector3(side*.13,.034,.0)
			s.triangle(knot,edge,edge+Vector3.DOWN*.07,silk)
			s.rod(knot,knot+Vector3(side*.087,-.105,.025),.014,silk,.58,4)
		s.oval(knot,Vector3.ONE*.03,brass,.0,5)
		if third>=0:
			var hem := p+Vector3.DOWN*.22
			for j in 3:
				var tip := hem+Vector3((j-1)*.061,-.11,.02)
				s.rod(hem,tip,.012,Tints[[partner,third,q][j]],.6,4)
				s.oval(tip,Vector3(.024,.036,.024),Tints[third],.0,5)
	s.oval(p+Vector3.DOWN*.16,Vector3(.025,.06,.025),dye,.0,5)
	if garland:
		for j in 16:
			var edge := Vector3.UP.rotated(Vector3.BACK,j*TAU/16.)
			var end := edge.rotated(Vector3.BACK,TAU/16.)
			s.rod(p+edge*.175,p+end*.175,.009,brass,1.,4)
			if j%4==2:
				var silk: Color = Tints[j>>2]
				var tail := p+edge*.249
				s.triangle(p+edge*.17,p+end*.171,tail,silk)
				s.oval(tail,Vector3.ONE*.018,silk.lightened(.21),.0,5)
	match Goods[q]:
		Kind.TEA:
			for side: float in [-1.,1.]:
				s.quad(p+Vector3.DOWN*.06,p+Vector3(.03*side,.06,0),p+Vector3(.14*side,.1,0),p+Vector3(.09*side,-.03,.02),dye)
		Kind.SALT:
			for j in 6:
				var ray := Vector3.UP.rotated(Vector3.BACK,j*TAU/6.)
				s.triangle(p,p+ray*.144,p+ray.rotated(Vector3.BACK,.54)*.084,dye)
		Kind.MILL:
			for j in 4:
				for side: float in [-1.,1.]:
					s.oval(p+Vector3(.043*side,j*.055-.084,.0),Vector3(.032,.045,.025),dye,.0,5)
		Kind.CLAY:
			s.rod(p+Vector3.DOWN*.095,p+Vector3.UP*.04,.065,dye,1.68,9)
			s.rod(p+Vector3.UP*.04,p+Vector3.UP*.11,.11,brass,.54,9)
	return s.finish()
