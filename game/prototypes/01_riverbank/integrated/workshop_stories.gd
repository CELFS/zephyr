extends RefCounted

signal changed(key: String)

const Days := preload("days_out.gd")
const Hills := preload("village_days.gd")
const Places := preload("village_lanes.gd")
const Shape := preload("shapes.gd")
const Pen := preload("wind_stitches.gd")
const Craft := Places.Craft
const OFFSET := 2
const TARGETS := {
	Craft.CLAY:Vector3(1.,.68,.18),
	Craft.TEA:Vector3(.72,1.47,-.89)
}
enum Step { FIND, HELPED, PRINTED, HOME }
var prints := preload("travelling_prints.gd").new()
var progress := PackedInt32Array()
var focus := -1
var _days: Days
var _delay := .0
var _news := {}
var _badges: Array[MeshInstance3D] = []
var _invited := {}


func setup(days: Days) -> void:
	_days = days
	prints.setup(days,emblem)
	prints.changed.connect(changed.emit)
	days.encounter.connect(_talk)
	days.elapsed_step.connect(_watch)
	days.stitches.completed.connect(_drawn)
	for y in days.villages.yards:
		var wood := Shape.new()
		wood.box(Vector3.ZERO,Vector3(.54,.48,.038),Places.PLACES[_badges.size()].paint)
		emblem(wood,Vector3.BACK*.024,y.kind,1.35)
		var badge := wood.place(y.root,Vector3(0,.545,3.495))
		badge.visibility_range_end = 35.
		badge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_badges.append(badge)
	reset()


func reset() -> void:
	prints.reset()
	progress.resize(_badges.size())
	progress.fill(Step.FIND)
	focus = -1
	_news.clear()
	_invited.clear()
	_delay = .0
	for badge in _badges: badge.hide()


func printed_count() -> int:
	return progress.count(Step.PRINTED)+progress.count(Step.HOME)


func snapshot() -> Dictionary:
	return {"prints":prints.snapshot(),"steps":progress.duplicate(),"news":_news.duplicate(true),"invited":_invited.duplicate(),"focus":focus}


func restore(data: Dictionary) -> void:
	reset()
	if data.is_empty(): return
	prints.restore(data.get("prints",{}))
	var steps: PackedInt32Array = data.steps
	for i in mini(steps.size(),progress.size()):
		progress[i] = steps[i]
		_badges[i].visible = progress[i]>=Step.PRINTED
	_news = data.news.duplicate(true)
	_invited = data.invited.duplicate()
	focus = data.focus


func _hub(y: Hills.Yard) -> Vector3:
	return y.rotor.global_position+y.root.global_basis.z*.34


func _site(y: Hills.Yard) -> Vector3:
	if y.kind==Craft.MILL: return _hub(y)
	if y.kind==Craft.SALT: return y.root.to_global(y.pans[1]+Vector3(-.24,.36,.48))
	return y.root.to_global(TARGETS[y.kind])


func target(eye: Vector3) -> Vector3:
	var parcel := prints.target(eye)
	if parcel.is_finite(): return parcel
	var best := INF if focus<0 or progress[focus]>=Step.PRINTED else 19.*19.
	if best==INF: focus = -1
	for i in progress.size():
		if progress[i]>=Step.PRINTED: continue
		var gap := eye.distance_squared_to(_site(_days.villages.yards[i]))
		if gap<best:
			best = gap
			focus = i
	if focus<0: return Vector3.INF
	var yard := _days.villages.yards[focus]
	return _site(yard) if progress[focus]==Step.FIND else _hub(yard)


func hint() -> String:
	var parcel := prints.hint()
	if prints.focus>=0 or (printed_count()==progress.size() and not parcel.is_empty()): return parcel
	if progress.count(Step.HOME)==progress.size(): return "CRAFT_COMPLETE"
	if focus<0: return "CRAFT_TALK" if printed_count()==progress.size() else "CRAFT_FIND"
	if progress[focus]==Step.HELPED: return "CRAFT_DRAW"
	return "CRAFT_"+_days.villages.yards[focus].key


func _drawn(line: Pen.Stroke) -> void:
	if line.points.size()<3 or line.bounds.size.length_squared()<.16: return
	for i in progress.size():
		var y := _days.villages.yards[i]
		if progress[i]==Step.FIND and y.kind in [Craft.SALT,Craft.TEA]:
			var p := _site(y)
			if p.distance_squared_to(_days._wind.player.position)<64. and _days.stitches.nearest(p,1.18)==line:
				_help(i,y)
				return
		if progress[i]!=Step.HELPED: continue
		var hub := _hub(y)
		if _days._wind.player.position.distance_squared_to(hub)>64.: continue
		if _days.stitches.nearest(hub,1.72)!=line: continue
		if line.born<=y.print_wheel.date: continue
		y.print_wheel.add(line)
		progress[i] = Step.PRINTED
		_badges[i].show()
		focus = -1
		changed.emit("PRINT_"+y.key)
		return


func _help(i: int,y: Hills.Yard) -> void:
	progress[i] = Step.HELPED
	focus = i
	y.help = minf(1.42,y.help+.24)
	changed.emit("CRAFT_HELP")


func _watch(_dt: float,hour: float) -> void:
	for i in progress.size():
		if progress[i]!=Step.PRINTED and prints.copies.is_empty(): continue
		var y := _days.villages.yards[i]
		for id in y.crew:
			if id<0: continue
			var worker := _days.people[id]
			if worker.action!=Days.Hobby.TEND or worker.route!=Places.FIRST+i or worker.body.position.distance_squared_to(y.worker)>1.2: continue
			if progress[i]==Step.PRINTED: _learn(id,i,hour)
			if prints.copies.is_empty(): continue
			prints.witness(i,hour)
			for origin in prints.copies:
				var copy := prints.copies[origin]
				if copy.destination==i and copy.hung and hour>=copy.dawn:
					_learn(id,origin+progress.size(),hour)


func _learn(id: int,topic: int,hour: float) -> void:
	if not _news.has(id): _news[id] = {}
	if not _news[id].has(topic): _news[id][topic] = [0,hour]


func advance(dt: float,hour: float) -> void:
	prints.advance(dt,hour)
	_delay -= dt
	var wind := _days._wind
	var scan := _delay<=.0
	if not scan and wind.count<=wind.swirl_count: return
	if scan:
		_delay = .13
		_watch(dt,hour)
	for i in progress.size():
		if progress[i]>=Step.PRINTED: continue
		var y := _days.villages.yards[i]
		var p := _site(y)
		if wind.player.position.distance_squared_to(p)>81.: continue
		if progress[i]==Step.FIND and wind.count>wind.swirl_count and wind.sample_at(p,false,true,true,true).length_squared()>.16:
			_help(i,y)
		if not scan or _invited.get(i,-1)==floori(hour/24.) or _days._quiet>.0 or _days._homes._trade._porch._story.caption_time>.0: continue
		for id in y.crew:
			if id<0: continue
			var worker := _days.people[id]
			if not worker.body.visible or worker.action!=Days.Hobby.TEND or worker.body.position.distance_squared_to(y.worker)>1.2: continue
			if worker.body.position.distance_squared_to(wind.player.position)>100. or worker.social.quiet_until>hour: continue
			_days._say(worker,"CRAFT_DRAW" if progress[i]==Step.HELPED else "CRAFT_"+y.key)
			_invited[i] = floori(hour/24.)
			break


func _talk(a: Days.Local,b: Days.Local,hour: float) -> void:
	if _news.is_empty(): return
	_pass(a,b,hour)
	_pass(b,a,hour)


func _pass(a: Days.Local,b: Days.Local,hour: float) -> void:
	if not _news.has(a.id): return
	for i: int in _news[a.id]:
		var heard: Array = _news[a.id][i]
		var travelled := i>=progress.size()
		if not travelled and progress[i]!=Step.PRINTED: continue
		if heard[0]>=2 or hour-heard[1]<.08: continue
		if not _news.has(b.id): _news[b.id] = {}
		if _news[b.id].has(i) and _news[b.id][i][0]<=heard[0]+1: continue
		_news[b.id][i] = [heard[0]+1,hour,a.id]
		if b.body.visible and _days._quiet<=.0: _days._say(b,"RUB_HEARD" if travelled else "CRAFT_HEARD")
		break


func listeners() -> PackedInt32Array:
	var ids := PackedInt32Array()
	for id: int in _news:
		if request(id)>=0: ids.append(id)
	return ids


# Count only while the journal is open. Each person counts once per edition.
func readership(i: int) -> Vector3i:
	var totals := Vector3i.ZERO
	for entries: Dictionary in _news.values():
		if entries.has(i):
			if entries[i][0]==0: totals.x += 1
			else: totals.y += 1
		if entries.has(i+progress.size()): totals.z += 1
	return totals


func request(id: int) -> int:
	if _news.has(id):
		for i: int in _news[id]:
			if i<progress.size() and progress[i]==Step.PRINTED and _news[id][i][0]>0: return i
	return -1


func hung(i: int) -> void:
	if i<0 or i>=progress.size() or progress[i]!=Step.PRINTED: return
	progress[i] = Step.HOME
	changed.emit("CRAFT_ALL" if progress.count(Step.HOME)==progress.size() else "CRAFT_HOME")


static func emblem(s: Shape,p: Vector3,kind: int,scale: float) -> void:
	var ink := Hills.Art.CREAM
	var gold := Color("f4bd58")
	var up := Vector3.UP*.15*scale
	var side := Vector3.RIGHT*.15*scale
	match kind:
		Craft.MILL:
			for j in 4:
				var ray := up.rotated(Vector3.BACK,j*PI*.5+.27)
				s.triangle(p,p+ray,p+ray*.78+ray.cross(Vector3.BACK)*.46,ink)
		Craft.SALT:
			for j in 6:
				var ray := up.rotated(Vector3.BACK,j*TAU/6.)
				s.triangle(p+ray*.26,p+ray,p+ray.rotated(Vector3.BACK,.52)*.62,ink)
		Craft.CLAY:
			s.quad(p-up*.84-side*.46,p-up*.84+side*.46,p+side*.81,p-side*.81,ink)
			s.quad(p-side*.81,p+side*.81,p+up*.71+side*.34,p+up*.71-side*.34,ink)
			s.rod(p+up*.76-side*.46,p+up*.76+side*.46,.013*scale,gold)
		Craft.TEA:
			for sign_x: float in [-1.,1.]:
				var tip := up*.77+side*.91*sign_x
				s.quad(p-up*.34,p+tip*.28+up*.33,p+tip,p+tip*.66-up*.42,ink)
			s.rod(p-up*.83,p+up*.12,.01*scale,gold)
	s.oval(p+Vector3.BACK*.009,Vector3.ONE*.024*scale,gold,.0,5)
