extends Node3D

const Trade := preload("river_trade.gd")
const Resident := preload("resident.gd")
const Art := preload("garden_craft.gd")
const Exchange := preload("seed_exchange.gd")
const Country := preload("../flight/hill_country.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Flow := preload("res://systems/wind/holding_current.gd")
const DRY_SLOT := Vector3(.575,.443,.0)
const START := Trade.CHILD+1
enum Action { IDLE, TEND, DRINK, COOL, DRY, SHARE, PLANT, REFILL, WATCH, REST, RETURN, AIR, SHELTER, SET_OUT, MEND, RINSE, CHAT }
const VOICES := ["POT","WATER","BREEZY","WASH","LETTER","SOWING","HARVEST","LOOK","BREAK","BACK_HOME","AIR","SHELTER","SET_OUT","MEND","RINSE","CHAT"]

class Local:
	var id: int
	var body: Resident
	var bed: Exchange.Bed
	var handle := Node3D.new()
	var stop := Vector3.ZERO
	var wish := Vector4.ZERO
	var fatigue := 0.
	var trust: Dictionary[int,int] = {}
	var letters: Dictionary[int,Vector4] = {}
	var last_from := -1
	var last_to := -1
	var next := 0.
	var available := -99
	var action := Action.IDLE
	var item: Trade.Belonging
	var aim := Vector3.ZERO
	var target := -1
	var goal := Vector3.ZERO
	var original := Vector3.ZERO
	var taking := false
	var elapsed := 0.
	var seen: WeakRef
	var drying: WeakRef
	var familiar: Dictionary[int,int] = {}
	var passing := 0
	var outing := -1
	var invited := -20.
	var visitor := -1
	var encounters: Dictionary[int,int] = {}
	var sight := Vector3.ZERO
	var greeting := 0.
	var away := 0.
	var preferred := 0
	var visits := 0
	var print: MeshInstance3D
	var design := PackedByteArray()
	var shade := 0.

var exchange := Exchange.new()
var loft := preload("loft.gd").new()
var people: Array[Local] = []
var _trade: Trade
var _now := 0.
var _away := false
var _quiet := 0.
var _child_rest := 0.
var _child_seen: WeakRef
var _child_interest := 0.
var _last_tick := 0.
var _next_round := 0.
var _riverside := PackedFloat64Array()
var _vacancies: Dictionary[Node3D,Vector3] = {}
var _requests: Dictionary[int,Vector4] = {}


func setup(trade: Trade,soil: Callable,colonise: Callable) -> void:
	_trade = trade
	var porch := trade._porch
	var story := porch._story
	var village := story._home.village
	add_child(exchange)
	exchange.setup(trade,soil,colonise)
	# Each shelf faces the edge of an existing walkable surface.
	_add(porch._elder,Vector3(3.52,.05,6.37),Trade.Use.WARM)
	_add(village.weaver,Vector3(-1.26,.025,3.26),Trade.Use.SOW)
	_add(village.sorter,Vector3(-.83,.025,2.52),Trade.Use.COOL)
	_add(story._millwright,Country.RIDGE+Vector3(-.65,.02,5.74),Trade.Use.DRINK)
	_add(story._pilot,Country.PORT+Vector3(1.04,.02,4.97),Trade.Use.COOL)
	_add(story._keeper,Country.LIGHT+Vector3(-.79,.02,6.27),Trade.Use.WARM)
	exchange.stock()
	var shelves: Array[Node3D] = []
	for a in people:
		shelves.append(a.bed.stand)
	trade.stock_crafts(shelves,Exchange.POCKETS)
	add_child(loft)
	loft.setup(trade,people.size()+trade._stalls.size())
	_riverside.resize(trade._stalls.size())
	loft.delivered.connect(_receive)
	trade.interval.connect(_tick)


func _add(person: Resident,at: Vector3,preference: int) -> void:
	var local := Local.new()
	local.id = people.size()
	people.append(local)
	local.body = person
	local.stop = at-Vector3.BACK*.67
	local.preferred = preference
	var parent := person.get_parent() as Node3D
	local.bed = exchange.build(parent.global_transform*Transform3D(Basis.IDENTITY,at))
	add_child(local.handle)
	local.print = _trade._porch._story._home._cloth(local.bed.stand,Vector3(.1,.582,-.341),Vector2(.57,.314))
	local.print.visibility_range_end = 45.
	person.leisure = _occupy.bind(local)


func reset() -> void:
	_vacancies.clear()
	_now = _trade._now
	_last_tick = _now
	_quiet = 0.
	_child_rest = 0.
	_child_interest = 0.
	_child_seen = null
	loft.reset()
	_requests.clear()
	_next_round = _now+.28
	_riverside.fill(_now+.61)
	exchange.reset()
	for a in people:
		a.fatigue = .16
		a.wish = Vector4(.31,.45,.51,.28)
		a.wish[a.preferred] = .78
		a.trust.clear()
		a.letters.clear()
		a.last_from = -1
		a.last_to = -1
		a.next = _now+.032+a.id*.027
		a.available = -99
		a.seen = null
		a.familiar.clear()
		a.encounters.clear()
		a.invited = -20.
		a.outing = -1
		a.visitor = -1
		a.passing = 0
		a.greeting = 0.
		a.away = 0.
		a.visits = 0
		a.shade = 0.
		a.design = PackedByteArray()
		a.print.hide()
		_clear(a)


func _clear(a: Local) -> void:
	a.item = null
	a.drying = null
	a.action = Action.IDLE
	a.taking = false
	a.elapsed = 0.
	a.target = -1


func _talk(a: Local,key: String,note := "") -> void:
	if _away or a.body.global_position.distance_squared_to(_trade._wind.player.position)>82.:
		return
	var story := _trade._porch._story
	if not note.is_empty():
		story.remember(note)
	if story.caption_time<=0. and _quiet<=0.:
		story.say(a.body,"NEIGHBOUR_"+key)
		_quiet = 7.


func _receive(sender: int,to: int,item: Trade.Belonging) -> void:
	if to>=people.size():
		return
	var a := people[to]
	a.trust[sender] = mini(12,a.trust.get(sender,0)+1)
	a.last_from = sender
	if sender<people.size() and sender in _requests:
		a.letters[sender] = _requests[sender]
	a.next = minf(a.next,_now+.038)
	if not item.design.is_empty():
		a.design = item.design
		_trade._porch._story._home._show(a.print,a.design)
	var source := sender-people.size() if sender>=people.size() else START+sender
	if source in item.known and START+to not in item.known:
		item.known.append(START+to)
	if sender>=people.size():
		_talk(a,"QUAY","RIVER_MAIL")
	else:
		_talk(a,"AGAIN" if a.trust[sender]>1 else "GIFT","WINDOW_POST")


# A boat can leave a small piece on the same boards where a bird collects it.
func _riverside_post() -> void:
	if _now<_next_round:
		return
	_next_round = _now+.16
	for item in _trade.goods:
		if item.batch.name not in Trade.Matter.POST:
			continue
		var p := item.piece
		if p.current or not p.placed or p.state!=Parts.State.RESTING or item.holder>=0 or _now-item.since<.53:
			continue
		var dock := _trade._nearest(p.pose.origin)
		if dock<0 or _now<_riverside[dock] or loft.flights[people.size()+dock].item:
			continue
		if item.owner==dock and dock in item.known:
			continue
		var best := .55
		var recipient := -1
		var target := Vector3.INF
		for a in people:
			var score := .61 if item.use==a.preferred else .29
			if Exchange.POCKETS[a.id]==dock:
				score += .46
			if item.owner==a.id+START and dock in item.known:
				score += .88
			if score<=best:
				continue
			var position_on_shelf := _space(a.bed.stand,item)
			if position_on_shelf.is_finite():
				best = score
				recipient = a.id
				target = position_on_shelf
		if recipient>=0:
			loft.launch(people.size()+dock,recipient,item,target,_now)
			_vacancies.clear()
			_riverside[dock] = _now+3.4


func _address(a: Local,item: Trade.Belonging) -> int:
	var best := .0
	var destination := -1
	if loft.flights[a.id].item:
		return -1
	for b in people:
		if b==a:
			continue
		# A distant neighbour only knows the last request that reached this shelf.
		var weight := .42 if item.use==b.preferred else .23
		if item.piece.matter.fibre>.24 and b.preferred==Trade.Use.WARM:
			weight += .46
		if item.piece.matter.pollen>=0 and b.preferred==Trade.Use.SOW:
			weight += .41
		if a.letters.has(b.id):
			weight += a.letters[b.id][item.use]*.66
		weight += .11*mini(4,a.trust.get(b.id,0))
		if b.id==a.last_from:
			weight += .41
		if b.id==a.last_to:
			weight -= .53
		if not a.trust.has(b.id):
			weight += .32
		if item.owner==START+b.id and START+a.id in item.known:
			weight += 3.
		if weight>best and _space(b.bed.stand,item).is_finite():
			best = weight
			destination = b.id
	return destination


func _space(stand: Node3D,item: Trade.Belonging) -> Vector3:
	# A distant sender cannot occupy a destination slot. Reuse the first free
	# place within this decision tick until a delivery changes the reservations.
	var remote := item.piece.pose.origin.distance_squared_to(stand.global_position)>3.
	if remote and _vacancies.has(stand):
		return _vacancies[stand]
	var spots := PackedVector3Array()
	for offset: Vector3 in [Vector3(.749,.819,.174),Vector3(.286,.819,.174),Vector3(-.176,.819,.174),Vector3(.749,.819,-.174),Exchange.RAIL]:
		spots.append(stand.to_global(offset))
	var taken := 0
	for other in _trade.goods:
		if other==item or other.piece.dormant:
			continue
		var p := other.piece.pose.origin
		if p.distance_squared_to(stand.global_position)>3.:
			continue
		for j in spots.size():
			if spots[j].distance_squared_to(p)<.112:
				taken |= 1<<j
	for flight in loft.flights:
		if flight.item and flight.item!=item:
			for j in spots.size():
				if spots[j].distance_squared_to(flight.end)<.112:
					taken |= 1<<j
	var result := Vector3.INF
	for j in spots.size():
		if not (taken & (1<<j)):
			result = spots[j]
			break
	if remote:
		_vacancies[stand] = result
	return result


func _recognise(a: Local,seconds: float) -> void:
	a.greeting = maxf(0.,a.greeting-seconds)
	var nearest := 23.
	var visitor: Flow
	for flow in _trade._wind.currents:
		if not flow.breath.alive or flow.releasing:
			continue
		var gap := flow.center.distance_squared_to(a.body.global_position+Vector3.UP)
		if gap<nearest:
			nearest = gap
			visitor = flow
	if not visitor:
		a.away += seconds
		if a.away>4.:
			a.passing = 0
		return
	a.away = 0.
	var id := visitor.breath.identity
	if a.passing==id:
		return
	a.passing = id
	var related := a.familiar.has(visitor.breath.twin)
	if a.familiar.has(id) or related:
		a.greeting = 2.66
		a.fatigue *= .64
		if a.action==Action.IDLE:
			a.aim = visitor.center
			_talk(a,"KIN" if not a.familiar.has(id) else "FAMILIAR","REMEMBER_AIR")
	if not a.familiar.has(id) and a.familiar.size()>=12:
		a.familiar.erase(a.familiar.keys()[0])
	a.familiar[id] = mini(12,a.familiar.get(id,0)+1)


func covered(p: Vector3) -> bool:
	for a in people:
		if a.bed.stand.global_position.distance_squared_to(p)<3.:
			var q := a.bed.stand.to_local(p)
			if absf(q.x)<.86 and absf(q.z)<.31 and q.y>.36 and q.y<.714:
				return true
	return false


func _drying_wind(a: Local) -> Flow:
	var best := .0
	var choice: Flow
	for flow in _trade._wind.currents:
		var air := flow.breath
		if not air.alive or flow.releasing or air.water>.33 or not a.familiar.has(air.identity):
			continue
		var gap := flow.center.distance_to(a.body.global_position+Vector3.UP*1.25)
		var score := (air.warmth+air.strength*.43-air.water)*(1.-gap/2.9)
		if gap<2.9 and score>best:
			choice = flow
			best = score
	return choice


func _decide(a: Local) -> void:
	var bed := a.bed
	var best := .38
	var action := Action.IDLE
	var pick: Trade.Belonging
	var rain := _trade._wind.climate.rainfall(bed.stand.global_position) if not _away else .0
	var breeze := _drying_wind(a) if not _away and rain<.05 else null
	var refuge := bed.stand.to_global(DRY_SLOT)
	var to := -1
	a.aim = bed.crown.global_position
	if a.fatigue>.74:
		best = a.fatigue
		action = Action.REST
	if not _away and a.visitor>=0 and _now-a.invited<.084:
		var interest := .77+.12*mini(4,a.encounters.get(a.visitor,0))
		if interest>best:
			best = interest
			action = Action.CHAT
	if bed.water<.27 and .97-bed.water>best:
		best = .97-bed.water
		action = Action.TEND
	if not _away:
		for flow in _trade._wind.currents:
			if not flow.anchored or flow.releasing or flow.center.distance_squared_to(a.aim)>42.:
				continue
			if not a.seen or a.seen.get_ref()!=flow:
				a.aim = flow.center
				a.seen = weakref(flow)
				best = 1.26
				action = Action.WATCH
				break
	for item in _trade.goods:
		var piece := item.piece
		if piece.dormant or piece.current or piece.state!=Parts.State.RESTING or item.holder>=0 or item.afloat:
			continue
		if piece.pose.origin.distance_squared_to(bed.stand.global_position)>4.2:
			continue
		var local := bed.stand.to_local(piece.pose.origin)
		if absf(local.x)>1.31 or absf(local.z)>.71 or local.y<-.08 or local.y>1.36:
			continue
		if _now-item.since<.06:
			continue
		var score := a.wish[item.use]
		var act := Action.IDLE
		var target := -1
		var personal := START+a.id in item.known and item.owner!=START+a.id and item.owner>=0
		var sendable := item.batch.name in Trade.Matter.POST
		if sendable and piece.pose.origin.distance_squared_to(refuge)<.039:
			if rain>.035 or not _space(bed.stand,item).is_finite():
				continue
			act = Action.SET_OUT
			score += .81+minf(.65,(_now-item.since)*.49)
		elif sendable and rain>.087:
			if not loft.available(refuge,item):
				continue
			act = Action.SHELTER
			score += 1.19
		elif piece.matter.salt>.27 and bed.water>.45 and item.wet<.32:
			act = Action.RINSE
			score += .73+piece.matter.salt*.29
		elif piece.matter.fibre>.24 and item.wet<.19 and piece.matter.flex>.22:
			act = Action.MEND
			score += .45+piece.matter.fibre+(.37 if a.preferred==Trade.Use.WARM else .0)
		elif personal and item.owner<Trade.CHILD and sendable and not loft.flights[a.id].item:
			target = people.size()+item.origin
			act = Action.RETURN
			score = 1.18
		elif item.use==Trade.Use.SOW and not bed.bloom and bed.mother<0:
			act = Action.PLANT
			score += .66
		elif breeze and item.wet>.19 and item.use==Trade.Use.WARM and bed.water>.33:
			act = Action.AIR
			score += .78+breeze.breath.warmth*.32
		elif item.wet>.31:
			act = Action.DRY
			score += .44
		elif sendable and (bed.age>10. or item.use==Trade.Use.WARM or bed.mother>=0):
			target = _address(a,item)
			if target>=0:
				act = Action.SHARE
				score = .71+minf(.49,(_now-item.since)*.24)
		elif item.use==Trade.Use.DRINK and score>.58:
			act = Action.DRINK
		elif item.use==Trade.Use.COOL and score>.51:
			act = Action.COOL
		elif item.use==Trade.Use.SOW and bed.bloom and score>.65:
			act = Action.REFILL
		if act!=Action.IDLE and score>best:
			action = act
			best = score
			pick = item
			to = target
	if action==Action.IDLE:
		a.next = _now+.07
		return
	a.item = pick
	if action==Action.CHAT:
		a.aim = a.sight
	a.action = action
	if action==Action.SHELTER:
		a.goal = refuge
	elif action==Action.SET_OUT:
		a.goal = _space(bed.stand,pick)
	if action==Action.AIR:
		a.drying = weakref(breeze)
	a.target = to
	if pick:
		a.aim = pick.piece.pose.origin
		a.original = a.aim
	if to>=0:
		var stand := people[to].bed.stand if to<people.size() else _trade._stalls[to-people.size()]
		a.goal = _space(stand,pick) if to<people.size() else stand.to_global(Vector3(-.34,.436,-.63))
		if not a.goal.is_finite() or not loft.available(a.goal,pick):
			_clear(a)
			a.next = _now+.3


func _begin(a: Local) -> void:
	if a.item:
		var p := a.item.piece
		a.taking = true
		a.handle.global_position = p.pose.origin
		p.carrier = a.handle
		p.attachment = Transform3D.IDENTITY
		p.state = Parts.State.ATTACHED
		p.placed = false
		p.velocity = Vector3.ZERO
		a.item.remember(START+a.id)
		p.matter.add(&"TAKEN",p.pose.origin,_now,START+a.id)
		if a.item.owner>=0 and START+a.id not in a.item.known:
			if a.item.origin==Exchange.POCKETS[a.id] or a.item.owner==START+a.id:
				a.item.known.append(START+a.id)
	a.elapsed = .001
	_talk(a,VOICES[a.action-1],"WATCHING_WIND" if a.action==Action.WATCH else "")


func _valid(a: Local) -> bool:
	if not a.item:
		return true
	var p := a.item.piece
	if p.current or p.dormant or a.item.holder>=0:
		return false
	if a.taking:
		return p.state==Parts.State.ATTACHED and p.carrier==a.handle
	return p.state==Parts.State.RESTING and p.pose.origin.distance_squared_to(a.original)<.16


func _put(a: Local) -> void:
	var p := a.item.piece
	p.pose = Transform3D(Basis(Vector3.UP,p.phase),a.original)
	p.state = Parts.State.RESTING
	p.placed = absf(a.bed.stand.to_local(a.original).y-.819)<.11 or covered(a.original)
	p.age = 0.
	a.item.since = _now


func _end(a: Local) -> void:
	_vacancies.clear()
	var gift := a.item
	var bed := a.bed
	if a.target>=0 and a.target<people.size() and not loft.available(a.goal,gift):
		a.goal = _space(people[a.target].bed.stand,gift)
	if a.target>=0 and (not a.goal.is_finite() or not loft.available(a.goal,gift)):
		_put(a)
		_clear(a)
		a.next = _now+.13
		return
	a.visits += 1
	if gift and a.action not in [Action.AIR,Action.SHELTER,Action.SET_OUT,Action.MEND,Action.RINSE]:
		a.wish[gift.use] = .06
	match a.action:
		Action.SHELTER,Action.SET_OUT:
			if loft.available(a.goal,gift):
				a.original = a.goal
				gift.piece.matter.add(&"COVER" if a.action==Action.SHELTER else &"OUT",a.goal,_now,START+a.id)
				if a.action==Action.SHELTER and not _away and a.body.global_position.distance_squared_to(_trade._wind.player.position)<81.:
					_trade._porch._story.remember("UNDER_SHELF")
		Action.CHAT:
			a.fatigue *= .64
			a.invited = -20.
			a.shade = maxf(a.shade,.44)
		Action.MEND:
			var material := gift.piece.matter
			material.fibre *= .19
			material.repaired += 1
			material.add(&"MENDED",a.original,_now,START+a.id)
			if not _away and a.body.global_position.distance_squared_to(_trade._wind.player.position)<81.:
				_trade._porch._story.remember("SECOND_STITCH")
		Action.RINSE:
			bed.water -= minf(bed.water,.16)
			gift.wet = .72
			gift.piece.matter.salt *= .06
			gift.piece.matter.add(&"RINSED",a.original,_now,START+a.id)
		Action.TEND:
			bed.water = minf(1.,bed.water+.62)
		Action.PLANT:
			exchange.plant(bed,gift)
		Action.REFILL:
			exchange.harvest(bed,gift)
		Action.SHARE,Action.RETURN:
			if a.action==Action.SHARE and gift.batch.name==Exchange.PACKET and bed.age>=10.:
				exchange.harvest(bed,gift)
			if gift.use==Trade.Use.WARM and gift.design.is_empty() and not a.design.is_empty():
				gift.design = a.design
				_trade._porch._story._home._show(gift.inset,gift.design)
			if gift.use==Trade.Use.WARM and not gift.design.is_empty():
				a.design = gift.design
				_trade._porch._story._home._show(a.print,a.design)
			var request := a.wish
			request.y = maxf(request.y,1.-bed.water if bed.bloom else .9)
			_requests[a.id] = request
			loft.launch(a.id,a.target,gift,a.goal,_now)
			a.last_to = a.target
			a.taking = false
		Action.DRY:
			bed.water = minf(1.,bed.water+gift.wet*.38)
			gift.wet *= .19
		Action.REST:
			a.fatigue = 0.
		Action.WATCH:
			a.shade = 1.
			var flow := a.seen.get_ref() as Flow if a.seen else null
			if flow and flow.anchored:
				var home := _trade._porch._story._home
				a.design = home._pattern(flow,Art.TONES[a.bed.variety])
				home._show(a.print,a.design)
			a.fatigue *= .54
	if a.taking:
		_put(a)
	_vacancies.clear()
	a.next = _now+.46+.061*((a.id+a.visits)%7)
	_clear(a)


func _occupy(delta: float,a: Local) -> bool:
	a.available = Engine.get_physics_frames()
	if a.action==Action.IDLE:
		if a.greeting<=0.:
			return false
		var focus := (a.body.get_parent() as Node3D).to_local(a.aim)
		a.body.work(a.body.position,focus,_trade._wind.elapsed,delta,true,false)
		var wave := sin(a.greeting*PI/2.66)
		a.body.forearms[1].rotation.x = wave*(1.85+.31*sin(a.greeting*11.))
		a.body.arms[1].rotation.z = -.71*wave
		return true
	if not _valid(a):
		_clear(a)
		return false
	var person := a.body
	var aim := (person.get_parent() as Node3D).to_local(a.aim)
	var stop := a.stop
	if a.item:
		stop.x += clampf(aim.x-stop.x,-.64,.64)
	person.work(stop,aim,_trade._wind.elapsed,delta,a.action in [Action.WATCH,Action.CHAT],a.taking)
	person.parcel.hide()
	if person.position.distance_to(stop)>.067:
		return true
	if a.elapsed==0.:
		_begin(a)
	a.elapsed += delta
	var u := clampf(a.elapsed/3.6,0.,1.)
	var ease := smoothstep(.0,.22,u)*(1.-smoothstep(.82,1.,u))
	var lean := .24+.11*sin(u*PI*4.)
	if a.action==Action.REST:
		person.head.rotation.x = .29*ease
		person.forearms[1].rotation.x = 1.97*ease
	elif a.action not in [Action.WATCH,Action.CHAT]:
		person.chest.rotation.x -= lean*ease
		person.arms[0].rotation.x = .51+.26*ease
		person.arms[1].rotation.x = .67+.19*cos(u*TAU*3.)
		person.forearms[1].rotation.x = 1.13+.26*sin(u*TAU*3.)
	if a.taking:
		var hand := person.to_global(Vector3(.06,1.03,-.39))
		if a.action in [Action.SHELTER,Action.SET_OUT]:
			person.chest.rotation.x -= .38*ease
			hand.y -= .31*ease
			a.handle.global_position = a.original.lerp(hand,smoothstep(.0,.39,u)).lerp(a.goal,smoothstep(.49,1.,u))
		if a.action==Action.AIR and a.drying:
			var air := a.drying.get_ref() as Flow
			if air and not air.releasing and air.center.distance_squared_to(hand)<9.:
				hand += (air.center-hand).limit_length(.36)*ease+Vector3.UP*.22*ease
				person.forearms[1].rotation.x = 1.32*ease
				var taken := minf(a.item.wet,minf(.82-air.breath.water,delta*ease*(.13+.19*air.breath.warmth)))
				if taken>0.:
					air.breath.water += taken
					a.item.wet -= taken
					air.breath.wake = .72
		if a.action==Action.MEND:
			hand += Vector3.UP*.12
			person.forearms[1].rotation.x += .57*ease*cos(u*TAU*6.)
			person.head.rotation.x = .31*ease
		if a.action==Action.RINSE:
			hand = hand.lerp(a.bed.crown.global_position+Vector3.UP*(.17+.08*sin(u*TAU*3.)),ease)
		if a.action==Action.DRINK:
			hand = person.to_global(Vector3(.03,1.36,-.24))
			person.forearms[1].rotation.x = 1.84
		if a.action==Action.COOL:
			hand += person.global_basis.x*.16*sin(17.*u)+Vector3.UP*.19
		if a.action==Action.PLANT or a.action==Action.REFILL:
			hand = hand.lerp(a.bed.crown.global_position+Vector3.UP*.32,ease)
		if a.target>=0:
			ease = smoothstep(.0,.32,u)
			hand = hand.lerp(a.bed.stand.to_global(Vector3(.06,1.56,.54)),smoothstep(.64,1.,u))
		if a.action not in [Action.SHELTER,Action.SET_OUT]:
			a.handle.global_position = a.original.lerp(hand,ease)
		a.handle.rotation.x = ease*(-1.36 if a.action==Action.DRINK else .31*sin(u*TAU))
		a.item.piece.pose = a.handle.global_transform
	if u>=1.:
		_end(a)
	return true


func _tick(seconds: float,hour: float,away: bool) -> void:
	_vacancies.clear()
	_away = away
	_now = hour
	var elapsed := maxf(0.,hour-_last_tick)
	_last_tick = hour
	exchange.tick(hour,seconds)
	if away:
		loft.advance(seconds,hour,true)
	var sun := fposmod(hour,24.)
	var heat := maxf(0.,sin((sun-6.)*PI/13.))
	if sun>=6. and sun<19.:
		_riverside_post()
	for a in people:
		a.shade = maxf(0.,a.shade-elapsed)
		a.fatigue = clampf(a.fatigue+elapsed*(.23 if sun>=6. and sun<20. else -.71),0.,1.)
		a.wish = (a.wish+Vector4(heat*(.69-.21*a.shade),.33,.47,(1.-heat)*.52)*elapsed).minf(1.)
		a.wish[a.preferred] = minf(1.,a.wish[a.preferred]+elapsed*.17)
		if not away:
			var rain := _trade._wind.climate.rainfall(a.body.global_position)
			a.wish.w = minf(1.,a.wish.w+rain*seconds*.026)
			a.wish.x = maxf(0.,a.wish.x-rain*seconds*.069)
			var air := _trade._wind.disturbance(a.body.global_position+Vector3.UP*1.39)
			a.wish.x = maxf(0.,a.wish.x-air.length()*.04)
		var open := sun>=6. and sun<20. and (away or Engine.get_physics_frames()-a.available<=2)
		if a.body==_trade._porch._story._pilot and _trade._porch._story._departed:
			open = false
		if open and not away:
			_recognise(a,seconds)
		elif away:
			a.greeting = 0.
			a.passing = 0
		if a.action!=Action.IDLE and (not open or not _valid(a)):
			if a.taking and _valid(a):
				_put(a)
			_clear(a)
		if not open or a.next>hour or (a.greeting>0. and a.action==Action.IDLE):
			continue
		if a.action==Action.IDLE:
			_decide(a)
		if away and a.action!=Action.IDLE:
			if not a.taking:
				_begin(a)
			_end(a)
	_away = false


func advance(delta: float,hour: float) -> void:
	_quiet -= delta
	_now = hour
	loft.advance(delta,hour,false)
	exchange.advance(delta)
	_child(delta)


func _child(delta: float) -> void:
	var child := _trade._porch._child
	if not child._available() or _now<_child_rest:
		return
	var best := 36.
	var focus: Trade.Belonging
	for item in _trade.goods:
		if item.batch.name!=Exchange.WHEEL or item.piece.dormant:
			continue
		var d := child._child.global_position.distance_squared_to(item.piece.pose.origin)
		if d<best:
			best = d
			focus = item
	if not focus:
		_child_interest = 0.
		return
	if not _child_seen or _child_seen.get_ref()!=focus:
		_child_interest = 0.
		_child_seen = weakref(focus)
	var point := focus.piece.pose.origin
	var air := _trade._wind.sample_at(point+Art.HUB)
	_child_interest = move_toward(_child_interest,2. if air.length()>.59 else .0,delta)
	if _child_interest>.26:
		var local := child._child.to_local(point)
		child._coat.rotation.y = clampf(atan2(-local.x,-local.z),-.91,.91)
		child._arms[1].rotation.x = 1.61+.64*sin(_child_interest*5.)
	if _child_interest>=1.78:
		child.greeting = 2.3
		_child_rest = _now+1.4
		_child_interest = 0.
		if point.distance_squared_to(_trade._wind.player.position)<61.:
			_trade._porch._story.remember("TURN_TOO")


func snapshot() -> Dictionary:
	var rows: Array = []
	for a in people:
		var held: Array = []
		if a.taking and _valid(a):
			held = [a.item.batch.name,a.item.index,a.original]
		rows.append([a.wish,a.fatigue,a.trust,a.last_from,a.last_to,a.next,a.visits,a.design,held,a.shade,a.letters,a.familiar,a.encounters,a.outing,a.visitor])
	return {"homes":rows,"garden":exchange.snapshot(),"birds":loft.snapshot(),"child":_child_rest,"docks":_riverside,"requests":_requests}


func restore(data: Dictionary) -> void:
	_now = _trade._now
	_last_tick = _now
	if data.is_empty():
		exchange.restore({})
		_riverside.fill(_now+.61)
		for a in people:
			a.next = _now+.12+a.id*.071
		return
	exchange.restore(data.garden)
	_child_rest = data.child
	_riverside = data.docks
	_requests.assign(data.requests)
	for a in people:
		var row: Array = data.homes[a.id]
		a.wish = row[0]
		a.fatigue = row[1]
		a.trust.assign(row[2])
		a.last_from = row[3]
		a.last_to = row[4]
		a.next = row[5]
		a.visits = row[6]
		a.design = row[7]
		_trade._porch._story._home._show(a.print,a.design)
		a.shade = row[9]
		a.letters.assign(row[10])
		if row.size()>11:
			a.familiar.assign(row[11])
		if row.size()>=15:
			a.encounters.assign(row[12])
			a.outing = row[13]
			a.visitor = row[14]
		var held: Array = row[8]
		if not held.is_empty():
			for item in _trade.goods:
				if item.batch.name==held[0] and item.index==held[1]:
					a.item = item
					a.original = held[2]
					_put(a)
					_clear(a)
					break
	loft.restore(data.birds)
