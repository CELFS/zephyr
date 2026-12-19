extends Node3D

const Surfaces := preload("../integrated/surfaces.gd")
const WindSystem := preload("res://systems/wind/wind_system.gd")
const Parts := preload("res://prototypes/01_riverbank/lightweight_objects/drifting_parts.gd")
const Shapes := preload("res://prototypes/01_riverbank/lightweight_objects/plant_meshes.gd")
const Valley := preload("res://prototypes/01_riverbank/flight/valley.gd")
const GARDEN_SIZE := 96
const TREE_ROOT := Vector2(-4.8,5.55)
const WILD := [Color("ff7962"), Color("fff1bc"), Color("ffb52e"), Color("bf9aff")]
const FLOWER_COLORS := [Color("ff4540"), Color("fff8e0"), Color("ffbf14")]
const LEAF_COLORS := [Color("d27618"), Color("dca328"), Color("9ab328"), Color("bd5018")]

class Stem:
	var pivot: Node3D
	var head: Node3D
	var slot := -1
	var radius: float
	var rest: Basis
	var length: float
	var bend := Vector3.ZERO
	var rate := Vector3.ZERO
	var growth := 1.0
	var flower := false

class Bloom:
	var stem: Stem
	var first: int
	var age := 0.0
	var watered := false
	var luminous := false

@export var valley: Valley
var nectar: Array[Node3D] = []
var sprouts: Array[Bloom] = []
var _reserve: Array[Bloom] = []
signal planted(root: Vector3, luminous: bool)
signal blooming(head: Vector3, luminous: bool)
var _planted_heads := 0
var _wet_soil: Dictionary[Vector2i, float] = {}

@export var field: WindSystem
@export var sampling_seed: int = 103
@onready var seeds: Parts = $Seeds
@onready var petals: Parts = $Petals
@onready var leaves: Parts = $Leaves
@onready var near_tree: StaticBody3D = $NearTree

signal rooted(part: Parts.Part, index: int)
signal paired
signal descendant
var _heads: Dictionary[Node3D,Stem] = {}
var _couple: Array[Stem] = []
var _pollinated: Dictionary[Node3D,bool] = {}
var _links: Dictionary[Stem,Vector3] = {}
var _scan := 0.
var _touch := 0.
var _dust: MultiMeshInstance3D
var _stems: Array[Stem] = []
var _rng := RandomNumberGenerator.new()
var _planted := false
var _simple := false
var _stalks: MultiMesh
var _centers: MultiMesh
var _heads_in_use := 0
var _profiles: Dictionary[bool,Array] = {}


func set_detail(simple: bool) -> void:
	_simple = simple
	if not _planted: return
	var meshes := _geometry()
	seeds.multimesh.mesh = meshes[0]
	petals.multimesh.mesh = meshes[1]
	leaves.multimesh.mesh = meshes[2]
	_stalks.mesh = meshes[3]
	_centers.mesh = meshes[4]


func _geometry() -> Array:
	if not _profiles.has(_simple):
		_profiles[_simple] = [Shapes.seed(_simple),Shapes.petal(_simple),Shapes.leaf(_simple),Shapes.stalk(_simple),Shapes.disk(_simple)]
	return _profiles[_simple]


func reset_simulation() -> void:
	_couple.clear()
	_links.clear()
	_pollinated.clear()
	_scan = 0.
	_touch = 0.
	if _dust:
		_dust.hide()
	if valley and _planted:
		nectar.resize(_planted_heads)
		for bloom in sprouts:
			_hide_bloom(bloom)
		sprouts.clear()
		_show_heads()
		petals.multimesh.visible_instance_count = _reserve[0].first
		_wet_soil.clear()
	for stem in _stems:
		stem.bend = Vector3.ZERO
		stem.rate = Vector3.ZERO
		stem.pivot.basis = stem.rest
		if stem.head and stem.pivot.visible: _pose_head(stem)
	for batch: Parts in [seeds, petals, leaves]:
		batch.reset_simulation()


func _physics_process(delta: float) -> void:
	if not _planted:
		_plant()
		_planted = true
	for bloom in sprouts:
		if bloom.age >= 3.2:
			continue
		bloom.age += delta * (2.6 if bloom.watered else 1.0)
		var growth := smoothstep(0.0, 3.2, bloom.age)
		bloom.stem.growth = maxf(0.01, growth)
		if bloom.age >= 3.2:
			var head := bloom.stem.head
			nectar.append(head)
			blooming.emit(head.global_position, bloom.luminous)
			for j in range(bloom.first, bloom.first + 9):
				var petal := petals.parts[j]
				petals.multimesh.set_instance_color(j, Color("b1faff") if bloom.luminous else petal.color)
				if not petal.current and not petal.placed:
					petal.dormant = false
					petal.regrow()
	if valley:
		_pair_flowers(delta)
	for stem in _stems:
		if not stem.pivot.visible:
			continue
		if stem.growth >= 1.0 and stem.pivot.position.distance_squared_to(field.player.position) > 625.0 and stem.bend.length_squared() < 0.0001 and not _links.has(stem):
			continue
		var size := stem.growth
		if stem.flower:
			var season := field.climate.season
			size *= 1.-season.w*.84-season.z*.38
		var tip := stem.pivot.global_position + stem.pivot.global_basis.y * stem.length
		var wind := field.sample_at(tip)
		var target := stem.rest.y.cross(wind).limit_length(5.0) * 0.095
		if _links.has(stem):
			target = _links[stem]+target*.06
		elif stem.flower:
			var offset := stem.pivot.global_position-field.player.global_position
			var radial := offset.slide(Vector3.UP)
			if absf(offset.y)<stem.length+.14 and radial.length_squared()<.49:
				target += Vector3.UP.cross(radial.normalized())*(1.-smoothstep(.14,.69,radial.length()))*.84
		stem.rate += ((target - stem.bend) * 100.0 - stem.rate * 9.0) * delta
		stem.bend += stem.rate * delta
		stem.pivot.basis = (Basis.from_euler(stem.bend) * stem.rest).scaled(Vector3.ONE * size)
		if stem.head: _pose_head(stem)
	for batch: Parts in [seeds, petals, leaves]:
		batch.advance(field, delta)


func _plant() -> void:
	_rng.seed = sampling_seed
	_dandelion(_ground(-9.64, 4.35), 1.09)
	_dandelion(_ground(-10.22, 4.08), 0.92)
	_dandelion(_ground(-8.25, 2.65), 1.04)
	_flower(_ground(-8.48, 4.62), 0.98, FLOWER_COLORS[0])
	_flower(_ground(-8.83, 4.16), 0.91, FLOWER_COLORS[1])
	_flower(_ground(-8.18, 4.93), 0.85, FLOWER_COLORS[2])
	for patch: Vector2 in [Vector2(-10.8, 3.1), Vector2(-7.2, 3.8), Vector2(-10.2, -1.1), Vector2(-14.6, -8.0)]:
		for i in 7:
			var base := _ground(patch.x + _rng.randf_range(-0.8, 0.8), patch.y + _rng.randf_range(-0.9, 0.9))
			var height := _rng.randf_range(0.69, 1.02)
			if i == 0:
				_dandelion(base, height)
			else:
				_flower(base, height, FLOWER_COLORS[i % FLOWER_COLORS.size()])

	near_tree.position = _ground(TREE_ROOT.x,TREE_ROOT.y)
	var fork := near_tree.position + Vector3.UP * 1.78
	_branch(fork, Vector3(-2.19,1.68,-1.46))
	_branch(fork+Vector3.UP*.64, Vector3(-1.23,1.19,.83))
	if valley:
		_wildflowers()
		seeds.settled.connect(_sow)
		_pollen_cloud()
	var meshes := _geometry()
	seeds.prepare(meshes[0], field.player)
	petals.prepare(meshes[1], field.player)
	# The unused nursery is a contiguous tail. Keep the original indices for saves and carrying.
	if not _reserve.is_empty(): petals.multimesh.visible_instance_count = _reserve[0].first
	leaves.prepare(meshes[2], field.player)
	_stalks = _batch(meshes[3])
	_centers = _batch(meshes[4])
	for stem in _stems:
		if stem.head and stem.pivot.visible: _pose_head(stem)
	_show_heads()


func _ground(x: float, z: float) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(x, 80, z), Vector3(x, -1, z))
	ray.exclude = [field.player.get_rid(), near_tree.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return to_local(hit.position)


func _stem(base: Vector3, axis: Vector3) -> Node3D:
	var stem := Stem.new()
	stem.length = axis.length()
	stem.rest = Basis(Quaternion(Vector3.UP, axis.normalized()))
	stem.pivot = Node3D.new()
	stem.pivot.transform = Transform3D(stem.rest, base)
	add_child(stem.pivot)
	_stems.append(stem)
	return stem.pivot


# Keep individual carriers for seeds, petals and insects. Draw the living plants in two batches.
func _batch(mesh: Mesh) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = _heads_in_use
	var patch := MultiMeshInstance3D.new()
	patch.multimesh = batch
	add_child(patch)
	return batch


func _show_heads() -> void:
	var count := _heads_in_use-_reserve.size()+sprouts.size()
	_stalks.visible_instance_count = count
	_centers.visible_instance_count = count


func _pose_head(stem: Stem) -> void:
	var root := stem.pivot.transform
	_stalks.set_instance_transform(stem.slot,root.scaled_local(Vector3(1.,stem.length,1.)))
	_centers.set_instance_transform(stem.slot,(root*stem.head.transform).scaled_local(Vector3.ONE*stem.radius))


func _head(base: Vector3, height: float, radius: float) -> Node3D:
	var stalk := _stem(base, Vector3.UP * height)
	var stem := _stems.back() as Stem
	stem.head = Node3D.new()
	stem.head.position.y = height
	stem.slot = _heads_in_use
	stem.radius = radius
	_heads_in_use += 1
	stalk.add_child(stem.head)
	return stem.head


func _dandelion(base: Vector3, height: float) -> void:
	var head := _head(base, height, 0.026)
	# Spread the seeds over the head with a golden-angle spiral.
	for i in 48:
		var y := 1.0 - (i + 0.5) * 1.86 / 48.0
		var direction := Vector3(sqrt(1.0 - y * y), y, 0.0).rotated(Vector3.UP, i * 2.399963)
		var pose := Transform3D(Basis(Quaternion(Vector3.UP, direction)), direction * 0.02)
		seeds.attach(head, pose, Color.WHITE, _rng)


func _flower(base: Vector3, height: float, color: Color) -> void:
	var head := _head(base, height, 0.037)
	nectar.append(head)
	_heads[head] = _stems.back()
	_heads[head].flower = true
	head.rotation_degrees = Vector3(_rng.randf_range(18, 46), _rng.randf_range(-60, 15), 0.0)
	for i in 9:
		var basis := Basis(Vector3.UP, i * TAU / 9.0)
		petals.attach(head, Transform3D(basis, basis.z * 0.021), color, _rng)


func _branch(base: Vector3, axis: Vector3) -> void:
	var twig := _stem(base,axis)
	var twigs := preload("../integrated/shapes.gd").new()
	var length := axis.length()
	var turn := sin(base.x+axis.z)
	var up := twig.basis.inverse()*Vector3.UP
	var side := Vector3.UP.cross(up).normalized()
	var collar := Vector3.UP*length*.12+up*.28
	var bend := Vector3.UP*length*.38+up*.32+side*.19*turn
	var fork := Vector3.UP*length*.71+up*.11-side*.14
	var tip := Vector3.UP*length+up*.31+side*.26*turn
	twigs.bough([Vector3.ZERO,collar,bend,fork,tip],[.155,.111,.084,.052,.012],Color("65402c"))
	for i in 4:
		var start: Vector3 = [bend,fork,fork,tip][i]
		var axis_local := Vector3(.36,.24,.08).rotated(Vector3.UP,i*2.37+turn)
		var end := start+axis_local*(1.38-.21*i)+up*(.52-.094*i)
		var joint := start.lerp(end,.51)+side*.09*sin(i+turn)
		twigs.bough([start,joint,end],[.043-.009*i,.021-.004*i,.004],Color("70442a"))
		for j in 4:
			var bud := end.lerp(joint,j*.26)
			var basis := Basis(Vector3.UP,i*2.03+j*2.4)*Basis(Vector3.RIGHT,-.63+turn*.41)
			leaves.attach(twig,Transform3D(basis,bud),LEAF_COLORS[(i+j)%4],_rng)
	twigs.place(twig,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.BARK))


func _wildflowers() -> void:
	# Signed distances from the waterline keep both banks planted around bends.
	for patch: Vector2 in [Vector2(-2.0, 2.15), Vector2(-3, -5), Vector2(-3, -13), Vector2(-6, -18), Vector2(-12, -24), Vector2(-22, 9), Vector2(-5, 12), Vector2(-2, 20), Vector2(-4, 27), Vector2(2, -4), Vector2(1.8, 4), Vector2(3, 11), Vector2(4, 19), Vector2(6, -9), Vector2(10, -12), Vector2(14, -11), Vector2(21, -6), Vector2(13, -19), Vector2(15,-5), Vector2(13,-2), Vector2(12,-7), Vector2(17,-1)]:
		var shade := _rng.randi_range(0, 3)
		for i in 8:
			var z := patch.y + _rng.randf_range(-1.45, 1.45)
			var x := valley.stream_x(z) + signf(patch.x) * 4.0 + patch.x + _rng.randf_range(-0.95, 0.95)
			var sample_ray := PhysicsRayQueryParameters3D.create(Vector3(x,24,z),Vector3(x,-3,z),1)
			sample_ray.exclude = [field.player.get_rid()]
			var surface := get_world_3d().direct_space_state.intersect_ray(sample_ray)
			if surface.is_empty() or surface.collider!=valley.get_node("Terrain"):
				continue
			var root := to_local(surface.position)
			if root.y > 5.0 or not valley.plantable(root):
				continue
			var height := _rng.randf_range(0.55, 1.12)
			if i == 0:
				_dandelion(root, height)
			else:
				_flower(root, height, WILD[(shade + i % 2) % 4])
	for i in 12:
		var root := _ground(Valley.KITE_HILL.x + 4.0 - 0.86 * i, Valley.KITE_HILL.y - 2.0 + 3.0 * sin(i * 1.7))
		if i % 3 == 0:
			_dandelion(root, 0.91)
		else:
			_flower(root, _rng.randf_range(0.76, 1.23), WILD[i % 4])
	for tree: Node3D in valley.get_node("Vegetation").get_children():
		if tree.position.length_squared() > 850.0:
			continue
		for j in 3:
			var angle := tree.rotation.y + j * 2.4 + sin(tree.position.x)
			var fork := tree.position + Vector3.UP * tree.scale.y * (2.44 + 0.43 * j)
			_branch(fork, Vector3((1.83+.26*sin(j))*tree.scale.x, .96+.21*cos(j), 0).rotated(Vector3.UP, angle))
	_planted_heads = nectar.size()
	for i in GARDEN_SIZE + 72:
		var bloom := Bloom.new()
		bloom.first = petals.parts.size()
		_flower(Vector3.DOWN * 6, _rng.randf_range(0.72, 1.18), WILD[i % 4])
		nectar.pop_back()
		bloom.stem = _stems.back()
		_hide_bloom(bloom)
		_reserve.append(bloom)


func _hide_bloom(bloom: Bloom) -> void:
	bloom.stem.pivot.hide()
	bloom.stem.pivot.position = Vector3.DOWN * 6
	for j in range(bloom.first, bloom.first + 9):
		petals.parts[j].dormant = true


func _sow(seed_part: Parts.Part, support: CollisionObject3D) -> void:
	if support != valley.get_node("Terrain") or sprouts.size() >= GARDEN_SIZE:
		return
	var root := seed_part.pose.origin - Vector3.UP * seeds.response.clearance
	if not valley.plantable(root):
		return
	for bloom in sprouts:
		if bloom.stem.pivot.position.distance_squared_to(root) < 0.085:
			return
	_germinate(root, _wet_soil.get(_cell(root), -1.0) >= field.elapsed)
	rooted.emit(seed_part,sprouts.size()-1)
	seed_part.regrow()


func _cell(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x), floori(point.z))


func water_soil(point: Vector3) -> void:
	# Wet patches last long enough to bring seeds back on a second trip.
	var cell := _cell(point)
	if _wet_soil.size() >= 128 and not _wet_soil.has(cell):
		_wet_soil.erase(_wet_soil.keys()[0])
	_wet_soil[cell] = field.elapsed + 45.0
	for bloom in sprouts:
		if bloom.watered or bloom.stem.pivot.position.distance_squared_to(point) > 1.44:
			continue
		bloom.watered = true
		if bloom.age >= 3.2 and sprouts.size() < GARDEN_SIZE:
			_spread(bloom.stem.pivot.position)
		break


func _spread(root: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	for i in 5:
		var candidate := root + Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * 0.55
		var ray := PhysicsRayQueryParameters3D.create(candidate + Vector3.UP, candidate - Vector3.UP, 1)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or hit.collider != valley.get_node("Terrain"):
			continue
		var clear := true
		for bloom in sprouts:
			if bloom.stem.pivot.position.distance_squared_to(hit.position) < 0.09:
				clear = false
				break
		if clear and valley.plantable(hit.position):
			_germinate(hit.position, true)
			break


func sow_light(root: Vector3) -> bool:
	if sprouts.size() >= _reserve.size() or not valley.plantable(root):
		return false
	for bloom in sprouts:
		if bloom.stem.pivot.position.distance_squared_to(root) < 0.085:
			return false
	_germinate(root, true, true)
	return true


func _germinate(root: Vector3, wet: bool, luminous := false) -> void:
	var sprout := _reserve[sprouts.size()]
	sprout.watered = wet
	sprout.luminous = luminous
	planted.emit(root, luminous)
	sprouts.append(sprout)
	petals.multimesh.visible_instance_count = sprout.first+9
	sprout.age = 0.0
	sprout.stem.pivot.position = root
	sprout.stem.growth = 0.01
	sprout.stem.pivot.scale = Vector3.ONE * 0.01
	sprout.stem.pivot.show()
	_pose_head(sprout.stem)
	_show_heads()


func _pollen_cloud() -> void:
	var grain := SphereMesh.new()
	grain.radius = .013
	grain.height = .026
	grain.radial_segments = 5
	grain.rings = 2
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("ffce4f")
	grain.material = paint
	var dust := MultiMesh.new()
	dust.transform_format = MultiMesh.TRANSFORM_3D
	dust.mesh = grain
	dust.instance_count = 28
	_dust = MultiMeshInstance3D.new()
	_dust.multimesh = dust
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.hide()
	add_child(_dust)


func _pair_flowers(delta: float) -> void:
	_scan -= delta
	if _scan<=0.:
		_scan = .31
		var anchors := PackedVector3Array()
		for flow in field.currents:
			if flow.anchored and not flow.releasing:
				anchors.append(flow.center)
		var next: Array[Stem] = []
		if anchors.size()>=2:
			next = _neighbours(anchors)
		if next!=_couple:
			_couple = next
			_touch = 0.
			_links.clear()
			_dust.hide()
			if not next.is_empty():
				for j in 2:
					var stem := next[j]
					var gap := next[1-j].pivot.position-stem.pivot.position
					var direction := gap.slide(Vector3.UP).normalized()
					var angle := asin(clampf((gap.slide(Vector3.UP).length()-.18)*.5/stem.length,0.,.62))
					_links[stem] = Vector3.UP.cross(direction)*angle
	if _couple.is_empty():
		return
	var a := _couple[0]
	var b := _couple[1]
	var left := a.pivot.position+a.pivot.basis.y*a.length
	var right := b.pivot.position+b.pivot.basis.y*b.length
	if left.distance_to(right)>.26:
		return
	_touch += delta
	if _touch>=.55 and not _pollinated.has(a.pivot):
		_pollinated[a.pivot] = true
		_pollinated[b.pivot] = true
		paired.emit()
		if sprouts.size()<GARDEN_SIZE:
			var before := sprouts.size()
			_spread(a.pivot.position)
			if sprouts.size()>before:
				descendant.emit()
	_dust.visible = _touch<3.4
	if _dust.visible:
		for j in 28:
			var u := fposmod(_touch*.44+j*.618,1.)
			var air := Vector3.RIGHT.rotated(Vector3.UP,j*2.4+_touch)*.29*u
			var motes := left.lerp(right,u)+air+Vector3.UP*(u*.51)
			_dust.multimesh.set_instance_transform(j,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*sin(u*PI)),motes))


func _neighbours(anchors: PackedVector3Array) -> Array[Stem]:
	var best := INF
	var result: Array[Stem] = []
	var nearby: Array[Stem] = []
	var reach: Array[int] = []
	for head in nectar:
		var mask := 0
		for j in anchors.size():
			if head.global_position.distance_squared_to(anchors[j])<4.:
				mask |= 1<<j
		if not mask:
			continue
		var stem := _heads[head]
		for k in nearby.size():
			var other := nearby[k]
			if (reach[k]|mask)==mask and (mask & (mask-1))==0:
				continue
			var gap := stem.pivot.position-other.pivot.position
			var width := gap.slide(Vector3.UP).length()
			if width<.28 or width>.91 or absf(gap.y+stem.length-other.length)>.127:
				continue
			var score := width+stem.pivot.position.distance_squared_to(anchors[-1])
			if score<best:
				result = [stem,other]
				best = score
		nearby.append(stem)
		reach.append(mask)
	return result
