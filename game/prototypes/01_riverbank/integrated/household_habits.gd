extends RefCounted

const Shift := preload("workshop_shift.gd")
const Days := preload("days_out.gd")
const Rooms := preload("home_life.gd")
const Memory := preload("social_memory.gd")
const Sounds := preload("close_sounds.gd")
const Pastime := Days.Hobby
const Moment := Memory.Moment
const FOOD := [Rooms.Tables.CRAFT.MILL,Rooms.Tables.CRAFT.SALT,Rooms.Tables.CRAFT.TEA]
enum Gesture { NONE, WAVE, SERVE, WARM, FOLD, SHADE, EXAMINE, LISTEN, PUZZLED, STARTLED, CATCH_BREATH, FAN }

var signs := preload("door_signs.gd").new()
var days: Days
var sound: Sounds
var _delay := .0
var _passing: Array[Days.Local] = []


func setup(walks: Days,voices: Sounds) -> void:
	days = walks
	signs.setup(walks)
	sound = voices
	days.encounter.connect(_meet)
	days.elapsed_step.connect(_elapsed_step)
	days.hearths.knot_stirred.connect(_answer_knot)
	days.flower_visit.connect(_housework)
	days.at_bench.connect(_bench)
	days.at_table.connect(_wrap)
	days.home_arrival.connect(_arrival)
	days.after_meal.connect(_pack)


func _answer_knot(room: Rooms.Room,hour: float) -> void:
	if room.answered or days._quiet>.0 or days._homes._trade._porch._story.caption_time>.0: return
	for id in room.company:
		var a := days.people[id]
		if a.room!=room or not a.body.visible or a.heading_out or a.lying>.0 or a.bed_step>0 or days._bedtime(a): continue
		if a.freight or a.unpacking or a.rhythm.gesture>.0 or a.source_bed>=0 or a.dish>=0 or a.social.quiet_until>hour: continue
		if not _near(a.body.position): continue
		room.answered = true
		room.remembered = hour
		a.rhythm.know_wind(hour,"WIND_KNOT")
		a.glance = room.wind_knot.global_position
		a.pause = 2.4
		a.heart.attention = -1
		a.heart.smile = .89
		a.heart.seen = hour
		_hand(a,Gesture.WAVE,2.32)
		days._say(a,"KNOT_HELLO")
		return


func _elapsed_step(seconds: float,hour: float) -> void:
	Shift.advance(days,seconds,hour,true)


func reset() -> void:
	signs.reset()
	_delay = .0
	_passing.clear()


func _near(p: Vector3) -> bool:
	return p.distance_squared_to(days._wind.player.position)<100.


func _hand(a: Days.Local,task: Gesture,duration := 2.7) -> void:
	if not a.body.visible or a.package or a.hook or a.source_bed>=0: return
	if a.action in [Pastime.RIDE,Pastime.KITE,Pastime.TEND] and not a.indoors: return
	a.rhythm.task = task
	a.rhythm.gesture_age = .0
	a.rhythm.gesture = duration


func _bond(a: Days.Local,b: Days.Local,hour: float,kind: Moment,strength: float) -> void:
	for person: Days.Local in [a,b]:
		var friend := b if person==a else a
		person.social.remember(friend.id,kind,person.route,hour,strength)
		person.rhythm.remember(friend.id,hour)
		person.lonely *= .61
		person.friends[friend.id] = minf(1.,person.friends.get(friend.id,.0)+strength*.57)


func _meet(a: Days.Local,b: Days.Local,hour: float) -> void:
	if a.social.quiet_until>hour or b.social.quiet_until>hour: return
	if a.rhythm.expected==b.id and a.rhythm.rendezvous<=hour: return
	if not a.indoors and not b.indoors and a.route==b.route and not a.crossing and not b.crossing:
		_exchange(a,b,hour)
	var kin := a.room==b.room
	if a.route!=b.route or a.crossing or b.crossing: return
	if a.social.feeling(b.id,hour)>.19 or kin:
		var receiver := a if a.tired>b.tired else b
		var friend := b if receiver==a else a
		if receiver.tired>.56 and friend.rhythm.care>.37 and hour-friend.rhythm.offered>2.:
			receiver.tired *= .68
			friend.rhythm.offered = hour
			_bond(a,b,hour,Moment.COMPANY,.084)
			_hand(friend,Gesture.WAVE)
		for person: Days.Local in [a,b]:
			var other := a if person==b else b
			var k := other.favourite
			person.rhythm.leaning[k] = minf(.5,person.rhythm.leaning[k]+person.rhythm.curiosity*.069)
	if kin or a.home!=b.home or a.home!=a.route or a.indoors or b.indoors: return
	if a.rhythm.expected>=0 or b.rhythm.expected>=0: return
	if a.heart.hurt==b.id or b.heart.hurt==a.id: return
	if minf(a.social.feeling(b.id,hour),b.social.feeling(a.id,hour))<.23: return
	if maxf(a.rhythm.part_at,b.rhythm.part_at)>hour-9.: return
	if maxf(a.tired,b.tired)>.84 or maxf(a.hunger,b.hunger)>.81: return
	var occasion := hour+.81+.65*(a.rhythm.patience+b.rhythm.patience)
	if fposmod(occasion,24.)>18.3 or floorf(occasion/24.)>floorf(hour/24.): occasion = floorf(hour/24.)*24.+32.1
	for person: Days.Local in [a,b]:
		person.rhythm.expected = b.id if person==a else a.id
		person.rhythm.rendezvous = occasion
		person.rhythm.part_at = occasion+2.4+minf(a.rhythm.patience,b.rhythm.patience)
	var giver := a if a.rhythm.care+b.hunger>b.rhythm.care+a.hunger else b
	var friend := b if giver==a else a
	if giver.rhythm.care<.32 or giver.rhythm.bundle>=0 or giver.rhythm.harvest>0: return
	if giver.package or giver.source_bed>=0 or giver.hook or giver.hunger>.68: return
	if friend.hunger<.21 and friend.tired<.38 and friend.lonely<.4: return
	if days.tables.supply(a.route)>.46: giver.rhythm.sharing_with = friend.id


# A promise reserves no food. The table may be empty by the time they get there.
func _wrap(a: Days.Local,hour: float) -> void:
	var h := a.rhythm
	var id := h.sharing_with
	h.sharing_with = -1
	if id<0 or h.expected!=id or h.bundle>=0 or a.package or a.source_bed>=0: return
	var friend := days.people[id]
	if friend.rhythm.expected!=a.id or hour>h.part_at or days._bedtime(a): return
	_portion(a,id,hour)
	if h.bundle>=0:
		h.sharing_with = id
		a.stop = hour+.09


func _share(a: Days.Local,b: Days.Local,hour: float) -> void:
	var h := a.rhythm
	if h.sharing_with!=b.id: return
	h.sharing_with = -1
	if h.bundle<0 or hour-h.packed_at>7. or b.hunger<.14 or hour-b.last_meal<2.1: return
	var dish := h.bundle
	h.bundle = -1
	h.packed_for = -1
	b.last_meal = hour
	b.meals += 1
	b.hunger *= .14
	b.savour[dish] = minf(1.,b.savour[dish]+.09)
	b.thank = a.id
	b.dish = dish
	_bond(a,b,hour,Moment.GIFT,.18)
	_hand(a,Gesture.SERVE)
	_hand(b,Gesture.WARM)
	if _near(a.body.position):
		sound.hit(b.body.position+Vector3.UP,Sounds.Kind.BOWL,.18)
		if a.bench>.95 and b.bench>.95 and a.body.visible and b.body.visible:
			h.passing_to = b.id
			h.passing_age = .0
			_passing.append(a)


func _bench(a: Days.Local,hour: float) -> void:
	var h := a.rhythm
	var b := days.people[h.expected]
	if hour>h.part_at or b.rhythm.expected!=a.id: return
	if b.crossing or b.indoors or b.route!=a.route or b.homeward: return
	if b.action!=Pastime.REST or absf(b.at-a.at)>.34 or hour<h.rendezvous: return
	if a.body.position.distance_squared_to(b.body.position)>6.25: return
	if (a.body.visible and a.bench<.95) or (b.body.visible and b.bench<.95): return
	_bond(a,b,hour,Moment.BENCH,.21)
	for person: Days.Local in [a,b]:
		var friend := b if person==a else a
		person.rhythm.expected = -1
		person.heart.waiting = -1
		person.heart.regard(friend.id,hour,.94)
		person.rhythm.meetings += 1
		person.stop = hour+.21+person.rhythm.patience*.32
		person.tired *= .51
		person.glance = friend.body.position+Vector3.UP
		person.pause = 2.7
		_hand(person,Gesture.LISTEN)
	_exchange(a,b,hour)
	_share(a,b,hour)
	_share(b,a,hour)
	days._talk(a,b)


# Leave a full helping for the next diner before wrapping anything to take home.
func _pack(a: Days.Local,hour: float) -> void:
	var h := a.rhythm
	var r := a.room
	if h.sharing_with>=0 or h.bundle>=0 or a.package or a.source_bed>=0 or a.route!=a.home or r.saved_for>=0: return
	if r.pantry.x+r.pantry.y+r.pantry.w>.76 or hour-h.packed_at<5.: return
	var guest := -1
	var need := .77-.41*h.care
	for id in r.family:
		var kin := days.people[id]
		if id==a.id or kin.rhythm.bundle>=0 or kin.route!=a.home: continue
		if kin.hunger>need:
			need = kin.hunger
			guest = id
	if guest>=0: _portion(a,guest,hour)


func _portion(a: Days.Local,guest: int,hour: float) -> void:
	var h := a.rhythm
	var table := days.tables.places[a.route]
	var best := -1.
	for k: int in FOOD:
		if table.pantry[k]<.74: continue
		var taste := days.people[guest].savour[k]+.14*table.pantry[k]
		if taste>best:
			h.bundle = k
			best = taste
	if h.bundle<0: return
	table.pantry[h.bundle] -= .37
	h.packed_for = guest
	h.packed_at = hour
	days.tables._show(table)
	_hand(a,Gesture.FOLD)
	if a.body.visible and _near(a.body.position): sound.hit(a.body.position+Vector3.UP,Sounds.Kind.FOLD,.18)


func _arrival(a: Days.Local,r: Rooms.Room,hour: float) -> void:
	var h := a.rhythm
	if r.cat and a.room==r and not a.freight and hour-r.cat_fed>8. and hour-h.fish_for_cat<4. and not days._bedtime(a):
		h.fish_for_cat = -1000.
		r.cat_fed = hour
		r.keeper = a.id
		r.pounce = .0
		a.glance = r.fish.global_position
		a.pause = 1.65
		_hand(a,Gesture.SERVE,1.54)
		if a.body.visible: days._say(a,"CAT_FISH")
	elif r.cat and a.room==r and not a.freight and not days._bedtime(a) and hour-r.welcome>1.:
		r.welcome = hour
		r.flick = .73
		if a.body.visible and h.bundle<0 and a.dish<0:
			a.glance = r.cat.global_position
			a.pause = 1.65
			_hand(a,Gesture.WAVE,1.56)
			if r.playmate==a.id and hour-r.played<48.: days._say(a,"CAT_WAITS")
			elif hour-r.familiar<48.: days._say(a,"CAT_WOOL")
	if a.room==r and h.bundle>=0:
		h.sharing_with = -1
		var intended := h.packed_for
		var fresh := hour-h.packed_at<=7.
		if fresh and r.saved_for<0 and r.family.has(intended) and intended!=a.id and days.people[intended].hunger>.32:
			# The portion was already taken from the public table. Set it aside
			# directly, without also adding it to the household pantry.
			_reserve(r,a,intended,h.bundle,hour)
			h.brought_home += 1
			if a.body.visible: days._say(a,"KEPT_SUPPER")
		elif not fresh or r.pantry[h.bundle]>2.63:
			r.soil = minf(3.,r.soil+.23)
		else:
			r.pantry[h.bundle] += .37
			r.donors[h.bundle] = a.id
			h.brought_home += 1
			days.tables._show(r)
			_hand(a,Gesture.SERVE)
		h.bundle = -1
		h.packed_for = -1
	if days._bedtime(a) or a.social.quiet_until>hour: return
	for id in r.company:
		if a.id==id: continue
		var b := days.people[id]
		if b.heading_out or days._bedtime(b) or b.social.quiet_until>hour: continue
		if a.room!=b.room or hour-a.rhythm.remembered<1. and a.rhythm.old_friend==id: continue
		_bond(a,b,hour,Moment.COMPANY,.068)
		b.glance = a.body.position+Vector3.UP*1.4
		b.pause = 2.05
		_hand(b,Gesture.WAVE)
		break


func _expire(r: Rooms.Room,hour: float) -> void:
	if r.saved_for<0 or hour-r.set_at<7.+2.*days._season.w: return
	r.soil = minf(3.,r.soil+.23)
	r.cover = minf(1.,r.cover+.046)
	r.spoilt += 1
	r.saved_for = -1
	r.cook = -1
	r.dish = -1


func _plate(a: Days.Local,r: Rooms.Room,hour: float) -> void:
	if r.saved_for>=0 or hour-r.set_at<2.5 or a.hunger>.72: return
	var need := .49-.16*a.rhythm.care
	var recipient := -1
	for id in r.family:
		if a.id==id or r.company.has(id): continue
		var kin := days.people[id]
		var weight: float = kin.hunger*.78+kin.tired*.21+a.friends.get(id,.0)*.17
		if kin.homeward: weight += .25
		if kin.route!=r.route: weight -= .21
		if weight>need:
			need = weight
			recipient = id
	if recipient<0: return
	var best := -1.
	var k := -1
	for dish: int in FOOD:
		if r.pantry[dish]<.37: continue
		var score := days.people[recipient].savour[dish]+minf(1.,r.pantry[dish])*.28
		if score>best:
			k = dish
			best = score
	if k<0: return
	r.pantry[k] -= .37
	_reserve(r,a,recipient,k,hour)


func _reserve(r: Rooms.Room,a: Days.Local,recipient: int,k: int,hour: float) -> void:
	r.cook = a.id
	r.saved_for = recipient
	r.dish = k
	r.set_at = hour
	r.portions += 1
	r.warmth = maxf(.68,r.warmth)
	days.tables._show(r)
	_hand(a,Gesture.SERVE)
	if a.body.visible and _near(r.root.global_position): sound.hit(r.root.to_global(r.desk),Sounds.Kind.BOWL,.22)


func _housework(a: Days.Local,r: Rooms.Room,hour: float) -> void:
	_expire(r,hour)
	if a.social.visit>=0: return
	if r.saved_for==a.id and hour-a.last_meal>2.1 and a.hunger>.32:
		var donor := days.people[r.cook]
		a.dish = r.dish
		a.meals += 1
		a.last_meal = hour
		a.hunger *= .12
		a.savour[r.dish] = minf(1.,a.savour[r.dish]+.12)
		a.tired *= .69
		a.thank = donor.id
		a.social.remember(donor.id,Moment.SUPPER,r.route,hour,.23)
		a.rhythm.remember(donor.id,hour)
		a.friends[donor.id] = minf(1.,a.friends.get(donor.id,.0)+.17)
		r.warmth = maxf(r.warmth,.58)
		r.last = hour
		r.served += 1
		r.served_late += 1
		r.soil = minf(3.,r.soil+.18)
		r.saved_for = -1
		r.cook = -1
		r.dish = -1
		_hand(a,Gesture.WARM)
		if a.body.visible and _near(r.root.global_position): sound.hit(r.root.to_global(r.desk),Sounds.Kind.BOWL,.16)
	elif not days._bedtime(a):
		if not _prepare_store(a,r,hour): _plate(a,r,hour)
		if r.linen_ready(hour) and a.rhythm.gesture<=.0 and a.dish<0 and a.source_bed<0 and not a.heading_out:
			if r.root.to_local(a.body.position).distance_squared_to(r.by_window())<.08:
				r.folded = true
				r.folding = 2.2 if a.body.visible else .0
				a.glance = r.towel.global_position
				a.pause = 2.2
				a.stop = maxf(a.stop,hour+.044)
				_hand(a,Gesture.FOLD,a.pause)
				if a.body.visible and _near(a.body.position):
					sound.hit(a.body.position+Vector3.UP,Sounds.Kind.FOLD,.18)
					days._say(a,"LINEN_DRY")
		elif r.cat and r.at_board<0 and not a.heading_out and a.dish<0 and a.source_bed<0 and a.rhythm.gesture<=.0:
			_play_with_cat(a,r,hour)


func _play_with_cat(a: Days.Local,r: Rooms.Room,hour: float) -> void:
	if hour-r.cat_fed<.16 or not a.body.visible or a.room!=r or a.package or a.freight or a.unpacking or a.hunger>.65 or a.tired>.78: return
	var feet := r.root.to_local(a.body.position)
	if feet.y>.18 or feet.x<.0: return
	var spot := (feet+Vector3(-.37,.0,.19)).clamp(Vector3(.35,.05,.27),Vector3(r.width-.5,.05,1.32))
	if hour-r.played<3. or r.pounce>.0 or r.roll.length_squared()>.02 or feet.distance_squared_to(r.wool.position)>1.32: return
	r.cushion = spot
	r.playmate = a.id
	r.played = hour
	r.pounce = 3.2
	r.roll = Vector3(-1.36 if r.wool.position.x>r.width*.48 else 1.36,0,.64 if r.wool.position.z<.91 else -.64)
	a.glance = r.wool.global_position
	a.pause = 2.2
	a.heart.smile = .83
	a.lonely = maxf(.0,a.lonely-.12)
	_hand(a,Gesture.SERVE,1.54)
	if _near(a.body.position):
		sound.hit(r.wool.global_position,Sounds.Kind.CLOTH,.12)
		days._say(a,"CAT_ROLL")


# A second member of the household can cook a stored crop for its picker.
func _prepare_store(cook: Days.Local,r: Rooms.Room,hour: float) -> bool:
	if r.saved_for>=0 or r.stores<=0 or r.pickers.is_empty() or hour-r.set_at<2.5: return false
	if cook.hunger>.67 or cook.dish>=0 or cook.room!=r or cook.heading_out or r.fire<.31: return false
	var picker := r.pickers[0]
	if picker==cook.id or not r.family.has(picker): return false
	var kin := days.people[picker]
	if kin.hunger<.38 or hour-kin.last_meal<2.1 or kin.route!=r.route: return false
	if not (r.company.has(picker) or kin.homeward) or days._bedtime(kin): return false
	r.pickers.remove_at(0)
	r.stores -= 1
	_reserve(r,cook,picker,Rooms.Tables.CRAFT.MILL,hour)
	if cook.body.visible: days._say(cook,"HARVEST_SUPPER")
	return true


# A reply needs a free moment on the same path. Never displace another conversation.
func _exchange(a: Days.Local,b: Days.Local,hour: float) -> void:
	if a.body.position.distance_squared_to(b.body.position)>6.25: return
	for p: Days.Local in [a,b]:
		if p.action not in [Pastime.WALK,Pastime.REST,Pastime.GATHER,Pastime.DINE]: return
		if p.homeward or p.package or p.hook or p.lying>.0 or p.heading_out: return
		if hour-p.heart.turn_at<.05: return
		if p.social.partner>=0 and p.social.partner!=(b.id if p==a else a.id): return
	a.heart.converse(b.id,hour,false)
	b.heart.converse(a.id,hour,true)


# Take an empty bench along the path without breaking a later appointment.
func _offer_seat(walker: Days.Local,friend: Days.Local,hour: float) -> bool:
	if walker.tired<.51 or friend.rhythm.care<.42: return false
	var route := walker.route
	var spot := walker.spot
	for p: Days.Local in [walker,friend]:
		var ahead := (spot-p.at)*p.direction
		if ahead<.0 or ahead>12. or p.rhythm.expected>=0 or p.rhythm.harvest>0: return false
		if p.source_bed>=0 or p.rhythm.bundle>=0 or days._bedtime(p) or p.route!=p.home: return false
	if days.walks.sheltered[route]==0 and days._wind.climate.rainfall(days.walks.rests[route])>.36: return false
	for p in days.people:
		if p.route!=route: continue
		if p.rhythm.expected>=0 and p.rhythm.rendezvous<hour+.36 and p.rhythm.part_at>=hour: return false
		if p.bench>.0 or (not p.indoors and not p.homeward and p.action==Pastime.REST): return false
	days._part(walker,false)
	for p: Days.Local in [walker,friend]:
		days._begin(p,Pastime.REST)
		p.spot = spot
		p.rhythm.expected = friend.id if p==walker else walker.id
		p.rhythm.rendezvous = hour
		p.rhythm.part_at = hour+.72
		p.stop = p.rhythm.part_at
		p.pause = 1.32
		p.glance = days.walks.rests[route]+Vector3.UP*.65
	_hand(friend,Gesture.WAVE,1.28)
	days._say(friend,"BENCH_AHEAD")
	return true


# A pair can take a breather on a climb, even outside the camera's draw range.
func _climb(a: Days.Local,hour: float) -> void:
	var id := a.social.partner
	if id<=a.id or id>=days.people.size(): return
	var b := days.people[id]
	if b.social.partner!=a.id or b.route!=a.route or b.direction!=a.direction: return
	if minf(a.social.together_until,b.social.together_until)-hour<.08: return
	if a.body.position.distance_squared_to(b.body.position)>5.76: return
	var walker := a if a.tired>=b.tired else b
	var friend := b if walker==a else a
	if walker.tired<.34 or friend.rhythm.care<.32: return
	for p: Days.Local in [a,b]:
		if p.action not in [Pastime.WALK,Pastime.GATHER] or p.indoors or p.crossing or p.homeward: return
		if p.pause>.0 or p.hunger>.8 or p.package or p.hook or p.heading_out or p.tending_until>hour: return
		if p.rhythm.gesture>.0 or hour-p.rhythm.last_pause<.84 or p.social.quiet_until>hour: return
	var lane := days.paths.tracks[walker.route] as Curve3D
	var here := lane.sample_baked(walker.at)
	var ahead := lane.sample_baked(clampf(walker.at+walker.direction*2.,0.,lane.get_baked_length()))
	if days._wind.climate.rainfall(here)>.53: return
	if _offer_seat(walker,friend,hour): return
	if ahead.y-here.y<.26: return
	var duration := 2.8+1.46*friend.rhythm.patience
	_bond(a,b,hour,Moment.CARE,.069)
	for person: Days.Local in [a,b]:
		var other := a if person==b else b
		person.pause = duration
		person.glance = other.body.position+Vector3.UP*1.43
		person.rhythm.last_pause = hour
		person.rhythm.pause_count += 1
		person.heart.regard(other.id,hour,.62)
		person.tired = maxf(.0,person.tired-(.115 if person==walker else .044))
	_exchange(friend,walker,hour)
	_hand(walker,Gesture.CATCH_BREATH,duration)
	_hand(friend,Gesture.LISTEN,duration)
	if friend.body.visible and _near(friend.body.position):
		days._say(friend,"REST_HERE")
		sound.hit(here+Vector3.UP*1.35,Sounds.Kind.EXHALE,.29)


func _pause(a: Days.Local,hour: float) -> void:
	var h := a.rhythm
	if a.pause>.0 or h.gesture>.0 or a.social.partner>=0 or hour-h.last_pause<1.3 or a.homeward: return
	if a.action==Pastime.REST and (a.bench<.96 or h.expected>=0 or a.dish>=0 or hour-h.thanked_at<.65): return
	if a.package or a.crossing or a.hook or a.hunger>.76 or a.heading_out: return
	if a.action not in [Pastime.WALK,Pastime.GATHER,Pastime.REST]: return
	var p := a.body.position+Vector3.UP*1.28
	var gust := days._wind.disturbance(p)
	var point := p
	var task := Gesture.NONE
	var free := a.bench>.96 and a.tired>.22 and a.source_bed<0 and h.harvest==0
	var warm := days._season.w<.48 and days._wind.climate.sun>.46
	if free and warm and days._wind.climate.rainfall(p)<.12 and days._wind.sample_at(p).length_squared()<.49:
		point += days._wind.breeze
		task = Gesture.FAN
	elif gust.length_squared()>2.25:
		point -= gust.normalized()
		task = Gesture.SHADE
	elif days._season.w>.51 and a.body._shawl.visible:
		point += days._wind.breeze
		task = Gesture.WARM
	elif days._season.y>.42 and a.tired>.23:
		var index := days.grove.nearby(a.route,a.at)
		if index>=0 and days.grove.plots[index].growth>.56:
			point = days.grove.plots[index].position+Vector3.UP*1.4
			a.tired *= .61
			task = Gesture.SHADE
	elif days._wind.climate.sun>.59 and a.tired>.44 and h.patience>.45:
		point += Vector3.UP*.5+days._wind.breeze
		task = Gesture.SHADE
	else:
		var line := days.stitches.nearest(p,2.86)
		if line and h.curiosity>.38:
			point = line.points[-1]
			task = Gesture.EXAMINE
		elif a.seed>=0 and h.care>.4:
			point = a.body.to_global(Vector3(.23,1.31,-.27))
			task = Gesture.EXAMINE
		elif h.alone>24. and a.social.reserve>.46:
			point += days._wind.sample_at(p)
			task = Gesture.LISTEN
	if task==Gesture.NONE: return
	h.last_pause = hour
	h.pause_count += 1
	h.alone = .0
	a.pause = 1.28+2.2*h.patience
	a.glance = point
	a.tired = maxf(.0,a.tired-.04*h.patience)
	_hand(a,task,a.pause)
	if task==Gesture.FAN: days._say(a,"STILL_AIR")


# Only a direct puff that reaches the resting walker counts. A passing wake
# or a gust from another resident must not start a chain of acknowledgements.
func _cool_down(a: Days.Local,hour: float) -> void:
	if a.indoors or a.crossing or a.homeward or a.heading_out or a.dish>=0: return
	var h := a.rhythm
	if hour-h.thanked_at<.65 or h.expected>=0 or a.source_bed>=0 or h.harvest>0: return
	var seated := a.bench>.96 and a.action==Pastime.REST
	var resting := a.pause>=1.5 and h.gesture>.0 and h.task in [Gesture.SHADE,Gesture.CATCH_BREATH]
	if not seated and not resting: return
	if seated and a.stop-hour<.04: return
	if seated and (h.gesture>.0 or a.pause>.0) and not (h.gesture>.0 and h.task==Gesture.FAN): return
	if a.tired<.06 or a.hunger>.81 or a.jar.visible or a.thread.visible or h.bundle>=0 or a.package or a.hook: return
	var point := a.body.position+Vector3.UP*(1.14 if seated else 1.38)
	var breeze := days._wind.sample_at(point,false,true,true,true)
	if breeze.length_squared()<.09 or breeze.length_squared()>6.25: return
	if days._wind.climate.rainfall(point)>.41 or days._season.w>.48: return
	if seated and h.old_friend>=0:
		var neighbour := days.people[h.old_friend]
		if neighbour.route==a.route and neighbour.bench>.96 and hour-neighbour.rhythm.thanked_at<.03:
			a.heart.regard(neighbour.id,hour,.68)
			h.thanked_at = hour
			return
	h.thanked_at = hour
	h.know_wind(hour,"WIND_REST")
	if seated:
		h.cool_seat = a.route
		h.cooled_at = hour
	a.tired = maxf(.0,a.tired-.09-.06*h.patience)
	a.glance = point-breeze.normalized()*2.
	a.heart.smile = .93
	a.heart.seen = hour
	a.heart.attention = -1
	_hand(a,Gesture.WAVE,1.48)
	if not seated:
		var friend := days.people[a.social.partner] if a.social.partner>=0 else null
		if friend and friend.social.partner==a.id and friend.pause>.0 and friend.rhythm.task==Gesture.LISTEN:
			_bond(a,friend,hour,Moment.BREEZE,.048)
			friend.pause = minf(friend.pause,1.53)
			friend.rhythm.gesture = minf(friend.rhythm.gesture,friend.pause)
		a.pause = minf(a.pause,1.53)
	days.reply(a,"BREEZE_THANKS")


# Look along the lane for the player without interrupting travel or appointments.
func _look_for_wind(a: Days.Local,hour: float) -> void:
	var h := a.rhythm
	if h.wind_days<2 or not h.recognises(hour) or floori(h.wind_search/24.)>=floori(hour/24.): return
	if a.action!=Pastime.WALK or a.homeward or a.indoors or a.returning or a.crossing or a.heading_out or a.doorstep>.0: return
	if a.social.partner>=0 or h.expected>=0 or h.gesture>.0 or a.pause>.0 or a.social.quiet_until>hour or days._bedtime(a): return
	if a.package or a.hook or a.source_bed>=0 or h.harvest>0 or h.bundle>=0 or a.hunger>.68 or a.tired>.7 or a.stop-hour<.09: return
	var eye := days._wind.player.position
	var point := a.body.position+Vector3.UP*1.26
	if point.distance_squared_to(eye)>81. or absf(point.y-eye.y)>3. or days._quiet>.0 or days._homes._trade._porch._story.caption_time>.0: return
	if days._wind.climate.rainfall(point)>.48: return
	var lane := days.paths.tracks[a.route]
	var offset := lane.get_closest_offset(eye)
	if absf(offset-a.at)>8. or lane.sample_baked(offset).distance_squared_to(eye)>18.: return
	var ray := PhysicsRayQueryParameters3D.create(point,eye,1)
	if not a.body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): return
	if absf(offset-a.at)>2.4:
		a.direction = signf(offset-a.at)
		a.glance = eye
		return
	h.wind_search = hour
	a.glance = eye
	a.pause = 2.22
	a.heart.smile = .89
	_hand(a,Gesture.WAVE,1.75)
	days._say(a,h.wind_story)


func _old_breeze(a: Days.Local,hour: float) -> void:
	var h := a.rhythm
	if not h.recognises(hour) or floori(hour/24.)<=floori(h.wind_greeted/24.): return
	if a.action not in [Pastime.WALK,Pastime.REST] or a.indoors or a.homeward or a.crossing or a.heading_out or a.pause>.0 or a.bench>.0: return
	if a.hook or a.package or a.dish>=0 or a.source_bed>=0 or h.bundle>=0 or h.harvest>0 or h.expected>=0 or h.gesture>.0 or a.social.partner>=0: return
	if a.hunger>.76 or a.social.quiet_until>hour or days._quiet>.0 or days._bedtime(a): return
	var point := a.body.position+Vector3.UP*1.28
	if point.distance_squared_to(days._wind.player.position)>25. or days._homes._trade._porch._story.caption_time>.0: return
	var puff := days._wind.sample_at(point,false,true,true,true)
	if puff.length_squared()<.09 or puff.length_squared()>6.25: return
	var line := h.wind_story
	h.wind_greeted = hour
	h.know_wind(hour,line)
	a.glance = point-puff.normalized()*2.
	a.heart.smile = .98
	a.heart.seen = hour
	a.pause = 1.74
	_hand(a,Gesture.WAVE,a.pause)
	days._say(a,"WIND_FRIEND" if h.wind_days>=3 else line)


func advance(dt: float,hour: float) -> void:
	_delay -= dt
	var scan := _delay<=.0
	if scan:
		_delay = .39
		for room in days.hearths.rooms: _expire(room,hour)
	signs.advance(dt,hour)
	var asking := scan and signs.can_offer(hour)
	Shift.advance(days,dt,hour,scan)
	for a in days.people:
		if a.freight or a.unpacking: continue
		if a.social.partner<0 and a.seat<0: a.rhythm.alone = minf(60.,a.rhythm.alone+dt)
		else: a.rhythm.alone = .0
		if scan and a.social.partner>=0: _climb(a,hour)
		if not a.body.visible:
			a.rhythm.gesture = .0
			continue
		if a.rhythm.wind_days>0 and days._wind.count>days._wind.swirl_count: _old_breeze(a,hour)
		if scan and a.rhythm.wind_days>=2: _look_for_wind(a,hour)
		if scan and not a.indoors:
			if asking and a.body.position.distance_squared_to(days._wind.player.position)<49. and signs.offer(a,hour):
				asking = false
				_hand(a,Gesture.WAVE,2.16)
			_pause(a,hour)
		if (a.pause>.0 or a.bench>.96) and days._wind.count>days._wind.swirl_count and _near(a.body.position):
			_cool_down(a,hour)
		if a.rhythm.gesture<=.0: continue
		var h := a.rhythm
		h.gesture_age += dt
		h.gesture = maxf(.0,h.gesture-dt)
		if a.package or a.hook or a.jar.visible or a.tending_until>hour or a.action in [Pastime.RIDE,Pastime.KITE]: continue
		if a.indoors and (a.bed_step>0 or days._bedtime(a)): continue
		var u := smoothstep(.0,.38,h.gesture)*smoothstep(.0,.24,h.gesture_age)
		var t := days._wind.elapsed*h.pace
		var upper := a.body.arms[0]
		var lower := a.body.forearms[0]
		var head := a.body.head
		match h.task:
			Gesture.FAN:
				var fan := sin(t*8.6)
				upper.rotation.x = lerp_angle(upper.rotation.x,1.08+.12*fan,u)
				lower.rotation.x = lerp_angle(lower.rotation.x,1.77+.19*fan,u)
				var palm := a.body.wrists[0]
				palm.rotation = palm.rotation.lerp(Vector3(-.35+.48*fan,-1.24,.19),u)
				a.body._skeleton.grip.x *= 1.-u
				head.rotation.x = lerp_angle(head.rotation.x,.12+.031*fan,u)
			Gesture.CATCH_BREATH:
				var breath := sin(t*3.4)
				a.body.chest.rotation.x = lerpf(a.body.chest.rotation.x,-.23+.048*breath,u)
				head.rotation.x = lerpf(head.rotation.x,.13-.053*breath,u)
				upper.rotation.x = lerpf(upper.rotation.x,.52,u)
				lower.rotation.x = lerpf(lower.rotation.x,1.77,u)
			Gesture.PUZZLED:
				var offset := a.body.to_local(a.glance)-Vector3.UP*1.42
				var pitch := atan2(offset.y,maxf(.2,Vector2(offset.x,offset.z).length()))
				head.rotation.x = lerpf(head.rotation.x,clampf(pitch,-.26,.52),u)
				head.rotation.z = lerpf(head.rotation.z,.17*sin(t*2.),u)
				upper.rotation.x = lerpf(upper.rotation.x,.52,u)
				lower.rotation.x = lerpf(lower.rotation.x,1.94,u)
				head.position = a.body.NECK-head.basis*a.body.NECK
			Gesture.STARTLED:
				var flinch := smoothstep(.82,1.55,h.gesture)*u
				a.body.chest.rotation.x += .19*flinch
				upper.rotation.x = lerpf(upper.rotation.x,1.47,flinch)
				lower.rotation.x = lerpf(lower.rotation.x,1.06,flinch)
			Gesture.WAVE:
				if hour-h.thanked_at<.03:
					var local := a.body.to_local(a.glance)
					var turn := clampf(atan2(-local.x,-local.z),-.84,.84)
					head.rotation.y = lerp_angle(head.rotation.y,turn,u)
					head.rotation.x = lerpf(head.rotation.x,.06-.14*sin(PI*minf(1.,h.gesture_age/.74)),u)
					a.body.chest.rotation.y = lerp_angle(a.body.chest.rotation.y,turn*.29,u)
				upper.rotation.x = lerp_angle(upper.rotation.x,1.88,u)
				lower.rotation.x = lerp_angle(lower.rotation.x,.81+.13*sin(t*6.),u)
				a.body.wave(0,t,u)
				head.rotation.z = lerpf(head.rotation.z,.083,u)
			Gesture.SERVE,Gesture.FOLD:
				a.body.chest.rotation.x = lerpf(a.body.chest.rotation.x,-.27,u)
				for j in 2:
					a.body.arms[j].rotation.x = lerp_angle(a.body.arms[j].rotation.x,.68+.15*sin(t*3.7+PI*j),u)
					a.body.forearms[j].rotation.x = lerp_angle(a.body.forearms[j].rotation.x,1.14+.24*cos(t*3.+PI*j),u)
					var wrist := a.body.wrists[j]
					wrist.rotation = wrist.rotation.lerp(Vector3(-.33+.12*cos(t*3.+PI*j),.81 if j else -.81,.0),u)
				head.rotation.x = lerp_angle(head.rotation.x,-.41,u)
				if a.indoors and a.room.folding>.0 and h.task==Gesture.FOLD and a.body._skeleton._near:
					var cloth := a.room.towel
					for j in 2:
						var point := cloth.to_global(Vector3(.105*(2*j-1),-.16,.0))
						Days.Tasks.reach(a.body,j,a.body.to_local(point),u)
						a.body._skeleton.grip[j] = .42
			Gesture.WARM:
				upper.rotation.x = lerp_angle(upper.rotation.x,.66,u)
				lower.rotation.x = lerp_angle(lower.rotation.x,1.74+.27*sin(t*2.),u)
				head.rotation.x = lerp_angle(head.rotation.x,-.21+.06*cos(t),u)
			Gesture.SHADE:
				upper.rotation.x = lerp_angle(upper.rotation.x,1.23+.16*sin(t),u)
				lower.rotation.x = lerp_angle(lower.rotation.x,1.47,u)
				head.rotation.x = lerp_angle(head.rotation.x,-.17,u)
			Gesture.LISTEN:
				head.rotation.z = lerpf(head.rotation.z,.137,u)
				head.rotation.x = lerpf(head.rotation.x,-.094+.061*sin(t),u)
			Gesture.EXAMINE:
				var inspect := u
				upper.rotation.x = lerpf(upper.rotation.x,.72,inspect)
				lower.rotation.x = lerpf(lower.rotation.x,1.57+.09*sin(t),inspect)
				head.rotation.x = lerp_angle(head.rotation.x,-.27+.05*cos(t),u)
				head.rotation.y = lerpf(head.rotation.y,.27,inspect)
	for i in range(_passing.size()-1,-1,-1):
		var giver := _passing[i]
		var h := giver.rhythm
		h.passing_age += dt
		if h.passing_to>=0 and _pass_meal(giver,days.people[h.passing_to],h.passing_age): continue
		h.passing_to = -1
		_passing.remove_at(i)


func _pass_meal(a: Days.Local,b: Days.Local,age: float) -> bool:
	if age>=1.84 or b.dish<0 or a.bench<.95 or b.bench<.95 or a.route!=b.route: return false
	if not a.body.visible or not b.body.visible or a.body.position.distance_squared_to(b.body.position)>1.44: return false
	var seat := days.walks.seats[a.route]
	var center := seat*Vector3(0,.746,-.51)
	var side := 1 if a.bench_side<0. else 0
	var present := smoothstep(.0,.83,age)*(1.-smoothstep(1.02,1.64,age))
	var take := smoothstep(.27,.91,age)*(1.-smoothstep(1.18,1.84,age))
	var edge := seat.basis.x*a.bench_side*.092
	Days.Tasks.reach(a.body,side,a.body.to_local(center+edge),present)
	Days.Tasks.reach(b.body,1-side,b.body.to_local(center-edge),take)
	var from := Days.Tasks.palm_at(a.body,side)-edge
	var to := Days.Tasks.palm_at(b.body,1-side)+edge
	var packet := from.lerp(to,smoothstep(.83,1.03,age))
	var start := a.body.chest.to_global(Vector3(.174,.026,-.172))
	packet = start.lerp(packet,smoothstep(.0,.45,age))
	a.rhythm.wrapping = packet.lerp(b.utensil.global_position,smoothstep(1.18,1.84,age))
	b.utensil.hide()
	a.body._skeleton.grip[side] = .56*(1.-smoothstep(.85,1.09,age))
	b.body._skeleton.grip[1-side] = .58*smoothstep(.76,1.,age)
	return true
