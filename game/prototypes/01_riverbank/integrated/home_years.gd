extends Node3D

const Days := preload("days_out.gd")
const Rooms := preload("home_life.gd")
const Habits := preload("household_habits.gd")
const Pen := preload("wind_stitches.gd")
const Art := preload("porch_art.gd")
const Add := Rooms.Addition

class House:
	var room: Rooms.Room
	var panel := MeshInstance3D.new()
	var pressure := Vector3.ZERO
	var labour := .0
	var worked := -48.
	var visits := 0
	var owner := -1
	var helper := -1
	var ink := PackedVector2Array()
	var dye := Color.WHITE
	var history: Array = []
	var dirty := true
	var flowers := 0
	var work_time := .0
	var worker := -1
	var light := MeshInstance3D.new()
	var borrowed := false
	var piece := MeshInstance3D.new()

var days: Days
var manners: Habits
var homes: Dictionary[Rooms.Room,House] = {}
var carried: Dictionary[int,Array] = {}
var shades: Array[MeshInstance3D] = []
var contributions := PackedFloat32Array()
var _imports := PackedInt32Array()
var _served := PackedInt32Array()
var _scan := .0
var _glow := StandardMaterial3D.new()
var _wick: Mesh
var _workpiece: Mesh


func setup(outings: Days,habits: Habits) -> void:
	days = outings
	manners = habits
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.albedo_color = Color("ffde83")
	var light := Art.Shape.new()
	light.oval(Vector3.ZERO,Vector3(.134,.182,.134),Color.WHITE,0,10)
	_wick = light.finish(_glow)
	var part := Art.Shape.new()
	part.box(Vector3.ZERO,Vector3(.49,.048,.147),Art.REED)
	for i in 4:
		var p := Vector3(i*.104-.161,.026,0)
		part.rod(p+Vector3.FORWARD*.062,p+Vector3.BACK*.062,.009,Art.OAK,.84)
	_workpiece = part.finish()
	for room in days.hearths.rooms:
		var h := House.new()
		h.room = room
		room.root.add_child(h.panel)
		h.light.mesh = _wick
		h.light.position = Vector3(-room.width+.15,1.93,2.55)
		h.light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.root.add_child(h.light)
		h.piece.mesh = _workpiece
		h.piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.piece.hide()
		add_child(h.piece)
		h.light.hide()
		h.panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		homes[room] = h
	for seat in days.walks.seats:
		var roof := MeshInstance3D.new()
		add_child(roof)
		roof.transform = seat
		roof.visibility_range_end = 82.
		shades.append(roof)
	days.home_arrival.connect(_arrive)
	days.wet_wait.connect(_caught_in_rain)
	days.flower_visit.connect(_work)
	days.stitches.completed.connect(_pattern)


func reset() -> void:
	carried.clear()
	contributions.resize(shades.size())
	_imports.resize(shades.size())
	_served.resize(shades.size())
	contributions.fill(.0)
	days.walks.sheltered.fill(0)
	for i in shades.size():
		shades[i].hide()
		_imports[i] = days.tables.places[i].imports
		_served[i] = days.tables.places[i].served
	for r in homes:
		var h := homes[r]
		r.additions = 0
		r.built_with.clear()
		r.goal = Add.NONE
		h.history.clear()
		h.visits = 0
		h.pressure = Vector3.ZERO
		h.labour = .0
		h.owner = -1
		h.helper = -1
		h.worker = -1
		h.work_time = .0
		h.worked = -48.
		h.dye = Rooms.Tables.PALETTE[r.local]
		h.ink.clear()
		h.dirty = true
		h.panel.hide()
		h.piece.hide()
		h.light.hide()
		h.borrowed = false
		h.flowers = 0
	_scan = .0


func _arrive(a: Days.Local,r: Rooms.Room,hour: float) -> void:
	var h := homes[r]
	h.visits += 1
	if h.visits<=9: h.dirty = true
	if a.room!=r:
		if r.built_with.has(a.id) and hour-r.built_with[a.id]>6.:
			for id in r.family:
				if not r.company.has(id): continue
				var host := days.people[id]
				if host.social.quiet_until>hour or a.social.quiet_until>hour: continue
				host.heart.regard(a.id,hour,.74)
				a.heart.regard(id,hour,.62)
				host.rhythm.remember(a.id,hour)
				break
		h.pressure.z += .68
		# A guest can take a drawing home, but does not pass on a copy of a copy.
		var own := homes[a.room]
		if not h.borrowed and not h.ink.is_empty() and own.ink.is_empty() and a.rhythm.curiosity>.37:
			carried[a.id] = [h.ink.duplicate(),h.dye,r.family[0] if not r.family.is_empty() else -1]
		if a.home!=r.route: contributions[r.route] += .14
	elif carried.has(a.id):
		var gift := carried[a.id]
		carried.erase(a.id)
		if h.ink.is_empty():
			h.ink = gift[0]
			h.borrowed = true
			var colour: Color = gift[1]
			h.dye = colour.lerp(a.colour,.48)
			h.dirty = true
			if gift[2]>=0:
				a.social.remember(gift[2],Days.Moment.DRAWING,a.home,hour,.12)
				a.rhythm.remember(gift[2],hour)
	if a.seed>=0 or a.rhythm.harvest>0: h.pressure.y += .41
	if a.source_bed>=0: h.pressure.y += .24
	if a.body.visible and h.visits>1 and not days._bedtime(a):
		a.glance = r.root.to_global(Vector3(-r.width*.61,.57,2.21))
		a.pause = maxf(a.pause,.48)


func pass_time(hour: float) -> void:
	var sky := days._wind.climate
	for r in homes:
		var h := homes[r]
		var p := r.root.global_position
		var rain := sky.rainfall(p)
		h.pressure.x += .43*rain+.33*r.drying
		h.pressure.y += .13*r.cover+.29*r.sprout+.065*r.stores
		h.pressure.z += .071*maxi(0,r.company.size()-1)+.11*float(r.saved_for>=0)
		h.pressure = h.pressure.clamp(Vector3.ZERO,Vector3.ONE*3.)
		if r.goal==Add.NONE and not r.family.is_empty():
			var best := .41
			for i in 3:
				if r.additions&(1<<i) or h.pressure[i]<=best: continue
				best = h.pressure[i]
				r.goal = (1<<i) as Rooms.Addition
			if r.goal!=Add.NONE:
				h.owner = r.family[0]
				for id in r.family:
					var a := days.people[id]
					if a.rhythm.care>days.people[h.owner].rhythm.care: h.owner = id
				h.dirty = true
		var flowers := clampi(roundi(2.+6.*r.cover+4.*r.sprout-7.*sky.growing_season(p,hour).w),0,9)
		if flowers!=h.flowers:
			h.flowers = flowers
			if r.additions&Add.GARDEN: h.dirty = true
	for i in shades.size():
		var table := days.tables.places[i]
		var parcels := maxi(0,table.imports-_imports[i])
		var meals := maxi(0,table.served-_served[i])
		_imports[i] = table.imports
		_served[i] = table.served
		if days.walks.sheltered[i]: continue
		contributions[i] += .19*parcels+.044*meals
		if contributions[i]>=1. and meals+parcels>0:
			_shelter(i,Rooms.Tables.PALETTE[table.local])


func _work(a: Days.Local,r: Rooms.Room,hour: float) -> void:
	var h := homes[r]
	if r.goal==Add.NONE or hour-h.worked<2.8 or days._bedtime(a) or a.heading_out: return
	if a.hunger>.84 or a.tired>.92 or a.package or a.dish>=0: return
	var guest := a.room!=r
	if guest and (r.company.size()<2 or a.social.quiet_until>hour): return
	h.worked = hour
	h.worker = a.id
	h.work_time = 2.6
	var share := .24+.14*a.rhythm.care
	if guest:
		h.helper = a.id
		share += .13
	if r.route>=Rooms.Tables.FIRST and days.villages.draw_stock(r.route,.12): share += .09
	h.labour += share
	h.dirty = true
	if h.labour<1.: return
	r.additions |= r.goal
	h.history.append([r.goal,hour,h.owner,h.helper])
	contributions[r.route] += .29
	if h.helper>=0:
		r.built_with[h.helper] = hour
		if r.company.has(h.owner) and r.company.has(h.helper):
			manners._bond(days.people[h.owner],days.people[h.helper],hour,Days.Moment.MEND,.12)
	r.goal = Add.NONE
	h.labour = .0
	h.owner = -1
	h.helper = -1


# A wet wait makes a roof worth working on. Supplies still have to arrive.
func _caught_in_rain(a: Days.Local,rain: float) -> void:
	if days.walks.sheltered[a.home]: return
	contributions[a.home] += smoothstep(.31,.78,rain)*(.11+.19*a.rhythm.care)


func _shelter(i: int,tint: Color) -> void:
	var roof := shades[i]
	var heights := Vector2.ZERO
	for side in 2:
		var p := roof.to_global(Vector3(2.*side-1.,0,.34))
		heights[side] = days.paths.ground(Vector2(p.x,p.z)).y-p.y-.09
		if absf(heights[side])>1.34: return
	roof.mesh = Art.shelter(tint,heights)
	roof.show()
	days.walks.sheltered[i] = 1


# Preserve the outline the wind drew, even after the air itself has settled.
func _pattern(line: Pen.Stroke) -> void:
	if line.points.size()<3: return
	for r in homes:
		var point := r.root.to_global(Vector3(0,1.23,2.61))
		if not line.bounds.grow(2.3).has_point(point): continue
		var local := PackedVector2Array()
		var box := Rect2()
		var near := false
		for p in line.points:
			if p.distance_squared_to(point)>4.: continue
			near = true
			var q := r.root.to_local(p)
			var v := Vector2(q.x,q.y-.36*q.z)
			box = Rect2(v,Vector2.ZERO) if local.is_empty() else box.expand(v)
			local.append(v)
		if not near or local.size()<3 or box.size.length()<.24: continue
		var h := homes[r]
		h.ink.clear()
		h.borrowed = false
		var scale_m := .21/maxf(.01,maxf(box.size.x*.27,box.size.y))
		for k in mini(26,local.size()):
			var j := roundi(k*(local.size()-1.)/minf(25.,local.size()-1.))
			h.ink.append((local[j]-box.get_center())*scale_m)
		h.dye = line.tone(0).lerp(Rooms.Tables.PALETTE[r.local],.31)
		h.pressure.y += .34 if line.fertile or line.watered else .0
		h.pressure.z += .24
		h.dirty = true
		for id in r.company:
			var a := days.people[id]
			if days._bedtime(a): continue
			a.glance = point
			a.pause = maxf(a.pause,1.37)
			manners._hand(a,Habits.Gesture.LISTEN,1.37)


func _paint(h: House) -> void:
	var r := h.room
	var x := r.width*.61
	var s := Art.Shape.new()
	Art.signboard(s,-x,h.ink,h.dye,h.visits)
	# A different pair of colours on the jamb for each piece of work.
	for j in h.history.size():
		var entry: Array = h.history[j]
		var owner := days.people[entry[2]]
		var thread := days.people[entry[3]].colour if entry[3]>=0 else Art.CREAM
		var at := Vector3(.57,1.21+.16*j,2.24)
		s.box(at,Vector3(.11,.106,.045),owner.colour,Basis(Vector3.BACK,PI*.25))
		s.rod(at+Vector3(-.046,.0,.028),at+Vector3(.046,.0,.028),.017,thread,1.,6)
	if r.additions&Add.EAVES: Art.eaves(s,Vector3(0,2.26,2.21),.81,h.dye,.76)
	if r.additions&Add.GARDEN: Art.garden(s,x,h.dye,h.flowers)
	if r.additions&Add.LANTERN: Art.lamp(s,-r.width+.15,h.dye)
	if r.goal!=Add.NONE:
		for j in 1+floori(h.labour*4.):
			s.box(Vector3(x,.21+.071*j,2.26),Vector3(.85,.058,.18),Art.REED if j%2 else Art.OAK)
	h.panel.mesh = s.finish()
	h.panel.show()
	h.dirty = false


func advance(dt: float,hour: float) -> void:
	_scan -= dt
	var scan := _scan<=.0
	if scan: _scan = .18
	for r in homes:
		var h := homes[r]
		if scan and r.root.visible:
			if h.dirty: _paint(h)
			h.light.visible = (r.additions&Add.LANTERN)!=0 and r.lamp.visible
		if h.work_time<=.0: continue
		h.work_time -= dt
		h.piece.hide()
		var a := days.people[h.worker]
		if not a.indoors or a.heading_out or a.bed_step>0 or not r.company.has(a.id) or days._bedtime(a):
			h.work_time = .0
			continue
		if h.work_time<=.0 or not a.body.visible or a.jar.visible or a.utensil.visible or a.rhythm.gesture>.0: continue
		var ease := smoothstep(.0,.43,minf(h.work_time,2.6-h.work_time))
		var beat := sin(h.work_time*6.*a.rhythm.pace)
		var b := a.body
		b.chest.rotation.x = lerpf(b.chest.rotation.x,-.27+.063*beat,ease)
		b.head.rotation.x = lerpf(b.head.rotation.x,-.34,ease)
		b.chest.rotation.y = lerpf(b.chest.rotation.y,.13*beat,ease)
		b.head.rotation.y = lerpf(b.head.rotation.y,-.09*beat,ease)
		for j in 2:
			b.arms[j].rotation.x = lerp_angle(b.arms[j].rotation.x,.58+.16*beat*j,ease)
			b.forearms[j].rotation.x = lerp_angle(b.forearms[j].rotation.x,1.21-.32*beat*j,ease)
		if ease>.22:
			var left := b.forearms[0].to_global(Vector3.DOWN*.292)
			var right := b.forearms[1].to_global(Vector3.DOWN*.292)
			var along := left.direction_to(right)
			var normal := along.cross(b.global_basis.y).normalized()
			h.piece.global_transform = Transform3D(Basis(along,normal.cross(along),normal),left.lerp(right,.5))
			h.piece.show()


func snapshot() -> Dictionary:
	var rows := {}
	for r in homes:
		var h := homes[r]
		rows[Vector2i(r.route,r.door)] = [r.additions,r.goal,h.pressure,h.labour,h.worked,h.visits,h.owner,h.helper,h.ink,h.dye,h.history,h.flowers,h.borrowed]
	return {"carried":carried,"homes":rows,"roofs":days.walks.sheltered,"work":contributions,"imports":_imports,"meals":_served}


func restore(data: Dictionary) -> void:
	reset()
	if data.is_empty(): return
	carried.assign(data.get("carried",{}))
	for r in homes:
		var key := Vector2i(r.route,r.door)
		if not data.homes.has(key): continue
		var row: Array = data.homes[key]
		var h := homes[r]
		r.additions = row[0]
		r.goal = row[1]
		h.pressure = row[2]
		h.labour = row[3]
		h.worked = row[4]
		h.visits = row[5]
		h.owner = row[6]
		h.helper = row[7]
		h.ink = row[8].duplicate()
		h.dye = row[9]
		h.history = row[10].duplicate(true)
		for entry: Array in h.history:
			if entry[3]>=0: r.built_with[entry[3]] = entry[1]
		h.flowers = row[11]
		h.borrowed = row[12]
	for i in mini(shades.size(),data.roofs.size()):
		contributions[i] = data.work[i]
		_imports[i] = data.imports[i]
		_served[i] = data.meals[i]
		if data.roofs[i]: _shelter(i,Rooms.Tables.PALETTE[days.tables.places[i].local])
