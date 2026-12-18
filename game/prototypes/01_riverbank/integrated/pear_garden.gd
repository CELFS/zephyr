extends RefCounted

const Spray := preload("../water/spray.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Art := preload("seed_islands.gd")
const Shapes := preload("shapes.gd")
const House := preload("household.gd")
const Birds := preload("river_birds.gd")
const Bees := preload("apiary.gd")
const LIMIT := 6
const CROP := 3
const PETALS := 18
const BOWL := Vector3(1.26,.76,4.11)
const GOLD := Color("f9b748")
const LEAF := Color("779639")
var home: House
var fruit: Parts
var petals: Parts
var _wet := PackedByteArray()
var _sets := PackedInt32Array()
var _count := PackedInt32Array()
var _refresh_at := 0.
var _sweet := false
var _soil: Callable
var _note: Callable
var _trees: Array[Node3D] = []
var _roots := PackedVector3Array()
var _dates := PackedFloat64Array()
var _next := PackedFloat64Array()
var _birds: Birds
var _bees: Bees
var _mesh: Mesh
var _flowers: Mesh
var _scan := 0.
var served := 0
var shared_at := -100.
var _honey := false


func setup(house: House,soil: Callable,note: Callable) -> void:
	home = house
	_soil = soil
	_note = note
	fruit = home.system.plants.get_node("Pears") as Parts
	petals = home.system.plants.get_node("PearPetals") as Parts
	var spray := home.system.plants.get_node("Spray") as Spray
	spray.landed.connect(_water)
	var petal := Shapes.new()
	petal.oval(Vector3.ZERO,Vector3(.041,.008,.065),Art.MILK,.26,6)
	petal.oval(Vector3(.006,.002,.037),Vector3(.022,.009,.023),Color("f4bd76"),.2,5)
	_birds = home.system.get_node("../Birds") as Birds
	_bees = home.system.get_node("../Apiary") as Bees
	var pear := Shapes.new()
	pear.oval(Vector3.ZERO,Vector3(.077,.081,.077),GOLD)
	pear.oval(Vector3(0,.056,.008),Vector3(.054,.069,.051),GOLD.lightened(.07))
	pear.rod(Vector3.UP*.11,Vector3(.021,.166,0),.008,Art.WOOD)
	pear.oval(Vector3(-.034,.127,0),Vector3(.046,.009,.022),LEAF,.33,6)
	var dish := Shapes.new()
	dish.rod(Vector3.ZERO,Vector3.UP*.07,.13,House.INK,1.54,16)
	dish.rod(Vector3.UP*.069,Vector3.UP*.079,.204,Art.MILK,1.,16)
	dish.place(home.village.child.yard,BOWL)
	_mesh = Art.tree(1,false)
	var blossom := Shapes.new()
	for i in 33:
		var p := Vector3(.84-.011*(i%9),1.08+.077*(i%12),0).rotated(Vector3.UP,i*2.4)
		for k in 5:
			var center := p+Vector3.RIGHT.rotated(Vector3.FORWARD,k*TAU/5.)*.035
			blossom.oval(center,Vector3(.03,.034,.024),Art.MILK,0.,5)
		blossom.oval(p,Vector3.ONE*.021,GOLD,0.,4)
	_flowers = blossom.finish()
	var rng := RandomNumberGenerator.new()
	rng.seed = 140
	for j in LIMIT+1:
		var carrier: Node3D = home.village.child.yard
		if j>0:
			var tree := MeshInstance3D.new()
			tree.mesh = _mesh
			tree.visibility_range_end = 105.
			home.village.add_child(tree)
			_trees.append(tree)
			carrier = tree
			var flowers := MeshInstance3D.new()
			flowers.mesh = _flowers
			flowers.visibility_range_end = 55.
			tree.add_child(flowers)
			var perch := Marker3D.new()
			perch.position = Vector3(-.12,1.87,.019)
			tree.add_child(perch)
			for k in PETALS:
				var pos := Vector3(.84-.011*(k%9),1.08+.077*(k%12),0).rotated(Vector3.UP,k*2.4)
				petals.attach(tree,Transform3D(Basis(Vector3.FORWARD,k*.77),pos),Color.WHITE,rng)
		for k in CROP:
			var offset := BOWL+Vector3(.093,.145,0).rotated(Vector3.UP,TAU*k/CROP)
			if j>0:
				offset = Vector3(.96-k*.052,.87+.23*k,0).rotated(Vector3.UP,k*2.398+1.)
			fruit.attach(carrier,Transform3D(Basis.IDENTITY,offset),Color.WHITE,rng)
			fruit.parts.back().sensitivity = 1.12
	fruit.response = fruit.response.duplicate()
	fruit.response.fall_speed = 3.1
	fruit.response.lift_speed = .8
	fruit.response.tumble = .72
	fruit.response.clearance = .078
	fruit.prepare(pear.finish(),home.system.field.player)
	fruit.settled.connect(_settled)
	petals.prepare(petal.finish(),home.system.field.player)
	petals.settled.connect(_pollinate)
	_bees.visited.connect(_pollinated)


func _now() -> float:
	return (home.village.sky.day-1)*24.+home.village.sky.hour


func reset() -> void:
	_roots.clear()
	_wet.resize(LIMIT)
	_wet.fill(0)
	_sets.resize(LIMIT)
	_sets.fill(-1)
	_count.resize(LIMIT)
	_count.fill(0)
	_sweet = false
	petals.reset_simulation()
	for piece in petals.parts:
		piece.dormant = true
	_dates.clear()
	_next.resize(fruit.parts.size())
	_next.fill(0.)
	served = 0
	shared_at = -100.
	_honey = false
	_scan = 0.
	for tree in _trees:
		var perch := tree.get_child(1) as Marker3D
		_birds.saplings.erase(perch)
		_bees.visit.erase(perch)
		tree.hide()
		tree.position = Vector3.DOWN*25.
	fruit.reset_simulation()
	for j in fruit.parts.size():
		fruit.parts[j].dormant = j>=CROP


func snapshot() -> Dictionary:
	return {"wet":_wet,"sets":_sets,"count":_count,"sweet":_sweet,"roots":_roots,"dates":_dates,"next":_next,"served":served,"meal":shared_at,"honey":_honey}


func restore(data: Dictionary) -> void:
	if data.is_empty():
		return
	_roots = data.roots
	_wet = data.wet
	_sets = data.sets
	_count = data.count
	_sweet = data.sweet
	_dates = data.dates
	_next = data.next
	served = data.served
	shared_at = data.meal
	_honey = data.honey
	for j in _next.size():
		if _next[j]>0.:
			fruit.parts[j].dormant = true
	_refresh()


func _settled(piece: Parts.Part,support: CollisionObject3D) -> void:
	var index := fruit.parts.find(piece)
	var point := piece.pose.origin
	var local := home.village.child.yard.to_local(point)
	var now := _now()
	var kitchen := absf(local.x+1.07)<.77 and absf(local.z-1.05)<.49 and absf(local.y-1.04)<.15
	var porch := absf(local.x-1.7)<.96 and absf(local.z-4.4)<.51 and absf(local.y-.84)<.16
	if piece.placed and (kitchen or (index>=CROP and porch)):
		served += 1
		shared_at = now
		_honey = home.honey or _sweet
	elif support==home.village.valley.get_node("Terrain") and _roots.size()<LIMIT:
		var soil: Vector3 = _soil.call(point)
		if not soil.is_finite():
			return
		for other in _roots:
			if other.distance_to(soil)<2.55:
				return
		_roots.append(soil)
		_dates.append(now)
		_refresh()
	else:
		return
	piece.regrow()
	piece.dormant = true
	_next[index] = now+(24. if index>=CROP else 12.)


func _refresh() -> void:
	var now := _now()
	var eye := home.system.camera.global_position
	for j in _roots.size():
		var tree := _trees[j]
		var age := maxf(0.,now-_dates[j])
		var season := fposmod(age,48.)
		var cycle := floori(age/48.)
		var set_fruit := cycle==_sets[j]
		var first := 14. if set_fruit else 19.
		var bloom := season>=7. and season<first and home.system.field.climate.season.w<.47
		var ripe := season>=first and season<42. and home.system.field.climate.season.w<.57
		tree.position = _roots[j]
		tree.show()
		tree.scale = Vector3.ONE*(.18+.82*smoothstep(0.,19.,age))
		tree.get_child(0).visible = bloom
		var perch := tree.get_child(1) as Marker3D
		if age>=12. and not _birds.saplings.has(perch):
			_birds.saplings.append(perch)
		if bloom and tree.position.distance_squared_to(Bees.HIVE)<900. and not _bees.visit.has(perch):
			_bees.visit.append(perch)
		elif not bloom:
			_bees.visit.erase(perch)
		if eye.distance_squared_to(tree.position)<24. and (age<7. or bloom or ripe):
			_note.call("PEAR_FRUIT" if ripe else ("PEAR_FLOWER" if bloom else "PEAR_ROOT"))
		for k in CROP:
			_offer((j+1)*CROP+k,ripe and (set_fruit or k!=2),now)
		for k in PETALS:
			var piece := petals.parts[j*PETALS+k]
			if piece.state in [Parts.State.ATTACHED,Parts.State.REGROWING]:
				if bloom and piece.dormant:
					piece.regrow()
				if not bloom and not piece.dormant:
					petals.multimesh.set_instance_transform(j*PETALS+k,Transform3D(Basis.IDENTITY,Vector3.DOWN*40.))
				piece.dormant = not bloom
	for j in CROP:
		_offer(j,true,now)


func _offer(index: int,ripe: bool,now: float) -> void:
	var piece := fruit.parts[index]
	if piece.state in [Parts.State.AIRBORNE,Parts.State.RESTING]:
		return
	if not ripe or _next[index]>now:
		piece.dormant = true
	elif piece.dormant:
		piece.dormant = false
		piece.regrow()
		piece.age = .89


func advance(delta: float) -> void:
	_scan -= delta
	if absf(_now()-_refresh_at)>.2:
		_scan = 0.
	if _scan<=0.:
		_scan = .38
		_refresh_at = _now()
		_refresh()
	petals.advance(home.system.field,delta)
	fruit.advance(home.system.field,delta)
	for i in fruit.parts.size():
		if fruit.parts[i].dormant:
			fruit.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3.DOWN*40.))


func _water(point: Vector3) -> void:
	for j in _roots.size():
		if _wet[j] or point.distance_squared_to(_roots[j])>2.25:
			continue
		_wet[j] = 1
		_dates[j] -= clampf(7.1-(_now()-_dates[j]),0.,7.1)
		_scan = 0.


func receive_pollen(j: int) -> void:
	_sets[j] = floori((_now()-_dates[j])/48.)


func _pollinated(flower: Node3D) -> void:
	var j := _trees.find(flower.get_parent())
	if j<0 or j>=_roots.size() or not _trees[j].get_child(0).visible:
		return
	_count[j] += 1
	receive_pollen(j)
	if _count[j]>=2:
		_sweet = true
		home.honey = true
		home.jar.show()


func _pollinate(piece: Parts.Part,_support: CollisionObject3D) -> void:
	var source := floori(float(petals.parts.find(piece))/PETALS)
	var point := piece.pose.origin
	for j in _roots.size():
		if j==source or not _trees[j].get_child(0).visible:
			continue
		if point.distance_squared_to(_roots[j])<2.56:
			receive_pollen(j)
			if home.system.camera.global_position.distance_squared_to(point)<49.:
				_note.call("PEAR_WIND")
			piece.regrow()
			return
