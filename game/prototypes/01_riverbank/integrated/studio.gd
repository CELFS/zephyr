extends Node3D

const Surfaces := preload("surfaces.gd")
const Shapes := preload("shapes.gd")
const Yard := preload("courtyard.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const PLASTER := Color("ffe5b6")
const WOOD := Color("885134")
const BLUE := Color("397982")
const RED := Color("df593c")
const HONEY := Color("ffbe45")

@onready var yard: Yard = $"../Courtyard"
@onready var pages: Parts = $"../Plants/Drawings"
var _sills := Shapes.new()
var _wall := Shapes.new()
var _shelves := Shapes.new()
var _dust := MultiMeshInstance3D.new()
var _phase := 0.0
var _light := OmniLight3D.new()
var _curtains: Array[MeshInstance3D] = []
var _draft := Vector2.ZERO


func _ready() -> void:
	transform = yard.transform
	var shell := yard.land.valley.get_node("Cottage") as StaticBody3D
	for item: String in ["Walls", "LeftWindow", "RightWindow"]:
		(shell.get_node(item) as MeshInstance3D).hide()
	(shell.get_node("WallsCollision") as CollisionShape3D).disabled = true
	# Both sash openings are wide enough for a carried current.
	_wall.box(Vector3(0, 0.56, 1.94), Vector3(6, 1.12, 0.12), PLASTER)
	_wall.box(Vector3(0, 3.05, 1.94), Vector3(6, 0.7, 0.12), PLASTER)
	_wall.box(Vector3(0, 1.91, 1.94), Vector3(2.3, 1.58, 0.12), PLASTER)
	_wall.box(Vector3(0, 1.7, -1.94), Vector3(6, 3.4, 0.12), PLASTER)
	_wall.box(Vector3(0, 0.13, 0), Vector3(6, 0.14, 4), WOOD)
	for i in 16:
		_shelves.box(Vector3(0, 0.203, -1.875 + i * 0.25), Vector3(6, 0.01, 0.244), WOOD.lightened(0.08 + 0.04 * (i % 3)))
	for side: int in [-1, 1]:
		_wall.box(Vector3(side * 2.94, 1.7, 0), Vector3(0.12, 3.4, 4), PLASTER)
		_wall.box(Vector3(side * 2.775, 1.91, 1.94), Vector3(0.45, 1.58, 0.12), PLASTER)
		_sills.box(Vector3(side * 1.85, 1.12, 1.83), Vector3(1.52, 0.065, 0.32), WOOD)
		_shelves.box(Vector3(side * 1.85, 2.79, 1.7), Vector3(1.96, 0.055, 0.055), WOOD)
		for k: int in [-1, 1]:
			var drape := Shapes.new()
			for j in 8:
				for row in 10:
					drape.quad(_pleat(j, row), _pleat(j + 1, row), _pleat(j + 1, row + 1), _pleat(j, row + 1), BLUE if row == 8 else Color("fff7dc"))
			_curtains.append(drape.place(self, Vector3(side * 1.85 + k * 0.63, 2.78, 1.7), yard.land.fabric))
		_shelves.box(Vector3(side * 1.54, 3.26, 0), Vector3(0.15, 0.23, 4), WOOD)
	_wall.box(Vector3(0, 3.37, 0), Vector3(6, 0.06, 4), PLASTER)
	_furnish()
	_wall.place(self,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.LIME)).create_trimesh_collision()
	_sills.place(self,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.TIMBER)).create_trimesh_collision()
	_shelves.place(self,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.TIMBER))
	_sketches()
	var light := _light
	light.light_color = Color("ffdeaa")
	light.light_energy = 1.15
	light.omni_range = 4.3
	light.position = Vector3(0, 2.35, 0.2)
	add_child(light)
	var dust := MultiMesh.new()
	dust.transform_format = MultiMesh.TRANSFORM_3D
	var fleck := Shapes.new()
	fleck.clump(Vector3.ZERO, Vector3.ONE * 0.008, Color("fff8b8"), 0.0)
	dust.mesh = fleck.finish()
	dust.instance_count = 82
	_dust.multimesh = dust
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)


func _pleat(i: int, row: int) -> Vector3:
	return Vector3((i - 4) * 0.052, -row * 0.151, 0.04 * sin(i * 1.63))


func _furnish() -> void:
	_wall.box(Vector3(1.4, 1.01, -1.31), Vector3(2.48, 0.094, 0.98), WOOD)
	for x: float in [0.29, 2.51]:
		for z: float in [-1.65, -0.92]:
			_shelves.box(Vector3(x, 0.59, z), Vector3(0.095, 0.79, 0.095), WOOD)
	for j in 5:
		_shelves.box(Vector3(-1.56, 0.26 + j * 0.51, -1.65), Vector3(2.24, 0.062, 0.44), WOOD)
		for i in 12:
			var h := 0.26 + 0.147 * absf(sin(j * 8.2 + i * 4.4))
			var color: Color = [BLUE, RED, HONEY, PLASTER, WOOD][(i + 2 * j) % 5]
			var base := Vector3(-2.5 + i * 0.162, 0.29 + j * 0.51, -1.62)
			_shelves.box(base + Vector3.UP * h * 0.5, Vector3(0.154, h, 0.31), color)
			_shelves.box(base + Vector3(0, h * 0.72, 0.159), Vector3(0.13, 0.022, 0.01), PLASTER)
	_wall.box(Vector3(-1.56, 1.25, -1.67), Vector3(2.2, 2.08, 0.3), WOOD)
	_shelves.rod(Vector3(2.4, 1.055, -1.55), Vector3(2.4, 1.26, -1.55), 0.098, BLUE, 0.82, 12)
	for i in 6:
		var base := Vector3(2.4, 1.17, -1.55)
		var tip := base + Vector3(0.14, 0.23 + i * 0.019, 0).rotated(Vector3.UP, i * 2.4)
		_shelves.rod(base, tip, 0.014, RED if i % 2 else HONEY)
		_shelves.rod(tip, tip + Vector3.UP * 0.04, 0.014, WOOD, 0.05)
	# A framed view of the same hill, hung just above the loose drawings.
	_shelves.box(Vector3(1.23, 2.16, -1.84), Vector3(1.78, 1.22, 0.078), WOOD)
	_shelves.box(Vector3(1.23, 2.16, -1.79), Vector3(1.63, 1.07, 0.04), Color("93cdd4"))
	_shelves.triangle(Vector3(0.42, 1.63, -1.76), Vector3(2.03, 1.63, -1.76), Vector3(1.71, 2.04, -1.76), Color("81a447"))
	_kite(_shelves, Vector3(0.99, 2.32, -1.75), Vector3.RIGHT * 0.19, Vector3.UP * 0.24)
	for i in 11:
		_shelves.box(Vector3(-0.73, 0.216, -0.8 + i * 0.17), Vector3(2.36, 0.012, 0.17), BLUE if i % 3 else PLASTER)


func _kite(mesh: Shapes, center: Vector3, across: Vector3, up: Vector3) -> void:
	mesh.triangle(center - across, center + up, center + across, RED)
	mesh.triangle(center - across, center - up * 1.32, center + across, HONEY)
	mesh.rod(center - up * 1.32, center - up * 1.83 + across * 0.54, 0.005, WOOD)


func _sketches() -> void:
	var sheet := Shapes.new()
	sheet.box(Vector3.ZERO, Vector3(0.39, 0.006, 0.31), Color("ffefcf"))
	for side: int in [-1, 1]:
		_kite(sheet, Vector3(0, 0.005 * side, -0.015), Vector3.RIGHT * 0.092, Vector3.FORWARD * 0.097)
	var rng := RandomNumberGenerator.new()
	rng.seed = 306
	for i in 4:
		var pose := Transform3D(Basis(Vector3.UP, sin(i * 4.3) * 0.28), Vector3(0.53 + i * 0.51, 1.08, -1.24 + sin(i * 2.7) * 0.16))
		pages.attach(self, pose, Color.WHITE, rng)
	pages.prepare(sheet.finish(), yard.land.field.player)


func air_through_window(side: int) -> void:
	_draft[0 if side<0 else 1] = 1.


func clear_air() -> void:
	_draft = Vector2.ZERO
	for drape in _curtains:
		drape.rotation.x = 0.
		drape.rotation.z = 0.


func _physics_process(delta: float) -> void:
	_draft = _draft.move_toward(Vector2.ZERO,delta*.31)
	for j in _curtains.size():
		var pull := sin(PI*_draft[floori(j/2.)])
		_curtains[j].rotation.x = pull*.38
		_curtains[j].rotation.z = (.23 if j%2 else -.23)*pull
	var field := yard.land.field
	pages.advance(field, delta)
	_light.light_energy = 0.82 + yard.land.dusk * 1.52
	_phase -= delta
	if _phase > 0.0 or field.player.position.distance_squared_to(position) > 100.0:
		return
	_phase = 0.055
	var t := field.elapsed
	var drift := global_basis.inverse() * field.sample_at(to_global(Vector3(1.7, 1.9, 1.5)))
	for i in _dust.multimesh.instance_count:
		var point := Vector3(1.62 + 0.71 * sin(i * 5.1 + t * 0.33), 0.5 + fposmod(i * 0.41 + t * 0.11, 2.1), 0.52 + sin(i * 2.8 + t * 0.4))
		_dust.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, point + drift * 0.15))
