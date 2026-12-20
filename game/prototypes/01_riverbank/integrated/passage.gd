extends Node3D

const Coast := preload("headlands.gd")
const Country := preload("../flight/hill_country.gd")
const Maker := preload("sailmaker.gd")
const House := preload("household.gd")
const Resident := preload("resident.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Shapes := preload("shapes.gd")
const BERTH := Vector3(51.,Country.SEA,284.)
const COVE := Vector3(-53.,Country.SEA,327.)
const DESK := Country.PORT+Vector3(-2.,1.01,4.)
var coast := Coast.new()
var maker := Maker.new()
var speech := ""
var speaker: Node3D
var caption_time := 0.
var _clock := 0.
var _home: House
var _keeper := Resident.new()
var _pilot := Resident.new()
var _millwright := Resident.new()
var _packet: Parts
var _ship := Node3D.new()
var _cloth: MeshInstance3D
var _flag: MeshInstance3D
var _note: Callable
var _visited: Dictionary = {}
var _outward := 0.
var _leeway := 0.
var _carried := false
var _lit := false
var _departure := -1.
var _greeting := 0.
var _last_sail := -1.
var _progress := 0.
var _departed := false
var _chart_mesh: MeshInstance3D
var _coast_pattern := PackedByteArray()


func setup(home: House,note: Callable) -> void:
	_home = home
	_note = note
	coast.build(self)
	maker.build(home,say,remember)
	_packet = home.system.plants.get_node("Chart") as Parts
	for person: Resident in [_keeper,_pilot,_millwright]:
		add_child(person)
		person.dress(person!=_pilot)
	_millwright.scale *= 1.07
	_build_ship()
	_chart()
	reset_simulation()


func _build_ship() -> void:
	add_child(_ship)
	var hull := Shapes.new()
	for side: int in [-1,1]:
		for j in 12:
			var a := PI*j/12.
			var b := PI*(j+1)/12.
			var p := Vector3(1.21*side*sin(a),.86+.22*cos(a),3.43*cos(a))
			var q := Vector3(1.21*side*sin(b),.86+.22*cos(b),3.43*cos(b))
			var keel := Vector3(.62,-.25,.9)
			hull.quad(p,q,q*keel,p*keel,Coast.BLUE)
			hull.quad(p,q,q*Vector3(0,1,1),p*Vector3(0,1,1),Coast.OAK)
			hull.rod(p,q,.059,Coast.RUST)
		var cord := Vector3(side*1.09,.92,-.38)
		hull.rod(cord,Vector3(0,6.1,0),.017,Coast.OAK)
	hull.rod(Vector3.ZERO,Vector3.UP*6.49,.105,Coast.OAK,.62,10)
	hull.rod(Vector3(-2.02,5.71,0),Vector3(2.02,5.71,0),.064,Coast.OAK)
	hull.box(Vector3(0,1.27,1.32),Vector3(1.49,.83,1.46),Coast.SNOW)
	hull.box(Vector3(0,1.73,1.32),Vector3(1.73,.16,1.66),Coast.RUST)
	hull.place(_ship)
	_cloth = _home._cloth(_ship,Vector3(0,3.99,.18),Vector2(3.86,3.43))
	(_cloth.material_override as StandardMaterial3D).albedo_color = Coast.SNOW
	_flag = _home._cloth(self,Country.LIGHT+Vector3(.95,26.,0),Vector2(1.88,1.09))


func _chart() -> void:
	var table := Shapes.new()
	table.box(DESK-Vector3.UP*.075,Vector3(1.88,.11,1.1),Coast.OAK)
	for j: int in [-1,1]:
		for k: int in [-1,1]:
			var foot := DESK+Vector3(.78*j,-.11,.39*k)
			table.rod(foot,foot-Vector3.UP*1.21,.066,Coast.OAK)
	table.support(self)
	var card := Shapes.new()
	card.box(Vector3.ZERO,Vector3(.57,.009,.39),Coast.SNOW)
	for j in 6:
		card.box(Vector3(-.106,.007,-.113+.042*j),Vector3(.221-.016*(j%3),.002,.008),Coast.BLUE)
	card.box(Vector3(.14,.009,0),Vector3(.068,.004,.196),Coast.RUST)
	for j in 3:
		card.box(Vector3(.14,.012,-.067+.061*j),Vector3(.07,.003,.027),Coast.SNOW)
	card.triangle(Vector3(.06,.013,-.096),Vector3(.14,.013,-.16),Vector3(.22,.013,-.096),Coast.RUST)
	var mesh := card.finish()
	_chart_mesh = MeshInstance3D.new()
	_chart_mesh.mesh = mesh
	add_child(_chart_mesh)
	var rng := RandomNumberGenerator.new()
	rng.seed = 126
	_packet.attach(self,Transform3D(Basis(Vector3.UP,.22),DESK),Color.WHITE,rng)
	_packet.prepare(mesh,_home.system.field.player)


func reset_simulation() -> void:
	maker.reset()
	_ship.position = BERTH
	_ship.rotation = Vector3.ZERO
	_visited.clear()
	_packet.reset_simulation()
	_packet.parts[0].dormant = false
	_packet.show()
	_keeper.position = Country.LIGHT+Vector3(1.,.02,5.61)
	_pilot.position = DESK+Vector3(.05,-.98,-.78)
	_millwright.position = Country.RIDGE+Vector3(1.,0,5.)
	_outward = 0.
	_clock = 0.
	_leeway = 0.
	_progress = 0.
	_departure = -1.
	_departed = false
	_last_sail = -1.
	_carried = false
	_lit = false
	speech = ""
	caption_time = 0.
	_greeting = 0.
	_coast_pattern = PackedByteArray()
	_flag.hide()
	_chart_mesh.hide()
	(_cloth.material_override as StandardMaterial3D).albedo_texture = null


func _now() -> float:
	return (_home.village.sky.day-1)*24.+_home.village.sky.hour


func snapshot() -> Dictionary:
	return {"lit":_lit,"carried":_carried,"departure":_departure,"progress":_progress,
		"out":_outward,"sail":_last_sail,"pattern":_coast_pattern,"sea":_departed,"side":_leeway,
		"making":maker._outline if _home.in_hand else PackedByteArray(),"when":maker._at,
		"last":maker._last}


func restore(data: Dictionary) -> void:
	if data.is_empty():
		return
	_lit = data.lit
	_carried = data.carried
	_departed = data.sea
	_departure = data.departure
	_progress = data.progress
	_leeway = data.side
	_outward = data.out
	_last_sail = data.sail
	_coast_pattern = data.pattern
	maker._last = data.last
	if not _coast_pattern.is_empty():
		_home._show(_cloth,_coast_pattern)
		_home._show(_flag,_coast_pattern)
		_flag.visible = _lit
	if _carried or _lit:
		_store()
	if not data.making.is_empty():
		_home.launch_sail(data.when,data.making,true)
		_home.catch_up(_now())


func say(actor: Node3D,key: String) -> void:
	if actor.global_position.distance_to(_home.system.camera.global_position)>16.:
		return
	speaker = actor
	speech = key
	caption_time = 3.9


func remember(key: String,nearby := false) -> void:
	if not _visited.has(key):
		_visited[key] = true
		_note.call(key,nearby)


func _store() -> void:
	_packet.parts[0].regrow()
	_packet.parts[0].dormant = true
	_packet.hide()
	_chart_mesh.show()


func _receive() -> void:
	_lit = true
	_carried = false
	_store()
	_keeper.rotation.y = PI
	if not _coast_pattern.is_empty():
		_home._show(_flag,_coast_pattern)
	say(_keeper,"KEEPER_BACK")


func _sailing(delta: float) -> void:
	var now := _now()
	var wind := _home.system.field
	if _home.delivered and _last_sail!=_home.launch:
		_ship.position = BERTH
		_pilot.position = DESK+Vector3(.05,-.98,-.78)
		_pilot.rotation = Vector3.ZERO
		_last_sail = _home.launch
		_departure = _home._docked_at
		_departed = false
		_progress = 0.
		_outward = 0.
	if _departure<0. or _home.launch!=_last_sail:
		return
	if not _departed:
		# The keeper carries a copy along the lower river to the harbour.
		_progress = clampf((now-_departure)/2.4,0.,1.)
		var z := lerpf(18.,303.,_progress)
		var valley := _home.village.valley
		var p := Vector3(valley.stream_x(z),valley.waterline(z),z)
		_home.voyage.position = p.lerp(BERTH,smoothstep(.85,1.,_progress))
		_home.voyage.visible = _progress<1.
		_home.sail.visible = true
		_home.voyage.rotation.y = atan2(-1.,valley.stream_x(z+.5)-valley.stream_x(z-.5))
		if _progress<1.:
			return
		_departed = true
		_coast_pattern = _home._design
		_home._show(_cloth,_coast_pattern)
		if _lit:
			_home._show(_flag,_coast_pattern)
		_home.voyage.hide()
	_home.voyage.hide()
	if now<_departure+2.61:
		return
	var push := wind.disturbance(_ship.position+Vector3.UP*3.4)
	_leeway = clampf(_leeway+push.dot(BERTH.direction_to(COVE))*delta*.004,-.19,.25)
	_outward = clampf((now-_departure-2.61)*.55+_leeway,0.,1.)
	var p := BERTH.lerp(COVE,_outward)+Vector3(0,.125+.083*sin(_clock*1.39),19.*sin(PI*_outward))
	_ship.position = p
	_ship.rotation.y = 1.99+.36*cos(PI*_outward)
	_ship.rotation.z = .052*sin(_clock*1.1)
	_cloth.rotation.y = .43+.17*sin(_clock*.77)
	if _outward>=1. and _carried:
		_receive()


func _letter(delta: float) -> void:
	if _lit:
		_chart_mesh.position = _keeper.position+Vector3(.03,1.,.46)
		_chart_mesh.rotation.x = -.51
		return
	if _carried:
		_chart_mesh.global_position = _ship.to_global(Vector3(0,1.825,1.29))
		return
	_packet.advance(_home.system.field,delta)
	var sheet := _packet.parts[0]
	if sheet.state!=Parts.State.AIRBORNE:
		return
	var p := sheet.pose.origin
	if p.distance_to(_keeper.position+Vector3.UP)<2.7 or p.distance_to(Country.LIGHT+Vector3.UP*2.)<5.:
		_receive()
	elif p.distance_to(_ship.position+Vector3.UP*2.)<3.7:
		_carried = true
		_store()
		if _outward>=1.:
			_receive()


func _physics_process(delta: float) -> void:
	_clock += delta
	caption_time = maxf(0.,caption_time-delta)
	var field := _home.system.field
	var sky := _home.village.sky
	var eye := field.player.global_position
	var mill := coast.rotor.global_position
	var wind := field.disturbance(mill)
	coast.animate(delta,sky,wind,_lit)
	maker.advance(delta)
	_sailing(delta)
	_letter(delta)
	var watch := Country.LIGHT+Vector3(1.,.02,5.61)
	if not _keeper.free_time(delta):
		_keeper.work(watch,watch+Vector3.BACK,_clock,delta,false,false)
	if _departed:
		_pilot.global_transform = _ship.global_transform*Transform3D(Basis.IDENTITY,Vector3(.42,.915,-.86))
	elif not _pilot.free_time(delta):
		_pilot.work(DESK+Vector3(.05,-.98,-.78),DESK,_clock,delta,false,false)
	var point := Country.RIDGE+Vector3(1.,0,5.)
	if not _millwright.free_time(delta):
		_millwright.work(point,mill,_clock,delta,wind.length()>1.1,false)
	_greeting -= delta
	if _greeting>0. or caption_time>0.:
		return
	if eye.distance_to(mill)<12. or eye.distance_to(point)<8.:
		say(_millwright,"MILL_SPIN" if coast._speed>.51 else "MILL_IDLE")
		remember("RIDGE")
	elif eye.distance_to(_pilot.position)<7.:
		if _departed:
			remember("CROSSING")
		say(_pilot,"PORT_SAILED" if _departed else "PORT_DESK")
		remember("PORT")
	elif eye.distance_to(_keeper.position)<8.:
		say(_keeper,"KEEPER_BACK" if _lit else "KEEPER_WAIT")
		remember("BEACON" if _lit else "ISLAND")
	elif _home.village.sorter.global_position.distance_to(eye)<7. and _home.delivered:
		say(_home.village.sorter,"SORTER")
	elif eye.distance_to(_ship.position)<9. and _departed:
		remember("CROSSING")
	elif eye.distance_to(Vector3(-26.,3.,-256.))<15.:
		remember("LAKE")
	else:
		return
	_greeting = 28.
