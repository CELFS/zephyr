extends Node3D

const Land := preload("landscape.gd")
const Library := preload("wildbank.glb")
const Paths := preload("footpaths.gd")
const Grove := preload("year_grove.gd")
const Wind := preload("res://player/wind_input.gd")
const TYPES := [&"Oxeye",&"Poppy",&"Cornflower"]
const LIMIT := 72
const PALETTE := [Color("fff5d8"),Color("ee6745"),Color("8d9ae1")]
signal memory(key: String)
var beds := PackedVector4Array()
var trail := PackedVector4Array()
var basket := PackedInt32Array()
var echoes := preload("refrain_music.gd").new()
var _sung := -1
var _pause := .0
var seeds := 0
var hint := ""
var traces := preload("wind_traces.gd").new()
var _sprouts: Array[MeshInstance3D] = []
var _flowers: Dictionary[StringName,Mesh] = {}
var _batches: Array[MultiMeshInstance3D] = []
var _wings: Array[MeshInstance3D] = []
var _paths: Paths
var _grove: Grove
var _wind: Wind
var _tick := .0
var _growth := .0
var _hold := .0
var _count := 3
var _last := Vector3.INF
var _perch := Vector3.INF
var _turn := 0
var _winter := false


func _soil(p: Vector3) -> bool:
	return absf(p.x)<390. and absf(p.z)<390. and (p.z<181. or p.y>4.3) and _paths.land.plantable(p) and not _paths.overlaps_trail(p,.26) and not _paths.land.cultivated(p,.51)


func setup(paths: Paths,grove: Grove,wind: Wind) -> void:
	_paths = paths
	_wind = wind
	add_child(echoes)
	add_child(traces)
	traces.setup(wind.field)
	_grove = grove
	var foliage := (paths.land.get_node("../Landscape") as Land).foliage
	var kit := Library.instantiate()
	for part: MeshInstance3D in kit.get_children():
		var mesh := part.mesh.duplicate() as ArrayMesh
		mesh.surface_set_material(0,foliage)
		_flowers[part.name] = mesh
	kit.free()
	for i in 3:
		var butterfly := MeshInstance3D.new()
		butterfly.mesh = _flowers[&"Swallowtail"]
		var silk := ShaderMaterial.new()
		silk.shader = preload("swallowtail.gdshader")
		butterfly.material_override = silk
		butterfly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		butterfly.hide()
		add_child(butterfly)
		_wings.append(butterfly)
	var anchors := [Vector2(-5.7,3.7),Vector2(4.4,-3.),Vector2(-9.8,-5.),Vector2(6.,15.),Vector2(-4.,8.)]
	for j in grove.plots.size():
		if j%2==0:
			var p := grove.plots[j].position
			anchors.append(Vector2(p.x,p.z))
	for j in anchors.size(): _drift(anchors[j],j)
	var trees := paths.land.get_node("Vegetation").get_children()
	trees.append(paths.land.get_node("../Plants/NearTree"))
	for tree: Node3D in trees:
		if paths.land.water_distance(tree.global_position)>6.: continue
		var crown := tree.get_node("LowerCrown") as MeshInstance3D
		var fronds: Array[Transform3D] = []
		for i in 9:
			var angle := i*2.4
			var root := crown.to_global(Vector3(.64*cos(angle),-.11,.62*sin(angle)))
			var length := minf(.91+.16*cos(i*2.39),(root.y-tree.global_position.y)*.44)
			if length>.35: fronds.append(Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*length),root))
		_batch(&"Willow",fronds)


func _batch(key: StringName,poses: Array[Transform3D]) -> void:
	if poses.is_empty(): return
	var patch := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = _flowers[key]
	batch.instance_count = poses.size()
	patch.multimesh = batch
	patch.position = poses[0].origin
	for j in poses.size():
		var pose := poses[j]
		pose.origin -= patch.position
		batch.set_instance_transform(j,pose)
	patch.visibility_range_end = 32.
	patch.extra_cull_margin = .68
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patch)
	_batches.append(patch)


func detail(distance: float) -> void:
	for patch in _batches: patch.visibility_range_end = distance
	_count = 1 if distance<25. else 3


func _drift(at: Vector2,index: int) -> void:
	var kind := index%3
	var flowers: Array[Transform3D] = []
	var grass: Array[Transform3D] = []
	for j in 21:
		var a := index*3.71+j*2.4
		var step := Vector2(cos(a),sin(a)*.67).rotated(index*.97)
		var p := _paths.ground(at+step*sqrt(float(j))*.53)
		if not _soil(p): continue
		var pose := Transform3D(Basis(Vector3.UP,a).scaled(Vector3.ONE*(.93+.23*sin(a*5.))),p)
		if j<12:
			if flowers.is_empty(): beds.append(Vector4(p.x,p.y,p.z,kind))
			flowers.append(pose)
		else: grass.append(pose)
	_batch(TYPES[kind],flowers)
	_batch(&"Foxtail",grass)


func snapshot() -> Dictionary:
	return {"roots":trail.duplicate(),"seeds":seeds,"basket":basket.duplicate(),"turn":_turn}


func valid(data: Variant) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	if not data.get("roots") is PackedVector4Array or data.roots.size()>LIMIT: return false
	if not data.get("basket") is PackedInt32Array or data.basket.size()>3: return false
	if not data.get("seeds") is int or data.seeds<0 or data.seeds>9: return false
	if not data.get("turn") is int or data.turn<0 or data.basket.is_empty()!=(data.seeds==0): return false
	for colour in data.basket:
		if colour<0 or colour>=TYPES.size(): return false
	for root: Vector4 in data.roots:
		if not root.is_finite() or root.w not in [0.,1.,2.]: return false
	return true


func restore(data: Dictionary) -> void:
	_sung = -1
	_pause = .0
	echoes.clear()
	for node in _sprouts: node.queue_free()
	_sprouts.clear()
	trail = data.get("roots",PackedVector4Array())
	for root in trail: _plant(root)
	seeds = data.get("seeds",0)
	basket = data.get("basket",PackedInt32Array())
	_turn = data.get("turn",0)
	_last = Vector3.INF
	_perch = Vector3.INF
	_growth = .0
	_tick = .0
	_hold = .0
	hint = ""
	for wing in _wings: wing.hide()


func _plant(root: Vector4) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _flowers[TYPES[int(root.w)]]
	node.position = Vector3(root.x,root.y,root.z)
	node.rotation.y = root.x*3.11-root.z
	node.visibility_range_end = 34.
	node.extra_cull_margin = .45
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_sprouts.append(node)


func _sow(eye: Vector3,look: Vector3) -> void:
	var spot := eye+look*1.85
	var p := _paths.ground(Vector2(spot.x,spot.z))
	if eye.y-p.y>3.6 or eye.y-p.y<.18 or p.distance_squared_to(_last)<3.4 or not _soil(p): return
	for root in trail:
		if Vector3(root.x,root.y,root.z).distance_squared_to(p)<1.38: return
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(eye,p+Vector3.UP*.09,1)
	if not space.intersect_ray(ray).is_empty(): return
	ray.from = p+Vector3.UP*1.1
	ray.to = p-Vector3.UP*.38
	var soil := space.intersect_ray(ray)
	if soil.is_empty() or soil.collider!=_paths.land.get_node("Terrain") or soil.normal.y<.78: return
	p = soil.position
	if trail.size()==LIMIT:
		_sprouts.pop_front().queue_free()
		trail.remove_at(0)
	var flower := Vector4(p.x,p.y,p.z,basket[_turn%basket.size()])
	_turn += 1
	trail.append(flower)
	_plant(flower)
	_growth = .48
	_last = p
	seeds -= 1
	_hold = 2.
	hint = "SEED_GROW" if seeds>0 else "SEED_LAST"
	for bed in _grove.plots:
		if bed.position.distance_squared_to(p)<8. and bed.buds>.21 and not bed.visited:
			bed.visited = true
			memory.emit("BLOSSOM_VISIT")
			hint = "SEED_ORCHARD"
	if trail.size()==1: memory.emit("BUTTERFLY")
	if basket.size()>1: memory.emit("CROSSBLOOM")
	if seeds==0: basket.clear()


func _sample(eye: Vector3,look: Vector3,free: bool,melody: PackedInt32Array) -> void:
	var nearest := 169.
	_perch = Vector3.INF
	var aimed := -1
	for root in beds:
		var p := Vector3(root.x,root.y+.62,root.z)
		var gap := p.distance_squared_to(eye)
		if gap<nearest:
			_perch = p
			nearest = gap
		if not free or gap>42. or gap<.04: continue
		var v := p-eye
		if v.dot(look)>.0 and v.cross(look).length()<1.2:
			aimed = int(root.w)
			if _wind._holding and _wind.field.player_wind(p).length_squared()>.048:
				var ray := PhysicsRayQueryParameters3D.create(eye,p,1)
				if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
				if not basket.has(aimed): basket.append(aimed)
				seeds = 9
				_hold = 4.
				hint = "SEED_MIX" if basket.size()>1 else "SEED_FLIGHT"
				return
	var bloom := -1
	for i in trail.size():
		var root := trail[i]
		var p := Vector3(root.x,root.y+.61,root.z)
		if p.distance_squared_to(eye)<nearest:
			nearest = p.distance_squared_to(eye)
			_perch = p
			bloom = i
	# Once the family has answered, the route itself can be played in either direction.
	if free and bloom>=0 and nearest<6.25 and not _wind._holding and melody.size()==4:
		if _sung!=bloom and _pause<=.0:
			_sung = bloom
			_pause = .39
			echoes.position = _perch
			echoes.sound(melody[bloom%4],int(trail[bloom].w))
			memory.emit("SONG_GARDEN")
			_hold = 2.2
			hint = "SEED_SONG"
	elif nearest>9.: _sung = -1
	if not free: return
	if aimed>=0:
		if _hold<=.0: hint = "SEED_PICK"
	elif seeds>0 and _wind._holding and nearest>3.6:
		_sow(eye,look)
	elif _hold<=.0: hint = ""


func advance(dt: float,free: bool,night: float,glide: bool,melody: PackedInt32Array) -> void:
	var camera := _wind.camera
	var eye := camera.global_position
	traces.advance(dt,eye,PALETTE[basket[_turn%basket.size()]] if seeds>0 else Color("fff9d9"),glide)
	var t := _wind.field.elapsed
	_winter = _wind.field.climate.season.w>.61
	_tick -= dt
	_hold -= dt
	_pause -= dt
	if _growth>.0:
		_growth = maxf(.0,_growth-dt)
		_sprouts.back().scale = Vector3.ONE*(.15+.85*smoothstep(.0,.48,.48-_growth))
	if _tick<=.0:
		_tick = .12
		_sample(eye,-camera.global_basis.z,free and not _winter,melody)
	if not free or _winter: hint = ""
	var following := free and seeds>0
	for j in 3:
		var wing := _wings[j]
		wing.visible = not _winter and j<_count and (following or _perch.is_finite()) and night<.82
		if not wing.visible: continue
		var u := t*(1.85+j*.23)+j*2.1
		var rest := .0 if following or j>0 else smoothstep(.35,.96,cos(.48*u))
		var target := camera.to_global(Vector3(.58*cos(u),-.23+.16*sin(2.*u),-1.5-.28*j)) if following else _perch
		target += Vector3(.74*sin(u),.4+.19*cos(u*2.33),.51*sin(u*1.73))*(.16 if following else 1.-rest)
		var dir := target-wing.position
		if dir.length_squared()>12.: wing.position = target
		else: wing.position = wing.position.lerp(target,1.-exp(-dt*6.))
		if dir.slide(Vector3.UP).length_squared()>.001: wing.rotation.y = lerp_angle(wing.rotation.y,atan2(-dir.x,-dir.z),dt*7.)
		var silk := wing.material_override as ShaderMaterial
		silk.set_shader_parameter("beat",t*34.+j*2.)
		silk.set_shader_parameter("rest",rest)
		silk.set_shader_parameter("dusk",night)
