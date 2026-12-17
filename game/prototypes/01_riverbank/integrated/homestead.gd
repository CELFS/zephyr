extends Node3D

const Surfaces := preload("surfaces.gd")
const Shapes := preload("shapes.gd")
const Studio := preload("studio.gd")
const Daylight := preload("daylight.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Wood := Color("784435")
const Pine := Color("ad6b3e")
const Cream := Color("fff1ca")
const Brass := Color("d79a47")
const Ink := Color("283b40")
const Delft := Color("397c84")
const Rust := Color("af4426")
const BED := Vector3(-2.32, 0.59, 0.02)
const BOOK := Vector3(-1.07, 0.974, 1.05)

@onready var studio: Studio = $"../Studio"
@onready var light: Daylight = $"../Daylight"
@onready var petals: Parts = $"../Plants/Petals"
var _lamps := StandardMaterial3D.new()
var _porch := OmniLight3D.new()
var _smoke := MultiMeshInstance3D.new()
var _solid := Shapes.new()
var _detail := Shapes.new()
var _cat := Node3D.new()
var _ears: Array[MeshInstance3D] = []
var _head: MeshInstance3D
var _tail: MeshInstance3D
var _sheet: MeshInstance3D
var _hands: Array[MeshInstance3D] = []
var _steam := MultiMeshInstance3D.new()
var _flame: MeshInstance3D
var _stove := OmniLight3D.new()
var _pressed := Node3D.new()
var _flip := 0.0
var _wake := 0.0
var _cooldown := 0.0
var _last := 0.0
var turned := false
var pressed := false
var awake := false
signal page_opened
signal flower_pressed
signal cat_woke


func _ready() -> void:
	transform = studio.transform
	_bedroom()
	_hearth()
	_exterior()
	_supper()
	_clock()
	_solid.place(self).create_trimesh_collision()
	_detail.place(self)
	_tabby()
	petals.settled.connect(_catch_petal)
	reset_simulation()


func _bedroom() -> void:
	_solid.box(BED - Vector3.UP * 0.11, Vector3(1.02, 0.27, 2.16), Wood)
	_solid.box(BED + Vector3.UP * 0.092, Vector3(0.99, 0.17, 2.08), Cream)
	for end: int in [-1, 1]:
		for side: int in [-1, 1]:
			var foot := BED + Vector3(side * 0.48, -0.38, end * 1.04)
			_detail.rod(foot, foot + Vector3.UP * (0.95 if end == -1 else 0.65), 0.053, Pine)
		_detail.box(BED + Vector3(0, 0.09, end * 1.035), Vector3(0.95, 0.31, 0.066), Pine)
	_detail.clump(BED + Vector3(0, 0.255, -0.72), Vector3(0.46, 0.121, 0.256), Cream, 0.4)
	for i in 16:
		var tint := Delft if i % 5 > 0 else Cream
		var z := -0.42 + i * 0.09
		_detail.box(BED + Vector3(0.01, 0.198 + 0.007 * sin(i * 1.9), z), Vector3(1.044, 0.07, 0.091), tint)
		_detail.box(BED + Vector3(0.52, 0.07, z), Vector3(0.035, 0.31 + 0.05 * sin(i), 0.091), tint)
	for i in 4:
		var x := -2.85 + i * 1.9
		_detail.box(Vector3(x, 1.73, -1.84), Vector3(0.083, 3.0, 0.082), Wood)
	for side: int in [-1, 1]:
		_detail.box(Vector3(2.84 * side, 0.37, 0), Vector3(0.072, 0.29, 3.78), Wood)
		_detail.box(Vector3(0, 3.18, side * 1.79), Vector3(5.8, 0.14, 0.16), Wood)
	# Two generations of height marks beside the door.
	_detail.box(Vector3(-0.64, 1.35, 1.845), Vector3(0.17, 2.32, 0.079), Pine)
	for i in 12:
		_detail.box(Vector3(-0.64, 0.88 + i * 0.089, 1.801), Vector3(0.085 + 0.04 * sin(i), 0.009, 0.008), Ink)
	_detail.box(Vector3(0, 1.37, 1.842), Vector3(1.04, 2.31, 0.08), Delft)
	_detail.clump(Vector3(0.37, 1.24, 1.758), Vector3.ONE * 0.066, Brass, 0.3)


func _hearth() -> void:
	var hob := Vector3(2.48, 1.08, 0.42)
	_solid.box(hob - Vector3.UP * 0.45, Vector3(0.71, 0.89, 0.83), Ink)
	_detail.box(hob, Vector3(0.79, 0.066, 0.9), Wood)
	_detail.rod(hob + Vector3.RIGHT * 0.24, hob + Vector3(0.24, 2.31, 0), 0.092, Ink, 1.0, 12)
	_detail.box(hob + Vector3(-0.36, -0.42, 0), Vector3(0.035, 0.46, 0.62), Brass)
	_detail.box(hob + Vector3(-0.39, -0.42, 0), Vector3(0.032, 0.39, 0.54), Wood)
	for i in 6:
		_detail.box(hob + Vector3(-0.425, -0.42, -0.22 + i * 0.09), Vector3(0.025, 0.39, 0.025), Ink)
	var hot := Shapes.new()
	hot.box(Vector3.ZERO, Vector3(0.012, 0.31, 0.49), Cream)
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color("ff8a32")
	_flame = hot.place(self, hob + Vector3(-0.414, -0.42, 0), fire)
	_stove.position = hob + Vector3(-0.6, -0.28, 0)
	_stove.light_color = Color("ff923b")
	_stove.omni_range = 2.6
	add_child(_stove)
	var pot := hob + Vector3(-0.083, 0.166, 0)
	_detail.rod(pot - Vector3.UP * 0.13, pot + Vector3.UP * 0.13, 0.167, Delft, 0.87, 16)
	_detail.rod(pot + Vector3.UP * 0.13, pot + Vector3.UP * 0.17, 0.15, Brass, 0.45, 16)
	_detail.rod(pot, pot + Vector3(-0.26, 0.15, 0), 0.084, Delft, 0.38, 10)
	for i in 12:
		var a := Vector3.FORWARD.rotated(Vector3.RIGHT, PI * i / 12.0)
		_detail.rod(pot + a * 0.174 + Vector3.UP * 0.09, pot + a.rotated(Vector3.RIGHT, PI / 12.0) * 0.174 + Vector3.UP * 0.09, 0.014, Wood)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	var mist := SphereMesh.new()
	mist.radial_segments = 6
	mist.rings = 3
	var vapor := StandardMaterial3D.new()
	vapor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vapor.albedo_color = Color(1, 0.96, 0.88, 0.105)
	mist.material = vapor
	batch.mesh = mist
	batch.instance_count = 17
	_steam.multimesh = batch
	_steam.position = pot + Vector3(-0.26, 0.15, 0)
	_steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_steam)
	for j in 2:
		var shelf := Vector3(2.68, 1.84 + 0.48 * j, 0.41)
		_detail.box(shelf, Vector3(0.38, 0.053, 1.75), Pine)
		for i in 6:
			var jar := shelf + Vector3(0, 0.025, -0.72 + i * 0.28)
			var top := jar + Vector3.UP * (0.24 + sin(i + j) * 0.057)
			_detail.rod(jar, top, 0.097, [Rust, Cream, Delft][(i + j) % 3], 0.84, 10)
			_detail.rod(top, top + Vector3.UP * 0.035, 0.09, Wood)


func _supper() -> void:
	var table := BOOK - Vector3.UP * 0.054
	_solid.box(table, Vector3(1.29, 0.085, 0.82), Pine)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			var corner := table + Vector3(side * 0.55, 0, end * 0.33)
			_detail.rod(corner - Vector3.UP * 0.73, corner, 0.043, Wood)
		var cup := BOOK + Vector3(side * 0.467, 0.0, 0.17)
		_detail.rod(cup, cup + Vector3.UP * 0.018, 0.134, Cream, 1.0, 14)
		_detail.rod(cup, cup + Vector3.UP * 0.142, 0.067, Delft, 1.16, 14)
		_detail.rod(cup + Vector3.UP * 0.143, cup + Vector3.UP * 0.145, 0.065, Wood)
	for spot: Vector3 in [Vector3(-0.96, 0.65, 0.37), Vector3(1.06, 0.66, -0.41)]:
		_solid.rod(spot, spot + Vector3.UP * 0.057, 0.241, Pine, 1.0, 12)
		for i in 3:
			var axis := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 3.0)
			_detail.rod(spot + axis * 0.21 - Vector3.UP * 0.45, spot + axis * 0.145, 0.033, Wood)
	_detail.box(BOOK, Vector3(0.697, 0.028, 0.52), Rust)
	_detail.box(BOOK + Vector3.UP * 0.035, Vector3(0.66, 0.044, 0.48), Cream)
	for side: int in [-1, 1]:
		for i in 9:
			_detail.box(BOOK + Vector3(side * 0.17, 0.059, -0.17 + i * 0.042), Vector3(0.21 + 0.047 * sin(i), 0.003, 0.006), Wood)
	var leaf := Shapes.new()
	leaf.box(Vector3(0.159, 0, 0), Vector3(0.318, 0.004, 0.47), Cream)
	for i in 8:
		leaf.box(Vector3(0.156, 0.004, -0.17 + i * 0.041), Vector3(0.19 + 0.052 * cos(i), 0.003, 0.006), Ink)
	_sheet = leaf.place(self, BOOK + Vector3.UP * 0.066)
	add_child(_pressed)
	_pressed.position = BOOK + Vector3(0.16, 0.076, 0)
	var specimen := Shapes.new()
	for i in 9:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 9.0)
		specimen.clump(axis * 0.061, Vector3(0.045, 0.008, 0.042), Rust, i)
	specimen.clump(Vector3.UP * 0.007, Vector3(0.033, 0.01, 0.033), Brass, 0.0)
	specimen.place(_pressed)


func _clock() -> void:
	var center := Vector3(0, 2.879, 1.72)
	_detail.rod(center + Vector3.BACK * 0.115, center, 0.258, Wood, 1.0, 24)
	_detail.rod(center, center + Vector3.FORWARD * 0.014, 0.218, Cream, 1.0, 24)
	for i in 12:
		var direction := Vector3.UP.rotated(Vector3.BACK, i * TAU / 12.0)
		_detail.rod(center + direction * 0.165 + Vector3.FORWARD * 0.019, center + direction * 0.204 + Vector3.FORWARD * 0.019, 0.009, Ink)
	for i in 2:
		var hand := Shapes.new()
		hand.rod(Vector3.ZERO, Vector3.UP * (0.106 + i * 0.064), 0.013 - i * 0.005, Ink)
		_hands.append(hand.place(self, center + Vector3.FORWARD * (0.024 + i * 0.013)))


func _tabby() -> void:
	add_child(_cat)
	_cat.position = BED + Vector3(0.04, 0.345, 0.32)
	var fur := Color("bd6d36")
	var back := Shapes.new()
	back.oval(Vector3.ZERO, Vector3(.267,.181,.352),fur,0.,16)
	for j in 4:
		back.clump(Vector3(-0.025, 0.072, -0.21 + j * 0.113), Vector3(0.161, 0.122, 0.042), Wood, j)
	back.place(_cat,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.COAT))
	var head := Shapes.new()
	head.oval(Vector3.ZERO,Vector3(.162,.16,.176),fur,0.,16)
	head.oval(Vector3(.178,-.029,0.),Vector3(.021,.015,.023),Color("9d5542"))
	for side: int in [-1, 1]:
		head.oval(Vector3(.123,-.047,side*.045),Vector3(.067,.052,.056),Cream)
		for k in 3:
			var root := Vector3(.169,-.044,side*.06)
			head.rod(root,root+Vector3(.036,(k-1)*.022,side*.164),.0024,Cream,.24,3)
		head.rod(Vector3(0.142, 0.015, side * 0.054), Vector3(0.124, 0.021, side * 0.101), 0.009, Ink)
	_head = head.place(_cat, Vector3(0.125, 0.04, -0.193))
	for side: int in [-1, 1]:
		var ear := Shapes.new()
		ear.rod(Vector3.ZERO, Vector3(-0.024, 0.124, side * 0.025), 0.064, Wood, 0.045, 3)
		_ears.append(ear.place(_head, Vector3(0, 0.11, 0.086 * side)))
	var tail := Shapes.new()
	for i in 9:
		var angle := i * 0.264
		tail.rod(Vector3(sin(angle), 0, cos(angle)) * 0.241, Vector3(sin(angle + 0.264), 0, cos(angle + 0.264)) * 0.241, 0.042, fur if i % 2 else Wood)
	_tail = tail.place(_cat, Vector3(0, 0, 0.105))


func _catch_petal(part: Parts.Part, _support: CollisionObject3D) -> void:
	if not pressed and to_local(part.pose.origin).distance_to(BOOK) < 0.67:
		pressed = true
		turned = true
		_pressed.show()
		flower_pressed.emit()


func reset_simulation() -> void:
	turned = false
	pressed = false
	awake = false
	_flip = 0.0
	_wake = 0.0
	_cooldown = 0.0
	_head.position.y = 0.044
	_head.rotation.y = 0.0
	_last = 0.0
	_pressed.hide()
	_sheet.rotation.z = 0.0


func _physics_process(delta: float) -> void:
	var field := light.field
	var t := field.elapsed
	var dusk := light.dusk
	_lamps.albedo_color = Color("d7b383").lerp(Color(2.2, 1.11, 0.35), dusk)
	_porch.light_energy = dusk * 1.75
	_chimney(t)
	_hands[0].rotation.z = light.hour * TAU / 12.0
	_hands[1].rotation.z = light.hour * TAU
	_stove.light_energy = (0.33 + light.dusk * 0.89) * (1.0 + 0.067 * sin(t * 7.5))
	if field.player.position.distance_squared_to(position) > 180.0:
		return
	var gust := field.sample_at(_sheet.global_position, false)
	_cooldown -= delta
	if gust.length() > 0.86 and _cooldown <= 0.0 and not pressed:
		turned = not turned
		_cooldown = 1.3
		if turned:
			page_opened.emit()
	_flip = move_toward(_flip, 1.0 if turned else 0.0, 1.46 * delta)
	_sheet.rotation.z = smoothstep(0.0, 1.0, _flip) * PI + sin(_flip * PI) * 0.036 * sin(t * 30.0)
	var force := field.sample_at(_cat.global_position, false).length()
	if force > 1.2:
		_wake = 4.8
		if not awake:
			cat_woke.emit()
		awake = true
	_wake = maxf(0.0, _wake - delta)
	var lift := smoothstep(0.0, 2.7, _wake)
	_head.position.y = lerpf(_head.position.y, 0.044 + lift * 0.153, 1.0 - exp(-4.0 * delta))
	_head.rotation.y = lift * sin(t * 1.4) * 0.64
	_cat.scale.y = 1.0 + 0.027 * sin(t * 2.66)
	_tail.rotation.y = (0.13 + lift * 0.7) * sin(t * (1.1 + lift))
	for i in 2:
		_ears[i].rotation.x = (0.13 + lift * 0.45) * sin(i + t * 3.6)
	if t < _last:
		return
	_last = t + 0.046
	var drift := global_basis.inverse() * field.sample_at(_steam.global_position)
	for i in _steam.multimesh.instance_count:
		var u := fposmod(t * 0.64 + i / 17.0, 1.0)
		var point := Vector3(0.043 * sin(i + t * 4.3), 0.65 * u, 0.037 * cos(i + t * 2.1))
		point += drift.limit_length(2.7) * u * 0.45
		_steam.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.034 + u * 0.156)), point))


func _exterior() -> void:
	var fence := Shapes.new()
	var lamps := Shapes.new()
	for side: int in [-1, 1]:
		for i in 6:
			var x := side * (2.26 + i * 0.54)
			var point := Vector3(x, 0, 5.98)
			fence.box(point + Vector3.UP * 0.32, Vector3(0.09, 1.32, 0.09), Wood)
			for j in 2:
				fence.box(point + Vector3(side * 0.27, 0.42 + j * 0.34, 0), Vector3(0.56, 0.097, 0.072), Pine)
			for j in 5:
				var sprig := point + Vector3(0.08 * j, 0.09, 0.16 * sin(i + j))
				fence.clump(sprig, Vector3(0.26, 0.32 + 0.14 * sin(j), 0.29), Color("5c772f"), j)
				fence.clump(sprig + Vector3(0, 0.36, 0.105), Vector3.ONE * 0.097, Cream if j % 2 else Rust, i * 1.5)
		var jamb := Vector3(side * 0.77, 2.16, 2.29)
		fence.rod(jamb - Vector3.BACK * 0.31, jamb, 0.041, Ink)
		fence.rod(jamb, jamb - Vector3.UP * 0.085, 0.076, Ink, 1.79)
		lamps.rod(jamb - Vector3.UP * 0.085, jamb - Vector3.UP * 0.33, 0.095, Cream, 0.85, 9)
		fence.rod(jamb - Vector3.UP * 0.33, jamb - Vector3.UP * 0.38, 0.11, Ink)
	for row in 5:
		for j in 9 - row:
			var start := Vector3(-3.57, 0.155 + row * 0.151, (j + 0.5 * row) * 0.19 - 0.8)
			fence.rod(start, start + Vector3.RIGHT * 0.55, 0.092, Wood, 0.97, 8)
			fence.rod(start, start - Vector3.RIGHT * 0.01, 0.074, Pine, 1.0, 8)
	fence.place(self)
	_lamps.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamps.place(self, Vector3.ZERO, _lamps)
	add_child(_porch)
	_porch.position = Vector3(0, 1.92, 2.91)
	_porch.light_color = Color("ffae57")
	_porch.omni_range = 4.5
	var cloud := MultiMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.mesh = _steam.multimesh.mesh
	cloud.instance_count = 21
	_smoke.multimesh = cloud
	_smoke.position = Vector3(1.9, 6.29, -0.5)
	_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_smoke)


func _chimney(time: float) -> void:
	var wind := global_basis.inverse() * light.field.sample_at(_smoke.global_position + Vector3.UP)
	for i in _smoke.multimesh.instance_count:
		var u := fposmod(time * 0.16 + i / 21.0, 1.0)
		var point := Vector3(sin(4.0 * u + time) * u, u * 4.9, cos(time * 0.72 + i) * 0.16)
		point += wind.limit_length(2.8) * (u * 6.3)
		var diameter := (0.37 + u * 1.44) * (1.01 - smoothstep(0.58, 1.0, u))
		_smoke.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * diameter), point))
