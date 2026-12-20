extends MultiMeshInstance3D

const Wind := preload("res://systems/wind/wind_system.gd")
const Shapes := preload("shapes.gd")
const LIMIT := 384
var _field: Wind
var _mist := MultiMeshInstance3D.new()
var _timer := .0
var _offset := Vector3.ZERO
var _puffs := .0
var simple := false
var _vapour := ShaderMaterial.new()


func setup(wind: Wind) -> void:
	_field = wind
	var strokes := Shapes.new()
	for axis: Vector3 in [Vector3.RIGHT,Vector3.UP]:
		strokes.quad(Vector3.FORWARD*.55,axis*.49,Vector3.BACK*.45,-axis*.49,Color.WHITE)
	var ink := StandardMaterial3D.new()
	ink.vertex_color_use_as_albedo = true
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_batch(self,strokes.finish(ink),LIMIT)
	add_child(_mist)
	var puff := QuadMesh.new()
	_vapour.shader = preload("vapour.gdshader")
	_vapour.set_shader_parameter("grain",preload("grain.tres"))
	puff.material = _vapour
	_batch(_mist,puff,192)


func _batch(node: MultiMeshInstance3D,shape: Mesh,limit: int) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = node==_mist
	batch.mesh = shape
	batch.instance_count = limit
	batch.visible_instance_count = 0
	node.multimesh = batch


func _clouds(eye: Vector3,night: float) -> void:
	var air := _field.climate
	var count := 0
	var origin := air.slot(eye)
	var light := Color("fff3d9").lerp(Color("687fa1"),night)
	var radius := 3 if simple else 5
	_vapour.set_shader_parameter("simple",simple)
	for row in range(-radius,radius+1):
		for column in range(-radius,radius+1):
			var i := origin+row*air.WIDTH+column
			if i<0 or i>=air.SIZE or abs(i%air.WIDTH-origin%air.WIDTH)>radius:
				continue
			var cell := air.state[i]
			var p := air.position(i)
			var v := air.velocity[i]
			var cover := smoothstep(.15,.48,cell.z)
			var fog := smoothstep(.44,.69,cell.y)*(1.-smoothstep(.21,.46,cell.x))
			for layer in 2:
				var opacity := cover if layer==0 else fog
				if opacity<.035 or count>=192:
					continue
				var phase := i*2.399+_field.elapsed*.071
				var center := p+Vector3(6.*sin(phase),air.CLOUD_BASE+10.+3.*sin(i*.73) if layer==0 else 2.+sin(phase),5.*cos(phase))
				center += v*sin(phase*.61)*2.2
				var d := center.distance_to(eye)
				var fade := smoothstep(8.,23.,d)*(1.-smoothstep(48.,76.,d) if simple else 1.-smoothstep(85.,128.,d))
				if fade<.01:
					continue
				var tint := light.lerp(Color("788f9e"),minf(.56,cell.z))
				var size := Vector3(36.,10.+3.*sin(i*.66),1.) if layer==0 else Vector3(28.,3.2,1.)
				_mist.multimesh.set_instance_transform(count,Transform3D(Basis.from_scale(size),center))
				_mist.multimesh.set_instance_color(count,Color(tint,opacity*fade*(.44 if layer==0 else .24)))
				_mist.multimesh.set_instance_custom_data(count,Color(fmod(i*.618,1.),fmod(i*.421,1.),float(layer),sin(phase)))
				count += 1
	_mist.multimesh.visible_instance_count = count


func advance(delta: float,night: float,sun_axis: Vector3) -> void:
	_timer += delta
	if _timer<(.048 if simple else .032):
		return
	var eye := _field.player.global_position
	var sky := _field.climate
	var wind := sky.flow(eye)+_field.breeze
	_offset += wind*_timer
	_puffs -= _timer
	if _puffs<=0.:
		_vapour.set_shader_parameter("sun_axis",sun_axis)
		_clouds(eye,night)
		_puffs = .26 if simple else .16
	_timer = 0.
	var rain := sky.shower
	var flakes := sky.frost
	var n := int((148. if simple else 300.)*rain)
	var pollen := roundi((34. if simple else 72.)*(1.-flakes)*(1.-smoothstep(12.,44.,sky.altitude(eye))))
	var count := 0
	var t := _field.elapsed
	var drops := Color("c2e7f4").lerp(Color("748caf"),night)
	var motes := Color("ffe6ac").lerp(Color("94becd"),night)
	for index in range(n+pollen):
		var wet := index>=pollen
		var j := index-pollen+72 if wet else index
		var ice := wet and fmod(j*.618,1.)<flakes
		var point := Vector3(j*13.431,j*9.163,j*17.279)+_offset
		if ice:
			point.x += .52*sin(t*1.77+j)
			point.z += .33*cos(j+t)
		point.y += -t*(1.14+.38*sin(j)) if ice else -t*(8.7+fmod(j*.616,2.)) if wet else .44*sin(t*1.4+j)
		var relative := (point-eye+Vector3(11,6,11)).posmodv(Vector3(22,12,22))-Vector3(11,6,11)
		var fade := (1.-smoothstep(7.,11.,relative.length()))*(1.-smoothstep(4.,6.,absf(relative.y)))
		fade *= smoothstep(.6,1.84,relative.length())
		if fade<.01:
			continue
		var axis := wind+Vector3.DOWN*9. if wet else wind+_field.sample_at(eye+relative,false)
		var scale := Vector3(.012,.012,.23) if wet else Vector3(.026,.018,.06+.043*axis.length())
		if ice:
			axis = wind*.36+Vector3.DOWN+_field.sample_at(eye+relative,false)
			scale = Vector3(.046,.046,.069)
			relative += axis.limit_length(4.)*.32
		var pose := Basis(Quaternion(Vector3.FORWARD,axis.normalized())) if axis.length_squared()>.001 else Basis.IDENTITY
		multimesh.set_instance_transform(count,Transform3D(pose.scaled_local(scale),eye+relative))
		multimesh.set_instance_color(count,Color(Color("f5fbff") if ice else drops if wet else motes,fade*(.64 if wet else .52*(1.-rain))))
		count += 1
	multimesh.visible_instance_count = count
