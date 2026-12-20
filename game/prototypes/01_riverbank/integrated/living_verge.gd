extends Node3D

const Art := preload("verge_art.gd")
const Paths := preload("footpaths.gd")
const Plants := preload("../lightweight_objects/riverbank_plants.gd")
const Pools := preload("shallows.gd")
const Pen := preload("wind_stitches.gd")
const Flight := preload("res://player/flight_player.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const BEADS := 72
const TIPS := 5
const FLOWERS := 3
signal impact(point: Vector3,water: bool,weight: float)

class Patch:
	var base: Vector3
	var roots := PackedVector3Array()
	var lean := Vector3.ZERO
	var rate := Vector3.ZERO
	var wet := .0
	var bloom := .0
	var pollen := .0
	var seed_head := .0
	var buried := .0
	var tip := Vector3.ZERO
	var petal := Vector3.ZERO
	var delay := .0
	var visits := 0

class Drop:
	var p: Vector3
	var velocity: Vector3
	var amount: float
	var age := .0

class Visitor:
	var body := Node3D.new()
	var wings: Array[MeshInstance3D] = []
	var velocity := Vector3.ZERO
	var rest := .0
	var target := 0
	var source := -1
	var phase := .0

var nectar: Callable
var patches: Array[Patch] = []
var insects: Array[Visitor] = []
var _amber: Mesh
var _azure: Mesh
var _blue: Visitor
var _blue_day := -1
var _guided := -1
var _noticed := false
var drops: Array[Drop] = []
var _flowers: MultiMesh
var _stems: MultiMesh
var _beads: MultiMesh
var _sparks: MultiMesh
var _wander := PackedVector3Array()
var _motion := PackedVector3Array()
var _touching: Dictionary[int,int] = {}
var _paths: Paths
var _plants: Plants
var _pools: Pools
var _field: Wind
var _pen: Pen
var _pilot: Flight
var _note: Callable
var _sow: Callable
var _last_flower: Dictionary[int,int] = {}
var _scan := .0
var _elapsed := .0
var _spark_dt := .0
var _elapsed_since_visit := .0


func _batch(mesh: Mesh,n: int) -> MultiMesh:
	var node := MultiMeshInstance3D.new()
	add_child(node)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 46.
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = n
	batch.visible_instance_count = 0
	node.multimesh = batch
	return batch


func setup(paths: Paths,plants: Plants,pools: Pools,pen: Pen,note: Callable,sow: Callable) -> void:
	_paths = paths
	_plants = plants
	_field = plants.field
	_pilot = _field.player as Flight
	_pools = pools
	_pen = pen
	_note = note
	_sow = sow
	var stones := PackedVector3Array()
	for side: int in [-1,1]:
		for j in 18:
			var z := -13.2+j*1.46+.39*sin(j*1.8+side)
			var x := paths.land.stream_x(z)+side*paths.land.width_at(z)
			var center := Vector2(x+side*(.27+.91*pow(sin(j*1.9),2.)),z)
			var patch := Patch.new()
			patch.base = paths.ground(center)
			for k in TIPS+FLOWERS:
				var p := center+Vector2.RIGHT.rotated(k*2.4+j)*(.16+.072*k)
				patch.roots.append(paths.ground(p))
			patches.append(patch)
			if j%4!=2:
				for k in 3:
					stones.append(paths.ground(Vector2(x+side*(.04+.18*cos(k*1.4)),z+.31*k)))
	Art.stones(self,stones)
	_stems = _batch(Art.plume(),patches.size()*TIPS)
	_flowers = _batch(Art.daisy(),patches.size()*FLOWERS)
	var glass := SphereMesh.new()
	glass.radial_segments = 7
	glass.rings = 3
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .11
	mat.metallic = .37
	mat.emission_enabled = true
	mat.emission = Color(.13,.18,.14)
	glass.material = mat
	_beads = _batch(glass,patches.size()+BEADS)
	var fleck := Art.Shape.new()
	fleck.oval(Vector3.ZERO,Vector3.ONE,Color.WHITE,0,4)
	var gleam := StandardMaterial3D.new()
	gleam.vertex_color_use_as_albedo = true
	gleam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gleam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sparks = _batch(fleck.finish(gleam),patches.size()*3)
	_wander.resize(patches.size()*3)
	_motion.resize(patches.size()*3)
	_amber = Art.wing()
	_azure = Art.wing(true)
	pen.completed.connect(_lead)
	for j in 6:
		var b := Visitor.new()
		insects.append(b)
		add_child(b.body)
		var body := Art.Shape.new()
		body.rod(Vector3.FORWARD*.046,Vector3.BACK*.065,.008,Color("382820"),.4)
		for side: int in [-1,1]:
			body.rod(Vector3.FORWARD*.04,Vector3(side*.035,.025,-.073),.0019,Art.STEM)
			var fin := MeshInstance3D.new()
			fin.mesh = _amber
			fin.scale.x = side
			b.body.add_child(fin)
			b.wings.append(fin)
		body.place(b.body)
	reset()


func reset() -> void:
	drops.clear()
	_blue_day = -1
	_blue = null
	_guided = -1
	_noticed = false
	_last_flower.clear()
	_touching.clear()
	_wander.fill(Vector3.ZERO)
	_motion.fill(Vector3.ZERO)
	_scan = .0
	_elapsed = .0
	_spark_dt = .0
	_elapsed_since_visit = .0
	for batch in [_beads,_stems,_flowers,_sparks]: batch.visible_instance_count = 0
	for j in patches.size():
		var h := patches[j]
		h.lean = Vector3.ZERO
		h.rate = Vector3.ZERO
		h.tip = h.base+Vector3.UP*.87
		h.petal = h.base+Vector3.UP*.48
		h.delay = .0
		h.wet = .24+.23*cos(j*2.4)
		h.bloom = .61+.33*sin(j*1.7)
		h.pollen = .0
		h.seed_head = .0
		h.buried = .0
		h.visits = 0
	for j in insects.size():
		var b := insects[j]
		for wing in b.wings: wing.mesh = _amber
		b.target = (9+j*7)%patches.size()
		b.source = -1
		b.rest = .0
		b.velocity = Vector3.ZERO
		b.phase = j*2.39
		b.body.position = patches[b.target].base+Vector3.UP*1.24
		b.body.visible = false


func season(hour: float) -> void:
	var sky := _field.climate
	# A three-hour step uses nearby donor blooms when no live visits were simulated.
	var skipped := not visible or _elapsed_since_visit<1.
	_elapsed_since_visit = .0
	var daylight := fposmod(hour,24.)
	var drift := PackedFloat32Array()
	drift.resize(patches.size())
	if skipped and daylight>6. and daylight<18. and sky.season.w<.67:
		for b in insects:
			var from := patches[b.target]
			if sky.rainfall(from.base)>.51: continue
			b.body.position = from.petal
			b.phase = fposmod(hour*.37+b.phase,TAU)
			_seek(b)
			var into := patches[b.target]
			b.body.position = into.petal
			b.velocity = Vector3.ZERO
			b.rest = .7
			if from.bloom>.48 and into.bloom>.32:
				drift[b.target] += .19
				into.visits = mini(24,into.visits+1)
	for j in patches.size():
		var h := patches[j]
		h.pollen = minf(1.,h.pollen+drift[j])
		var air := sky.sample(h.base)
		var local := sky.growing_season(h.base,hour)
		var frost := maxf(sky.cold(air.x),local.w)
		h.seed_head = clampf(h.seed_head+local.y*(.027+.14*h.pollen)*h.bloom+.051*local.z*h.bloom-.16*frost,.0,1.)
		if h.buried>.0 and local.x>.47 and h.wet>.17:
			var sprouting := minf(.12,h.buried)
			h.bloom = minf(1.,h.bloom+sprouting)
			h.buried -= sprouting
		var dawn := 1.-smoothstep(.0,3.8,absf(fposmod(hour,24.)-6.))
		h.wet = clampf(h.wet+.38*dawn+.48*sky.rainfall(h.base)+air.w*.085-.17*sky.sun-.047,.0,1.)
		h.bloom = clampf(h.bloom+.14*h.wet+.16*h.pollen+.09*local.x-.058-.13*local.z-.31*frost,.08,1.)
		if h.bloom>.54 and h.wet>.21 and h.pollen>.33 and frost<.4:
			var inland := signf(h.base.x-_paths.land.stream_x(h.base.z))
			var offset := Vector2(inland*(.8+h.visits*.07),.58*sin(j+hour))
			var site := _paths.ground(Vector2(h.base.x,h.base.z)+offset)
			if _sow.call(site,0,1):
				h.pollen -= .31
				h.wet -= .11
				if site.distance_squared_to(_pilot.position)<64.: _note.call("VERGE_BLOOM")
		h.pollen *= .94


func _release(h: Patch,v: Vector3) -> void:
	if drops.size()>=BEADS: return
	var d := Drop.new()
	d.p = h.tip
	d.velocity = v.limit_length(5.)*.58+Vector3.UP*.26
	d.amount = minf(h.wet,.15)
	h.wet -= d.amount
	h.delay = .38
	drops.append(d)


func _fall(dt: float) -> void:
	for j in range(drops.size()-1,-1,-1):
		var d := drops[j]
		d.age += dt
		d.velocity += (_field.sample_at(d.p).limit_length(4.)*.63-Vector3.UP*7.6)*dt
		d.p += d.velocity*dt
		var caught := false
		for flow in _field.currents:
			if flow.releasing or not flow.breath.alive or flow.center.distance_squared_to(d.p)>.32: continue
			var sip := minf(d.amount,1.-flow.breath.water)
			flow.breath.water += sip
			d.amount -= sip
			if sip>.01: flow.breath.wake = .76
			if d.amount<.001:
				caught = true
				_note.call("CATCH_DEW")
				break
		if caught or d.age>2.:
			drops.remove_at(j)
			continue
		var floor_p := _paths.ground(Vector2(d.p.x,d.p.z))
		var river := _paths.land.water_distance(d.p)<.0
		if d.p.y>(.02 if river else floor_p.y): continue
		if river:
			_pools._ring(d.p,.24+d.amount)
		else:
			_plants.water_soil(floor_p)
		impact.emit(d.p,river,d.amount)
		drops.remove_at(j)


func _visitor(day: int) -> void:
	if day==_blue_day: return
	if _blue:
		for wing in _blue.wings: wing.mesh = _amber
	_blue_day = day
	_guided = -1
	_blue = null
	# A visitor may be absent for a whole day, including after a reload.
	var slot := hash(Vector2i(day,191))%(insects.size()*2)
	if slot>=insects.size(): return
	_blue = insects[slot]
	for wing in _blue.wings: wing.mesh = _azure


func watching_blue(eye: Vector3) -> bool:
	return _blue!=null and _blue.body.is_visible_in_tree() and _blue.rest>.0 and eye.distance_squared_to(_blue.body.position)<12.25


func _lead(line: Pen.Stroke) -> void:
	if not _blue or not _blue.body.is_visible_in_tree() or line.points.size()<2: return
	if _blue.rest<=.0 and _blue.source<0: return
	if line.points[0].distance_squared_to(_blue.body.position)>2.25: return
	var end := line.points[-1]
	var best := 1.44
	var destination := -1
	for j in patches.size():
		var h := patches[j]
		if j==_blue.target or h.bloom<.38 or h.petal.distance_squared_to(_blue.body.position)>49.: continue
		var gap := end.distance_squared_to(h.petal)
		if gap<best:
			best = gap
			destination = j
	if destination<0 or _field.climate.rainfall(patches[destination].petal)>.42: return
	if _blue.rest>.0: _blue.source = _blue.target
	_blue.rest = .0
	_blue.target = destination
	_guided = destination


func _seek(b: Visitor) -> void:
	if b==_blue: _guided = -1
	var next := b.target
	var best := INF
	for j in patches.size():
		if j==b.target: continue
		var h := patches[j]
		var distance := b.body.position.distance_to(h.petal)
		var score := distance*(1.08+.36*cos(b.phase+j*2.4))+.46*h.visits-3.2*h.bloom
		if j==b.source: score += 3.2
		if nectar.is_valid(): score -= float(nectar.call(h.petal))*3.7
		if score<best:
			best = score
			next = j
	b.source = b.target
	b.target = next


func _visit(b: Visitor,dt: float,t: float,check: bool) -> void:
	var p := b.body.position
	var h := patches[b.target]
	if b==_blue and check and not _noticed and p.distance_squared_to(_pilot.position)<16.:
		_noticed = true
		_note.call("BLUE_VISITOR")
	var gust := _field.sample_at(p)
	var drift := gust.limit_length(3.)
	var target := h.petal+Vector3.UP*.026
	var gap := target.distance_to(p)
	b.phase += dt*(6. if b.rest>.0 else 35.)
	if b.rest>.0:
		b.rest -= dt
		b.body.position = target
		if b.rest<=.0 or gust.length()>2.1:
			b.rest = .0
			_seek(b)
			b.velocity = Vector3.UP*.83+drift*.53
			_field.emit_gust(p,Vector3.DOWN+drift*.3,.45,.32)
	elif gap<.12 and gust.length()<2.1:
		b.rest = 1.5+1.2*sin(t+b.phase)
		b.velocity = Vector3.ZERO
		h.visits = mini(h.visits+1,24)
		if b==_blue and _guided==b.target:
			_guided = -1
			if b.source>=0 and b.source!=b.target: _note.call("BLUE_CROSSING")
		if b.source>=0 and b.source!=b.target:
			h.pollen = minf(1.,h.pollen+.21)
			h.bloom = minf(1.,h.bloom+.03)
	else:
		var turn := Vector3(.26*cos(t*2.+b.target),.48+.26*sin(t*3.+b.target),.21*sin(t*1.9))
		var course := (target-p)*2.7+(turn+drift*.48)*smoothstep(.08,.68,gap)
		if check:
			var line := _pen.nearest(p,1.24)
			if line: b.velocity += (line.points[-1]-p).limit_length(.39)
		b.velocity = b.velocity.lerp(course.limit_length(1.63),1.-exp(-dt*6.))
		b.body.position += b.velocity*dt
		var here := b.body.position
		var terrain := _paths.ground(Vector2(here.x,here.z))
		b.body.position.y = maxf(here.y,maxf(.0,terrain.y)+.084)
		if b.velocity.slide(Vector3.UP).length_squared()>.025:
			b.body.rotation.y = lerp_angle(b.body.rotation.y,atan2(-b.velocity.x,-b.velocity.z),minf(1.,dt*6.))
	var beat := .35+.79*sin(b.phase) if b.rest<=.0 else 1.04+.18*sin(b.phase)
	b.wings[0].rotation.z = -beat
	b.wings[1].rotation.z = beat


func _bead(p: Vector3,diameter: float,i: int) -> void:
	_beads.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*diameter),p))
	_beads.set_instance_color(i,Color("d9f7ed"))


func _glimmers(h: Patch,j: int,dt: float,t: float,eye: Vector3,wind: Vector3,n: int) -> int:
	if h.base.distance_squared_to(eye)>169.: return n
	var dusk := 1.-smoothstep(.0,.22,_field.climate.sun)
	var lamp := clampf(.23*h.visits+h.pollen,.0,1.)*h.wet*(1.-_field.climate.frost)
	for k in 3:
		var id := j*3+k
		var phase := t*(.68+.047*k)+id*2.4
		var target := Vector3(.46*cos(phase),.34+.22*sin(1.37*phase),.53*sin(phase))
		_motion[id] += ((target-_wander[id])*2.2-_motion[id]*1.97+wind.limit_length(3.)*.56)*dt
		_wander[id] += _motion[id]*dt
		var p := h.petal+_wander[id]
		var blink := smoothstep(.28,.91,sin(phase*2.4+.47*sin(phase*3.)))
		var lit := lerpf(.46*h.bloom*(.31+.69*blink),blink*lamp,dusk)
		lit *= smoothstep(.21,.76,p.distance_to(eye))
		if lit<.034: continue
		var tint := Color("ffedba").lerp(Color("e3ff71"),dusk)
		var r := .005+.009*lit
		_sparks.set_instance_transform(n,Transform3D(Basis.IDENTITY.scaled(Vector3(r,r*1.3,r)),p))
		_sparks.set_instance_color(n,Color(tint,lit))
		n += 1
	return n


func advance(delta: float) -> void:
	_elapsed += delta
	if _elapsed<.031: return
	var dt := minf(_elapsed,.066)
	_elapsed = .0
	var viewer := get_viewport().get_camera_3d()
	var eye := viewer.global_position if viewer else _pilot.position
	visible = eye.length_squared()<2500.
	if not visible and drops.is_empty(): return
	var t := _field.elapsed
	_scan -= dt
	var check := _scan<=.0
	if check:
		_scan = .19
		_touching.clear()
		if _last_flower.size()>48: _last_flower.clear()
	var beads := 0
	var sparks := 0
	_spark_dt += dt
	var relight := _spark_dt>=.062
	if visible: _elapsed_since_visit += dt
	var season := _field.climate.season
	var day := _field.climate.sun>.09 and season.w<.67 and _field.climate.shower<.64
	for j in patches.size():
		var h := patches[j]
		var wind := _field.sample_at(h.tip)
		var power := wind.length()
		if relight: sparks = _glimmers(h,j,minf(.1,_spark_dt),t,eye,wind,sparks)
		var aim := Vector3.UP.cross(wind).limit_length(5.)*.165
		aim.z += .064*sin(t*1.53+j*2.4)+h.wet*.104
		# Part the stand around the passing wind and let its spring bring it back.
		var offset := h.base-_pilot.global_position
		if offset.length_squared()<2.56 and not _pilot.listening:
			var radial := offset.slide(Vector3.UP)
			var pressure := (1.-smoothstep(.19,1.23,radial.length()))*(1.-smoothstep(.74,1.47,absf(offset.y)))
			aim += Vector3.UP.cross(radial.normalized())*pressure*1.17
		h.rate += ((aim-h.lean)*52.-h.rate*8.6)*dt
		h.lean += h.rate*dt
		var frame := Basis.from_euler(h.lean)
		var tint := Color.WHITE.lerp(Color("eea36a"),season.z*.54).lerp(Color("d1e6ff"),season.w*.76)
		for k in TIPS:
			var id := j*TIPS+k
			var tall := (.64+.37*sin(j*5.+k*2.4))*(1.-.39*season.w)
			var pose := frame*Basis(Vector3.UP,k*2.4+j)
			var stalk := Transform3D(pose.scaled_local(Vector3.ONE*tall),h.roots[k])
			_stems.set_instance_transform(id,stalk)
			_stems.set_instance_color(id,tint)
			if k==0: h.tip = stalk*Vector3(.24,.86,0)
		for k in FLOWERS:
			var pose := frame*Basis(Vector3.UP,k*2.4+j)*Basis(Vector3.RIGHT,.43*sin(j+k))
			var size := (.29+.86*h.bloom+.09*cos(k*4.))*(1.-season.w*.92)*(1.-season.z*.56)
			var stalk := Transform3D(pose.scaled_local(Vector3.ONE*size),h.roots[TIPS+k])
			_flowers.set_instance_transform(j*FLOWERS+k,stalk)
			_flowers.set_instance_color(j*FLOWERS+k,tint)
			if k==0: h.petal = stalk*Vector3.UP*.48
		h.delay = maxf(.0,h.delay-dt)
		if check:
			h.wet = minf(1.,h.wet+_field.climate.rainfall(h.base)*.029)
			for flow in _field.currents:
				if not flow.breath.alive or flow.releasing or flow.center.distance_squared_to(h.petal)>1.21: continue
				var id := flow.breath.identity
				if _touching.has(id): continue
				_touching[id] = j
				if _last_flower.get(id,-1)==j: continue
				if flow.breath.water>.16 and h.wet<.51:
					var drip := minf(.09,flow.breath.water)
					flow.breath.water -= drip
					h.wet += drip
				if flow.breath.pollen>=0:
					h.pollen = minf(1.,h.pollen+.17)
					flow.breath.pollen = -1
				elif h.bloom>.66: flow.breath.pollen = j%4
				_last_flower[id] = j
		var gap := _pilot.global_position-h.tip
		if gap.length_squared()<.39 and not _pilot.listening:
			var touch := (1.-smoothstep(.06,.62,gap.length()))*smoothstep(.16,3.,_pilot.velocity.length())
			if touch>_pilot.brush_drag:
				_pilot.brush_drag = touch*(1.-.24*season.w+.12*h.wet)
				_pilot.touch_roll = .064*touch*clampf(gap.dot(_pilot.camera.global_basis.x)*4.,-1.,1.)
			h.rate += Vector3.UP.cross(_pilot.velocity.limit_length(5.))*touch*dt*2.4
			if touch>.53 and h.wet>.085 and h.delay<=.0: _release(h,_pilot.velocity)
		if power>1.56 and h.wet>.085 and h.delay<=.0 and season.w<.55: _release(h,wind)
		if h.wet>.08:
			_bead(h.tip,.019+.039*h.wet,beads)
			beads += 1
	if check: _visitor(floori(_field.climate.clock/24.))
	for b in insects:
		b.body.visible = day and (b!=_blue or _field.climate.sun>.31 and _field.climate.shower<.32)
		if b.body.visible: _visit(b,dt,t,check)
	_fall(dt)
	for d in drops:
		_bead(d.p,.023+.094*d.amount,beads)
		beads += 1
	if relight:
		_sparks.visible_instance_count = sparks
		_spark_dt = .0
	_beads.visible_instance_count = beads
	_flowers.visible_instance_count = _flowers.instance_count
	_stems.visible_instance_count = _stems.instance_count


func snapshot() -> Array:
	var rows := []
	for h in patches: rows.append([Vector4(h.wet,h.pollen,h.bloom,h.visits),h.seed_head,h.buried])
	return rows


func restore(rows: Array) -> void:
	reset()
	for j in mini(rows.size(),patches.size()):
		var v: Vector4 = rows[j][0] if rows[j] is Array else rows[j]
		patches[j].wet = v.x
		patches[j].pollen = v.y
		patches[j].bloom = v.z
		patches[j].visits = floori(v.w)
		patches[j].seed_head = rows[j][1] if rows[j] is Array else .0
		if rows[j] is Array and rows[j].size()>2: patches[j].buried = rows[j][2]
