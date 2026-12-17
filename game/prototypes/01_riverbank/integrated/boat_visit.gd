extends Node3D

const Chime := preload("chime.gd")
var chime := Chime.new()
var _window_step := -1
var _reach := 0.
const WINDOW_WALK := [Vector3(.36,.05,5.24),Vector3(.34,.19,3.29),Vector3(1.09,.19,2.86)]
const Tailoring := preload("tailoring.gd")
const Shapes := preload("shapes.gd")
const Boat := preload("res://entities/paper_boat/paper_boat.gd")
const HULL := preload("res://entities/paper_boat/paper_boat.tscn")
const Yard := preload("courtyard.gd")
const River := preload("../water/riverbank_water.gd")
const SKIN := Color("e69d6d")
const INDIGO := Color("32435a")
const GOLD := Color("f9ad34")

enum Stage { WAIT, WALK, LOWER, WATCH, RETURN, HOME }

@onready var yard: Yard = $"../Courtyard"
@onready var river: River = $"../WaterSystem"
signal launched

var greeting := 0.
var stage := Stage.WAIT
var _clock := 0.0
var _stride := 0.0
var _start: Vector3
var _shore: Vector3
var _child := Node3D.new()
var _coat: MeshInstance3D
var _legs: Array[MeshInstance3D] = []
var _arms: Array[MeshInstance3D] = []
var _paper := HULL.instantiate() as Boat
var _ray := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	yard.add_child(chime)
	_start = yard.land.valley.porch()
	_shore = yard.land.valley.landing()
	yard.land.hills.set_shader_parameter("porch", Vector2(_start.x, _start.z))
	yard.land.hills.set_shader_parameter("landing", Vector2(_shore.x, _shore.z))
	_ray.collision_mask = 1
	add_child(_child)
	_model()
	_paper.water = river
	_paper.freeze = true
	var hull := _paper.get_node("Hull") as CollisionShape3D
	var shape := hull.shape.duplicate() as ConvexPolygonShape3D
	var points := shape.points
	for i in points.size():
		points[i] *= 0.52
	shape.points = points
	hull.shape = shape
	(_paper.get_node("Paper") as Node3D).scale = Vector3.ONE * 0.52
	_paper.float_points = _paper.float_points.duplicate()
	for i in _paper.float_points.size():
		_paper.float_points[i] *= 0.52
	_paper.draft *= 0.52
	_paper.center_of_mass *= 0.52
	add_child(_paper)
	reset_simulation()


func _model() -> void:
	var coat := Shapes.new()
	Tailoring.garment(coat,[Vector4(-.081,.228,.174,.018),Vector4(.07,.19,.14,.013),Vector4(.28,.159,.147,0.),Vector4(.351,.184,.119,0.),Vector4(.403,.09,.085,0.)],GOLD,.047)
	coat.oval(Vector3(0,.568,-.029),Vector3(.169,.199,.171),SKIN,0,16)
	coat.oval(Vector3(0,.621,.043),Vector3(.193,.195,.158),Color("482f2c"),.18,16)
	coat.rod(Vector3(0,.358,0),Vector3(0,.422,0),.132,Color("b4472c"),.9,12)
	for k in 4:
		coat.oval(Vector3(0,.072+k*.065,-.143),Vector3.ONE*.011,INDIGO,0,6)
	for j in 9:
		var angle := j*.317-1.27
		var lock := Vector3(.163*sin(angle),.699+.025*sin(3.*angle),-.15*cos(angle))
		coat.oval(lock,Vector3(.041,.064,.049),Color("50342b"))
	coat.oval(Vector3(0,.548,-.194),Vector3(.024,.028,.021),SKIN.darkened(.05))
	coat.rod(Vector3(0, 0.74, 0), Vector3(0, 0.765, 0), 0.33, Color("e7b867"), 1.0, 14)
	coat.rod(Vector3(0, 0.76, 0), Vector3(0, 0.91, 0), 0.218, Color("f5ce7e"), 0.77, 12)
	coat.rod(Vector3(0, 0.765, 0), Vector3(0, 0.81, 0), 0.224, Color("b34428"), 0.96, 12)
	for side: int in [-1, 1]:
		coat.oval(Vector3(side*.068,.579,-.184),Vector3(.014,.017,.011),INDIGO)
		coat.oval(Vector3(side*.066,.587,-.193),Vector3.ONE*.004,Color.WHITE,0,5)
		coat.rod(Vector3(0,.503,-.188),Vector3(.032*side,.508,-.18),.004,Color("a05943"),.36,4)
		coat.oval(Vector3(side*.163,.554,.0),Vector3(.024,.041,.027),SKIN)
		var leg := Shapes.new()
		leg.rod(Vector3.ZERO, Vector3.DOWN * 0.45, 0.093, INDIGO, 0.66, 8)
		leg.clump(Vector3(0, -0.45, -0.046), Vector3(0.092, 0.078, 0.15), Color("8c3c2c"), 1.1)
		_legs.append(leg.place(_child, Vector3(side * 0.104, 0.51, 0)))
	_coat = coat.place(_child, Vector3.UP * 0.51)
	for side: int in [-1, 1]:
		var arm := Shapes.new()
		arm.rod(Vector3.ZERO, Vector3.DOWN * 0.316, 0.08, GOLD, 0.76, 8)
		arm.oval(Vector3(0,-.347,0),Vector3(.057,.074,.058),SKIN)
		arm.rod(Vector3.DOWN*.267,Vector3.DOWN*.304,.063,Color("d57629"),1.,9)
		_arms.append(arm.place(_coat, Vector3(side * 0.178, 0.348, 0)))


func paper_position() -> Vector3:
	return _paper.global_position


func reset_simulation() -> void:
	chime.reset_simulation()
	_window_step = -1
	_reach = 0.
	greeting = 0.
	stage = Stage.WAIT
	_clock = 0.0
	_stride = 0.0
	_coat.position.y = 0.51
	_coat.rotation = Vector3.ZERO
	for leg in _legs:
		leg.rotation.x = 0.0
	_child.position = _start
	_child.rotation.y = yard.rotation.y
	_child.show()
	_child.reset_physics_interpolation()
	_paper.freeze = true
	_paper.linear_velocity = Vector3.ZERO
	_paper.angular_velocity = Vector3.ZERO
	_paper.collision_layer = 0
	_paper.collision_mask = 0
	_paper.show()
	_paper.transform = yard.transform * Transform3D(Basis(Vector3.UP, 1.29), Vector3(1.35, 1.024, 4.4))
	_paper.reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_clock += delta
	chime.advance(river.field.sample_at(chime.global_position-Vector3.UP*.61,false),delta)
	if _window_step<0 and chime.waiting and stage in [Stage.WAIT,Stage.HOME] and yard.land.daylight.night<.55:
		_window_step = 0
	if _window_step>=0:
		_answer_chime(delta)
		return
	if stage == Stage.WAIT or stage == Stage.HOME:
		_child.visible = yard.land.daylight.night < 0.55
		if not _child.visible:
			return
		var air := river.field.sample_at(_child.position + Vector3.UP * 1.3)
		var brace := smoothstep(0.8, 3.2, air.length())
		_coat.rotation.x = -0.09 + 0.045 * sin(_clock * 1.9) - 0.15 * brace
		_coat.rotation.y = sin(_clock * 0.73) * 0.24
		_arms[0].rotation.x = 0.7 + brace * 1.96
		_arms[1].rotation.x = 0.72 + sin(_clock * 2.2) * 0.18
		if greeting>0.:
			greeting = maxf(0.,greeting-delta)
			for arm in _arms:
				arm.rotation.x = 2.54+.3*sin(_clock*5.)
		if stage == Stage.WAIT and river.boat.position.distance_to(river.backwater.global_position) >= 3.9:
			_coat.rotation.y = 0.0
			_next(Stage.WALK)
	if stage >= Stage.WATCH and _paper.visible and river.valley.outside(_paper.position):
		_paper.hide()
		_paper.freeze = true
		_paper.collision_layer = 0
		_paper.collision_mask = 0
	if stage == Stage.HOME or stage == Stage.WAIT:
		return
	var moving := stage == Stage.WALK or stage == Stage.RETURN
	if moving:
		var goal := _shore if stage == Stage.WALK else _start
		goal.y = _child.position.y
		if _child.position.distance_to(goal) > 0.04:
			_child.look_at(goal)
			_child.position = _child.position.move_toward(goal, delta * 1.46)
			_stride += delta * 10.2
		elif stage == Stage.WALK:
			_next(Stage.LOWER)
		else:
			_child.rotation.y = yard.rotation.y
			_next(Stage.HOME)
	_ray.from = Vector3(_child.position.x, 7, _child.position.z)
	_ray.to = _ray.from - Vector3.UP * 8
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if not hit.is_empty():
		_child.position.y = hit.position.y
	var bend := smoothstep(0.0, 1.25, _clock) if stage == Stage.LOWER else 0.0
	if stage == Stage.WATCH:
		bend = 1.0 - smoothstep(0.0, 1.4, _clock)
	var gait := sin(_stride) if moving and stage != Stage.HOME else 0.0
	_coat.position.y = 0.51 + absf(gait) * 0.036 - bend * 0.23
	_coat.rotation.x = -bend * 1.14
	for i in 2:
		_legs[i].rotation.x = gait * (0.52 if i else -0.52) - bend * 0.8
		_arms[i].rotation.x = 1.46 if stage <= Stage.LOWER else gait * (-0.45 if i else 0.45)
	if stage <= Stage.LOWER:
		var hold := _coat.to_global(Vector3(0, 0.34, -0.39))
		_paper.position = _paper.position.lerp(hold, 1.0 - exp(-12.0 * delta))
		_paper.rotation.y = _child.rotation.y + PI * 0.5
		if stage == Stage.LOWER and _clock > 1.32:
			_paper.collision_mask = 1
			_paper.collision_layer = 2
			_paper.freeze = false
			_paper.linear_velocity = Vector3(-0.46, 0.0, 0.1)
			_next(Stage.WATCH)
			launched.emit()
	elif stage == Stage.WATCH and _clock > 6.0:
		_next(Stage.RETURN)


func _next(next_stage: Stage) -> void:
	stage = next_stage
	_clock = 0.0


func _answer_chime(delta: float) -> void:
	_child.show()
	var point := _start
	var count := WINDOW_WALK.size()
	if _window_step<2*count-1:
		point = yard.to_global(WINDOW_WALK[mini(_window_step,2*count-2-_window_step)])
	var gap := point-_child.position
	var reaching := _window_step==count-1 and gap.length()<.038
	var direction := chime.global_position-_child.position if reaching else gap
	_child.rotation.y = lerp_angle(_child.rotation.y,atan2(-direction.x,-direction.z),minf(1.,delta*9.))
	_child.position = _child.position.move_toward(point,delta*1.81)
	_stride += delta*10.
	_coat.rotation.x = -.065
	_coat.rotation.y = 0.
	_coat.position.y = .51+(.028*absf(sin(_stride)) if not reaching else .031)
	for j in 2:
		var swing := .42*sin(_stride)*(1 if j else -1)
		_legs[j].rotation.x = .0 if reaching else swing
		_arms[j].rotation.x = (2.46 if j==1 else .4) if reaching else -swing
	if gap.length()>.038:
		return
	if reaching:
		_reach += delta
		if _reach>.45 and chime.waiting:
			chime.answer()
		if _reach<1.46:
			return
		_reach = 0.
	_window_step += 1
	if _window_step==2*count:
		_window_step = -1
		_child.rotation.y = yard.rotation.y
		_coat.position.y = .51
		for leg in _legs:
			leg.rotation.x = 0.
