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
# Each side channel leaves the main river and rejoins it around a low island.
# Start Z, end Z, bank side and maximum excursion from the main shoreline.
const FORKS := [Vector4(-102, -18, 1, 22), Vector4(28, 106, -1, 26)]
@export var braided := false

const RIDGE_DISTANCE := 200.0
const RIDGE_HEIGHT := 50.0
const BANK_OFFSETS := [0.0, 0.6, 1.5, 3.0, 5.0, 8.0, 12.0, 16.0, 22.0, 30.0, 40.0, 52.0, 66.0, 82.0, 100.0, 120.0, 140.0, 160.0, 180.0, 192.0, 200.0, 210.0, 225.0]

@onready var terrain: MeshInstance3D = $Terrain/Surface
@onready var collision: CollisionShape3D = $Terrain/Collision


func _ready() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_bank(surface, -1, 0)
	_build_bank(surface, 1, ROW_COUNT * (_profile().size() + 1))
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


func _profile() -> Array:
	if not braided:
		return BANK_OFFSETS
	var offsets := []
	for i in 69:
		offsets.append(i * 0.5)
	for x: float in BANK_OFFSETS:
		if x > 34.0:
			offsets.append(x)
	return offsets


func fork_at(z: float) -> Vector4:
	if braided:
		for fork: Vector4 in FORKS:
			if z >= fork.x and z <= fork.y:
				return fork
	return Vector4.ZERO


func channel(z: float, fork: Vector4) -> Vector2:
	var u := clampf(inverse_lerp(fork.x, fork.y, z), 0, 1)
	var curve := sin(PI * u)
	var distance := smoothstep(0.0, 10.0, minf(z - fork.x, fork.y - z)) * curve * (fork.w + 2.7 * sin(u * TAU * 2.0) + 1.1 * sin(u * TAU * 3.0))
	var width := 2.18 + 3.66 * exp(-pow((u - 0.53) * 7.0, 2)) + 0.45 * sin(3.0 * TAU * u)
	width *= smoothstep(0.0, 2.0, minf(z - fork.x, fork.y - z))
	return Vector2(stream_x(z) + fork.z * (STREAM_HALF_WIDTH + distance), width)


func water_distance(point: Vector3) -> float:
	var distance := absf(point.x - stream_x(point.z)) - STREAM_HALF_WIDTH
	var fork := fork_at(point.z)
	if fork != Vector4.ZERO:
		var arm := channel(point.z, fork)
		distance = minf(distance, absf(point.x - arm.x) - arm.y)
	return distance


func _height(offset: float, z: float, side: int) -> float:
	var level := _original_height(offset, z, side)
	if not braided:
		return level
	var x := stream_x(z) + side * (STREAM_HALF_WIDTH + offset)
	var rough := sin(0.083 * x + sin(z * 0.064)) * cos(0.092 * z - x * 0.017)
	var folds := sin(0.17 * x + z * 0.093) * sin(z * 0.13 + 0.7)
	var inland := smoothstep(24.0, 85.0, offset)
	var wild := smoothstep(18, 48, absf(z))
	level += inland * (rough * 8.8 + folds * 2.9 + sin(z * 0.037 + x * 0.07) * 5.6)
	level += smoothstep(2.0, 14.0, offset) * wild * (1.45 + 1.4 * rough + 0.5 * folds)
	level += smoothstep(65.0, 185.0, offset) * (12.0 + 18.0 * absf(sin(z * 0.056 + x * 0.029)) + 9.0 * folds)
	var shoulder := smoothstep(36.,83.,offset)
	var saddle := exp(-pow((z+34.)/46.,2.))
	var escarpment := smoothstep(-.32,.23,rough+.28*folds)
	level += shoulder*(escarpment*10.-saddle*16.+6.*cos(x*.049+z*.021))
	if offset > 1.5:
		level = maxf(0.42, level)
	var fork := fork_at(z)
	if fork.z == side:
		var arm := channel(z, fork)
		var edge := absf(x - arm.x) - arm.y
		var bank := minf(level, 0.016 + 0.24 * edge + 0.014 * edge * edge)
		if edge < 0.0:
			return maxf(-0.55, edge * 0.46)
		level = lerpf(bank, level, smoothstep(2.0, 11.0, edge))
	return level


func _original_height(offset: float, z: float, side: int) -> float:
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
	var offsets := _profile()
	var columns := offsets.size() + 1
	for row in ROW_COUNT:
		var z := row * ROW_SPACING - HALF_LENGTH
		var edge := HALF_WIDTH - side * stream_x(z) - STREAM_HALF_WIDTH
		for column in range(columns):
			var offset: float = offsets[column] if column < columns - 1 else edge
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
				if braided and (point.y < 0.2 or water_distance(point) < 1.1):
					continue
				var tree := TREE.instantiate() as Node3D
				tree.position = point - Vector3.UP * 0.35
				tree.scale = Vector3.ONE * rng.randf_range(0.68, 1.5)
				tree.rotation.y = rng.randf_range(-PI, PI)
				$Vegetation.add_child(tree)
