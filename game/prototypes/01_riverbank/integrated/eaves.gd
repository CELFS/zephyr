extends RefCounted

const Shapes := preload("shapes.gd")
const Passage := preload("passage.gd")
const Birds := preload("river_birds.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const STRAW := Color("c58b4a")
const THREAD := Color("d14c31")
const PETAL := Color("fff2cf")
const LEDGE := Vector3(2.84,2.53,2.59)
var _story: Passage
var _finch: Node3D
var _twine: MeshInstance3D
var _lining: MeshInstance3D
var _rim: Array[MeshInstance3D] = []
var _young: Array[Node3D] = []
var _eggs: MeshInstance3D
var _from := Vector3.ZERO
var _side := Vector3.ZERO
var _age := 0.
var _u := 0.
var _out := false
var _since := -1.
var _trips := 0
var _white := false
var _lining_flower: MeshInstance3D
var _shelter := Vector3.ZERO
var _petals: Parts


func build(story: Passage,birds: Birds) -> void:
	_story = story
	var child := story._home.village.child
	_petals = story._home.system.plants.get_node("PearPetals") as Parts
	_finch = birds._finches[1].bird.duplicate() as Node3D
	story.add_child(_finch)
	var shelf := Shapes.new()
	shelf.box(LEDGE-Vector3(0,.086,.096),Vector3(.69,.065,.75),Color("874b32"))
	for side: int in [-1,1]:
		shelf.rod(LEDGE+Vector3(.24*side,-.096,.16),LEDGE+Vector3(.24*side,-.49,-.46),.032,STRAW)
	shelf.support(child.yard)
	_shelter = child.yard.to_global(LEDGE)
	for i in 4:
		var rim := Shapes.new()
		for j in 21:
			var axis := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/21.)
			var mid := axis*(.155+i*.021)+Vector3.UP*(i*.039-.035)
			var tip := axis.cross(Vector3.UP)*(.11+.039*sin(j*44.))
			rim.rod(mid-tip,mid+tip+Vector3.UP*.014,.019,STRAW.darkened(.21+.17*cos(j*13.+i)),.6)
		_rim.append(rim.place(story,_shelter))
	var yarn := Shapes.new()
	for j in 15:
		var p := Vector3.RIGHT.rotated(Vector3.UP,j*.39)*.225
		var q := p.rotated(Vector3.UP,.41)
		yarn.rod(p+Vector3.UP*.082,q+Vector3.UP*.074,.009,THREAD)
	var end := Vector3(.14,.081,.167)
	yarn.rod(end,end+Vector3(.05,-.21,.21),.009,THREAD)
	yarn.rod(end+Vector3(.05,-.21,.21),end+Vector3(.102,-.42,.24),.008,THREAD)
	_lining = yarn.place(story,_shelter)
	var down := Shapes.new()
	for j in 12:
		var dot := Vector3(.187,.097,0).rotated(Vector3.UP,j*TAU/12.)
		down.oval(dot,Vector3(.051,.013,.032),PETAL,.4*sin(j),5)
	_lining_flower = down.place(story,_shelter)
	var string := Shapes.new()
	for j in 8:
		var p := Vector3(j*.024,-.023*sin(j*.62),.011*j)
		string.rod(p,p+Vector3(.028,-.013*cos(j*.62),.012),.009,THREAD)
	_twine = string.place(_finch,Vector3(0,.14,-.206))
	var shells := Shapes.new()
	for j in 2:
		var bird := birds._finches[j].bird.duplicate() as Node3D
		story.add_child(bird)
		bird.position = _shelter+Vector3(.14*j-.07,.02,0)
		bird.rotation.y = child.yard.rotation.y+PI+.49*j
		for k in 2:
			bird.get_child(k).hide()
		_young.append(bird)
		shells.oval(Vector3(.14*j-.07,.043,0),Vector3(.048,.064,.048),Color("b8dcce"))
	_eggs = shells.place(story,_shelter)
	_petals.settled.connect(_catch)


func _catch(piece: Parts.Part,_surface: CollisionObject3D) -> void:
	if piece.pose.origin.distance_to(_shelter)<.81:
		_line_nest()


func _line_nest() -> void:
	if _white:
		return
	_white = true
	_lining_flower.show()
	if _story._home.system.camera.global_position.distance_to(_shelter)<9.:
		_story.remember("NEST_PETAL")


func reset() -> void:
	_age = 0.
	_u = 0.
	_out = false
	_since = _story._now()+.18
	_trips = 0
	_white = false
	_lining_flower.hide()
	_side = Vector3.ZERO
	for bird in _young:
		for k in 2:
			bird.get_child(k).hide()
	_finch.position = _bow()
	_finch.rotation = Vector3.ZERO
	_from = _finch.position


func snapshot() -> Dictionary:
	return {"since":_since,"trips":_trips,"white":_white}


func restore(data: Dictionary) -> void:
	if not data.is_empty():
		_since = data.since
		_trips = data.trips
		_white = data.white
		_lining_flower.visible = _white


func _bow() -> Vector3:
	return _story._home.village.child.river.boat.to_global(Vector3(0,.301,-.646))


func advance(delta: float) -> void:
	var field := _story._home.system.field
	var now := _story._now()
	var time := field.elapsed
	var eye := field.player.global_position
	var near := eye.distance_squared_to(_shelter)<30.
	_age += delta
	var wind := field.disturbance(_finch.position)
	var bow := _bow()
	if bow.distance_squared_to(_shelter)>1050.:
		bow = _story._home.village.child._shore+Vector3.UP*.72
	var away := _story._home.village.sky.night>.55
	var target := bow if _out else _shelter+Vector3(.18,.11,.15)
	if _u==0.:
		if not _out:
			_finch.position = bow
		_finch.rotation.y += sin(time*3.86)*delta*.52
		if (_age>(5. if _trips==0 else 14.) or wind.length()>.8) and (not away or not _out):
			_from = _finch.position
			_u = .001
	if _u>0.:
		var dir := _from.direction_to(target)
		_u = minf(1.,_u+delta*clampf(3.7+wind.dot(dir),1.6,7.)/maxf(1.,_from.distance_to(target)))
		_side = _side.lerp(wind.slide(dir).limit_length(2.4),minf(1.,delta*3.))
		var arch := sin(PI*_u)
		_finch.position = _from.lerp(target,_u)+arch*(Vector3.UP*3.81+_side)
		_finch.rotation.y = atan2(-dir.x,-dir.z)
		_finch.rotation.z = arch*sin(_u*TAU)*.29
		if _u>=1.:
			if not _out:
				_trips += 1
				if _since<0.:
					_since = now
			_out = not _out
			_age = 0.
			_u = 0.
	for j in 2:
		var wing := _finch.get_child(j) as Node3D
		wing.visible = _u>0.
		wing.rotation.z = sin(time*31.)*(1. if j else -1.)
	_twine.visible = not _out and _trips<4
	if near and not _white:
		for piece in _petals.parts:
			if not piece.dormant and piece.pose.origin.distance_squared_to(_shelter)<.5:
				_line_nest()
				break
	var hours := maxf(0.,now-_since) if _since>=0. else 0.
	var turns := maxi(_trips,mini(4,floori(hours/3.)+1))
	if hours>=3.:
		_trips = maxi(_trips,turns)
	for j in 4:
		_rim[j].visible = turns>j
	_lining.visible = turns>=2
	var hatch := 26. if _white else 36.
	_eggs.visible = turns>=4 and hours>=12. and hours<hatch
	for j in 2:
		var bird := _young[j]
		bird.position = _shelter+Vector3(.14*j-.07,.02,0)
		bird.visible = hours>=hatch
		if bird.visible:
			var growth := smoothstep(hatch,hatch+22.,hours)
			bird.scale = Vector3.ONE*(.53+.41*growth)
			bird.rotation.x = -.17+.29*sin(time*4.+j)
			if growth>=1.:
				var u := smoothstep(0.,1.,maxf(0.,hours-hatch-22.-j*.12)*10.)
				var perch := _story._home.village.child.yard.to_global(Vector3(-.35,2.46,5.15))
				bird.position = (_shelter+Vector3(.14*j-.07,.02,0)).lerp(perch+_story._home.village.child.yard.basis.x*j*.31,u)+Vector3.UP*.57*sin(u*PI)
				for k in 2:
					var wing := bird.get_child(k) as Node3D
					wing.visible = u>0. and u<1.
					wing.rotation.z = sin(time*29.)*(1. if k else -1.)
	if near:
		if hours>=hatch:
			_story.remember("NESTLING")
		elif _trips>0:
			_story.remember("RED_THREAD")
