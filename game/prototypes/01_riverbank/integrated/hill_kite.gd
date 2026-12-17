extends Node3D

const Shapes := preload("shapes.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const RED := Color("ec5437")
const GOLD := Color("ffc44c")
const SILK := Color("ffefd4")
const BLUE := Color("238590")

signal drawing_received

var sail: MeshInstance3D
var _line := ImmediateMesh.new()
var _tail: Array[MeshInstance3D] = []
var _received: Array[Parts.Part] = []
var _speed := Vector3.ZERO
var _lift := 0.0
var _paper: Parts
var _field: Wind
var _fabric := StandardMaterial3D.new()
var celebration := 0.0


func setup(field: Wind, pages: Parts) -> void:
	_field = field
	_paper = pages
	var peg := Shapes.new()
	peg.rod(Vector3.DOWN * 0.2, Vector3.UP * 1.12, 0.053, Color("87512d"))
	peg.rod(Vector3.UP * 0.68, Vector3.UP * 0.94, 0.078, SILK)
	peg.place(self)
	var kite := Shapes.new()
	var points := [Vector3.UP * 1.03, Vector3.RIGHT * 0.94, Vector3.DOWN * 1.42, Vector3.LEFT * 0.94]
	for i in 4:
		var a: Vector3 = points[i]
		var b: Vector3 = points[(i + 1) % 4]
		var mid := Vector3.BACK * 0.18
		kite.triangle(mid, a, b, RED if i == 0 or i == 3 else GOLD)
		kite.rod(a, b, 0.019, SILK)
		kite.rod(mid, a, 0.014, SILK)
		kite.triangle(a * 0.88 + mid * 0.12, b * 0.88 + mid * 0.12, (a + b) * 0.29 + mid * 0.42 + Vector3.BACK * 0.02, BLUE)
	sail = kite.place(self)
	var string := MeshInstance3D.new()
	string.mesh = _line
	string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(string)
	_fabric.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fabric.albedo_color = SILK
	for i in 19:
		var bow := Shapes.new()
		var color: Color = [RED, GOLD, BLUE, SILK][i % 4]
		for side: int in [-1, 1]:
			bow.triangle(Vector3.ZERO, Vector3(side * 0.21, 0.085, 0.06), Vector3(side * 0.24, -0.11, -0.04), color)
		_tail.append(bow.place(self))
	reset_simulation()


func reset_simulation() -> void:
	_speed = Vector3.ZERO
	_lift = 0.0
	celebration = 0.0
	_received.clear()
	sail.position = Vector3(2, 4.7, 0)
	sail.rotation = Vector3(0, 1.75, 0)
	for i in _tail.size():
		_tail[i].position = sail.position - Vector3.UP * (1.4 + i * 0.27)
		_tail[i].visible = i < 7


func advance(delta: float) -> void:
	var t := _field.elapsed
	var air := _field.sample_at(sail.global_position) + _field.sample_at(global_position + Vector3.UP) * 0.65
	celebration = maxf(0.0, celebration - delta)
	for part in _paper.parts:
		if part in _received or part.state != Parts.State.AIRBORNE:
			continue
		if minf(part.pose.origin.distance_to(sail.global_position), part.pose.origin.distance_to(global_position + Vector3.UP)) < 3.7:
			_received.append(part)
			drawing_received.emit()
			celebration = 7.0
			_lift = 1.0
	_lift = clampf(_lift + delta * (maxf(0.0, air.length() - 0.88) * 1.45 - 0.064), 0.0, 1.0)
	var target := Vector3(2.5 + sin(t * 0.62), 4.6 + 0.7 * sin(t * 1.27) + _lift * 10, cos(t * 0.82) * 1.7)
	target += air.limit_length(3.0) * 1.5
	target.y = maxf(3.2, target.y)
	_speed += ((target - sail.position) * 3.5 - _speed * 2.16) * delta
	sail.position += _speed * delta
	sail.rotation = Vector3(-0.22 + sin(t) * 0.16, 1.78 + 0.32 * sin(t * 0.7), clampf(_speed.z * 0.18, -0.7, 0.7))
	_line.clear_surfaces()
	_line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, _fabric)
	for j in 13:
		var u := j / 12.0
		_line.surface_add_vertex(Vector3.UP.lerp(sail.position, u) - Vector3.UP * sin(u * PI) * (0.68 - _lift * 0.47))
	_line.surface_end()
	_line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, _fabric)
	var prior := sail.position - sail.basis.y * 1.41
	_line.surface_add_vertex(prior)
	for i in _tail.size():
		var knot := _tail[i]
		knot.visible = i < 7 + 3 * _received.size()
		if not knot.visible:
			continue
		var shift := air * 0.13 + Vector3(0.15, -1.0, 0.52 * sin(t * 4.2 - i * 0.61))
		knot.position = prior + (knot.position + shift * delta * 1.6 - prior).normalized() * 0.28
		knot.position.y = maxf(0.22, knot.position.y)
		knot.rotation = Vector3(0.0, 1.68 + 0.63 * sin(t * 3.0 - i * 0.36), shift.z)
		prior = knot.position
		_line.surface_add_vertex(prior)
	_line.surface_end()
