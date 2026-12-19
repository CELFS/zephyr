extends Node3D

const Days := preload("days_out.gd")
const Rooms := preload("home_life.gd")
const Habits := preload("household_habits.gd")
const Pen := preload("wind_stitches.gd")
const Art := preload("keepsake_art.gd")
const Meshes := preload("herb_art.gd")
const Sound := preload("close_sounds.gd")
const Craft := Habits.Gesture
const CarryPath := preload("res://systems/interaction/carry_path.gd")
const MAX_FLYING := 16
const SAMPLES := 9

class Keepsake:
	var maker := -1
	var source := -1
	var kind := 0
	var colour := Color.WHITE
	var shape := PackedVector2Array()
	var date := -48.
	var last := -48.
	var angle := .0
	var speed := .0
	var flaps := .0

	func pack() -> Array:
		return [maker,source,kind,colour,shape,date,last]

	func unpack(row: Array) -> void:
		maker = row[0]
		source = row[1]
		kind = row[2]
		colour = row[3]
		shape = row[4]
		date = row[5]
		last = row[6]

class Paper:
	var work: Keepsake
	var pos: Vector3
	var velocity: Vector3
	var age := .0
	var path: Pen.Stroke
	var cursor := .0

var flying: Array[Paper] = []
var windows: Array[Keepsake] = []
var _rooms: Dictionary[Rooms.Room,int] = {}
var _days: Days
var _habits: Habits
var _pen: Pen
var _ink: Array[MultiMesh] = []
var _used := PackedInt32Array()
var _sound := .0
var _hour := .0
var _elapsed := .0
var _eye: Vector3
var caught := 0
var hung := 0
var sketched := 0
var flown := 0


func setup(days: Days,manners: Habits) -> void:
	_days = days
	_habits = manners
	_pen = days.stitches
	for r in days.hearths.rooms:
		_rooms[r] = windows.size()
		windows.append(Keepsake.new())
		Art.room(r,days.people)
		days.paths.clear_floor(r.root,r.width)
	days.paths.refresh_mask()
	for k in 4: _ink.append(Meshes.batch(self,Art.fold(k),240))
	_ink.append(Meshes.batch(self,Art.thread(),360))
	_ink.append(Meshes.batch(self,Art.tray(),windows.size()))
	_ink.append(Meshes.batch(self,Art.light(),windows.size()))
	_ink.append(Meshes.batch(self,Art.bundle(),days.people.size()))
	_used.resize(_ink.size())
	_pen.completed.connect(_sketch)
	days.encounter.connect(_give)
	days.flower_visit.connect(_stay)


func reset(hour: float) -> void:
	_hour = hour
	_elapsed = .0
	_sound = .0
	flying.clear()
	caught = 0
	hung = 0
	sketched = 0
	flown = 0
	for batch in _ink: batch.visible_instance_count = 0
	for r in _days.hearths.rooms:
		var w := Keepsake.new()
		windows[_rooms[r]] = w
		if r.family.is_empty(): continue
		var a := _days.people[r.family[0]]
		w.maker = a.id
		w.source = a.id
		w.kind = a.rhythm.habit
		w.colour = a.colour.lightened(.18)
		w.date = hour-8.
		w.last = hour-3.
		for k in SAMPLES:
			var u := float(k)/(SAMPLES-1)
			w.shape.append(Vector2(u-.5,.19*sin(u*PI*(1.+w.kind)+r.route)))
	for a in _days.people:
		if a.favourite==Days.Hobby.SEW or a.rhythm.curiosity>.77:
			_fold(a,hour-3.)


func _fold(a: Days.Local,hour: float) -> void:
	var h := a.rhythm
	h.given_by = a.id
	h.keepsake = h.habit
	h.fold_time = hour
	h.palette = a.colour.lightened(.12)
	h.carried = true
	h.shape = PackedVector2Array()
	for k in SAMPLES:
		var u := float(k)/(SAMPLES-1)
		h.shape.append(Vector2(u-.5,.22*sin(u*TAU*(1.+h.curiosity)+a.place)))


func _paper(a: Days.Local) -> Keepsake:
	var k := Keepsake.new()
	k.maker = a.id
	k.source = a.rhythm.given_by
	k.kind = a.rhythm.keepsake
	k.date = a.rhythm.fold_time
	k.shape = a.rhythm.shape.duplicate()
	k.colour = a.rhythm.palette
	return k


func _receive(a: Days.Local,k: Keepsake,hour: float) -> void:
	var h := a.rhythm
	h.keepsake = k.kind
	h.given_by = k.maker
	h.palette = k.colour.lerp(a.colour,.19)
	h.shape = k.shape.duplicate()
	h.carried = true
	h.fold_time = k.date
	h.received = hour
	h.leaning[Days.Hobby.SEW] = minf(.5,h.leaning[Days.Hobby.SEW]+.16)
	_habits._hand(a,Craft.EXAMINE)
	if k.maker>=0 and k.maker!=a.id:
		h.remember(k.maker,hour)
		a.social.remember(k.maker,Days.Moment.PAPER,a.route,hour,.096)
		if a.thank<0: a.thank = k.maker


func _give(a: Days.Local,b: Days.Local,hour: float) -> void:
	if a.social.quiet_until>hour or b.social.quiet_until>hour: return
	if a.rhythm.carried==b.rhythm.carried: return
	var owner := a if a.rhythm.carried else b
	var friend := b if owner==a else a
	var h := owner.rhythm
	if h.given_by==friend.id or hour-maxf(h.received,h.offered)<2.8: return
	if owner.room!=friend.room and owner.social.feeling(friend.id,hour)<.27: return
	if friend.package or owner.package or friend.hook or owner.hook: return
	_receive(friend,_paper(owner),hour)
	h.exchanges += 1
	h.carried = false
	h.offered = hour
	owner.social.remember(friend.id,Days.Moment.PAPER,owner.route,hour,.094)
	_habits._hand(owner,Craft.FOLD)
	_noise(owner.body.position+Vector3.UP,Sound.Kind.FOLD,.25)


func _stay(a: Days.Local,r: Rooms.Room,hour: float) -> void:
	if _days._bedtime(a) or a.heading_out or a.rhythm.task==Craft.SERVE and a.rhythm.gesture>.0: return
	var h := a.rhythm
	var w := windows[_rooms[r]]
	if h.carried and (w.maker<0 or hour-w.last>1.) and h.fold_time>w.date:
		var k := _paper(a)
		k.last = hour
		windows[_rooms[r]] = k
		h.carried = false
		hung += 1
		_habits._hand(a,Craft.FOLD)
		_noise(r.leaf.global_position,Sound.Kind.FOLD,.23)
	elif not h.carried and hour-h.fold_time>5. and (a.favourite==Days.Hobby.SEW or h.curiosity+r.stir>.56):
		_fold(a,hour)
		if w.maker>=0 and w.maker!=a.id and not w.shape.is_empty():
			h.palette = h.palette.lerp(w.colour,.51)
			h.shape = w.shape.duplicate()
			h.given_by = w.maker
		_habits._hand(a,Craft.FOLD)
		_noise(r.leaf.global_position,Sound.Kind.FOLD,.16)


func _sample(line: Pen.Stroke) -> PackedVector2Array:
	var axis := line.bounds.size.max_axis_index()
	var second := (axis+1)%3
	var third := (axis+2)%3
	if line.bounds.size[third]>line.bounds.size[second]: second = third
	if axis==1:
		axis = second
		second = 1
	var scale_m := maxf(.26,maxf(line.bounds.size[axis],line.bounds.size[second]))
	var shape := PackedVector2Array()
	for k in SAMPLES:
		var j := roundi(float(k)*(line.points.size()-1)/(SAMPLES-1))
		var d := line.points[j]-line.bounds.get_center()
		shape.append(Vector2(d[axis],d[second])/scale_m)
	return shape


func _sketch(line: Pen.Stroke) -> void:
	var shape := _sample(line)
	var hue := line.tone(line.points.size()/2)
	for r in _days.hearths.rooms:
		var tip := r.peg()
		if not line.bounds.grow(2.4).has_point(tip): continue
		for point in line.points:
			if point.distance_squared_to(tip)>4.: continue
			var w := windows[_rooms[r]]
			if w.maker<0: break
			w.shape = shape.duplicate()
			w.colour = hue.lerp(w.colour,.37)
			w.kind = 2 if line.looped() else (w.kind+1)%4
			w.last = _hour
			w.date = line.born
			w.speed += 1.7
			sketched += 1
			_noise(tip,Sound.Kind.PAPER_WIND,.2)
			break
	for a in _days.people:
		if not a.body.visible or a.package or a.crossing or a.heading_out: continue
		if a.social.quiet_until>_hour or _days._bedtime(a): continue
		var p := a.body.position+Vector3.UP*1.31
		if not line.bounds.grow(3.3).has_point(p): continue
		var h := a.rhythm
		var reach := 1.63+h.curiosity*1.59
		for point in line.points:
			if point.distance_squared_to(p)>reach*reach: continue
			h.shape = shape.duplicate()
			h.palette = hue.lerp(a.colour,.38)
			h.keepsake = 2 if line.looped() else h.habit
			h.fold_time = line.born
			h.given_by = a.id
			h.carried = true
			a.glance = point
			if a.action!=Days.Hobby.RIDE:
				a.pause = maxf(a.pause,1.7)
				_habits._hand(a,Craft.FOLD)
			sketched += 1
			break


func _noise(p: Vector3,k: Sound.Kind,gain: float) -> void:
	if _sound>.0 or p.distance_squared_to(_eye)>144.: return
	_sound = .34
	_habits.sound.hit(p,k,gain)


func _launch(r: Rooms.Room,w: Keepsake,p: Vector3,wind: Vector3) -> void:
	if flying.size()>=MAX_FLYING or _hour-w.last<.014: return
	var paper := Paper.new()
	paper.work = w
	paper.pos = p
	var front := r.root.global_basis.z
	paper.velocity = front*2.16+Vector3.UP*.67+wind.slide(front).limit_length(2.4)
	paper.path = _pen.nearest(p,1.84)
	if paper.path:
		var best := INF
		for j in paper.path.points.size():
			var gap := p.distance_squared_to(paper.path.points[j])
			if gap<best:
				paper.cursor = j
				best = gap
	flying.append(paper)
	windows[_rooms[r]] = Keepsake.new()
	_noise(p,Sound.Kind.PAPER_WIND,.51)
	flown += 1


func _travel(f: Paper,dt: float) -> bool:
	var field := _days._wind
	f.age += dt
	var axis := field.sample_at(f.pos)
	var push := field.disturbance(f.pos)
	var heading := axis*.73+push*.54+Vector3.UP*(-.34+.22*sin(f.age*2.2))
	if f.path and _pen.lines.has(f.path) and f.cursor<f.path.points.size()-1:
		var j := floori(f.cursor)
		var d := maxf(.08,f.path.points[j].distance_to(f.path.points[j+1]))
		f.cursor += dt*1.21/d
		heading = (f.path.points[j].lerp(f.path.points[j+1],minf(1.,f.cursor-j))-f.pos)*4.+push*.23
		if f.path.looped() and f.cursor>=f.path.points.size()-1 and f.age<9.: f.cursor = .0
	else: f.path = null
	f.velocity = f.velocity.lerp(heading.limit_length(6.),1.-exp(-dt*3.2))
	var next := f.pos+f.velocity*dt
	var ray := PhysicsRayQueryParameters3D.create(f.pos,next,CarryPath.WORLD_MASK)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		var normal: Vector3 = hit.normal
		next = hit.position+normal*.032
		f.velocity = f.velocity.slide(normal)
		f.path = null
	f.pos = next
	if f.age>.52:
		for a in _days.people:
			if a.crossing or a.package or a.hook or a.rhythm.carried or a.heading_out: continue
			if a.action==Days.Hobby.RIDE or a.social.quiet_until>_hour or _days._bedtime(a): continue
			if a.body.position.distance_squared_to(f.pos)>6.25: continue
			if (a.body.position+Vector3.UP*1.17).distance_squared_to(f.pos)>1.9: continue
			ray.from = f.pos
			ray.to = a.body.position+Vector3.UP*1.17
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
			_receive(a,f.work,_hour)
			a.pause = maxf(1.7,a.pause)
			a.glance = f.pos
			caught += 1
			_noise(f.pos,Sound.Kind.FOLD,.26)
			return false
	var ground := _days.paths.ground(Vector2(next.x,next.z))
	if f.age>21. or next.y<maxf(ground.y,_days.paths.land.waterline(next.z))+.05:
		_days.gardens.decay(ground,.0)
		return false
	return true


func _put(kind: int,p: Vector3,frame: Basis,size_m: Vector3,tint: Color) -> void:
	var n := _used[kind]
	if n>=_ink[kind].instance_count: return
	_ink[kind].set_instance_transform(n,Transform3D(frame.scaled_local(size_m),p))
	_ink[kind].set_instance_color(n,tint)
	_used[kind] += 1


func _line(p: Vector3,q: Vector3,dye: Color) -> void:
	var d := q-p
	if d.length_squared()<.00001: return
	_put(4,(p+q)*.5,Basis(Quaternion(Vector3.UP,d.normalized())),Vector3(1.,d.length(),1.),dye)


func _window(r: Rooms.Room,dt: float,t: float) -> void:
	var distance := _eye.distance_squared_to(r.root.global_position)
	if distance>625.: return
	if r.saved_for>=0:
		var dye := _days.people[r.saved_for].colour.lerp(Art.PAPER,.41)
		_put(5,r.root.to_global(Vector3(r.width-.37,.701,.58)),r.root.global_basis,Vector3.ONE,dye)
		if r.lamp.visible:
			_put(6,r.root.to_global(Vector3(.61,1.98,2.17)),r.root.global_basis,Vector3.ONE,Color("ffc16a"))
	var w := windows[_rooms[r]]
	if w.maker<0: return
	var peg := r.peg()
	var tip := peg-Vector3.UP*.34
	var gust := _days._wind.disturbance(tip)
	var force := gust.length()
	var air := _days._wind.sample_at(tip)
	var frame := r.root.global_basis
	var lean := clampf(air.dot(frame.x)*.32,-.93,.93)
	w.speed += ((lean+.071*sin(t*1.57+r.route)-w.angle)*31.-w.speed*4.7)*dt
	w.angle += w.speed*dt
	if force>2.24:
		_launch(r,w,tip,gust)
		if windows[_rooms[r]]!=w: return
	w.flaps -= dt
	if absf(w.speed)>.82 and w.flaps<=.0:
		_noise(tip,Sound.Kind.PAPER_WIND,.17)
		w.flaps = 1.35
	frame = frame*Basis(Vector3.BACK,w.angle)*Basis(Vector3.RIGHT,-.15+.13*sin(t*1.71+r.route))
	var center := peg-frame.y*.34
	_line(peg,center,Art.HONEY)
	var prev := center
	for j in w.shape.size():
		var v := w.shape[j]
		var p := center+frame*Vector3(v.x*.61,v.y*.43,.03*sin(t*2.3+j*.64))
		_line(prev,p,Art.PAPER)
		if j%4==0:
			var end := p-frame.y*(.081+.03*cos(t+j))
			_line(p,end,Art.HONEY)
			_put(w.kind,end,frame*Basis(Vector3.UP,sin(t+j)*.62),Vector3.ONE*(.82 if j==4 else .55),w.colour.lerp(Art.PAPER,.03*j))
		prev = p


func advance(dt: float,hour: float) -> void:
	if hour-_hour>.12:
		for f in flying:
			_days.gardens.decay(_days.paths.ground(Vector2(f.pos.x,f.pos.z)),.0)
		flying.clear()
	_hour = hour
	_elapsed += dt
	if _elapsed<.032: return
	var step := minf(_elapsed,.08)
	_elapsed = .0
	_sound -= step
	var camera := get_viewport().get_camera_3d()
	_eye = camera.global_position if camera else _days._wind.player.position
	var t := _days._wind.elapsed
	_used.fill(0)
	for r in _days.hearths.rooms: _window(r,step,t)
	for a in _days.people:
		var h := a.rhythm
		if not a.body.visible or a.body.position.distance_squared_to(_eye)>484.: continue
		if h.passing_to>=0:
			var dish := _days.people[h.passing_to].dish
			if dish>=0:
				var scale_m := 1.-.46*smoothstep(1.49,1.84,h.passing_age)
				_put(7,h.wrapping,a.body.global_basis,Vector3.ONE*scale_m,Rooms.Tables.PALETTE[dish].lightened(.21))
		elif h.bundle>=0:
			var wrap := a.body.chest.to_global(Vector3(.174,.026,-.172))
			_put(7,wrap,a.body.chest.global_basis,Vector3.ONE,Rooms.Tables.PALETTE[h.bundle].lightened(.21))
		if not h.carried or h.keepsake<0: continue
		var hand := h.gesture>.0 and h.task in [Craft.FOLD,Craft.EXAMINE] and a.dish<0 and not a.package and not a.jar.visible and not a.hook
		var p := a.body.forearms[0].to_global(Vector3(.02,-.31,-.023)) if hand else a.body.chest.to_global(Vector3(-.232,-.043,.118))
		var size_m := .81 if hand else .55
		_put(h.keepsake,p,a.body.global_basis*Basis(Vector3.BACK,.13*sin(t*3.+a.id)),Vector3.ONE*size_m,h.palette)
	for j in range(flying.size()-1,-1,-1):
		var f := flying[j]
		if not _travel(f,step):
			flying.remove_at(j)
			continue
		var frame := Basis(Vector3.UP,t*1.83+f.age)*Basis(Vector3.RIGHT,.4*sin(t*4.+j))
		_put(f.work.kind,f.pos,frame,Vector3.ONE,f.work.colour)
		_line(f.pos,f.pos-f.velocity.limit_length(1.)*.16-Vector3.UP*.043,Art.HONEY)
	for i in _ink.size(): _ink[i].visible_instance_count = _used[i]


func snapshot() -> Dictionary:
	var rows := []
	for w in windows: rows.append(w.pack())
	var air := []
	for f in flying:
		var idx := _pen.lines.find(f.path) if f.path else -1
		air.append([f.work.pack(),f.pos,f.velocity,f.age,idx,f.cursor])
	return {"windows":rows,"air":air,"hour":_hour,"counts":[caught,hung,sketched,flown]}


func restore(data: Dictionary) -> void:
	if data.is_empty(): return
	_hour = data.hour
	for j in mini(windows.size(),data.windows.size()): windows[j].unpack(data.windows[j])
	flying.clear()
	for row: Array in data.air:
		var f := Paper.new()
		f.work = Keepsake.new()
		f.work.unpack(row[0])
		f.pos = row[1]
		f.velocity = row[2]
		f.age = row[3]
		if row[4]>=0 and row[4]<_pen.lines.size(): f.path = _pen.lines[row[4]]
		f.cursor = row[5]
		flying.append(f)
	caught = data.counts[0]
	hung = data.counts[1]
	sketched = data.counts[2]
	flown = data.counts[3]
