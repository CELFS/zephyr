extends Node3D

const Shapes := preload("shapes.gd")
const Daylight := preload("daylight.gd")
const SEA := Color("1d486b")
const SILVER := Color("b4dfde")
const LIGHT := Color("7bfff9")
const STATIONS := [Vector3(-8,0.09,0.14), Vector3(-7.53,1.44,0.85), Vector3(-6.2,2.08,1.39), Vector3(-4.4,2.39,1.86), Vector3(-2.1,2.41,2.02), Vector3(0,2.23,1.89), Vector3(2,1.91,1.63), Vector3(4,1.39,1.29), Vector3(5.76,0.82,0.89), Vector3(7.68,0.43,0.63), Vector3(9.13,0.34,0.38), Vector3(9.92,0.45,0.15)]
const RIBS := 32
var _mat := ShaderMaterial.new()
var _focus := Vector3.ZERO
var _approach := 0.0
var _clock: Daylight
var _time := 0.0
var _invited := false


func setup(clock: Daylight) -> void:
	_clock = clock
	var shape := Shapes.new()
	for i in STATIONS.size()-1:
		for j in RIBS:
			var angle := (j + 0.5) * TAU / RIBS
			var belly := sin(angle) < -0.24 and i < 9
			var color := SEA.lerp(Color("356c86"),0.38 + 0.35 * sin(angle))
			if belly:
				color = SILVER.darkened(0.23 if j % 2 else 0.07)
			var a := _rib(i,j)
			var b := _rib(i,j+1)
			var c := _rib(i+1,j+1)
			var d := _rib(i+1,j)
			shape.quad(a,b,c,d,color)
			if j % 3 == i % 3 and not belly:
				var normal := Vector3(cos(angle), sin(angle), 0)
				var spot := (a+b+c+d)*0.25 + normal*0.053
				shape.oval(spot, Vector3.ONE * (0.047 + 0.022 * sin(i+j)), LIGHT, 0, 5)
	for side: int in [-1,1]:
		shape.oval(Vector3(side*2.368,-0.19,-4.45), Vector3(0.14,0.15,0.237), Color("101522"))
		shape.oval(Vector3(side*2.49,-0.156,-4.53), Vector3.ONE * 0.073, LIGHT)
		_fin(shape,side,[Vector3(1.69,-0.9,-3.4),Vector3(3.68,-1.41,-2.54),Vector3(5.29,-1.69,-1.04),Vector3(6.42,-1.8,0.81),Vector3(7.14,-1.5,2.8)],[1.2,1.34,0.88,0.53,0.035])
		_fin(shape,side,[Vector3(0,0,9.66),Vector3(1.26,0,9.79),Vector3(2.39,0.18,10.14),Vector3(3.47,0.37,10.65),Vector3(4.14,0.52,11.26)],[0.62,1.13,1.06,0.59,0.03])
	shape.triangle(Vector3(0,1.31,3.5),Vector3(0,2.21,5.2),Vector3(0,0.78,6.4),SEA)
	_mat.shader = preload("whale.gdshader")
	var mesh := shape.place(self,Vector3.ZERO,_mat)
	mesh.extra_cull_margin = 5.0
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reset_simulation()


func _rib(i: int,j: int) -> Vector3:
	var s: Vector3 = STATIONS[i]
	var angle := TAU * j / RIBS
	return Vector3(cos(angle)*s.y, sin(angle)*s.z, s.x)


func _fin(body: Shapes,side: int,path: Array[Vector3],width: Array[float]) -> void:
	for j in path.size()-1:
		var a := path[j] * Vector3(side,1,1)
		var b := path[j+1] * Vector3(side,1,1)
		var m := a + Vector3.UP * width[j] * 0.19
		var n := b + Vector3.UP * width[j+1] * 0.19
		for k: int in [-1,1]:
			var start := a + Vector3.BACK * width[j] * k
			var end := b + Vector3.BACK * width[j+1] * k
			body.quad(m,n,end,start,SEA if k < 0 else Color("477996"))
			body.rod(start,end,0.039,LIGHT if k < 0 else SILVER,0.86,4)


func invite(point: Vector3) -> void:
	_invited = true
	_focus = point


func reset_simulation() -> void:
	_invited = false
	_approach = 0.0
	_time = 0.0
	hide()


func _process(delta: float) -> void:
	_time += delta
	var t := _time
	visible = _clock.night > 0.12
	if not visible:
		return
	_approach = move_toward(_approach, 1.0 if _invited else 0.0, delta * 0.067)
	var point := _course(t)
	position = point
	look_at(_course(t + 0.16))
	rotate_object_local(Vector3.FORWARD,0.14*sin(t*0.31))
	_mat.set_shader_parameter("time",t)
	_mat.set_shader_parameter("presence",smoothstep(0.12,0.67,_clock.night))


func _course(t: float) -> Vector3:
	var far := Vector3(60*cos(t*0.045+0.1),45+6*sin(t*0.083),55*sin(t*0.045+0.1))
	var close := _focus + Vector3(19*cos(t*0.11),13+4*cos(t*0.066),17*sin(t*0.11))
	return far.lerp(close, smoothstep(0.0,1.0,_approach))
