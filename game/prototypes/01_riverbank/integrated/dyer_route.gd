extends Node3D

const Shapes := preload("shapes.gd")
const Resident := preload("resident.gd")
const Daylight := preload("daylight.gd")
const Yard := preload("courtyard.gd")
const THREAD := Color("cfa672")
const WOOD := Color("71452c")
const POINTS := [Vector3(2.79,.023,1.56),Vector3(2.81,.023,3.52),Vector3(2.26,-.027,4.81),Vector3(.89,-.02,6.08)]
const SLOTS := 3
signal collecting
signal hung
signal collection_full
var _worker: Resident
var _clock: Daylight
var _bundle := StandardMaterial3D.new()
var _original: Mesh
var _fold := BoxMesh.new()
var _sheets: Array[MeshInstance3D] = []
var _queue: ImageTexture
var _saved: Array[ImageTexture] = []
var _carried: ImageTexture
var _wait := 0.
var _slot := 0
var _count := 0
var _leg := -1
var _returning := false
var _stop := Vector3.ZERO
var _line: Node3D


func setup(worker: Resident, clock: Daylight, yard: Yard) -> void:
	_worker = worker
	_original = worker.parcel.mesh
	_fold.size = Vector3(.426,.156,.292)
	_clock = clock
	_line = Node3D.new()
	yard.add_child(_line)
	_line.position = Vector3(4.84,0,3.31)
	var poles := Shapes.new()
	for side: int in [-1,1]:
		var foot := Vector3(side*1.72,0,0)
		poles.rod(foot-Vector3.UP*1.1,foot+Vector3.UP*2.43,.071,WOOD,.71,8)
		for i in 4:
			var knot := foot+Vector3.UP*(2.13+i*.032)
			poles.rod(knot,knot+Vector3.UP*.026,.079,THREAD,.92,8)
	poles.rod(Vector3(-1.72,2.18,0),Vector3(1.72,2.18,0),.011,THREAD)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in 9:
		for x in 13:
			var uv := Vector2(x/12.,1.-y/8.)
			surface.set_uv(uv)
			surface.set_normal(Vector3.BACK)
			surface.add_vertex(Vector3((uv.x-.5)*.98,-y*.103,.018*sin(x*1.57)))
			if y and x:
				var a := y*13+x-14
				for index: int in [a,a+1,a+14,a,a+14,a+13]:
					surface.add_index(index)
	var mesh := surface.commit()
	for i in SLOTS:
		var sheet := MeshInstance3D.new()
		sheet.mesh = mesh
		sheet.position = Vector3(1.07*(i-1),2.18,0)
		var paint := ShaderMaterial.new()
		paint.shader = preload("drying_line.gdshader")
		paint.set_shader_parameter("thread",preload("grain.tres"))
		sheet.material_override = paint
		sheet.extra_cull_margin = .65
		_line.add_child(sheet)
		_sheets.append(sheet)
		for side: int in [-1,1]:
			poles.box(sheet.position+Vector3(.386*side,-.018,.021),Vector3(.036,.119,.054),THREAD)
	poles.place(_line)
	reset_simulation()


func reset_simulation() -> void:
	_queue = null
	_saved.clear()
	_carried = null
	_wait = 0.
	_slot = 0
	_count = 0
	_leg = -1
	_returning = false
	_worker.parcel.material_override = null
	_worker.parcel.mesh = _original
	for sheet in _sheets:
		sheet.hide()


func resume_print(pattern: Image) -> void:
	_saved.append(ImageTexture.create_from_image(pattern))


func dry(pattern: Image) -> void:
	if pattern==null:
		_queue = null
		return
	_queue = ImageTexture.create_from_image(pattern)
	_wait = 2.6


func working() -> bool:
	return _leg>=0


func advance(t: float,delta: float) -> void:
	for sheet in _sheets:
		if not sheet.visible:
			continue
		var air := _line.global_basis.inverse()*_clock.field.sample_at(sheet.global_position)
		var paint := sheet.material_override as ShaderMaterial
		paint.set_shader_parameter("elapsed",t+sheet.position.x)
		paint.set_shader_parameter("air",Vector2(air.x,air.z).limit_length(4.6))
	_wait = maxf(0.,_wait-delta)
	if not working():
		if (_queue==null and _saved.is_empty()) or _wait>0. or _clock.hour<6. or _clock.hour>20.:
			return
		if _saved.is_empty():
			_carried = _queue
			_queue = null
		else:
			_carried = _saved.pop_front()
		_leg = 0
		_bundle.albedo_texture = _carried
		_worker.parcel.mesh = _fold
		_worker.parcel.material_override = _bundle
		_stop = to_local(_line.to_global(Vector3(_sheets[_slot].position.x,.03,-.51)))
		collecting.emit()
	var hanging := _leg==POINTS.size()
	var point: Vector3 = _stop if hanging else POINTS[_leg]
	var aim := to_local(_sheets[_slot].global_position)
	_worker.work(point,aim,t,delta,hanging and _wait>0.,not _returning)
	if _worker.position.distance_to(point)>.041:
		return
	if hanging:
		if _carried:
			(_sheets[_slot].material_override as ShaderMaterial).set_shader_parameter("textile",_carried)
			_sheets[_slot].show()
			_carried = null
			_worker.parcel.mesh = _original
			_worker.parcel.material_override = null
			_wait = 1.65
			_count += 1
			hung.emit()
			if _count==SLOTS:
				collection_full.emit()
		if _wait>0.:
			return
		_returning = true
		_slot = (_slot+1)%SLOTS
	_leg += -1 if _returning else 1
	if _leg<0:
		_returning = false
