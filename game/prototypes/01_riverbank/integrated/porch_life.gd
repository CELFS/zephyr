extends Node3D

const Passage := preload("passage.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Shapes := preload("shapes.gd")
const Resident := preload("resident.gd")
const Visit := preload("boat_visit.gd")
const Garden := preload("pear_garden.gd")
const OAK := Color("894b32")
const LINEN := Color("ffe4ac")
const JADE := Color("396d69")
const RED := Color("ce5137")
const BENCH := Vector3(3.7,.05,4.45)
const WORK := Vector3(3.68,.05,5.11)
const TALK := Vector3(2.08,.05,5.24)
const DOOR := Vector3(.01,.19,3.08)
enum State { WORN, LOOSE, LIFT, WALK, GIVE }
var garden := Garden.new()
var eaves := preload("eaves.gd").new()
var _story: Passage
var _child: Visit
var _elder := Resident.new()
var _hat: Parts
var _held: MeshInstance3D
var _stitch: MeshInstance3D
var _tray: MeshInstance3D
var _snack: MeshInstance3D
var _cup: MeshInstance3D
var _bread: MeshInstance3D
var _apron: MeshInstance3D
var _sack: MeshInstance3D
var _state := State.WORN
var _returns := 0
var _patched := false
var _age := 0.
var _lost := -1.
var _protection := 0.
var _clock := 0.
var _line := 0.
var _talked := {}
var _meal_day := -1
var _meal_time := -1.
var _visitor := -1
var _reply := -1.
var _harvest := -1
var _milled := 0.
var _last := 0.
var _rise := -1.
var _hot := false
var _answered := false
var _blossom: MeshInstance3D
var _reply_card: MeshInstance3D
var _people: Array[Resident] = []
var _hint_day := -1
var _thread: MeshInstance3D


func setup(story: Passage,soil: Callable) -> void:
	_story = story
	_child = story._home.village.child
	var yard := _child.yard
	yard.add_child(_elder)
	_elder.dress(true,true)
	_elder.scale = Vector3.ONE*.96
	_people.assign([_elder,story._pilot,story._keeper,story._millwright,story._home.village.weaver,story._home.village.sorter])
	var bib := Shapes.new()
	bib.box(Vector3(0,.059,-.183),Vector3(.295,.54,.027),JADE)
	bib.box(Vector3(0,-.036,-.207),Vector3(.223,.128,.025),Color("659186"))
	for j in 4:
		var end := Vector3(-.064+.041*j,.128,-.221)
		bib.rod(end,end-Vector3.UP*.16,.01,LINEN)
	_apron = bib.place(_elder.chest)
	var bench := Shapes.new()
	bench.box(BENCH+Vector3.UP*.71,Vector3(1.39,.08,.68),OAK)
	for x: int in [-1,1]:
		for z: int in [-1,1]:
			var point := BENCH+Vector3(.56*x,.7,.21*z)
			bench.rod(point,point-Vector3.UP*1.05,.053,OAK)
	for j in 8:
		var p := BENCH+Vector3(-.4,.75+.037*j,0)
		bench.rod(p,p+Vector3.UP*.038,.131,LINEN.darkened(.05*(j%2)),1.,14)
	bench.rod(BENCH+Vector3(-.4,.879,0),BENCH+Vector3(-.4,.931,0),.134,RED,1.,14)
	bench.support(yard)
	var weave := Shapes.new()
	for i in 12:
		weave.box(Vector3(0,.019*i,0),Vector3(.39,.019,.29),JADE.lightened(.02*(i%3)),Basis(Vector3.UP,sin(i)*.04))
	_thread = weave.place(yard,BENCH+Vector3(0,.77,.062))
	_make_hat()
	_set_table()
	_courier()
	garden.setup(story._home,soil,story.remember)
	eaves.build(story,garden._birds)


func _make_hat() -> void:
	var straw := Shapes.new()
	straw.rod(Vector3.ZERO,Vector3.UP*.025,.33,Color("e7b867"),1.,16)
	straw.rod(Vector3.UP*.02,Vector3.UP*.17,.218,Color("f5ce7e"),.77,16)
	straw.rod(Vector3.UP*.025,Vector3.UP*.07,.224,RED,.96,16)
	_held = straw.place(_elder,Vector3(0,1.,-.42))
	_hat = _story._home.system.plants.get_node("StrawHat") as Parts
	_hat.response = _hat.response.duplicate()
	_hat.response.tumble = .76
	_hat.response.flutter = .41
	_hat.response.clearance = .024
	_hat.response.release_speed = 3.1
	var rng := RandomNumberGenerator.new()
	rng.seed = 141
	_hat.attach(_child._coat,Transform3D(Basis.IDENTITY,Vector3.UP*.74),Color.WHITE,rng)
	_hat.parts[0].sensitivity = 1.
	_hat.parts[0].lasting = true
	_hat.prepare(_held.mesh,_story._home.system.field.player)
	var patch := Shapes.new()
	patch.box(Vector3(.0,.794,-.219),Vector3(.109,.061,.014),JADE)
	for j in 4:
		var a := Vector3(-.04+j*.026,.771,-.228)
		patch.rod(a,a+Vector3(.012,.044,0),.003,LINEN)
	_stitch = patch.place(_child.hat)


func _set_table() -> void:
	var yard := _child.yard
	var china := Shapes.new()
	china.rod(Vector3.ZERO,Vector3.UP*.114,.048,JADE,1.29,12)
	china.rod(Vector3.UP*.112,Vector3.UP*.118,.056,OAK,1.,12)
	china.rod(Vector3.UP*.09,Vector3.UP*.103,.061,LINEN,1.,12)
	_cup = china.place(yard,Vector3(2.48,.76,4.63))
	var other := _cup.duplicate() as MeshInstance3D
	yard.add_child(other)
	other.position = Vector3(.92,.76,4.65)
	var loaf := Shapes.new()
	loaf.oval(Vector3(0,.066,0),Vector3(.21,.096,.131),Color("bd682e"))
	for j in 3:
		var p := Vector3(-.12+.08*j,.149,-.064)
		loaf.rod(p,p+Vector3(.061,.0,.11),.011,LINEN)
	_bread = loaf.place(yard,BENCH+Vector3(.36,.78,.13))
	var plate := Shapes.new()
	plate.rod(Vector3.ZERO,Vector3.UP*.024,.152,LINEN,1.23,16)
	for j in 5:
		var a := TAU*j/5.
		var p := Vector3(.087,.049,0).rotated(Vector3.UP,a)
		plate.oval(p,Vector3(.041,.024,.05),Color("ffe09d"))
	_snack = plate.place(yard,Vector3(2.24,.76,4.16))
	var tray := Shapes.new()
	tray.box(Vector3.ZERO,Vector3(.54,.031,.33),OAK)
	tray.oval(Vector3(0,.073,0),Vector3(.192,.087,.123),Color("d58137"))
	_tray = tray.place(_elder,Vector3(0,.975,-.423))
	var bag := Shapes.new()
	bag.oval(Vector3.UP*.37,Vector3(.36,.42,.299),LINEN)
	bag.rod(Vector3.UP*.68,Vector3.UP*.87,.107,LINEN,1.64,10)
	bag.rod(Vector3.UP*.732,Vector3.UP*.764,.15,RED)
	_sack = bag.place(self,Passage.Country.RIDGE+Vector3(2.16,0,5.11))
	var page := Shapes.new()
	page.box(Vector3.ZERO,Vector3(.29,.008,.179),LINEN)
	for j in 5:
		page.box(Vector3(-.059,.007,.026*j-.049),Vector3(.119,.003,.005),JADE)
	for j in 5:
		page.oval(Vector3(.054,.008,-.026)+Vector3.RIGHT.rotated(Vector3.UP,j*TAU/5.)*.029,Vector3(.022,.006,.022),RED)
	page.rod(Vector3(.054,.007,-.026),Vector3(.096,.007,.068),.004,JADE)
	_reply_card = page.place(self)
	var flower := Shapes.new()
	for j in 5:
		flower.oval(Vector3.RIGHT.rotated(Vector3.UP,j*TAU/5.)*.044,Vector3(.035,.014,.035),Color("fff2cb"))
	flower.oval(Vector3.ZERO,Vector3(.029,.016,.029),Color("ec9842"))
	_blossom = flower.place(_child.hat,Vector3(-.194,.787,-.122))
	_blossom.rotation.x = -.73


func reset_simulation() -> void:
	_state = State.WORN
	_age = 0.
	_clock = 0.
	_lost = -1.
	_returns = 0
	_patched = false
	_protection = 0.
	_line = 0.
	_meal_day = -1
	_talked.clear()
	_meal_time = -1.
	_visitor = -1
	_hint_day = -1
	_reply = -1.
	_gain = 0.
	_stop = Vector3.INF
	_perched = false
	_spoken = -1
	_pigeon.hide()
	_answered = false
	_harvest = -1
	_milled = 0.
	_last = _story._now()
	_rise = -1.
	_hot = false
	_elder.position = WORK
	_elder.rotation = Vector3.ZERO
	_hat.reset_simulation()
	_wear()
	for obj: MeshInstance3D in [_cup,_snack,_tray,_bread,_sack,_stitch,_reply_card,_blossom]:
		obj.hide()
	garden.reset()
	eaves.reset()


func _wear() -> void:
	_state = State.WORN
	_child.hat.show()
	_stitch.visible = _patched
	_held.hide()
	_hat.parts[0].carrier = _child._coat
	_hat.parts[0].attachment = Transform3D(Basis.IDENTITY,Vector3.UP*.74)
	_hat.parts[0].regrow()
	_hat.parts[0].dormant = true
	_hat.hide()
	_protection = 3.


func snapshot() -> Dictionary:
	var loose := _state==State.LOOSE
	return {"nest":eaves.snapshot(),"garden":garden.snapshot(),"gain":_gain,"stop":_stop,"perched":_perched,"returns":_returns,"patched":_patched,"loose":loose,"lost":_lost,
		"repair":[_state,_age,_elder.position,_held.position],"meal":_meal_time,"day":_meal_day,"visitor":_visitor,"reply":_reply,"answer":_answered,
		"milled":_milled,"rise":_rise,"harvest":_harvest,"last":_last,"hot":_hot}


func restore(data: Dictionary) -> void:
	if data.is_empty():
		return
	garden.restore(data.garden)
	eaves.restore(data.nest)
	_returns = data.returns
	_patched = data.patched
	_lost = data.lost
	_meal_time = data.meal
	_meal_day = data.day
	_visitor = data.visitor
	_reply = data.reply
	_answered = data.answer
	_blossom.visible = _answered
	_gain = data.gain
	_stop = data.stop
	_perched = data.perched
	_milled = data.milled
	_rise = data.rise
	_harvest = data.harvest
	_last = data.last
	_hot = data.hot
	_stitch.visible = _patched
	var repair: Array = data.get("repair",[])
	if not repair.is_empty() and repair[0]>=State.LIFT:
		_state = repair[0]
		_age = repair[1]
		_elder.position = repair[2]
		_held.position = repair[3]
		_held.show()
		_child.hat.hide()
	elif data.loose:
		_state = State.LOOSE
		_child.hat.hide()
		_hat.show()
		_hat.parts[0].dormant = false


func _say(who: Node3D,key: String) -> void:
	if _story.caption_time>0. or _line>0.:
		return
	if key.begins_with("MEAL_"):
		if _talked.has(key):
			return
		_talked[key] = true
	_story.say(who,key)
	if _story.caption_time>0.:
		_line = 5.5


func _near(point: Vector3,radius := 6.) -> bool:
	return point.distance_squared_to(_story._home.system.camera.global_position)<radius*radius


func _wind(delta: float) -> void:
	var field := _story._home.system.field
	for person in _people:
		if person.is_visible_in_tree() and _near(person.global_position,22.):
			var air := field.disturbance(person.head.to_global(Vector3(0,.67,-.17)))
			if person.feel(air,delta) and _near(person.global_position):
				_story.remember("BREATH")
	var head := _child._coat.to_global(Vector3.UP*.74)
	if not _child._child.visible or _state!=State.WORN or _protection>0. or not _near(head,22.):
		return
	var gust := field.disturbance(head)
	if gust.length()<2.25+minf(1.8,_returns*.65):
		return
	_child.hat.hide()
	_hat.show()
	var part := _hat.parts[0]
	part.dormant = false
	part.lift(null)
	part.pose = Transform3D(_child._coat.global_basis,head)
	part.velocity = gust.limit_length(5.4)+Vector3.UP*1.68
	_state = State.LOOSE
	_lost = _story._now()
	_age = 0.
	_say(_child._child,"HAT_AGAIN" if _returns else "HAT_FLY")


func _walk(target: Vector3,focus: Vector3,delta: float,carry := false) -> bool:
	_elder.work(target,focus,_clock,delta,false,carry)
	_elder.parcel.hide()
	return _elder.position.distance_to(target)<.062


func _hat_story(delta: float) -> bool:
	if _state==State.WORN:
		return false
	_age += delta
	var kid := _child._child
	var yard := _child.yard
	var part := _hat.parts[0]
	if _state==State.LOOSE:
		_hat.advance(_story._home.system.field,delta)
		var point := part.pose.origin
		var local := yard.to_local(point)
		if part.current or part.state==Parts.State.ATTACHED:
			return false
		if part.state==Parts.State.REGROWING:
			_wear()
			return false
		if _age>1. and kid.visible and point.distance_to(kid.global_position+Vector3.UP*1.19)<.74:
			_returns += 1
			_wear()
			_child.greeting = 1.45
			_say(kid,"HAT_DIRECT")
			if _near(point):
				_story.remember("HAT_BACK")
			return false
		if part.state!=Parts.State.RESTING:
			return false
		var by_desk := absf(local.x-1.7)<1. and absf(local.z-4.4)<.56
		var reachable := local.z>4.95 and local.z<7.5 and local.x>-.18 and local.x<5.9 and absf(local.y)<.33
		if not (by_desk or reachable) or not _elder.visible:
			return false
		if _age<2.6 or (not by_desk and part.placed):
			return false
		var target := Vector3(local.x,.05,5.15 if by_desk else local.z+.38)
		if not _walk(target,local,delta):
			return true
		_state = State.LIFT
		_age = 0.
		_hat.hide()
		part.regrow()
		part.dormant = true
		_held.show()
		_held.global_position = point
		_say(_elder,"MEND")
	if _state==State.LIFT:
		_elder.chest.rotation.x = -.88*(1.-smoothstep(.3,1.3,_age))
		_held.position = _held.position.lerp(Vector3(0,.99,-.426),minf(1.,delta*4.))
		for arm in _elder.arms:
			arm.rotation.x = .75
		if _age>1.55:
			_state = State.WALK
		return true
	var ready := _child._available() and kid.position.distance_to(_child._start)<.42 and kid.visible
	var focus := yard.to_local(kid.global_position)
	if not ready:
		_walk(WORK,BENCH,delta,true)
		return true
	if _state==State.WALK:
		if _walk(TALK,focus,delta,true):
			_state = State.GIVE
			_age = 0.
			_say(_elder,"MEND_DONE")
		return true
	_walk(TALK,focus,delta,true)
	var u := smoothstep(.55,2.21,_age)
	_held.global_position = _elder.to_global(Vector3(0,1.,-.42)).lerp(_child._coat.to_global(Vector3.UP*.74),u)+Vector3.UP*.29*sin(u*PI)
	_child.greeting = .65
	if _age>=2.21:
		_patched = true
		_returns += 1
		_wear()
		if _near(kid.global_position,10.):
			_story.remember("RIBBON")
	return true


func _kitchen(now: float,delta: float) -> void:
	var elapsed := maxf(0.,now-_last)
	_last = now
	var day := floori(now/24.)
	var hour := fposmod(now,24.)
	var mill := _story.coast.rotor.global_position
	var pushed := _story.coast._speed>.49
	if _harvest!=day:
		_harvest = day
		_milled = 0.
		_rise = -1.
		_hot = false
	# The mill reaches the daily batch on its own by late afternoon.
	_milled = minf(1.,maxf(_milled,clampf((hour-7.)/9.,0.,1.))+(delta*.076 if pushed and hour>=7. else 0.))
	if _milled>=1. and _rise<0.:
		_rise = minf(now,day*24.+16.)+.84
		_hot = hour<16.
	_sack.visible = _milled>.34 and hour<18.
	_sack.scale.y = maxf(.1,_milled)
	if pushed and _near(mill,12.) and _milled>=1.:
		_story.remember("FLOUR")
	if _rise>now and _story._home.system.field.disturbance(_bread.global_position).length()>.43:
		_rise -= delta*.058
		_hot = true
	var ready := _rise>0. and now>=_rise
	_bread.visible = _rise>0. and hour<20. and _meal_day!=day
	_bread.scale.y = .31+.69*smoothstep(_rise-.84,_rise,now)
	if _meal_day!=day and (ready or garden.shared_at>day*24.+6.) and hour>=15. and hour<21.:
		_meal_day = day
		_talked.clear()
		_meal_time = now if elapsed<1. else minf(now,day*24.+16.84)
		_visitor = _returns
	var after := now-_meal_time
	_snack.visible = garden.served>0 and now-garden.shared_at<7.
	_cup.visible = _visitor>0 and _meal_day==day and hour<21. and after>.12
	if _near(_snack.global_position,4.) and _snack.visible:
		_story.remember("HONEY_PEAR" if garden._honey else "HALVES")
	if _cup.visible and _near(_cup.global_position,4.):
		_story.remember("SECOND_CUP")


func _routine(delta: float,now: float) -> void:
	var hour := fposmod(now,24.)
	var day := floori(now/24.)
	var at_table := day==_meal_day and now-_meal_time<1.47 and _child._available() and _child._child.position.distance_to(_child._start)<.52
	var kid := _child._child
	_tray.hide()
	if hour<6. or hour>20.8:
		if _elder.visible:
			var door := DOOR if _elder.position.x<.6 else Vector3(.24,.05,5.43)
			if _walk(door,DOOR,delta) and door==DOOR:
				_elder.hide()
		return
	_elder.show()
	if at_table:
		var arrived := _walk(TALK,Vector3(1.35,1.,5.1),delta,true)
		_tray.show()
		if arrived and _child._available() and kid.visible and _near(kid.global_position,9.):
			var since := now-_meal_time
			if _answered and now-_reply>18.:
				if since<.25:
					_say(kid,"ISLAND_AUNT")
				elif since<.54:
					_say(_elder,"ISLAND_TWINS")
				elif since<.86:
					_say(kid,"ISLAND_IDENTICAL")
				elif since<1.18:
					_say(_elder,"ISLAND_LEFT")
					_story.remember("SISTERS")
			elif since<.19:
				_say(_elder,"MEAL_HONEY" if garden._honey and _snack.visible else ("MEAL_PEAR" if _snack.visible else ("MEAL_EARLY" if _hot else "MEAL_FIRST")))
			elif since<.38:
				_say(kid,"MEAL_TWO" if _visitor>0 else "MEAL_QUESTION")
			elif since<.62:
				_say(_elder,"MEAL_STAY" if _visitor>0 else "MEAL_OTHER")
			elif since<.86:
				_say(kid,"MEAL_BOAT" if _story._home.launch>=0. else "MEAL_SILENCE")
			elif since<1.08:
				_say(_elder,"MEAL_WATER")
			kid.rotation.y = lerp_angle(kid.rotation.y,_child.yard.rotation.y-1.31,delta*3.)
		return
	if _child._available():
		kid.rotation.y = lerp_angle(kid.rotation.y,_child.yard.rotation.y,minf(1.,delta*3.))
	if _elder.position.z<4.95 and _elder.position.x<.6:
		_walk(Vector3(.24,.05,5.43),WORK,delta)
		return
	if _elder.free_time(delta):
		return
	if _walk(WORK,BENCH,delta):
		_elder.chest.rotation.x = -.31
		_elder.forearms[1].rotation.x = 1.04+.33*sin(_clock*5.)
		_thread.rotation.y = .15*sin(_clock*.83)
		if _near(_elder.global_position,5.) and _hint_day!=day and _line<=0. and _story.caption_time<=0.:
			_hint_day = day
			_say(_elder,"MENDER_LATE" if _patched else "MENDER_FIRST")


func _physics_process(delta: float) -> void:
	_clock += delta
	_line -= delta
	_protection -= delta
	var now := _story._now()
	garden.advance(delta)
	eaves.advance(delta)
	_kitchen(now,delta)
	_tray.hide()
	if not _hat_story(delta):
		_routine(delta,now)
	_wind(delta)
	_letter(now,delta)


var _pigeon: MeshInstance3D
var _stop := Vector3.INF
var _perched := false
var _gain := 0.
var _spoken := -1


func _courier() -> void:
	var body := Shapes.new()
	body.oval(Vector3.ZERO,Vector3(.097,.1,.191),Color("677888"))
	body.oval(Vector3(0,.093,-.124),Vector3(.067,.092,.073),JADE)
	body.rod(Vector3(0,.093,-.184),Vector3(0,.089,-.242),.023,LINEN,.12)
	body.box(Vector3(0,0,.169),Vector3(.126,.023,.163),Color("354151"))
	for side: int in [-1,1]:
		body.oval(Vector3(side*.057,.122,-.158),Vector3.ONE*.011,LINEN,0.,6)
	_pigeon = body.place(self)
	for side: int in [-1,1]:
		var wing := Shapes.new()
		var elbow := Vector3(.194*side,.03,.013)
		wing.quad(Vector3(0,0,-.09),elbow-Vector3.BACK*.096,elbow+Vector3.BACK*.124,Vector3(0,0,.126),Color("adb3b9"))
		for j in 7:
			var p := elbow+Vector3(0,0,-.08+.029*j)
			wing.rod(p,p+Vector3(side*(.243-.018*j),-.057,.117),.024,Color("485663"),.35)
		wing.place(_pigeon)
	_pigeon.hide()


func _letter(now: float,delta: float) -> void:
	if not _story._lit:
		return
	if _reply<0.:
		_reply = now
	var age := now-_reply+_gain
	var origin := _story._keeper.global_position+Vector3(0,1.32,-.32)
	var desk := _child.yard.to_global(Vector3(1.73,.775,4.28))
	if age<.22:
		_reply_card.show()
		_reply_card.global_position = origin
		_reply_card.rotation.x = .54
		_story._keeper.forearms[0].rotation.x = 1.89
		_story._keeper.forearms[1].rotation.x = 1.67+.15*cos(_clock*11.)
		return
	if not _stop.is_finite():
		_stop = Passage.BERTH+Vector3(0,8.,0)
		var best := 820.
		for j in garden._roots.size():
			var root := garden._roots[j]
			if now-garden._dates[j]<14. or root.distance_squared_to(desk)>best:
				continue
			best = root.distance_squared_to(desk)
			_stop = root+Vector3(-.12,1.96,.019)
			_perched = true
	var end := 2.52 if _perched else 2.07
	if age<end:
		var start := .22
		var split := 1.69 if _perched else .81
		var pause := .44 if _perched else 0.
		var first := age<split
		var resting := age>=split and age<split+pause
		var a := origin if first else _stop
		var b := _stop if first else desk+Vector3.UP*.16
		var u := clampf((age-start)/(split-start) if first else (age-split-pause)/(end-split-pause),0.,1.)
		var height := 4. if _perched and not first else 42.
		_pigeon.position = a.lerp(b,u)+Vector3.UP*height*sin(PI*u)
		_pigeon.rotation.y = atan2(a.x-b.x,a.z-b.z)
		_pigeon.show()
		_reply_card.show()
		_reply_card.rotation = _pigeon.rotation
		_reply_card.scale = Vector3.ONE*.46
		_reply_card.global_position = _pigeon.to_global(Vector3(0,.068,-.236))
		for side in 2:
			var wing := _pigeon.get_child(side) as Node3D
			wing.rotation.z = (-1.31 if resting else sin(_clock*18.)*.69)*(1 if side else -1)
		var air := _story._home.system.field.disturbance(_pigeon.position)
		_gain = clampf(_gain+delta*.014*(air.length() if resting else air.dot(a.direction_to(b))),-.14,.38)
		if resting and _near(_stop,8.):
			_story.remember("ROOST")
		return
	_pigeon.hide()
	_reply_card.scale = Vector3.ONE
	_reply_card.global_position = desk
	_reply_card.rotation = Vector3(0,.12+_child.yard.rotation.y,0)
	_reply_card.show()
	if _child._available() and _child._child.visible:
		_answered = true
		_blossom.show()
		if _near(desk,6.):
			_story.remember("PETAL_REPLY")
			if _spoken!=_child.yard.land.daylight.day and _story.caption_time<=0. and _line<=0.:
				_say(_child._child,"REPLY_TREE" if _perched else "REPLY")
				_spoken = _child.yard.land.daylight.day
