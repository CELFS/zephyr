extends Node3D

const Homes := preload("neighbours.gd")
const Art := preload("garden_craft.gd")
const Flow := preload("res://systems/wind/holding_current.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const Threads := preload("silk_wind.gd")
const STEP := .26
var _field: Wind
var _homes: Homes
var deposition: Callable
var hearth: Callable
var _soil: Callable
var _note: Callable
var _sample := 0.
var _silk := Threads.new()
var _now := .0
var _last_fall: Dictionary[int,float] = {}


func setup(homes: Homes,soil: Callable,note: Callable) -> void:
	_homes = homes
	_field = homes._trade._wind
	_soil = soil
	_note = note
	add_child(_silk)
	_silk.setup(_field)


func reset() -> void:
	_sample = 0.
	_last_fall.clear()
	_silk.reset()


func _near(point: Vector3,key: String) -> void:
	if point.distance_squared_to(_field.player.global_position)<100.:
		_note.call(key)


func _meet(a: Flow,b: Flow) -> void:
	var gap := a.center.distance_squared_to(b.center)
	if gap>9. or gap<.001:
		return
	var left := a.breath
	var right := b.breath
	var rate := .18*(1.-gap/9.)
	if left.nursery.growth>.36 and right.nursery.growth>.36:
		var petals := (left.nursery.petals-right.nursery.petals)*rate
		left.nursery.petals -= petals
		right.nursery.petals += petals
		var dew := (left.nursery.damp-right.nursery.damp)*rate
		left.nursery.damp -= dew
		right.nursery.damp += dew
	var aroma := (left.scent-right.scent)*rate
	left.scent -= aroma
	right.scent += aroma
	var exchange := (left.water-right.water)*rate
	left.water -= exchange
	right.water += exchange
	var spores := (left.spores-right.spores)*rate
	left.spores -= spores
	right.spores += spores
	var mud := (left.silt-right.silt)*rate
	left.silt -= mud
	right.silt += mud
	var heat := (left.warmth-right.warmth)*rate
	left.warmth -= heat
	right.warmth += heat
	if left.spin==right.spin:
		var shared := minf(1.48,(left.strength+right.strength)*.5+.06)
		left.strength = lerpf(left.strength,shared,rate)
		right.strength = lerpf(right.strength,shared,rate)
	elif gap<5.76 and left.cooldown<=0. and right.cooldown<=0. and _field.count<Wind.CAPACITY-1:
		# Opposite curls throw a short rising thread between them.
		var seam := a.center.lerp(b.center,.5)
		_field.emit_gust(seam,Vector3.UP,2.46,1.37)
		left.cooldown = 2.6
		right.cooldown = 2.6
		left.wake = .8
		right.wake = .8
		_near(seam,"UP_BETWEEN")


func _collect(flow: Flow) -> void:
	var air := flow.breath
	var p := flow.center
	var river := _homes._trade._river
	var height := p.y-river.valley.waterline(p.z)
	var wet := height>=-.15 and height<1.48 and river.valley.water_distance(p)<-.14
	if wet:
		var before := air.water
		air.water = minf(1.,air.water+STEP*.39)
		if before<.56 and air.water>=.56:
			_near(p,"WATER_SKIN")
	var noon := _field.climate.sun*(1.-_field.climate.season.w*.8)
	var up := _field.airway(p).y
	var warmth := minf(1.,noon*.56+up*.37) if not wet else .0
	if hearth.is_valid() and hearth.call(p):
		air.warmth = move_toward(air.warmth,1.,STEP*.58)
		if air.warmth>.42: _near(p,"WINDOW_WARMTH")
	else:
		air.warmth = move_toward(air.warmth,warmth,STEP*.12)
	if not wet:
		air.water = maxf(0.,air.water-STEP*(.001+.003*air.warmth))
	air.cooldown = maxf(0.,air.cooldown-STEP)
	for agent in _homes.people:
		if agent.body.global_position.distance_squared_to(p)>8.:
			continue
		agent.wish.x = maxf(0.,agent.wish.x-.038*air.strength)
		agent.fatigue = maxf(.0,agent.fatigue-.009)
		if air.warmth>.43:
			agent.wish.w = maxf(.0,agent.wish.w-.024)
	for bed in _homes.exchange.beds:
		var spot := bed.crown.global_position
		if spot.distance_squared_to(p)>3.24:
			continue
		if air.water>.21 and bed.water<.85:
			bed.water = minf(1.,bed.water+.38)
			air.water -= .18
			air.wake = 1.
		if air.pollen>=0 and air.pollen!=bed.variety and air.pollen!=bed.mother:
			bed.mother = air.pollen
			bed.age += 1.
			_near(spot,"GUEST_COLOUR")
		elif air.pollen<0 and bed.bloom:
			air.pollen = bed.variety
			air.wake = 1.
	for item in _homes._trade.goods:
		if item.piece.dormant or item.piece.pose.origin.distance_squared_to(p)>2.4:
			continue
		if air.water>.78 and item.wet<.24 and item.piece.state!=Parts.State.ATTACHED and item.piece.matter.uptake>.69 and not item.afloat:
			item.wet += .39
			air.water -= .21
		elif item.wet>.21 and not item.afloat and air.water<.36 and item.piece.state!=Parts.State.ATTACHED:
			item.wet -= .057
			air.water += .044
		var trace := item.piece.matter
		if item.piece.state!=Parts.State.ATTACHED:
			var exchange := trace.absorb(.0,(air.silt-trace.silt)*.11*maxf(item.wet,air.water),(air.spores-trace.spores)*.14)
			air.silt -= exchange.y
			air.spores -= exchange.z
			if absf(exchange.z)>.04: _near(p,"SPORE_WIND")
		if air.pollen<0 and trace.pollen>=0:
			air.pollen = trace.pollen
		elif air.pollen<0 and item.batch.name in Parts.Matter.FLOWERING:
			air.pollen = item.index%Art.TONES.size()
		elif air.pollen>=0 and trace.pollen!=air.pollen and trace.uptake>.34:
			trace.pollen = air.pollen
			trace.add(&"POLLEN",item.piece.pose.origin,_now)
			if item.wet>.19:
				trace.stain = air.pollen
				_near(p,"PETAL_DYE")
	var orchard := _homes._trade._porch.garden
	for j in orchard._roots.size():
		if p.distance_squared_to(orchard._roots[j]+Vector3.UP*1.3)>4.:
			continue
		if air.water>.26 and not orchard._wet[j]:
			orchard._water(orchard._roots[j])
			air.water -= .22
		if orchard._trees[j].get_child(0).visible:
			if air.pollen>=0 and air.pollen!=4:
				orchard.receive_pollen(j)
			air.pollen = 4
	if not wet and air.water>.13 and (air.folded or flow.anchored or flow.form in [Flow.Form.WHALE,Flow.Form.WAVE,Flow.Form.BLOSSOM,Flow.Form.MAPLE]):
		_shower(flow,_now)


func _shower(flow: Flow,hour: float) -> void:
	var air := flow.breath
	if hour<_last_fall.get(air.identity,-1.):
		return
	_last_fall[air.identity] = hour+.038
	var spot := flow.spine(fposmod(hour*13.7+air.identity,TAU))
	sprinkle(flow,spot)


func sprinkle(flow: Flow,spot: Vector3) -> bool:
	var air := flow.breath
	if air.water<.117: return false
	var ground: Vector3 = _soil.call(spot)
	if not ground.is_finite() or ground.y>spot.y+.04 or spot.y-ground.y>6.:
		return false
	var plants := _homes._trade._porch._story._home.village.plants
	plants.water_soil(ground)
	if deposition.is_valid(): deposition.call(flow,ground,_now)
	if air.pollen>=0:
		_homes.exchange._root(ground,air.pollen)
	if flow.form==Flow.Form.LANTERN and _homes._trade._porch._story._home.village.sky.dusk>.38:
		plants.sow_light(ground)
	air.water = maxf(.0,air.water-.117)
	_silk.rain(spot,ground)
	_near(ground,"FIRST_SHOWER")
	return true


func grow(flow: Flow,hour: float) -> void:
	if flow.breath.water>.13:
		_shower(flow,hour)


func advance(delta: float,hour: float) -> void:
	_now = hour
	_sample -= delta
	if _sample<=0.:
		_sample = STEP
		var live: Array[Flow] = []
		for flow in _field.currents:
			if flow.releasing or not flow.breath.alive:
				continue
			_collect(flow)
			for other in live:
				_meet(other,flow)
			live.append(flow)
		if _last_fall.size()>48:
			for key: int in _last_fall.keys():
				if _last_fall[key]<hour:
					_last_fall.erase(key)
	_silk.advance(delta)
