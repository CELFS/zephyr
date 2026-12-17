extends Node3D

const Shapes := preload("shapes.gd")
const Landscape := preload("landscape.gd")
const OAK := Color("975832")
const CREAM := Color("fff2ce")
const TEAL := Color("347a77")
const CLAY := Color("c85332")

@onready var land: Landscape = $"../Landscape"
var rotor: MeshInstance3D
var spin := 0.0
var linens: Array[MeshInstance3D] = []


func _ready() -> void:
	transform = land.valley.get_node("Cottage").transform
	var house := Shapes.new()
	for side: int in [-1, 1]:
		var x := 1.85 * side
		house.box(Vector3(2.97 * side, 1.68, 2.04), Vector3(0.16, 3.45, 0.19), OAK)
		house.box(Vector3(x, 1.8, 2.07), Vector3(1, 1.13, 0.04), Color("efbb76"))
		for j in range(-1, 2):
			house.box(Vector3(x + j * 0.53, 1.8, 2.12), Vector3(0.065, 1.3, 0.1), CREAM)
			house.box(Vector3(x, 1.8 + j * 0.6, 2.12), Vector3(1.1, 0.064, 0.1), CREAM)
		for k: int in [-1, 1]:
			for j in 8:
				house.box(Vector3(x + k * 0.82, 1.28 + j * 0.15, 2.1), Vector3(0.4, 0.14, 0.08), TEAL.lightened(j * 0.018))
		house.box(Vector3(x, 1.08, 2.23), Vector3(1.3, 0.23, 0.35), CLAY)
		for j in 14:
			var point := Vector3(x - 0.58 + j * 0.09, 1.23, 2.24)
			house.clump(point, Vector3(0.13, 0.16, 0.13), Color("477e39"), j)
			house.clump(point + Vector3(0, 0.16 + sin(j) * 0.06, 0.04), Vector3.ONE * 0.085, CREAM if j % 3 else Color("fc6653"), j)
		for j in 12:
			var z := (j + 0.5) * 0.207
			house.box(Vector3(0, 5.61 - z * 0.898, side * z), Vector3(7.12, 0.08, 0.33), CLAY.darkened((j % 3) * 0.048), Basis(Vector3.RIGHT, side * 0.64))
	house.box(Vector3(0, 3.31, 2.38), Vector3(7.15, 0.19, 0.21), OAK)
	house.box(Vector3(1.9, 6.17, -0.5), Vector3(0.9, 0.16, 0.9), OAK)
	for j in 7:
		house.box(Vector3(-0.45 + j * 0.15, 1.17, 2.08), Vector3(0.14, 2.33, 0.06), TEAL)
	house.clump(Vector3(0.3, 1.05, 2.18), Vector3.ONE * 0.066, Color("f5bf5f"), 0.0)
	for i in 5:
		house.box(Vector3(0, 0.1, 2.19 + i * 0.25), Vector3(6.4, 0.18, 0.24), OAK.lightened(0.06 * (i % 2)))
	house.place(self)
	_laundry()
	_table()


func _laundry() -> void:
	var line := Shapes.new()
	for x: float in [-4.7, -0.35]:
		line.rod(Vector3(x, -1.5, 5.15), Vector3(x, 2.45, 5.15), 0.065, OAK)
	line.rod(Vector3(-4.7, 2.28, 5.15), Vector3(-0.35, 2.28, 5.15), 0.012, OAK)
	for i in 4:
		var x := -4.13 + i * 1.04
		var cloth := Shapes.new()
		var color: Color = [CREAM, Color("66a9c5"), CREAM, Color("ee886a")][i]
		for j in 12:
			for k in 9:
				var a := _fold(j, k, i)
				var b := _fold(j + 1, k, i)
				cloth.quad(a, b, _fold(j + 1, k + 1, i), _fold(j, k + 1, i), TEAL if k == 7 else color)
		for side: int in [-1, 1]:
			line.box(Vector3(x + side * 0.33, 2.28, 5.16), Vector3(0.045, 0.14, 0.05), OAK)
		linens.append(cloth.place(self, Vector3(x, 2.28, 5.15), land.fabric))
	line.place(self)


func _fold(j: int, k: int, i: int) -> Vector3:
	return Vector3((j - 6) * 0.07, -k * (0.14 if i % 2 == 0 else 0.092), sin(j * 1.42 + i) * 0.048)


func _table() -> void:
	var table := Shapes.new()
	for x: float in [0.96, 2.44]:
		for z: float in [4.04, 4.76]:
			table.box(Vector3(x, 0.36, z), Vector3(0.085, 1.15, 0.085), OAK)
	table.box(Vector3(1.7, 0.94, 4.4), Vector3(1.8, 0.085, 0.92), OAK)
	table.box(Vector3(2.1, 1.0, 4.4), Vector3(0.58, 0.032, 0.52), CREAM, Basis(Vector3.UP, 0.17))
	table.rod(Vector3(1.91, 1.04, 4.57), Vector3(2.24, 1.04, 4.38), 0.019, CLAY)
	table.rod(Vector3(2.47, 0.96, 4.16), Vector3(2.47, 1.89, 4.16), 0.021, TEAL)
	table.place(self).create_trimesh_collision()
	var wheel := Shapes.new()
	for i in 5:
		var axis := Vector3.UP.rotated(Vector3.BACK, i * TAU / 5)
		var edge := axis.cross(Vector3.BACK)
		var tip := axis * 0.39
		var corner := axis * 0.29 + edge * 0.23
		var fold := axis * 0.18 + Vector3.BACK * 0.097
		wheel.triangle(Vector3.ZERO, tip, corner, CLAY if i % 2 else TEAL)
		wheel.triangle(Vector3.ZERO, corner, fold, CREAM)
	wheel.clump(Vector3.BACK * 0.04, Vector3.ONE * 0.045, Color("ffc443"), 0.0)
	rotor = wheel.place(self, Vector3(2.47, 1.89, 4.29))


func reset_simulation() -> void:
	spin = 0.0
	rotor.rotation.z = 0.0


func _physics_process(delta: float) -> void:
	var air := land.field.sample_at(rotor.global_position)
	spin = lerpf(spin, clampf(-air.dot(global_basis.z) * 5.0, -21.0, 21.0), 1.0 - exp(-2.8 * delta))
	rotor.rotation.z += spin * delta
