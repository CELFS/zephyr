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
const Tints := [Color("80b96a"),Color("68bace"),Color("e1a13d"),Color("cc6244")]
const Hook := Vector3(0,2.64,1.53)
var delivered := PackedInt32Array([0,0,0,0])
var thanks := PackedInt32Array([0,0,0,0])
var pending := {}
var gifts := PackedInt32Array([-1,-1,-1,-1])
var pinned := -1
var shared := PackedInt32Array([0,0,0,0])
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
	days.served_here.connect(_served)
	days.tables.seasonal = _preference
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
	for key: Vector2i in data.charms: _hang(key.x,key.y)
	gifts = data.get("gifts",gifts).duplicate()
	pinned = data.get("pinned",-1)
	shared = data.get("shared",shared).duplicate()
	_diners = data.get("diners",{}).duplicate(true)
	if not data.item.is_empty():
		for item in _trade.goods:
			if str(item.batch.name,item.index)==data.item:
				parcel = item
				break


func _eligible(route: int,kind: int) -> bool:
	return route>=Tables.FIRST and _days.tables.places[route].local!=kind and not pending.has(route) and _days.tables.places[route].pantry[kind]<=2.9


func _choose(kind: int) -> int:
	var best := INF
	var choice := -1
	for route in range(Tables.FIRST,_days.tables.places.size()):
		if not _eligible(route,kind): continue
		var table := _days.tables.places[route]
		var distance := table.root.global_position.distance_to(_days.villages.yards[kind].worker)
		var need := table.pantry[kind]+distance*.0001+(.1 if route==last_table else .0)
		if need<best:
			best = need
			choice = route
	return choice


func _packed_by_wind(route: int,item: Trade.Belonging,hour: float) -> void:
	if parcel or last_day==floori(hour/24.) or not _control.active or item.piece.current!=_control.active: return
	season = Year.quarter(hour)
	var kind: int = Goods[season]
	if route!=Tables.FIRST+kind or item.piece.matter.provision!=kind: return
	destination = _choose(kind)
	if destination<0: return
	parcel = item
	pinned = -1
	_packed = item.piece.matter.packed_at
	_wrap = null
	_search = .0
	changed.emit("FAIR_PACKED")


func _opened(route: int,item: Trade.Belonging,hour: float,fresh: bool) -> void:
	if not parcel or item!=parcel or item.piece.matter.packed_at!=_packed: return
	parcel = null
	destination = -1
	_search = .0
	if not fresh:
		changed.emit("FAIR_MULCH")
		return
	if route<Tables.FIRST or route==Tables.FIRST+Goods[season] or pending.has(route): return
	last_day = floori(hour/24.)
	last_table = route
	delivered[season] += 1
	pending[route] = [season,hour]
	changed.emit("FAIR_"+Tags[season])


func _preference(route: int,hour: float) -> int:
	if not pending.has(route): return -1
	var row: Array = pending[route]
	if hour<row[1] or hour-row[1]>=Year.HOURS: return -1
	return Goods[row[0]]


func _served(a: Days.Local,hour: float,used_clay: bool) -> void:
	if _diners.has(a.route): _company(a,hour)
	var kind := _preference(a.route,hour)
	if kind<0 or (a.dish!=kind and not (kind==Kind.CLAY and used_clay)): return
	var quarter: int = pending[a.route][0]
	pending.erase(a.route)
	thanks[quarter] += 1
	_hang(a.route,quarter)
	gifts[quarter] = a.route
	a.rhythm.know_wind(hour,"FAIR_REMEMBER")
	a.heart.smile = .95
	if a.body.visible and _days._wind.player.position.distance_squared_to(a.body.position)<100.:
		_days.reply(a,"FAIR_"+Tags[quarter])
	changed.emit("FAIR_GIFT")
	_diners[a.route] = [a.id,quarter,hour]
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
		return


func _invite(hour: float) -> void:
	var day := floori(hour/24.)
	if parcel or last_day==day or _invited==day or _days._quiet>.0 or _days._homes._trade._porch._story.caption_time>.0: return
	var kind: int = Goods[season]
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


func advance(dt: float,hour: float) -> void:
	var wind := _days._wind
	for key in _nearby:
		var node := _charms[key]
		node.rotation.x = -.14+.12*sin(wind.elapsed*2.6+key.y)
		if pinned>=0 and key!=Vector2i(gifts[pinned],pinned): continue
		if wind.elapsed<_next_rustle or wind.count<=wind.swirl_count: continue
		var p := node.to_global(Vector3.DOWN*.34)
		if p.distance_squared_to(wind.player.position)>36. or wind.sample_at(p,false,true,true,true).length_squared()<.16: continue
		_next_rustle = wind.elapsed+1.8
		var dyes: Array[Color] = [Tints[key.y],Tables.Art.GOLD,Color("fff1ca")]
		rustled.emit(p,dyes,key.y)
		pinned = -1
	_tick -= dt
	if _tick>.0: return
	_tick = .32
	_nearby.clear()
	for key in _charms:
		if _charms[key].global_position.distance_squared_to(wind.player.position)<324.: _nearby.append(key)
	if parcel:
		var m := parcel.piece.matter
		if parcel.piece.dormant or m.provision!=Goods[season] or m.packed_at!=_packed or hour-_packed>=Year.HOURS:
			parcel = null
			destination = -1
		elif not _eligible(destination,Goods[season]): destination = _choose(Goods[season])
	if not parcel and last_day!=floori(hour/24.) and season!=Year.quarter(hour):
		season = Year.quarter(hour)
		_search = .0
	_invite(hour)
	if not pending.is_empty():
		for route in pending.keys():
			if hour-pending[route][1]>=Year.HOURS: pending.erase(route)


func _available(item: Trade.Belonging,hour: float) -> bool:
	var p := item.piece
	if p.dormant or p.current or item.holder>=0 or p.matter.provision>=0 or hour-p.matter.shared_at<.47: return false
	return p.state==Trade.Parts.State.RESTING or (p.state==Trade.Parts.State.ATTACHED and p.carrier==item.home)


func _marker(route: int,quarter: int) -> Vector3:
	return _days.tables.places[route].root.to_global(Hook+Vector3.RIGHT*(quarter-1.5)*.4)


func target() -> Vector3:
	if pinned>=0:
		_hint = "FAIR_RUSTLE"
		return _marker(gifts[pinned],pinned)+Vector3.DOWN*.34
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
		_hint = "FAIR_DROP"
		return _days.tables.places[destination].root.to_global(Vector3(0,.98,.18))
	if last_day==floori(hour/24.):
		if pending.has(last_table):
			_hint = "FAIR_SUPPER"
			return _days.tables.places[last_table].root.global_position+Vector3.UP
		_hint = "FAIR_TOMORROW"
		return _marker(last_table,season)+Vector3.DOWN*.34
	if _choose(kind)<0:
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
	_hint = "FAIR_FIND"
	return _wrap.piece.pose.origin if _wrap else counter


func hint() -> String:
	return _hint


func _hang(route: int,quarter: int) -> void:
	var key := Vector2i(route,quarter)
	if _charms.has(key): return
	var node := MeshInstance3D.new()
	node.mesh = _meshes[quarter]
	node.visibility_range_end = 28.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Hook+Vector3.RIGHT*(quarter-1.5)*.4
	_days.tables.places[route].root.add_child(node)
	_charms[key] = node


func _charm(q: int) -> Mesh:
	var s := Tables.Shape.new()
	var dye: Color = Tints[q]
	var brass := Tables.Art.GOLD
	var p := Vector3.DOWN*.34
	s.rod(Vector3.ZERO,p,.009,Tables.Art.TWINE)
	s.oval(p+Vector3.UP*.14,Vector3.ONE*.037,brass,.0,5)
	s.oval(p+Vector3.DOWN*.16,Vector3(.025,.06,.025),dye,.0,5)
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
