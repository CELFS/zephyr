extends Node3D

const Matter := preload("res://systems/interaction/matter.gd")
const Keeps := preload("keepsakes.gd")
const GardenArt := preload("garden_craft.gd")
const Art := preload("river_craft.gd")
const Pollen := preload("pollen.gd")
const Porch := preload("porch_life.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Resident := preload("resident.gd")
const River := preload("../water/riverbank_water.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const Flow := preload("res://systems/wind/holding_current.gd")
const CHILD := 5
const STOPS := [-10.3,11.5,66.,146.,279.]
# Starting reach, direction, upstream and downstream limits, rowing speed.
const ROUTES := [[-3.,1.,-37.,19.,.79],[10.,-1.,-14.,88.,.95],[59.,1.,11.,166.,1.23],
	[165.,-1.,52.,281.,1.42],[274.,1.,-9.,282.,1.56]]
signal interval(seconds: float,hour: float,away: bool)

var sheltered: Callable
enum Use { COOL, SOW, DRINK, WARM }

class Skipper:
	var id: int
	var hull := Node3D.new()
	var body := Resident.new()
	var oar: MeshInstance3D
	var z: float
	var way: float
	var idle := 0.
	var tired := 0.
	var needs := Vector4.ZERO
	var friends: Dictionary[int,int] = {}
	var met: Dictionary[int,float] = {}
	var gesture := 0.
	var aim := Vector3.ZERO
	var last := -10.
	var using := -1
	var speed := 0.
	var search := -1
	var sideways := 0.
	var pennant: MeshInstance3D
	var print := PackedByteArray()

class Belonging:
	var batch: Parts
	var index: int
	var piece: Parts.Part
	var use: int
	var first_owner: int
	var home: Node3D
	var rack := -1
	var owner: int
	var origin: int
	var holder := -1
	var landing := -1
	var berth := Vector3.ZERO
	var wet: float:
		get: return piece.matter.moisture
		set(value): piece.matter.moisture = clampf(value,0.,1.)
	var history: Array[int] = []
	var known: Array[int] = []
	var since := 0.
	var next_seed := 0.
	var windborne := false
	var afloat := false
	var start := Transform3D.IDENTITY
	var from := Vector3.ZERO
	var design := PackedByteArray()
	var inset: MeshInstance3D
	var stamped: Flow
	var borrowed := 0
	var signatures := PackedInt32Array()
	var replied := PackedInt32Array()

	func remember(person: int) -> void:
		history.append(person)
		if history.size()>8:
			history.pop_front()

var registry: Dictionary[Parts.Part,Belonging] = {}
var traces := preload("surface_traces.gd").new()
var visitors := preload("flower_visitors.gd").new()
var crew: Array[Skipper] = []
var goods: Array[Belonging] = []
var _batches: Array[Parts] = []
var _stalls: Array[Node3D] = []
var _awnings: Array[MeshInstance3D] = []
var _hangings: Array[MeshInstance3D] = []
var _patterns: Array[PackedByteArray] = []
var _paper := StandardMaterial3D.new()
var _porch: Porch
var _river: River
var _wind: Wind
var _sow: Callable
var _now := 0.
var _scan := 0.
var _quiet := 0.
var _away := false
var _slice := 0


func setup(porch: Porch,sow: Callable) -> void:
	_porch = porch
	_sow = sow
	_river = porch._story._home.village.post.river
	_wind = _river.field
	_paper.albedo_color = Color("ffdd92")
	_paper.emission_enabled = true
	for i in ROUTES.size():
		var captain := Skipper.new()
		captain.id = i
		add_child(captain.hull)
		captain.oar = Art.punt(captain.hull,i)
		captain.hull.add_child(captain.body)
		captain.body.dress(i%2==1,false,Art.PAINT[i])
		captain.body.scale = Vector3.ONE*(.86+.028*(i%4))
		captain.body.position = Vector3(0,.178,.14)
		captain.pennant = porch._story._home._cloth(captain.hull,Vector3(0,.893,1.31),Vector2(.71,.41))
		Art.lamp(captain.hull,Vector3(0,1.27,1.28),_paper,.61)
		crew.append(captain)
		var stall := Node3D.new()
		add_child(stall)
		stall.position = _lane(STOPS[i])+Vector3.RIGHT*3.36
		_stalls.append(stall)
		_awnings.append(Art.landing(stall,i))
		Art.lamp(stall,Vector3(-.43,1.74,.91),_paper,1.)
		var banner := porch._story._home._cloth(stall,Vector3(.73,1.51,0),Vector2(1.16,.68))
		banner.rotation.y = -PI*.5
		_hangings.append(banner)
		_patterns.append(PackedByteArray())
	var meshes: Array[Mesh] = [Art.fan(),Art.posy(),Art.flask(),Art.kerchief()]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1891
	for k in meshes.size():
		var batch := _river.plants.get_node(["Fans","Posies","Flasks","Kerchiefs"][k]) as Parts
		batch.response = batch.response.duplicate()
		batch.response.release_speed = [2.45,2.13,3.66,1.91][k]
		batch.response.tumble = [.75,1.2,.46,1.54][k]
		batch.response.fall_speed = [1.34,1.48,2.56,.96][k]
		batch.response.clearance = .025
		_batches.append(batch)
		for j in 4:
			var site := (j+k)%crew.size()
			var local := Vector3(-.26+.37*(k%2),.429,-.84+.56*j)
			batch.attach(_stalls[site],Transform3D(Basis(Vector3.UP,j*.94),local),Color.WHITE,rng)
			_register(batch,j,k,site if j<3 else -1,site)
		batch.prepare(meshes[k],_wind.player)
	_register(porch._hat,0,Use.COOL,CHILD,0)
	add_child(traces)
	add_child(visitors)
	visitors.setup(porch.garden,_batches[Use.SOW])
	var pollen := _river.get_node("../Pollen") as Pollen
	pollen.bouquets = _batches[Use.SOW]
	_batches[Use.WARM].settled.connect(_press)
	for batch in _batches:
		batch.recovered.connect(_recover)


func stock_crafts(shelves: Array[Node3D],pockets: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1907
	for i in _stalls.size():
		Keeps.shelf(_stalls[i],Art.PAINT[i])
	var stock := [
		[&"BarkFans",Use.COOL,Keeps.bark(),2.51,1.64],
		[&"SeedRafts",Use.SOW,Keeps.raft(),2.62,1.18],
		[&"ClayBottles",Use.DRINK,Keeps.bottle(),3.34,2.37],
		[&"SilkBands",Use.WARM,Keeps.sash(),1.94,.96]]
	for k in stock.size():
		var row: Array = stock[k]
		var batch := _river.plants.get_node(NodePath(row[0])) as Parts
		batch.response = batch.response.duplicate()
		batch.response.release_speed = row[3]
		batch.response.fall_speed = row[4]
		batch.response.clearance = .024
		var owners := PackedInt32Array()
		var sites := PackedInt32Array()
		for i in _stalls.size():
			batch.attach(_stalls[i],Transform3D(Basis(Vector3.UP,.12*sin(i)),Vector3(-.931,.707,(k-1.5)*.468)),Color.WHITE,rng)
			owners.append(i if i!=k else -1)
			sites.append(i)
		for j in shelves.size():
			if (k+j)%2!=0:
				continue
			var spot := Vector3(.75 if k>=2 else .286,.819,.174)
			batch.attach(shelves[j],Transform3D(Basis.IDENTITY,spot),Color.WHITE,rng)
			owners.append(CHILD+1+j)
			sites.append(pockets[j])
		batch.prepare(row[2],_wind.player)
		add_batch(batch,row[1],owners,sites)
		if row[1]==Use.WARM:
			batch.settled.connect(_press)


func stock_walks(hooks: Array[Node3D]) -> void:
	# Append after household stock so existing batch and slot identities stay stable.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2084
	var cloth := _river.plants.get_node("SilkBands") as Parts
	var raft := _river.plants.get_node("SeedRafts") as Parts
	var stops := [0,1,3,4,4,0,0,2,3,0,4,1,3]
	for i in hooks.size():
		var batch := cloth if i%2==1 else raft
		batch.attach(hooks[i],Transform3D(Basis(Vector3.UP,.27*i),Vector3.ZERO),Color.WHITE,rng)
		_register(batch,batch.parts.size()-1,Use.WARM if batch==cloth else Use.SOW,-1,stops[i])
	for batch: Parts in [cloth,raft]:
		batch.prepare(batch.multimesh.mesh,_wind.player)


func _recover(piece: Parts.Part) -> void:
	for item in goods:
		if item.piece==piece:
			piece.pose = item.start
			piece.state = Parts.State.RESTING
			piece.placed = true
			return


func _press(piece: Parts.Part,_support: CollisionObject3D) -> void:
	var village := _porch._story._home.village
	if not village._on_table(piece.pose.origin):
		return
	for item in goods:
		if item.piece!=piece:
			continue
		if village.ink>0:
			item.signatures.clear()
			item.replied.clear()
			item.design = village._cloth.get_data()
			piece.matter.add(&"PRINT",piece.pose.origin,_now)
			_porch._story._home._show(item.inset,item.design)
		elif not item.design.is_empty():
			village.receive_print(item.design)
		return


func add_batch(batch: Parts,kind: int,owners: PackedInt32Array,sites: PackedInt32Array) -> void:
	_batches.append(batch)
	batch.recovered.connect(_recover)
	for j in batch.parts.size():
		_register(batch,j,kind,owners[j],sites[j])


func _register(batch: Parts,index: int,kind: int,owner: int,site: int) -> void:
	var item := Belonging.new()
	item.batch = batch
	item.index = index
	item.piece = batch.parts[index]
	registry[item.piece] = item
	item.piece.lasting = true
	item.piece.sensitivity = 1.
	item.use = kind
	item.owner = owner
	item.first_owner = owner
	item.home = item.piece.carrier
	item.origin = site
	if kind==Use.WARM:
		item.inset = _porch._story._home._cloth(self,Vector3.ZERO,Vector2(.34,.22))
		item.inset.visibility_range_end = 39.
		item.inset.hide()
	item.start = item.piece.pose
	goods.append(item)


func _lane(z: float) -> Vector3:
	return _river.trade_lane(z)


func reset() -> void:
	visitors.reset()
	_now = _porch._story._now()
	_scan = 0.
	_quiet = 0.
	for c in crew:
		c.z = ROUTES[c.id][0]
		c.way = ROUTES[c.id][1]
		c.idle = 0.
		c.tired = 0.
		c.needs = Vector4(.49,.32,.42,.18)
		c.needs[c.id%4] = .89
		c.friends.clear()
		c.met.clear()
		c.gesture = 0.
		c.using = -1
		c.last = -10.
		c.speed = 0.
		c.search = -1
		c.sideways = 0.
		c.print = PackedByteArray()
		c.pennant.hide()
		_patterns[c.id] = PackedByteArray()
		_hangings[c.id].hide()
		_position(c,0.)
	for item in goods:
		item.holder = -1
		item.landing = -1
		item.borrowed = 0
		item.signatures.clear()
		item.replied.clear()
		item.design = PackedByteArray()
		item.stamped = null
		if item.inset:
			item.inset.hide()
		item.owner = item.first_owner
		item.known.clear()
		item.history.clear()
		item.piece.matter = Matter.new(Matter.CATALOG[item.batch.name])
		item.piece.matter.add(&"ORIGIN",item.start.origin,_now,item.first_owner)
		if item.piece.matter.kind==&"SILK":
			item.piece.matter.stain = item.index%GardenArt.TONES.size()
		item.wet = 0.
		item.next_seed = 0.
		item.since = _now
		item.windborne = false
		item.afloat = false
		_river.floating_parts().erase(item.piece)
		if item.owner>=0:
			item.known.append(item.owner)
			if item.owner!=item.origin:
				item.known.append(item.origin)
		if item.batch==_porch._hat:
			item.piece.sensitivity = 1.
			continue
		item.piece.carrier = item.home
		item.piece.attachment = item.home.global_transform.affine_inverse()*item.start
		item.piece.sensitivity = 1.
		item.piece.regrow()
		item.piece.state = Parts.State.RESTING
		item.piece.placed = true
		if item.index==0 and item.origin!=1 and item.home in _stalls and item.batch in _batches.slice(0,4):
			_take(crew[item.origin],item,false)
		_paint(item)
	# A sprig already adrift follows the same water as a player release.
	var sprig := goods[7]
	sprig.piece.placed = false
	sprig.piece.pose.origin = _lane(1.)+Vector3(.61,.018,0)
	_river.floating_parts().append(sprig.piece)


func _position(c: Skipper,delta: float) -> void:
	var p := _lane(c.z)
	var tangent := (_lane(c.z+.5)-_lane(c.z-.5)).normalized()
	var offset := Vector3(tangent.z,0,-tangent.x)*(.99*c.way+c.sideways)
	var point := p+offset
	point.y = _river.valley.waterline(point.z)
	var yaw := atan2(-tangent.x*c.way,-tangent.z*c.way)
	var t := _wind.elapsed+c.id*2.7
	if delta>0.:
		point.x = move_toward(c.hull.position.x,point.x,delta*2.9)
		yaw = lerp_angle(c.hull.rotation.y,yaw,minf(1.,delta*3.))
	c.hull.position = point+Vector3.UP*.017*sin(t*2.)
	c.hull.rotation = Vector3(.021*sin(t*1.6),yaw,.034*sin(t*2.1))
	c.hull.visible = point.distance_squared_to(_wind.player.global_position)<132.*132.


func _move(c: Skipper,dt: float) -> void:
	var route: Array = ROUTES[c.id]
	var hour := fposmod(_now,24.)
	var night := hour<5. or hour>20.
	var air := Vector3.ZERO if _away else _wind.disturbance(c.hull.position+Vector3.UP*.91)
	var rain := .0 if _away else _wind.climate.rainfall(c.hull.position)
	if not _away:
		air += _wind.climate.flow(c.hull.position)*.31
	var heat := maxf(0.,sin((hour-6.)*PI/13.))*(1.-rain)
	c.needs.w = minf(1.,c.needs.w+rain*dt*.024)
	c.needs = (c.needs+Vector4(heat*.014,.006,.009+heat*.004,.012*(1.-heat))*dt).minf(1.)
	c.needs.x = maxf(0.,c.needs.x-air.length()*dt*.15)
	c.gesture = maxf(0.,c.gesture-dt)
	c.idle = maxf(0.,c.idle-dt)
	if c.gesture<=0.:
		c.using = -1
	if c.idle>0. or night:
		c.tired = maxf(0.,c.tired-dt*.087)
		c.speed = 0.
		return
	var speed := float(route[4])*(1.-rain*.39)
	var push := air.dot(-c.hull.basis.z)
	var approach := .0
	if c.search>=0:
		var goal := goods[c.search].piece.pose.origin
		approach = clampf(goal.x-_lane(c.z).x-.99*c.way,-.77,.77)
		if absf(goal.z-c.z)<3.5:
			speed *= .64
	for other in crew:
		if other!=c and other.way!=c.way and absf(other.z-c.z)<6.:
			approach = 0.
	c.sideways = move_toward(c.sideways,approach,dt*.64)
	c.speed = clampf(speed+push*.44,-.45,2.85)
	for other in crew:
		if c!=other and other.way==c.way and (other.z-c.z)*c.way>0. and (other.z-c.z)*c.way<3.7:
			c.speed = minf(0.,c.speed)
	c.z += c.speed*c.way*dt
	c.tired += absf(c.speed)*dt*.011
	if c.z>=float(route[3]) or c.z<=float(route[2]):
		c.z = clampf(c.z,route[2],route[3])
		c.way = -1. if c.z>=float(route[3]) else 1.
		c.idle = 3.+c.id
	elif c.tired>.72:
		for dock in _stalls:
			if absf(dock.position.z-c.z)<1.8:
				c.idle = 9.
				break


func _pose(c: Skipper,delta: float) -> void:
	if not c.hull.visible:
		return
	var t := _wind.elapsed+c.id*1.37
	var body := c.body
	var stroke := sin(t*2.84)
	var active := c.gesture>0.
	var focus := c.hull.to_local(c.aim) if active else Vector3(0,.82,-2.)
	body.work(body.position,focus,t,delta,active and c.using==-2,false)
	var reach := smoothstep(0.,.42,c.gesture)
	var rowing := not active and c.speed>.12
	c.oar.position = Vector3(.37,1.02,-.19-.17*stroke) if rowing else Vector3(.39,.325,.37)
	c.oar.rotation.z = .32 if rowing else .0
	c.oar.rotation.x = -.57*stroke if rowing else PI*.5
	body.chest.rotation.x = -.14+.129*stroke if rowing else -.22
	if rowing:
		body.arms[1].rotation.x = .51+.45*stroke
		body.forearms[1].rotation.x = 1.11-.48*stroke
		body.arms[1].rotation.z = .43
	else:
		body.arms[1].rotation.z = 0.
	if c.search>=0 and not active:
		body.head.rotation.y = clampf(c.hull.to_local(goods[c.search].piece.pose.origin).x*-.34,-.59,.59)
		body.head.rotation.x = -.35
	if active and c.using!=-2:
		body.chest.rotation.x -= reach*(.49 if c.using<0 else .08)
		body.arms[0].rotation.x = .89*reach
		body.forearms[0].rotation.x = .64+reach*(1.25 if c.using==Use.DRINK else .41)
		body.arms[1].rotation.x = .86*reach
	elif c.speed==0.:
		body.head.rotation.x = -.22+.07*sin(t*1.3)
		body.forearms[0].rotation.x = 1.42
	body.feel(_wind.disturbance(body.head.to_global(Vector3.UP*.67)),delta)


func _hold(c: Skipper,item: Belonging) -> void:
	var p := item.piece
	if item.landing>=0:
		var target := item.berth
		var progress := smoothstep(0.,.022,_now-item.since)
		p.pose.origin = item.from.lerp(target,progress)+Vector3.UP*.57*sin(PI*progress)
		p.attachment = c.hull.global_transform.affine_inverse()*p.pose
		if progress>=1.:
			item.holder = -1
			item.landing = -1
			p.state = Parts.State.RESTING
			p.placed = true
			p.pose = Transform3D(Basis(Vector3.UP,p.phase),target)
			p.matter.add(&"LANDED",target,_now,c.id)
		return
	var place := Vector3(-.19+.38*(item.index%2),.33,-.78)
	var tilt := 0.
	if c.gesture>0. and c.using!=-2:
		var rest := place
		place = Vector3(-.17,.99,-.33)
		if c.using==Use.DRINK:
			place = Vector3(-.09,1.33,-.32)
			tilt = -1.24
		elif c.using==Use.COOL:
			place = Vector3(-.29,1.23,-.28)
			tilt = .87+.46*sin(_wind.elapsed*8.)
		elif c.using==Use.WARM:
			place = Vector3(0,1.24,-.09)
			tilt = 1.25
		var ease := smoothstep(0.,.47,c.gesture)
		if c.using>=0:
			ease *= smoothstep(0.,.39,3.24-c.gesture)
		place = rest.lerp(place,ease)
		tilt *= ease
	var u := smoothstep(0.,.021,_now-item.since)
	var target := c.hull.to_global(place)
	if u<1.:
		target = item.from.lerp(target,u)+Vector3.UP*.34*sin(PI*u)
	p.attachment = Transform3D(Basis(Vector3.RIGHT,tilt),c.hull.to_local(target))
	p.pose = c.hull.global_transform*p.attachment


func _take(c: Skipper,item: Belonging,announce := true) -> void:
	var previous := item.holder
	item.from = item.piece.pose.origin
	item.landing = -1
	item.holder = c.id
	item.since = _now
	item.remember(c.id)
	item.piece.matter.add(&"TAKEN",item.piece.pose.origin,_now,c.id)
	var part := item.piece
	part.state = Parts.State.ATTACHED
	part.velocity = Vector3.ZERO
	part.placed = false
	part.carrier = c.hull
	_river.floating_parts().erase(part)
	c.search = -1
	if not announce:
		item.since = _now-1.
	elif not item.design.is_empty():
		c.print = item.design
		_porch._story._home._show(c.pennant,c.print)
	if announce:
		c.idle = 2.6
		c.aim = item.from
		c.gesture = 2.14
		c.using = -1
		if previous<0 and item.owner>=0 and not item.known.has(c.id):
			for witness in crew:
				if witness.id in item.known and witness.hull.position.distance_squared_to(c.hull.position)<19.:
					item.known.append(c.id)
					break
		if previous>=0:
			_say(c,"FOUND_MINE" if item.owner==c.id else "PASS_ALONG","CHANGED_HANDS")
		else:
			_say(c,"KNOW_MARK" if c.id in item.known else "WHOSE_MARK","RIVER_FIND" if item.afloat else "")
	_hold(c,item)


func _say(c: Skipper,key: String,note := "") -> void:
	if _away or c.hull.position.distance_squared_to(_wind.player.global_position)>100.:
		return
	if not note.is_empty():
		_porch._story.remember(note,true)
	if _quiet<=0. and _porch._story.caption_time<=0.:
		_porch._story.say(c.body,key)
		_quiet = 6.


func _bond(a: Skipper,b: Skipper) -> void:
	a.friends[b.id] = mini(12,a.friends.get(b.id,0)+1)
	b.friends[a.id] = mini(12,b.friends.get(a.id,0)+1)
	a.met[b.id] = _now
	b.met[a.id] = _now


func _cargo(c: Skipper) -> Belonging:
	for item in goods:
		if item.holder==c.id:
			return item
	return null


func _meet(a: Skipper,b: Skipper) -> void:
	if a.gesture>0. or b.gesture>0. or a.hull.position.distance_squared_to(b.hull.position)>8.41 or _now-float(a.met.get(b.id,-1.))<.22:
		return
	_bond(a,b)
	for c: Skipper in [a,b]:
		var friend := b if c==a else a
		var item := _cargo(c)
		if item and c.id in item.known and friend.id not in item.known:
			item.known.append(friend.id)
		c.aim = friend.body.global_position
		c.gesture = 1.65
		c.using = -2
		c.idle = maxf(c.idle,1.9)
	var left := _cargo(a)
	var right := _cargo(b)
	if left and not right and _offer(a,b,left):
		_take(b,left)
	elif right and not left and _offer(b,a,right):
		_take(a,right)
	else:
		_say(a,"MET_BEFORE" if a.friends[b.id]>1 else "FIRST_PASS")


func _offer(a: Skipper,b: Skipper,item: Belonging) -> bool:
	if b.id==item.owner:
		return true
	if item.history.size()>1 and item.history[-2]==b.id:
		return false
	if item.owner>=0 and a.id in item.known and item.owner!=a.id:
		return b.friends.has(item.owner) or absf(STOPS[b.id]-STOPS[item.origin])<absf(STOPS[a.id]-STOPS[item.origin])
	return b.needs[item.use]>a.needs[item.use]+.25 and (item.owner!=a.id or a.friends[b.id]>=2)


func _decide(c: Skipper) -> void:
	if c.gesture>0. or (c.speed==0. and c.idle<=0.):
		return
	var held := _cargo(c)
	if held:
		if held.landing>=0:
			return
		var known := c.id in held.known and held.owner!=c.id
		if known and held.owner>=0 and held.owner<crew.size() and c.met.has(held.owner):
			var owner := crew[held.owner]
			var gap := owner.z-c.z
			if absf(gap)<10. and gap*c.way<0. and absf(gap)>3.8 and owner.way==c.way and _now-c.met[held.owner]>.26:
				c.way *= -1.
				c.idle = 1.2
				return
		var elapsed := _now-held.since
		var dock := _stalls[held.origin]
		if known and elapsed>.12 and dock.position.distance_to(c.hull.position)<3.01:
			_leave(c,held,dock)
		elif not known and c.needs[held.use]>.63 and held.wet<.48 and _now-c.last>.14:
			_use(c,held)
		elif elapsed>.53 and (known or c.needs[held.use]<.39):
			for stall in _stalls:
				if stall.position.distance_to(c.hull.position)<2.96:
					_leave(c,held,stall)
					break
		return
	c.search = -1
	var interest := .0
	var best := .0
	var pick: Belonging
	for item in goods:
		var p := item.piece
		if p.dormant or p.current or p.state!=Parts.State.RESTING or (not item.afloat and _now-item.since<.073):
			continue
		var d := p.pose.origin.distance_to(c.hull.position)
		if d>10. or absf(p.pose.origin.y-c.hull.position.y)>1.18:
			continue
		if p.placed and _nearest(p.pose.origin)<0:
			continue
		var score := c.needs[item.use]+(.64 if item.owner==c.id else .0)+(.71 if item.afloat else .0)-d*.163
		if item.owner!=c.id and p.placed and c.id in item.known and item.origin==_nearest(p.pose.origin):
			continue
		if d>2.68:
			var urge := score+d*.109
			if urge>interest and (p.pose.origin.z-c.z)*c.way>0.:
				interest = urge
				c.search = goods.find(item)
			continue
		if score>best:
			best = score
			pick = item
	if pick:
		_take(c,pick)


func _nearest(point: Vector3) -> int:
	for j in _stalls.size():
		if point.distance_squared_to(_stalls[j].position)<2.:
			return j
	return -1


func _leave(c: Skipper,item: Belonging,dock: Node3D) -> void:
	var target := Vector3.INF
	for slot in 8:
		var candidate := dock.to_global(Vector3(-.39+.54*floori(slot/4.),.436,.54*(slot%4-1.5)))
		var free := true
		for other in goods:
			if item!=other and not other.piece.dormant and candidate.distance_squared_to(other.berth if other.landing>=0 else other.piece.pose.origin)<.23:
				free = false
				break
		if free:
			target = candidate
			break
	if not target.is_finite():
		return
	item.berth = target
	item.landing = _stalls.find(dock)
	if not item.design.is_empty():
		_patterns[item.landing] = item.design
		_porch._story._home._show(_hangings[item.landing],item.design)
	item.from = item.piece.pose.origin
	item.since = _now
	c.gesture = 1.51
	c.idle = 1.86
	c.aim = target
	c.using = -1
	_say(c,"LEFT_DRY","ON_THE_STEP")


func _use(c: Skipper,item: Belonging) -> void:
	c.last = _now
	if item.owner<0:
		item.borrowed += 1
		if item.borrowed>=2 and item.history.count(c.id)>=2:
			item.owner = c.id
			item.piece.matter.add(&"KEPT",item.piece.pose.origin,_now,c.id)
			item.known.clear()
			item.known.append(c.id)
	item.piece.matter.add(&"USED",item.piece.pose.origin,_now,c.id)
	c.needs[item.use] = .04
	c.using = item.use
	c.gesture = 3.24
	c.aim = c.hull.to_global(Vector3(0,1.,-.84))
	c.idle = 3.78
	if item.use==Use.SOW:
		var p := _lane(c.z)
		p.x += (1. if c.way>0. else -1.)*(_river.valley.width_at(c.z)+1.17)
		_sow.call(p,0,1)
	_say(c,["FAN_AIR","SAVE_SEED","SIP","DRY_CLOTH"][item.use])


func print_on(item: Belonging,data: PackedByteArray,hour: float) -> void:
	if not item.inset or data.is_empty() or data==item.design: return
	item.signatures.clear()
	item.replied.clear()
	item.design = data
	item.stamped = item.piece.current
	_porch._story._home._show(item.inset,data)
	item.piece.matter.add(&"STITCH",item.piece.pose.origin,hour)


func _paint(item: Belonging) -> void:
	var tint := item.piece.color
	var cloth := item.piece.matter
	if cloth.stain>=0:
		tint = tint.lerp(GardenArt.TONES[cloth.stain],.47)
	if cloth.pollen>=0:
		tint = tint.lerp(GardenArt.TONES[cloth.pollen],.21)
	tint = tint.lerp(Color("b16c40"),cloth.silt*.61).lerp(Color("f4bd52"),cloth.spores*.51)
	tint = tint.lerp(Color("e2efe2"),cloth.salt*.54).darkened(cloth.fibre*.18)
	if item.owner>=0 and item.owner<crew.size():
		tint = tint.lerp(Art.PAINT[item.owner],.34)
	item.batch.multimesh.set_instance_color(item.index,tint.darkened(item.wet*.41))
	item.batch.multimesh.set_instance_transform(item.index,item.batch.global_transform.affine_inverse()*item.piece.pose)


func _weather(item: Belonging,dt: float) -> void:
	var p := item.piece
	if p.dormant:
		item.holder = -1
		return
	if item.holder>=0 and (p.current or p.state!=Parts.State.ATTACHED):
		item.holder = -1
		item.since = _now
		item.windborne = true
		item.landing = -1
	if p.state==Parts.State.AIRBORNE:
		item.windborne = true
	elif item.windborne and p.state==Parts.State.RESTING:
		item.windborne = false
		item.since = _now
	item.afloat = p.state==Parts.State.RESTING and p in _river.floating_parts()
	if _away and item.afloat and p.state==Parts.State.RESTING:
		if not _river.drift_piece(p,dt,true):
			_river.floating_parts().erase(p)
			item.afloat = false
	if _away and item.holder>=0 and p.state==Parts.State.ATTACHED:
		_hold(crew[item.holder],item)
	var rain := .0 if _away or p.state==Parts.State.ATTACHED else _wind.climate.rainfall(p.pose.origin)
	if rain>.06 and sheltered.is_valid() and sheltered.call(p.pose.origin):
		rain = .0
	var material := p.matter
	var sky := _wind.climate
	var cell := sky.slot(p.pose.origin)
	var breeze := .0 if _away else _wind.sample_at(p.pose.origin).length()
	var wet_before := item.wet
	var icy := material.ice>.18
	material.advance(dt,sky.state[cell].x,sky.sun,breeze,item.afloat,rain,p.pose.origin.z>209.,sky.cold(sky.state[cell].x))
	if icy!=(material.ice>.18):
		material.add(&"RIME" if not icy else &"THAW",p.pose.origin,_now)
	if wet_before>.3 and item.wet<wet_before and p.state==Parts.State.RESTING and not p.placed:
		_porch.garden._water(p.pose.origin)
		_porch._story._home.village.plants.water_soil(p.pose.origin)
	p.sensitivity = material.resistance()
	if _away and _slice==0 and p.placed and p.state==Parts.State.RESTING and wet_before==0.:
		material.warmth = clampf(sky.state[cell].x+.18*sky.sun,0.,1.)
	var way := &"CARRIED" if p.current else (&"RIVER" if item.afloat else (&"WIND" if p.state==Parts.State.AIRBORNE else (&"BOAT" if item.holder>=0 else &"REST")))
	if p.state!=Parts.State.ATTACHED or item.holder>=0:
		material.visit(way,p.pose.origin,_now)
	if wet_before<.6 and item.wet>=.6:
		material.add(&"SOAKED",p.pose.origin,_now)
	if wet_before>.19 and item.wet<=.19:
		material.add(&"DRIED",p.pose.origin,_now)
	if material.salt>.22 and not _away and p.pose.origin.z<180. and p.pose.origin.distance_squared_to(_wind.player.position)<64.:
		_porch._story.remember("SALT_INLAND")
	if item.use==Use.WARM:
		if p.current and p.current.anchored and p.current!=item.stamped:
			item.stamped = p.current
			item.signatures.clear()
			item.replied.clear()
			item.design = _porch._story._home._pattern(p.current,Art.PAINT[item.origin])
			_porch._story._home._show(item.inset,item.design)
			if not _away and p.pose.origin.distance_squared_to(_wind.player.global_position)<64.:
				_porch._story.remember("CLOTH_WIND")
		elif not p.current:
			item.stamped = null
	if item.batch.name in Matter.FLOWERING and item.next_seed<=_now and not item.afloat and item.holder<0:
		if p.current and p.current.anchored:
			var path := p.current
			var root := path.spine(fposmod(_now*4.3+p.phase,TAU))
			if root.y-_river.valley.waterline(root.z)<8.:
				_sow.call(root,0,1)
				item.next_seed = _now+.51
		elif p.state==Parts.State.RESTING and not p.placed:
			var success: bool = _sow.call(p.pose.origin,0,1)
			item.next_seed = _now+(24. if success else .56)
	if not _away:
		_paint(item)


func _tick(dt: float) -> void:
	_river._tide_hour = _now
	for item in goods:
		# Dry, stationary shelf pieces have no motion or water exchange during catch-up.
		# Sample their temperature at the end and resume immediately on any handoff.
		var p := item.piece
		if _away and _slice>0 and p.placed and not item.windborne and not item.afloat and item.holder<0 and p.state==Parts.State.RESTING and item.wet<=0. and p.matter.state==&"REST" and p.matter.region==Matter.zone(p.pose.origin):
			continue
		_weather(item,dt)
	interval.emit(dt,_now,_away)
	for c in crew:
		for j in range(c.id):
			_meet(c,crew[j])
		_decide(c)


func advance(delta: float,now: float) -> void:
	_quiet -= delta
	# Long waits use the same needs and encounters without replaying poses or gusts.
	if now-_now>.05:
		_away = true
		var seconds := minf(now-_now,168.)*_porch._story._home.village.sky.day_seconds/24.
		var steps := mini(1536,ceili(seconds/1.5))
		var hours := (now-_now)/steps
		for j in steps:
			_slice = steps-j-1
			_now += hours
			for c in crew:
				_move(c,seconds/steps)
				_position(c,0.)
			_tick(seconds/steps)
		_away = false
	_now = now
	_paper.emission = Color("ff7d29")*_porch._story._home.village.sky.dusk*1.42
	_river.punts.clear()
	for c in crew:
		_move(c,delta)
		_position(c,delta)
		_pose(c,delta)
		if c.hull.visible and c.speed>.1 and _river.punts.size()<3:
			var stern := c.hull.to_global(Vector3.BACK*.92)
			_river.punts.append(Vector4(stern.x,stern.z,c.hull.rotation.y+PI,minf(.88,c.speed*.61)))
	_scan -= delta
	if _scan<=0.:
		_tick(.24)
		_scan = .24
	for item in goods:
		if item.holder>=0 and item.piece.state==Parts.State.ATTACHED and not item.piece.current:
			_hold(crew[item.holder],item)
	for batch in _batches:
		batch.advance(_wind,delta)
	traces.begin()
	for item in goods:
		if not item.piece.dormant and item.piece.pose.origin.distance_squared_to(_wind.player.position)<100.:
			traces.decorate(item.piece.pose,item.piece.matter)
		if item.inset and item.inset.visible:
			item.inset.transform = item.piece.pose*Transform3D(Basis.IDENTITY,Vector3.UP*.045)
	traces.finish()
	visitors.advance(delta)
	for shade in _awnings:
		if shade.global_position.distance_squared_to(_wind.player.global_position)<3600.:
			var air := _wind.sample_at(shade.global_position)
			shade.rotation.z = clampf(.045*sin(_wind.elapsed*3.+shade.global_position.z)-air.y*.12-air.x*.063,-.51,.51)


func snapshot() -> Dictionary:
	var people: Array = []
	var objects: Dictionary = {}
	for c in crew:
		people.append([c.z,c.way,c.idle,c.tired,c.needs,c.friends,c.met,c.last,c.print])
	for item in goods:
		var p := item.piece
		if p.dormant:
			continue
		var holder := item.holder if p.state==Parts.State.ATTACHED else -1
		objects[str(item.batch.name,item.index)] = [holder,item.wet,item.history,item.known,item.since,item.next_seed,
			p.pose,p.velocity,p.state,p.state==Parts.State.RESTING and p in _river.floating_parts(),p.placed,p.phase,item.landing,item.design,item.owner,item.borrowed,item.berth,p.matter.snapshot(),item.signatures,item.replied]
	return {"people":people,"objects":objects,"clock":_now,"patterns":_patterns}


func restore(data: Dictionary) -> void:
	if data.is_empty():
		_now = _porch._story._now()
		return
	_now = data.clock
	for c in crew:
		var row: Array = data.people[c.id]
		c.z = row[0]
		c.way = row[1]
		c.idle = row[2]
		c.tired = row[3]
		c.needs = row[4]
		c.friends.assign(row[5])
		c.met.assign(row[6])
		c.last = row[7]
		c.print = row[8]
		_patterns[c.id] = data.patterns[c.id]
		_porch._story._home._show(c.pennant,c.print)
		_porch._story._home._show(_hangings[c.id],_patterns[c.id])
		_position(c,0.)
	for item in goods:
		var key := str(item.batch.name,item.index)
		if not data.objects.has(key):
			continue
		var row: Array = data.objects[key]
		item.holder = row[0]
		item.wet = row[1]
		item.history.assign(row[2])
		item.known.assign(row[3])
		item.since = row[4]
		item.next_seed = row[5]
		var p := item.piece
		p.pose = row[6]
		item.from = p.pose.origin
		p.velocity = row[7]
		p.state = row[8]
		p.placed = row[10]
		p.phase = row[11]
		item.landing = row[12] if item.holder>=0 else -1
		item.design = row[13]
		if row.size()>19:
			item.signatures = row[18]
			item.replied = row[19]
		if item.inset:
			_porch._story._home._show(item.inset,item.design)
		item.owner = row[14]
		item.borrowed = row[15]
		item.berth = row[16]
		if row.size()>17:
			p.matter.restore(row[17])
		p.sensitivity = p.matter.resistance()
		if item.holder<0 and p.state==Parts.State.ATTACHED:
			p.lift(null)
		_river.floating_parts().erase(p)
		if row[9] and p.state==Parts.State.RESTING:
			_river.floating_parts().append(p)
		if item.holder>=0:
			p.carrier = crew[item.holder].hull
			_hold(crew[item.holder],item)
		_paint(item)
