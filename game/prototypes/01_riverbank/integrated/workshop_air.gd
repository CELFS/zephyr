extends MultiMeshInstance3D

const Hills := preload("village_days.gd")
const Art := preload("supper_art.gd")
const Shapes := preload("shapes.gd")
const Craft := Hills.Craft
const ORIGINS := [Vector3(0,5.7,2.7),Vector3(.42,.29,-2.3),Vector3(1.,4.97,-2.),Vector3(.72,1.48,-1.57)]
const COLOURS := [Color("ffe2a2"),Color("b9e7e7"),Color("ff8034"),Color("93cd62")]
const LIMIT := 48
var _hills: Hills
var _glow := StandardMaterial3D.new()
var _note: Callable
var _timer := .0
var _hearth: MeshInstance3D


func setup(hills: Hills,note: Callable) -> void:
	_hills = hills
	_note = note
	var motes := Shapes.new()
	motes.oval(Vector3.ZERO,Vector3.ONE,Color.WHITE,.0,5)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = motes.finish(ink)
	multimesh.instance_count = LIMIT*ORIGINS.size()
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.emission_enabled = true
	_glow.albedo_color = Color("a63721")
	_glow.emission = Color("ff6620")
	var flame := Shapes.new()
	for j in 7:
		flame.oval(Vector3((j-3)*.132,.0,.0),Vector3(.101,.083+.039*cos(j*1.43),.082),Art.GOLD)
	_hearth = flame.place(hills.yards[Craft.CLAY].root,Vector3(1.,.43,-.063),_glow)
	_hearth.visibility_range_end = 55.


func pigment(p: Vector3) -> Color:
	for y in _hills.yards:
		if p.distance_squared_to(y.root.position)>144.: continue
		var origin := y.root.to_global(ORIGINS[y.kind])
		if p.distance_squared_to(origin)<9.: return COLOURS[y.kind]
	return Color.TRANSPARENT


func drift(p: Vector3,wind: Vector3,passenger: bool) -> Vector3:
	for y in _hills.yards:
		if p.distance_squared_to(y.root.position)>289.: continue
		var source := y.root.to_global(ORIGINS[y.kind])
		var d := p-source
		var radius := Vector2(d.x,d.z).length()
		if radius>4. or d.y< -1.5 or d.y>9.: continue
		var force := (1.-smoothstep(.91,4.,radius))*(1.-smoothstep(3.,9.,d.y))
		var power := clampf(.29+y.labour*.31+y.help*.54+y.speed*.14,.1,1.34)
		if passenger and force>.65: _note.call("YARD_DRAFT")
		match y.kind:
			Craft.CLAY: return wind+Vector3.UP*force*power*4.7
			Craft.MILL: return wind+y.root.basis.z*force*power*3.48+Vector3.UP*force
			Craft.SALT: return wind+Vector3.UP*force*_hills._trade._wind.climate.sun*1.83
			Craft.TEA: return wind+Vector3(-d.z,.88,d.x)*force*power
	return wind


func advance(dt: float) -> void:
	_timer -= dt
	if _timer>0.: return
	_timer = .05
	var field := _hills._trade._wind
	var t := field.elapsed
	var count := 0
	for y in _hills.yards:
		var p := y.root.to_global(ORIGINS[y.kind])
		var near := p.distance_squared_to(field.player.position)<2304.
		var wind := field.climate.flow(p)*.27+field.disturbance(p).limit_length(4.)
		var level := clampf(.15+y.labour*.26+y.help*.38+.12*wind.length(),.0,1.)
		if y.kind==Craft.CLAY:
			_glow.emission_energy_multiplier = level*(2.4+.46*sin(t*9.7))
		for flow in field.currents:
			if not flow.breath.alive or flow.releasing or flow.center.distance_squared_to(p)>6.25: continue
			var air := flow.breath
			match y.kind:
				Craft.MILL:
					if y.stock>.1: air.pollen = 2
				Craft.SALT: air.water = minf(1.,air.water+.012)
				Craft.CLAY: air.warmth = minf(1.,air.warmth+.085*level)
				Craft.TEA:
					if y.stock>.1: air.pollen = 5
			if near and flow.center.distance_squared_to(field.player.position)<64.: _note.call("BORROW_CRAFT")
		if not near: continue
		for j in roundi(LIMIT*level):
			var u := fposmod(j*.618+t*(.39+.13*sin(j*7.1)),1.)
			var a := j*2.39+u*2.78
			var ray := Vector3(cos(a),0,sin(a))
			var q := p+wind*u*.71
			var size := Vector3(.022,.022,.022)
			match y.kind:
				Craft.MILL:
					q += ray*(.46+u*.83)+y.root.basis.z*u*2.+Vector3.UP*(cos(a*2.)-u)
					size.x *= 2.3
				Craft.SALT:
					q += ray*(.49+1.52*sin(j*7.))+Vector3.UP*u*.66
				Craft.CLAY:
					q += ray*(.14+u*.64)+Vector3.UP*u*3.77
					size.y *= 1.8
				Craft.TEA:
					q += ray*(.19+u*.93)+Vector3.UP*sin(PI*u)*1.08
					size.x *= 3.05
			var basis := Basis(Vector3.UP,a).scaled_local(size*maxf(.01,sin(PI*u)))
			multimesh.set_instance_transform(count,Transform3D(basis,q))
			multimesh.set_instance_color(count,COLOURS[y.kind])
			count += 1
	multimesh.visible_instance_count = count
