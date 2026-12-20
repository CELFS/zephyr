extends Node3D

const Sound := preload("soundscape.gd")
const Art := preload("seed_islands.gd")
const BeeHouse := preload("apiary.gd")
const Valley := preload("../flight/valley.gd")
const Birds := preload("river_birds.gd")
const Pools := preload("shallows.gd")
const Garden := preload("ferry_garden.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Flow := preload("res://systems/wind/holding_current.gd")
const Interaction := preload("res://systems/interaction/interaction_system.gd")
const Plants := preload("../lightweight_objects/riverbank_plants.gd")
const Life := preload("household.gd")
const TREES := 28
const FRUITS := 5
const STEP := 3.
const MAX_AWAY := 7*24.
enum Habit { FLOWER, MUSHROOM, REED, TREE }
enum Family { MEADOW, LITTER, WATER, LIGHT }

class Colony:
	var root: Vector3
	var habit: Habit
	var age := 0
	var kind := 0
	var node: MeshInstance3D
	var perch: Marker3D
	var fruit := -1
	var spores := .0

@onready var system: Interaction = $"../InteractionSystem"
@onready var land: Valley = $"../Riverbank"
@onready var plants: Plants = $"../Plants"
@onready var wings: Parts = $"../Plants/Samaras"
@onready var birds: Birds = $"../Birds"
@onready var pools: Pools = $"../Shallows"
@onready var ferry: Garden = $"../FerryGarden"
var self_wind := preload("res://systems/interaction/wind_self.gd").new()
var contacts := preload("fabric_exchange.gd").new()
var rain_threads := preload("rain_threads.gd").new()
var company := preload("quiet_company.gd").new()
var moves := preload("shape_moves.gd").new()
var years := preload("home_years.gd").new()
var trails := preload("lived_paths.gd").new()
var papers := preload("window_papers.gd").new()
var play := preload("play_yards.gd").new()
var errands := preload("seasonal_errands.gd").new()
var habits := preload("household_habits.gd").new()
var petals := preload("river_petals.gd").new()
var spring := preload("flying_garden.gd").new()
var perfume := preload("flower_air.gd").new()
var verge := preload("living_verge.gd").new()
var highlands := preload("highland_post.gd").new()
var senses := preload("borrowed_senses.gd").new()
var stitches := preload("wind_stitches.gd").new()
var outings := preload("days_out.gd").new()
var fronts := preload("valley_weather.gd").new()
var weather := preload("travelling_air.gd").new()
var relay := preload("relay.gd").new()
var neighbours := preload("neighbours.gd").new()
var traffic := preload("river_trade.gd").new()
var porch := preload("porch_life.gd").new()
var home := Life.new()
var passage := preload("passage.gd").new()
var clock: float = 0.
var _turn := 0
var _evolving := false
var _trees := 0
var _scan := 0.
var _spots: Array[Colony] = []
var _patches: Array[Mesh] = []
var _copse: Array[Mesh] = []
var _reeds: Mesh
var _caps: Mesh
var _batches: Dictionary[Parts.Part,int] = {}
var _roots: Array[Node3D] = []
var _old_flowers := 0
var _journal: Callable
var _seen: Dictionary[String,bool] = {}
var _crossings := PackedVector3Array()
var _banks := PackedVector3Array()
var _nectar := PackedVector3Array()
var _next_dawn := 1
var _cuttings := PackedVector3Array()
var _pending := false


func setup(journal: Callable) -> void:
	_journal = journal
	relay.setup(self,system,_note)
	home.setup(ferry.village,system)
	add_child(passage)
	passage.setup(home,_note)
	add_child(porch)
	porch.setup(passage,_soil)
	add_child(traffic)
	traffic.setup(porch,_colonise)
	add_child(neighbours)
	neighbours.setup(traffic,_soil,_colonise)
	traffic.sheltered = _covered
	add_child(self_wind)
	self_wind.setup(system)
	self_wind.slipstream = _slipstream
	self_wind.pattern = stitches.wings
	self_wind.observed.connect(_note)
	add_child(weather)
	weather.setup(neighbours,_soil,_note)
	fronts.setup(system.field,land,neighbours,_note,_now())
	add_child(outings)
	add_child(stitches)
	outings.setup(neighbours,land,_note,stitches,_colonise)
	stitches.setup(system,outings.paths,traffic,_note,_colonise)
	add_child(verge)
	verge.setup(outings.paths,plants,pools,stitches,_note,_colonise)
	senses.verge = verge
	var sound := get_node("../Soundscape") as Sound
	sound.days = outings
	habits.setup(outings,sound.close)
	errands.setup(outings,system,traffic)
	add_child(play)
	play.setup(outings,habits)
	add_child(company)
	company.setup(outings,habits)
	company.birds = birds
	company.land = land
	self_wind.released.connect(company.released)
	self_wind.companion = company.visit
	moves.setup(system,plants,weather,company,sound.close,_note)
	add_child(papers)
	papers.setup(outings,habits)
	add_child(trails)
	trails.setup(outings,habits,_colonise)
	add_child(years)
	years.setup(outings,habits)
	verge.impact.connect(sound.close.bead)
	outings.hearths.leaf_fell.connect(sound.close.page)
	add_child(highlands)
	highlands._seconds = ferry.village.sky.day_seconds/24.
	highlands.setup(outings,_note,_colonise)
	add_child(perfume)
	perfume.setup(outings,verge,highlands,stitches,system)
	add_child(spring)
	spring.setup(perfume,_colonise)
	senses.spring = spring
	spring.birds = birds
	add_child(petals)
	petals.setup(spring,pools,sound.close)
	errands.rustled.connect(petals.shelter_petals)
	birds.forage = spring.forage
	birds.landed.connect(spring.perch)
	weather._silk.road = highlands.paint
	add_child(senses)
	senses.post = highlands
	senses.setup(system,birds,outings,self_wind.message.emit)
	weather.hearth = outings.hearths.warm
	weather.deposition = outings.gardens.shower
	add_child(rain_threads)
	rain_threads.setup(system.field)
	plants.planted.connect(_new_seed)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4171
	for j in TREES:
		var crown := Node3D.new()
		crown.position = Vector3.DOWN*16.
		add_child(crown)
		_roots.append(crown)
		for k in FRUITS:
			var p := Vector3(.57,1.55+.14*cos(k*2.4),0).rotated(Vector3.UP,k*2.398)
			wings.attach(crown,Transform3D(Basis(Vector3.UP,k*2.398),p),Color.WHITE,rng)
	wings.prepare(Art.samara(),system.field.player)
	for batch in plants.get_children():
		if batch is Parts and batch.name in [&"Litter",&"Leaves",&"Samaras",&"PearPetals",&"Seeds"]:
			batch.settled.connect(outings.grove.fallen)
			batch.settled.connect(outings.gardens.fallen)
	wings.settled.connect(_landed)
	for i in 3:
		_patches.append(Art.patch(false,i))
		_copse.append(Art.tree(i))
	_reeds = Art.patch(true,0)
	_caps = Art.mushrooms()
	reset_simulation()


func reset_simulation() -> void:
	birds.saplings.clear()
	birds.feeding.clear()
	var bees := get_node("../Apiary") as BeeHouse
	bees.visit.clear()
	for spot in _spots:
		spot.node.queue_free()
	_spots.clear()
	_seen.clear()
	_crossings.clear()
	_banks.clear()
	_nectar.clear()
	_old_flowers = 0
	_trees = 0
	_turn = 0
	_next_dawn = 1
	_cuttings.clear()
	_pending = false
	_scan = 0.
	for crown in _roots:
		crown.position = Vector3.DOWN*16.
	wings.reset_simulation()
	for part in wings.parts:
		part.dormant = true
	relay.reset()
	home.reset()
	passage.reset_simulation()
	porch.reset_simulation()
	traffic.reset()
	neighbours.reset()
	senses.release_view(false)
	self_wind.reset()
	weather.reset()
	contacts._until = 0.
	contacts._step = 0
	fronts.reset(_now())
	stitches.reset()
	habits.reset()
	play.reset()
	outings.reset(_now())
	errands.reset()
	papers.reset(_now())
	trails.reset(_now())
	years.reset()
	company.reset()
	highlands.reset(_now())
	verge.reset()
	perfume.reset(_now())
	spring.reset()
	petals.reset()
	clock = _now()


func _now() -> float:
	var sky := ferry.village.sky
	return (sky.day-1)*24.+sky.hour


func snapshot() -> Dictionary:
	var sites: Array = []
	for spot in _spots:
		sites.append([spot.root,spot.habit,spot.age,spot.kind,spot.spores])
	var pads: Array = []
	for pad in pools._garden:
		pads.append([pad.position,pad.mesh==pools._flowers,pad.rotation.y])
	return {"stamp":Time.get_unix_time_from_system(),"clock":clock,"turn":_turn,"sites":sites,
		"stitches":stitches.snapshot(),"stocks":pools.stocks(),"pads":pads,"cursor":pools._next,"blooms":_old_flowers,"banks":_banks,
		"dawn":_next_dawn,"cuttings":_cuttings,"crossings":_crossings,"home":home.snapshot(),"passage":passage.snapshot(),
		"errands":errands.snapshot(),"signs":habits.signs.snapshot(),"play":play.snapshot(),"porch":porch.snapshot(),"traffic":traffic.snapshot(),"neighbours":neighbours.snapshot(),"outings":outings.snapshot(),"highlands":highlands.snapshot(),"verge":verge.snapshot(),"perfume":perfume.snapshot(),"spring":spring.snapshot(),"petals":petals.snapshot(),"papers":papers.snapshot(),"trails":trails.snapshot(),"years":years.snapshot(),"company":company.snapshot(),"air_serial":self_wind.serial,"climate":system.field.climate.snapshot()}


func restore(data: Dictionary) -> void:
	clock = float(data.get("clock",_now()))
	if data.is_empty():
		_cuttings.clear()
		_next_dawn = floori(clock/24.)+1
		return
	_turn = data.turn
	_old_flowers = data.blooms
	_banks = data.banks
	_cuttings.clear()
	_next_dawn = data.dawn
	_cuttings = data.cuttings
	_crossings = data.crossings
	for item: Array in data.sites:
		if _grow(item[0],item[1],item[2],item[3]) and item.size()>4:
			_spots[-1].spores = item[4]
	for item: Array in data.pads:
		pools.root_pad(item[0],item[1],item[2])
	pools.restore_stocks(data.get("stocks",[]))
	pools._next = int(data.cursor)%pools.GARDEN
	for point in _banks:
		var lane := pools.river.nearest_channel(point)
		birds.feeding.append(Vector3(lerpf(point.x,lane.x,.48),land.waterline(point.z),point.z))
	home.restore(data.home)
	var hours := clampf((Time.get_unix_time_from_system()-float(data.stamp))/3600.,0.,MAX_AWAY)
	var sky := ferry.village.sky
	sky._skipped += hours
	sky._update_time()
	passage.restore(data.get("passage",{}))
	porch.restore(data.get("porch",{}))
	traffic.restore(data.get("traffic",{}))
	neighbours.restore(data.get("neighbours",{}))
	system.field.climate.restore(data.get("climate",{}))
	stitches.restore(data.get("stitches",[]))
	outings.restore(data.get("outings",{}))
	errands.restore(data.get("errands",{}))
	play.restore(data.get("play",{}))
	habits.signs.restore(data.get("signs",{}))
	verge.restore(data.get("verge",[]))
	highlands.restore(data.get("highlands",{}),_now()-hours)
	perfume.restore(data.get("perfume",{}),_now()-hours)
	spring.restore(data.get("spring",{}))
	petals.restore(data.get("petals",{}))
	papers.restore(data.get("papers",{}))
	trails.restore(data.get("trails",{}),clock)
	years.restore(data.get("years",{}))
	company.restore(data.get("company",{}))
	self_wind.serial = data.get("air_serial",0)
	_pending = true


func _physics_process(delta: float) -> void:
	if not plants._planted:
		return
	if _batches.is_empty():
		outings.grove.leaf_out(plants.leaves)
		for batch: Parts in [plants.leaves,plants.get_node("Litter"),plants.get_node("Spray"),plants.get_node("Starlight")]:
			var family := Family.LITTER
			if batch.name=="Spray":
				family = Family.WATER
			elif batch.name=="Starlight":
				family = Family.LIGHT
			for piece in batch.parts:
				_batches[piece] = family
	var now := _now()
	if now<clock:
		clock = now
	var before := _turn
	while now-clock>=STEP:
		clock += STEP
		_turn += 1
		_evolving = true
		_change()
		_evolving = false
	if before!=_turn or _pending:
		_pending = false
		home.catch_up(now)
	fronts.advance(delta,now)
	rain_threads.advance(delta,ferry.village.sky.night,ferry.village.sky.solar_axis)
	traffic.advance(delta,now)
	neighbours.advance(delta,now)
	stitches.advance(delta)
	outings.advance(delta,now)
	errands.advance(delta,now)
	habits.advance(delta,now)
	play.advance(delta,now)
	papers.advance(delta,now)
	trails.advance(delta,now)
	years.advance(delta,now)
	highlands.advance(delta,now)
	verge.advance(delta)
	perfume.advance(delta,now)
	weather.advance(delta,now)
	spring.advance(delta,now)
	petals.advance(delta,now)
	company.advance(delta,now)
	moves.advance(delta)
	habits.Shift.present(outings)
	contacts.advance(delta,now,system,traffic,_note)
	relay.advance(delta)
	wings.advance(system.field,delta)
	home.advance(delta)
	_scan -= delta
	if _scan<=0.:
		_scan = .74
		_observe()


func _new_seed(point: Vector3,lit: bool) -> void:
	if not _evolving and not lit and _cuttings.size()<12:
		_cuttings.append(point)


func _family(flow: Flow) -> int:
	var counts := [0,0,0,0]
	var best := 0
	for part: Parts.Part in system._groups.get(flow,[]):
		var kind: int = _batches.get(part,Family.MEADOW)
		counts[kind] += 1
		if counts[kind]>counts[best]:
			best = kind
	return best


func _change() -> void:
	if clock-fronts.air.clock>.1 and _now()-clock>2.:
		fronts.air.evolve(clock,6.)
	if _now()-clock<48.: outings.catch_up(clock)
	outings.grove.pass_time(clock)
	outings.gardens.pass_time(clock)
	outings.looms.pass_time(clock)
	outings.villages.pass_time(clock)
	outings.hearths.pass_time(clock)
	outings.tables.pass_time(clock)
	years.pass_time(clock)
	highlands.pass_time(clock)
	verge.season(clock)
	perfume.pass_time(clock)
	spring.pass_time(clock)
	pools.season_turn(clock)
	stitches.pass_time(clock)
	for i in range(_spots.size()-1,-1,-1):
		var spot := _spots[i]
		spot.age += 1
		if spot.habit==Habit.MUSHROOM:
			var soil := system.field.climate.sample(spot.root)
			spot.spores = minf(.36,spot.spores+.068*soil.w)
			if spot.age>=14+roundi(12.*soil.w):
				outings.gardens.decay(spot.root,spot.spores)
				spot.node.queue_free()
				_spots.remove_at(i)
				continue
		_mature(spot)
	# The first warm hours open the backwaters even if no wind has been left.
	var day := floori(clock/24.)
	if day>=_next_dawn and fposmod(clock,24.)>=6.:
		_next_dawn = day+1
		var z := 43.+fmod(day*7.31,31.)
		var fork := land.channel(z,Valley.FORKS[1])
		if pools._garden.size()<16:
			pools.root_pad(Vector3(fork.x+fork.y*.59,land.waterline(z),z),day%2==1,day*2.4)
		if day<=5:
			var wood := Valley.WOODLAND+Vector2.from_angle(day*2.4)*2.86
			_colonise(Vector3(wood.x,6.,wood.y),Family.LITTER,1)
	# Only player-sown roots can start a second patch. Keep later generations bounded.
	for j in range(_cuttings.size()-1,-1,-1):
		var point := _cuttings[j]
		_colonise(point+Vector3(.37,.24,.42),Family.MEADOW,1)
		_cuttings.remove_at(j)
	var anchors: Array[Flow] = []
	for flow in system.field.currents:
		if flow.anchored and not flow.releasing and system._groups.has(flow):
			anchors.append(flow)
	relay.find_links()
	for flow in anchors:
		flow.seasons += 1
		flow.family = _family(flow)
	for flow in anchors:
		if flow.breath.alive and system._groups.get(flow,[]).is_empty():
			weather.grow(flow,clock)
			continue
		var age := flow.seasons
		var p := flow.center
		var water := land.water_distance(p)<-.14 and p.y-land.waterline(p.z)<7.
		if water:
			if age<=9 or age%8==0:
				_downstream(p,age,flow.family)
		elif age<=10 or age%8==0:
			var axis := Vector3.RIGHT.rotated(Vector3.UP,age*2.399+p.z*.53)
			var root := flow.spine(TAU*fposmod(.618*age,1.))+axis*(.41+.15*mini(age,11))
			_colonise(root,flow.family,age)
		var other := relay.next_wind(flow)
		if other:
			var step := mini(age,other.seasons)
			if step>=1 and step<=8:
				var middle := p.lerp(other.center,step/9.)
				if _colonise(middle,Family.MEADOW,step) and step==4:
					_crossings.append(middle)
	# Watered gardens also spread without a parked current.
	if _turn%2==0 and _old_flowers<plants.sprouts.size():
		var bud := plants.sprouts[_old_flowers]
		_old_flowers += 1
		if bud.watered or bud.luminous:
			_colonise(bud.stem.pivot.position+Vector3(.62,.3,.39),Family.LIGHT if bud.luminous else Family.MEADOW,2)
	home.pass_time(clock,anchors,_nectar,_banks)


func _soil(point: Vector3) -> Vector3:
	if Valley.outside(point) or land.cultivated(point,.48) or land.water_distance(point)<.13:
		return Vector3.INF
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*3.,point-Vector3.UP*13.,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.collider!=land.get_node("Terrain") or hit.normal.y<.81 or not land.plantable(hit.position):
		return Vector3.INF
	return hit.position


func _colonise(p: Vector3,family: int,age: int) -> bool:
	var point := _soil(p)
	if not point.is_finite():
		return false
	var habit := Habit.FLOWER
	if family==Family.LITTER and age%3!=0:
		habit = Habit.MUSHROOM
	elif age==3 or age==8:
		habit = Habit.TREE
	elif family==Family.WATER:
		plants.water_soil(point)
	if not _grow(point,habit,0,int(absf(point.z*5.))%3):
		return false
	if habit==Habit.FLOWER and (age%2==1 or family==Family.LIGHT):
		_seed(point,family==Family.LIGHT)
	return true


func _seed(point: Vector3,lit: bool) -> void:
	if plants.sprouts.size()>=plants.GARDEN_SIZE-12:
		return
	for bloom in plants.sprouts:
		if bloom.stem.pivot.position.distance_squared_to(point)<.1:
			return
	plants._germinate(point,false,lit)


func _downstream(p: Vector3,age: int,family: int) -> void:
	var channel := pools.river.nearest_channel(p)
	var z := p.z+minf(age*2.7,31.)
	if absf(z)>Valley.HALF_LENGTH-2.:
		return
	var lane := pools.river.nearest_channel(Vector3(channel.x,0,z))
	var side := -1. if p.x<channel.x else 1.
	var pad := Vector3(lane.x+side*lane.y*(.55+.19*cos(age)),land.waterline(z)+.034,z)
	if absf(z-Valley.BRIDGE_Z)>1.4:
		pools.root_pad(pad,age%2==1 or family==Family.LIGHT,age*2.4)
	var shore := Vector3(lane.x+side*(lane.y+.46),pad.y,z)
	var soil := _soil(shore)
	if soil.is_finite() and _grow(soil,Habit.REED,1,0):
		_banks.append(soil)
		birds.feeding.append(pad)
	if p.z<Valley.Country.QUAY_Z and z>=Valley.Country.QUAY_Z and z-2.7<Valley.Country.QUAY_Z and age<=9:
		ferry.root_drift()


func _landed(part: Parts.Part,support: CollisionObject3D) -> void:
	var p := part.pose.origin
	if support==land.get_node("Water"):
		_downstream(p,1,Family.MEADOW)
		part.regrow()
	elif support==land.get_node("Terrain"):
		var root := _soil(p)
		if root.is_finite() and _grow(root,Habit.TREE,0,_turn%3):
			part.regrow()


func _grow(point: Vector3,habit: Habit,age: int,kind: int) -> bool:
	if _spots.size()>=112 or (habit==Habit.TREE and _trees>=TREES):
		return false
	for other in _spots:
		var radius := 1.85 if habit==Habit.TREE and other.habit==Habit.TREE else .48
		if other.root.distance_squared_to(point)<radius*radius:
			return false
	var spot := Colony.new()
	spot.root = point
	spot.habit = habit
	spot.kind = kind
	spot.age = age
	spot.node = MeshInstance3D.new()
	spot.node.position = point
	spot.node.rotation.y = point.z*2.7
	spot.node.visibility_range_end = 96.
	spot.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match habit:
		Habit.TREE:
			spot.node.mesh = _copse[kind]
			spot.fruit = _trees
			_trees += 1
		Habit.FLOWER:
			spot.node.mesh = _patches[kind]
			_nectar.append(point)
			if point.distance_to(BeeHouse.HIVE)<23.:
				var blossom := Marker3D.new()
				spot.node.add_child(blossom)
				blossom.position = Vector3.UP*.56
				var bees := get_node("../Apiary") as BeeHouse
				bees.visit.push_back(blossom)
		Habit.REED: spot.node.mesh = _reeds
		Habit.MUSHROOM: spot.node.mesh = _caps
	add_child(spot.node)
	_spots.append(spot)
	_mature(spot)
	return true


func _mature(spot: Colony) -> void:
	var tree := spot.habit==Habit.TREE
	var size := .27+.73*smoothstep(0.,8. if tree else 2.,spot.age)
	if spot.habit==Habit.MUSHROOM:
		size *= 1.-.76*smoothstep(11.,26.,spot.age)
	spot.node.scale = Vector3.ONE*size
	if not tree:
		return
	var crown := _roots[spot.fruit]
	crown.position = spot.root
	if spot.age>=4 and not spot.perch:
		spot.perch = Marker3D.new()
		spot.node.add_child(spot.perch)
		spot.perch.position = Vector3(-.12,1.85,.019)
		birds.saplings.append(spot.perch)
	if spot.age>=7:
		for j in FRUITS:
			var part := wings.parts[spot.fruit*FRUITS+j]
			if part.dormant:
				part.dormant = false
				part.regrow()


func _observe() -> void:
	for spot in _spots:
		if spot.habit!=Habit.MUSHROOM or spot.age<2 or spot.spores<=.0: continue
		for flow in system.field.currents:
			if flow.releasing or not flow.breath.alive or flow.center.distance_squared_to(spot.root)>2.56: continue
			var dust := minf(spot.spores,minf(.064,1.-flow.breath.spores))
			spot.spores -= dust
			flow.breath.spores += dust
	var eye := system.field.player.global_position
	for spot in _spots:
		if spot.root.distance_squared_to(eye)>17.:
			continue
		if spot.habit==Habit.TREE and spot.age>=7:
			_note("SAMARA")
		elif spot.habit==Habit.MUSHROOM:
			_note("FUNGI")
		elif spot.habit==Habit.REED:
			_note("DRIFT_BANK")
	for root in _crossings:
		if eye.distance_to(root)<5.:
			_note("SEAM")
	home.observe(eye,_note)


func _note(key: String,nearby := false) -> void:
	if not _seen.has(key):
		_seen[key] = true
		_journal.call(key,nearby)


func _slipstream(point: Vector3,wind: Vector3,passenger: bool) -> Vector3:
	# Moving bodies lend momentum only while the traveller stays in their wake.
	var lift := highlands.drift(point,wind,passenger)
	if not lift.is_equal_approx(wind): return lift
	var flock := outings.grove.flock
	if flock.wake.length_squared()>.04:
		var trail := flock.lead-flock.wake.normalized()*1.54
		var distance := point.distance_squared_to(trail)
		if distance<19.:
			if passenger: _note("SKY_LETTER")
			return wind.lerp(flock.wake+(trail-point)*1.12,1.-smoothstep(3.,19.,distance))
	var flight := birds.wing_wake
	if flight.length_squared()>.09:
		var tail := birds.heron.global_position+Vector3.UP*.7-flight.normalized()*1.62
		var gap := tail.distance_squared_to(point)
		if gap<13.:
			if passenger and gap<5.:
				_note("BEHIND_WINGS")
			return wind.lerp(flight+(tail-point)*.94,1.-smoothstep(2.,13.,gap))
	for rider in outings.people:
		if rider.pace<1.6 or rider.indoors or not rider.gear.bicycle.visible: continue
		var behind := rider.body.to_global(Vector3(0,1.07,1.51))
		var gap := point.distance_squared_to(behind)
		if gap<6.25:
			if passenger and gap<2.25:
				_note("SPOKE_WIND")
			var motion := -rider.body.global_basis.z*rider.pace
			return wind.lerp(motion+(behind-point)*1.22,1.-smoothstep(.64,6.25,gap))
	for skipper in traffic.crew:
		if skipper.speed<.28 or not skipper.hull.visible:
			continue
		var stern := skipper.hull.to_global(Vector3(.0,1.38,1.77))
		var gap := point.distance_squared_to(stern)
		if gap<10.:
			if passenger and gap<4.:
				_note("BORROWED_BOAT")
			var motion := -skipper.hull.global_basis.z*skipper.speed
			return wind.lerp(motion+(stern-point)*.79,1.-smoothstep(1.,10.,gap))
	var local := outings.tables.currents.drift(point,wind,passenger)
	return stitches.drift(point,outings.hearths.drift(point,local),passenger)


func _covered(point: Vector3) -> bool:
	return neighbours.covered(point) or outings.hearths.inside(point)
