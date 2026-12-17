extends Node3D

const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Encounters := preload("encounters.gd")
const Shapes := preload("shapes.gd")
const Valley := preload("../flight/valley.gd")
const River := preload("../water/riverbank_water.gd")
const Daylight := preload("daylight.gd")
const Walnut := Color("603a28")
const Teak := Color("aa7043")
const Tar := Color("21343a")
const Copper := Color("bb6136")
const Canvas := Color("fbe3ab")
const LANDING := -6.6
const SIGNAL := Vector3(-0.88, 2.1, -0.65)
const DELIVER := Vector3(-0.99, 0.83, 0.25)
enum Stage { IDLE, ARMED, APPROACH, BERTH, LEAVE, AWAY }

signal school_launched
@onready var paper_fish: Parts = $"../Plants/PaperFish"
const TRAY := Vector3(-.76,.744,.54)
var _released := 0
signal sail_raised
signal signalled
signal delivered
signal letter_opened

@onready var cloth: Parts = $"../Plants/BlueCloth"
@onready var places: Encounters = $"../Encounters"
var paired := false
var _blue: MeshInstance3D
var _pole_line := ImmediateMesh.new()
var _anchor := Vector3.ZERO
var _rise := 0.0
var _ribbons: Array[MeshInstance3D] = []
@onready var river: River = $"../WaterSystem"
@onready var sky: Daylight = $"../Daylight"
var stage := Stage.IDLE
var skiff := Node3D.new()
var _parcel := Node3D.new()
var _pole: MeshInstance3D
var _shade: MeshInstance3D
var _beacon := OmniLight3D.new()
var _light := StandardMaterial3D.new()
var _lit := StandardMaterial3D.new()
var _envelope: MeshInstance3D
var _bow := OmniLight3D.new()
var _elapsed := 0.0
var _last_trip := -1
var _wind := 0.0
var _unfold := 0.0
var opened := false
var arrived := false


func _ready() -> void:
	var slope := river.valley.stream_x(LANDING + 0.5) - river.valley.stream_x(LANDING - 0.5)
	position = Vector3(river.valley.stream_x(LANDING) + Valley.STREAM_HALF_WIDTH, 0, LANDING)
	rotation.y = atan(slope)
	_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lit.albedo_color = Color(2.1, 1.04, 0.34)
	_build_pier()
	_tray()
	_build_skiff()
	_mail()
	_sail()
	reset_simulation()


func _tray() -> void:
	var plank := Shapes.new()
	plank.box(TRAY,Vector3(.87,.048,.56),Walnut)
	for side: int in [-1,1]:
		plank.box(TRAY+Vector3(.42*side,.048,0),Vector3(.032,.091,.56),Teak)
		plank.box(TRAY+Vector3(0,.048,.263*side),Vector3(.86,.091,.031),Teak)
	plank.place(self)
	var carp := Shapes.new()
	for side: int in [-1,1]:
		var edge := Vector3(side*.078,0,-.027)
		var back := Vector3(0,.059,-.016)
		var head := Vector3(0,.006,-.134)
		var tail := Vector3(0,.014,.073)
		carp.triangle(head,edge,back,Canvas)
		carp.triangle(back,edge,tail,Color("ed7044") if side>0 else Color("ff9b49"))
		carp.triangle(tail,Vector3(side*.077,.038,.145),Vector3(0,.019,.117),Canvas)
		carp.oval(Vector3(side*.022,.031,-.072),Vector3.ONE*.008,Tar,0,5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 612
	for i in 20:
		var point := TRAY+Vector3((i%5-2)*.148,.032+floori(i/10.)*.047,(.119 if i%10<5 else -.119))
		var pose := Transform3D(Basis(Vector3.UP,rng.randf_range(-.26,.26)),point)
		paper_fish.attach(self,pose,Color.WHITE,rng)
	paper_fish.prepare(carp.finish(),river.field.player)
	paper_fish.settled.connect(_float_carp)


func _float_carp(part: Parts.Part,support: CollisionObject3D) -> void:
	if support == river.valley.get_node("Water") and absf(river.across_at(part.pose.origin))<1.:
		_released += 1
		if _released == 3:
			school_launched.emit()


func carrying_fish() -> bool:
	for part in paper_fish.parts:
		if part.current != null and part.current == places.interaction.active:
			return true
	return false


func _lamp(parent: Node3D, point: Vector3, material: Material) -> void:
	var cage := Shapes.new()
	for side: int in [-1, 1]:
		var disk := point + Vector3.UP * side * 0.19
		cage.rod(disk, disk + Vector3.UP * side * 0.092, 0.181, Tar, 0.43, 8)
		for j: int in [-1, 1]:
			var leg := point + Vector3(0.106 * side, 0, 0.106 * j)
			cage.rod(leg - Vector3.UP * 0.19, leg + Vector3.UP * 0.19, 0.011, Copper)
	cage.place(parent)
	var core := Shapes.new()
	core.rod(Vector3.DOWN * 0.18, Vector3.UP * 0.18, 0.135, Canvas, 1.0, 10)
	core.place(parent, point, material)


func _build_pier() -> void:
	var dock := Shapes.new()
	for i in 17:
		dock.box(Vector3(-1.38 + i * 0.2, 0.65, 0), Vector3(0.191, 0.124, 1.87), Teak.lightened(0.054 * (i % 3)))
	for side: int in [-1, 1]:
		dock.box(Vector3(0.2, 0.5, side * 0.72), Vector3(3.31, 0.21, 0.18), Walnut)
		for i in 3:
			var foot := Vector3(-1.28 + 1.36 * i, -0.42, side * 0.83)
			dock.rod(foot, foot + Vector3.UP * 1.43, 0.092, Walnut, 1.0, 9)
			for j in 4:
				var coil := foot + Vector3.UP * (1.21 + j * 0.038)
				dock.rod(coil, coil + Vector3.UP * 0.032, 0.106, Canvas, 1.0, 9)
	dock.rod(SIGNAL + Vector3(0.43, -1.58, 0), SIGNAL + Vector3(0.43, 0.48, 0), 0.064, Walnut)
	dock.rod(SIGNAL + Vector3(-0.25, 0.42, 0), SIGNAL + Vector3(0.56, 0.42, 0), 0.06, Walnut)
	dock.rod(SIGNAL + Vector3.UP * 0.25, SIGNAL + Vector3.UP * 0.43, 0.016, Tar)
	dock.support(self,preload("surfaces.gd").paint(preload("surfaces.gd").Kind.TIMBER))
	_lamp(self, SIGNAL, _light)
	_beacon.position = SIGNAL
	_beacon.light_color = Color("ffb25a")
	_beacon.omni_range = 5.7
	add_child(_beacon)
	var shade := Shapes.new()
	for i in 6:
		shade.box(Vector3(0, -0.034 - i * 0.067, 0), Vector3(0.036, 0.062, 0.344), Copper)
	_shade = shade.place(self, SIGNAL + Vector3(-0.165, 0.21, 0))
	var traps := Shapes.new()
	for i in 2:
		var bottom := Vector3(0.4 + i * 0.49, 0.715, 0.49)
		for j in 12:
			var edge := Vector3.RIGHT.rotated(Vector3.UP, j * TAU / 12.0)
			traps.rod(bottom + edge * 0.23, bottom + edge * 0.14 + Vector3.UP * 0.42, 0.019, Teak)
		for j in 5:
			var r := 0.24 - j * 0.022
			var base := bottom + Vector3.UP * j * 0.1
			traps.rod(base, base + Vector3.UP * 0.019, r, Walnut, 1.0, 12)
	traps.place(self)


func _build_skiff() -> void:
	add_child(skiff)
	var hull := Shapes.new()
	for i in 14:
		var a := _section(i)
		var b := _section(i + 1)
		for side: int in [-1, 1]:
			var left := Vector3(side * a.x, a.y, a.z)
			var right := Vector3(side * b.x, b.y, b.z)
			var lower := Vector3(left.x * 0.74, -0.11, left.z)
			var end := Vector3(right.x * 0.74, -0.11, right.z)
			hull.quad(left, right, end, lower, Tar)
			hull.rod(left, right, 0.033, Copper)
			hull.rod(left - Vector3.UP * 0.068, right - Vector3.UP * 0.068, 0.014, Canvas)
		hull.box(Vector3(0, 0.066, a.z + 0.106), Vector3(a.x + b.x, 0.03, 0.21), Teak)
	for z: float in [-0.84, 0.18, 0.91]:
		hull.box(Vector3(0, 0.235, z), Vector3(0.73, 0.055, 0.177), Walnut)
	# A seated boatman sculls from the stern.
	hull.rod(Vector3(0, 0.24, 0.91), Vector3(0, 0.76, 0.84), 0.179, Color("304f68"), 0.86, 10)
	hull.clump(Vector3(0, 0.88, 0.81), Vector3(0.118, 0.156, 0.139), Color("ad7255"), 0.3)
	hull.rod(Vector3(0, 0.95, 0.81), Vector3(0, 1.09, 0.81), 0.225, Walnut, 0.43, 12)
	for side: int in [-1, 1]:
		hull.rod(Vector3(side * 0.134, 0.7, 0.87), Vector3(0.26, 0.61, 0.59), 0.065, Color("304f68"))
		hull.rod(Vector3(side * 0.09, 0.34, 0.89), Vector3(side * 0.136, 0.28, 0.49), 0.088, Tar)
	hull.rod(Vector3(0, 0.12, -1.16), Vector3(0, 0.644, -1.16), 0.023, Walnut)
	hull.place(skiff)
	var paddle := Shapes.new()
	paddle.rod(Vector3(-0.23, 0.22, 0), Vector3(0.61, -0.62, 0), 0.027, Teak)
	paddle.rod(Vector3(0.48, -0.49, 0), Vector3(0.79, -0.81, 0), 0.054, Walnut, 1.53)
	_pole = paddle.place(skiff, Vector3(0.26, 0.61, 0.59))
	_lamp(skiff, Vector3(0, 0.8, -1.16), _lit)
	var amber := _bow
	amber.position = Vector3(0, 0.91, -1.16)
	amber.light_color = Color("ffa446")
	amber.light_energy = 1.18
	amber.omni_range = 2.86
	skiff.add_child(amber)


func _section(i: int) -> Vector3:
	var u := i / 14.0
	return Vector3(0.465 * pow(maxf(0.0, sin(u * PI)), 0.63), 0.3 + pow(u - 0.5, 2) * 0.79, -1.47 + u * 2.94)


func _mail() -> void:
	add_child(_parcel)
	var parcel := Shapes.new()
	parcel.box(Vector3.ZERO, Vector3(0.47, 0.18, 0.32), Color("bf8952"))
	parcel.box(Vector3.ZERO, Vector3(0.035, 0.185, 0.328), Canvas)
	parcel.box(Vector3.ZERO, Vector3(0.476, 0.185, 0.027), Canvas)
	parcel.box(Vector3.UP * 0.1, Vector3(0.32, 0.013, 0.202), Canvas)
	parcel.place(_parcel)
	var seal := Shapes.new()
	seal.triangle(Vector3(-0.16, 0, 0), Vector3(0.16, 0, 0), Vector3(0, 0, 0.14), Color("ecd092"))
	seal.clump(Vector3(0, 0.008, 0.112), Vector3(0.024, 0.008, 0.024), Copper, 0.3)
	_envelope = seal.place(_parcel, Vector3(0, 0.112, -0.1))


func reset_simulation() -> void:
	_released = 0
	skiff.show()
	_moor()
	_parcel.hide()
	_blue.hide()
	_pole_line.clear_surfaces()
	paired = false
	_rise = 0.0
	cloth.reset_simulation()
	_store_cloth()
	arrived = false
	opened = false
	stage = Stage.IDLE
	_last_trip = -1
	_wind = 0.0
	_elapsed = 0.0
	_unfold = 0.0
	_envelope.rotation.x = 0.0
	_shade.rotation.z = 0.0


func _physics_process(delta: float) -> void:
	paper_fish.advance(river.field,delta)
	_elapsed += delta
	var field := sky.field
	_cloth_flight(delta)
	var strength := field.sample_at(_beacon.global_position, false).length()
	_wind = clampf(_wind + delta * (strength - 0.38), 0.0, 1.0)
	var evening := sky.day - int(sky.hour < 6.0)
	if stage == Stage.IDLE and _wind > 0.31:
		stage = Stage.ARMED
		signalled.emit()
	if stage == Stage.ARMED and sky.night > 0.41 and _last_trip != evening:
		stage = Stage.APPROACH
		_last_trip = evening
		_elapsed = 0.0
	if stage == Stage.AWAY and (sky.night < 0.1 or evening != _last_trip):
		stage = Stage.IDLE
	var on := stage != Stage.IDLE and stage != Stage.AWAY
	_shade.rotation.z = move_toward(_shade.rotation.z, -1.48 if on else -0.16 * strength, delta * 3.6)
	_light.albedo_color = Color(2.0, 1.28, 0.42) if on else Color("915739")
	_beacon.light_energy = (1.88 + 0.12 * sin(field.elapsed * 4.3)) if on else 0.0
	if stage == Stage.APPROACH or stage == Stage.BERTH or stage == Stage.LEAVE:
		_travel(delta)
	else:
		_moor()
	_bow.light_energy = sky.dusk*1.17
	_lit.albedo_color = Color("b58751").lerp(Color(2.1,1.04,.34),sky.dusk)
	river.set_post_lights(skiff.global_position,_beacon.global_position,sky.night>.4,on)
	if arrived and not opened and field.sample_at(to_global(DELIVER), false).length() > 0.9:
		opened = true
		cloth.parts[0].dormant = false
		cloth.parts[0].regrow()
		letter_opened.emit()
	if opened:
		_unfold = move_toward(_unfold, 1.0, delta * 1.86)
		_envelope.rotation.x = -2.82 * _unfold


func _moor() -> void:
	var z := Valley.Country.QUAY_Z
	var point := Vector3(river.valley.stream_x(z)+1.78,0,z)
	point.y = river.height_at(point)
	skiff.global_position = point
	skiff.global_rotation = Vector3(0,atan(river.valley.stream_x(z+.5)-river.valley.stream_x(z-.5)),.023*sin(sky.field.elapsed*1.8))
	_pole.rotation.x = .12


func _travel(delta: float) -> void:
	skiff.show()
	var travel := absf(Valley.Country.QUAY_Z - LANDING)
	var u := clampf(_elapsed / 21.0, 0.0, 1.0)
	var z := LANDING
	if stage == Stage.APPROACH:
		z += travel * (1.0 - u) * (1.0 + u * 0.62)
	elif stage == Stage.LEAVE:
		z += travel * u * (0.38 + 0.62 * u)
	var offset := 0.62 + 0.39 * (1.0 - smoothstep(0.0, 4.0, z - LANDING))
	offset += 1.16*smoothstep(Valley.Country.QUAY_Z-5.,Valley.Country.QUAY_Z,z)
	var point := Vector3(river.valley.stream_x(z) + offset, 0, z)
	point.y = river.height_at(point) + 0.016 * sin(sky.field.elapsed * 2.7)
	skiff.global_position = point
	var slope := river.valley.stream_x(z + 0.5) - river.valley.stream_x(z - 0.5)
	var turn := smoothstep(2.0, 7.0, _elapsed) if stage == Stage.BERTH else float(stage == Stage.LEAVE)* (1.-smoothstep(.78,1.,u))
	skiff.global_rotation = Vector3(0, atan(slope) + turn * PI, 0.032 * sin(sky.field.elapsed * 1.9))
	_pole.rotation.x = lerpf(_pole.rotation.x, sin(sky.field.elapsed * 3.55) * 0.76 if stage != Stage.BERTH else 0.0, delta * 5.0)
	if stage == Stage.APPROACH and u >= 1.0:
		stage = Stage.BERTH
		_elapsed = 0.0
		if not arrived:
			_parcel.show()
			_parcel.position = DELIVER
			arrived = true
			delivered.emit()
	elif stage == Stage.BERTH and _elapsed > 8.0:
		stage = Stage.LEAVE
		_elapsed = 0.0
	elif stage == Stage.LEAVE and u >= 1.0:
		stage = Stage.AWAY
		_moor()
		_elapsed = 0.0


func _sail() -> void:
	var blue := Color("2e98ba")
	var strip := Shapes.new()
	for j in 10:
		var a := Vector3(j * 0.05 - 0.25, 0.021 * sin(j * 1.4), 0)
		var b := Vector3((j + 1) * 0.05 - 0.25, 0.021 * sin((j + 1) * 1.4), 0)
		strip.quad(a - Vector3.BACK * 0.166, b - Vector3.BACK * 0.166, b + Vector3.BACK * 0.166, a + Vector3.BACK * 0.166, Canvas if j == 1 or j == 8 else blue)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	cloth.attach(_parcel, Transform3D(Basis.IDENTITY, Vector3.UP * 0.154), Color.WHITE, rng)
	cloth.prepare(strip.finish(), sky.field.player)
	var sail := Shapes.new()
	for side: int in [-1, 1]:
		var wing := Vector3(side * 0.87, 0.12, 0)
		sail.triangle(Vector3.BACK * 0.14, Vector3.UP * 0.83, wing, blue)
		sail.triangle(Vector3.BACK * 0.14, Vector3.DOWN * 1.01, wing, Color("285b85"))
		sail.rod(wing, Vector3.UP * 0.83, 0.022, Canvas)
		sail.rod(wing, Vector3.DOWN * 1.01, 0.022, Canvas)
		sail.rod(wing, Vector3.BACK * 0.14, 0.024, Canvas)
	_blue = sail.place(self)
	for i in 11:
		var knot := Shapes.new()
		for side: int in [-1, 1]:
			knot.triangle(Vector3.ZERO, Vector3(side * 0.18, 0.09, 0), Vector3(side * 0.18, -0.09, -0.04), blue if i % 2 else Canvas)
		_ribbons.append(knot.place(_blue))
	var string := MeshInstance3D.new()
	string.mesh = _pole_line
	string.top_level = true
	add_child(string)


func _store_cloth() -> void:
	var piece := cloth.parts[0]
	piece.dormant = true
	piece.regrow()
	cloth.multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3.DOWN * 8))


func _cloth_flight(delta: float) -> void:
	if not opened:
		return
	var kite := places.kite
	if not paired:
		cloth.advance(sky.field, delta)
		var piece := cloth.parts[0]
		var point := piece.pose.origin
		if piece.state != Parts.State.AIRBORNE or minf(point.distance_to(kite.global_position), point.distance_to(kite.sail.global_position)) > 3.8:
			return
		_store_cloth()
		paired = true
		_anchor = kite.global_position + Vector3.UP
		_blue.show()
		sail_raised.emit()
	var t := sky.field.elapsed
	_rise = minf(1.0, _rise + delta * 0.28)
	var lift := smoothstep(0.0, 1.0, _rise)
	var air := sky.field.sample_at(_anchor).limit_length(3.0)
	var target := kite.sail.global_position - _anchor
	target.z += 3.8 + 0.76 * sin(t * 0.63)
	target.y = maxf(3.6, target.y * 0.86 + sin(t * 1.4))
	var goal := _anchor + Vector3.UP * 1.24 + (target + air - Vector3.UP * 1.24) * lift
	if _rise <= delta * 0.29:
		_blue.global_position = goal
	_blue.global_position = _blue.global_position.lerp(goal, 1.0 - exp(-1.24 * delta))
	_blue.global_rotation = Vector3(-0.12, 1.92, 0.32 * cos(t))
	for i in _ribbons.size():
		_ribbons[i].position = Vector3(0.23 * sin(3 * t - i * 0.45), -1.06 - 0.19 * i * lift, i * 0.056)
	_pole_line.clear_surfaces()
	_pole_line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, _lit)
	for i in 14:
		var u := i / 13.0
		_pole_line.surface_add_vertex(_anchor.lerp(_blue.global_position, u) - Vector3.UP * sin(PI * u) * 0.43)
	_pole_line.surface_end()
