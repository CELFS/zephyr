extends Node3D

const Art := preload("hillside_craft.gd")
const Paths := preload("footpaths.gd")
const Trade := preload("river_trade.gd")
const Stitches := preload("wind_stitches.gd")
const Shape := preload("shapes.gd")
const Villages := preload("village_lanes.gd")
const Year := preload("res://systems/wind/almanac.gd")
const Craft := Villages.Craft
const FIRST := Villages.FIRST
const WORK := Villages.WORK

enum Stage { FREE, LIFT, ROAD, HOME, LOWER, TABLE }

class Yard:
	var at: float
	var root := Node3D.new()
	var rotor: MeshInstance3D
	var pans := PackedVector3Array()
	var print_wheel := preload("pinwheel_print.gd").new()
	var visitors: Dictionary[int,int] = {}
	var planters: Array[MeshInstance3D] = []
	var goods: Array[MeshInstance3D] = []
	var windows: Array[MeshInstance3D] = []
	var crop := ShaderMaterial.new()
	var speed := .0
	var turn := .0
	var help := .0
	var player_wind := -96.
	var stock := .0
	var containers: Array[Trade.Belonging] = []
	var labour := .0
	var received := 0
	var reaped := .0
	var kind: int
	var key: String
	var worker := Vector3.ZERO
	var crew := PackedInt32Array([-1,-1,-1])
	var stage := Stage.FREE
	var carrier := -1
	var maker := -1
	var item := -1
	var elapsed := .0
	var pickup := Vector3.ZERO
	var tandem := false
	var flank := 1.
	var sling := MeshInstance3D.new()
	var marked := false
	var last_delivery := -96.
	var arrived := -96.
	var unpacker := -1
	var packer := -1
	var wrapping_since := -96.
	var load_node := MeshInstance3D.new()
	var knot := MeshInstance3D.new()
	var pennant := MeshInstance3D.new()

	func lone_worker() -> int:
		if crew.count(-1)!=2: return -1
		for id in crew:
			if id>=0: return id
		return -1

	func station(slot: int) -> Vector3:
		return worker+root.basis.x*(slot-1)*.74

	func join(id: int) -> int:
		var slot := crew.find(id)
		if slot<0:
			slot = 1 if crew[1]<0 else crew.find(-1)
			if slot>=0: crew[slot] = id
		return slot

	func leave(id: int) -> void:
		if packer==id: packer = -1
		var slot := crew.find(id)
		if slot>=0: crew[slot] = -1

	func clear_delivery() -> void:
		stage = Stage.FREE
		tandem = false
		sling.hide()
		carrier = -1
		maker = -1
		item = -1
		unpacker = -1
		elapsed = .0
		marked = false
		load_node.hide()

	func pack() -> Array:
		return [stage,carrier,maker,item,elapsed,pickup,marked,last_delivery,arrived,player_wind,crew.duplicate(),unpacker,packer,wrapping_since,tandem,flank]

	func unpack(row: Array) -> void:
		clear_delivery()
		crew.fill(-1)
		last_delivery = -96.
		packer = -1
		wrapping_since = -96.
		player_wind = -96.
		if row.size()<12: return
		stage = int(row[0]) as Stage
		carrier = row[1]
		maker = row[2]
		item = row[3]
		elapsed = row[4]
		pickup = row[5]
		marked = row[6]
		last_delivery = row[7]
		arrived = row[8]
		player_wind = row[9]
		crew = row[10].duplicate()
		unpacker = row[11]
		if row.size()>13:
			packer = row[12]
			wrapping_since = row[13]
		if row.size()>15:
			tandem = row[14] and stage in [Stage.LIFT,Stage.ROAD]
			flank = row[15]

var yards: Array[Yard] = []
var _sling := Art.sling()
var _knot := Art.wind_knot()
var twine := Art.twine()
var _flowers: Array[Mesh] = []
var _paths: Paths
var _trade: Trade
var _brush: Stitches
var _note: Callable
var _glow := StandardMaterial3D.new()
var _time := .0
var _seen: Dictionary[int,int] = {}


func setup(paths: Paths,trade: Trade,brush: Stitches,note: Callable) -> void:
	_paths = paths
	_trade = trade
	_brush = brush
	_note = note
	_glow.emission_enabled = true
	_glow.emission = Color("ff9634")
	_glow.albedo_color = Art.LIGHT
	for k in 3: _flowers.append(preload("seed_islands.gd").patch(false,k))
	for i in Villages.PLACES.size():
		var spec: Dictionary = Villages.PLACES[i]
		var lane := paths.tracks[FIRST+i]
		var y := Yard.new()
		y.kind = spec.craft
		y.key = spec.key
		y.at = lane.get_baked_length()*WORK
		yards.append(y)
		for j in 5:
			y.windows.append(Art.dwelling(self,paths,lane,j,spec.paint,_glow))
		var p := lane.sample_baked(y.at)
		var dir := (lane.sample_baked(y.at+1.)-p).slide(Vector3.UP).normalized()
		var side := dir.cross(Vector3.UP)
		var center := p+side*Villages.WORK_OFFSET
		y.worker = paths.ground(Vector2(p.x+side.x*1.31,p.z+side.z*1.31))
		add_child(y.root)
		y.root.transform = Transform3D(Basis(-dir,Vector3.UP,-side),paths.ground(Vector2(center.x,center.z)))
		# A level stone apron connects the work table to the sloping lane.
		var apron := y.root.global_transform.translated_local(Vector3(0,0,.15))
		var floor_y := maxf(y.worker.y,y.root.position.y+paths.pad_height(apron,2.78,3.97))
		var rise := maxf(0.,floor_y-p.y)
		y.root.position.y = floor_y
		y.worker.y = floor_y
		Art.apron(y.root,rise)
		y.rotor = Art.wheel(y.root,y.kind,spec.paint)
		if y.kind==Craft.SALT: y.pans = Art.salt_terraces(y.root,paths)
		y.goods = Art.yard(y.root,y.kind,spec.paint,y.pans)
		add_child(y.load_node)
		y.load_node.add_child(y.sling)
		y.sling.mesh = _sling
		y.sling.hide()
		y.load_node.add_child(y.knot)
		y.knot.mesh = _knot
		y.knot.position = Vector3(0,.18,-.21)
		y.rotor.add_child(y.pennant)
		y.pennant.mesh = _knot
		y.pennant.position = Vector3(0,.0,.244)
		y.pennant.scale = Vector3.ONE*(3. if y.kind==Craft.MILL else 1.86)
		y.pennant.visibility_range_end = 38.
		y.pennant.hide()
		y.print_wheel.setup(y.rotor,3.81 if y.kind==Craft.MILL else 1.15)
		for j in 5:
			var door := paths.doorstep(lane,j)
			var verge := door.origin+door.basis.z*3.81+door.basis.x*1.27
			var flowers := MeshInstance3D.new()
			add_child(flowers)
			flowers.position = paths.ground(Vector2(verge.x,verge.z))
			flowers.mesh = _flowers[(i+j)%3]
			flowers.visibility_range_end = 50.
			y.planters.append(flowers)
		_field(y,lane)
		_stock(y,spec.goods,i)
	reset()


func _stock(y: Yard,batch_name: StringName,i: int) -> void:
	var batch := _trade._river.plants.get_node(NodePath(batch_name)) as Trade.Parts
	var random := RandomNumberGenerator.new()
	random.seed = 2300+i
	var template := _trade.registry[batch.parts[0]]
	for j in 3:
		var anchor := Marker3D.new()
		y.root.add_child(anchor)
		anchor.position = Vector3([-1.53,1.14,1.55][j],.84,3.39)
		batch.attach(anchor,Transform3D.IDENTITY,Color.WHITE,random)
		_trade._register(batch,batch.parts.size()-1,template.use,-1,[0,4,1,3][i])
		var container := _trade.goods.back() as Trade.Belonging
		container.rack = FIRST+i
		y.containers.append(container)
	batch.prepare(batch.multimesh.mesh,_trade._wind.player)


func _field(y: Yard,lane: Curve3D) -> void:
	var bush := y.kind==Craft.TEA
	var sprig := Shape.new()
	if bush:
		for j in 4:
			sprig.clump(Vector3(.18*cos(j),.44,.18*sin(j)),Vector3(.36,.44,.34),Color("638d38").lightened(.046*j),j)
		# Pairs of angled new leaves break the hedge silhouette without another pass.
		for j in 12:
			var stem := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
			var bud := stem*.28+Vector3.UP*(.74+.071*sin(j*3.1))
			var span := stem.cross(Vector3.UP)*.064
			var tip := bud+stem*.17+Vector3.UP*.131
			sprig.triangle(bud,tip,bud+span,Color("a2bf4b"))
			sprig.triangle(bud,bud-span,tip,Color("75993b"))
	else:
		for j in 6:
			var axis := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
			var root := axis*.15
			var top := root+axis*.13+Vector3.UP*(.84+.18*sin(j*7.1))
			var wide := axis.cross(Vector3.UP)*.034
			sprig.triangle(root-wide,root+wide,top,Color("78903a"))
			var grain := y.kind==Craft.MILL
			var head := top+Vector3.UP*(.23 if grain else .13)+axis*.065
			var husk := Color("e4ba56") if grain else Color("9d7247") if y.kind==Craft.SALT else Color("ce927a")
			var mid := top.lerp(head,.53)
			sprig.triangle(top,mid+wide,head,husk)
			sprig.triangle(top,head,mid-wide,husk.darkened(.23))
			var leaf := root.lerp(top,.49)
			sprig.triangle(leaf,leaf+wide,leaf+axis*.21+Vector3.UP*.18,Color("9aad4a"))
			if grain: sprig.triangle(mid-wide*.52,head+Vector3.UP*.082,mid,husk.lightened(.19))
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	y.crop.shader = preload("hillside_fields.gdshader")
	y.crop.set_shader_parameter("tea",bush)
	batch.mesh = sprig.finish(y.crop)
	var poses: Array[Transform3D] = []
	for row in 9:
		for j in 54:
			var d := lane.get_baked_length()*(.235+j*.009)+row*.19
			var p := lane.sample_baked(d)
			var side := (lane.sample_baked(d+.53)-p).cross(Vector3.UP).normalized()
			var mark := p-side*(13.9+row*1.12+.32*cos(j*.36+row*.17))
			var spot := _paths.ground(Vector2(mark.x,mark.z))
			var uv := Vector2i((Vector2(spot.x,spot.z)+Paths.EXTENT*.5)*Paths.SCALE)
			if _paths.mask.get_pixelv(uv).r>.02 or _paths.land.water_distance(spot)<1.3: continue
			var size := .84+.21*sin(j*2.42+row*.42)
			poses.append(Transform3D(Basis(Vector3.UP,j*2.4+row).scaled(Vector3.ONE*size),spot-Vector3.UP*.06))
	batch.instance_count = poses.size()
	for i in poses.size(): batch.set_instance_transform(i,poses[i])
	var patch := MultiMeshInstance3D.new()
	patch.multimesh = batch
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end = 136.
	add_child(patch)


func reset() -> void:
	_seen.clear()
	_time = .0
	for y in yards:
		y.speed = .0
		y.turn = .0
		y.help = .0
		y.unpack([])
		y.pennant.hide()
		y.stock = 2.+y.kind*.42
		y.labour = .0
		y.print_wheel.restore([])
		y.visitors.clear()
		y.received = 0
		y.reaped = .0
		_show(y)


func _show(y: Yard) -> void:
	for j in y.planters.size():
		y.planters[j].visible = j<y.visitors.size()
		y.planters[j].scale = Vector3.ONE*(.61+.081*minf(8.,y.received))
	for j in y.goods.size(): y.goods[j].visible = j<floori(y.stock)
	y.crop.set_shader_parameter("harvest",y.reaped)


func near_work(point: Vector3) -> bool:
	for y in yards:
		if point.distance_squared_to(y.root.global_position)>81.: continue
		if point.distance_squared_to(y.rotor.global_position)<4.: return true
		var p := y.root.to_local(point)
		if y.kind==Craft.TEA and absf(p.x-.73)<1.81 and absf(p.z+1.62)<1.21 and p.y>.38 and p.y<2.42: return true
		for pan in y.pans:
			var delta := p-pan
			if absf(delta.x)<1.26 and absf(delta.z)<1.25 and delta.y>.0 and delta.y<1.42: return true
	return false


func assist(route: int,dt: float) -> void:
	var y := yards[route-FIRST]
	y.labour = minf(2.,y.labour+dt*.031)


func draw_stock(route: int,amount: float) -> bool:
	if route<FIRST: return false
	var y := yards[route-FIRST]
	if y.stock<amount: return false
	y.stock -= amount
	_show(y)
	return true


func need(route: int) -> float:
	if route<FIRST: return .0
	var y := yards[route-FIRST]
	return clampf(.94-y.stock*.14-y.labour*.33,.0,1.)


func pass_time(hour: float) -> void:
	var sky := _trade._wind.climate
	for y in yards:
		var p := y.root.position
		var seasons := sky.growing_season(p,hour)
		var wet := sky.sample(p).w
		var wind := sky.flow(p).length()
		var dry := 1.-wet
		var power := .0
		match y.kind:
			Craft.MILL: power = wind*.24+seasons.z*.44
			Craft.SALT: power = dry*.87+seasons.y*.62
			Craft.CLAY: power = dry*.62+wind*.17
			Craft.TEA: power = wet*.63+seasons.x*.52
		var exposure := sky.rainfall(p) if y.kind in [Craft.SALT,Craft.CLAY] else .0
		var made := minf(2.,(power+y.help)*y.labour*(1.-seasons.w*.66)*(1.-exposure*.81))
		# Sheltered stores lose a fraction of what remains between shifts.
		y.stock = clampf(y.stock+made-minf(.32,y.stock*.075),.0,6.)
		y.reaped = clampf(y.reaped+made*.13-.055-wet*.06,0.,1.)
		y.labour *= .28
		y.help *= .47
		_show(y)


func accept(route: int,item: Trade.Belonging,hour: float,sender := -1) -> void:
	if route<FIRST: return
	var y := yards[route-FIRST]
	y.received += 1
	if sender>=0: y.visitors[sender] = y.visitors.get(sender,0)+1
	if item.inset and item.design.is_empty() and not y.print_wheel.cloth.is_empty():
		_trade.print_on(item,y.print_wheel.cloth,hour)
	_seen[_trade.goods.find(item)] = route
	if sender>=0: y.labour = minf(2.,y.labour+.13)
	var m := item.piece.matter
	match y.kind:
		Craft.SALT: m.salt = minf(1.,m.salt+.34)
		Craft.CLAY:
			m.warmth = .86
			m.moisture *= .46
		Craft.MILL: m.pollen = 2
		Craft.TEA: m.stain = 5
	item.piece.matter.add(&"WORKED",item.piece.pose.origin,hour)
	_show(y)


func advance(dt: float,hour: float) -> void:
	var field := _trade._wind
	var sky := field.climate
	var eye := field.player.position
	_time -= dt
	var tick := _time<=0.
	if tick: _time = .13
	for i in yards.size():
		var y := yards[i]
		var hub := y.rotor.global_position
		var gap := eye.distance_squared_to(hub)
		if tick:
			if gap<1444.: _note.call(y.key)
			var line := _brush.nearest(hub,3.7 if y.kind==Craft.MILL else 2.36)
			if line and line.born>y.print_wheel.date:
				y.print_wheel.add(line)
				if gap<256.: _note.call("WHEEL_FLOWER")
			var air := sky.flow(hub)
			var v := field.disturbance(hub)
			var stitch := _brush.drift(hub,Vector3.ZERO,false)
			var push := v+stitch
			var power := clampf(air.length()*.31+push.length()*.77,.08,4.4)
			y.speed = lerpf(y.speed,power,.21)
			if push.length()>.57:
				# Sample in front of the sails. The support post ends at the hub.
				var sail := hub+y.root.global_basis.z*.28
				if v.length_squared()>.325 and field.sample_at(sail,false,true,true,true).length_squared()>.325:
					y.player_wind = hour
				y.help = minf(1.42,y.help+.038*power)
				if gap<196.: _note.call("TURN_SAIL")
			if gap<22500.:
				var local := sky.growing_season(y.root.position,hour)
				y.crop.set_shader_parameter("winter",local.w)
				y.crop.set_shader_parameter("ripeness",local.z+.34*local.y)
				y.crop.set_shader_parameter("breeze",air)
				y.crop.set_shader_parameter("gust_center",eye)
				y.crop.set_shader_parameter("gust",field.disturbance(eye).limit_length(4.))
		y.pennant.visible = hour>=y.player_wind and hour-y.player_wind<.36
		y.turn = fposmod(y.turn+dt*y.speed*(.56 if y.kind==Craft.MILL else 1.63),TAU)
		if gap<62500.: y.rotor.rotation.z = y.turn
	if tick: _contact(hour)


func _contact(hour: float) -> void:
	for idx in _trade.goods.size():
		var item := _trade.goods[idx]
		var p := item.piece
		if p.dormant or p.state!=Trade.Parts.State.RESTING or p.current:
			_seen.erase(idx)
			continue
		var contact := -1
		for i in yards.size():
			var q := yards[i].root.to_local(p.pose.origin)
			if absf(q.x)>1.92 or absf(q.z-3.14)>.66 or absf(q.y-.81)>.35: continue
			if item.home.get_parent()==yards[i].root and p.pose.origin.distance_squared_to(item.start.origin)<.03: continue
			contact = FIRST+i
			if _seen.get(idx,-1)==contact: break
			accept(contact,item,hour)
			if p.pose.origin.distance_squared_to(_trade._wind.player.position)<81.: _note.call("YARD_TOUCH")
			break
		if contact<0: _seen.erase(idx)


func snapshot() -> Dictionary:
	var rows: Array = []
	for y in yards: rows.append([y.turn,y.speed,y.stock,y.labour,y.help,y.received,y.reaped,y.print_wheel.snapshot(),y.visitors,y.pack()])
	return {"rows":rows,"contacts":_seen}


func restore(data: Dictionary) -> void:
	if data.is_empty(): return
	_seen.assign(data.contacts)
	for j in mini(data.rows.size(),yards.size()):
		var row: Array = data.rows[j]
		var y := yards[j]
		y.unpack(row[9] if row.size()>9 else [])
		y.turn = row[0]
		y.speed = row[1]
		y.stock = row[2]
		y.labour = row[3]
		y.help = row[4]
		y.received = row[5]
		y.reaped = row[6]
		y.print_wheel.restore(row[7])
		y.visitors.assign(row[8])
		_show(y)
