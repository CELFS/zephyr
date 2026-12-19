extends RefCounted

const Days := preload("days_out.gd")
const Hills := preload("village_days.gd")
const Tasks := preload("resident_tasks.gd")
const Moment := Days.Moment
const Stage := Hills.Stage
const LIFT := 1.56
const SET_DOWN := 1.14


static func _ready_for_work(days: Days,a: Days.Local) -> bool:
	return a.action==Days.Hobby.TEND and not (a.homeward or a.indoors or a.crossing or a.heading_out or a.package or a.hook or a.social.visit>=0 or a.source_bed>=0 or a.rhythm.bundle>=0 or a.rhythm.harvest>0 or a.rhythm.expected>=0 or days._bedtime(a))


static func _match_workers(days: Days,y: Hills.Yard,hour: float) -> void:
	var previous := y.packer
	y.packer = -1
	if y.crew.count(-1)>1: return
	var maker: Days.Local
	var porter: Days.Local
	var best := 1.45
	for slot in y.crew.size():
		var id := y.crew[slot]
		if id<0: continue
		var a := days.people[id]
		if a.route<Hills.FIRST or days.villages.yards[a.route-Hills.FIRST]!=y or a.action!=Days.Hobby.TEND:
			y.leave(id)
			continue
		if not _ready_for_work(days,a) or a.body.position.distance_squared_to(y.station(slot))>.0625: continue
		if a.pause>.0 or a.hunger>.76 or a.social.quiet_until>hour: continue
		if a.home==a.route and a.tired<.72 and a.room.pantry[y.kind]<best:
			if porter: maker = porter
			porter = a
			best = a.room.pantry[y.kind]
		elif not maker or slot==1: maker = a
	if not porter or not maker: return
	y.packer = porter.id
	if previous!=porter.id: y.wrapping_since = hour
	if hour-y.wrapping_since<.052 or y.stock<1. or hour-y.last_delivery<1.5 or y.labour<.09: return
	var index := floori(y.stock)-1
	if not days.villages.draw_stock(porter.route,1.): return
	y.stage = Stage.LIFT
	y.elapsed = .0
	y.carrier = porter.id
	y.maker = maker.id
	y.item = index
	y.marked = hour-y.player_wind<.36 and hour>=y.player_wind and (maker.rhythm.helped_at==y.player_wind or porter.rhythm.helped_at==y.player_wind)
	y.pickup = porter.body.position
	y.last_delivery = hour
	days._begin(porter,Days.Hobby.REST)
	porter.homeward = true
	porter.freight = y
	porter.pause = LIFT
	maker.stop = maxf(maker.stop,hour+.04)
	for person: Days.Local in [maker,porter]:
		var other := maker if person==porter else porter
		person.social.remember(other.id,Moment.CARE,person.route,hour,.087)
		person.rhythm.remember(other.id,hour)
		person.heart.regard(other.id,hour,.75)
	if porter.body.visible: days.reply(porter,"WIND_LOAD" if y.marked else "SHARE_LOAD")


static func _unpack(days: Days,y: Hills.Yard,porter: Days.Local,hour: float) -> void:
	var room := porter.room
	if y.unpacker>=0:
		var worker := days.people[y.unpacker]
		if not room.company.has(y.unpacker) or days._bedtime(worker) or room.pantry[y.kind]>2.:
			room.at_board = -1
			worker.unpacking = null
			y.unpacker = -1
			return
		if worker.body.position.distance_squared_to(room.root.to_global(room.stand()))>.025:
			y.elapsed = .0
			return
		if y.elapsed<2.: return
	elif room.pantry[y.kind]<=2.:
		for id in room.company:
			var kin := days.people[id]
			if kin.room!=room or kin.heading_out or kin.bed_step>0 or kin.lying>.0 or days._bedtime(kin): continue
			if kin.dish>=0 or kin.package or kin.hook or kin.source_bed>=0 or kin.rhythm.gesture>.0: continue
			if id==porter.id and hour-y.arrived<.21: continue
			room.at_board = id
			kin.unpacking = y
			y.unpacker = id
			y.elapsed = .0
			break
		return
	if y.unpacker>=0:
		var id := y.unpacker
		var kin := days.people[id]
		room.at_board = -1
		kin.unpacking = null
		room.pantry[y.kind] += 1.
		room.donors[y.kind] = porter.id
		room.stocked = hour
		if y.marked:
			room.wind_date = hour
			room.answered = false
		days.tables._show(room)
		kin.glance = room.root.to_global(room.desk)
		kin.pause = 1.8
		if id!=porter.id:
			kin.social.remember(porter.id,Moment.GIFT,room.route,hour,.16)
			kin.heart.regard(porter.id,hour,.78)
			porter.social.remember(id,Moment.COMPANY,room.route,hour,.083)
		if kin.body.visible: days._say(kin,"WIND_UNPACK" if y.marked else "STORE_LOAD")
		y.clear_delivery()
		return


static func advance(days: Days,dt: float,hour: float,scan: bool) -> void:
	for y in days.villages.yards:
		if y.stage==Stage.FREE:
			if scan: _match_workers(days,y,hour)
			continue
		var a := days.people[y.carrier]
		y.elapsed += dt
		match y.stage:
			Stage.LIFT:
				if y.elapsed>=LIFT:
					y.stage = Stage.ROAD
					y.elapsed = .0
			Stage.ROAD:
				if a.indoors and a.room.company.has(a.id):
					a.room.at_board = a.id
					y.stage = Stage.HOME
					y.elapsed = .0
			Stage.HOME:
				var target := a.room.root.to_global(a.room.stand())
				if a.body.position.distance_squared_to(target)<.025:
					y.stage = Stage.LOWER
					y.elapsed = .0
			Stage.LOWER:
				if y.elapsed>=SET_DOWN:
					a.freight = null
					a.body.parcel.hide()
					a.room.at_board = -1
					a.work = hour+.06
					y.stage = Stage.TABLE
					y.arrived = hour
					y.elapsed = .0
			Stage.TABLE:
				if scan and y.elapsed>.9: _unpack(days,y,a,hour)


# The mesh is shared with the counter stack. Only the in-flight unit is drawn here.
static func present(days: Days) -> void:
	for y in days.villages.yards:
		if y.stage==Stage.FREE: continue
		var a := days.people[y.carrier]
		var seat := a.room.root
		var spot := a.room.board()
		var shown := seat.visible if y.stage==Stage.TABLE else a.body.visible
		var eye := days._wind.player.position
		shown = shown and eye.distance_squared_to(spot if y.stage==Stage.TABLE else a.body.position)<1156.
		if a.freight: a.body.parcel.hide()
		y.load_node.visible = shown
		if not shown: continue
		if y.load_node.mesh!=y.goods[y.item].mesh: y.load_node.mesh = y.goods[y.item].mesh
		y.knot.visible = y.marked
		var body := a.body
		var pose := body.global_basis
		var weight := 1.
		var location := body.to_global(Vector3(0,body.chest.position.y+.038,-.364))
		if y.stage==Stage.LIFT:
			var take := smoothstep(.09,.84,y.elapsed)
			var origin := y.goods[y.item].global_position
			var start := y.root.to_global(Vector3(.0,.79,3.36))
			location = origin.lerp(start,smoothstep(.0,.55,y.elapsed)).lerp(location,smoothstep(.55,LIFT,y.elapsed))
			location.y += sin(PI*clampf(y.elapsed/LIFT,.0,1.))*.084
			weight = take
			var maker := days.people[y.maker]
			if maker.body.visible and maker.body._skeleton._near and maker.action==Days.Hobby.TEND and maker.route==a.route:
				maker.utensil.hide()
				Tasks.offer(maker.body,location,1.-smoothstep(.65,1.28,y.elapsed))
		elif y.stage==Stage.LOWER or y.stage==Stage.TABLE:
			var lower := 1. if y.stage==Stage.TABLE else smoothstep(.0,.87,y.elapsed)
			location = location.lerp(spot,lower)
			pose = pose.slerp(seat.global_basis.orthonormalized().rotated(Vector3.UP,PI),lower)
			weight = .0 if y.stage==Stage.TABLE else 1.-smoothstep(.77,SET_DOWN,y.elapsed)
		var size_m := .83
		if y.unpacker>=0:
			var put_away := smoothstep(.74,1.92,y.elapsed)
			location = location.lerp(a.room.dishes[y.kind].global_position,put_away)
			location.y += sin(PI*put_away)*.245
			size_m *= 1.-.61*put_away
		y.load_node.global_transform = Transform3D(pose.scaled(Vector3.ONE*size_m),location)
		if weight>.0 and body._skeleton._near: Tasks.offer(body,location,weight)
		if y.unpacker>=0:
			var kin := days.people[y.unpacker]
			if kin.body._skeleton._near and kin.body.position.distance_squared_to(spot)<1.42:
				Tasks.offer(kin.body,location,smoothstep(.0,.76,y.elapsed)*(1.-smoothstep(1.54,2.,y.elapsed)))
