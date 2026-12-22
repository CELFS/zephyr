extends Node3D

const Silk := preload("silk_wind.gd")
const Art := preload("highland_art.gd")
const Tables := preload("common_tables.gd")
const Trade := preload("river_trade.gd")
const Days := preload("days_out.gd")
const Paths := preload("footpaths.gd")
const Body := preload("resident.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const FOLDS := Paths.Country.FOLDS
const State := Trade.Parts.State
const RACK := Vector3(0,.84,0)
const CARGO := Vector3(.54,.37,-.39)

class Stop:
	var root := Node3D.new()
	var table: Tables.Supper
	var key := ""
	var banner: MeshInstance3D
	var design := PackedByteArray()
	var signed_at := -1.
	var moisture := .46
	var spores := .0
	var growth := .41
	var visits := 0
	var crop: MeshInstance3D
	var tools: Array[MeshInstance3D] = []
	var work := PackedFloat32Array([.0,.0,.0,.0,.0])
	var gust := PackedFloat32Array([.0,.0,.0,.0,.0])
	var charge := .0
	var cooldown := .0
	var locals: Array[Body] = []
	var walks: Array[PackedVector3Array] = []
	var moving := PackedByteArray([0,0,0,0])
	var retry := PackedFloat32Array([0.,0.,0.,0.])
	var rest := PackedFloat32Array([.0,.0,.0,.0])
	var destinations := PackedInt32Array([0,1,2,3])
	var shifts := PackedInt32Array([0,0,0,0])
	var ties := PackedInt32Array([0,0,0,0])
	var friend := PackedInt32Array([-1,-1,-1,-1])

class Sail:
	var hull := Node3D.new()
	var pilot := Body.new()
	var flag: MeshInstance3D
	var design := PackedByteArray()
	var signed_at := -1.
	var route := PackedInt32Array()
	var leg := 0
	var distance := .0
	var wait := .0
	var velocity := Vector3.ZERO
	var cargo: Trade.Belonging
	var deliveries := 0
	var speed := 5.
	var docked := true
	var track: Curve3D

signal unloaded(item: Trade.Belonging,stop: Stop,hour: float)

var stops: Array[Stop] = []
var sails: Array[Sail] = []
var _days: Days
var _field: Wind
var _trade: Trade
var _note: Callable
var _sow: Callable
var _routes: Dictionary[Vector2i,Curve3D] = {}
var _thread: Curve3D
var _ink := Color.WHITE
var _stroke := -1.
var _line_age := .0
var _clock := .0
var _scan := .0
var _seconds := 60.


func setup(days: Days,note: Callable,sow: Callable) -> void:
	_days = days
	_trade = days.tables._trade
	_field = _trade._wind
	_note = note
	_sow = sow
	var shelves: Array[Tables.Supper] = []
	for i in 7:
		var s := Stop.new()
		add_child(s.root)
		stops.append(s)
		var spec: Dictionary = FOLDS[(i+2)%3]
		var dye: Color = spec.dye
		var route: int = spec.route if i>0 else 0
		if i>0 and i<=FOLDS.size():
			s.key = spec.key
			s.root.position = days.paths.ground(spec.at)
			s.root.rotation.y = spec.bearing
			s.table = Tables.Supper.new(s.root)
			s.table.local = spec.local
			s.table.route = route
			Art.village(s.root,i-1,dye,days.paths)
			s.tools = Art.workshop(s.root,s.table.local,dye)
			_orchard(s,dye)
		else:
			s.table = days.tables.places[route]
			var at := s.table.root.to_global(Vector3(3.9,0,1.4))
			s.root.position = days.paths.ground(Vector2(at.x,at.z) if i else Vector2(-12.,13.))
			s.root.rotation.y = s.table.root.rotation.y if i else .28
		Art.dock(s.root,dye)
		s.banner = _trade._porch._story._home._cloth(s.root,Vector3(0,1.98,.06),Vector2(1.49,.89))
		for j in 4:
			var shelf := Tables.Supper.new(s.root)
			shelf.route = route
			shelf.local = (s.table.local+j)%4
			shelf.hook = RACK+Vector3.RIGHT*(j-1.5)*.71
			shelves.append(shelf)
	days.tables.stock(shelves,2931)
	for i in FOLDS.size():
		var a := Sail.new()
		a.route = PackedInt32Array([0,i+1,i+4,i+1])
		sails.append(a)
		add_child(a.hull)
		Art.launch(a.hull,FOLDS[i].dye)
		a.hull.add_child(a.pilot)
		a.pilot.dress(true,false,FOLDS[i].dye,Art.PAPER,70+i)
		a.pilot.position = Vector3(-.55,.12,-.12)
		a.flag = _trade._porch._story._home._cloth(a.hull,Vector3(0,1.51,1.19),Vector2(1.78,1.04))
		for j in a.route.size():
			var pair := Vector2i(a.route[j],a.route[(j+1)%a.route.size()])
			_routes[pair] = _path(pair)
	reset(_trade._now)


func _orchard(s: Stop,dye: Color) -> void:
	s.crop = Art.garden(s.root,dye)
	for j in 4:
		var person := Body.new()
		s.locals.append(person)
		s.walks.append(PackedVector3Array())
		s.root.add_child(person)
		var identity := 50+stops.find(s)*4+j
		var trim := Tables.PALETTE[(identity+stops.find(s))%4] as Color
		person.dress(identity%3==0,j==3,dye.lerp(trim,.24+j*.093),Art.PAPER,identity)
		var stack := Art.Shape.new()
		stack.oval(Vector3.ZERO,Vector3(.21,.16,.16),Tables.PALETTE[j])
		s.table.dishes.append(stack.place(s.root,Vector3((j-1.5)*.67,.91,-.19)))
		var bud := Art.Shape.new()
		bud.clump(Vector3.ZERO,Vector3.ONE*.18,Art.STRAW,j)
		s.table.flowers.append(bud.place(s.root,Vector3(.47*j-1.,2.99,.0)))


func _door(j: int) -> Vector3:
	return Art.frontage(j)*Vector3(0,0,2.34)


func _station(j: int,post: int) -> Vector3:
	match post:
		0: return Vector3((j-1.5)*.76,0,-.94)
		1: return Vector3(Art.BED.x+(j-1.5)*Art.ROW_STEP,0,Art.BED.z+1.18)
		2: return Vector3(-3.64,0,1.54*j-2.46)
	return _door(j)


# Reach the houses from the back aisle, keeping the beds, counter and tools clear.
func _walk(s: Stop,j: int,from: int,to: int) -> void:
	var points := PackedVector3Array()
	var gate := Vector3([2.18,.82,-1.32,-3.42][j],0,-3.84)
	if from!=to:
		var entry := _access(j,from,gate,false)
		var exit := _access(j,to,gate,true)
		var lane := -1.61 if exit.x>entry.x else -2.32
		if from==1: points.append(Vector3(_station(j,1).x,0,entry.z))
		points.append(entry)
		points.append(Vector3(entry.x,0,lane))
		points.append(Vector3(exit.x,0,lane))
		points.append(exit)
		if to==1: points.append(Vector3(_station(j,1).x,0,exit.z))
	points.append(_station(j,to))
	s.walks[j] = points
	s.moving[j] = 0
	s.retry[j] = .0


func _access(j: int,post: int,gate: Vector3,arriving: bool) -> Vector3:
	match post:
		0: return _station(j,0)
		1: return Vector3(2.54,0,.54) if arriving else Vector3(1.87,0,-.32)
		2: return Vector3(-3.09 if arriving else -2.46,0,_station(j,2).z)
	return gate


# Wait at the work station, never in the middle of a shared aisle.
# Only compare remaining segments on departure or after a short wait.
func _clear(s: Stop,j: int,dt: float) -> bool:
	if s.moving[j]: return true
	s.retry[j] -= dt
	if s.retry[j]>.0: return false
	for k in 4:
		if not s.moving[k]: continue
		var a := s.locals[j].position
		for b in s.walks[j]:
			var c := s.locals[k].position
			for d in s.walks[k]:
				var pair := Geometry3D.get_closest_points_between_segments(a,b,c,d)
				if pair[0].distance_squared_to(pair[1])<.36:
					s.retry[j] = .32
					return false
				c = d
			a = b
	s.moving[j] = 1
	return true


func _berth(s: Stop) -> Vector3:
	return s.root.to_global(Vector3(0,2.,3.64))


func _path(pair: Vector2i) -> Curve3D:
	var a := _berth(stops[pair.x])
	var b := _berth(stops[pair.y])
	var across := (b-a).cross(Vector3.UP).normalized()
	var curve := Curve3D.new()
	curve.bake_interval = .72
	var n := ceili(a.distance_to(b)/3.)
	var arc := PackedVector3Array()
	for j in n+1:
		var u := float(j)/n
		var height := sin(PI*u)
		var p := a.lerp(b,u)+across*height*(17.+13.*cos(TAU*u+pair.x))
		var ground := _days.paths.ground(Vector2(p.x,p.z))
		p.y = maxf(p.y+height*54.,ground.y+2.+17.*smoothstep(.0,.24,height))
		arc.append(p)
	# Climb before a ridge and descend gradually on the other side.
	for j in range(1,n):
		arc[j].y = maxf(arc[j].y,arc[j-1].y-3.4)
	for j in range(n-1,0,-1):
		arc[j].y = maxf(arc[j].y,arc[j+1].y-3.4)
	for p in arc: curve.add_point(p)
	return curve


func _leg(a: Sail) -> void:
	a.track = _routes[Vector2i(a.route[a.leg],a.route[(a.leg+1)%a.route.size()])]


func reset(hour: float) -> void:
	_clock = hour
	_thread = null
	_stroke = -1.
	_scan = .0

	for s in stops:
		s.visits = 0
		s.design.clear()
		s.banner.hide()
		s.signed_at = -1.
		if s.locals.is_empty(): continue
		for tool in s.tools: tool.rotation = Vector3.ZERO
		s.work.fill(.0)
		s.gust.fill(.0)
		s.cooldown = .0
		s.charge = .0
		s.moisture = .46
		s.spores = .0
		s.growth = .41
		s.table.pantry = Vector4(.6,.3,.0,.3)
		s.table.pantry[s.table.local] = 2.7
		s.table.served = 0
		s.table.imports = 0
		s.table.soil = .0
		s.table.bloom = 0
		s.table.donors.fill(-1)
		s.rest.fill(.0)
		s.shifts.fill(0)
		s.ties.fill(0)
		s.friend.fill(-1)
		for j in 4:
			s.locals[j].position = _door(j)
			s.destinations[j] = j
			_walk(s,j,3,j)
		_days.tables._show(s.table)
	for i in sails.size():
		var a := sails[i]
		a.leg = i
		_leg(a)
		a.speed = 5.
		a.cargo = null
		a.deliveries = 0
		a.design.clear()
		a.flag.hide()
		a.signed_at = -1.
		a.wait = 14.+i*5.
		a.docked = true
		a.velocity = Vector3.ZERO
		a.distance = .0
		_pose(a,.0)


func _cargo_valid(a: Sail) -> bool:
	if not a.cargo: return false
	var p := a.cargo.piece
	if p.current or p.state!=State.ATTACHED or p.carrier!=a.hull:
		a.cargo = null
		return false
	return true


func _attach(a: Sail,item: Trade.Belonging) -> void:
	a.cargo = item
	var p := item.piece
	p.carrier = a.hull
	p.attachment = Transform3D(Basis.IDENTITY,CARGO)
	p.pose = a.hull.global_transform*p.attachment
	p.state = State.ATTACHED
	p.placed = false
	p.velocity = Vector3.ZERO


func _depart(a: Sail,hour: float) -> void:
	var s := stops[a.route[a.leg]]
	var dest := stops[a.route[(a.leg+1)%a.route.size()]]
	var best := -INF
	var choice: Trade.Belonging
	for item in _trade.goods:
		var p := item.piece
		if p.current or p.dormant or p.state!=State.RESTING or item.afloat or item.holder>=0: continue
		var gap := p.pose.origin.distance_squared_to(s.root.to_global(RACK))
		if gap>2.56: continue
		var kind := p.matter.provision
		var score := (3. if kind>=0 else .0)+(.0 if item.design.is_empty() else .5)-gap*.13
		if kind>=0: score += 1.-minf(1.,dest.table.pantry[kind])
		if score>best:
			best = score
			choice = item
	if choice:
		_days.tables.wrap_parcel(s.table,choice,hour,-1)
		if not s.design.is_empty(): _trade.print_on(choice,s.design,hour)
		if not s.locals.is_empty():
			var v := choice.piece.matter.absorb(s.moisture*.08,.0,s.spores*.32)
			s.moisture -= v.x
			s.spores -= v.z
		_attach(a,choice)
		if choice.inset and not choice.design.is_empty():
			a.design = choice.design.duplicate()
			a.signed_at = hour
			_trade._porch._story._home._show(a.flag,a.design)
	a.docked = false


func _arrive(a: Sail,hour: float) -> void:
	a.leg = (a.leg+1)%a.route.size()
	a.distance = .0
	a.velocity = Vector3.ZERO
	_leg(a)
	var s := stops[a.route[a.leg]]
	s.visits += 1
	a.wait = 9.+minf(12.,_field.climate.rainfall(s.root.position)*17.)
	a.docked = true
	if not a.design.is_empty() and a.signed_at>s.signed_at:
		s.design = a.design.duplicate()
		s.signed_at = a.signed_at
		_trade._porch._story._home._show(s.banner,s.design)
	if not _cargo_valid(a): return
	var p := a.cargo.piece
	p.state = State.RESTING
	p.placed = true
	p.carrier = a.cargo.home
	p.attachment = p.carrier.global_transform.affine_inverse()*a.cargo.start
	# Use the least crowded space, including parcels placed here by a visitor.
	var empty := RACK
	var widest := -1.
	for j in 4:
		var slot := RACK+Vector3.RIGHT*((s.visits+j)%4-1.5)*.71
		var gap := 1.
		var world := s.root.to_global(slot)
		for item in _trade.goods:
			if item.piece==p or item.piece.state!=State.RESTING: continue
			gap = minf(gap,item.piece.pose.origin.distance_squared_to(world))
		if gap>widest:
			widest = gap
			empty = slot
		if gap>.19: break
	if widest<.06: empty.y += .24
	p.pose = s.root.global_transform*Transform3D(Basis.IDENTITY,empty)
	p.matter.add(&"LANDED",p.pose.origin,hour)
	_days.tables.open_parcel(s.table,a.cargo,hour)
	if not s.locals.is_empty():
		var v := p.matter.absorb(-minf(p.matter.moisture,1.-s.moisture)*.55,.0,-minf(p.matter.spores,1.-s.spores)*.57)
		s.moisture -= v.x
		s.spores -= v.z
	else:
		var pool := _days.gardens.sites[s.table.route*2]
		var dust := minf(p.matter.spores,1.-pool.spores)*.44
		pool.spores += dust
		p.matter.spores -= dust
	unloaded.emit(a.cargo,s,hour)
	a.deliveries += 1
	a.cargo = null


func _pose(a: Sail,dt: float) -> void:
	var p := a.track.sample_baked(a.distance)
	var dir := (a.track.sample_baked(minf(a.distance+2.,a.track.get_baked_length()))-a.track.sample_baked(maxf(.0,a.distance-2.))).normalized()
	var gust := _field.disturbance(p+Vector3.UP*2.9)
	var t := _field.elapsed
	var yaw := atan2(-dir.x,-dir.z)
	a.hull.rotation.y = lerp_angle(a.hull.rotation.y,yaw,minf(1.,dt*2.8)) if dt>0. else yaw
	a.hull.rotation.z = .049*sin(t*1.6+a.leg)+.067*clampf(gust.dot(a.hull.basis.x),-2.,2.)
	a.hull.rotation.x = .031*sin(t*2.)+dir.y*.14
	a.hull.position = p+Vector3.UP*.14*sin(t*1.73)
	a.velocity = Vector3.ZERO if a.docked else dir*a.speed
	a.pilot.visible = p.distance_squared_to(_field.player.position)<14400.
	if a.pilot.visible:
		a.pilot.work(a.pilot.position,Vector3(0,1,-3),t,dt,a.docked,a.cargo!=null)
		a.pilot.feel(gust,dt)


func _fly(a: Sail,seconds: float,hour: float) -> void:
	var elapsed := seconds
	_cargo_valid(a)
	while seconds>.0001:
		if a.docked:
			var wait := minf(seconds,a.wait)
			seconds -= wait
			a.wait -= wait
			if a.wait>.0001: break
			_depart(a,hour-seconds/_seconds)
		if elapsed<1. and a.route[(a.leg+1)%a.route.size()]==0 and a.track.get_baked_length()-a.distance<12.:
			for other in sails:
				if other==a or other.leg!=0: continue
				if other.docked or other.distance<9.:
					_pose(a,elapsed)
					a.velocity = Vector3.ZERO
					return
		var travel := minf(seconds,(a.track.get_baked_length()-a.distance)/a.speed)
		a.distance += travel*a.speed
		seconds -= travel
		if a.distance>=a.track.get_baked_length()-.001:
			_arrive(a,hour-seconds/_seconds)
		else: break
	_pose(a,elapsed if elapsed<1. else .0)


func _harvest(s: Stop,hour: float) -> void:
	var sky := _field.climate
	var p := s.root.position
	var frost := sky.cold(sky.sample(p).x)
	var breeze := sky.flow(p).length()
	var gathers := s.table.local==3
	var income := sky.rainfall(p)*.44+(.081 if gathers else .026)
	s.moisture = clampf(s.moisture+income-.036-.014*breeze,.0,1.)
	var gain := (.07+.2*s.moisture+.06*s.table.soil)*(1.-frost)
	s.growth = clampf(s.growth+gain-.084,.0,1.)
	s.spores = clampf(s.spores+s.growth*s.moisture*.22-.014,.0,1.)
	s.table.soil *= .91
	s.table.bloom = roundi(4.*s.growth)
	var output := s.growth*.62
	if s.table.local==2: output = .22+.27*(1.-s.moisture)
	s.table.pantry[s.table.local] = minf(3.8,s.table.pantry[s.table.local]+output)
	if s.spores>.36:
		var at := Vector2(p.x,p.z)+Vector2.RIGHT.rotated(hour*2.4)*21.
		if _sow.call(_days.paths.ground(at),1,1): s.spores -= .13
	if fposmod(hour,24.)>5. and fposmod(hour,24.)<22.:
		_days.tables.eat(s.table,0,hour)
	_days.tables._show(s.table)


func _workshop(s: Stop,dt: float) -> void:
	dt = minf(dt,.05)
	var strongest := .0
	var index := 0
	var kind := s.table.local
	s.cooldown = maxf(.0,s.cooldown-dt)
	for j in s.tools.size():
		var tool := s.tools[j]
		var at := tool.global_position
		if kind!=0: at -= Vector3.UP*.86
		if _scan<=.0:
			var push := _field.sample_at(at)
			s.gust[j] = clampf(push.dot(s.root.basis.x)+push.y*.36,-6.,6.)
		var wind := s.gust[j]
		if absf(wind)>strongest:
			strongest = absf(wind)
			index = j
		if kind==0:
			s.work[j] = lerpf(s.work[j],wind*2.6,1.-exp(-dt*2.4))
			tool.rotation.x = fposmod(tool.rotation.x+s.work[j]*dt,TAU)
		else:
			var weight := 1. if kind==2 else .48+s.moisture*.27
			var tension := 12.*(wind*.31-weight*tool.rotation.z)-3.1*s.work[j]
			s.work[j] += tension*dt
			tool.rotation.z = clampf(tool.rotation.z+s.work[j]*dt,-1.39,1.39)
	if strongest<.65: return
	s.charge = minf(1.,s.charge+dt*strongest*.19)
	if s.charge<.54 or s.cooldown>.0: return
	s.cooldown = 2.7
	s.charge -= .54
	var p := s.tools[index].global_position
	var forward := s.root.basis.x*signf(s.gust[index])
	match kind:
		2:
			_field.emit_gust(p-Vector3.UP,forward+Vector3.UP*.17,3.6,1.92)
			s.table.soil = minf(3.,s.table.soil+.053)
		0:
			_field.emit_gust(p,Vector3.UP,5.7,2.4)
			s.growth = minf(1.,s.growth+.043)
		3:
			var wet := minf(.083,s.moisture)
			for flow in _field.currents:
				if not flow.breath.alive or flow.releasing or flow.center.distance_squared_to(p)>10.: continue
				var dew := minf(wet,1.-flow.breath.water)
				flow.breath.water += dew
				s.moisture -= dew
				break
			_field.emit_gust(p,forward+Vector3.UP*.48,2.63,2.1)


func _tend(s: Stop,dt: float,hour: float) -> void:
	var time := fposmod(hour,24.)
	var eye := _field.player.position
	var near := eye.distance_squared_to(s.root.position)<6400.
	var viewpoint := get_viewport().get_camera_3d()
	if viewpoint and viewpoint.global_position.distance_squared_to(s.root.position)<6400.: near = true
	s.crop.scale.y = .36+s.growth
	if near:
		if eye.distance_squared_to(s.root.position)<324.: _note.call(s.key)
		_workshop(s,dt)
	for j in 4:
		var person := s.locals[j]
		person.visible = near
		var post := s.destinations[j]
		var steps := s.walks[j]
		while steps.size()>1 and person.position.distance_squared_to(steps[0])<.0064:
			steps.remove_at(0)
			s.walks[j] = steps
		var at := steps[0]
		var reached := steps.size()==1 and person.position.distance_squared_to(at)<.0064
		if reached:
			s.moving[j] = 0
			s.rest[j] -= dt
		elif not _clear(s,j,dt):
			at = person.position
		if reached and s.rest[j]<=.0:
			s.shifts[j] += 1
			if post==1:
				s.moisture = minf(1.,s.moisture+.016)
				s.growth = minf(1.,s.growth+.009)
			if post==0:
				for k in 4:
					if j==k or person.position.distance_to(s.locals[k].position)>1.6: continue
					s.ties[j] = mini(255,s.ties[j]+1)
					s.ties[k] = mini(255,s.ties[k]+1)
					s.friend[j] = k
					s.friend[k] = j
					s.rest[k] = maxf(s.rest[k],2.2)
			var job := (j+s.shifts[j]+s.visits)%4
			if time<5. or time>21.: job = 3
			elif s.moisture<.32 and post!=1: job = 1
			elif s.friend[j]>=0 and s.destinations[s.friend[j]]==1 and post==2: job = 1
			elif s.ties[j]>0 and post!=0 and (time>17. or s.visits%3==2): job = 0
			s.destinations[j] = job
			_walk(s,j,post,job)
			s.rest[j] = 6.+j*1.3
		if near:
			var aim := Vector3.UP
			if post==1: aim = Vector3(at.x,.44,Art.BED.z)
			if post==2: aim = s.tools[j].position
			if post==3: aim = Art.frontage(j).origin+Vector3.UP
			if reached and post==0 and s.friend[j]>=0 and s.destinations[s.friend[j]]==post:
				aim = s.locals[s.friend[j]].position+Vector3.UP
			person.work(at,aim,_field.elapsed+j,dt,post==2 and reached,false)
			person.feel(_field.disturbance(person.global_position+Vector3.UP),dt)
			if reached and post==1:
				var reach := sin(_field.elapsed*2.+j)
				person.chest.rotation.x = -.48+.11*reach
				person.arms[1].rotation.x = .47+.22*reach
		else:
			person.position = person.position.move_toward(at,dt)


func _capture(s: Stop,hour: float) -> void:
	var p := s.root.to_global(RACK)
	var line := _days.stitches.nearest(p,3.4)
	if line and line.born>_stroke:
		_thread = _lead(stops.find(s),line.points[0].direction_to(line.points[-1]))
		_ink = line.tone(line.points.size()-1)
		_stroke = line.born
		_line_age = 150.
	if line and line.born>s.signed_at:
		s.design = line.print_data.duplicate()
		s.signed_at = line.born
		_trade._porch._story._home._show(s.banner,s.design)
	for a in sails:
		if not a.docked or a.route[a.leg]!=stops.find(s): continue
		if s.signed_at>a.signed_at:
			a.design = s.design.duplicate()
			a.signed_at = s.signed_at
			_trade._porch._story._home._show(a.flag,a.design)
	if s.locals.is_empty(): return
	for item in _trade.goods:
		var piece := item.piece
		if piece.dormant or piece.pose.origin.distance_squared_to(p)>2.25: continue
		if piece.current:
			_days.tables.wrap_parcel(s.table,item,hour,-1)
			if item.inset and not s.design.is_empty(): _trade.print_on(item,s.design,hour)
		elif piece.state==State.RESTING:
			_days.tables.open_parcel(s.table,item,hour)
	var bed := s.crop.global_position+Vector3.UP*.47
	for flow in _field.currents:
		if flow.releasing or not flow.breath.alive: continue
		if flow.center.distance_squared_to(bed)>6.25: continue
		var air := flow.breath
		var wet := (air.water-s.moisture)*.14
		air.water -= wet
		s.moisture += wet
		var dust := (air.spores-s.spores)*.18
		s.spores += dust
		air.spores -= dust
		if air.pollen>=0 and s.moisture>.32:
			s.growth = minf(1.,s.growth+.08)
			air.pollen = -1


# The drawn chord chooses a pass. Fit the travel line above the vessel's deck.
func _lead(index: int,heading: Vector3) -> Curve3D:
	var result: Curve3D
	var best := -INF
	for pair in _routes:
		if pair.x!=index: continue
		var target := stops[pair.y].root.position
		var score := stops[index].root.position.direction_to(target).dot(heading)
		if score>best:
			best = score
			result = _routes[pair]
	return result


func _thread_at(p: Vector3) -> float:
	return _thread.get_closest_offset(p-Vector3.UP*4.2)


func paint(silk: Silk,t: float) -> void:
	if not _thread: return
	var p := _field.player.position
	var at := _thread_at(p)
	if p.distance_squared_to(_thread.sample_baked(at))>2500.: return
	var start := maxf(.0,at-7.)
	for j in 28:
		var u := start+fposmod(t*4.1+j*1.27,35.56)
		if u>_thread.get_baked_length(): continue
		var axis := _thread.sample_baked(u+.28)-_thread.sample_baked(u)
		var offset := Vector3(.52*sin(u*1.2),4.2+.41*cos(u*1.2),.38*cos(u*.82))
		silk._mark(_thread.sample_baked(u)+offset,axis,.069,Color(_ink.lerp(Art.PAPER,.38),.8))


func hint(p: Vector3) -> String:
	for a in sails:
		if a.hull.position.distance_squared_to(p)<49.: return "SAIL_HINT"
	for s in stops:
		if s.root.position.distance_squared_to(p)<64.: return "HIGHLAND_RACK_HINT"
	return ""


func drift(p: Vector3,v: Vector3,passenger: bool) -> Vector3:
	if _thread:
		var at := _thread_at(p)
		var target := _thread.sample_baked(at)+Vector3.UP*4.2
		if p.distance_squared_to(target)<49. and at<_thread.get_baked_length()-1.:
			if passenger: _note.call("INK_PASS")
			var next := _thread.sample_baked(at+4.)+Vector3.UP*4.2
			return (next-p).limit_length(4.)*1.91
	for a in sails:
		var tail := a.hull.to_global(Vector3(0,1.81,3.12))
		var gap := p.distance_squared_to(tail)
		if gap>26.: continue
		if passenger: _note.call("SAIL_ROAD")
		return v.lerp(a.velocity+(tail-p)*1.48,1.-smoothstep(9.,26.,gap))
	for s in stops:
		if s.locals.is_empty() or p.distance_squared_to(s.root.position)>900.: continue
		var q := s.root.to_local(p)
		var shaft := 1.-smoothstep(1.,7.,Vector2(q.x,q.z-6.).length())
		return v+Vector3.UP*shaft*(2.+s.growth*2.4)
	return v


func pass_time(hour: float) -> void:
	if hour-_clock>1.:
		_thread = null
		_skip(hour)
	for s in stops:
		if not s.locals.is_empty(): _harvest(s,hour)


func _skip(hour: float) -> void:
	var seconds := minf(3.,hour-_clock)*_seconds
	for a in sails:
		_fly(a,seconds,hour)
	for s in stops:
		if s.locals.is_empty(): continue
		for j in 4:
			s.rest[j] = .0
			s.shifts[j] += floori(seconds/24.)
		_tend(s,minf(seconds,1.),hour)
	_clock = hour


func advance(dt: float,hour: float) -> void:
	if _thread:
		_line_age -= maxf(dt,(hour-_clock)*_seconds)
		if _line_age<=.0 or _days.stitches.lines.all(func(line: Days.Looms.Stitches.Stroke) -> bool: return line.born!=_stroke):
			_thread = null
	if hour-_clock>.1: _skip(hour)
	_clock = hour
	_scan -= dt
	for a in sails:
		var air := _field.sample_at(a.hull.position+Vector3.UP*3.)
		var forward := -a.hull.basis.z
		var push := air.dot(forward)
		var speed := 5.4+push*.67-_field.climate.rainfall(a.hull.position)*1.7
		a.speed = move_toward(a.speed,clampf(speed,2.9,7.1),dt*2.)
		if a.docked and push>1.2: a.wait = maxf(.0,a.wait-dt*push*2.)
		_fly(a,dt,hour)
		if _scan<=.0 and a.hull.position.distance_squared_to(_field.player.position)<225.:
			var line := _days.stitches.nearest(a.hull.position+Vector3.UP*2.,4.)
			if line and line.born>a.signed_at:
				a.signed_at = line.born
				a.design = line.print_data.duplicate()
				_trade._porch._story._home._show(a.flag,a.design)
				if a.cargo: _trade.print_on(a.cargo,a.design,hour)
	for s in stops:
		if not s.locals.is_empty(): _tend(s,dt,hour)
		if _scan<=.0 and s.root.position.distance_squared_to(_field.player.position)<324.:
			_capture(s,hour)
	if _scan<=.0: _scan = .23


func snapshot() -> Dictionary:
	var ports := []
	var fleet := []
	for s in stops:
		var points := PackedVector3Array()
		for person in s.locals: points.append(person.position)
		ports.append([s.visits,s.design,s.signed_at,s.moisture,s.spores,s.growth,s.table.pantry,s.table.imports,s.table.served,s.table.soil,s.table.bloom,s.ties,s.shifts,s.destinations,s.rest,points,s.charge,s.friend,s.walks.duplicate(true),s.moving.duplicate()])
	for a in sails:
		var index := _trade.goods.find(a.cargo) if _cargo_valid(a) else -1
		fleet.append([a.leg,a.distance,a.wait,a.docked,index,a.speed,a.deliveries,a.design,a.signed_at])
	return {"ports":ports,"fleet":fleet,"clock":_clock}


func restore(data: Dictionary,hour: float) -> void:
	reset(hour)
	if data.is_empty(): return
	_clock = data.get("clock",hour)
	for i in stops.size():
		var s := stops[i]
		var row: Array = data.ports[i]
		s.visits = row[0]
		s.design = row[1]
		s.signed_at = row[2]
		_trade._porch._story._home._show(s.banner,s.design)
		if s.locals.is_empty(): continue
		s.moisture = row[3]
		s.spores = row[4]
		s.growth = row[5]
		s.table.pantry = row[6]
		s.table.imports = row[7]
		s.table.served = row[8]
		s.table.soil = row[9]
		s.table.bloom = row[10]
		s.ties = row[11]
		s.shifts = row[12]
		s.destinations = row[13]
		s.rest = row[14]
		s.charge = row[16]
		s.friend = row[17]
		for j in 4:
			if row.size()>19:
				s.locals[j].position = row[15][j]
				s.walks[j] = row[18][j]
				s.moving[j] = row[19][j]
			else:
				# Old positions could be inside the new beds or on the shelves.
				_walk(s,j,3,s.destinations[j])
		_days.tables._show(s.table)
	for i in sails.size():
		var a := sails[i]
		var row: Array = data.fleet[i]
		a.leg = row[0]
		_leg(a)
		a.distance = row[1]
		a.wait = row[2]
		a.docked = row[3]
		a.speed = row[5]
		a.deliveries = row[6]
		a.design = row[7]
		a.signed_at = row[8]
		_trade._porch._story._home._show(a.flag,a.design)
		_pose(a,.0)
		if row[4]>=0 and row[4]<_trade.goods.size():
			_attach(a,_trade.goods[row[4]])
