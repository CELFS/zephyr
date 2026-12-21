extends Node3D

const Heart := preload("inner_life.gd")
const Rhythm := preload("personal_rhythm.gd")
const Memory := preload("social_memory.gd")
const Moment := Memory.Moment
const Gardens := preload("rain_gardens.gd")
const Pairs := preload("paired_birds.gd")
const Paths := preload("footpaths.gd")
const Walks := preload("shore_walks.gd")
const Trade := preload("river_trade.gd")
const Homes := preload("neighbours.gd")
const Gear := preload("pastime_gear.gd")
const Body := preload("resident.gd")
const Tasks := preload("resident_tasks.gd")
const Art := preload("garden_craft.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const Year := preload("res://systems/wind/almanac.gd")
const Looms := preload("wayside_looms.gd")
const Hearths := preload("home_life.gd")
const Hills := preload("village_days.gd")
enum Hobby { FISH, RIDE, KITE, WALK, REST, GATHER, VISIT, SEW, TEND, DELIVER, DINE }
# Trail, favourite pastime, starting fraction and scarf colour.
const LOCALS := [
	[0,Hobby.FISH,.0,1],[0,Hobby.RIDE,.084,0],[0,Hobby.KITE,.216,2],
	[1,Hobby.RIDE,.49,4],[1,Hobby.WALK,.41,5],
	[2,Hobby.KITE,.28,0],[2,Hobby.RIDE,.51,1],
	[3,Hobby.FISH,.0,2],[3,Hobby.KITE,.42,5],[3,Hobby.WALK,.54,3],
	[4,Hobby.RIDE,.91,1],[4,Hobby.FISH,.0,0],
	[5,Hobby.GATHER,.13,1],[5,Hobby.WALK,.23,3],[5,Hobby.RIDE,.7,5],
	[6,Hobby.FISH,.0,4],[6,Hobby.GATHER,.44,2],
	[7,Hobby.GATHER,.12,0],[7,Hobby.KITE,.33,4],[7,Hobby.WALK,.51,2],
	[8,Hobby.RIDE,.71,0],[8,Hobby.GATHER,.56,3],
	[0,Hobby.SEW,.09,4],[5,Hobby.VISIT,.26,2],[1,Hobby.VISIT,.38,3],
	[2,Hobby.SEW,.12,1],[6,Hobby.VISIT,.52,0],[8,Hobby.SEW,.13,5],
	[9,Hobby.TEND,.41,2],[9,Hobby.VISIT,.44,4],[9,Hobby.RIDE,.68,0],[9,Hobby.GATHER,.13,3],
	[10,Hobby.FISH,.0,1],[10,Hobby.TEND,.39,5],[10,Hobby.KITE,.55,2],[10,Hobby.VISIT,.67,0],
	[11,Hobby.TEND,.42,0],[11,Hobby.VISIT,.46,3],[11,Hobby.SEW,.19,2],[11,Hobby.RIDE,.86,4],
	[12,Hobby.GATHER,.38,5],[12,Hobby.TEND,.43,4],[12,Hobby.WALK,.56,0],[12,Hobby.VISIT,.39,1],
	[9,Hobby.WALK,.83,5],[10,Hobby.SEW,.18,4],[11,Hobby.KITE,.57,1],[12,Hobby.RIDE,.63,2],
	[0,Hobby.DINE,.137,3],[0,Hobby.DINE,.139,5],[1,Hobby.DINE,.44,1],[5,Hobby.WALK,.51,0],
	[6,Hobby.DINE,.44,4],[7,Hobby.RIDE,.29,2],[2,Hobby.GATHER,.54,3],[4,Hobby.WALK,.37,1],
	[9,Hobby.SEW,.19,3],[10,Hobby.GATHER,.2,0],[11,Hobby.TEND,.18,4],[12,Hobby.SEW,.2,2],
	[9,Hobby.GATHER,.51,1],[10,Hobby.WALK,.52,2],[11,Hobby.RIDE,.51,3],[12,Hobby.TEND,.51,0],
	[9,Hobby.WALK,.96,0],[10,Hobby.SEW,.98,3],[11,Hobby.GATHER,.94,5],[12,Hobby.WALK,.97,1],
	[0,Hobby.WALK,.033,0],[0,Hobby.WALK,.035,1],
	[9,Hobby.WALK,.21,3],[9,Hobby.WALK,.215,4],
	[10,Hobby.GATHER,.61,1],[10,Hobby.GATHER,.614,5],
	[11,Hobby.WALK,.52,2],[11,Hobby.WALK,.524,0],
	[12,Hobby.GATHER,.33,5],[12,Hobby.GATHER,.332,2]]
# New household members join an existing door or the house beyond the last bend.
const SHARED := {0:0,22:0,48:0,10:1,11:1,55:1,56:0,57:0,58:0,59:0,60:2,61:2,62:2,63:2,64:-1,65:-1,66:-1,67:-1,68:0,69:-1,70:1,71:3,72:1,73:4,74:1,75:3,76:3,77:4}
const TOPICS := ["FLOAT","HILL","STRING","PATH","SEAT","BASKET","CROSS","LOOM","YARD","PARCEL","TABLE"]

class Local:
	var tending_until := .0
	var rain_jar := Vector3.ZERO
	var source_bed := -1
	var jar: MeshInstance3D
	var social: Memory
	var colour: Color
	var body := Body.new()
	var gear := Gear.new()
	var freight: Hills.Yard
	var unpacking: Hills.Yard
	var id: int
	var route: int
	var heart := Heart.new()
	var rhythm: Rhythm
	var footing := 1.
	var greeting := .0
	var aside := .0
	var wait_behind := -1
	var yield_until := -1.
	var favourite: int
	var at := .0
	var direction := 1.
	var action := Hobby.WALK
	var stop := .0
	var tired := .0
	var lonely := .0
	var trips := 0
	var recall := Vector4.ZERO
	var trust: Dictionary[int,int] = {}
	var met: Dictionary[int,float] = {}
	var news := -1
	var heard := -20.
	var bite := .0
	var float_scan := .0
	var returning := false
	var catch_at := .0
	var pause := .0
	var glance := Vector3.ZERO
	var visitor := -1
	var last_visit := -12.
	var raised := false
	var wait := .0
	var pace := .0
	var work_pose := .0
	var indoors := false
	var room: Hearths.Room
	var homeward := false
	var heading_out := false
	var arrived := -48.
	var rested := -48.
	var returns := 0
	var place := 0
	var friend_place := -1.
	var heard_from := -1
	var hook: Trade.Belonging
	var reel := .0
	var cast := Vector3.ZERO
	var spot := .0
	var last_wind := -1
	var felt := -2.
	var wind_memory: Dictionary[int,int] = {}
	var landed := 0
	var seed := -1
	var picked := -100.
	var gifts := 0
	var home: int
	var link := -1
	var crossing := false
	var leave := .0
	var last_trip := -20.
	var packet := PackedInt32Array()
	var print_data := PackedByteArray()
	var learned := -1.
	var work := -1.
	var patch: MeshInstance3D
	var thread: MeshInstance3D
	var friends: Dictionary[int,float] = {}
	var visits := 0
	var thank := -1
	var last_box := -5.
	var package: Trade.Belonging
	var pickup := -1.
	var trips_by_hand := 0
	var pen_pal := -1
	var door := -1
	var doorstep := .0
	var hunger := .0
	var bed_step := 0
	var lying := .0
	var bench := .0
	var bench_side := .0
	var seat := -1
	var leaving_table := false
	var dish := -1
	var last_meal := -12.
	var host := -1
	var invited := -48.
	var meals := 0
	var savour := Vector4.ZERO
	var companion := -1
	var utensil := MeshInstance3D.new()

var flower_affinity: Callable
signal float_near(person: Local,point: Vector3,hour: float)
signal travelled(person: Local,previous: float,hour: float,rain: float)
signal elapsed_step(seconds: float,hour: float)
signal served_here(a: Local,hour: float,used_clay: bool)
signal after_meal(person: Local,hour: float)
signal reconsider(person: Local,hour: float)
signal missed(person: Local,other: Local,hour: float)
signal wet_wait(person: Local,rain: float)
signal at_table(person: Local,hour: float)
signal at_bench(person: Local,hour: float)
signal home_arrival(person: Local,room: Hearths.Room,hour: float)
signal passing(person: Local,previous: float,hour: float)
signal flower_visit(person: Local,room: Hearths.Room,hour: float)
signal encounter(a: Local,b: Local,hour: float)

var gardens := Gardens.new()
var mobiles := Pairs.new()
var visiting_rooms: Dictionary[Hearths.Room,int] = {}
var hearths := Hearths.new()
var tables := preload("common_tables.gd").new()
var villages := Hills.new()
var senders: Dictionary[int,int] = {}
var people: Array[Local] = []
var grove := preload("year_grove.gd").new()
var paths := Paths.new()
var looms := Looms.new()
var print_dye: Callable
var cloth_dye: Callable
var stitches: Looms.Stitches
var walks := Walks.new()
var _homes: Homes
var _wind: Wind
var _season := Vector4.ZERO
var _clock := .0
var _meet := .0
var _quiet := .0
var _reply_from: Local
var _reply_line := ""
var _reply_left := .0
var _note: Callable


func setup(homes: Homes,land: Paths.Valley,note: Callable,brush: Looms.Stitches,sow: Callable) -> void:
	stitches = brush
	_homes = homes
	_note = note
	_wind = homes._trade._wind
	paths.setup(land)
	# Keep the graded surface sampler alive after the one-off terrain survey.
	land.fitted_ground = paths.ground
	add_child(grove)
	grove.setup(paths,_wind,note)
	# The floor plan and the residents use the same address book.
	var addresses: Array[Vector2i] = []
	var counts: Dictionary[int,int] = {}
	for id in LOCALS.size():
		var route: int = LOCALS[id][0]
		var index := counts.get(route,0) as int
		var door: int = SHARED.get(id,index if route>=Hills.FIRST else -1)
		var address := Vector2i(route,door)
		addresses.append(address)
		paths.occupants[address] = paths.occupants.get(address,0)+1
		counts[route] = index+1
	add_child(walks)
	walks.setup(paths)
	homes._trade.stock_walks(walks.hooks)
	add_child(looms)
	looms.setup(paths,homes._trade,brush,note)
	add_child(villages)
	villages.setup(paths,homes._trade,brush,note)
	add_child(tables)
	tables.setup(paths,homes._trade,villages,grove,note)
	hearths.setup(walks,tables,looms)
	mobiles.setup(tables,looms)
	add_child(gardens)
	gardens.setup(paths,tables,looms,note,sow)
	brush.brush = gardens.brush
	hearths.letter_at_desk.connect(_reply)
	brush.pigment = _pigment
	brush.indoors = hearths.inside
	brush.airborne = _above_road
	var bottle := Trade.Keeps.bottle()
	for row: Array in LOCALS:
		var a := Local.new()
		a.id = people.size()
		a.social = Memory.new(a.id)
		a.colour = Art.TONES[row[3]]
		a.route = row[0]
		a.home = a.route
		a.door = addresses[a.id].y
		for r in hearths.rooms:
			if r.route==a.home and r.door==a.door:
				a.room = r
				a.place = r.family.size()
				r.family.append(a.id)
				break
		a.favourite = row[1]
		add_child(a.body)
		a.body.dress(a.id%3!=2,a.id%5==4,a.colour,Hearths.Tables.PALETTE[a.room.local],a.id)
		add_child(a.gear)
		a.gear.setup(a.body,Art.TONES[row[3]])
		a.jar = Gardens.Art.prop(a.body.forearms[1],bottle,Vector3(-.08,-.37,-.04))
		a.jar.hide()
		a.body.forearms[0].add_child(a.utensil)
		a.utensil.position = Vector3(0,-.314,-.084)
		a.utensil.visibility_range_end = 33.
		var house := _homes._trade._porch._story._home
		a.patch = house._cloth(a.gear.kite,Vector3(0,-.09,.114),Vector2(.77,.46))
		a.thread = house._cloth(a.body.forearms[1],Vector3(.02,-.37,-.062),Vector2(.31,.186))
		people.append(a)


func reset(hour: float) -> void:
	_clock = hour
	grove.reset()
	looms.reset()
	villages.reset()
	tables.reset()
	hearths.reset()
	mobiles.reset()
	gardens.reset()
	visiting_rooms.clear()
	senders.clear()
	_meet = 0.
	_quiet = 0.
	_reply_from = null
	for a in people:
		a.social = Memory.new(a.id)
		a.freight = null
		a.unpacking = null
		a.heart = Heart.new()
		a.greeting = .0
		a.bench = .0
		a.bed_step = 0
		a.lying = .0
		a.body.recline(.0,.0,1.)
		a.aside = .0
		a.yield_until = -1.
		a.wait_behind = -1
		a.rhythm = Rhythm.new(a.id,Hobby.size(),hour)
		a.body.tempo = a.rhythm.pace
		a.thread.rotation.x = PI*.5
		a.tending_until = .0
		a.source_bed = -1
		a.rain_jar = Vector3.ZERO
		a.jar.hide()
		a.route = a.home
		a.link = -1
		a.crossing = false
		a.leave = .0
		a.last_trip = -20.
		a.packet = PackedInt32Array()
		a.print_data = PackedByteArray()
		a.learned = -1.
		a.work = -1.
		a.friends.clear()
		a.visits = 0
		a.thank = -1
		a.last_box = -5.
		a.package = null
		a.pickup = -1.
		a.trips_by_hand = 0
		a.pen_pal = -1
		a.doorstep = .0
		a.seat = -1
		a.leaving_table = false
		a.hunger = .29+.056*(a.id%8)
		a.dish = -1
		a.meals = 0
		a.last_meal = -12.
		a.host = -1
		a.invited = -48.
		a.companion = -1
		a.savour = Vector4.ZERO
		a.savour[[0,1,3][a.id%3]] = .33
		a.utensil.hide()
		a.patch.hide()
		a.thread.hide()
		a.at = paths.tracks[a.route].get_baked_length()*float(LOCALS[a.id][2])
		a.direction = 1. if a.id%2 else -1.
		a.tired = .09+.045*(a.id%4)
		a.lonely = .25
		a.trips = 0
		a.recall = Vector4.ZERO
		a.met.clear()
		a.trust.clear()
		a.news = -1
		a.heard = -20.
		a.pause = 0.
		a.visitor = -1
		a.last_visit = -12.
		a.wait = 0.
		a.seed = -1
		a.picked = -100.
		a.gifts = 0
		a.landed = 0
		a.pace = 0.
		a.work_pose = .0
		a.indoors = false
		a.arrived = -48.
		a.rested = -48.
		a.returns = 0
		a.homeward = false
		a.heading_out = false
		a.returning = false
		a.wind_memory.clear()
		a.last_wind = -1
		a.felt = -2.
		a.friend_place = -1.
		a.heard_from = -1
		a.hook = null
		a.reel = 0.
		a.spot = paths.tracks[a.route].get_closest_offset(walks.rests[a.route])
		if a.favourite==Hobby.DINE:
			a.at = tables.places[a.route].at+(.96 if a.id%2 else -.96)
		a.body.position = _position(a)
		_begin(a,a.favourite)
		if a.place==1 and (a.favourite==Hobby.SEW or (a.room.family.size()==2 and a.favourite not in [Hobby.WALK,Hobby.GATHER])):
			_begin(a,Hobby.REST)
			a.homeward = true
			a.at = _gate(a)
			a.doorstep = 6.4 if a.door>=0 else .0
			a.body.position = a.room.root.to_global(Vector3(0,.03,.61))
			_enter(a)


func _lane(a: Local) -> Curve3D:
	return paths.passes[a.link].lane if a.crossing else paths.tracks[a.route]


func _position(a: Local) -> Vector3:
	var lane := _lane(a)
	var knot := lane.sample_baked(a.at)
	var axis := lane.sample_baked(minf(a.at+.4,lane.get_baked_length()))-lane.sample_baked(maxf(.0,a.at-.4))
	var side := .31 if a.id%2 else -.31
	if a.social.partner>=0: side = .39 if a.id>a.social.partner else -.39
	elif a.freight and a.freight.tandem: side = -.47*a.freight.flank
	elif a.aside>.0: side = lerpf(side,.46 if side<.0 else -.46,a.aside)
	var p := knot+axis.cross(Vector3.UP).normalized()*side
	var room := _residence(a)
	if a.doorstep>0.:
		var turn := paths.doorstep(lane,room.door)
		p = turn.origin+turn.basis.z*a.doorstep
	if a.crossing and a.link==paths.footbridge: return paths.deck(Vector2(p.x,p.z))
	var ground := paths.ground(Vector2(p.x,p.z))
	if not a.crossing and a.route==room.route and (a.doorstep>0. or room.door<0 and lane.get_baked_length()-a.at<5.):
		var local := room.root.to_local(ground)
		if absf(local.x)<.68:
			var level := room.root.position.y
			var depth := ceili(level/.16)*.245
			ground.y = maxf(ground.y,room.root.global_position.y-level*clampf((local.z-2.17)/depth,.0,1.))
	return ground


func _learn(a: Local,data: PackedByteArray,date: float) -> void:
	if data.is_empty() or a.learned>=date: return
	a.learned = date
	a.print_data = data
	var house := _homes._trade._porch._story._home
	house._show(a.patch,data)
	house._show(a.thread,data)
	a.thread.visible = a.action==Hobby.SEW or a.action==Hobby.VISIT


func _way(a: Local) -> int:
	if a.route!=a.home: return a.link
	var best := -INF
	var index := -1
	for j in paths.passes.size():
		var link := paths.passes[j]
		if a.route!=link.a and a.route!=link.b: continue
		var dest := link.other(a.route)
		var score := cos(a.trips*.67+j*3.7+a.id)*.32-link.lane.get_baked_length()*.003
		score += villages.need(dest)*.61+a.hunger*tables.supply(dest)*.54
		var home_table := tables.places[a.route]
		score += tables.trade_pull(a.route,dest,_clock)*1.18
		if home_table.pantry[home_table.local]>=1.45 or a.route>=Hills.FIRST:
			score += tables.desire(dest,home_table.local)*(.49+.45*_season.w+.23*_season.z)
		var pass_point := link.lane.sample_baked(link.lane.get_baked_length()*.5)
		score -= .42*_wind.climate.snow[_wind.climate.slot(pass_point)]
		if a.host>=0 and _clock-a.invited<28. and people[a.host].home==dest: score += 1.24
		score += a.social.pull(dest,_clock)
		var contact := a.social.introduced
		if contact>=0 and _clock-a.social.introduction<48. and people[contact].home==dest: score += .81
		for id in a.social.warmth:
			if people[id].home==dest: score += a.social.feeling(id,_clock)*.19+a.heart.pull(id)*.86
		if a.companion>=0 and people[a.companion].home==dest: score += a.lonely*.46
		if a.pen_pal>=0 and people[a.pen_pal].home==dest: score += .51
		if a.thank>=0 and people[a.thank].home==dest: score += 1.4
		if a.learned>looms.stalls[dest].date: score += .35
		for id in a.friends:
			if people[id].home==dest: score += a.friends[id]*a.lonely*exp(-(_clock-a.met.get(id,_clock))/96.)
		if score>best:
			best = score
			index = j
	return index


func _begin(a: Local,choice: int) -> void:
	if a.action==Hobby.TEND and a.route>=Hills.FIRST: villages.yards[a.route-Hills.FIRST].leave(a.id)
	if a.social.partner>=0: _part(a)
	if a.seat>=0:
		a.leaving_table = a.dish>=0 or a.body.position.distance_squared_to(tables.position_at(tables.places[a.route],a.seat))<.16
		tables.places[a.route].seats[a.seat] = -1
		a.seat = -1
	a.utensil.hide()
	a.utensil.transform = Transform3D(Basis.IDENTITY,Vector3(0,-.314,-.084))
	a.work_pose = .0
	a.dish = -1
	if choice==Hobby.DINE:
		a.seat = tables.seat(a.route,a.id)
		if a.seat<0: choice = Hobby.WALK
	if choice==Hobby.VISIT:
		a.link = _way(a)
		if a.link<0: choice = Hobby.WALK
		elif not _bedtime(a):
			var item := _parcel_at(a)
			if item:
				a.pickup = _counter_at(a.route)
	a.thread.visible = not a.print_data.is_empty() and choice in [Hobby.SEW,Hobby.VISIT]
	a.gear.clear()
	a.homeward = false
	if a.trips>0: a.rhythm.start(a.action,choice,_clock)
	a.action = choice as Hobby
	a.trips += 1
	a.returning = false
	a.stop = _clock+(.31+.053*posmod(5*a.id+3*a.trips,8))*(.89+.49*a.rhythm.patience)
	if choice==Hobby.TEND and a.route==a.home and a.hunger<.65 and a.tired<.65:
		var yard := villages.yards[a.route-Hills.FIRST]
		if yard.stock<tables.WORK_TARGET:
			var walk := absf(a.at-yard.at)/(60.*a.rhythm.stride)
			a.stop = maxf(a.stop,_clock+minf(walk,1.5)+.48)
	a.catch_at = _clock+.086+.035*(a.id%4)
	a.bite = .0
	a.raised = false
	a.wait = .0
	if choice==Hobby.DINE:
		a.stop = _clock+.56+.09*(a.id%4)
	if choice==Hobby.WALK and a.friend_place>=0. and _clock-a.heard<3. and a.heard_from>=0:
		a.returning = a.lonely>.54 and people[a.heard_from].route==a.route
	if choice in [Hobby.RIDE,Hobby.WALK,Hobby.GATHER]:
		if a.at<2.: a.direction = 1.
		elif a.at>paths.tracks[a.route].get_baked_length()-2.: a.direction = -1.


func _bedtime(a: Local) -> bool:
	var time := fposmod(_clock+a.rhythm.early,24.)
	var light := _season.y-_season.w
	return time<5.36+.33*(a.id%5)-light or time>19.85+.43*(a.id%4)+light


# A hungry guest can still set out for a promised meal. If it falls through,
# an ordinary meal takes priority again.
func _expects_food(a: Local) -> bool:
	var h := a.rhythm
	if h.expected<0 or h.rendezvous-_clock>2.1 or _clock>h.part_at: return false
	var friend := people[h.expected]
	return friend.route==a.route and friend.rhythm.expected==a.id and friend.rhythm.sharing_with==a.id


func _can_pack(a: Local) -> bool:
	var table := tables.places[a.route]
	var walk := absf(a.at-table.at)+absf(a.spot-table.at)
	var arrival := _clock+walk/(63.*a.rhythm.stride)+.19
	return arrival<a.rhythm.part_at and a.rhythm.rendezvous-_clock<3. and a.social.quiet_until<=_clock


func _choose(a: Local,rain: float,wind: float) -> void:
	reconsider.emit(a,_clock)
	if a.route!=a.home and (_clock>=a.leave or _bedtime(a)):
		_begin(a,Hobby.VISIT)
		return
	if _bedtime(a):
		_begin(a,Hobby.REST)
		a.homeward = true
		return
	var habit := a.rhythm
	var picnic := habit.sharing_with>=0 and habit.sharing_with==habit.expected and a.route==a.home
	if picnic:
		var friend := people[habit.expected]
		picnic = friend.rhythm.expected==a.id and friend.route==a.route and _clock<=habit.part_at
	if not picnic: habit.sharing_with = -1
	if habit.expected>=0 and (_clock>habit.part_at or people[habit.expected].route!=a.route or people[habit.expected].rhythm.expected!=a.id):
		missed.emit(a,people[habit.expected],_clock)
		habit.expected = -1
		habit.missed += 1
	if a.route==a.home and ((habit.bundle>=0 and not picnic) or habit.harvest>0):
		_begin(a,Hobby.REST)
		a.homeward = true
		return
	var invited := _expects_food(a)
	if not invited and a.route==a.home and a.room.saved_for==a.id and a.hunger>.46 and _clock-a.last_meal>2.1:
		_begin(a,Hobby.REST)
		a.homeward = true
		return
	if habit.expected>=0:
		if picnic and habit.bundle<0 and a.action!=Hobby.DINE and _can_pack(a):
			_begin(a,Hobby.DINE)
			if a.action!=Hobby.DINE: habit.sharing_with = -1
			return
		var departure := habit.rendezvous-absf(a.at-a.spot)/(65.*habit.stride)
		var ready := (picnic and habit.bundle>=0) or _clock>=departure or (invited and _clock+.32>=departure)
		if ready and (invited or a.hunger<.81) and (rain<.59 or walks.sheltered[a.route]!=0) and a.social.quiet_until<=_clock:
			_begin(a,Hobby.REST)
			a.spot = paths.tracks[a.route].get_closest_offset(walks.rests[a.route])
			a.stop = maxf(_clock+.26,habit.part_at)
			return
	var stay_near := invited or (habit.expected>=0 and habit.rendezvous-_clock<1.3 and a.hunger<.75)
	if not stay_near and _call_on(a): return
	var day := fposmod(_clock,24.)
	var return_pull := .0
	if rain<.33 and a.hunger<.66 and _season.w<.46 and a.tired>.2 and habit.expected<0:
		return_pull = habit.familiar_seat(a.route,_clock)*smoothstep(.24,.76,_wind.climate.sun)*(.58+.42*habit.patience)
	var best := -100.
	var action := Hobby.WALK
	for k in Hobby.size():
		if k==Hobby.DELIVER: continue
		if k==Hobby.DINE and (invited or not tables.can_serve(a.route) or _clock-a.last_meal<2.1 or not tables.places[a.route].seats.has(-1)): continue
		if k==Hobby.TEND and a.route<Hills.FIRST: continue
		if k==Hobby.FISH and not paths.water[a.route].is_finite(): continue
		if a.route==3 and k==Hobby.RIDE: continue
		var road := -1
		if k==Hobby.VISIT:
			if stay_near or a.route!=a.home or day>16.8 or _clock-a.last_trip<3.: continue
			road = _way(a)
			if road<0: continue
		if k==Hobby.KITE and rain>.59: continue
		if k==habit.unfinished and (_clock<habit.weather_delay or rain>.59): continue
		var score := .36*cos(_clock*2.71+a.id*1.8+k*3.1)+(.56 if k==a.favourite else .0)
		score += habit.weight(k,_clock)
		if k==Hobby.REST and walks.sheltered[a.route]!=0: score += .68*rain+.27*_season.y
		if k==Hobby.REST: score += habit.patience*.21+smoothstep(.41,1.,a.social.company)*a.social.reserve*.39
		if k==Hobby.SEW: score += .31*habit.curiosity if habit.carried else .0
		if k==Hobby.GATHER and a.room.seed>=0 and a.room.drying<.28: score += .7*habit.care
		if k==Hobby.VISIT:
			score += habit.curiosity*.37
			if a.hunger<.68 and a.tired<.64 and rain<.6:
				score += tables.trade_pull(a.route,paths.passes[road].other(a.route),_clock)*1.14
			if a.heart.missing>=0 and people[a.heart.missing].home!=a.route: score += a.heart.longing*.69
			if a.heart.recipient>=0 and people[a.heart.recipient].home!=a.route: score += .64
		if k==Hobby.WALK: score += .26*habit.early*cos((day-7.)*TAU/24.)
		if k<4:
			score += a.recall[k]*.63-a.tired*.61
		if k==a.action: score -= .82
		if k in [Hobby.VISIT,Hobby.DINE,Hobby.WALK]:
			score += a.social.ease*.31
			if a.social.quiet_until>_clock: score -= 1.08
		if k==Hobby.REST and a.social.quiet_until>_clock: score += .91
		if k==Hobby.VISIT and a.social.introduced>=0 and _clock-a.social.introduction<48.: score += .38
		if k==a.news and _clock-a.heard<2.3:
			score += .31+a.lonely*.42+.083*mini(6,a.trust.get(a.heard_from,0))
		match k:
			Hobby.FISH: score += .46*(1.-tables.supply(a.route))+.52+(.44 if day<9. or day>17. else .0)-a.at*.014-rain
			Hobby.KITE: score += clampf(wind*.39,.0,.92)-rain*1.42
			Hobby.RIDE: score += .41-rain*.78-_season.w*.82
			Hobby.WALK: score += .29+a.lonely*.56
			Hobby.GATHER: score += gardens.interest(a.route,a.at)*.54+.39*(1.-tables.supply(a.route))+grove.interest(a.route,a.seed)+.18*mini(a.gifts,3)-rain*.56-_season.w
			Hobby.DINE:
				var t := tables.places[a.route]
				var hour_bonus := maxf(.0,1.-minf(absf(day-12.2),absf(day-18.1))*.62)
				if tables.gathering.is_valid() and a.hunger>.32: score += tables.gathering.call(a.route,_clock)
				if hour_bonus>.0 and a.hunger>.32 and tables.paper_meal.is_valid() and tables.paper_meal.call(a.route):
					score += .38*hour_bonus
				score += a.hunger*1.57+hour_bonus*.57+tables.supply(a.route)*.46-.58
				score += .099*(4-t.seats.count(-1))-.005*absf(t.at-a.at)
				if a.host>=0 and t.seats.has(a.host): score += 1.3
				for guest in t.seats:
					if guest>=0: score += .27*a.social.feeling(guest,_clock)
				var pair := mobiles.mobiles[a.route]
				if _clock-pair.spun<.38 and absf(t.at-a.at)<18.: score += .68
			Hobby.VISIT:
				if a.host>=0 and people[a.host].home!=a.home and _clock-a.invited<28.: score += .58
				score += a.hunger*(1.-tables.supply(a.route))*.59
				score += .26+a.lonely*.88-rain-a.tired*.48
				if a.thank>=0: score += .46
				if a.seed>=0 or a.learned>_clock-4. and a.learned>=0.: score += .57
			Hobby.SEW:
				var porch := looms.stalls[a.route]
				score += .24+rain*.59-absf(a.at-porch.at)*.009
				if porch.date!=a.learned: score += .64
			Hobby.TEND:
				var yard := villages.yards[a.route-Hills.FIRST]
				if not yard.crew.has(-1) and not yard.crew.has(a.id): continue
				var need := villages.need(a.route)
				if a.route==a.home and a.tired<.65 and a.hunger<.65 and rain<.62 and habit.expected<0:
					score += .46*(1.-smoothstep(.0,tables.WORK_TARGET,yard.stock))*(1.-minf(1.,yard.labour))
				if yard.stage==Hills.Stage.FREE and a.route==a.home and habit.expected<0 and a.hunger<.65 and a.tired<.65 and a.source_bed<0 and rain<.62:
					var short := a.room.pantry[yard.kind]<1.45
					if short: score += a.room.wind_memory(_clock)*.72
					if yard.stock>=1. and _clock-yard.last_delivery>=1.5:
						var worker := yard.lone_worker()
						if worker>=0 and worker!=a.id:
							var colleague := people[worker]
							if short or colleague.room.pantry[yard.kind]<1.45:
								score += .53*habit.care+.76
						elif short and yard.crew.count(-1)==3: score += .43

				score += .53*(1.-tables.supply(a.route))+.35+need-a.tired*.47-rain*.29
				if rain<.43 and a.tired<.68 and a.hunger<.66 and habit.expected<0:
					score += habit.familiar_work(a.route,_clock)*need*(.49+.34*habit.care)
			Hobby.REST: score += .25*_season.w+a.tired*1.43+rain*.85-.18+return_pull
		if score>best:
			best = score
			action = k
	if not stay_near and a.route==a.home and _clock-a.rested>2.3:
		var r := a.room
		var pull := _season.w*(.34+r.fire*.31)+rain*.96+a.tired*.83+r.drying*.38-absf(a.at-_gate(a))*.006
		if r.goal!=Hearths.Addition.NONE: pull += .29+.53*habit.care
		if r.saved_for==a.id: pull += .79
		for member in r.company: pull += a.heart.pull(member)
		if habit.carried: pull += .29*habit.care
		for id in r.family:
			if id==a.id: continue
			var kin := people[id]
			if kin.indoors and kin.social.visit<0:
				pull += habit.care*.28*kin.tired
			elif kin.route==a.home and kin.homeward and r.saved_for<0:
				pull += .38*habit.care*kin.hunger
		if not r.company.is_empty():
			pull += .34+a.lonely*.83
			for id in r.company:
				pull += .16*a.friends.get(id,.0)+.21*people[id].tired
		if a.seed>=0 and r.seed<0: pull += .47
		if a.source_bed>=0 and r.seed>=0: pull += .55
		if a.learned>r.painted: pull += .41
		if r.pantry.x+r.pantry.y+r.pantry.w>.32: pull += a.hunger*.93
		var refuge := (walks.sheltered[a.route]!=0 and rain>.38 or return_pull>.28) and a.tired<.79
		if pull>best or (action==Hobby.REST and not refuge):
			_begin(a,Hobby.REST)
			a.homeward = true
			return
	_begin(a,action)


func _say(a: Local,key: String,note := "") -> void:
	if a.body.position.distance_squared_to(_wind.player.position)>124.: return
	if not note.is_empty(): _note.call(note,true)
	var story := _homes._trade._porch._story
	if _quiet<=.0 and story.caption_time<=.0:
		story.say(a.body,"OUT_"+key)
		_quiet = 5.8


# A short answer to the player can wait for the current caption to finish.
func reply(a: Local,key: String) -> void:
	_reply_from = a
	_reply_line = key
	_reply_left = 6.1
	_answer(.0)


func _answer(dt: float) -> void:
	_reply_left -= dt
	var a := _reply_from
	if _reply_left<=.0 or not a.body.visible or a.indoors or a.body.position.distance_squared_to(_wind.player.position)>124.:
		_reply_from = null
		return
	if _quiet>.0 or _homes._trade._porch._story.caption_time>.0: return
	_say(a,_reply_line)
	_reply_from = null


func _talk(a: Local,b: Local) -> void:
	if _clock-maxf(a.met.get(b.id,-5.),b.met.get(a.id,-5.))<.54: return
	var meal := a.seat>=0 and b.seat>=0 and a.route==b.route and a.dish>=0 and b.dish>=0
	var under_roof := a.indoors and b.indoors
	var kind := Moment.GUEST if under_roof else Moment.MEAL if meal else Moment.ROAD
	if not meal and not under_roof:
		if a.social.quiet_until>_clock or b.social.quiet_until>_clock: return
		if _wind.climate.rainfall(a.body.position)>.44: kind = Moment.SHELTER
	for person: Local in [a,b]:
		var friend: Local = b if person==a else a
		var gap: float = _clock-person.met.get(friend.id,_clock)
		var referred := person.social.introduced==friend.id and _clock-person.social.introduction<48.
		var again := person.social.meet(friend.id,kind,person.route,_clock,person.tired)
		if again and person.body.visible: _say(person,"LONG_TIME","BACK_TOGETHER")
		if referred:
			var via := person.social.introduced_by
			if via>=0: person.friends[via] = minf(1.,person.friends.get(via,.0)+.13)
			if person.body.visible: _say(person,"OF_YOU","FRIEND_OF_FRIEND")
		if person.social.quiet_until>_clock and not under_roof and not meal:
			person.met[friend.id] = _clock
			person.pause = .47
			person.glance = friend.body.position+Vector3.UP
			if person.body.visible: _say(person,"ALONE")
			continue
		person.friends[friend.id] = minf(1.,person.friends.get(friend.id,.0)*exp(-gap/96.)+.21)
		if person.pen_pal==friend.id:
			person.pen_pal = -1
			person.friends[friend.id] = minf(1.,person.friends[friend.id]+.27)
			if person.body.visible: _say(person,"ROAD_MEET","AT_LAST")
		if person.thank==friend.id:
			person.thank = -1
			person.friends[friend.id] = minf(1.,person.friends[friend.id]+.36)
			if person.body.visible: _say(person,"THANK","OLD_FAVOUR")
		if person.friends[friend.id]>.34:
			var link_id := _introduce(person,friend)
			if link_id>=0: person.social.introduce(link_id,friend.id,_clock)
		if friend.room!=person.room and person.trust.get(friend.id,0)>0 and tables.supply(friend.home)>.28 and _clock-person.invited>6. and not under_roof:
			person.host = friend.id
			person.invited = _clock
			if friend.body.visible: _say(friend,"INVITE","DOOR_OPEN")
		if meal:
			person.companion = friend.id
			person.friends[friend.id] = minf(1.,person.friends[friend.id]+.24)
			person.savour[friend.dish] = minf(1.,person.savour[friend.dish]+.15)
			if person.host==friend.id: person.invited = _clock
			if person.body.visible: _say(person,"TOGETHER","TWO_CUPS")
		person.met[friend.id] = _clock
		person.trust[friend.id] = mini(12,person.trust.get(friend.id,0)+1)
		person.lonely *= .23
		person.news = friend.action
		person.heard = _clock
		person.heard_from = friend.id
		person.friend_place = friend.at if not friend.crossing and not person.crossing else -1.
		if person.friends[friend.id]>.35 and friend.learned>person.learned:
			_learn(person,friend.print_data,friend.learned)
			person.news = Hobby.SEW
			if person.body.visible: _say(person,"COPY","FRIEND_STITCH")
		if friend.action==Hobby.FISH and friend.landed>0:
			person.recall.x = minf(1.,person.recall.x+.24)
		person.glance = friend.body.position+Vector3.UP
		person.pause = 2.4 if person.action!=Hobby.RIDE else .81
		if not under_roof and person.action!=Hobby.RIDE:
			person.greeting = .61+.43*person.rhythm.curiosity
		if friend.action<4:
			person.recall[friend.action] = minf(1.,person.recall[friend.action]+.06*mini(5,person.trust[friend.id]))
	if a.social.quiet_until>_clock or b.social.quiet_until>_clock: return
	encounter.emit(a,b,_clock)
	if not meal and not under_roof: _walk_together(a,b)
	var giver := a if a.seed>=0 else b
	var taker := b if giver==a else a
	if giver.seed>=0 and taker.seed<0 and giver.trust.get(taker.id,0)>=2:
		taker.seed = giver.seed
		taker.packet = giver.packet
		giver.packet = PackedInt32Array()
		giver.seed = -1
		taker.picked = _clock
		taker.social.remember(giver.id,Moment.GIFT,taker.route,_clock,.23)
		giver.gifts += 1
		taker.news = Hobby.GATHER
		if giver.body.visible: _say(giver,"SHARE","PASSED_SEED")
		return
	if a.body.visible: _say(a,"AGAIN" if a.trust[b.id]>1 else TOPICS[b.action],"ROAD_FRIENDS")


func _make_room(a: Local,b: Local) -> void:
	if a.social.partner==b.id or a.bench>.0 or b.bench>.0 or a.seat>=0 or b.seat>=0: return
	if a.social.partner<0 and b.social.partner<0 and a.id%2!=b.id%2: return
	if a.direction==b.direction and a.action in [Hobby.WALK,Hobby.GATHER] and b.action in [Hobby.WALK,Hobby.GATHER]:
		var follower := a if (a.at-b.at)*a.direction<0. else b
		var front := b if follower==a else a
		if follower.wait_behind<0 or absf(follower.at-front.at)<absf(follower.at-people[follower.wait_behind].at):
			follower.wait_behind = front.id
		return
	var walker := a if a.pace>=b.pace else b
	if walker.social.partner>=0: walker = b if walker==a else a
	if walker.action in [Hobby.WALK,Hobby.GATHER,Hobby.VISIT] and walker.social.partner<0 and not walker.homeward:
		walker.yield_until = _clock+.033


func _gather(away := false) -> void:
	var outdoors: Array[Local] = []
	for person in people: person.wait_behind = -1
	for a in people:
		if a.indoors or a.freight or a.doorstep>0. or _bedtime(a): continue
		for b in outdoors:
			if b.body.position.distance_squared_to(a.body.position)<10.24:
				if absf(a.body.position.y-b.body.position.y)>1.29: continue
				if a.route==b.route and not a.crossing and not b.crossing and absf(a.at-b.at)>5.: continue
				if not away and a.route==b.route and not a.crossing and not b.crossing and absf(a.at-b.at)<2.1:
					_make_room(a,b)
				_talk(a,b)
		outdoors.append(a)
		if away: continue
		for home in _homes.people:
			if home.body.global_position.distance_squared_to(a.body.position)>32.: continue
			if _clock-a.last_visit<.68 or home.available<Engine.get_physics_frames()-2: continue
			a.last_visit = _clock
			a.visitor = home.id
			home.outing = a.action
			home.invited = _clock
			home.visitor = a.id
			home.sight = a.body.position+Vector3.UP
			home.next = minf(home.next,_clock+.012)
			home.encounters[a.id] = mini(12,home.encounters.get(a.id,0)+1)
			if home.encounters[a.id]>=2:
				if home.design.is_empty() and a.learned>=0. and not a.print_data.is_empty():
					home.design = a.print_data
					_homes._trade._porch._story._home._show(home.print,home.design)
				elif a.print_data.is_empty() and not home.design.is_empty():
					_learn(a,home.design,_clock)
			a.lonely *= .61
			_say(a,"CALL","WINDOW_HELLO")


func _recognise(a: Local,point: Vector3) -> void:
	for flow in _wind.currents:
		if flow.releasing or not flow.breath.alive or point.distance_squared_to(flow.center)>15.: continue
		var id := flow.breath.identity
		if a.last_wind==id and _clock-a.felt<.12:
			a.felt = _clock
			return
		a.last_wind = id
		a.felt = _clock
		if a.wind_memory.has(id) or a.wind_memory.has(flow.breath.twin):
			a.tired *= .72
			a.glance = flow.center
			a.pause = 1.86
			_say(a,"RETURN","SEEN_AGAIN")
			if a.social.partner>=0 and flow.breath.wake>.18:
				var friend := people[a.social.partner]
				if friend.body.position.distance_squared_to(point)<14. and _clock-a.social.last.get(friend.id,-48.)>1.:
					for watcher: Local in [a,friend]:
						var other := a if watcher==friend else friend
						watcher.glance = flow.center
						watcher.pause = 1.53
						watcher.social.remember(other.id,Moment.BREEZE,a.route,_clock,.11)
					var direction := a.body.position.direction_to(friend.body.position)
					_wind.emit_gust(point+Vector3.UP*1.2,direction+Vector3.UP*.46,1.68,1.1)
					flow.breath.warmth = minf(1.,flow.breath.warmth+.17)
		if not a.wind_memory.has(id) and a.wind_memory.size()>=8:
			a.wind_memory.erase(a.wind_memory.keys()[0])
		a.wind_memory[id] = mini(12,a.wind_memory.get(id,0)+1)
		return


func _reel(a: Local,dt: float) -> void:
	var item := a.hook
	var p := item.piece
	if p.current or p.state!=Trade.Parts.State.AIRBORNE or p.dormant:
		a.hook = null
		return
	a.reel = minf(1.,a.reel+dt*.67)
	var bank := paths.tracks[a.route].sample_baked(1.21)
	var point := a.cast.lerp(bank,smoothstep(.0,1.,a.reel))+Vector3.UP*(.11+sin(a.reel*PI)*1.46)
	p.pose.origin = point
	p.velocity = Vector3.ZERO
	if a.reel>=1.:
		p.matter.add(&"LANDED",point,_clock)
		p.velocity = Vector3.DOWN*.61
		a.hook = null


func _catch_fish(a: Local,near: bool) -> void:
	a.catch_at = _clock+.15+.04*posmod(a.id+a.landed,4)
	a.bite = 1.
	a.landed += 1
	if a.landed%2==1 and a.room.cat and _clock-a.room.cat_fed>8.:
		a.rhythm.fish_for_cat = _clock
	a.recall.x = minf(1.,a.recall.x+.2)
	if a.landed%2==0 and tables.contribute(a.route,1,a.id,.53):
		if near: _say(a,"FISH_SHARE","RIVER_SUPPER")
	elif near:
		_say(a,"NIBBLE","RED_FLOAT")


func _fish(a: Local,target: Vector3,dt: float) -> void:
	var strength := _wind.disturbance(target).length()
	var trade := _homes._trade
	if a.hook:
		a.gear.angle_line(_wind,a.hook.piece.pose.origin,_wind.elapsed,.4,dt)
		return
	if strength>1.42:
		a.catch_at = _clock+.093
		a.recall.x = maxf(-1.,a.recall.x-.31*dt)
		if strength>2.18: _say(a,"RINGS","RIPPLE_AWAY")
	if _clock>=a.catch_at:
		_catch_fish(a,true)
	a.bite = maxf(.0,a.bite-dt*1.14)
	a.gear.angle_line(_wind,target,_wind.elapsed,a.bite,dt)
	# A floating belonging can snag the line. Draw it in while it remains free.
	var cork := a.gear.float_tip.position
	a.float_scan -= dt
	if a.float_scan<=.0:
		a.float_scan = .24
		float_near.emit(a,cork,_clock)
	for part in trade._river.floating_parts():
		if part.current or not trade.registry.has(part) or part.pose.origin.distance_squared_to(cork)>1.37: continue
		var item: Trade.Belonging = trade.registry[part]
		if item.holder>=0: continue
		trade._river.floating_parts().erase(part)
		item.afloat = false
		item.since = _clock
		part.lift(null)
		a.hook = item
		a.cast = part.pose.origin
		a.reel = 0.
		part.velocity = Vector3.UP*.86
		part.matter.add(&"HOOK",part.pose.origin,_clock)
		_say(a,"HOOK","HOOKED")
		break


func _basket(a: Local,near: bool) -> void:
	var porch := looms.stalls[a.route]
	if _clock-a.last_box<2. or absf(a.at-porch.at)>1.56: return
	if a.seed>=0 and porch.packet.is_empty() and a.picked<_clock-.09:
		porch.packet = grove.packet(a.seed) if a.packet.is_empty() else a.packet
		porch.donor = a.id
		a.packet = PackedInt32Array()
		a.seed = -1
		a.gifts += 1
		if near: _say(a,"LEAVE","BASKET_WAIT")
	elif a.seed<0 and not porch.packet.is_empty() and porch.donor!=a.id:
		a.seed = porch.packet[0]
		a.packet = porch.packet
		a.picked = _clock
		a.thank = porch.donor
		porch.packet = PackedInt32Array()
		porch.donor = -1
		if near: _say(a,"FIND","BASKET_WAIT")
	else:
		return
	a.last_box = _clock
	a.pause = 1.72
	a.glance = porch.center+Vector3.UP
	porch.parcel.visible = not porch.packet.is_empty()


# A passer-by can hear a call from the counter without changing an appointment.
func _lend_a_hand(a: Local,rain: float) -> void:
	if a.home!=a.route or a.route<Hills.FIRST or a.action not in [Hobby.WALK,Hobby.GATHER]: return
	var yard := villages.yards[a.route-Hills.FIRST]
	if absf(a.at-yard.at)>5. or yard.stage!=Hills.Stage.FREE or yard.stock<1. or _clock-yard.last_delivery<1.5: return
	if a.pause>.0 or a.social.partner>=0 or a.social.quiet_until>_clock or a.returning or a.source_bed>=0 or a.seed>=0 or a.hook or a.package: return
	if a.rhythm.expected>=0 or a.rhythm.harvest>0 or a.rhythm.bundle>=0 or a.rhythm.gesture>.0 or rain>.62 or a.hunger>.61 or a.tired>.62: return
	var worker := yard.lone_worker()
	if worker<0: return
	var other := people[worker]
	if other.action!=Hobby.TEND or other.rhythm.expected>=0 or other.hunger>.7 or other.tired>.68 or _bedtime(other): return
	if other.body.position.distance_squared_to(yard.worker)>1.2 or minf(a.room.pantry[yard.kind],other.room.pantry[yard.kind])>=1.45: return
	_begin(a,Hobby.TEND)
	yard.join(a.id)
	other.stop = maxf(other.stop,_clock+.22)
	a.stop = maxf(a.stop,_clock+.22)
	other.glance = a.body.position+Vector3.UP
	other.pause = .67
	if other.body.visible: _say(other,"WORK_CALL")


func _counter_at(route: int) -> float:
	if route>=Hills.FIRST: return villages.yards[route-Hills.FIRST].at
	return paths.tracks[route].get_closest_offset(walks.rests[route])


func _counter(route: int) -> Vector3:
	if route>=Hills.FIRST: return villages.yards[route-Hills.FIRST].root.to_global(Vector3(0,.841,3.46))
	return walks.hooks[route].global_position


func _rack_parcel(route: int) -> Trade.Belonging:
	var choice: Trade.Belonging
	for item in villages.yards[route-Hills.FIRST].containers:
		var p := item.piece
		if p.current or p.dormant: continue
		if p.state==Trade.Parts.State.RESTING:
			if not p.placed or p.pose.origin.distance_squared_to(item.start.origin)>.01: continue
		elif p.state!=Trade.Parts.State.ATTACHED or p.carrier!=item.home: continue
		if item.holder>=0 or p.matter.provision>=0 or _clock-p.matter.shared_at<.47: continue
		# Leave one container on the rack for the next visitor.
		if choice: return choice
		choice = item
	return null


func _parcel_at(a: Local) -> Trade.Belonging:
	if a.link<0: return null
	var dest := paths.passes[a.link].other(a.route)
	var trading := tables.trade_pull(a.route,dest,_clock)>.0
	var center := _counter(a.route)
	var best := .0
	var choice: Trade.Belonging
	for item in _homes._trade.goods:
		var p := item.piece
		if p.dormant or p.current or not p.placed or p.state!=Trade.Parts.State.RESTING or item.holder>=0: continue
		if p.pose.origin.distance_squared_to(center)>1.38: continue
		if _clock-item.since<.61 and p.pose.origin.distance_squared_to(item.start.origin)>.01: continue
		var cargo := p.matter.provision
		if cargo<0 and item.rack>=0:
			if item.rack==a.route and p.pose.origin.distance_squared_to(item.start.origin)<=.01: continue
			if item.rack!=dest and not trading and item.design.is_empty(): continue
		var want := tables.desire(dest,cargo)
		var weight := 1.+want+(.41 if not item.design.is_empty() else .0)+(.62 if not p.matter.burr.is_empty() else .0)
		if item.rack==dest and cargo<0: weight += .7
		if item.wet>.54: weight -= .38
		if weight>best:
			best = weight
			choice = item
	if not choice and trading: return _rack_parcel(a.route)
	return choice


func _carry(a: Local,item: Trade.Belonging) -> void:
	a.package = item
	var p := item.piece
	p.state = Trade.Parts.State.ATTACHED
	p.carrier = a.body.forearms[0]
	p.attachment = Transform3D(Basis.IDENTITY,Vector3(.0,-.34,-.085))
	p.pose = p.carrier.global_transform*p.attachment
	p.placed = false
	p.velocity = Vector3.ZERO


func _collect(a: Local,near: bool) -> void:
	a.pickup = -1.
	var item := _parcel_at(a)
	if not item: return
	var dest := paths.passes[a.link].other(a.route)
	if a.route>=Hills.FIRST and dest>=Hills.FIRST:
		if not tables.dispatch(a.route,dest,item,_clock,a.id) and item.piece.state==Trade.Parts.State.ATTACHED: return
	else:
		tables.pack(a.route,item,_clock,a.id)
	var index := _homes._trade.goods.find(item)
	var from: int = senders.get(index,-1)
	if from>=0 and from!=a.id:
		a.pen_pal = from
		a.friends[from] = minf(1.,a.friends.get(from,.0)+.17)
	if a.route>=Hills.FIRST and item.inset and item.design.is_empty():
		_homes._trade.print_on(item,villages.yards[a.route-Hills.FIRST].print_wheel.cloth,_clock)
	if not item.design.is_empty() and a.print_data.is_empty(): _learn(a,item.design,_clock)
	if not item.signatures.is_empty():
		var sender := item.signatures[-1]
		if sender!=a.id:
			a.pen_pal = sender
			a.social.remember(sender,Moment.GIFT,a.route,_clock,.18)
	item.piece.matter.add(&"ON_FOOT",item.piece.pose.origin,_clock)
	item.since = _clock
	_carry(a,item)
	a.pause = 1.1
	a.glance = _counter(a.route)
	if near: _say(a,"PARCEL","ROAD_PARCEL")


func _clear_slot(item: Trade.Belonging,point: Vector3) -> bool:
	for other in _homes._trade.goods:
		if other!=item and not other.piece.dormant and other.piece.pose.origin.distance_squared_to(point)<.112: return false
	return true


func _deliver(a: Local,near: bool) -> void:
	var item := a.package
	if item:
		var p := item.piece
		var center := _counter(a.route)
		var side := walks.seats[a.route].basis.x if a.route<Hills.FIRST else villages.yards[a.route-Hills.FIRST].root.basis.x
		var point := item.start.origin if item.rack==a.route else center
		var free := item.rack==a.route and _clear_slot(item,point)
		for k: int in [0,-1,1,-2,2]:
			if free: break
			var trial := center+side*.39*k if a.route>=Hills.FIRST else center-side*.365*absf(k)
			if _clear_slot(item,trial):
				point = trial
				free = true
				break
		if free:
			p.pose = Transform3D(Basis(Vector3.UP,p.phase),point)
			p.velocity = Vector3.ZERO
			p.state = Trade.Parts.State.RESTING
			p.placed = true
		else:
			p.lift(null)
			p.pose.origin = a.body.position+Vector3.UP*.76
			p.velocity = Vector3.DOWN*.43
			point = p.pose.origin
		item.since = _clock
		p.matter.add(&"BY_GATE",point,_clock)
		if free and tables.unpack(a.route,item,_clock,a.id) and near:
			_say(a,"SHARE_MEAL","BASKET_OPEN")
		if free and a.route>=Hills.FIRST: villages.accept(a.route,item,_clock,a.id)
		senders[_homes._trade.goods.find(item)] = a.id
		a.package = null
		a.trips_by_hand += 1
		a.glance = point
		a.pause = 1.66
		if near: _say(a,"ARRIVED","OTHER_DOOR")
	a.leave = _clock+1.15
	if not _bedtime(a) and _wants_company(a):
		_begin(a,Hobby.DINE)
	else:
		_begin(a,Hobby.REST if _bedtime(a) and a.route==a.home else Hobby.WALK)


func _wants_company(a: Local) -> bool:
	return tables.can_serve(a.route) and (a.hunger>.55 or (a.host>=0 and people[a.host].home==a.route)) and _clock-a.last_meal>2.1


func _turn(a: Local,near: bool) -> void:
	var link := paths.passes[a.link]
	if not a.crossing:
		a.at = .0 if link.a==a.route else link.lane.get_baked_length()
		a.crossing = true
		if near: _say(a,"CROSS","OTHER_SLOPE")
	else:
		a.crossing = false
		a.route = link.other(a.route)
		a.at = link.gate(a.route)
		a.spot = paths.tracks[a.route].get_closest_offset(walks.rests[a.route])
		a.last_trip = _clock
		a.leave = _clock+1.36+.29*(a.id%4)
		a.visits += 1
		a.friend_place = -1.
		if a.package:
			if a.route==a.home: a.link = -1
			_begin(a,Hobby.DELIVER)
		elif a.route==a.home:
			a.link = -1
			_begin(a,Hobby.REST if _bedtime(a) else Hobby.WALK)
		else:
			_begin(a,Hobby.DINE if _wants_company(a) else (Hobby.GATHER if a.seed>=0 else Hobby.SEW))
			a.direction = -1.
	a.body.position = _position(a)


func _bench_pose(a: Local,dt: float,rising: bool) -> void:
	var seat := walks.seats[a.route]
	var neighbour := a.rhythm.expected
	if neighbour<0 and a.rhythm.meetings>0 and _clock-a.rhythm.remembered<.61:
		neighbour = a.rhythm.old_friend
	if a.bench<=.0:
		var side := (-1. if a.id<neighbour else 1.) if neighbour>=0 else (-1. if a.id%2 else 1.)
		var free := true
		for other in people:
			if other==a or other.route!=a.route or other.bench<=.0: continue
			if not free:
				if a.rhythm.expected<0: a.stop = _clock
				a.body.work(a.body.position,seat.origin+Vector3.UP,_wind.elapsed,dt,false,false,true)
				return
			free = false
			side = -other.bench_side
		a.bench_side = side
	var x := .41*a.bench_side
	var front := seat*Vector3(x,0,-.57)
	front.y = paths.ground(Vector2(front.x,front.z)).y
	var here := a.body.position
	if a.bench<=.0 and here.distance_squared_to(front)>.004:
		var step := here.move_toward(front,dt*1.35)
		step.y = paths.ground(Vector2(step.x,step.z)).y
		if (here-front).slide(Vector3.UP).length_squared()>.004:
			a.body.work(step,front,_wind.elapsed,dt,false,false,true,paths.ground)
			return
	var facing := seat.basis.get_euler().y
	var turn := wrapf(facing-a.body.rotation.y,-PI,PI)
	if a.bench<=.0 and absf(turn)>.13:
		var step_angle := clampf(turn,-dt*5.4,dt*5.4)
		a.body.work(front,front-seat.basis.z+Vector3.UP,_wind.elapsed,dt,false,false,true)
		a.body.rotation.y = facing-turn+step_angle
		a.body.stride += absf(step_angle)*3.6
		for i in 2:
			var lift := maxf(.0,sin(a.body.stride+PI*i))*.056
			Body.Gait.plant(a.body.legs[i],Vector4(.0,lift,.0,.0),.018)
		return
	a.bench = move_toward(a.bench,.0 if rising else 1.,dt*1.62)
	var u := smoothstep(.0,1.,a.bench)
	# Move the hips back before settling. On the way up the feet take the load first.
	var point := front.lerp(seat*Vector3(x,-.266,-.14),u)
	point.y = lerpf(front.y,seat.origin.y-.266,smoothstep(.11,1.,a.bench))
	a.body.position = point
	a.body.work(point,point,_wind.elapsed,dt,false,false,true)
	a.body.rotation.y = facing
	if neighbour>=0: a.body.chest.rotation.y = .29*a.bench_side*u
	a.body.head.rotation.x = -.33*u
	a.body.sit(u)
	var foot := a.body.to_local(front)
	for i in 2:
		var planted := Vector4(foot.z,foot.y,.0,.0)
		Body.Gait.plant(a.body.legs[i],planted,.018*(1.-u))
	a.body.forearms[0].rotation.x = lerpf(a.body.forearms[0].rotation.x,1.48,u)


func _advance(a: Local,dt: float,away: bool) -> void:
	var track := _lane(a)
	var len_m := track.get_baked_length()
	var position_now := a.body.position
	var yielding := _clock<a.yield_until and not a.homeward and not a.crossing
	a.aside = move_toward(a.aside,1. if yielding else .0,dt*1.74)
	var rain := _wind.climate.rainfall(position_now)
	var flow := Vector3.ZERO
	if not a.indoors:
		flow = _wind.climate.flow(position_now)
		if not away: flow += _wind.sample_at(position_now)
	var night := _bedtime(a)
	var near := not away and position_now.distance_squared_to(_wind.player.position)<85.*85.
	if a.indoors: near = near and _residence(a).root.visible
	a.body.visible = near
	a.jar.visible = near and not a.indoors and a.source_bed>=0 and not a.package and a.action in [Hobby.WALK,Hobby.GATHER,Hobby.REST,Hobby.VISIT] and not a.thread.visible
	if near:
		a.body.forearms[1].rotation.z = .0
		a.body.fatigue = smoothstep(.15,.95,a.tired)
		a.body.wrap_up(_season.w+rain*.51-(_residence(a).warmth*.74 if a.indoors else .0),_wind.elapsed)
	a.gear.visible = near
	a.hunger = minf(1.,a.hunger+dt*(.0011 if night else .0032 if a.action in [Hobby.TEND,Hobby.RIDE] else .0024))
	if a.host>=0 and _clock-a.invited>28.: a.host = -1
	a.lonely = minf(1.,a.lonely+dt*.004)
	if not a.indoors and _season.y>.32:
		var heat := smoothstep(.67,1.08,_wind.climate.sample(position_now).x)
		a.tired += dt*.006*heat*(1.-smoothstep(.5,3.,flow.length()))
	var resting_here := not a.freight and a.action==Hobby.REST and not a.homeward and (a.indoors or absf(a.at-a.spot)<.05)
	a.tired = clampf(a.tired+dt*(-.027 if resting_here else .008 if a.action==Hobby.RIDE else .0036),0.,1.)
	a.recall *= exp(-dt*.0019)
	a.pause = maxf(.0,a.pause-dt)
	a.greeting = maxf(.0,a.greeting-dt)
	a.social.advance(dt,a.social.partner<0 and a.pause<=0. and a.seat<0 and (not a.indoors or _residence(a).company.size()==1))
	if a.social.partner>=0:
		var other := people[a.social.partner]
		if night or _clock>=a.social.together_until or a.social.quiet_until>_clock or a.route!=other.route or absf(a.at-other.at)>6.:
			_part(a)
	if a.freight and a.freight.maker==a.id: return
	if a.freight and a.freight.stage==Hills.Stage.LIFT:
		var yard := a.freight
		if near:
			a.body.work(yard.pickup,yard.root.to_global(Vector3(0,.84,3.36)),_wind.elapsed,dt,false,false,true)
		else: a.body.position = yard.pickup
		return
	if a.indoors:
		a.thread.hide()
		_inside(a,dt,night,near)
		return
	if a.leaving_table:
		var t := tables.places[a.route]
		var here := t.root.to_local(position_now)
		var exit_point := _position(a)
		var x := 1.43 if here.x>=0. else -1.43
		if here.z<-.89 and absf(here.x)<1.37:
			exit_point = t.root.to_global(Vector3(x,.0,-1.06))
		elif here.z<.89:
			exit_point = t.root.to_global(Vector3(x,.0,1.08))
		var leaving := position_now.move_toward(exit_point,dt*1.59)
		a.body.work(leaving,exit_point,_wind.elapsed,dt,false,false,true)
		a.body.position = leaving
		if leaving.distance_squared_to(_position(a))<.01: a.leaving_table = false
		return
	if a.doorstep>0. and not a.homeward:
		a.doorstep = maxf(0.,a.doorstep-1.17*dt)
		var back := _position(a)
		a.body.work(back,track.sample_baked(a.at),_wind.elapsed,dt,false,false,true)
		a.body.position = back
		if a.doorstep<=0.:
			a.social.visit = -1
			if a.route!=a.home: a.leave = _clock
		return
	if a.package and (a.package.piece.current or a.package.piece.state!=Trade.Parts.State.ATTACHED or a.package.piece.carrier!=a.body.forearms[0]):
		a.package = null
		if near: _say(a,"SLIP","SLIPPED_AWAY")
	if a.package:
		a.package.piece.pose = a.package.piece.carrier.global_transform*a.package.piece.attachment
	var due := a.rhythm.expected>=0 and _clock>=a.rhythm.rendezvous and _clock<a.rhythm.part_at
	if due and a.action in [Hobby.WALK,Hobby.KITE,Hobby.GATHER,Hobby.RIDE,Hobby.SEW] and (rain<.59 or walks.sheltered[a.route]!=0) and (a.hunger<.81 or _expects_food(a)) and a.social.quiet_until<=_clock:
		a.stop = _clock
	var interrupted := rain>.59 and a.action==Hobby.KITE
	if a.action in [Hobby.FISH,Hobby.RIDE,Hobby.GATHER] and rain>.66+.24*a.rhythm.patience and _clock>=a.rhythm.weather_delay:
		interrupted = true
	if not a.homeward and a.action not in [Hobby.VISIT,Hobby.DELIVER] and not a.hook and (_clock>=a.stop or (night and a.action!=Hobby.REST) or interrupted):
		if interrupted: a.rhythm.postpone(a.action,_clock)
		_choose(a,rain,flow.length())
		if a.leaving_table: return
	if not night and not a.homeward and not a.crossing: _lend_a_hand(a,rain)
	if not near: a.bench = .0
	if a.bench>.0 and (a.action!=Hobby.REST or a.homeward):
		_bench_pose(a,dt,true)
		return
	var dining := a.action==Hobby.DINE
	var tending := a.action==Hobby.TEND
	var delivery := a.action==Hobby.DELIVER
	var visiting := a.action==Hobby.VISIT
	var sewing := a.action==Hobby.SEW
	var riding := a.action==Hobby.RIDE
	var gathering := a.action==Hobby.GATHER
	var travelling := riding or a.action==Hobby.WALK or gathering
	var destination := len_m if a.direction>0. else 0.
	var home_gate := _gate(a) if a.homeward else len_m
	if a.action==Hobby.REST: destination = home_gate if a.homeward else a.spot
	if not night and a.returning:
		destination = a.friend_place
	if a.action==Hobby.FISH: destination = .49*(a.id%3)
	if a.action==Hobby.KITE: destination = clampf(a.at,len_m*.19,len_m*.73)
	if visiting:
		var link := paths.passes[a.link]
		destination = (len_m if link.a==a.route else .0) if a.crossing else link.gate(a.route)
		if a.pickup>=0. and not a.crossing: destination = a.pickup
	if tending or delivery: destination = _counter_at(a.route)
	if dining: destination = tables.places[a.route].at
	if sewing: destination = looms.stalls[a.route].at+.46*(a.id%3-1)
	var distance := destination-a.at
	var walking := absf(distance)>.05
	var ahead := track.sample_baked(clampf(a.at+signf(distance),0.,len_m))
	var axis := position_now.direction_to(ahead)
	var tail := flow.dot(axis)
	var rate := clampf(3.58+tail*.41-axis.y*3.1-a.tired*.74,1.18,6.9) if riding else 1.17*a.rhythm.stride*a.footing
	if a.social.partner>=0:
		var other := people[a.social.partner]
		var lead := (a.at-other.at)*a.direction
		rate = clampf(1.23-.36*maxf(a.tired,other.tired)-.63*lead,.0,1.64)
		if lead>1.42:
			a.glance = other.body.position+Vector3.UP
			a.pause = maxf(a.pause,.29)
		if near: rate += clampf(_wind.disturbance(position_now+Vector3.UP).dot(axis)*.14,-.53,.57)
	if a.freight and a.freight.tandem:
		var mate := people[a.freight.maker]
		rate = minf(rate,1.08*mate.rhythm.stride)*(.91-.13*mate.tired)
	if not riding and walking:
		# Shorten the climb and check the descent on wet or steep ground.
		var slope := (ahead.y-track.sample_baked(a.at).y)/maxf(.35,minf(1.,absf(distance)))
		rate *= 1.-smoothstep(.07,.58,absf(slope))*(.29+.13*rain if slope>.0 else .18+.21*rain)
		rate = maxf(.0,rate)
		rate *= 1.-.17*smoothstep(.27,.92,a.tired)
	if riding and near and _wind.disturbance(position_now+Vector3.UP).dot(axis)>1.6:
		a.recall.y = minf(1.,a.recall.y+dt)
		_say(a,"PEDAL","SPIN_ALONG")
	if not away and a.wait_behind>=0 and walking and not a.crossing and not a.homeward and a.action in [Hobby.WALK,Hobby.GATHER]:
		var front := people[a.wait_behind]
		var gap := (front.at-a.at)*signf(distance)
		if front.route==a.route and not front.indoors and not front.crossing and gap>.0:
			rate = minf(rate,maxf(.0,gap-.81)/maxf(.34,dt))
	var old := a.at
	if a.pause<=0. and walking:
		a.at = move_toward(a.at,destination,rate*dt)
	a.pace = absf(a.at-old)/maxf(dt,.001)
	if a.at!=old: travelled.emit(a,old,_clock,rain)
	if visiting and absf(a.at-destination)<.051:
		if not a.crossing and a.pickup>=0.: _collect(a,near)
		else: _turn(a,near)
		return
	if delivery and not walking:
		_deliver(a,near)
		return
	if travelling and absf(a.at-destination)<.051:
		if a.social.partner>=0: _part(a)
		if a.returning:
			a.returning = false
			a.pause = 2.75
			a.glance = ahead+Vector3.UP
		a.direction *= -1.
		a.stop = minf(a.stop,_clock+.071)
	if not travelling and walking:
		a.stop = maxf(a.stop,_clock+.26)
	if walking and absf(a.at-destination)<.05 and a.action==Hobby.FISH:
		a.catch_at = _clock+.072+.016*(a.id%6)
	var point := _position(a)
	if a.freight and a.freight.elapsed<1.8:
		point = position_now.move_toward(point,dt*1.66)
	if a.homeward and absf(a.at-home_gate)<.12:
		if _residence(a).door>=0 and a.doorstep<6.4:
			a.doorstep = minf(6.4,a.doorstep+1.17*dt)
			point = _position(a)
			a.body.work(point,point,_wind.elapsed,dt,false,a.freight!=null,true)
			a.body.position = point
			return
		a.body.position = point
		_enter(a)
		return
	if not night and not visiting and (gathering or sewing or a.action==Hobby.WALK):
		if not sewing and not a.homeward and not a.returning and not a.package:
			passing.emit(a,old,_clock)
		if not sewing and a.route==a.home and _season.z>.31 and a.rhythm.harvest<2 and not a.package and not a.homeward:
			var patch := grove.nearby(a.route,a.at)
			if patch>=0 and a.room.stores+a.rhythm.harvest<3 and _clock-a.picked>.17 and grove.plots[patch].fruit>.54:
				if grove.exchange(patch,-1,_season):
					a.rhythm.harvest += 1
					a.picked = _clock
					a.pause = 1.86
					a.glance = grove.plots[patch].position+Vector3.UP
		_basket(a,near)
		if a.pause<=0. and _clock>=a.work and not a.package: _tend_garden(a,near)
	if not night and (gathering or (a.seed>=0 and a.action==Hobby.WALK)) and _clock-a.picked>.17:
		var patch := grove.nearby(a.route,a.at)
		if patch>=0 and grove.exchange(patch,a.seed,_season,a.packet):
			if a.seed<0 and tables.supply(a.route)<.67:
				tables.contribute(a.route,0,a.id,.56)
			a.packet = grove.packet(patch) if a.seed<0 else PackedInt32Array()
			a.seed = patch if a.seed<0 else -1
			a.picked = _clock
			a.pause = 1.86
			a.glance = grove.plots[patch].position
			if near: _say(a,"PICK" if a.seed>=0 else "SOW","BASKET_PATH")
	if not walking and a.action==Hobby.REST and not a.homeward:
		if walks.sheltered[a.route]!=0: a.tired = maxf(.0,a.tired-dt*(.012+.027*rain))
		if a.rhythm.expected>=0: at_bench.emit(a,_clock)
		elif (a.bench>.95 or not near) and a.rhythm.familiar_seat(a.route,_clock)>.0:
			a.rhythm.revisited = _clock
			a.heart.seen = _clock
			a.heart.smile = .78
			if near: _say(a,"REMEMBER_SEAT")
	if a.hook: _reel(a,dt)
	var focus := ahead+Vector3.UP*1.32 if walking else point+Vector3.UP+Vector3.FORWARD
	if a.action==Hobby.FISH and not walking:
		focus = paths.water[a.route]
		if not near and not a.hook and _clock>=a.catch_at: _catch_fish(a,false)
	if dining and not walking:
		var t := tables.places[a.route]
		var chair := tables.position_at(t,a.seat)
		focus = t.root.position+Vector3.UP
		if a.dish>=0:
			point = chair
		else:
			var edge := t.root.to_global(Vector3(1.43 if a.seat%2 else -1.43,.0,1.05))
			var here := t.root.to_local(position_now)
			var next := chair
			if a.seat>=2 and here.z>-.91:
				if absf(here.x)<1.38 and here.z>.87: next = edge
				else: next = edge-t.root.basis.z*2.12
			point = position_now.move_toward(next,dt*1.64)
			if point.distance_squared_to(chair)>.12: a.stop = maxf(a.stop,_clock+.13)
		if point.distance_squared_to(chair)<.12 and a.rhythm.sharing_with>=0 and a.rhythm.bundle<0 and a.rhythm.rendezvous-_clock<3.:
			at_table.emit(a,_clock)
		if point.distance_squared_to(chair)<.12 and a.dish<0 and _clock-a.last_meal>2.1 and (a.rhythm.bundle<0 or a.hunger>.46):
			var special: int = tables.seasonal.call(a.route,_clock) if tables.seasonal.is_valid() else -1
			var clay := t.pantry.z>.0
			a.dish = tables.eat(t,special if special>=0 else a.savour.max_axis_index(),_clock)
			if a.dish>=0:
				a.last_meal = _clock
				mobiles.sit(a.route,a.id,a.seat,a.colour)
				a.meals += 1
				for guest in t.seats:
					if guest>=0 and guest!=a.id and people[guest].dish>=0:
						a.met.erase(guest)
						people[guest].met.erase(a.id)
						_talk(a,people[guest])
				a.stop = maxf(a.stop,_clock+.49)
				a.hunger *= .13
				a.tired *= .61 if t.pantry.z>.0 else .77
				a.savour[a.dish] = minf(1.,a.savour[a.dish]+.08)
				var donor := t.donors[a.dish]
				if donor>=0 and donor!=a.id:
					a.thank = donor
					a.social.remember(donor,Moment.GIFT,a.route,_clock,.16)
					a.friends[donor] = minf(1.,a.friends.get(donor,.0)+.19)
				served_here.emit(a,_clock,clay)
				after_meal.emit(a,_clock)
				if near: _say(a,"TASTE","SERVED_HERE")
			else:
				a.stop = minf(a.stop,_clock+.05)
		if t.painted>a.learned and not t.pattern.is_empty(): _learn(a,t.pattern,t.painted)
	if tending and not walking:
		var yard := villages.yards[a.route-Hills.FIRST]
		var joining := not yard.crew.has(a.id)
		var slot := yard.join(a.id)
		if slot<0:
			_begin(a,Hobby.WALK)
			return
		var station := yard.station(slot)
		if joining and yard.stage==Hills.Stage.FREE and a.hunger<.61 and a.tired<.62 and a.rhythm.expected<0:
			a.stop = maxf(a.stop,_clock+.26+.19*a.rhythm.patience)
		focus = station-yard.root.basis.z*.62+Vector3.UP*.84
		point = position_now.move_toward(station,dt*1.17)
		if point.distance_squared_to(yard.worker)<1.2:
			villages.assist(a.route,dt)
			if a.rhythm.familiar_work(a.route,_clock)>.0:
				a.rhythm.worked_again = _clock
				if near: _say(a,"WORK_AGAIN")
			if _clock>=yard.player_wind and _clock-yard.player_wind<.006 and yard.player_wind>a.rhythm.helped_at:
				a.rhythm.helped_at = yard.player_wind
				a.rhythm.know_wind(_clock,"WIND_MILL")
				a.rhythm.helped_yard = a.route
	if sewing and not walking:
		var porch := looms.stalls[a.route]
		point = position_now.move_toward(porch.seat+porch.along*(a.id%3-1)*.69,dt*1.16)
		focus = porch.center+Vector3.UP*1.24
		if _clock>=a.work and point.distance_squared_to(porch.seat)<1.4:
			a.work = _clock+.17
			var incoming := porch.date<a.learned and a.learned>=0.
			looms.visit(porch,a.id,_clock,a.print_data,a.learned)
			_learn(a,porch.cloth,porch.date)
			if near and incoming: _say(a,"HANG","NEW_AWNING")
	if a.pause>0.: focus = a.glance
	if a.pause>.0 and a.tending_until>_clock and not a.package:
		var shift := sin(PI*clampf(a.pause/2.47,.0,1.))
		var facing := point.direction_to(focus).slide(Vector3.UP)
		var step := point+facing*minf(1.29,maxf(.0,point.distance_to(focus)-1.23))*shift
		point = paths.ground(Vector2(step.x,step.z))
	if not near:
		a.body.position = point
		a.gear.clear()
		return
	if a.gear.kite.visible: focus = a.gear.kite.position
	var surface := Callable()
	if not riding and walking and a.doorstep<=.0 and point.distance_squared_to(_wind.player.position)<324.:
		if a.crossing and a.link==paths.footbridge:
			surface = paths.deck
		elif a.crossing or len_m-a.at>3.:
			surface = paths.ground
	var hand_free := not a.freight and not a.jar.visible and not a.thread.visible and not riding and not a.hook and a.action not in [Hobby.KITE,Hobby.FISH,Hobby.TEND,Hobby.SEW]
	var resting := not walking and a.action==Hobby.REST and not a.homeward and not a.package
	if resting:
		_bench_pose(a,dt,false)
	else:
		a.body.work(point,focus,_wind.elapsed,dt,a.greeting>.0 and hand_free and a.rhythm.gesture<=.0,a.freight!=null and not a.freight.tandem,true,surface)
	a.gear.basket.visible = (gathering or a.rhythm.harvest>0) and not a.package and not tending and not dining and not riding
	if tending or sewing:
		var arrived := not walking and point.distance_squared_to(position_now)<.0001
		a.work_pose = move_toward(a.work_pose,1. if arrived else .0,dt*3.4)
		if tending and not a.body._skeleton._near: a.utensil.position = Vector3(0,-.314,-.084)
	a.utensil.visible = not walking and (((dining or resting) and a.dish>=0) or (tending and a.work_pose>.1))
	if resting and a.dish>=0:
		a.utensil.mesh = tables.hands[a.dish]
		a.utensil.rotation = Vector3(-1.65,0,0)
		a.body.forearms[0].rotation.x = 1.48+.34*sin(_wind.elapsed*2.7)
		a.body.head.rotation.x = -.28+.09*cos(_wind.elapsed*2.7)
	if a.package:
		a.body.forearms[0].rotation.x = 1.28
		a.body.arms[0].rotation.x = .37
	elif dining and not walking:
		var t := tables.places[a.route]
		if point.distance_squared_to(tables.position_at(t,a.seat))<.12:
			a.body.position.y = t.root.position.y-.278
			a.body.rotation.y = t.root.rotation.y+(.0 if a.seat<2 else PI)
			a.body.sit()
			var sip := smoothstep(.23,.88,sin(_wind.elapsed*1.68+a.id))
			a.body.arms[0].rotation.x = .44+.66*sip
			a.body.forearms[0].rotation.x = 1.25+.82*sip
			a.body.head.rotation.x = -.19+.27*sip
			if a.dish>=0:
				a.utensil.mesh = tables.hands[a.dish]
				a.utensil.rotation = Vector3(-1.69-sip*.96,0,0)
	elif tending and not walking and a.work_pose>.0:
		var craft := villages.yards[a.route-Hills.FIRST].kind
		var yard := villages.yards[a.route-Hills.FIRST]
		if yard.packer==a.id:
			a.utensil.mesh = villages.twine
			Tasks.bind_wrap(a.body,a.utensil,_wind.elapsed*a.rhythm.pace,smoothstep(.0,1.,a.work_pose))
		else:
			a.utensil.mesh = tables.tools[craft]
			Tasks.craft(a.body,a.utensil,craft,_wind.elapsed*a.rhythm.pace+a.id,smoothstep(.0,1.,a.work_pose))
	elif sewing and not walking:
		Tasks.stitch(a.body,_wind.elapsed*a.rhythm.pace+a.id,smoothstep(.0,1.,a.work_pose))
	elif gathering or a.rhythm.harvest>0:
		a.body.forearms[0].rotation.x = 1.22
		if a.pause>0.:
			a.body.chest.rotation.x = -.52
			a.body.arms[1].rotation.x = .49
	elif riding:
		a.gear.pedal(absf(a.at-old))
	elif not walking and a.action==Hobby.FISH:
		_fish(a,paths.water[a.route],dt)
	elif not walking and a.action==Hobby.KITE:
		var gust := a.gear.fly(_wind,dt,rain)
		if a.gear.lift>.68 and not a.raised:
			a.raised = true
			a.recall.z = minf(1.,a.recall.z+.32)
			_say(a,"HIGH","PAPER_SKY")
		if gust<.31: a.recall.z = maxf(-1.,a.recall.z-dt*.043)
	if a.jar.visible:
		a.body.arms[1].rotation.x = .56
		a.body.forearms[1].rotation.x = 1.12
		a.jar.rotation.x = -1.68+.081*sin(_wind.elapsed*2.)
	if a.pause>.0 and a.tending_until>_clock:
		var scoop := sin(a.pause*PI/2.47)
		a.body.chest.rotation.x = -.16-.52*scoop
		a.body.head.rotation.x = -.34
		a.body.arms[0].rotation.x = .64+.52*scoop
		a.body.forearms[0].rotation.x = .77-.54*scoop
		if a.jar.visible:
			a.body.arms[1].rotation.x = .6+.66*scoop
			a.jar.rotation.x = -1.68-.83*scoop
	if a.gear.basket.visible:
		a.gear.load_basket(a.rhythm.harvest)
		a.body.arms[0].rotation.z = -.32
		a.gear.basket.global_transform = Transform3D(a.body.global_basis,Tasks.palm_at(a.body,0))
	if a.gear.basket.visible or a.dish>=0 or a.package: a.body._skeleton.grip.x = .72
	if a.jar.visible or a.thread.visible: a.body._skeleton.grip.y = .68
	if a.social.partner>=0:
		var partner := people[a.social.partner]
		var across := a.body.to_local(partner.body.position)
		var attention := .5+.5*sin(_wind.elapsed*(.96+.31*a.rhythm.curiosity)+a.id)
		var angle := clampf(atan2(-across.x,-across.z),-.88,.88)
		a.body.head.rotation.y = angle*(.28+.53*attention)
		a.body._attention.x = clampf(angle-a.body.head.rotation.y,-.43,.43)
		if a.pause>.0 and not riding: a.body.forearms[1].rotation.x = 1.25
		if a.social.shared_line>=.0 and a.social.shared_line==partner.social.shared_line and a.thread.visible:
			a.body.arms[1].rotation.x = .85+.13*sin(_wind.elapsed*3.)
			a.body.forearms[1].rotation.x = .79
			a.thread.rotation.x = PI*.5+.23*sin(_wind.elapsed*2.+a.id)
	elif _clock<a.social.goodbye and not riding:
		a.body.arms[1].rotation.x = 2.34
		a.body.forearms[1].rotation.z = .39*sin(_wind.elapsed*6.)
	else:
		a.body.forearms[1].rotation.z = .0
	if not a.freight and (not walking or a.pause>0.):
		_recognise(a,point)
	if a.body.feel(_wind.exposed(a.body.head.to_global(Vector3.UP*.66)),dt,hand_free):
		_say(a,"COOL")


func catch_up(hour: float) -> void:
	var gap := hour-_clock
	if gap>.06:
		var steps := clampi(ceili(gap*6.),1,18)
		var span := minf(gap,3.)/steps
		_clock = hour-span*steps
		for i in steps:
			_clock += span
			_season = Year.weights(_clock)
			for a in people: _advance(a,span*60.,true)
			elapsed_step.emit(span*60.,_clock)
			if i%3==0: _gather(true)
		_clock = hour


func advance(dt: float,hour: float) -> void:
	catch_up(hour)
	_clock = hour
	_season = Year.weights(hour)
	grove.advance(dt,hour)
	looms.advance(dt,hour)
	_quiet -= dt
	if _reply_from: _answer(dt)
	walks.advance(_wind,dt)
	for a in people:
		a.wait += dt
		var range_sq := a.body.position.distance_squared_to(_wind.player.position)
		# Stagger distant walkers without changing their elapsed time or schedules.
		if range_sq>85.*85. and a.wait<.33 and Engine.get_physics_frames()%17!=a.id%17: continue
		if range_sq>31.*31. and range_sq<=85.*85. and a.wait<.082 and Engine.get_physics_frames()%3!=a.id%3: continue
		_advance(a,a.wait,false)
		a.wait = 0.
	villages.advance(dt,hour)
	tables.advance(dt,hour)
	hearths.advance(dt,hour)
	mobiles.advance(dt,hour)
	gardens.advance(dt,hour)
	_meet -= dt
	if _meet<=0.:
		_meet = .43
		grove.brush_goods(_homes._trade,hour)
		if not stitches.lines.is_empty():
			for a in people:
				if a.indoors or not a.body.visible or a.action==Hobby.RIDE: continue
				var line := stitches.nearest(a.body.position+Vector3.UP,3.8)
				if line and line.born>a.learned:
					if _share_drawing(a,line): continue
					_learn(a,line.print_data,line.born)
					a.pause = 1.43
					a.glance = line.points[0]
					a.news = Hobby.SEW
					a.heard = hour
					a.heard_from = -1
					_say(a,"SKETCH","SEEN_STITCH")
		_gather()


func snapshot() -> Dictionary:
	var album: Array[PackedByteArray] = []
	var rows: Array = []
	for a in people:
		rows.append([a.at,a.direction,a.action,a.stop,a.tired,a.lonely,a.trips,a.recall,a.trust,a.met,a.news,a.heard,a.catch_at,a.landed,a.visitor,a.last_visit,a.wind_memory,a.heard_from,a.friend_place,a.indoors,a.returning,a.seed,a.picked,a.gifts,
			a.route,a.link,a.crossing,a.leave,a.last_trip,a.packet,looms.remember(a.print_data,album),a.learned,a.work,a.friends,a.visits,a.thank,a.last_box,
			_homes._trade.goods.find(a.package) if a.package and not a.package.piece.current and a.package.piece.state==Trade.Parts.State.ATTACHED and a.package.piece.carrier==a.body.forearms[0] else -1,a.pickup,a.trips_by_hand,a.pen_pal,a.doorstep,a.hunger,a.seat,a.dish,a.last_meal,a.host,a.invited,a.meals,a.savour,a.companion,a.homeward,a.heading_out,a.arrived,a.rested,a.returns,a.body.position,a.social.snapshot(),a.rain_jar,a.source_bed,a.rhythm.snapshot(),a.heart.snapshot(),a.bed_step,a.lying])
	return {"graded":true,"gardens":gardens.snapshot(),"mobiles":mobiles.snapshot(album),"rooms":hearths.snapshot(album),"rows":rows,"hour":_clock,"grove":grove.snapshot(),"looms":looms.snapshot(album),"album":album,"tables":tables.snapshot(),"villages":villages.snapshot(),"senders":senders}


func restore(data: Dictionary) -> void:
	if data.is_empty(): return
	_reply_from = null
	_clock = data.hour
	tables.restore(data.get("tables",[]))
	for a in people:
		a.freight = null
		a.unpacking = null
		if a.id<data.rows.size() and a.seat>=0:
			tables.places[a.route].seats[a.seat] = -1
			a.seat = -1
	villages.restore(data.get("villages",{}))
	senders.assign(data.get("senders",{}))
	grove.restore(data.get("grove",{}))
	var album: Array = data.get("album",[])
	looms.restore(data.get("looms",[]),album)
	hearths.restore(data.get("rooms",[]),album)
	mobiles.restore(data.get("mobiles",[]),album)
	gardens.restore(data.get("gardens",[]))
	visiting_rooms.clear()
	for a in people:
		if a.id>=data.rows.size() and a.indoors: _residence(a).company.append(a.id)
	for i in mini(people.size(),data.rows.size()):
		var a := people[i]
		var row: Array = data.rows[i]
		a.social = Memory.new(a.id)
		if row.size()>57:
			a.social.restore(row[57])
			if row.size()>59:
				a.rain_jar = row[58]
				a.source_bed = row[59]
			if row.size()>60: a.rhythm.restore(row[60])
			if row.size()>61: a.heart.restore(row[61])
			if row.size()>63:
				a.bed_step = row[62]
				a.lying = row[63]
			if a.social.visit>=0 and (row[51] or row[19]): visiting_rooms[_residence(a)] = a.id
		elif row.size()>33:
			for id: int in row[33]:
				a.social.remember(id,Moment.ROAD,a.home,row[9].get(id,_clock),row[33][id])
		a.at = row[0]
		a.direction = row[1]
		a.action = int(row[2]) as Hobby
		a.stop = row[3]
		a.tired = row[4]
		a.lonely = row[5]
		a.trips = row[6]
		a.recall = row[7]
		a.trust.assign(row[8])
		a.met.assign(row[9])
		a.news = row[10]
		a.heard = row[11]
		a.catch_at = row[12]
		a.landed = row[13]
		a.visitor = row[14]
		a.last_visit = row[15]
		a.wind_memory.assign(row[16])
		a.heard_from = row[17]
		a.friend_place = row[18]
		a.indoors = row[19]
		a.returning = row[20]
		if row.size()>23:
			a.seed = row[21]
			a.picked = row[22]
			a.gifts = row[23]
		if row.size()>34:
			a.route = row[24]
			a.link = row[25]
			a.crossing = row[26]
			a.leave = row[27]
			a.last_trip = row[28]
			a.packet = row[29]
			_learn(a,looms.picture(row[30],album),row[31])
			a.work = row[32]
			a.friends.assign(row[33])
			a.visits = row[34]
			if row.size()>36:
				a.thank = row[35]
				a.last_box = row[36]
			if row.size()>40:
				a.pickup = row[38]
				a.trips_by_hand = row[39]
				a.pen_pal = row[40]
				if row.size()>41: a.doorstep = row[41]
				if row.size()>50:
					a.hunger = row[42]
					a.seat = row[43]
					a.dish = row[44]
					a.last_meal = row[45]
					a.host = row[46]
					a.invited = row[47]
					a.meals = row[48]
					a.savour = row[49]
					a.companion = row[50]
					if a.seat>=0: tables.places[a.route].seats[a.seat] = a.id
				if row[37]>=0:
					a.body.position = _position(a)
					_carry(a,_homes._trade.goods[row[37]])
			a.spot = paths.tracks[a.route].get_closest_offset(walks.rests[a.route])
		if not data.get("graded",false) and not paths.land.original_lengths.is_empty():
			var road := paths.tracks.size()+a.link if a.crossing else a.route
			a.at = clampf(a.at/paths.land.original_lengths[road],.0,1.)*_lane(a).get_baked_length()
		elif a.crossing and row.size()>56 and row.size()<=63:
			a.at = _lane(a).get_closest_offset(row[56])
		a.at = clampf(a.at,.0,_lane(a).get_baked_length())
		a.body.position = _position(a)
		a.homeward = a.indoors or a.doorstep>0.
		a.heading_out = false
		if row.size()>56:
			a.homeward = row[51]
			a.heading_out = row[52]
			a.arrived = row[53]
			a.rested = row[54]
			a.returns = row[55]
			if a.indoors:
				a.body.position = row[56]
				if row.size()<=63:
					a.at = _gate(a)
					a.body.position = _residence(a).root.to_global(Vector3(0,.03,1.46))
			if a.social.partner>=0 and a.social.shared_line==a.learned and a.learned>=.0: a.thread.show()
		elif a.indoors:
			a.arrived = _clock
			a.at = _gate(a)
			a.doorstep = 6.4 if a.door>=0 else .0
			a.body.position = _position(a)
		if a.indoors:
			_residence(a).company.append(a.id)
			a.gear.clear()


	for yard in villages.yards:
		if yard.stage==Hills.Stage.FREE: continue
		var porter := people[yard.carrier]
		if yard.stage!=Hills.Stage.TABLE:
			porter.freight = yard
			if yard.tandem:
				var mate := people[yard.maker]
				mate.freight = yard
				mate.body.position = data.rows[mate.id][56]
			if not porter.indoors: porter.body.position = yard.pickup if yard.stage==Hills.Stage.LIFT else data.rows[porter.id][56]
		if yard.stage in [Hills.Stage.HOME,Hills.Stage.LOWER]: porter.room.at_board = porter.id
		if yard.unpacker>=0:
			people[yard.unpacker].unpacking = yard
			porter.room.at_board = yard.unpacker


func _gate(a: Local) -> float:
	var room := _residence(a)
	var lane := paths.tracks[room.route]
	return paths.gate_at(lane,room.door) if room.door>=0 else lane.get_baked_length()


func _enter(a: Local) -> void:
	if a.social.visit>=0:
		var host := people[a.social.visit]
		if not host.indoors or host.social.visit>=0 or host.heading_out or _bedtime(host) or _bedtime(a) or host.bed_step>0:
			visiting_rooms.erase(host.room)
			a.social.last_call = _clock
			a.homeward = false
			a.stop = _clock
			if a.doorstep<=0.: a.social.visit = -1
			return
	a.indoors = true
	a.thread.hide()
	a.gear.clear()
	a.gear.hide()
	a.arrived = _clock
	a.stop = _clock+.64+.19*(a.id%4)
	_residence(a).company.append(a.id)
	if a.social.visit>=0:
		a.social.calls += 1
		a.social.last_call = _clock
		a.host = -1
		a.stop = _clock+.63
		var host := people[a.social.visit]
		if host.indoors and _residence(host)==host.room:
			host.stop = maxf(host.stop,a.stop)
			host.heading_out = false
			if a.body.visible: _say(host,"COME_IN","OTHER_WINDOW")
	else: a.returns += 1
	home_arrival.emit(a,_residence(a),_clock)


func _keep_house(a: Local,r: Hearths.Room) -> void:
	flower_visit.emit(a,r,_clock)
	var local := _wind.climate.growing_season(r.root.global_position,_clock)
	if a.rhythm.harvest>0 and a.room==r:
		var stored := mini(3-r.stores,a.rhythm.harvest)
		for j in stored: r.pickers.append(a.id)
		r.stores += stored
		r.soil = minf(3.,r.soil+.19*(a.rhythm.harvest-stored))
		a.rhythm.harvest = 0
	if local.w>.27:
		r.fire = maxf(r.fire,.56+.43*local.w)
		r.warmth = maxf(r.warmth,r.fire)
		if r.stores>0 and a.hunger>.38 and r.pantry.x<1.32 and _clock-a.last_meal>2.1:
			r.stores -= 1
			r.pantry.x += .37
			r.donors[0] = r.pickers[0]
			r.pickers.remove_at(0)
			tables._show(r)
	var public_table := tables.places[r.route]
	if a.source_bed>=0 and (r.seed>=0 or r.drying<.34 or a.social.visit>=0):
		r.drying = minf(1.,r.drying+a.rain_jar.x)
		r.soil = minf(3.,r.soil+a.rain_jar.y)
		r.cover = minf(1.,r.cover+a.rain_jar.z)
		if r.seed>=0: r.sprout = minf(1.,r.sprout+a.rain_jar.x*.77+a.rain_jar.y)
		if a.social.visit>=0:
			var host := people[a.social.visit]
			host.social.remember(a.id,Moment.CARE,r.route,_clock,.27)
			host.thank = a.id
		a.source_bed = -1
		a.rain_jar = Vector3.ZERO
		a.jar.hide()
		if a.body.visible: _say(a,"WINDOW_JAR","CARRIED_RAIN")
	if a.social.visit<0 and _clock-r.stocked>3.:
		var k := r.local
		if public_table.pantry[k]>1.09 and r.pantry[k]<1.48:
			public_table.pantry[k] -= .52
			r.pantry[k] += .52
			r.donors[k] = public_table.donors[k]
			r.stocked = _clock
			tables._show(public_table)
		elif r.pantry[k]>1.62 and tables.contribute(a.home,k,a.id,.47):
			r.pantry[k] -= .47
			r.stocked = _clock
		tables._show(r)
	if a.social.visit<0 and a.hunger<.25 and r.family.size()>1 and r.pantry.x+r.pantry.y+r.pantry.w<.49:
		for id in r.family:
			if id==a.id or people[id].hunger<.54: continue
			var choice := people[id].savour.max_axis_index()
			if public_table.pantry[choice]<.84: continue
			public_table.pantry[choice] -= .37
			r.pantry[choice] += .37
			r.donors[choice] = a.id
			tables._show(public_table)
			tables._show(r)
			break
	if a.social.visit>=0 and a.seed<0 and r.seed>=0 and r.sprout>.67 and a.picked<a.arrived:
		a.seed = r.seed
		a.packet = grove.packet(r.seed) if r.lineage.is_empty() else r.lineage
		a.picked = _clock
		r.seed = -1
		r.sprout = .0
		r.lineage = PackedInt32Array()
		a.social.remember(a.social.visit,Moment.GIFT,r.route,_clock,.26)
		a.thank = a.social.visit
		if a.body.visible: _say(a,"WINDOW_SEED","TAKE_ROOT")
	elif a.seed>=0 and r.seed<0 and (a.social.visit<0 or a.picked<a.arrived):
		if a.social.visit>=0:
			var host := people[a.social.visit]
			host.social.remember(a.id,Moment.GIFT,r.route,_clock,.29)
			host.thank = a.id
			a.gifts += 1
			if a.body.visible: _say(a,"FOR_YOU","POT_GIFT")
		r.seed = a.seed
		r.lineage = a.packet
		a.seed = -1
		a.packet = PackedInt32Array()
		r.sprout = .0
	if a.learned>r.painted: hearths.hang(r,a.print_data,a.learned)
	elif r.painted>a.learned: _learn(a,r.pattern,r.painted)
	if a.hunger>.38 and _clock-a.last_meal>2.1:
		var food := tables.eat(r,a.savour.max_axis_index(),_clock)
		if food>=0:
			a.dish = food
			a.hunger *= .14
			a.last_meal = _clock
			a.meals += 1
			a.savour[food] = minf(1.,a.savour[food]+.09)
			r.warmth = 1.
			var donor := r.donors[food]
			if donor>=0 and donor!=a.id:
				a.thank = donor
				a.social.remember(donor,Moment.GIFT,r.route,_clock,.16)
				a.friends[donor] = minf(1.,a.friends.get(donor,.0)+.19)
	for id in r.company:
		if id==a.id: continue
		var b := people[id]
		if b.heading_out or b.bed_step>0 or _bedtime(b) or _bedtime(a) or _clock-a.met.get(id,-24.)<1.4: continue
		if b.body.position.distance_squared_to(a.body.position)>12.25: continue
		_talk(a,b)
		a.companion = id
		b.companion = a.id
		if b.tired>.42:
			b.tired *= .65
			b.social.remember(a.id,Moment.CARE,r.route,_clock,.23)
			b.friends[a.id] = minf(1.,b.friends.get(a.id,.0)+.22)
		if a.dish>=0: b.savour[a.dish] = minf(1.,b.savour[a.dish]+.08)


# Turn beside the stair before crossing the entrance hall.
func _around_stair(p: Vector3,target: Vector3) -> Vector3:
	if p.z<1.29 and target.z>=1.45:
		return Vector3(signf(p.x)*.64,.03,1.33)
	if p.z>=1.29 and target.z<1.29 and p.x*signf(target.x)<.61:
		return Vector3(signf(target.x)*.64,.03,1.33)
	if p.x*target.x<-.01 and p.z<1.29:
		return Vector3(signf(p.x)*.64,.03,1.33)
	return target


func _bedroom(a: Local,r: Hearths.Room,dt: float,near: bool,sleep: bool) -> void:
	if not near and sleep and a.lying>=1.:
		a.tired = maxf(.0,a.tired-dt*.019)
		return
	var bed := r.beds[a.place]
	var path := bed.path
	var p := r.root.to_local(a.body.position)
	var span := dt*1.12*a.rhythm.stride
	if a.lying>.0: p = path[-1]
	if not sleep and a.lying>.0:
		a.lying = move_toward(a.lying,.0,dt*.79)
		span = .0
	while span>.0:
		if sleep and a.bed_step==path.size():
			a.lying = move_toward(a.lying,1.,span*.63)
			break
		if not sleep and a.bed_step==0: break
		var target := path[a.bed_step if sleep else a.bed_step-1]
		var waypoint := _around_stair(p,target) if sleep and a.bed_step==0 and r.beds.size()>1 else target
		var distance := p.distance_to(waypoint)
		p = p.move_toward(waypoint,span)
		if distance>span: break
		span -= distance
		if waypoint!=target: continue
		a.bed_step += 1 if sleep else -1
	if a.lying>.0: p = path[-1].lerp(bed.frame.origin,smoothstep(.08,.75,a.lying))
	var point := r.root.to_global(p)
	var breath := sin(_wind.elapsed*1.61*a.rhythm.pace+a.id)
	bed.cover(smoothstep(.42,.96,a.lying),breath)
	if near:
		a.body.work(point,point,_wind.elapsed,dt,false,false,true)
		if a.lying>.0 or not sleep and a.bed_step==path.size():
			var seat := path[-1]-bed.frame.origin
			var turn := lerp_angle(atan2(-seat.x,-seat.z),bed.frame.basis.get_euler().y,smoothstep(.27,.9,a.lying))
			a.body.rotation.y = lerp_angle(a.body.rotation.y,r.root.global_rotation.y+turn,1.-exp(-dt*16.)) if a.lying<.25 else r.root.global_rotation.y+turn
			a.body.recline(a.lying,_wind.elapsed,1. if a.id%2 else -1.)
		elif absf(p.x)<.36 and p.y>.08:
			a.body.chest.rotation.x = -.19
			a.body.forearms[1].rotation.x = .72
	elif a.lying<=.0 and not a.body._skeleton.transform.is_equal_approx(Transform3D.IDENTITY):
		a.body.recline(.0,.0,1.)
	a.body.position = point
	a.pace = .0
	if a.lying>=.98: a.tired = maxf(.0,a.tired-dt*.019)


func _inside(a: Local,dt: float,night: bool,near: bool) -> void:
	var r := _residence(a)
	var guest := a.social.visit>=0
	if a.dish>=0 and _clock-a.last_meal>.16: a.dish = -1
	a.gear.hide()
	a.utensil.hide()
	if guest:
		var host := people[a.social.visit]
		a.heading_out = night or _clock>=a.stop or host.heading_out or not host.indoors or host.social.visit>=0 or _bedtime(host)
	elif not night and _clock>=a.stop:
		a.heading_out = true
		if _clock-a.arrived<2.4 and r.company.size()==1 and a.heart.waiting_for>=0 and _clock-a.heart.back_at<5.:
			var expected := people[a.heart.waiting_for]
			if expected.homeward and expected.route==a.home and not expected.indoors:
				a.heading_out = false
				a.stop = _clock+.17
				a.glance = r.root.to_global(Vector3(0,1.31,2.16))
				a.pause = 2.6
		if _clock-a.arrived<1.8 and r.company.size()==1:
			for id in r.family:
				var kin := people[id]
				if kin==a or not kin.homeward or kin.route!=a.home: continue
				if absf(kin.at-_gate(kin))<24. and (kin.tired>.38 or a.lonely>.33 or a.friends.get(id,.0)>.46):
					a.heading_out = false
					a.stop = _clock+.19
					break
	var p := r.root.to_local(a.body.position)
	if a.freight or a.unpacking:
		a.heading_out = false
		a.stop = maxf(a.stop,_clock+.08)
	var sleep := night and not a.freight and not a.unpacking and not guest and (a.bed_step>0 or _clock-a.arrived>.46+.055*a.place)
	if sleep and a.bed_step==0 and r.beds.size()>1:
		for id in r.company:
			var kin := people[id]
			if kin.bed_step in [1,2,3,4] and r.beds[kin.place].height>.0:
				sleep = false
				break
	if sleep or a.bed_step>0 or a.lying>.0:
		_bedroom(a,r,dt,near,sleep)
		return
	var target := Vector3(-r.width*.61,.03,.61)
	if a.place>0:
		target = Vector3((-.79 if a.place%2 else .79),.03,.71-.68*floorf((a.place-1)/2.))
		if a.place==1 and r.seed>=0: target = Vector3(r.width*.61,.03,1.53)
		elif a.place==1 and r.company.size()==1: target = Vector3(-r.width*.61,.03,.51)
	if guest:
		target = Vector3(.19,.03,1.37)
		if (a.seed>=0 and r.seed<0 or a.seed<0 and r.sprout>.67) and a.picked<a.arrived:
			target = Vector3(r.width*.61-.51,.03,1.36)
	if not guest and not sleep and r.fire>.31 and a.place>0 and r.seed<0:
		target = Vector3(r.width-1.02,.03,.16+.41*(a.place-1))
	if a.freight or a.unpacking:
		target = r.stand()
	elif r.supper_guest==a.id and not guest and not a.heading_out:
		target = r.stand()
	elif r.answering==a.id and not guest and not a.heading_out:
		target = Vector3(.0,.03,1.48)
	elif not guest and r.folding>.0 and p.distance_squared_to(r.by_window())<.08:
		target = r.by_window()
	elif not guest and r.linen_ready(_clock) and not r.company.is_empty() and r.company[0]==a.id and a.dish<0 and a.source_bed<0:
		target = r.by_window()
	elif r.cat and not guest and not a.heading_out and r.at_board<0 and a.dish<0 and a.source_bed<0 and a.hunger<.65 and a.tired<.78 and not night and not r.company.is_empty():
		# Leave the landing clear while one person goes over to the yarn.
		if _clock-r.played>=3. and r.company[0]==a.id and r.pounce<=.0 and _clock-a.arrived<.36:
			target = r.yarn_spot()
		elif r.playmate==a.id and _clock-r.played<.052:
			target = r.cushion+Vector3(.37,-.02,-.19)
	elif r.at_board>=0 and target.distance_squared_to(r.stand())<.69:
		target = Vector3(-.78,.03,-.47)
	var landing := Vector3(0,.03,1.54)
	if a.heading_out:
		target = landing if p.z<1.49 else r.root.to_local(_position(a))
	elif p.z>1.61:
		target = landing
	var waypoint := _around_stair(p,target) if r.beds.size()>1 else target
	var step := p.move_toward(waypoint,dt*1.24)
	var settled := step.distance_squared_to(target)<.004 and target!=landing and not a.heading_out
	var focus := r.leaf.global_position if a.place==0 else r.root.to_global(Vector3(-.9,1.21,.62))
	if settled:
		if near and r.cat and r.playmate==a.id and _clock-r.played>=.052 and _clock-r.played<48.:
			r.cushion = (step+Vector3(.0,.02,.37)).clamp(Vector3(-.69,.05,.32),Vector3(r.width-.46,.05,1.32))
		if r.fire>.31 and target.x>.0: focus = r.flame.global_position
		if target.z>1.3: focus = r.plant.global_position
		elif target.x<-.9: focus = r.leaf.global_position
		if _clock>=a.work and not a.freight and not a.unpacking and r.folding<=.0 and r.answering!=a.id and r.supper_guest!=a.id:
			_keep_house(a,r)
			a.work = _clock+.24
		r.drying = maxf(.0,r.drying-dt*.003)
		if guest and target.x<.5:
			var host := people[a.social.visit]
			if host.indoors: focus = host.body.position+Vector3.UP*1.34
		if a.pause>0.: focus = a.glance
	var point := r.root.to_global(step)
	if near:
		if a.freight or a.unpacking or r.supper_guest==a.id: focus = r.board()
		elif r.answering==a.id: focus = r.root.to_global(Vector3(0,1.,2.71))
		elif r.towel and target==r.by_window(): focus = r.towel.global_position
		elif r.cat and r.playmate==a.id and _clock-r.played<.052: focus = r.cat.global_position
		a.body.work(point,focus,_wind.elapsed,dt,false,a.freight!=null,true)
		if a.freight or a.unpacking: return
		if not settled and p.z>1.49 and not a.jar.visible and not a.package:
			var clearance := 1.-smoothstep(.0,.68,absf(p.z-2.14))
			a.body.head.rotation.x -= .17*clearance
			a.body.chest.rotation.x -= .09*clearance
			var side := 0 if p.x<0. else 1
			a.body.arms[side].rotation.x += .48*clearance
			a.body.forearms[side].rotation.x += .62*clearance
		if settled:
			var breath := sin(_wind.elapsed*1.94*a.rhythm.pace+a.id)
			a.body.chest.rotation.x = -.19+.036*breath
			a.body.head.rotation.x = -.26+.07*breath+.22*r.stir
			a.body.arms[0].rotation.x = .69+.24*breath
			if target.x<-.9:
				a.body.arms[1].rotation.x = .82+.19*sin(_wind.elapsed*1.31)
				a.body.forearms[1].rotation.x = .56+.24*sin(r.page)
			elif target.z>1.3:
				a.body.arms[1].rotation.x = 1.22+.12*breath
			if a.dish>=0:
				a.utensil.mesh = tables.hands[a.dish]
				a.utensil.show()
				a.body.forearms[0].rotation.x = 1.39+.47*breath
			elif guest:
				a.body.arms[1].rotation.x = .66+.26*breath
				a.body.forearms[1].rotation.x = 1.28+.28*cos(_wind.elapsed*2.)
				a.body.head.rotation.x = -.09+.12*sin(_wind.elapsed*3.7)
	a.body.position = point
	if a.heading_out and point.distance_squared_to(_position(a))<.01:
		r.company.remove_at(r.company.find(a.id))
		if guest:
			visiting_rooms.erase(r)
			if a.doorstep<=0.: a.social.visit = -1
			a.social.goodbye = _clock+.049
			if a.route!=a.home: a.leave = _clock
		a.indoors = false
		a.homeward = false
		a.heading_out = false
		a.rested = _clock
		a.stop = _clock
		a.dish = -1


func _residence(a: Local) -> Hearths.Room:
	return people[a.social.visit].room if a.social.visit>=0 else a.room


func _call_on(a: Local) -> bool:
	if a.social.visit>=0 or _clock-a.social.last_call<5. or a.social.quiet_until>_clock: return false
	if a.hunger>.88 or a.package or a.hook or a.doorstep>0.: return false
	var best := .26
	var choice := -1
	for id in a.social.warmth:
		var host := people[id]
		if host.home!=a.route or host.room==a.room or host.social.visit>=0: continue
		if visiting_rooms.has(host.room) or host.heading_out or _bedtime(host): continue
		if not host.indoors or host.bed_step>0: continue
		if host.social.quiet_until>_clock: continue
		var distance := absf(a.at-_gate(host))
		var score := a.social.feeling(id,_clock)+a.lonely*.41-distance*.006
		score += a.heart.pull(id)
		if a.host==id: score += .91
		if a.thank==id: score += .56
		if a.rhythm.old_friend==id:
			var gap := _clock-a.rhythm.remembered
			if gap>5. and gap<52.: score += .46*a.rhythm.care
		if a.rhythm.given_by==id and a.rhythm.carried: score += .37
		if flower_affinity.is_valid(): score += float(flower_affinity.call(a,host))
		if host.room.built_with.has(a.id):
			var age := _clock-host.room.built_with[a.id]
			var season := Year.weights(_clock).dot(Year.weights(host.room.built_with[a.id]))
			score += (.09+.24*season)*smoothstep(9.,32.,age)*a.rhythm.care
		if a.seed>=0 and host.room.seed<0: score += .29
		if a.source_bed>=0 and host.room.seed>=0: score += .47
		if host.social.feeling(a.id,_clock)<.06 and a.host!=id: continue
		if score>best:
			choice = id
			best = score
	if choice<0: return false
	var friend := people[choice]
	_begin(a,Hobby.REST)
	a.social.visit = choice
	a.homeward = true
	visiting_rooms[friend.room] = a.id
	var walk := absf(a.at-_gate(friend))/70.
	friend.stop = maxf(friend.stop,_clock+walk+.57)
	return true


func _introduce(listener: Local,speaker: Local) -> int:
	var best := .23
	var choice := -1
	for id in speaker.social.warmth:
		if id==listener.id or listener.social.warmth.has(id): continue
		var other := people[id]
		var score := speaker.social.feeling(id,_clock)
		if other.favourite==listener.favourite: score += .29
		if other.home!=listener.home: score += .12
		if score>best:
			choice = id
			best = score
	return choice


func _walk_together(a: Local,b: Local) -> void:
	if a.route!=b.route or a.crossing or b.crossing: return
	for person: Local in [a,b]:
		if person.action not in [Hobby.WALK,Hobby.GATHER] or person.social.partner>=0: return
		if person.leaving_table or person.doorstep>0. or person.homeward or person.hunger>.87: return
		if _clock-person.social.goodbye<.79: return
	if maxf(a.heart.doubt if a.heart.hurt==b.id else .0,b.heart.doubt if b.heart.hurt==a.id else .0)>.47: return
	if a.favourite!=b.favourite and a.social.feeling(b.id,_clock)+b.social.feeling(a.id,_clock)<.43: return
	var leader := a if a.tired>b.tired else b
	var length := paths.tracks[a.route].get_baked_length()
	var direction := leader.direction
	if minf(a.at,b.at)<7.: direction = 1.
	elif maxf(a.at,b.at)>length-7.: direction = -1.
	var finish := _clock+.23+.36*(1.-leader.tired)+.14*a.social.feeling(b.id,_clock)
	for person: Local in [a,b]:
		var other := b if person==a else a
		person.social.partner = other.id
		person.social.together_until = finish
		person.social.remember(other.id,Moment.WALK,a.route,_clock,.14)
		person.returning = false
		person.direction = direction
		person.stop = maxf(person.stop,finish)
		person.companion = other.id
	if a.body.visible: _say(a,"TAKE_TIME","SAME_ROAD")


func _part(a: Local,farewell := true) -> void:
	var b := people[a.social.partner]
	for person: Local in [a,b]:
		var other := b if person==a else a
		person.social.partner = -1
		person.thread.hide()
		person.thread.rotation.x = PI*.5
		if not farewell: continue
		person.social.goodbye = _clock+.052
		person.social.remember(other.id,Moment.PARTING,a.route,_clock,.03)
		person.glance = other.body.position+Vector3.UP
		person.pause = 1.17
	if farewell and a.body.visible and a.body.position.distance_squared_to(b.body.position)<16.: _say(a,"SEE_YOU")


func _pigment(point: Vector3) -> Color:
	var tint := _shared_colour(point)
	return tint if tint.a>.0 else hearths.pigment(point)


func _above_road(point: Vector3) -> bool:
	if villages.near_work(point) or hearths.near_window(point) or _shared_colour(point).a>.0: return true
	# A stroke at face height should keep its vertical curve beside a lone walker.
	for a in people:
		if not a.body.visible or a.crossing: continue
		if point.y-a.body.position.y<.53: continue
		if point.distance_squared_to(a.body.position+Vector3.UP*1.33)<1.64: return true
	return false


func _shared_colour(point: Vector3) -> Color:
	if cloth_dye.is_valid():
		var thread: Color = cloth_dye.call(point)
		if thread.a>.0: return thread
	if print_dye.is_valid():
		var dyed: Color = print_dye.call(point)
		if dyed.a>.0: return dyed
	var tint := gardens.pigment(point)
	if tint.a>.0: return tint
	tint = mobiles.pigment(point)
	if tint.a>.0: return tint
	for a in people:
		if a.social.partner<0 or a.id>a.social.partner: continue
		var b := people[a.social.partner]
		var left := a.body.position+Vector3.UP
		var right := b.body.position+Vector3.UP
		var gap := Geometry3D.get_closest_point_to_segment(point,left,right)
		if gap.distance_squared_to(point)<1.44:
			return a.colour.lerp(b.colour,left.distance_to(gap)/maxf(.01,left.distance_to(right)))
	return Color.TRANSPARENT


func _share_drawing(a: Local,line: Looms.Stitches.Stroke) -> bool:
	if a.social.partner<0: return false
	var b := people[a.social.partner]
	if b.learned>=line.born or stitches.nearest(b.body.position+Vector3.UP,3.8)!=line: return false
	var print_data := Pairs.border(line.print_data,a.colour,b.colour)
	for person: Local in [a,b]:
		var other := b if person==a else a
		_learn(person,print_data,line.born)
		person.social.shared_line = line.born
		person.social.remember(other.id,Moment.DRAWING,a.route,_clock,.25)
		person.glance = line.points[0]
		person.pause = 2.16
		person.thread.show()
		person.news = Hobby.SEW
		person.heard = _clock
		person.heard_from = other.id
	_say(a,"BOTH_ENDS","SHARED_LINE")
	return true


# A reply stays on this particular piece of cloth, even when the writer goes out.
func _reply(r: Hearths.Room,item: Trade.Belonging,hour: float) -> void:
	var room_id := hearths.rooms.find(r)
	if item.replied.has(room_id) or item.replied.size()>=8: return
	var writer := -1
	for id in r.company:
		if not r.family.has(id) or item.signatures.has(id): continue
		var resident := people[id]
		if resident.heading_out or _bedtime(resident) or resident.social.quiet_until>hour: continue
		if resident.body.position.distance_squared_to(r.root.to_global(r.desk))>6.25: continue
		writer = id
		break
	if writer<0: return
	var a := people[writer]
	var from := item.signatures[-1]
	a.social.remember(from,Moment.GIFT,r.route,hour,.29)
	a.pen_pal = from
	a.glance = item.piece.pose.origin
	a.pause = 2.8
	var cloth := Image.create_from_data(160,96,false,Image.FORMAT_RGB8,item.design)
	var center := Vector2i(19+17*item.replied.size(),76)
	for j in 5:
		var p := center+Vector2i((Vector2.from_angle(j*TAU/5.)*4.).round())
		cloth.fill_rect(Rect2i(p-Vector2i(2,2),Vector2i(5,5)),a.colour)
	cloth.fill_rect(Rect2i(center-Vector2i.ONE,Vector2i(3,3)),Art.LINEN)
	item.signatures.append(writer)
	item.replied.append(room_id)
	item.design = cloth.get_data()
	item.since = hour
	item.piece.matter.add(&"REPLY",item.piece.pose.origin,hour)
	_homes._trade._porch._story._home._show(item.inset,item.design)
	hearths.hang(r,item.design,hour)
	_learn(a,item.design,hour)
	_say(a,"ONE_FLOWER","STITCH_REPLY")


func _tend_garden(a: Local,near: bool) -> void:
	for h in gardens.sites:
		if h.route!=a.route or absf(h.at-a.at)>1.22 or h.frost>.56: continue
		if _clock-h.attended<.62 or (h.helper==a.id and _clock-h.attended<3.): continue
		var t := tables.places[h.route]
		var bed := grove.plots[h.bed]
		if a.source_bed>=0 and a.source_bed!=h.bed and h.water<.52:
			h.water = minf(1.,h.water+a.rain_jar.x)
			h.silt = minf(1.,h.silt+a.rain_jar.y)
			h.spores = minf(1.,h.spores+a.rain_jar.z)
			a.source_bed = -1
			a.rain_jar = Vector3.ZERO
			if near: _say(a,"WINDOW_JAR","CARRIED_RAIN")
		elif a.source_bed<0 and h.water>.64:
			a.rain_jar = Vector3(.16,minf(.057,h.silt),minf(.046,h.spores))
			a.source_bed = h.bed
			h.water -= a.rain_jar.x
			h.silt -= a.rain_jar.y
			h.spores -= a.rain_jar.z
		var scoop := minf(t.soil,minf(.18,1.-h.debris))
		var water := minf(.18,maxf(.0,h.water-.41))
		if scoop<.02 and water<.03 and h.fungus<.45: continue
		t.soil -= scoop
		h.debris += scoop
		h.water -= water
		bed.damp = minf(1.,bed.damp+water)
		var cell := _wind.climate.slot(bed.position)
		_wind.climate.state[cell].w = minf(1.,_wind.climate.state[cell].w+water*.15)
		if h.fungus>.45:
			h.fungus -= .12
			bed.loam = minf(1.,bed.loam+.08)
		if h.helper>=0 and h.helper!=a.id and _clock-h.attended<24.:
			var other := people[h.helper]
			h.partner = h.helper
			a.social.remember(other.id,Moment.CARE,h.route,_clock,.11)
			a.thank = other.id
			if near: _say(a,"AFTER_YOU","TENDED_TWICE")
		elif near: _say(a,"MULCH","GARDEN_HAND")
		h.helper = a.id
		h.attended = _clock
		h.turns += 1
		h.splash = .73
		a.glance = h.root.position+Vector3.UP*.38
		a.pause = 2.47
		a.tending_until = _clock+.044
		a.work = _clock+.24
		a.tired = minf(1.,a.tired+.036)
		return
