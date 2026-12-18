extends Node3D

const Days := preload("days_out.gd")
const Homes := preload("home_life.gd")
const Habits := preload("household_habits.gd")
const Art := preload("trail_art.gd")
const Meshes := preload("herb_art.gd")
const Pen := preload("wind_stitches.gd")
const Sound := preload("close_sounds.gd")
const STEP := .53
const LIMIT := 48
const Carry := preload("res://systems/interaction/carry_path.gd")
const COLOURS := [Color("eaba55"),Color("ba673a"),Color("97ae52"),Color("d98943"),Color("d55c36")]
enum Ink { BOOT, TYRE, LEAF, PATCH, CORD, AIR }

class Traveller:
	var fray := .0
	var patches := PackedInt32Array()
	var keeps := -1
	var in_hand := false
	var origin := -1
	var picked := -48.
	var sewn := -48.
	var followed := -48.
	var looking_for := -1

	func pack() -> Array:
		return [fray,patches,keeps,origin,picked,sewn,followed,looking_for,in_hand]

	func unpack(row: Array) -> void:
		fray = row[0]
		patches = row[1]
		keeps = row[2]
		origin = row[3]
		picked = row[4]
		sewn = row[5]
		if row.size()>7:
			followed = row[6]
			looking_for = row[7]
		in_hand = row.size()>8 and row[8]

class Loose:
	var p: Vector3
	var v: Vector3
	var age := .0
	var kind: int
	var route: int
	var fertile := false
	var keeper := -1

var days: Days
var habits: Habits
var sow: Callable
var walkers: Array[Traveller] = []
var garlands: Dictionary[Homes.Room,PackedInt32Array] = {}
var loose: Array[Loose] = []
var _offset := PackedInt32Array()
var _centers := PackedVector3Array()
var _cuts := PackedInt32Array()
var _route := PackedInt32Array()
var _side := PackedVector3Array()
var _wear := PackedFloat32Array()
var _stamp := PackedFloat32Array()
var _wash := PackedFloat32Array()
var _print := PackedInt32Array()
var _bare := PackedFloat32Array()
var _mesh: Array[MultiMesh] = []
var _fixed_leaves := 0
var _count := PackedInt32Array()
var _map := Image.create(800,800,false,Image.FORMAT_R8)
var _texture: ImageTexture
var _dirty := false
var _unpin := .0
var _delay := .0
var _rustle := .0
var _paint := .0
var _hour := .0
var _weather := .0
var _eye: Vector3
var _near := PackedInt32Array()
var _anchor := Vector3.INF
var _step := .0
var lifted := 0
var stitched := 0
var hung := 0
var caught := 0
var rooted := 0
var steps := 0
var followed := 0
var met := 0


func setup(outings: Days,manners: Habits,plant: Callable) -> void:
	days = outings
	habits = manners
	sow = plant
	var lanes: Array[Curve3D] = days.paths.tracks.duplicate()
	for link in days.paths.passes: lanes.append(link.lane)
	for route in lanes.size():
		_offset.append(_centers.size())
		var lane: Curve3D = lanes[route]
		for j in floori(lane.get_baked_length()/STEP):
			var p := lane.sample_baked(j*STEP)
			var q := lane.sample_baked((j+1)*STEP)
			_centers.append((p+q)*.5)
			_side.append((q-p).cross(Vector3.UP).normalized())
			_route.append(route)
			if j%18==0: _cuts.append(_centers.size()-1)
	_offset.append(_centers.size())
	_cuts.append(_centers.size())
	_texture = ImageTexture.create_from_image(_map)
	var material := days.paths.land.terrain.material_override as ShaderMaterial
	material.set_shader_parameter("traffic_wear",_texture)
	var leaf := Art.leaf()
	_mesh.append(Meshes.batch(self,Art.tread(false),320))
	_mesh.append(Meshes.batch(self,Art.tread(true),320))
	_mesh.append(Meshes.batch(self,leaf,400))
	_mesh.append(Meshes.batch(self,Art.patch(),160))
	_mesh.append(Meshes.batch(self,Art.cord(),48))
	_mesh.append(Meshes.batch(self,leaf,LIMIT))
	_count.resize(_mesh.size())
	days.travelled.connect(_walk)
	days.flower_visit.connect(_visit)
	days.encounter.connect(_reunion)
	days.stitches.completed.connect(_drawn)


func reset(hour: float) -> void:
	_hour = hour
	_weather = hour
	walkers.clear()
	loose.clear()
	garlands.clear()
	for a in days.people:
		a.footing = 1.
		walkers.append(Traveller.new())
	for room in days.hearths.rooms: garlands[room] = PackedInt32Array()
	for values: PackedFloat32Array in [_wear,_stamp,_bare,_wash]:
		values.resize(_centers.size())
		values.fill(.0)
	_print.resize(_centers.size())
	_print.fill(0)
	for mesh in _mesh: mesh.visible_instance_count = 0
	_count.fill(0)
	_delay = .0
	_unpin = .0
	_paint = .0
	_step = .0
	_rustle = .0
	_anchor = Vector3.INF
	_near.clear()
	_dirty = true
	_fixed_leaves = 0
	lifted = 0
	stitched = 0
	hung = 0
	caught = 0
	rooted = 0
	steps = 0
	followed = 0
	met = 0


func _walk(a: Days.Local,old: float,hour: float,rain: float) -> void:
	var route := days.paths.tracks.size()+a.link if a.crossing else a.route
	var first := _offset[route]
	var end := _offset[route+1]
	var h := walkers[a.id]
	var riding := a.action==Days.Hobby.RIDE
	h.fray = minf(1.,h.fray+absf(a.at-old)*(.00034 if riding else .00069)*(1.+.68*rain))
	if first==end or a.crossing and a.link==days.paths.footbridge:
		a.footing = 1.
		return
	var start := first+floori(old/STEP)
	var finish := first+floori(a.at/STEP)
	var sign_step := 1 if finish>start else -1
	for j in range(start,finish,sign_step):
		var i := j if sign_step>0 else j-1
		if i<first or i>=end: continue
		if _print[i]!=0 and not a.crossing and a.action==Days.Hobby.WALK and not a.returning and hour-h.followed>4.:
			_read(a,i,first,end,hour)
		steps += 1
		_wear[i] = minf(1.,_wear[i]+(.13 if riding else .084)+.06*rain)
		_stamp[i] = hour
		_wash[i] = rain*.36
		_print[i] = (a.id+1+(128 if riding else 0))*sign_step
		_dirty = true
		a.footing = 1.+_wear[i]*(.052-.21*rain)
		if riding or a.package or h.keeps>=0 or hour-h.picked<6. or a.rhythm.curiosity<.36: continue
		if _available(i,hour) and (i+a.id*7+floori(hour/24.))%17==0:
			_collect(a,_tone(i),route,hour)
			_bare[i] = hour+14.
			if a.body.visible:
				a.glance = _centers[i]
				a.pause = maxf(a.pause,.64)


# Follow only the visible trail. It can lead to an empty bench or end in rain.
func _read(a: Days.Local,i: int,first: int,end: int,hour: float) -> void:
	if a.social.partner>=0 or a.social.quiet_until>hour or a.package or a.homeward: return
	if a.lonely<.24 or a.tired>.79 or a.hunger>.75 or days._bedtime(a): return
	var mark := _print[i]
	var id := (absi(mark)-1)%128
	if id==a.id or hour-_stamp[i]+_wash[i]>1.22: return
	if a.room!=days.people[id].room and a.social.feeling(id,hour)<.23: return
	var direction := signi(mark)
	var last := i
	for j in range(1,34):
		var next := i+direction*j
		if next<first or next>=end or _print[next]!=mark: break
		if hour-_stamp[next]+_wash[next]>1.22: break
		last = next
	if absi(last-i)<6: return
	var h := walkers[a.id]
	h.followed = hour
	h.looking_for = id
	followed += 1
	a.friend_place = (last-first+.5)*STEP
	a.returning = true
	a.direction = direction
	a.stop = maxf(a.stop,hour+.36)
	a.glance = _centers[last]
	a.pause = .57+.68*a.rhythm.curiosity
	habits._hand(a,Habits.Gesture.EXAMINE,a.pause)


func _reunion(a: Days.Local,b: Days.Local,hour: float) -> void:
	for person: Days.Local in [a,b]:
		var h := walkers[person.id]
		var friend := b if person==a else a
		if h.looking_for!=friend.id or hour-h.followed>.57: continue
		h.looking_for = -1
		met += 1
		habits._bond(person,friend,hour,Days.Moment.REUNION,.074)
		habits._hand(person,Habits.Gesture.WAVE)


func _collect(a: Days.Local,kind: int,route: int,hour: float) -> void:
	var h := walkers[a.id]
	h.keeps = kind
	h.origin = route
	h.picked = hour
	caught += 1
	habits._hand(a,Habits.Gesture.EXAMINE,1.36)
	h.in_hand = a.body.visible and not a.indoors and a.rhythm.task==Habits.Gesture.EXAMINE and a.rhythm.gesture>1.3 and not a.gear.basket.visible


func _visit(a: Days.Local,r: Homes.Room,hour: float) -> void:
	if a.heading_out or days._bedtime(a): return
	var h := walkers[a.id]
	var friend := a
	for id in r.company:
		var b := days.people[id]
		if id==a.id or b.heading_out or days._bedtime(b) or b.social.quiet_until>hour: continue
		if b.favourite==Days.Hobby.SEW or b.rhythm.care>.48:
			friend = b
			break
	if h.keeps>=0:
		var row := garlands[r]
		if row.size()==7:
			row.remove_at(0)
			r.soil = minf(3.,r.soil+.08)
		row.append(h.keeps+8*(a.id+1))
		h.keeps = -1
		h.in_hand = false
		hung += 1
		if friend!=a:
			habits._bond(a,friend,hour,Days.Moment.HERBARIUM,.073 if h.origin==r.route else .13)
		habits._hand(a,Habits.Gesture.FOLD)
		return
	if h.fray<.56 or hour-h.sewn<27.: return
	if a==friend and h.fray<.93 and a.favourite!=Days.Hobby.SEW: return
	var dye := friend.id
	if h.patches.size()==3: h.patches.remove_at(0)
	h.patches.append(dye)
	h.sewn = hour
	h.fray = .0
	stitched += 1
	if friend!=a:
		habits._bond(a,friend,hour,Days.Moment.MEND,.17)
		a.thank = friend.id
		a.tired *= .82
	habits._hand(friend,Habits.Gesture.FOLD,3.2)
	if a.body.visible and habits._near(a.body.position):
		habits.sound.hit(a.body.position+Vector3.UP,Sound.Kind.CLOTH,.23)


func _available(i: int,hour: float) -> bool:
	return _bare[i]<=hour and _route[i]!=days.paths.tracks.size()+days.paths.footbridge and (i%4==1 or i%9==0 or i%13==2)


func _tone(i: int) -> int:
	return posmod(i*29+floori(_hour/24.)+_route[i],COLOURS.size())


func _edge(i: int) -> Vector3:
	return _centers[i]+_side[i]*sin(i*45.71)*(.92-.31*_wear[i])


func _ground(p: Vector3) -> Vector3:
	return days.paths.ground(Vector2(p.x,p.z))


func _drawn(stroke: Pen.Stroke) -> void:
	for point in stroke.points:
		if loose.size()>=LIMIT: return
		for i in _near:
			if not _available(i,_hour) or point.distance_squared_to(_centers[i])>2.9: continue
			var p := _ground(_edge(i))
			if p.distance_squared_to(point)<1.81:
				_lift(i,p,Vector3.UP*1.53)


func _lift(i: int,p: Vector3,air: Vector3) -> void:
	if loose.size()>=LIMIT: return
	var f := Loose.new()
	f.p = p+Vector3.UP*.073
	f.v = air.limit_length(4.)+Vector3.UP*.84
	f.kind = _tone(i)
	f.route = _route[i]
	f.fertile = i%5==1
	loose.append(f)
	_bare[i] = _hour+12.+.74*(i%11)
	lifted += 1
	if _rustle<=.0 and p.distance_squared_to(_eye)<81.:
		habits.sound.hit(p,Sound.Kind.LEAF,.51)
		_rustle = .26

func _settle(f: Loose) -> void:
	for r in days.hearths.rooms:
		if f.p.distance_squared_to(r.root.global_position)>21.: continue
		var local := r.root.to_local(f.p)
		if absf(local.x)<r.width and absf(local.z)<2.16:
			r.soil = minf(3.,r.soil+.08)
			if r.seed>=0: r.sprout = minf(1.,r.sprout+.03)
			return
	var p := _ground(f.p)
	if days.paths.land.water_distance(p)<.0: return
	if f.fertile and bool(sow.call(p,0,2)):
		rooted += 1
	else:
		days.gardens.decay(p,.0)


func _fly(f: Loose,dt: float) -> bool:
	f.age += dt
	var gust := days._wind.disturbance(f.p)
	var flow := days._wind.sample_at(f.p)*.56+gust*.69
	flow.y += .26*sin(4.*f.age+f.kind)-.47
	if f.age<8.: flow = days.stitches.drift(f.p,flow,false)
	f.v = f.v.lerp(flow.limit_length(7.),1.-exp(-dt*3.4))
	var next := f.p+f.v*dt
	if Days.Paths.Valley.outside(next): return false
	var ray := PhysicsRayQueryParameters3D.create(f.p,next,Carry.WORLD_MASK)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		var normal: Vector3 = hit.normal
		next = hit.position+normal*.019
		f.v = f.v.slide(normal)
		if normal.y>.59 and f.age>.44:
			f.p = next
			_settle(f)
			return false
	var floor_p := _ground(next)
	if next.y<floor_p.y+.04 and f.age<.44:
		next.y = floor_p.y+.04
		f.v.y = .68
	f.p = next
	if f.age>.36:
		for a in days.people:
			if a.package or a.hook or a.heading_out or a.id==f.keeper or a.action==Days.Hobby.RIDE: continue
			if a.body.position.distance_squared_to(next)>4.5: continue
			if walkers[a.id].keeps>=0 or a.social.quiet_until>_hour or days._bedtime(a): continue
			if (a.body.position+Vector3.UP*1.19).distance_squared_to(next)>1.16: continue
			ray.from = next
			ray.to = a.body.position+Vector3.UP*1.19
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
			_collect(a,f.kind,f.route,_hour)
			if f.keeper>=0:
				a.social.remember(f.keeper,Days.Moment.HERBARIUM,a.route,_hour,.14)
				a.rhythm.remember(f.keeper,_hour)
			a.glance = next
			a.pause = maxf(a.pause,1.47)
			return false
	if next.y<=floor_p.y+.023 or f.age>13.:
		_settle(f)
		return false
	return true


func _put(k: int,p: Vector3,basis: Basis,tint: Color) -> void:
	var n := _count[k]
	var mesh := _mesh[k]
	if n>=mesh.instance_count: return
	mesh.set_instance_transform(n,Transform3D(basis,p))
	mesh.set_instance_color(n,tint)
	_count[k] += 1


func _floor_frame(p: Vector3,forward: Vector3) -> Basis:
	var axis := forward.normalized()
	var side := axis.cross(Vector3.UP)
	var normal := (_ground(p+side*.09)-p).cross(_ground(p+axis*.09)-p).normalized()
	if normal.y<.1: normal = Vector3.UP
	return Basis.looking_at(axis.slide(normal).normalized(),normal)


func _road(i: int) -> void:
	var side := _side[i]
	var ahead := Vector3.UP.cross(side)
	var age := _hour-_stamp[i]+_wash[i]
	var mark := absi(_print[i])
	if mark>0 and age<8.:
		var tyre := mark>128
		var id := (mark-1)%128
		var offset := .31 if id%2 else -.31
		var toe := 1. if i%2 else -1.
		if not tyre: offset += toe*.102
		var p := _ground(_centers[i]+side*offset)
		var frame := _floor_frame(p,ahead*signi(_print[i]))
		var life := 6.7 if tyre else 4.9
		if age<life:
			var dye := Color("392a21").lerp(Color("966f41"),smoothstep(.0,life,age))
			if not tyre: frame = frame*Basis(Vector3.UP,.133*toe)
			var scuff := days._wind.disturbance(p+Vector3.UP*.13)
			if scuff.length_squared()>2.25:
				_wash[i] += .18
				if _rustle<=.0 and p.distance_squared_to(_eye)<49.:
					habits.sound.hit(p,Sound.Kind.EARTH,.16)
					_rustle = .38
			_put(Ink.TYRE if tyre else Ink.BOOT,p+Vector3.UP*.017,frame,dye)
	if not _available(i,_hour): return
	var edge := _ground(_edge(i))
	var push := days._wind.disturbance(edge+Vector3.UP*.17)
	if push.length_squared()>1.05 and loose.size()<LIMIT:
		_lift(i,edge,push)
		return
	var frame := _floor_frame(edge,ahead)*Basis(Vector3.UP,2.31*i)
	_put(Ink.LEAF,edge+Vector3.UP*.016,frame,COLOURS[_tone(i)])
	if i%3==0:
		_put(Ink.LEAF,edge+frame.x*.097+Vector3.UP*.038,frame*Basis(Vector3.UP,2.3),COLOURS[_tone(i+1)])


func _nearby() -> void:
	if _anchor.distance_squared_to(_eye)<6.25: return
	_anchor = _eye
	_near.clear()
	for b in _cuts.size()-1:
		if _eye.distance_squared_to(_centers[_cuts[b]])>1089.: continue
		for i in range(_cuts[b],_cuts[b+1]):
			if _eye.distance_squared_to(_centers[i])<441.: _near.append(i)


func _homes() -> void:
	for r in days.hearths.rooms:
		if _eye.distance_squared_to(r.root.global_position)>361.: continue
		var keeps := garlands[r]
		if keeps.is_empty(): continue
		var start := r.root.to_global(Vector3(r.width-.093,1.74,.58))
		var frame := r.root.global_basis
		_put(Ink.CORD,start,frame,Color.WHITE)
		var released := -1
		for j in keeps.size():
			var u := (j+.5)/7.
			var peg := start+frame*Vector3(-.026,-.068*sin(u*PI),u-.5)
			var maker := days.people[keeps[j]/8-1]
			var colour: Color = COLOURS[keeps[j]%8].lerp(maker.colour,.22)
			var swing := r.stir*.46*sin(days._wind.elapsed*3.+j)
			var turn := Basis(-frame.z,-frame.x,frame.y)*Basis(Vector3.RIGHT,swing+.11*sin(j*11.))
			var center := peg-turn.z*.097
			if _unpin<=.0 and loose.size()<LIMIT and _eye.distance_squared_to(start)<36.:
				var air := days._wind.disturbance(center)
				if air.length_squared()>4.:
					var f := Loose.new()
					f.p = center-frame.x*.08
					f.v = air.slide(frame.x).limit_length(3.)-frame.x*1.69
					f.kind = keeps[j]%8
					f.route = r.route
					f.keeper = maker.id
					loose.append(f)
					released = j
					lifted += 1
					_unpin = .56
					habits.sound.hit(center,Sound.Kind.LEAF,.45)
					continue
			_put(Ink.LEAF,center,turn,colour)
		if released>=0: keeps.remove_at(released)


# A leaf can still leave an open palm. Once pinned, it travels home.
func _palm(a: Days.Local,h: Traveller,pin: Vector3) -> Vector3:
	var left := a.rhythm.gesture
	if left<=.0 or a.rhythm.task!=Habits.Gesture.EXAMINE or a.package or a.gear.basket.visible or a.indoors:
		h.in_hand = false
		return pin
	var hand := a.body.forearms[0].to_global(Vector3(0,-.36,-.033))
	var grasp := smoothstep(.0,.36,left)
	var pos := pin.lerp(hand,grasp)
	if left>.36 and left<1.1 and loose.size()<LIMIT:
		var breeze := days._wind.disturbance(pos)
		if breeze.length()>1.45+a.rhythm.care*.85:
			var f := Loose.new()
			f.kind = h.keeps
			f.route = h.origin
			f.keeper = a.id
			f.p = pos
			f.v = breeze.limit_length(4.6)+Vector3.UP*.72
			loose.append(f)
			lifted += 1
			h.keeps = -1
			h.in_hand = false
			a.glance = pos+f.v*.47
			a.pause = maxf(a.pause,.62)
			habits.sound.hit(pos,Sound.Kind.LEAF,.42)
	return pos


func _clothes() -> void:
	for a in days.people:
		if not a.body.visible or a.body.position.distance_squared_to(_eye)>256.: continue
		var h := walkers[a.id]
		var chest := a.body.chest
		if h.keeps>=0:
			var pos := chest.to_global(Vector3(.104,.308,-.167))
			if h.in_hand: pos = _palm(a,h,pos)
			if h.keeps>=0:
				var tilt := smoothstep(.0,.36,a.rhythm.gesture) if h.in_hand else .0
				var stem := chest.global_basis.orthonormalized()*Basis(Vector3.RIGHT,PI*.5-.37*tilt)*Basis(Vector3.UP,-.41)
				_put(Ink.LEAF,pos,stem.scaled_local(Vector3.ONE*(.67+.3*tilt)),COLOURS[h.keeps])
		for j in h.patches.size():
			var spot: Vector3 = [Vector3(-.103,.166,-.145),Vector3(.113,-.056,-.161),Vector3(-.084,-.052,-.171)][j]
			var patch := chest.global_basis*Basis(Vector3.UP,-spot.x*4.2)*Basis(Vector3.BACK,.23*j-.16)
			var hue := days.people[h.patches[j]].colour.lerp(Color("ffdd98"),.31)
			_put(Ink.PATCH,chest.to_global(spot),patch,hue)


func _refresh() -> void:
	_map.fill(Color.BLACK)
	for i in _wear.size():
		if _wear[i]<.004: continue
		var cell := Vector2i(floori(_centers[i].x)+400,floori(_centers[i].z)+400)
		if cell.x<0 or cell.y<0 or cell.x>=800 or cell.y>=800: continue
		if _map.get_pixelv(cell).r<_wear[i]: _map.set_pixelv(cell,Color(_wear[i],0,0))
	_texture.update(_map)
	_dirty = false
	_paint = 5.


func _age(hour: float) -> void:
	if hour-_weather<2.: return
	var elapsed := hour-_weather
	_weather = hour
	for i in _wear.size():
		if _wear[i]<=.0: continue
		var gap := minf(elapsed,maxf(.0,hour-_stamp[i]))
		var rain := days._wind.climate.rainfall(_centers[i])
		_wear[i] = maxf(.0,_wear[i]-gap*(.004+.011*rain))
		_wash[i] += rain*gap*2.
		if hour-_stamp[i]+_wash[i]>7.: _print[i] = 0
	_dirty = true


func advance(dt: float,hour: float) -> void:
	if hour-_hour>.12:
		for leaf in loose: _settle(leaf)
		loose.clear()
	_hour = hour
	_age(hour)
	_paint -= dt
	if _dirty and _paint<=.0: _refresh()
	_rustle -= dt
	_unpin -= dt
	_step += dt
	if _step<.033: return
	var span := minf(.09,_step)
	_step = .0
	var camera := get_viewport().get_camera_3d()
	_eye = camera.global_position if camera else days._wind.player.position
	_delay -= span
	if _delay<=.0:
		_delay = .097
		_nearby()
		_count.fill(0)
		for i in _near: _road(i)
		_homes()
		_fixed_leaves = _count[Ink.LEAF]
	_count[Ink.LEAF] = _fixed_leaves
	_count[Ink.PATCH] = 0
	_count[Ink.AIR] = 0
	for j in range(loose.size()-1,-1,-1):
		var f := loose[j]
		if not _fly(f,span):
			loose.remove_at(j)
			continue
		var turn := Basis(Vector3.UP,3.*f.age+j)*Basis(Vector3.RIGHT,.91*sin(f.age*5.+j))
		_put(Ink.AIR,f.p,turn,COLOURS[f.kind])
	_clothes()
	for j in _mesh.size(): _mesh[j].visible_instance_count = _count[j]


func snapshot() -> Dictionary:
	var clothes := []
	for h in walkers: clothes.append(h.pack())
	var houses := []
	for r in days.hearths.rooms: houses.append(garlands[r])
	var air := []
	for f in loose: air.append([f.p,f.v,f.kind,f.age,f.route,f.fertile,f.keeper])
	return {"clothes":clothes,"houses":houses,"air":air,"offsets":_offset,"road":[_wear,_stamp,_print,_bare,_wash],
		"counts":[steps,lifted,caught,hung,stitched,rooted,followed,met],"hour":_hour,"weather":_weather}


func restore(data: Dictionary,hour: float) -> void:
	reset(hour)
	if data.is_empty(): return
	for i in mini(walkers.size(),data.clothes.size()): walkers[i].unpack(data.clothes[i])
	for i in mini(days.hearths.rooms.size(),data.houses.size()): garlands[days.hearths.rooms[i]] = data.houses[i]
	for row: Array in data.air:
		var f := Loose.new()
		f.p = row[0]
		f.v = row[1]
		f.kind = row[2]
		f.age = row[3]
		f.route = row[4]
		f.fertile = row[5]
		if row.size()>6: f.keeper = row[6]
		loose.append(f)
	var cuts: PackedInt32Array = data.get("offsets",PackedInt32Array())
	if cuts.is_empty():
		cuts.append(0)
		for distance in days.paths.land.original_lengths:
			cuts.append(cuts[-1]+floori(distance/STEP))
	if cuts.size()==_offset.size() and cuts[-1]==data.road[0].size() and cuts!=_offset:
		# Preserve wear and the last walker by distance along each trail, including passes.
		for route in cuts.size()-1:
			var span := cuts[route+1]-cuts[route]
			for i in range(_offset[route],_offset[route+1]):
				var j := cuts[route]+floori(float(i-_offset[route])*span/(_offset[route+1]-_offset[route]))
				_wear[i] = data.road[0][j]
				_stamp[i] = data.road[1][j]
				_print[i] = data.road[2][j]
				_bare[i] = data.road[3][j]
				if data.road.size()>4: _wash[i] = data.road[4][j]
	elif data.road[0].size()==_centers.size():
		_wear = data.road[0]
		_stamp = data.road[1]
		_print = data.road[2]
		_bare = data.road[3]
		if data.road.size()>4: _wash = data.road[4]
	steps = data.counts[0]
	lifted = data.counts[1]
	caught = data.counts[2]
	hung = data.counts[3]
	stitched = data.counts[4]
	rooted = data.counts[5]
	if data.counts.size()>7:
		followed = data.counts[6]
		met = data.counts[7]
	_hour = data.hour
	_weather = data.weather
