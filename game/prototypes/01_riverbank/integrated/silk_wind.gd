extends MultiMeshInstance3D

const Flow := preload("res://systems/wind/holding_current.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const Art := preload("garden_craft.gd")
const Scent := preload("res://systems/wind/fragrance.gd")
const COUNT := 1040
const PEARL := Color("fff3c5")
const BLUE := Color("82d9ee")
const ROSE := Color("fba274")
const PALE := Color("a4f1cf")
var volume := preload("wind_volume.gd").new()
var road: Callable
var _wind: Wind
var _cursor := 0
var _edges := PackedVector3Array()
var _rain: Array[Vector3] = []
var _ground: Array[Vector3] = []
var _ages := PackedFloat32Array()
var _step := 0.


func setup(field: Wind) -> void:
	_wind = field
	add_child(volume)
	var quill := Art.Shapes.new()
	for axis: Vector3 in [Vector3.UP,Vector3.RIGHT]:
		quill.quad(Vector3.FORWARD*.53,axis*.5,Vector3.BACK*.47,-axis*.5,Color.WHITE)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = quill.finish(mat)
	batch.instance_count = COUNT
	batch.visible_instance_count = 0
	multimesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func reset() -> void:
	_edges.clear()
	volume.begin()
	if volume.multimesh: volume.finish()
	_rain.clear()
	_ground.clear()
	_ages.clear()
	multimesh.visible_instance_count = 0
	_cursor = 0


func rain(a: Vector3,b: Vector3) -> void:
	if _rain.size()<12 and a.distance_squared_to(_wind.player.position)<900.:
		_rain.append(a)
		_ground.append(b)
		_ages.append(0.)


func _mark(point: Vector3,axis: Vector3,width: float,tint: Color) -> void:
	if _cursor>=COUNT or axis.length_squared()<.000001 or width<.0004:
		return
	var rotation := Basis(Quaternion(Vector3.FORWARD,axis.normalized()))
	multimesh.set_instance_transform(_cursor,Transform3D(rotation.scaled_local(Vector3(width,width,axis.length())),point))
	multimesh.set_instance_color(_cursor,tint)
	_cursor += 1


# Follow each pencil stroke separately. A dark edge keeps pale petals readable against water.
func _outline(flow: Flow,near: bool,base: Color) -> void:
	var scale_m := flow.breath.extent()*flow.magnification
	var n := flow.design.size()
	# Reserve a few segments per joint, then spend the rest on long curves.
	var budget := (96 if volume.simple else 150) if near else 48
	if flow.breath.roaming and near:
		budget = mini(budget,maxi(48,(288 if volume.simple else 480)/maxi(1,_wind.currents.size())))
	var minimum := 4 if near else 3
	var spare := maxi(0,budget-minimum*n)
	var edge := Color("114944")
	var fade := flow.support
	if near and flow.flourish>0.:
		var age := 1.-flow.flourish
		var count := 8 if volume.simple else 16
		var shade := BLUE if flow.talent=="ACT_SURF" else Color("ffe29d")
		for i in count:
			var angle := TAU*i/count+age*signf(flow.gesture.x)*1.4
			var ray := Vector3(cos(angle),0.,sin(angle))
			var at := flow.center+ray*(.35+age)*scale_m
			at.y += (.27*sin(angle*3.+age*4.)-.23)*scale_m
			_mark(at,ray.cross(Vector3.UP)*.18*scale_m,.028*scale_m,Color(shade,.83*flow.flourish))
	for j in n:
		var part: Array = flow.design[j]
		var fraction := flow.stroke_lengths[j]/maxf(.001,flow.total_length)
		var samples := mini(42 if near else 16,minimum+floori(spare*fraction))
		var tint := base.lerp([PALE,ROSE,BLUE,PEARL][int(part[1])],.62)
		if j==flow.lead and flow.flourish>0.:
			tint = tint.lerp(Color("ffe29d"),flow.flourish*.85)
		var p := flow.spine(TAU*(j+.00001)/n)
		for k in range(1,samples+1):
			var q := flow.spine(TAU*(j+minf(.9999,float(k)/samples))/n)
			var axis := q-p
			var center := (p+q)*.5
			if near:
				volume.stroke(flow,j,p,q,tint,float(k)/samples)
			else: _mark(center,axis*1.27,.051*scale_m,Color(edge,fade*.78))
			_mark(center,axis*1.21,.027*scale_m,Color(tint,fade*.96))
			p = q


func _stream(flow: Flow,t: float,near: bool) -> void:
	var air := flow.breath
	var base := PEARL.lerp(ROSE,air.warmth)
	if air.scent.length_squared()>.0004:
		base = base.lerp(Scent.tint(air.scent),minf(.85,Scent.amount(air.scent)*1.47))
	if air.pollen>=0:
		base = base.lerp(Art.TONES[air.pollen],.62)
	base = base.lerp(BLUE,air.water*.81)
	base = base.lerp(Color("ce8044"),minf(.73,air.silt*1.64))
	base = base.lerp(Color("ffd972"),minf(.82,air.spores*1.76))
	if air.spin<0.:
		base = base.lerp(PALE,.36)
	if not air.echo.is_zero_approx():
		var pulse := .23+.62*fposmod(air.delay,1.)
		for j in 24:
			var axis := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/24.)
			_mark(flow.center+axis*pulse,axis.cross(Vector3.UP)*.15,.033,Color(PEARL,.81))
	var free := flow.breath.weave==0 and flow.form==Flow.Form.FREE and flow.layers.is_empty() and flow._stroke.size()<2
	var count := 76 if near else 27
	if _wind.currents.size()>10:
		count = 32 if near else 14
	if not flow.design.is_empty():
		_outline(flow,near,base)
		count = 0
	if air.folded:
		base = base.lerp(air.tint,.63)
	var scale_m := air.extent()
	var orbit := scale_m*flow.radius*(1.29+.36*air.wake)
	var fade := flow.support*(.6+.25*air.wake)
	var eye := _wind.player.position
	for i in count:
		var u := float(i)/count
		var phase := fposmod(u*TAU+air.angle*(.66 if free else .114),TAU)
		var tip := flow.spine(phase)
		var next := flow.spine(minf(phase+TAU/count,TAU))
		var tangent := next-tip
		if free:
			var width := orbit*(1.+.19*cos(phase*3.+t))
			tip += Vector3(cos(phase)*width,scale_m*.21*sin(phase*2.+t),sin(phase)*width)
			tangent = Vector3(-sin(phase),.24*cos(phase*2.+t),cos(phase))*.14*scale_m
		elif tangent.length_squared()>1.21*scale_m*scale_m:
			continue
		var thread := Vector3(sin(t+phase*7.),cos(phase*5.+t),sin(phase*11.+t*.73))
		tip += thread*scale_m*(.013 if i%3 else .053)
		var alpha := fade*(.62+.34*cos(phase*4.-air.angle))*smoothstep(.025*scale_m,.29*scale_m,tip.distance_to(eye))
		_mark(tip+tangent*.5,tangent.limit_length(.27*scale_m)*1.24,(.017+.014*alpha)*sqrt(scale_m),Color(base,alpha))
	if not near:
		return
	for i in mini(12,ceili(26.*air.spores+12.*air.silt)):
		var a := i*2.4+t*.81
		var mote := flow.spine(fposmod(a,TAU))+Vector3(.23*cos(a),.19*sin(t+i),.23*sin(a))
		_mark(mote,Vector3(.021,.036,.013),.035,Color("ffdb81") if i<26.*air.spores else Color("b86639"))
	if air.recording:
		for j in range(1,air.path.size(),2):
			var a := air.path[j-1]
			var b := air.path[j]
			_mark(a.lerp(b,.5),b-a,.024,Color(PALE,.67))
	if air.twin>0:
		for b in _wind.currents:
			if b.breath.identity!=air.twin or b.breath.identity<air.identity or b.releasing:
				continue
			var distance := b.center.distance_to(flow.center)
			if distance<.7 or distance>12.:
				continue
			var axis := flow.center.direction_to(b.center)
			for j in 21:
				var u := fposmod(j/21.+t*.32,1.)
				var p := flow.center.lerp(b.center,u)+Vector3.UP*sin(PI*u)*(.46+.14*cos(t+u*TAU))
				_mark(p,axis*.12,.024,Color(PALE,.58*sin(PI*u)))


# Two short tip trails share the existing thread budget. Drop them on a jump.
func _slip(t: float) -> void:
	var pilot := _wind.player as FlightPlayer
	if not pilot or pilot.listening or pilot.body_span<=.0 or pilot.velocity.length_squared()<1.:
		_edges.clear()
		return
	var eye := pilot.camera.global_basis
	var span := minf(5.,pilot.body_span)
	if not _edges.is_empty() and _edges[-1].distance_to(pilot.position+eye.x*span)>3.:
		_edges.clear()
	for side: int in [-1,1]:
		var reach := eye.x*side*span
		var lift := eye.y*span*(pilot.banking*side+.09*pilot.body_glide*sin(t*3.6))
		_edges.append(pilot.position+reach+lift)
	if _edges.size()>38:
		_edges.remove_at(0)
		_edges.remove_at(0)
	for j in range(2,_edges.size()):
		var axis := _edges[j]-_edges[j-2]
		var u := float(j)/_edges.size()
		var colour := BLUE.lerp(PEARL,u)
		_mark(_edges[j]-axis*.5,axis*1.09,.021*sqrt(span)*u,Color(colour,.47*u))


func advance(delta: float) -> void:
	_step += delta
	if _step<.031:
		return
	var t := _wind.elapsed
	_cursor = 0
	if road.is_valid(): road.call(self,t)
	_slip(t)
	var viewer := get_viewport().get_camera_3d()
	if viewer and viewer.is_in_group(&"borrowed_view"):
		var frame := viewer.global_basis
		var here := viewer.global_position
		var air := _wind.sample_at(here).limit_length(3.)
		for j in 32:
			var angle := j*2.4+t*.17
			var age := fposmod(t*.48+j*.618,1.)
			var ray := frame*Vector3(cos(angle)*.49,sin(angle)*.32,-.63-age*.32)
			var drift := air*.12+Vector3.UP*.036
			_mark(here+ray+drift*(age-.5),drift.normalized()*.031,.004,Color(PEARL,.54*sin(PI*age)))
	for j in range(_rain.size()-1,-1,-1):
		_ages[j] += _step
		for k in 16:
			var u := clampf(_ages[j]*1.24-k*.032,.0,1.)
			var d := Vector3.RIGHT.rotated(Vector3.UP,k*2.4)*.087*sqrt(k)
			_mark(_rain[j].lerp(_ground[j],u*u)+d,Vector3.DOWN*(.046+.125*u),.017,Color(BLUE,.87*sin(u*PI)))
		if _ages[j]>1.26:
			_rain.remove_at(j)
			_ground.remove_at(j)
			_ages.remove_at(j)
	_step = 0.
	volume.begin()
	for flow in _wind.currents:
		if not flow.breath.alive:
			continue
		var distance := flow.center.distance_squared_to(_wind.player.position)
		if distance<8100.:
			if viewer and flow.breath.roaming and not flow.design.is_empty():
				var reach := 2.8*flow.breath.extent()*flow.magnification
				if viewer.global_basis.z.dot(flow.center-viewer.global_position)>reach: continue
			_stream(flow,t,distance<784.)
	volume.finish()
	multimesh.visible_instance_count = _cursor
