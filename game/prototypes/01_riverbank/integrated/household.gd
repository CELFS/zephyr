extends RefCounted

const Village := preload("village.gd")
const Interaction := preload("res://systems/interaction/interaction_system.gd")
const Flow := preload("res://systems/wind/holding_current.gd")
const Pools := preload("shallows.gd")
const Ferry := preload("ferry_garden.gd")
const Shapes := preload("shapes.gd")
const Valley := preload("../flight/valley.gd")
const HIVE := preload("apiary.gd").HIVE
const INK := Color("285467")
const RED := Color("b14c2c")
const BOARD := Vector3(0,1.82,-1.54)
const START := -4.6
const END := Valley.Country.QUAY_Z
var village: Village
var system: Interaction
var in_hand := false
var launch := -1.
var distance := 0.
var side := 0.
var delivered := false
var honey := false
var seed := false
var voyage := Node3D.new()
var sail: MeshInstance3D
var jar: MeshInstance3D
var _prints: Array[MeshInstance3D] = []
var _scrap: MeshInstance3D
var _motifs: Array[PackedByteArray] = []
var _last_day := -1
var _design := PackedByteArray()
var _next := PackedByteArray()
var _result := -1
var _docked_at := 0.
var _previous := 0.
var _snag := false
var _cargo: MeshInstance3D
var _reed_lights: Array[MeshInstance3D] = []
var _paper := StandardMaterial3D.new()
var _teacup: MeshInstance3D
var _basket: MeshInstance3D


func setup(house: Village, interaction: Interaction) -> void:
	village = house
	system = interaction
	village.add_child(voyage)
	var boat := Shapes.new()
	for x: int in [-1,1]:
		var a := Vector3(-.57,.125,0)
		var b := Vector3(.57,.125,0)
		var p := Vector3(-.29,.124,x*.181)
		var q := Vector3(.29,.124,x*.181)
		var keel := Vector3(.24,-.024,0)
		boat.triangle(a,p,-keel-Vector3.UP*.048,Color("e6bf78"))
		boat.triangle(q,b,keel,Color("d68d56"))
		boat.quad(p,q,keel,-keel-Vector3.UP*.048,Color("f6d293"))
		boat.rod(p,q,.013,RED)
		boat.rod(p,a,.013,RED)
		boat.rod(q,b,.013,RED)
	boat.rod(Vector3.ZERO,Vector3.UP*.94,.018,Color("694628"))
	boat.rod(Vector3(-.378,.82,0),Vector3(.378,.82,0),.012,INK)
	boat.place(voyage)
	var bundle := Shapes.new()
	for j in 4:
		var base := Vector3(-.31+j*.041,.134,-.045)
		bundle.rod(base,base+Vector3.UP*.139,.009,Color("647f34"))
		bundle.oval(base+Vector3.UP*.14,Vector3(.049,.063,.049),Color("ffdf83"))
	_cargo = bundle.place(voyage)
	sail = _cloth(voyage,Vector3(0,.557,.017),Vector2(.714,.51))
	var ware := Shapes.new()
	ware.rod(Vector3.ZERO,Vector3.UP*.21,.091,Color("be7622"),.86,12)
	ware.rod(Vector3.UP*.19,Vector3.UP*.242,.084,Color("ffe2a1"),1.14,12)
	ware.rod(Vector3.UP*.212,Vector3.UP*.228,.095,RED,1.,12)
	ware.oval(Vector3(0,.103,.085),Vector3(.059,.042,.006),Color("f4e2ad"))
	jar = ware.place(village.child.yard,Vector3(-.61,.976,.784))
	var cup := Shapes.new()
	cup.rod(Vector3.ZERO,Vector3.UP*.14,.052,Color("328579"),1.29,12)
	cup.rod(Vector3.UP*.138,Vector3.UP*.143,.058,Color("6d3f21"),1.,12)
	cup.rod(Vector3.UP*.108,Vector3.UP*.119,.068,Color("f6d399"),1.,12)
	_teacup = cup.place(village.weaver.forearms[1],Vector3(0,-.31,.008))
	_teacup.rotation.x = -1.83
	var basket := Shapes.new()
	for k in 7:
		var layer := Vector3.UP*.034*k
		basket.rod(layer,layer+Vector3.UP*.033,.173+.011*k,Color("a77341").lightened(.046*(k%3)),1.045,13)
	for k in 16:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,k*2.4)
		var root := axis*.046*sqrt(k)+Vector3.UP*.21
		var tip := root+axis*.068+Vector3.UP*(.18+.092*sin(k))
		basket.rod(root,tip,.008,Color("687931"),.64,4)
		basket.oval(tip,Vector3(.042,.031,.042),Color("efb752") if k%2 else Color("e37958"),k*.4,6)
	_basket = basket.place(village.shop,Vector3(2.47,.026,2.76))
	var rack := Shapes.new()
	rack.rod(BOARD+Vector3(-1.21,.42,.21),BOARD+Vector3(1.21,.42,.21),.028,RED)
	for k in 3:
		var at := BOARD+Vector3((k-1)*.78,.16,.21)
		_prints.append(_cloth(village.station,at,Vector2(.724,.485)))
		rack.box(at+Vector3(0,.241,.017),Vector3(.042,.108,.041),Color("e5ae5a"))
	for j in 5:
		var start := Vector3((j-2.5)*.78,2.55-.19*sin(PI*j/5.),1.94)
		var end := Vector3((j-1.5)*.78,2.55-.19*sin(PI*(j+1)/5.),1.94)
		rack.rod(start,end,.009,INK)
	for sign_x: int in [-1,1]:
		rack.rod(Vector3(sign_x*1.95,2.55,1.94),Vector3(sign_x*2.52,2.67,1.73),.009,INK)
	rack.place(village.station)
	_scrap = _cloth(village.shop,Vector3(0,1.86,-1.74),Vector2(1.48,.89))
	var lamp := Shapes.new()
	lamp.oval(Vector3.ZERO,Vector3(.088,.139,.088),Color.WHITE)
	var shell := lamp.finish(_paper)
	for j in 6:
		var light := MeshInstance3D.new()
		light.mesh = shell
		village.station.add_child(light)
		light.position = Vector3((j-2.5)*.78,2.45-.19*sin(PI*j/5.),1.94)
		_reed_lights.append(light)
	_paper.emission_enabled = true
	_paper.albedo_color = Color("ffe0a3")
	reset()


func _cloth(parent: Node3D,at: Vector3,span: Vector2) -> MeshInstance3D:
	var sheet := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = span
	mesh.subdivide_width = 12
	mesh.subdivide_depth = 8
	var surface := SurfaceTool.new()
	surface.create_from(mesh,0)
	var arrays := surface.commit_to_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		var point := vertices[i]
		var u := point.x/span.x+.5
		var v := point.z/span.y+.5
		point.y += sin(PI*v)*(.061*sin(PI*u)+.019*sin(TAU*3.*u))
		vertices[i] = point
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var canvas := ArrayMesh.new()
	canvas.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	sheet.mesh = canvas
	sheet.rotation.x = PI*.5
	sheet.position = at
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .96
	sheet.material_override = mat
	parent.add_child(sheet)
	return sheet


func _show(sheet: MeshInstance3D,data: PackedByteArray) -> void:
	if data.is_empty():
		sheet.hide()
		return
	var image := Image.create_from_data(160,96,false,Image.FORMAT_RGB8,data)
	(sheet.material_override as StandardMaterial3D).albedo_texture = ImageTexture.create_from_image(image)
	sheet.show()


func reset() -> void:
	in_hand = false
	launch = -1.
	_previous = 0.
	_docked_at = 0.
	village.post.river.sail_wake = Vector4.ZERO
	_last_day = -1
	_result = -1
	side = 0.
	distance = 0.
	honey = false
	seed = false
	delivered = false
	_snag = false
	village.market = false
	village.tea = false
	_design = PackedByteArray()
	_next = PackedByteArray()
	_motifs.clear()
	jar.hide()
	_teacup.hide()
	_basket.hide()
	voyage.hide()
	_scrap.hide()
	for item in _prints+_reed_lights:
		item.hide()


func snapshot() -> Dictionary:
	return {"previous":_previous,"docked":_docked_at,"launch":launch,"distance":distance,"side":side,"motifs":_motifs,"design":_design,
		"next":_next,"day":_last_day,"end":delivered,"honey":honey,"seed":seed,"result":_result,"snag":_snag}


func restore(data: Dictionary) -> void:
	_previous = data.previous
	_docked_at = data.docked
	launch = data.launch
	distance = data.distance
	side = data.side
	_last_day = data.day
	_design = data.design
	_next = data.next
	_motifs.assign(data.motifs)
	delivered = data.end
	_result = data.result
	_snag = data.snag
	honey = data.honey
	seed = data.seed
	jar.visible = honey
	_show(_scrap,_next)
	_show(sail,_design)
	_refresh()


func _refresh() -> void:
	for i in _prints.size():
		if i<_motifs.size():
			_show(_prints[i],_motifs[i])
		else:
			_prints[i].hide()
	for i in _reed_lights.size():
		_reed_lights[i].visible = i<2*_motifs.size()


func _pattern(flow: Flow, tint: Color) -> PackedByteArray:
	var canvas := Image.create(160,96,false,Image.FORMAT_RGB8)
	canvas.fill(Color("ffe8ba"))
	for j: int in [4,8,86,90]:
		canvas.fill_rect(Rect2i(3,j,154,2),tint)
	var bounds := Rect2()
	var dots := PackedVector2Array()
	for j in 144:
		var p := flow._orientation.inverse()*(flow.spine(TAU*j/144.)-flow.center)
		var q := Vector2(p.x,-p.y+p.z*.39)
		if flow.form==Flow.Form.FREE and flow._stroke.is_empty() and flow.layers.is_empty():
			q = Vector2.from_angle(j*TAU/144.)*(1.+.25*sin(j*PI/12.))
		dots.append(q)
		bounds = Rect2(q,Vector2.ZERO) if j==0 else bounds.expand(q)
	var fit := minf(132./maxf(.01,bounds.size.x),65./maxf(.01,bounds.size.y))
	for j in dots.size():
		var p := Vector2i((dots[j]-bounds.get_center())*fit)+Vector2i(80,48)
		canvas.fill_rect(Rect2i(p.x-2,p.y-2,5,5),tint)
		if j%8==0:
			canvas.fill_rect(Rect2i(p.x-1,p.y-1,3,3),Color("ffb33d"))
	return canvas.get_data()


func _pattern_from_print(pattern: PackedByteArray) -> PackedByteArray:
	var canvas := Image.create_from_data(160,96,false,Image.FORMAT_RGB8,pattern)
	for j in 64:
		var y := 14+roundi(5.*sin(j*.18))
		canvas.fill_rect(Rect2i(18+j*2,y,2,3),RED)
		canvas.fill_rect(Rect2i(18+j*2,94-y,2,3),RED)
	return canvas.get_data()


func pass_time(hour: float,anchors: Array[Flow],flowers: PackedVector3Array,banks: PackedVector3Array) -> void:
	var day := floori(hour/24.)
	var sun := fposmod(hour,24.)
	if sun>6. and sun<18. and not honey:
		var forage := 0
		for point in flowers:
			if point.distance_to(HIVE)<23.:
				forage += 1
		if forage>=2:
			honey = true
			jar.show()
	_finish_if_due(hour)
	if not in_hand and day!=_last_day and sun>=6. and sun<18.:
		var visitors: Array[Flow] = []
		for flow in anchors:
			if flow.seasons>=2 and flow.center.distance_to(village.child.yard.global_position)<47.:
				visitors.append(flow)
		if not visitors.is_empty():
			var favorite := visitors[day%visitors.size()]
			_next = _pattern(favorite,RED if favorite.family==1 or honey else INK)
		elif village.ink>0:
			_next = village._cloth.get_data()
		if not _next.is_empty():
			launch_sail(hour,_next,not flowers.is_empty() or not banks.is_empty())


func launch_sail(hour: float,pattern: PackedByteArray,loaded: bool) -> void:
	_next = pattern
	_show(_scrap,_next)
	_last_day = floori(hour/24.)
	_design = _next
	_show(sail,_design)
	launch = hour
	_previous = hour
	distance = 0.
	side = 0.
	delivered = false
	_snag = false
	seed = loaded
	_result = -1


func catch_up(now: float) -> void:
	_finish_if_due(now)


func _finish_if_due(hour: float) -> void:
	if launch>=0. and not delivered:
		distance += maxf(0.,hour-_previous)*12.
		_previous = maxf(_previous,hour)
		if distance>=END-START:
			_docked_at = hour-(distance-(END-START))/12.
			distance = END-START
			_arrive()


func _arrive() -> void:
	delivered = true
	_result = 1 if _snag else 0
	_motifs.append(_design)
	if _motifs.size()>3:
		_motifs.pop_front()
	_refresh()
	village._wave = 5.
	village.reply_raised = true
	village.child.greeting = 3.
	if seed:
		var garden := village.get_node("../FerryGarden") as Ferry
		garden.root_drift()


func advance(delta: float) -> void:
	var sky := village.sky
	var t := sky.field.elapsed
	var now := (sky.day-1)*24.+sky.hour
	var hour := sky.hour
	village.market = not _motifs.is_empty() and hour>=7. and hour<18.
	village.tea = honey and (hour>16. and hour<18. or hour>7. and hour<9.)
	_basket.visible = honey
	_teacup.visible = village.tea and not village.route.working() and village.weaver.position.distance_to(Vector3(-.28,.025,2.01))<.1
	if _teacup.visible:
		village.weaver.arms[1].rotation.x = .72+.24*sin(t*1.68)
		village.weaver.forearms[1].rotation.x = 1.51+.26*sin(t*1.68)
		_teacup.rotation.x = -2.23-.24*sin(t*1.68)
	_paper.emission = Color("ff9636")*sky.dusk*.94
	for j in _motifs.size():
		_prints[j].rotation.x = PI*.5+.082*sin(t*2.7+j)
	if launch<0.:
		return
	_cargo.visible = seed and not delivered
	var land := village.valley
	var z := START+minf(distance,END-START)
	var at := Vector3(land.stream_x(z)+side,land.waterline(z),z)
	var gust := sky.field.disturbance(at+Vector3.UP*.46)
	var slope := land.stream_x(z+.5)-land.stream_x(z-.5)
	var along := Vector3(slope,0,1).normalized()
	if not delivered:
		side = clampf(side*exp(-delta*.34)+gust.dot(Vector3(along.z,0,-along.x))*delta*2.1,-2.93,2.93)
		distance = clampf(distance+delta*gust.dot(along)*1.31,0.,END-START)
		if absf(side)>1.95 and not _snag and seed:
			_snag = true
			var beds := village.get_node("../Shallows") as Pools
			beds.root_pad(at,true,t)
			seed = false
		_finish_if_due(now)
	if delivered:
		var dock := 1.-exp(-maxf(0.,now-_docked_at)*60.)
		at = at.lerp(Vector3(land.stream_x(END)+1.72,land.waterline(END),END),dock)
	voyage.visible = not delivered or now-launch<10.
	voyage.position = at+Vector3.UP*(.047+.017*sin(t*3.21))
	village.post.river.sail_wake = Vector4.ZERO if delivered else Vector4(at.x,at.z,atan2(slope,1.),.41)
	voyage.rotation.y = atan2(-1.,slope)+.082*sin(t*.94)
	voyage.rotation.z = .045*sin(t*2.9)
	sail.rotation.y = clampf(gust.x*.18+.48+.12*sin(t*2.),-.81,.81)
	sail.rotation.x = PI*.5+.061*cos(t*2.4)
	sail.visible = not delivered


func observe(eye: Vector3,note: Callable) -> void:
	if honey and eye.distance_to(jar.global_position)<3.:
		note.call("HONEY")
	if _scrap.visible and eye.distance_to(_scrap.global_position)<4.1:
		note.call("OFFCUT")
	if voyage.visible and eye.distance_to(voyage.global_position)<5. and not delivered:
		note.call("SAIL")
	if not _motifs.is_empty() and eye.distance_to(_prints[0].global_position)<5.:
		note.call("GALLERY")
		if _result==1:
			note.call("LEE")
