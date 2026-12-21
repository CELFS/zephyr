@tool
extends Node3D

const Country := preload("hill_country.gd")
const TREE := preload("res://prototypes/01_riverbank/tree.tscn")
const HALF_WIDTH := 400.0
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


var fitted_ground: Callable
var island_landing := Vector3.INF
var fold_routes: Array[Array] = []
var original_lengths := PackedFloat32Array()


func _ready() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_bank(surface, -1, 0)
	_build_bank(surface, 1, _rows().size() * (_profile().size() + 1))
	if not braided or Engine.is_editor_hint(): surface.generate_normals()
	terrain.mesh = surface.commit()
	if braided and not Engine.is_editor_hint():
		# The survey reads the original surface before grass, houses and physics use it.
		var survey: RefCounted = load("res://prototypes/01_riverbank/integrated/trail_grading.gd").new()
		original_lengths = survey.call("fit",self)
	collision.shape = terrain.mesh.create_trimesh_shape()
	if braided:
		for site: Vector3 in [Vector3(-54,-53,2.),Vector3(-83,-27,2.6),Vector3(-71,79,3.),Vector3(54,31,1.54),Vector3(78,-94,3.),Vector3(49,88,2.14),Vector3(-93,184,3.3),Vector3(124,206,3.6),Vector3(-48,-173,2.8),Vector3(101,-265,3.2)]:
			var side := signi(int(site.x))
			var point := _bank_point(absf(site.x-stream_x(site.y))-STREAM_HALF_WIDTH,site.y,side)
			if fitted_ground.is_valid(): point = fitted_ground.call(Vector2(point.x,point.z))
			ledges.append(Vector4(point.x,point.y,point.z,site.z*2.5))
	_plant_groves()


static func outside(point: Vector3) -> bool:
	return point.x*point.x+point.z*point.z>1400.*1400. or point.y < RECOVERY_FLOOR


func stream_x(z: float) -> float:
	return 11.0 * sin(z / 26.0) + 4.0 * sin(z / 9.0)


func porch() -> Vector3:
	return $Cottage.to_global(Vector3(1.35, 0.05, 5.1))


func landing() -> Vector3:
	var z := -4.6
	return Vector3(stream_x(z) + STREAM_HALF_WIDTH + 0.36, 0.0, z)


func _profile() -> Array:
	if not braided:
		return BANK_OFFSETS
	var offsets := []
	for i in 69:
		offsets.append(i * 0.5)
	for i in range(36,81,2):
		offsets.append(float(i))
	for i in range(85,376,5):
		offsets.append(float(i))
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


func width_at(z: float) -> float:
	if not braided:
		return STREAM_HALF_WIDTH
	if z>143.:
		return Country.inlet(z)
	return STREAM_HALF_WIDTH+31.*exp(-pow((z+256.)/36.,2.))*(.94+.09*sin(z*.24))


func water_distance(point: Vector3) -> float:
	if braided and point.z>157.:
		var p := Vector2(point.x,point.z)
		if point.z>HALF_LENGTH: return Country.Isles.shore(p)
		# Beyond the last incised cross section the sea mesh also runs under dry land.
		var width := width_at(point.z) if point.z<243. else minf(width_at(point.z),30.)
		var d := minf(Country.shore(point.x)-point.z,absf(point.x-stream_x(point.z))-width)
		if point.z>=218. and point.z<243.:
			var height := _height(maxf(0.,absf(point.x-stream_x(point.z))-STREAM_HALF_WIDTH),point.z,1 if point.x>=stream_x(point.z) else -1)
			if height>Country.SEA and d<0.: d = (height-Country.SEA)*4.
		return maxf(d,Country.island(p)*24.)
	var distance := absf(point.x - stream_x(point.z)) - width_at(point.z)
	var fork := fork_at(point.z)
	if fork != Vector4.ZERO:
		var arm := channel(point.z, fork)
		distance = shore_distance(point.x,distance,arm)
	return distance


# Smooth union near the mouths. Terrain, planting and water use the same edge.
func shore_distance(x: float,main: float,arm: Vector2) -> float:
	if arm.y<=.001:
		return main
	var side := absf(x-arm.x)-arm.y
	var span := 2.65*smoothstep(.0,1.3,arm.y)
	if span<.001:
		return main
	var blend := maxf(0.,1.-absf(side-main)/span)
	return minf(main,side)-.25*span*blend*blend


func waterline(z: float) -> float:
	if not braided:
		return 0.
	return 1.46*(1.-smoothstep(-95.,-81.,z))+.77*(1.-smoothstep(-44.,-23.,z))-.64*smoothstep(31.,44.,z)-.48*smoothstep(81.,98.,z)


func _height(offset: float, z: float, side: int) -> float:
	var level := _original_height(offset, z, side)
	if not braided:
		return level
	var x := stream_x(z) + side * (STREAM_HALF_WIDTH + offset)
	var wild := smoothstep(18.,52.,absf(z))
	level += smoothstep(2.,18.,offset)*wild*(1.38+.76*cos(z*.046+x*.051))
	# Keep the river terraces, then join the continuous, world-aligned ridges.
	if offset>27.:
		level = lerpf(level,Country.upland(x,z),smoothstep(27.,76.,offset))
	if side>0:
		var quay := absf(z-Country.QUAY_Z)
		level = lerpf(level,.69,(1.-smoothstep(2.85,6.,quay))*smoothstep(.15,1.1,offset)*(1.-smoothstep(4.2,8.,offset)))
		var loom := maxf(absf(x-Country.LOOM.x),absf(z-Country.LOOM.z))
		level = lerpf(level,3.92,1.-smoothstep(4.8,7.,loom))
	if offset > 1.5:
		level = maxf(0.42, level)
	var fork := fork_at(z)
	if fork.z == side:
		var arm := channel(z, fork)
		var edge := shore_distance(x,offset,arm)
		var bank := minf(level, 0.016 + 0.24 * edge + 0.014 * edge * edge)
		if edge < 0.0:
			return waterline(z)+maxf(-.64,edge*.46)
		level = lerpf(bank, level, smoothstep(2.0, 11.0, edge))
	level += waterline(z)*(1.-smoothstep(36.,80.,offset))
	if z>133. or z< -142.:
		var p := Vector2(x,z)
		var edge := offset+STREAM_HALF_WIDTH-width_at(z)
		if z<243.:
			var bed := waterline(z)+clampf(edge*.21,-2.,4.)
			level = lerpf(bed,level,smoothstep(1.,22.,edge))
		if z>133.:
			level = Country.coast(p,level)
			if z<257.:
				var mouth := absf(x-stream_x(z))-minf(width_at(z),30.)
				level = minf(level,waterline(z)+maxf(-2.,.26*mouth)+.05*pow(maxf(0.,mouth),2.))
	var mill := Vector2(x-Country.RIDGE.x,z-Country.RIDGE.z).length()
	return lerpf(Country.RIDGE.y,level,smoothstep(10.,36.,mill))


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


func _rows() -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i in ROW_COUNT:
		var z := i*ROW_SPACING-HALF_LENGTH
		result.append(z)
		if braided and (16.<absf(z+1.) and absf(z+1.)<108.):
			result.append(z+.5)
			result.append(z+1.)
			result.append(z+1.5)
	return result


func _build_bank(surface: SurfaceTool, side: int, first: int) -> void:
	# Follow the stream with narrow strips at the waterline and wider ones uphill.
	var offsets := _profile()
	var columns := offsets.size() + 1
	var ordinates := _rows()
	for row in ordinates.size():
		var z := ordinates[row]
		var edge := (HALF_WIDTH if braided else 250.) - side * stream_x(z) - STREAM_HALF_WIDTH
		for column in range(columns):
			var offset: float = offsets[column] if column < columns - 1 else edge
			var point := _bank_point(offset, z, side)
			var tone := 0.5 + 0.25 * sin(point.x / 21.0) + 0.25 * cos(z / 17.0)
			var grass := Color("86ac43").lerp(Color("c2ce63"), tone)
			surface.set_uv2(Vector2(waterline(z),1.))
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


func perimeter() -> PackedVector3Array:
	var edge := PackedVector3Array()
	var offsets := _profile()
	for side: int in [-1,1]:
		var z := HALF_LENGTH*side
		for j in offsets.size():
			edge.append(_bank_point(offsets[offsets.size()-1-j],z,-side))
		for offset: float in offsets:
			edge.append(_bank_point(offset,z,side))
		for ordinate in _rows():
			var along := -side*ordinate
			edge.append(_bank_point((HALF_WIDTH if braided else 250.)-side*stream_x(along)-STREAM_HALF_WIDTH,along,side))
	return edge


func quay() -> Vector3:
	return Vector3(stream_x(Country.QUAY_Z)+5.7,.85,Country.QUAY_Z)


func cultivated(point: Vector3, margin := .0) -> bool:
	if not braided:
		return false
	if point.z>HALF_LENGTH: return Country.Isles.reserved(Vector2(point.x,point.z),margin)
	if point.z< -225.:
		for fold: Dictionary in Country.FOLDS:
			if Vector2(point.x,point.z).distance_to(fold.at)<18.+margin: return true
	if point.distance_to(Country.PORT)<13. or point.distance_to(Country.LIGHT)<6. or Vector2(point.x-Country.RIDGE.x,point.z-Country.RIDGE.z).length()<19.:
		return true
	if absf(point.x-13.)<10. and absf(point.z+13.)<10.:
		var local := ($Cottage as Node3D).to_local(point)
		if absf(local.x)<3.71+margin and local.z> -2.6-margin and local.z<3.92+margin:
			return true
		if absf(local.x-4.84)<1.96+margin and absf(local.z-3.31)<.74+margin:
			return true
		if absf(local.x-1.35)<1.54+margin and absf(local.z-4.52)<.87+margin:
			return true
	var textile := point-Country.LOOM
	if absf(textile.x)<4.72+margin and absf(textile.z)<4.83+margin:
		return true
	if absf(point.z-Country.QUAY_Z)<3.38+margin and absf(point.x-quay().x)<3.64+margin:
		return true
	return false


func tree_blocked(point: Vector3,margin: float) -> bool:
	if Country.open_shore(point,margin): return true
	if absf(point.z-BRIDGE_Z)<1.12+margin and absf(point.x-stream_x(BRIDGE_Z))<6.8+margin: return true
	if absf(point.z-Country.QUAY_Z)<3.38+margin and absf(point.x-quay().x)<3.64+margin: return true
	return false


func plantable(point: Vector3) -> bool:
	return not braided or (point.y>waterline(point.z)+.065 and not cultivated(point,.23) and water_distance(point)>.08 and not stone_at(point,.14))


var paths_mask: Image
var ledges: Array[Vector4] = []


func stone_at(point: Vector3,padding: float) -> bool:
	for rock: Vector4 in ledges:
		if absf(point.z-rock.z)<rock.w+padding and Vector2(point.x-rock.x,point.z-rock.z).length_squared()<pow(rock.w+padding,2.):
			return true
	return false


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
				if braided:
					var across := absf(_height(distance+1.,z,side)-_height(distance-1.,z,side))
					var along := absf(_height(distance,z+1.,side)-_height(distance,z-1.,side))
					if maxf(across,along)>.85 or cultivated(point,2.) or stone_at(point,1.5):
						continue
				if braided and (point.y < waterline(z)+.2 or water_distance(point) < 1.1):
					continue
				var tree := TREE.instantiate() as Node3D
				if fitted_ground.is_valid(): point = fitted_ground.call(Vector2(point.x,point.z))
				tree.position = point - Vector3.UP * 0.35
				tree.scale = Vector3.ONE * rng.randf_range(0.68, 1.5)
				tree.rotation.y = rng.randf_range(-PI, PI)
				if braided and tree_blocked(tree.position,tree.scale.x):
					tree.free()
					continue
				$Vegetation.add_child(tree)
