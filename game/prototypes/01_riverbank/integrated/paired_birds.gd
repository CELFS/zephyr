extends RefCounted

const Art := preload("garden_craft.gd")
const Shapes := preload("shapes.gd")
const Tables := preload("common_tables.gd")
const Looms := preload("wayside_looms.gd")

class Mobile:
	var pivot := Node3D.new()
	var birds: Array[Node3D] = []
	var badges: Array[MeshInstance3D] = []
	var authors := PackedInt32Array([-1,-1])
	var makers := PackedInt32Array()
	var colours := PackedColorArray([Art.LINEN,Art.REED])
	var wing := Vector2.ZERO
	var speed := Vector2.ZERO
	var spun := -48.
	var painted := -1.
	var answered := -1.
	var print_data := PackedByteArray()
	var paper: MeshInstance3D
	var lift := Vector2.ZERO
	var blooms := 0

var mobiles: Array[Mobile] = []
var _tables: Tables
var _looms: Looms
var _delay := .0


func setup(tables: Tables,looms: Looms) -> void:
	_tables = tables
	_looms = looms
	var rng := RandomNumberGenerator.new()
	rng.seed = 2618
	var silk := tables._trade._river.plants.get_node("SilkBands") as Tables.Trade.Parts
	var timber := Shapes.new()
	timber.rod(Vector3.LEFT*.79,Vector3.RIGHT*.79,.018,Art.OAK)
	timber.rod(Vector3.ZERO,Vector3.UP*.24,.013,Art.REED)
	for side: int in [-1,1]:
		var end := Vector3.RIGHT*.67*side
		timber.rod(end,end+Vector3.DOWN*.233,.008,Art.LINEN)
		timber.rod(end+Vector3.DOWN*.37,end+Vector3.DOWN*.61,.006,Art.REED)
	var bar := timber.finish()
	for t in tables.places:
		var m := Mobile.new()
		mobiles.append(m)
		t.root.add_child(m.pivot)
		m.pivot.position = Vector3(0,2.54,1.57)
		var beam := MeshInstance3D.new()
		beam.mesh = bar
		m.pivot.add_child(beam)
		for i in 2:
			var bird := Art.bird(m.pivot,Art.TONES[(t.route+3*i)%6])
			bird.position = Vector3(.67*(2*i-1),-.295,0)
			bird.scale = Vector3.ONE*.73
			bird.rotation.y = -.5 if i==0 else .5
			bird.show()
			m.birds.append(bird)
			var tag := Shapes.new()
			tag.oval(Vector3.ZERO,Vector3(.071,.093,.035),Color.WHITE,0,7)
			tag.triangle(Vector3(-.048,-.071,0),Vector3(.048,-.071,0),Vector3(.017,-.234,0),Art.LINEN)
			var badge := tag.place(m.pivot,Vector3(bird.position.x,-.63,0))
			badge.material_override = StandardMaterial3D.new()
			m.badges.append(badge)
		m.paper = tables._trade._porch._story._home._cloth(m.pivot,Vector3(0,-.245,0),Vector2(.49,.294))
		m.paper.hide()
		var hook := Marker3D.new()
		t.root.add_child(hook)
		hook.position = Vector3(-1.03,.879,-.32)
		silk.attach(hook,Transform3D.IDENTITY,Color.WHITE,rng)
		tables._trade._register(silk,silk.parts.size()-1,Tables.Trade.Use.WARM,-1,Tables.ORIGINS[t.route])
	silk.prepare(silk.multimesh.mesh,tables._trade._wind.player)


func _paint(m: Mobile) -> void:
	for i in 2:
		(m.badges[i].material_override as StandardMaterial3D).albedo_color = m.colours[i]
	_tables._trade._porch._story._home._show(m.paper,m.print_data)


func reset() -> void:
	_delay = .0
	for m in mobiles:
		m.authors.fill(-1)
		m.makers.clear()
		m.colours = PackedColorArray([Art.LINEN,Art.REED])
		m.wing = Vector2.ZERO
		m.speed = Vector2.ZERO
		m.spun = -48.
		m.painted = -1.
		m.answered = -1.
		m.lift = Vector2.ZERO
		m.blooms = 0
		m.print_data = PackedByteArray()
		_paint(m)


func sit(route: int,id: int,seat: int,colour: Color) -> void:
	var m := mobiles[route]
	var slot := seat%2
	if m.authors.has(id): return
	if m.authors[slot]>=0 and m.authors[1-slot]<0: slot = 1-slot
	m.authors[slot] = id
	m.colours[slot] = colour
	(m.badges[slot].material_override as StandardMaterial3D).albedo_color = colour


func pigment(point: Vector3) -> Color:
	for m in mobiles:
		if m.pivot.global_position.distance_squared_to(point)>5.: continue
		var local := m.pivot.to_local(point)
		return m.colours[0].lerp(m.colours[1],smoothstep(-.56,.56,local.x))
	return Color.TRANSPARENT


# Weave the neighbours' colours into the border, keeping the player's stroke intact.
static func border(data: PackedByteArray,left: Color,right: Color) -> PackedByteArray:
	var cloth := Image.create_from_data(160,96,false,Image.FORMAT_RGB8,data)
	for i in 38:
		var dye := left.lerp(right,i/37.)
		for y in [3,89]:
			cloth.fill_rect(Rect2i(4+i*4,y+i%2,3,3),dye)
	for side in 2:
		var dye := left if side==0 else right
		var x := 5 if side==0 else 154
		for j in 9:
			var p := Vector2i(x,12+j*9)
			cloth.fill_rect(Rect2i(p-Vector2i(3,1),Vector2i(7,3)),dye)
			cloth.fill_rect(Rect2i(p-Vector2i(1,3),Vector2i(3,7)),dye)
	return cloth.get_data()


func _touch(m: Mobile,t: Tables.Supper,hour: float) -> void:
	var line := _looms._stitches.nearest(m.paper.global_position,1.24)
	if line and line.born>m.painted:
		m.painted = line.born
		m.makers = m.authors.duplicate()
		m.print_data = border(line.print_data,m.colours[0],m.colours[1])
		_paint(m)
		_tables._note.call("TWO_THREADS")
	if m.spun<.0 or hour-m.spun>.38: return
	if not m.print_data.is_empty() and m.answered<m.painted:
		m.answered = m.painted
		t.pattern = m.print_data
		t.painted = hour
		_tables._trade._porch._story._home._show(t.bunting,t.pattern)
	if not m.print_data.is_empty():
		for item in _tables._trade.goods:
			if not item.inset or item.piece.dormant or item.piece.current or item.piece.state!=Tables.Trade.Parts.State.RESTING: continue
			if item.piece.pose.origin.distance_squared_to(t.root.global_position)>4.: continue
			var spot := t.root.to_local(item.piece.pose.origin)
			if absf(spot.x)>1.32 or absf(spot.z)>.62 or absf(spot.y-.88)>.24: continue
			if item.design.is_empty() or line and item.design==line.print_data:
				_tables._trade.print_on(item,m.print_data,hour)
			if item.design==m.print_data and item.signatures.is_empty():
				for id in m.makers:
					if id>=0: item.signatures.append(id)
				if not item.signatures.is_empty(): item.piece.matter.add(&"SIGNED",item.piece.pose.origin,hour)
	for flow in _tables._trade._wind.currents:
		if flow.releasing or not flow.breath.alive or flow.center.distance_squared_to(m.paper.global_position)>3.24: continue
		if t.bloom>0: flow.breath.pollen = t.local
		var water := minf(.023,flow.breath.water)
		t.cover = minf(1.,t.cover+water*.39)
		flow.breath.water -= water


func advance(dt: float,hour: float) -> void:
	_delay -= dt
	var wind := _tables._trade._wind
	for t in _tables.places:
		var m := mobiles[t.route]
		var dist := m.pivot.global_position.distance_squared_to(wind.player.position)
		m.pivot.visible = dist<36.*36.
		if not m.pivot.visible:
			m.lift = Vector2.ZERO
			continue
		if dist>18.*18.: continue
		var step := minf(.05,dt)
		for i in 2:
			var bird := m.birds[i]
			var force := wind.disturbance(bird.global_position)
			var push := minf(6.,force.length())
			var spring := -18.*m.wing[i]+4.*(m.wing[1-i]-m.wing[i])
			m.speed[i] += (spring+push*4.8-3.8*m.speed[i])*step
			m.wing[i] = clampf(m.wing[i]+m.speed[i]*step,-.86,1.14)
			var flutter := m.wing[i]+.09*sin(wind.elapsed*2.1+i)
			for side in 2:
				(bird.get_child(side) as Node3D).rotation.z = flutter*(2*side-1)
			m.badges[i].rotation.z = flutter*.63
			m.lift[i] = clampf(m.lift[i]*exp(-step*.57)+push*step*2.9,.0,1.)
		if minf(m.lift.x,m.lift.y)>.19 and hour-m.spun>.39:
			m.lift = Vector2.ZERO
			m.spun = hour
			m.blooms += 1
			t.cover = minf(1.,t.cover+.035*t.soil)
			_tables._note.call("PAPER_PAIR")
		m.pivot.rotation.z = .21*(m.wing.x-m.wing.y)
		m.paper.rotation.x = PI*.5+.3*(m.wing.x+m.wing.y)
		if _delay<=0.: _touch(m,t,hour)
	if _delay<=0.: _delay = .16


func snapshot(album: Array[PackedByteArray]) -> Array:
	var rows := []
	for m in mobiles:
		rows.append([m.authors,m.colours,m.spun,m.painted,m.answered,_looms.remember(m.print_data,album),m.blooms,m.makers])
	return rows


func restore(rows: Array,album: Array) -> void:
	reset()
	for i in mini(rows.size(),mobiles.size()):
		var m := mobiles[i]
		var row: Array = rows[i]
		m.authors = row[0]
		m.colours = row[1]
		m.spun = row[2]
		m.painted = row[3]
		m.answered = row[4]
		m.print_data = _looms.picture(row[5],album)
		m.blooms = row[6]
		m.makers = row[7]
		_paint(m)
