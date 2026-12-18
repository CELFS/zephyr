extends Node3D

const Year := preload("res://systems/wind/almanac.gd")
const Trade := preload("river_trade.gd")
const Art := preload("garden_craft.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Spray := preload("../water/spray.gd")
const PACKET := "SeedLetters"
const WHEEL := "Pinwheels"
const SOIL := Vector3(-.687,1.028,0)
const RAIL := Vector3(.286,.819,-.174)
const POCKETS := [0,1,1,2,4,4]
const TRAIL_LIMIT := 42

class Bed:
	var stand := Node3D.new()
	var crown := MeshInstance3D.new()
	var variety := 0
	var mother := -1
	var water := .3
	var age := 0.
	var harvest := 0
	var bloom := false
	var breeze := 0.
	var marker := Marker3D.new()
	var lamp: MeshInstance3D
	var shade: StandardMaterial3D

class Spinner:
	var item: Trade.Belonging
	var rotor := MeshInstance3D.new()
	var speed := 0.
	var angle := 0.
	var turns := 0.
	var next := 0.
	var last := Vector3.INF
	var gust := Vector3.ZERO
	var delay := 0.
	var rest := 0.
	var echo := 0.
	var gleam: MeshInstance3D

var beds: Array[Bed] = []
var wheels: Array[Spinner] = []
var kinds := PackedInt32Array()
var _initial := PackedInt32Array()
var _flowers: Array[Mesh] = []
var _trade: Trade
var _soil: Callable
var _colonise: Callable
var _patches: Array[MeshInstance3D] = []
var _planted := PackedFloat64Array()
var _colors := PackedInt32Array()
var _now := 0.
var _check := 0.


func setup(trade: Trade,soil: Callable,colonise: Callable) -> void:
	_trade = trade
	_soil = soil
	_colonise = colonise
	for tone: Color in Art.TONES:
		_flowers.append(Art.flowers(tone))
	var plants := trade._river.plants
	var spray := plants.get_node("Spray") as Spray
	spray.landed.connect(water)
	for key: String in ["Petals","PearPetals","Seeds","Samaras"]:
		var batch := plants.get_node(key) as Parts
		batch.settled.connect(_scatter.bind(key))


func build(at: Transform3D) -> Bed:
	var bed := Bed.new()
	var i := beds.size()
	beds.append(bed)
	add_child(bed.stand)
	bed.stand.transform = at
	Art.shelf(bed.stand,Art.TONES[i])
	bed.stand.add_child(bed.crown)
	bed.crown.position = SOIL
	bed.crown.visibility_range_end = 63.
	bed.crown.add_child(bed.marker)
	bed.marker.position = Vector3.UP*.39
	var lights := Art.Shapes.new()
	for j in 9:
		var d := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		lights.oval(d*.21+Vector3.UP*(.32+.12*sin(j*1.97)),Vector3.ONE*.021,Color.WHITE,0,5)
	bed.shade = StandardMaterial3D.new()
	bed.shade.emission_enabled = true
	bed.lamp = lights.place(bed.crown,Vector3.ZERO,bed.shade)
	bed.lamp.visibility_range_end = 42.
	return bed


func stock() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1625
	for key: String in [PACKET,WHEEL]:
		var batch := _trade._river.plants.get_node(key) as Parts
		var paper := key==PACKET
		batch.response = batch.response.duplicate()
		batch.response.release_speed = 2.35 if paper else 3.68
		batch.response.fall_speed = 1.27 if paper else 2.31
		batch.response.tumble = 1.4 if paper else .49
		batch.response.flutter = .39 if paper else .16
		batch.response.clearance = .023
		var owners := PackedInt32Array()
		var sites := PackedInt32Array()
		for i in beds.size()+_trade.crew.size():
			var bank := i<beds.size()
			var site: int = POCKETS[i] if bank else i-beds.size()
			var parent := beds[i].stand if bank else _trade._stalls[site]
			var offset := RAIL if paper else Vector3(-.176,.818,-.174)
			if not bank:
				offset = Vector3(.94,.43,-.29) if paper else Vector3(.99,.418,.23)
			batch.attach(parent,Transform3D(Basis(Vector3.UP,.24*sin(i)),offset),Color.WHITE,rng)
			owners.append(6+i if bank else -1)
			sites.append(site)
			if paper:
				kinds.append(i%Art.TONES.size())
		var deck := _trade._porch._story._home.village.post
		var first := Vector3(1.27,.739,-.41) if paper else Vector3(.56,.739,-.42)
		batch.attach(deck,Transform3D(Basis(Vector3.UP,-1.04),first),Color.WHITE,rng)
		owners.append(-1)
		sites.append(0)
		if paper:
			kinds.append(4)
		batch.prepare(Art.letter() if paper else Art.spindle(),_trade._wind.player)
		var start := _trade.goods.size()
		_trade.add_batch(batch,Trade.Use.SOW if paper else Trade.Use.COOL,owners,sites)
		if not paper:
			for j in batch.parts.size():
				var spin := Spinner.new()
				spin.item = _trade.goods[start+j]
				add_child(spin.rotor)
				spin.rotor.mesh = Art.wheel(Art.TONES[j%Art.TONES.size()])
				spin.rotor.visibility_range_end = 71.
				var marks := Art.Shapes.new()
				for k in 6:
					var tip := Vector3.RIGHT.rotated(Vector3.BACK,k*TAU/6.)*.181
					marks.oval(tip+Vector3.BACK*.022,Vector3.ONE*.018,Art.LINEN,0,5)
				var glow := StandardMaterial3D.new()
				glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				glow.albedo_color = Color("ffdc85")
				spin.gleam = marks.place(spin.rotor,Vector3.ZERO,glow)
				spin.gleam.visibility_range_end = 36.
				wheels.append(spin)
	_initial = kinds.duplicate()


func reset() -> void:
	for patch in _patches:
		patch.queue_free()
	_patches.clear()
	_planted.clear()
	_colors.clear()
	_now = _trade._now
	_check = 0.
	kinds = _initial.duplicate()
	for i in beds.size():
		var bed := beds[i]
		bed.age = [12.,2.,7.,16.,4.,.5][i]
		bed.water = .31
		bed.mother = -1
		bed.harvest = 0
		bed.variety = i
		bed.breeze = 0.
		_refresh(bed)
	for spin in wheels:
		spin.angle = .0
		spin.speed = 0.
		spin.turns = .0
		spin.next = 0.
		spin.last = Vector3.INF
		spin.gust = Vector3.ZERO
		spin.rest = 0.
		spin.delay = 0.
		spin.echo = 0.
		spin.gleam.hide()


func _refresh(bed: Bed) -> void:
	bed.crown.mesh = _flowers[bed.variety]
	bed.bloom = bed.age>=7.
	bed.crown.scale = Vector3.ONE*(.065+.935*smoothstep(0.,11.,bed.age))
	var bees := _trade._porch.garden._bees
	if bed.bloom and bed.marker.global_position.distance_squared_to(bees.HIVE)<23.*23.:
		if bed.marker not in bees.visit:
			bees.visit.append(bed.marker)
	else:
		bees.visit.erase(bed.marker)


func water(point: Vector3) -> void:
	for bed in beds:
		if bed.crown.global_position.distance_squared_to(point)<1.:
			bed.water = 1.


func _scatter(piece: Parts.Part,_support: CollisionObject3D,key: String) -> void:
	for bed in beds:
		if piece.pose.origin.distance_squared_to(bed.crown.global_position)>.72:
			continue
		bed.water = minf(1.,bed.water+.24)
		bed.mother = 4 if key=="PearPetals" else posmod(roundi(piece.phase*7.),_flowers.size())
		bed.age += .64
		return


func plant(bed: Bed,item: Trade.Belonging) -> void:
	var donor := kinds[item.index] if item.batch.name==PACKET else item.index%_flowers.size()
	if item.piece.matter.pollen>=0:
		donor = item.piece.matter.pollen
		item.piece.matter.pollen = -1
	bed.mother = donor
	bed.water = minf(1.,bed.water+.29+item.wet)
	if not bed.bloom:
		bed.age += 2.
		bed.variety = donor
	_refresh(bed)


func harvest(bed: Bed,item: Trade.Belonging) -> void:
	if item and item.batch.name==PACKET:
		kinds[item.index] = bed.variety
	bed.harvest += 1
	bed.age = 1.
	if bed.mother>=0:
		bed.variety = bed.mother
		bed.mother = -1
	_refresh(bed)


func tick(hour: float,seconds: float) -> void:
	var hours := maxf(0.,hour-_now)
	_now = hour
	var daylight := sin(Year.sun_angle(hour))>0.
	var seasons := Year.weights(hour)
	for bed in beds:
		bed.water = maxf(0.,bed.water-hours*(.049+.027*seasons.y-.031*seasons.w))
		bed.age += hours*(1.+.22*seasons.x-.86*seasons.w)*((.59+bed.water*1.58+bed.breeze*.23) if daylight else .19)
		if bed.age>=32.:
			harvest(bed,null)
		if bed.age>=7. and not bed.bloom:
			_refresh(bed)
		bed.breeze = maxf(0.,bed.breeze-seconds*.016)


func _root(point: Vector3,tone: int) -> bool:
	if _patches.size()>=TRAIL_LIMIT:
		return false
	var soil: Vector3 = _soil.call(point)
	if not soil.is_finite():
		return false
	for flower in _patches:
		if flower.position.distance_squared_to(soil)<.21:
			return false
	_patch(soil,tone,_now)
	if _patches.size()%4==1:
		_colonise.call(soil,0,1)
	return true


func _patch(point: Vector3,tone: int,hour: float) -> void:
	var patch := MeshInstance3D.new()
	patch.mesh = _flowers[tone]
	patch.visibility_range_end = 46.
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.position = point
	patch.rotation.y = point.z*2.37
	patch.scale = Vector3.ONE*.08
	add_child(patch)
	_patches.append(patch)
	_colors.append(tone)
	_planted.append(hour)


func advance(delta: float) -> void:
	var field := _trade._wind
	var dusk := _trade._porch._story._home.village.sky.dusk
	_check -= delta
	var sample := _check<=0.
	if sample:
		_check = .29
	for spin in wheels:
		var piece := spin.item.piece
		var pivot := piece.pose*Art.HUB
		var close := pivot.distance_squared_to(field.player.position)<48.*48.
		if close or spin.rest>0.:
			_pass_breeze(spin,pivot,delta)
		if close or sample:
			var air := field.sample_at(pivot)
			var rate := air.dot(piece.pose.basis.z)+.49*air.x
			if piece.current and piece.current.anchored:
				rate += piece.current.support*1.23
			spin.speed = lerpf(spin.speed,clampf(rate*6.,-24.,24.),1.-exp(-3.*(delta if close else .29)))
		spin.angle = fposmod(spin.angle+spin.speed*delta,TAU)
		spin.rotor.transform = Transform3D(piece.pose.basis*Basis(Vector3.BACK,spin.angle),pivot)
		if absf(spin.speed)>3.1:
			spin.turns += absf(spin.speed)*delta/TAU
			if spin.turns>=1.:
				spin.turns -= 1.
				_turn(spin,pivot)
	for bed in beds:
		if bed.stand.position.distance_squared_to(field.player.position)>4900.:
			continue
		var air := field.sample_at(bed.crown.global_position)
		bed.crown.rotation.z = -.055*sin(field.elapsed*2.33+bed.variety)-clampf(air.x*.115,-.47,.47)
		bed.lamp.visible = dusk>.09 and bed.bloom
		if bed.lamp.visible:
			bed.shade.emission = Art.TONES[bed.variety]*dusk*(1.41+.26*sin(field.elapsed*2.))
	if not sample:
		return
	for bed in beds:
		_refresh(bed)
	for item in _trade.goods:
		if item.batch.name!=PACKET:
			continue
		var p := item.piece
		item.piece.color = Art.TONES[kinds[item.index]].lightened(.32)
		if p.state==Parts.State.RESTING and not item.afloat and not p.placed and item.next_seed<=_now:
			if _root(p.pose.origin,kinds[item.index]):
				item.next_seed = _now+18.
			else:
				item.next_seed = _now+.22
	for j in range(_patches.size()-1,-1,-1):
		var age := _now-_planted[j]
		if age>=72.:
			_patches[j].queue_free()
			_patches.remove_at(j)
			_planted.remove_at(j)
			_colors.remove_at(j)
		else:
			_patches[j].scale = Vector3.ONE*(.08+.71*smoothstep(.0,3.,age))*(1.-.91*smoothstep(54.,72.,age))


# The rotor coasts after the stroke. Only a wheel farther along the same line
# can receive another impulse, and a recently turning wheel cannot answer twice.
func _pass_breeze(spin: Spinner,pivot: Vector3,delta: float) -> void:
	var field := _trade._wind
	var p := spin.item.piece
	spin.rest = maxf(0.,spin.rest-delta)
	spin.echo = maxf(.0,spin.echo-delta)
	spin.gleam.visible = spin.echo>0.
	if p.state!=Parts.State.RESTING or spin.item.afloat:
		spin.delay = 0.
		return
	if spin.delay>0.:
		spin.delay -= delta
		if spin.delay<=0.:
			var direction := spin.gust
			var nearest := 6.4
			for other in wheels:
				if other==spin or other.rest>0. or other.item.piece.state!=Parts.State.RESTING:
					continue
				var gap := other.item.piece.pose*Art.HUB-pivot
				var reach := gap.length()
				if reach>.82 and reach<nearest and gap.normalized().dot(spin.gust)>.82:
					direction = gap.normalized()
					nearest = reach
			if field.count<field.CAPACITY-1:
				field.emit_gust(pivot,direction,3.27,1.46)
				if nearest<6.4 and pivot.distance_squared_to(field.player.position)<81.:
					_trade._porch._story.remember("SECOND_SPIN")
		return
	if spin.rest>0.:
		return
	var gust := field.disturbance(pivot)
	if gust.length_squared()>1.21:
		spin.gust = gust.normalized()
		spin.delay = .77
		spin.echo = 1.18
		spin.rest = 4.5


func _turn(spin: Spinner,pivot: Vector3) -> void:
	for bed in beds:
		if bed.crown.global_position.distance_squared_to(pivot)<5.76:
			bed.breeze = 1.
	var p := spin.item.piece
	if not p.current or not p.current.anchored or spin.next>_now:
		return
	for item in _trade.goods:
		if item.batch.name!=PACKET or item.piece.pose.origin.distance_squared_to(pivot)>25.:
			continue
		var point := p.current.spine(fposmod(_now*5.4+p.phase,TAU))
		spin.next = _now+.061
		if point.distance_squared_to(spin.last)>.18 and _root(point,kinds[item.index]):
			spin.last = point
			if point.distance_squared_to(_trade._wind.player.position)<64.:
				_trade._porch._story.remember("SPIN_GARDEN")
		break


func snapshot() -> Dictionary:
	var planters: Array = []
	for bed in beds:
		planters.append([bed.variety,bed.mother,bed.age,bed.water,bed.harvest,bed.breeze])
	var flowers: Array = []
	for j in _patches.size():
		flowers.append([_patches[j].position,_colors[j],_planted[j]])
	return {"pots":planters,"kinds":kinds,"flowers":flowers}


func restore(data: Dictionary) -> void:
	_now = _trade._now
	if data.is_empty():
		return
	kinds = data.kinds
	for j in beds.size():
		var row: Array = data.pots[j]
		var bed := beds[j]
		bed.variety = row[0]
		bed.mother = row[1]
		bed.age = row[2]
		bed.water = row[3]
		bed.harvest = row[4]
		bed.breeze = row[5]
		_refresh(bed)
	for flower: Array in data.flowers:
		_patch(flower[0],flower[1],flower[2])
