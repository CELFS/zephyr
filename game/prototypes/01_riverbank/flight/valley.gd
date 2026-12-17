@tool
extends Node3D

const TREE := preload("res://prototypes/01_riverbank/tree.tscn")
const HALF_WIDTH := 250.0
const HALF_LENGTH := 400.0
const RECOVERY_DELAY := 2.0
const RECOVERY_FLOOR := -2.0
const ROW_SPACING := 2.0
const ROW_COUNT := int(2.0 * HALF_LENGTH / ROW_SPACING) + 1
const KITE_HILL := Vector2(-35.0, 10.0)
const WOODLAND := Vector2(-21.0, -16.0)
const BRIDGE_Z := 24.0
const STREAM_HALF_WIDTH := 4.0
const RIDGE_DISTANCE := 200.0
const RIDGE_HEIGHT := 50.0
const BANK_OFFSETS := [0.0, 0.6, 1.5, 3.0, 5.0, 8.0, 12.0, 16.0, 22.0, 30.0, 40.0, 52.0, 66.0, 82.0, 100.0, 120.0, 140.0, 160.0, 180.0, 192.0, 200.0, 210.0, 225.0]

@onready var terrain: MeshInstance3D = $Terrain/Surface
@onready var collision: CollisionShape3D = $Terrain/Collision


func _ready() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_bank(surface, -1, 0)
	_build_bank(surface, 1, ROW_COUNT * (BANK_OFFSETS.size() + 1))
	surface.generate_normals()
	terrain.mesh = surface.commit()
	collision.shape = terrain.mesh.create_trimesh_shape()
	_plant_groves()


static func outside(point: Vector3) -> bool:
	return absf(point.x) > HALF_WIDTH or absf(point.z) > HALF_LENGTH or point.y < RECOVERY_FLOOR


func stream_x(z: float) -> float:
	return 11.0 * sin(z / 26.0) + 4.0 * sin(z / 9.0)


func porch() -> Vector3:
	return $Cottage.to_global(Vector3(1.35, 0.05, 5.25))


func landing() -> Vector3:
	var z := -4.6
	return Vector3(stream_x(z) + STREAM_HALF_WIDTH + 0.36, 0.0, z)


func _height(offset: float, z: float, side: int) -> float:
	var rise := smoothstep(0.0, 1.5, offset)
	var hills := sin(z * 0.041 + offset * 0.02) + 0.5 * cos(z * 0.079 - offset * 0.045)
	if side > 0:
		var yard := 3.3 * smoothstep(3.0, 12.0, offset)
		var ridge := 68.0 + 15.0 * hills + 18.0 * sin(z * 0.019)
		return 0.7 * rise + yard + smoothstep(22.0, 235.0, offset) * ridge

	var t := minf(offset / RIDGE_DISTANCE, 1.0)
	var slope := (RIDGE_HEIGHT - 0.5) * pow(t, 1.35)
	var hollow := exp(-pow((z - 8.0) / 13.0, 2.0))
	var relief := sin(t * PI) * (3.5 * hills - 3.0 * hollow)
	var beyond := smoothstep(RIDGE_DISTANCE, 235.0, offset)
	return 0.5 * rise + slope + relief + beyond * (12.0 * hills - 10.0)


func _bank_point(offset: float, z: float, side: int) -> Vector3:
	var x := stream_x(z) + side * (STREAM_HALF_WIDTH + offset)
	return Vector3(x, _height(offset, z, side), z)


func _build_bank(surface: SurfaceTool, side: int, first: int) -> void:
	# Follow the stream with narrow strips at the waterline and wider ones uphill.
	var columns := BANK_OFFSETS.size() + 1
	for row in ROW_COUNT:
		var z := row * ROW_SPACING - HALF_LENGTH
		var edge := HALF_WIDTH - side * stream_x(z) - STREAM_HALF_WIDTH
		for column in range(columns):
			var offset: float = BANK_OFFSETS[column] if column < columns - 1 else edge
			var point := _bank_point(offset, z, side)
			var tone := 0.5 + 0.25 * sin(point.x / 21.0) + 0.25 * cos(z / 17.0)
			var grass := Color("86ac43").lerp(Color("c2ce63"), tone)
			surface.set_color(Color("d5be88") if column == 0 else grass)
			surface.add_vertex(point)
			if row == 0 or column == 0:
				continue
			var i := first + row * columns + column
			var a := i - columns - 1
			var b := i - columns if side > 0 else i - 1
			var c := i - 1 if side > 0 else i - columns
			for index: int in [a, b, i, a, i, c]:
				surface.add_index(index)


func _plant_groves() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	for side: int in [-1, 1]:
		for center: float in [-310.0, -193.0, -92.0, -47.0, 46.0, 125.0, 210.0, 328.0]:
			for i in range(8):
				var z := center + rng.randf_range(-15.0, 15.0)
				var distance := rng.randf_range(2.0, 32.0)
				if i == 0 or i == 1:
					distance = rng.randf_range(42.0, 145.0)
				var point := _bank_point(distance, z, side)
				var tree := TREE.instantiate() as Node3D
				tree.position = point - Vector3.UP * 0.35
				tree.scale = Vector3.ONE * rng.randf_range(0.68, 1.5)
				tree.rotation.y = rng.randf_range(-PI, PI)
				$Vegetation.add_child(tree)
