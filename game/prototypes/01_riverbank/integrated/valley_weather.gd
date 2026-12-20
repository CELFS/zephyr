extends RefCounted

const Valley := preload("../flight/valley.gd")
const Country := preload("../flight/hill_country.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const Climate := preload("res://systems/wind/air_mass.gd")
const Homes := preload("neighbours.gd")
const Flow := preload("res://systems/wind/holding_current.gd")
var air: Climate
var _field: Wind
var _homes: Homes
var _note: Callable
var _roof := false
var _probe := 0.
var _time := .0
var _spore := 0


func setup(field: Wind,land: Valley,homes: Homes,note: Callable,hour: float) -> void:
	_field = field
	_homes = homes
	_note = note
	air = field.climate
	air.offshore_floor = func(p: Vector2) -> float: return Country.SEA+maxf(.0,Country.Isles.relief(p))
	for i in Climate.SIZE:
		var p := air.position(i)
		var dx := p.x-land.stream_x(p.z)
		var water := 1.-smoothstep(-2.,18.,land.water_distance(p))
		var sea := smoothstep(102.,257.,p.z)
		var height: float
		if land.fitted_ground.is_valid():
			var surface: Vector3 = land.fitted_ground.call(Vector2(p.x,p.z))
			height = surface.y
		else:
			height = land._height(maxf(0.,absf(dx)-4.),p.z,1 if dx>=0. else -1)
		var wood := Country.woodland(Vector2(p.x,p.z))
		air.terrain[i] = Vector4(maxf(height,land.waterline(p.z)),water,wood,sea)
	for i in Climate.SIZE:
		var left := air.terrain[i-1].x if i%Climate.WIDTH else air.terrain[i].x
		var right := air.terrain[i+1].x if i%Climate.WIDTH<Climate.WIDTH-1 else air.terrain[i].x
		var front := air.terrain[i-Climate.WIDTH].x if i>=Climate.WIDTH else air.terrain[i].x
		var back := air.terrain[i+Climate.WIDTH].x if i+Climate.WIDTH<Climate.SIZE else air.terrain[i].x
		air.slope[i] = Vector2(right-left,back-front)/(2.*Climate.CELL)
	reset(hour)


func reset(hour: float) -> void:
	air.reset(hour)
	_time = 0.
	_spore = 0
	_probe = 0.
	_roof = false


func _touch(flow: Flow) -> void:
	var breath := flow.breath
	var i := air.slot(flow.center)
	var cell := air.state[i]
	var h := flow.center.y-air.terrain[i].x
	if absf(h)<3.6 and air.snow[i]>.01:
		var thaw := minf(air.snow[i],maxf(0.,breath.warmth-.19)*.22)
		if thaw>0.:
			air.snow[i] -= thaw
			breath.warmth -= thaw
			var carried := minf(1.-breath.water,thaw*.66)
			breath.water += carried
			cell.w = minf(1.,cell.w+thaw-carried)
			if flow.center.distance_squared_to(_field.player.position)<25.: _note.call("THAW_HAND")
	if h>Climate.CLOUD_BASE and h<Climate.CLOUD_TOP and cell.z>.09 and flow.form not in [Flow.Form.HELIX,Flow.Form.FEATHER]:
		var caught := minf(1.-breath.water,minf(cell.z,.078))
		breath.water += caught
		cell.z -= caught*.28
		if caught>.02 and flow.center.distance_squared_to(_field.player.position)<16.:
			_note.call("CLOUD_HAND")
	elif breath.warmth>.48 and breath.water>.18 and h>4.:
		var steam := minf(.035,breath.water*.06)
		cell.y = minf(1.,cell.y+steam*.61)
		breath.water -= steam
	elif air.rain[i]>.08:
		breath.water = minf(1.,breath.water+air.rain[i]*.066)
	if flow.form==Flow.Form.HELIX and breath.water>.04:
		var lift := minf(.052,breath.water)
		breath.water -= lift
		cell.z = minf(1.,cell.z+lift*.73)
		breath.wake = .78
		if cell.z>.235 and flow.center.distance_squared_to(_field.player.position)<16.:
			_note.call("WIND_LOOM")
	if flow.form==Flow.Form.FEATHER and cell.z>.05 and h>Climate.CLOUD_BASE-7. and h<Climate.CLOUD_TOP+7.:
		var downwind := air.slot(flow.center+air.velocity[i].normalized()*26.)
		if downwind!=i:
			var puff := minf(.032,cell.z)
			cell.z -= puff
			air.state[downwind].z = minf(1.,air.state[downwind].z+puff)
			if flow.center.distance_squared_to(_field.player.position)<16.:
				_note.call("FEATHER_FRONT")
	air.state[i] = cell


func _garden() -> void:
	var porch := _homes._trade._porch
	for bed in _homes.exchange.beds:
		var spot := bed.crown.global_position
		var rain := air.rainfall(spot)*(1.-air.cold(air.sample(spot).x))
		if rain>.035:
			bed.water = minf(1.,bed.water+rain*.085)
			if spot.distance_squared_to(_field.player.position)<64.:
				_note.call("RAIN_POT")
	for j in porch.garden._roots.size():
		var root := porch.garden._roots[j]
		if not porch.garden._wet[j] and air.rainfall(root)*(1.-air.cold(air.sample(root).x))>.19:
			porch.garden._water(root)
	var plants := porch._story._home.village.plants
	if not plants.sprouts.is_empty():
		_spore = (_spore+1)%plants.sprouts.size()
		var point := plants.sprouts[_spore].stem.pivot.global_position
		if air.rainfall(point)*(1.-air.cold(air.sample(point).x))>.12:
			plants.water_soil(point)


func advance(delta: float,hour: float) -> void:
	var eye := _field.player.global_position
	_time += delta
	_probe -= delta
	if _probe<=0.:
		_probe = .18
		var ray := PhysicsRayQueryParameters3D.create(eye,eye+Vector3.UP*12.,1)
		_roof = not _field.player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	var skipped := hour-air.clock
	if skipped>.05 or skipped<-.01:
		# Long absences retain local wetness. Resolve the final weather front in bounded steps.
		var hours := clampf(skipped,0.,2.)
		var steps := clampi(ceili(hours*10.),1,20)
		for k in steps:
			air.evolve(hour-hours*(1.-float(k+1)/steps),maxf(.1,hours*60./steps))
			_garden()
		_time = 0.
	elif _time>=.63:
		for flow in _field.currents:
			if flow.breath.alive and not flow.releasing:
				_touch(flow)
		air.evolve(hour,minf(_time,1.))
		_garden()
		_time = 0.
	air.observe(eye,delta)
	if _roof:
		air.shower = 0.
	if air.mist>.53:
		_note.call("WHITE_BANK",true)
	if air.shower>.24:
		_note.call("FLAKE" if air.frost>.48 else "FIRST_FRONT",true)
