extends RefCounted

const Days := preload("days_out.gd")
const Hearths := preload("home_life.gd")
const Tables := preload("common_tables.gd")
const Scent := preload("res://systems/wind/fragrance.gd")
const Memory := preload("social_memory.gd")
const Art := preload("herb_art.gd")

class Keepsake:
	var bundle := Vector4.ZERO
	var familiar := Vector4.ZERO
	var gathered := -12.
	var breathed := -12.
	var shared := -24.
	var giver := -1
	var flowers := 0
	var gifts := 0
	var pose := .0

class Sill:
	var bouquet := Vector4.ZERO
	var last := -24.
	var visitor := -1
	var wreath := Vector4.ZERO
	var received := 0

var people: Array[Keepsake] = []
var sills: Array[Sill] = []
var days: Days
var _display: MultiMesh
var _used := 0
var _rooms: Dictionary[Hearths.Room,int] = {}


func setup(root: Node3D,walks: Days) -> void:
	days = walks
	for person in days.people:
		people.append(Keepsake.new())
	for r in days.hearths.rooms:
		_rooms[r] = sills.size()
		sills.append(Sill.new())
	_display = Art.batch(root,Art.posy(),people.size()+sills.size()*7)
	days.flower_visit.connect(home)
	days.encounter.connect(exchange)
	days.flower_affinity = affinity


func reset() -> void:
	for j in people.size(): people[j] = Keepsake.new()
	for j in sills.size(): sills[j] = Sill.new()
	_display.visible_instance_count = 0


func _remember(a: Days.Local,b: Days.Local,hour: float) -> void:
	if a==b: return
	for person: Days.Local in [a,b]:
		var other := a if person==b else b
		person.social.remember(other.id,Memory.Moment.FLOWERS,person.route,hour,.108)
		person.lonely *= .74
		person.glance = other.body.position+Vector3.UP*1.31
		person.pause = maxf(person.pause,1.41)
		people[person.id].shared = hour


func affinity(a: Days.Local,host: Days.Local) -> float:
	var offer := people[a.id]
	if offer.giver==host.id or offer.bundle.length_squared()<.032: return .0
	var favourite := (host.id+host.home)%4
	return minf(.31,offer.bundle[favourite]*.39+people[host.id].familiar.dot(offer.bundle)*.57)


func exchange(a: Days.Local,b: Days.Local,hour: float) -> void:
	var left := people[a.id]
	var right := people[b.id]
	if hour-maxf(left.shared,right.shared)<4.8: return
	if a.social.quiet_until>hour or b.social.quiet_until>hour: return
	if maxf(Scent.amount(left.bundle),Scent.amount(right.bundle))<.21: return
	var donor := a if Scent.amount(left.bundle)>Scent.amount(right.bundle) else b
	var friend := b if donor==a else a
	var src := people[donor.id]
	var dst := people[friend.id]
	if src.giver==friend.id or donor.social.feeling(friend.id,hour)<.23: return
	var share := Scent.absorb(dst.bundle,src.bundle*.46)
	if Scent.amount(share)<.04: return
	src.bundle -= share
	dst.bundle += share
	dst.giver = donor.id
	if friend.thank<0: friend.thank = donor.id
	dst.familiar = dst.familiar.lerp(src.bundle,.27)
	src.gifts += 1
	_remember(donor,friend,hour)


func home(a: Days.Local,r: Hearths.Room,hour: float) -> void:
	var memory := people[a.id]
	var sill := sills[_rooms[r]]
	if not days._bedtime(a) and hour-memory.breathed>.92:
		var flowers := sill.bouquet+sill.wreath
		if flowers.length_squared()>.018: inhale(a,flowers,r.leaf.global_position,hour)
	if Scent.amount(memory.bundle)<.065: return
	if hour-sill.last<.21: return
	var gift := Scent.absorb(sill.bouquet,memory.bundle)
	if Scent.amount(gift)<.025: return
	sill.bouquet += gift
	sill.last = hour
	sill.visitor = a.id
	sill.received += 1
	memory.bundle -= gift
	memory.familiar = memory.familiar.lerp(sill.bouquet,.42)
	if a.social.visit>=0 and a.social.visit!=a.id:
		var host := days.people[a.social.visit]
		_remember(a,host,hour)
		if host.thank<0: host.thank = a.id
	a.glance = r.leaf.global_position
	a.pause = maxf(1.14,a.pause)


func inhale(a: Days.Local,mix: Vector4,source: Vector3,hour: float) -> bool:
	var memory := people[a.id]
	if hour-memory.breathed<.54 or a.social.quiet_until>hour or a.heading_out: return false
	if a.indoors and days._bedtime(a): return false
	if a.action==Days.Hobby.RIDE or a.crossing: return false
	var favourite := (a.id+a.home)%4
	mix /= maxf(1.,Scent.amount(mix))
	var strength := Scent.amount(mix)
	var recognition := memory.familiar.dot(mix)
	if strength+mix[favourite]*.49+recognition<.092+.093*a.social.reserve: return false
	memory.breathed = hour
	memory.pose = 2.14
	memory.familiar = memory.familiar.lerp(mix,.34)
	a.glance = source
	a.pause = maxf(a.pause,1.48)
	a.tired = maxf(.0,a.tired-.044-.081*recognition)
	var partner := a.social.partner
	if partner>=0 and not days._bedtime(days.people[partner]) and hour-memory.shared>2. and days.people[partner].body.position.distance_squared_to(a.body.position)<10.:
		var friend := days.people[partner]
		if hour-people[partner].shared>2. and friend.social.quiet_until<=hour:
			_remember(a,friend,hour)
			people[partner].pose = 1.62
			people[partner].familiar = people[partner].familiar.lerp(mix,.23)
	return true


func age() -> void:
	for k in people:
		k.familiar *= .983
		k.bundle *= .93
		if Scent.amount(k.bundle)<.016: k.bundle = Vector4.ZERO
	for j in sills.size():
		var window := sills[j]
		var r := days.hearths.rooms[j]
		var loss := window.bouquet*(.12+.13*r.warmth+.11*r.drying)
		window.bouquet -= loss
		window.wreath *= .928
		r.soil = minf(3.,r.soil+Scent.amount(loss)*.74)
		if r.seed>=0: r.sprout = minf(1.,r.sprout+Scent.amount(loss)*.39)
		if Scent.amount(window.bouquet)<.015: window.bouquet = Vector4.ZERO


func _posy(p: Vector3,frame: Basis,mix: Vector4,size_m: float) -> void:
	if _used>=_display.instance_count: return
	_display.set_instance_transform(_used,Transform3D(frame.scaled_local(Vector3.ONE*size_m),p))
	_display.set_instance_color(_used,Scent.tint(mix))
	_used += 1


func draw(dt: float,eye: Vector3) -> void:
	_used = 0
	for j in people.size():
		var a := days.people[j]
		var k := people[j]
		k.pose = maxf(.0,k.pose-dt)
		if not a.body.visible or a.body.position.distance_squared_to(eye)>900.: continue
		if k.pose>.0: a.body.inhale(k.pose,k.bundle.length_squared()>.001 and not a.package and not a.hook)
		if k.bundle.length_squared()<.001 or a.package or a.hook or a.action==Days.Hobby.RIDE: continue
		var arm := a.body.forearms[0]
		_posy(arm.to_global(Vector3(.0,-.26,-.043)),a.body.global_basis,k.bundle,.63+.58*Scent.amount(k.bundle))
	for j in sills.size():
		var r := days.hearths.rooms[j]
		if r.root.global_position.distance_squared_to(eye)>676.: continue
		var s := sills[j]
		if s.bouquet.length_squared()>.0004:
			_posy(r.root.to_global(r.desk+Vector3(-.37,.216,.09)),r.root.global_basis,s.bouquet,.76+Scent.amount(s.bouquet))
		if s.wreath.length_squared()<.001: continue
		for k in 6:
			var angle := TAU*k/6.
			var point := Vector3(-r.width*.61+.24*cos(angle),1.86+.24*sin(angle),2.13)
			_posy(r.root.to_global(point),r.root.global_basis*Basis(Vector3.BACK,angle-PI*.5),s.wreath,.64)
	_display.visible_instance_count = _used


func snapshot() -> Array:
	var residents := []
	var rooms := []
	for k in people:
		residents.append([k.bundle,k.familiar,k.gathered,k.breathed,k.shared,k.giver,k.flowers,k.gifts])
	for s in sills:
		rooms.append([s.bouquet,s.last,s.visitor,s.wreath,s.received])
	return [residents,rooms]


func restore(rows: Array) -> void:
	reset()
	if rows.size()!=2: return
	for j in mini(people.size(),rows[0].size()):
		var k := people[j]
		var row: Array = rows[0][j]
		k.bundle = row[0]
		k.familiar = row[1]
		k.gathered = row[2]
		k.breathed = row[3]
		k.shared = row[4]
		k.giver = row[5]
		k.flowers = row[6]
		k.gifts = row[7]
	for j in mini(sills.size(),rows[1].size()):
		var s := sills[j]
		var row: Array = rows[1][j]
		s.bouquet = row[0]
		s.last = row[1]
		s.visitor = row[2]
		s.wreath = row[3]
		s.received = row[4]
