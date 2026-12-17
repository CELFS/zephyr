extends Node3D

const Valley := preload("../flight/valley.gd")
const Shapes := preload("shapes.gd")
const Plants := preload("../lightweight_objects/riverbank_plants.gd")
const Landscape := preload("landscape.gd")

class Flier:
	var body := Node3D.new()
	var wings: Array[MeshInstance3D] = []
	var velocity := Vector3.ZERO
	var destination: Node3D
	var wait := 0.0
	var alarm := 0.0

@onready var land: Landscape = $"../Landscape"
@onready var plants: Plants = $"../Plants"
var butterflies: Array[Flier] = []
var swallows: Array[Flier] = []
var _seen := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for i in 18:
		var insect := _flier(false, i)
		butterflies.append(insect)
	for i in 7:
		swallows.append(_flier(true, i))
	reset_simulation()


func _flier(bird: bool, index: int) -> Flier:
	var flier := Flier.new()
	add_child(flier.body)
	var dark := Color("2e3443")
	var body := Shapes.new()
	body.clump(Vector3.ZERO, Vector3(0.04, 0.045, 0.16) if bird else Vector3(0.009, 0.01, 0.055), dark, 0.5)
	for side: int in [-1, 1]:
		var wing := Shapes.new()
		if bird:
			body.triangle(Vector3.ZERO, Vector3(side * 0.071, 0, 0.28), Vector3(0, 0, 0.14), dark)
			wing.quad(Vector3(0, 0, -0.09), Vector3(side * 0.2, 0.05, -0.13), Vector3(side * 0.47, 0, 0.09), Vector3(0, 0, 0.1), dark)
			wing.triangle(Vector3.ZERO, Vector3(side * 0.17, -0.01, 0), Vector3(0, -0.01, 0.08), Color("f4e3ce"))
		else:
			var color: Color = [Color("ff9826"), Color("fff5c1"), Color("70d5ed")][index % 3]
			for j in 2:
				var tip := Vector3(side * (0.124 - j * 0.032), 0.012, -0.092 + j * 0.15)
				var back := tip + Vector3(-side * 0.025, 0.0, 0.063)
				wing.quad(Vector3.ZERO, tip, back, Vector3(0, 0, 0.033), dark)
				wing.triangle(Vector3.ZERO, tip * 0.83 + Vector3.UP * 0.002, back * 0.92 + Vector3.UP * 0.002, color)
		flier.wings.append(wing.place(flier.body))
	body.place(flier.body)
	return flier


func reset_simulation() -> void:
	_rng.seed = 218
	_seen = 0
	for flier in butterflies + swallows:
		flier.destination = null
		flier.wait = 0.0
		flier.alarm = 0.0
		flier.velocity = Vector3.ZERO
		flier.body.hide()


func _physics_process(delta: float) -> void:
	if plants.nectar.is_empty():
		return
	if _seen == 0:
		for i in butterflies.size():
			var insect := butterflies[i]
			insect.destination = plants.nectar[i * 7 % plants.nectar.size()]
			insect.body.position = insect.destination.global_position + Vector3.UP * 0.36
			insect.body.show()
		for i in swallows.size():
			swallows[i].body.position = _route(i, 0.0)
			swallows[i].body.show()
		_seen = plants.nectar.size()
	while _seen < plants.nectar.size():
		var flower := plants.nectar[_seen]
		var closest := INF
		var visitor: Flier
		for insect in butterflies:
			var distance := insect.body.position.distance_squared_to(flower.global_position)
			if distance < closest and insect.wait < 5.0:
				visitor = insect
				closest = distance
		if visitor:
			visitor.destination = flower
			visitor.wait = 8.0
		_seen += 1
	var time := land.field.elapsed
	for i in butterflies.size():
		_visit(butterflies[i], i, time, delta)
	for i in swallows.size():
		var bird := swallows[i]
		var destination := _route(i,time)
		if i<3:
			for flow in land.field.currents:
				if flow.anchored and flow.form==preload("res://systems/wind/holding_current.gd").Form.SWALLOW and destination.distance_to(flow.center)<21.:
					var angle := time*1.1+i*2.094
					destination = flow.center+Vector3(3.5*cos(angle),1.4+.68*sin(angle*2.),2.6*sin(angle))
					break
		var offset := destination - bird.body.position
		var wind := land.field.sample_at(bird.body.position, false)
		var target := offset * 3.6 + wind * 0.64 + Vector3.UP * wind.length()
		_fly(bird, target, delta, sin(time * 17 + i) * smoothstep(-0.6, 0.55, cos(time * 2.1 + i)))


func _route(i: int, time: float) -> Vector3:
	var phase := time * 0.235 - i * 0.044
	var z := 30.0 * sin(phase) - 2.0
	var x := land.valley.stream_x(z) + cos(phase) * 1.7 + sin(i * 4.1) * 0.81
	var bridge_lift := 2.75 * (1.0 - smoothstep(1.0, 7.0, absf(z - Valley.BRIDGE_Z)))
	return Vector3(x, bridge_lift + 4.6 + 3.1 * sin(phase * 2 + i * 0.16) + 0.42 * i, z)


func _visit(insect: Flier, i: int, time: float, delta: float) -> void:
	var point := insect.body.position
	var wind := land.field.sample_at(point, false)
	insect.wait -= delta
	insect.alarm = maxf(0.0, insect.alarm - delta)
	if land.field.disturbance(point).length_squared() > 2.25:
		insect.alarm = 0.86
	if insect.wait <= 0.0:
		var nearest := INF
		for j in 14:
			var flower := plants.nectar[_rng.randi_range(0, plants.nectar.size() - 1)]
			var d := point.distance_squared_to(flower.global_position)
			if d > 0.65 and d < nearest:
				insect.destination = flower
				nearest = d
		insect.wait = _rng.randf_range(4.0, 8.0)
	var goal := insect.destination.global_position + Vector3.UP * 0.082
	for current in land.field.currents:
		var spot := current.spine(PI * (1.0 + sin(time * 0.42 + i)))
		if spot.distance_squared_to(point) < 9.0 and current.support > 0.6:
			goal = spot + Vector3(cos(time + i), 0.3, sin(time + i)) * 0.72
			break
	var offset := goal - point
	if land.daylight.night > 0.65 and insect.alarm <= 0.0:
		insect.wait = 1.0
		offset = insect.destination.global_position + Vector3.UP * 0.065 - point
	var moving := smoothstep(0.04, 0.86, offset.length())
	var weave := Vector3(sin(time * 3.1 + i), 0.62 + sin(time * 4.9 + i), cos(time * 2.6 + i))
	var velocity := offset.limit_length(1.0) * 2.2 + weave * moving + wind.limit_length(4.0) * 0.59
	velocity.y += insect.alarm * 3.7
	var flap := 0.73 + 0.66 * sin(time * (35 if moving > 0.1 else 8) + i)
	_fly(insect, velocity, delta, lerpf(flap, 1.46, land.daylight.night * (1.0 - moving)))


func _fly(flier: Flier, target: Vector3, delta: float, flap: float) -> void:
	flier.velocity = flier.velocity.lerp(target, 1.0 - exp(-6.0 * delta))
	flier.body.position += flier.velocity * delta
	if Vector2(flier.velocity.x, flier.velocity.z).length_squared() > 0.04:
		flier.body.rotation.y = atan2(-flier.velocity.x, -flier.velocity.z)
	flier.wings[0].rotation.z = -flap
	flier.wings[1].rotation.z = flap
