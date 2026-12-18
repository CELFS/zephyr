extends Node3D

const FlowerPost := preload("flower_post.gd")
var correspondence := FlowerPost.new()
const DyerRoute := preload("dyer_route.gd")
var route := DyerRoute.new()
const Spray := preload("../water/spray.gd")
const Houses := preload("river_houses.gd")
const Resident := preload("resident.gd")
const Valley := preload("../flight/valley.gd")
const Daylight := preload("daylight.gd")
const Post := preload("night_post.gd")
const Visit := preload("boat_visit.gd")
const Plants := preload("../lightweight_objects/riverbank_plants.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Shapes := preload("shapes.gd")
const THREAD := Color("eadab8")
const SIZE := Vector2i(160,96)
signal met_weaver
signal first_print
signal station_seen
signal boat_seen
signal answered
signal washed

@onready var valley: Valley = $"../Riverbank"
@onready var sky: Daylight = $"../Daylight"
@onready var post: Post = $"../NightPost"
@onready var child: Visit = $"../BoatVisit"
@onready var plants: Plants = $"../Plants"
var shop := Node3D.new()
var station := Node3D.new()
var weaver := Resident.new()
var sorter := Resident.new()
var _windows: Array[OmniLight3D] = []
var _signal: MeshInstance3D
var _cloth := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGB8)
var _print := ImageTexture.new()
var _fabric := StandardMaterial3D.new()
var ink := 0
var _dirty := false
var _at_loom := false
var _at_quay := false
var _fold := false
var reply_raised := false
var sewing := false
var market := false
var tea := false
var _watched: WeakRef
var _reply: WeakRef
signal imprinted
signal watched
signal saluted
var _read := false
var _wave := 0.
var _hoist := 0.
var _time := 0.
var _fresh := false
var _bell: MeshInstance3D
var _swatches: Array[MeshInstance3D] = []


func _ready() -> void:
	shop.position = Valley.Country.LOOM
	shop.rotation.y = -PI*.5
	station.position = valley.quay()
	station.rotation.y = -PI*.5
	for site: Node3D in [shop,station]:
		add_child(site)
		Houses.build(site,site==station)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0,1.97,1.17)
		lamp.light_color = Color("ffb565")
		lamp.omni_range = 4.45
		lamp.omni_attenuation = 1.42
		site.add_child(lamp)
		_windows.append(lamp)
	shop.add_child(weaver)
	station.add_child(sorter)
	weaver.dress(false)
	shop.add_child(route)
	route.setup(weaver,sky,child.yard)
	sorter.dress(true)
	correspondence.setup(sorter,$"../Plants/FlowerCard",sky,child)
	_cloth.fill(THREAD)
	_print = ImageTexture.create_from_image(_cloth)
	_fabric.albedo_texture = _print
	_fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fabric.roughness = .93
	_sheet(shop,Houses.PRESS,Vector2(2.39,1.49),true)
	_sheet(shop,Houses.RACK,Vector2(2.46,1.53),false)
	_signal = _sheet(station,Vector3(0,2.,2.27),Vector2(1.37,.83),false)
	var bronze := Shapes.new()
	bronze.rod(Vector3.ZERO,Vector3.DOWN*.24,.084,Color("c48236"),2.12,16)
	bronze.rod(Vector3.DOWN*.24,Vector3.DOWN*.62,.016,Houses.LINEN)
	_bell = bronze.place(station,Houses.BELL)
	_wash_line()
	for batch: Parts in [plants.leaves,plants.petals,$"../Plants/Litter"]:
		batch.settled.connect(_press.bind(batch!=plants.petals))
	var spray := $"../Plants/Spray" as Spray
	spray.landed.connect(_rinse)
	reset_simulation()


func _sheet(site: Node3D, at: Vector3, span: Vector2, flat: bool) -> MeshInstance3D:
	var fabric := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = span
	plane.material = _fabric
	fabric.mesh = plane
	fabric.position = at
	if not flat:
		fabric.rotation.x = PI*.5
	site.add_child(fabric)
	return fabric


func _wash_line() -> void:
	var line := Shapes.new()
	for side: int in [-1,1]:
		var foot := Vector3(side*1.37,0,2.27)
		line.rod(foot,foot+Vector3.UP*2.45,.047,Houses.TEAK)
	line.rod(Vector3(-1.37,2.38,2.27),Vector3(1.37,2.38,2.27),.015,Houses.LINEN)
	line.place(station)
	for j in 5:
		var pennant := Shapes.new()
		pennant.triangle(Vector3.LEFT*.193,Vector3.RIGHT*.193,Vector3.DOWN*.51,Houses.DYES[j%4])
		_swatches.append(pennant.place(station,Vector3((j-2)*.495,2.38,2.27)))


func reset_simulation() -> void:
	route.reset_simulation()
	correspondence.reset()
	_time = 0.
	_wave = 0.
	_hoist = 0.
	reply_raised = false
	_watched = null
	_reply = null
	for flag in _swatches:
		flag.material_override = null
	_read = false
	_fold = false
	_at_loom = false
	_at_quay = false
	_fresh = false
	_signal.hide()
	weaver.position = Vector3(1.17,.03,1.45)
	sorter.position = Vector3(-.54,.03,-.53)
	for person: Resident in [weaver,sorter]:
		person.stride = 0.
		person.pace = 0.
		person.rotation.y = PI
	_clean()


func _clean() -> void:
	ink = 0
	_cloth.fill(THREAD)
	for row: int in [3,7,88,92]:
		_cloth.fill_rect(Rect2i(2,row,156,2),Houses.INDIGO)
	_dirty = true


func _on_table(point: Vector3) -> bool:
	var p := shop.to_local(point)-Houses.PRESS
	return absf(p.x)<1.19 and absf(p.z)<.74 and absf(p.y)<.095


func _rinse(point: Vector3) -> void:
	if ink>0 and _on_table(point):
		_clean()
		washed.emit()


func receive_print(pattern: PackedByteArray) -> void:
	_cloth = Image.create_from_data(SIZE.x,SIZE.y,false,Image.FORMAT_RGB8,pattern)
	ink = 1
	_dirty = true
	_fresh = true
	imprinted.emit()


func _press(part: Parts.Part,_support: CollisionObject3D,leaf: bool) -> void:
	if not _on_table(part.pose.origin):
		return
	var p := shop.to_local(part.pose.origin)-Houses.PRESS
	var center := Vector2(p.x/2.39+.5,p.z/1.49+.5)*Vector2(SIZE)
	var dye := part.color.lerp(Color("526334") if leaf else Color("a2313c"),.39)
	var length := 16 if leaf else 9
	# Sample backwards so a rotated leaf stays solid even on the diagonal.
	var inverse := Transform2D(-part.phase,Vector2.ZERO)
	for y in range(-length-1,length+2):
		for x in range(-length-1,length+2):
			var uv := Vector2i(center)+Vector2i(x,y)
			if uv.x<1 or uv.y<10 or uv.x>=SIZE.x-1 or uv.y>SIZE.y-11:
				continue
			var pos := inverse*(Vector2(uv)-center)
			var v := pos.y/length
			var breadth := (6. if leaf else 5.)*(1.-pow(absf(v),1.55))
			var edge := smoothstep(-.69,.57,breadth-absf(pos.x))
			if edge==0.:
				continue
			var vein := absf(pos.x)<.51 or absf(fposmod(pos.y+absf(pos.x)*.74,4.)-2.)<.32
			var pigment := dye.lightened(.34) if leaf and vein else dye
			_cloth.set_pixelv(uv,_cloth.get_pixelv(uv).lerp(pigment,edge*(.81-.099*v)))
	ink += 1
	_dirty = true
	if not _fresh:
		_fresh = true
		first_print.emit()


func _physics_process(delta: float) -> void:
	_time += delta
	_visitors()
	if _dirty:
		_print.update(_cloth)
		route.dry(_cloth if ink>0 else null)
		_dirty = false
	var eye := sky.field.player.global_position
	if not _at_loom and eye.distance_to(shop.to_global(Houses.PRESS))<5.6:
		_at_loom = true
		met_weaver.emit()
	if not _at_quay and eye.distance_to(station.to_global(Houses.BELL))<7.8:
		_at_quay = true
		station_seen.emit()
	var small := child.stage>=Visit.Stage.WATCH and _at_bend(child.paper_position())
	var large := _at_bend(post.river.boat.position)
	if not _fold and (large or small):
		_fold = true
		_wave = 6.
		boat_seen.emit()
	var wind := sky.field.sample_at(station.to_global(Houses.BELL),false)
	_bell.rotation.x = lerpf(_bell.rotation.x,clampf(wind.x*.22,-.91,.91),delta*6.)
	if not reply_raised and (_fold or wind.length()>1.25):
		reply_raised = true
		_wave = 5.
	if reply_raised:
		_hoist = move_toward(_hoist,1.,delta*.39)
		_signal.visible = ink>0 and not _reply
		_signal.position.y = 1.02+_hoist*.935
		if ink>0 and _hoist>=1. and not _read and eye.distance_to(station.to_global(Houses.BELL))<8.2:
			_read = true
			child.greeting = 6.
			answered.emit()
	for j in _swatches.size():
		var flag := _swatches[j]
		flag.position.y = .49+1.89*_hoist
		flag.rotation.x = -.18+.11*sin(_time*4.+j)-minf(.89,wind.length()*.23)
		flag.visible = _hoist>.012 and not _signal.visible
	_wave = maxf(0.,_wave-delta)
	for lamp in _windows:
		lamp.light_energy = .28+(1.33+.11*sin(_time*3.))*sky.dusk
	_routines(delta)


func _at_bend(point: Vector3) -> bool:
	return absf(point.z-Valley.Country.QUAY_Z)<2.1 and absf(post.river.across_at(point))<1.12


func _routines(delta: float) -> void:
	var late := sky.hour<6. or sky.hour>21.5
	var carrying := fmod(_time,22.)<9.
	var dye := Vector3(-1.21,.025,.13)
	var loom := Vector3(1.12,.025,1.42)
	var work := loom if carrying or ink>0 else dye
	if tea:
		work = Vector3(-.28,.025,2.01)
		carrying = false
	if not sewing:
		route.advance(_time,delta)
	if not route.working() and not sewing and not weaver.free_time(delta):
		weaver.work(Vector3(.4,.03,-.14) if late else work,Vector3(-1.,1.,4.) if tea else (Houses.PRESS if work==loom else Vector3(-1.,0,-1.)),_time,delta,false,carrying and not late)
	if correspondence.advance(_time,delta):
		return
	var mail := post.stage==Post.Stage.APPROACH or post.stage==Post.Stage.LEAVE
	var watching := mail or _wave>0.
	if not watching and sorter.free_time(delta):
		return
	var bench := Vector3(.26,.025,.11)
	var counter := Vector3(-.81,.025,1.61)
	if market and not watching and fmod(_time,30.)<11.:
		var rack := Vector3(-.41,.025,-.79)
		sorter.work(rack,Vector3(0,1.7,-1.62),_time,delta,sorter.position.distance_to(rack)<.1,false)
		return
	sorter.work(counter if watching or (not late and fmod(_time+6.,27.)<10.) else bench,Vector3(0,1,4) if watching else Vector3(1.,1,.88),_time,delta,watching,not late and fmod(_time+6.,27.)<7. and not mail)




func _visitors() -> void:
	var visitor := false
	var answer := false
	for flow in sky.field.currents:
		if not flow.anchored or flow.releasing:
			continue
		if child._available() and flow.center.distance_to(child._child.global_position+Vector3.UP)<4.7:
			visitor = true
			if not _watched or _watched.get_ref()!=flow:
				_watched = weakref(flow)
				child.greeting = 4.
				watched.emit()
			if child.greeting>0.:
				var toward := flow.center-child._child.global_position
				child._coat.rotation.y = clampf(wrapf(atan2(-toward.x,-toward.z)-child._child.rotation.y,-PI,PI),-.84,.84)
		if not answer and flow.form==preload("res://systems/wind/holding_current.gd").Form.WREATH and flow.center.distance_to(station.to_global(Houses.BELL))<5.:
			answer = true
			if not _reply or _reply.get_ref()!=flow:
				_reply = weakref(flow)
				reply_raised = true
				_wave = 5.
				var group: Array = post.places.interaction._groups.get(flow,[])
				if not group.is_empty():
					for j in _swatches.size():
						var material := StandardMaterial3D.new()
						material.cull_mode = BaseMaterial3D.CULL_DISABLED
						material.albedo_color = group[j%group.size()].color
						_swatches[j].material_override = material
				saluted.emit()
	if not visitor:
		_watched = null
	if not answer and _reply:
		_reply = null
		for flag in _swatches:
			flag.material_override = null



func can_print() -> bool:
	var system := post.places.interaction
	if not system.carrying or not system.active or system.held_count()<3:
		return false
	return system.active.center.distance_to(shop.to_global(Houses.PRESS))<2.68


# The marks are taken from the moving pieces themselves, including hand-drawn layers.
func imprint() -> void:
	if not can_print():
		return
	var system := post.places.interaction
	var view := system.camera.global_basis.inverse()
	var points := PackedVector2Array()
	var pigments := PackedColorArray()
	var bounds := Rect2()
	for piece: Parts.Part in system._groups[system.active]:
		var p := view*(piece.pose.origin-system.active.center)
		var uv := Vector2(p.x,-p.y)
		bounds = Rect2(uv,Vector2.ZERO) if points.is_empty() else bounds.expand(uv)
		points.append(uv)
		pigments.append(piece.color.lerp(Houses.INDIGO,.63))
	var scale_to_fit := minf(142./maxf(.1,bounds.size.x),68./maxf(.1,bounds.size.y))
	for i in points.size():
		var center := Vector2i(Vector2(SIZE)*.5+(points[i]-bounds.get_center())*scale_to_fit)
		for y in range(-3,4):
			for x in range(-3,4):
				var uv := center+Vector2i(x,y)
				var shade := 1.-smoothstep(1.,3.27,Vector2(x,y).length())
				_cloth.set_pixelv(uv,_cloth.get_pixelv(uv).lerp(pigments[i],shade*.86))
	ink += points.size()
	_dirty = true
	_fresh = true
	imprinted.emit()
