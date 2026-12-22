extends Node3D

const Paint := preload("surfaces.gd")
const Gait := preload("gait.gd")
const Tailoring := preload("tailoring.gd")
const Shapes := preload("shapes.gd")
const NECK := Vector3(0,.493,.011)
const BOOT := Color("362923")
const SKIN := Color("b97a55")
const SHIRT := Color("e8d6b3")
var leisure: Callable
var chest: MeshInstance3D
var arms: Array[MeshInstance3D] = []
var legs: Array[MeshInstance3D] = []
var parcel: MeshInstance3D
var wrists: Array[MeshInstance3D] = []
var forearms: Array[MeshInstance3D] = []
var head: MeshInstance3D
var tempo := 1.
var stride := 0.
var pace := 0.
var _pause := 0.
var _breath := 0.
var _rest := 0.
var _shawl: MeshInstance3D
var _scarf: MeshInstance3D
var _swing := Vector2.ZERO
var _push := Vector2.ZERO
var _gaze := .0
var _incline := .0
var _squint := .0
var _attention := Vector2.ZERO
var _build := 1.
var _height := 1.
var _depth := 1.
var _shoulders := 1.
var _cap := false
var _grip := .0
var _day_head: Mesh
var _rest_head: Mesh
var _skeleton := preload("resident_rig.gd").new()
var _phase := .0
var fatigue := .0
var _bank := .0
var _lids: Array[MeshInstance3D] = []


# A scheduled errand has first use of the hands and feet.
func free_time(delta: float) -> bool:
	return leisure.is_valid() and leisure.call(delta)


# Only a directed breeze reaches the face. A passing camera leaves people alone.
func feel(air: Vector3,delta: float,free_hand := true) -> bool:
	_rest = maxf(0.,_rest-delta)
	var force := air.length()
	_squint = lerpf(_squint,smoothstep(1.5,3.5,force),1.-exp(-delta*8.))
	var local_air := global_basis.inverse()*air
	var impulse := Vector2(local_air.z,-local_air.x).limit_length(4.)*.42
	_push += ((impulse-_swing)*44.-_push*7.)*minf(.04,delta)
	_swing += _push*minf(.04,delta)
	_scarf.rotation.x = -.22-_swing.x-.11*pace
	_scarf.rotation.z = .19+_swing.y+.083*sin(stride+_phase)
	if force>.24:
		head.rotation.z = clampf(local_air.x*.048,-.17,.17)
		chest.rotation.z = lerpf(chest.rotation.z,clampf(local_air.x*.042,-.12,.12),.55)

	_breath = move_toward(_breath,1. if force>.21 and force<2.65 else 0.,delta*3.7)
	var noticed := _rest<=0. and _breath>.48
	if noticed:
		_pause = 2.1
		_rest = 12.
	_pause = maxf(0.,_pause-delta)
	if _pause>0.:
		var ease := smoothstep(0.,.44,minf(_pause,2.1-_pause))
		head.rotation.x = lerpf(head.rotation.x,.34,ease)
		chest.rotation.x = lerpf(chest.rotation.x,.03,ease)
		for lid in _lids:
			lid.visible = true
			lid.scale.y = ease
	_grip = move_toward(_grip,smoothstep(1.66,3.18,force),delta*5.1)
	if _grip>.0 and free_hand:
		_skeleton.grip.y = .56*_grip
		head.rotation.x = lerpf(head.rotation.x,-.19,_grip)
		arms[1].rotation.x = lerp_angle(arms[1].rotation.x,1.88 if _cap else 1.52,_grip)
		forearms[1].rotation.x = lerp_angle(forearms[1].rotation.x,1.31 if _cap else 1.68,_grip)
		arms[1].rotation.z = .22*_grip
	head.position = NECK-head.basis*NECK
	return noticed


func inhale(remaining: float,holding: bool) -> void:
	var ease := smoothstep(.0,.53,minf(remaining,2.14-remaining))
	head.rotation.x = lerpf(head.rotation.x,.21,ease)
	chest.scale.z = maxf(chest.scale.z,_depth*(1.+.026*ease))
	if holding:
		arms[0].rotation.x = lerpf(arms[0].rotation.x,.88,ease)
		forearms[0].rotation.x = lerpf(forearms[0].rotation.x,1.39,ease)
	for lid in _lids:
		if ease>.12:
			lid.visible = true
			lid.scale.y = ease


func wrap_up(cold: float,t: float) -> void:
	_scarf.scale.y = 1.
	_shawl.visible = cold>.39
	if not _shawl.visible: return
	var tug := pow(maxf(.0,sin(t*.93+_phase)),8.)
	_shawl.position.y = .012*tug
	_shawl.rotation.z = .039*sin(t*1.7+_phase)
	_scarf.scale.y = 1.+.27*minf(1.,cold)


func sit(amount := 1.) -> void:
	_skeleton.seated = amount
	_skeleton.grip = _skeleton.grip.lerp(Vector2(.14,.14),amount)
	pace *= 1.-amount
	var brace := sin(amount*PI)
	chest.rotation.x -= .34*brace
	head.rotation.x += .21*brace
	chest.position.z = -.048*brace
	for i in 2:
		var shin := legs[i].get_child(0) as Node3D
		var boot := shin.get_child(0) as Node3D
		legs[i].position.y = lerpf(legs[i].position.y,.79,amount)
		legs[i].rotation.x = lerpf(legs[i].rotation.x,1.46+.05*i,amount)
		shin.rotation.x = lerpf(shin.rotation.x,-1.57+.14*i,amount)
		boot.rotation = Vector3(-legs[i].rotation.x-shin.rotation.x,0,0)
		# Rest the palms above the thighs before a meal or a gesture takes over.
		var side := float(2*i-1)
		arms[i].position = chest.transform*Vector3(.205*side*_shoulders,.36,.0)
		arms[i].rotation.x = lerp_angle(arms[i].rotation.x,.23+.33*brace,amount)
		forearms[i].rotation.x = lerp_angle(forearms[i].rotation.x,1.31,amount)
		forearms[i].rotation.y = lerp_angle(forearms[i].rotation.y,.18*side,amount)
		wrists[i].rotation = wrists[i].rotation.lerp(Vector3(-.17,.94*side,0.),amount)


func dress(keeper: bool,mender := false,dye := Color.TRANSPARENT,thread := Color.TRANSPARENT,identity := -1) -> void:
	_cap = keeper and not mender and (identity<0 or identity==82 or identity%5 in [0,3])
	if identity>=0:
		var frame := sin(identity*4.79+.53)
		_build = .91+.124*frame
		_height = 1.11+.093*cos(identity*2.19)
		_depth = .91+.089*frame+.048*cos(identity*1.46)
		_shoulders = 1.+.085*sin(identity*1.74+.16)
		_skeleton.cut = roundi(frame)
	var coat := Color("375262") if keeper else Color("885039")
	var hair := Color("87766a") if keeper else Color("3f3027")
	if mender:
		hair = Color("c2b8a3")
		coat = Color("98462c")
	if dye.a>0.:
		coat = dye
		hair = hair.lerp(BOOT,.19) if mender else BOOT.lerp(hair,.43)
	_phase = fposmod(coat.r*19.+coat.g*7.+coat.b*13.,TAU)
	coat = coat.darkened(.087)
	var lining := coat.lerp(Color("f4c780"),.51)
	var vest := Shapes.new()
	var apron := Shapes.new()
	var linen := SHIRT.lerp(coat,.07+.15*absf(cos(_phase)))
	Tailoring.garment(vest,[Vector4(-.15,.239,.17,.021),Vector4(-.042,.223,.157,0),Vector4(.08,.181,.134,.0),Vector4(.27,.195,.149,-.018),Vector4(.365,.218*_shoulders,.126,0),Vector4(.432,.111,.091,-.01)],coat,.036)
	if not keeper:
		Tailoring.garment(apron,[Vector4(-.54,.278,.231,.028),Vector4(-.35,.262,.197,.018),Vector4(-.095,.228,.158,.014)],Color("354d50"),.084)
	Tailoring.garment(vest,[Vector4(.049,.201,.159,0),Vector4(.107,.192,.148,0)],BOOT,.0)
	vest.rod(Vector3.UP*.405,Vector3.UP*.528,.064,SKIN,1.,10)
	vest.rod(Vector3.UP*.411,Vector3.UP*.464,.142,SHIRT,.79,12)
	if dye.a>0.:
		for j in 3:
			var collar := Vector3(0,.421+j*.019,-.009)
			vest.rod(collar,collar+Vector3.UP*.026,.146-j*.009,dye.lightened(.21+.12*(j%2)),.97,14)
		for j in 7:
			var tip := Vector3(-.151+.014*j,.38,-.129)
			vest.rod(tip,tip+Vector3(.05,-.19,.093),.009,SHIRT,.43)
	if thread.a>0.:
		var brooch := Vector3(.108,.37,-.144)
		for petal in 5:
			var offset := Vector3.UP.rotated(Vector3.BACK,petal*TAU/5.)
			vest.oval(brooch+offset*.029,Vector3(.018,.018,.011),thread,0,5)
		vest.oval(brooch-Vector3.BACK*.014,Vector3.ONE*.017,SHIRT,0,5)
		vest.box(Vector3(-.087,.074,-.158),Vector3(.127,.043,.023),thread)
	for k in 9:
		var a := Vector3(-.134+k*.024,.082,-.153)
		vest.rod(a,a+Vector3(.011,.013,-.004),.0028,lining,.82,3)
	# A diagonal strap and folded pocket read from either bank.
	for side: int in [-1,1]:
		var strap := PackedVector3Array([Vector3(-.19,.054,side*.076),Vector3(-.143,.107,side*.132),
			Vector3(-.067,.189,side*.164),Vector3(.014,.27,side*.181),
			Vector3(.094,.353,side*.148),Vector3(.137,.403,side*.111),Vector3(.16,.435,0)])
		var hem := Vector3(.018,-.014,0)
		for k in range(1,strap.size()):
			var a := strap[k-1]
			var b := strap[k]
			vest.quad(a-hem,a+hem,b+hem,b-hem,Color("835135"))
			vest.rod(a+hem,b+hem,.0027,lining,.85,3)
	# A stitched placket follows the opening under the cross-body strap.
	for j in 6:
		var y := .123+.042*j
		var z := -.158-.008*sin(j*.61)
		vest.rod(Vector3(-.015,y,z),Vector3(-.015,y+.038,z),.0036,lining,.93,4)
		if j%2==0:
			vest.rod(Vector3(.015,y,z),Vector3(.015,y,z-.009),.009,lining,.83,6)
	vest.box(Vector3(-.197,.022,.029),Vector3(.081,.16,.164),Color("70462c"))
	vest.box(Vector3(-.203,.068,.029),Vector3(.088,.073,.173),Color("a56537"))
	vest.oval(Vector3(-.248,.055,.029),Vector3(.008,.014,.014),Tailoring.STITCH,0,6)
	var portrait := Shapes.new()
	var complexion := SKIN
	if identity>=0:
		complexion = SKIN.lerp(Color("a05030") if identity%3==1 else Color("f2b78d"),.31+.21*sin(identity*3.73))
		hair = hair.lerp(Color("783f2c"),.14+.13*cos(identity*1.71))
		if identity==81: hair = Color("c8c3ac")
		if identity==83: hair = Color("251e26")
		if identity==82: hair = Color("703a24")
	Tailoring.face(portrait,complexion,hair,_cap,identity>=0,identity,mender)
	if identity>=0:
		var side := -1. if identity%2==0 else 1.
		var band := thread.lerp(SHIRT,.26)
		var pin := Vector3(side*.147,.789,-.091)
		if identity%4==0:
			var quill := Vector3(side*.083,.178,.073)
			portrait.rod(pin,pin+quill,.007,lining,.32,4)
			for j in 7:
				var base := pin+quill*(.21+j*.1)
				for edge: int in [-1,1]:
					portrait.rod(base,base+Vector3(edge*(.038-.004*j),.038,.009),.011,band if j<5 else SHIRT,.19,4)
		elif identity%4==1:
			for j in 5:
				var petal := Vector3.UP.rotated(Vector3.BACK,TAU*j/5.)
				portrait.oval(pin+petal*.031,Vector3(.025,.027,.018),band,0,5)
			portrait.oval(pin+Vector3.FORWARD*.015,Vector3.ONE*.016,lining,0,5)
		elif identity%4==2:
			for j in 4:
				var knot := Vector3(side*(.143+.01*sin(float(j))),.69-j*.057,.097)
				portrait.oval(knot,Vector3(.048,.054,.053),hair if j<3 else band,0,6)
		else:
			for j in 3:
				var strand := Vector3(.063-j*.032,.809,-.154)
				portrait.rod(strand,strand+Vector3(-.054,-.105+j*.012,-.031),.025,hair,.15,6)
	if mender:
		portrait.oval(Vector3(0,.72,.157),Vector3(.142,.123,.092),hair)
		portrait.oval(Vector3(0,.792,.218),Vector3(.103,.084,.071),hair)
		portrait.rod(Vector3(-.144,.76,.194),Vector3(.141,.85,.192),.011,Color("b46935"))
		for side: int in [-1,1]:
			var glass := Vector3(side*.058,.665,-.184)
			for j in 16:
				var a := glass+Vector3.UP.rotated(Vector3.BACK,j*TAU/16.)*.042
				var b := glass+Vector3.UP.rotated(Vector3.BACK,(j+1)*TAU/16.)*.042
				portrait.rod(a,b,.004,BOOT)
			portrait.rod(glass+Vector3(side*.046,0,0),Vector3(side*.172,.659,.0),.005,BOOT)
		portrait.rod(Vector3(-.02,.668,-.184),Vector3(.02,.668,-.184),.005,BOOT)
	elif _cap:
		preload("companion_meshes.gd").wear(portrait,&"Cap",coat)
		for k in 12:
			var rim := Vector3(.173,.804,0).rotated(Vector3.UP,k*TAU/12.)
			portrait.rod(rim,rim.rotated(Vector3.UP,TAU/12.),.008,lining,1.,4)
		portrait.oval(Vector3(0,.91,0),Vector3(.023,.011,.023),lining,0.,6)
		if identity<0 or identity%3==0:
			portrait.oval(Vector3(0,.529,-.081),Vector3(.074,.035,.071),hair)
		for j in 4:
			vest.oval(Vector3(0,.149+j*.064,-.162),Vector3.ONE*.012,Color("cb9352"),0,6)
	elif keeper:
		# Longer temples and a layered jawline on the older ferrymen.
		for j in 13:
			var arch := (j-6)*.22
			var jaw := Vector3(.119*sin(arch),.556+.052*absf(arch),-.12*cos(arch))
			var chin := jaw+Vector3(-jaw.x*.32,-.08-.046*cos(arch),-.012)
			portrait.rod(jaw,chin,.032,hair.lightened(.026*(j%4)),.29,7)
	elif identity>=0 and identity%3==2:
		for j in 8:
			var strand := Vector3(.042*sin(j*2.8),.764-j*.071,.164+.074*sin(j*.4))
			portrait.oval(strand,Vector3(.073-.004*j,.081,.063),hair if j!=6 else lining,.41*cos(j))
	else:
		portrait.oval(Vector3(0,.83,.132),Vector3(.105,.097,.101),hair)
		portrait.rod(Vector3(-.14,.799,.082),Vector3(.156,.839,.129),.008,Tailoring.STITCH)
		apron.box(Vector3(0,.105,-.164),Vector3(.295,.594,.032),Color("476e71"))
		for j in 3:
			apron.box(Vector3(0,-.132+.044*j,-.182),Vector3(.29,.013,.012),SHIRT)
	for side: int in [-1,1]:
		vest.rod(Vector3(side*.089,.409,-.073),Vector3(side*.021,.312,-.162),.021,SHIRT,.24,5)
		vest.oval(Vector3(side*.19,.364,.0),Vector3(.081,.078,.095),linen)
		var arm := Shapes.new()
		Tailoring.garment(arm,[Vector4(-.288,.071,.072,0),Vector4(-.242,.089,.088,.006),Vector4(-.199,.078,.082,.003),Vector4(-.058,.092,.096,0),Vector4(.041,.073,.077,0)],linen,.039)
		arm.oval(Vector3.DOWN*.264,Vector3(.076,.066,.079),linen)
		for seam in 3:
			var mark := Vector3(side*.079,-.078-seam*.017,-.046)
			arm.rod(mark,mark+Vector3(-side*.018,-.008,-.022),.0038,lining,.81,4)
		var shoulder := arm.place(self,Vector3(side*.205,1.19,0),Paint.paint(Paint.Kind.WEAVE))
		var sleeve := Shapes.new()
		sleeve.rod(Vector3.DOWN*.012,Vector3.DOWN*.061,.08,coat,.92,8)
		sleeve.rod(Vector3.DOWN*.051,Vector3.DOWN*.064,.079,lining,.96,8)
		sleeve.rod(Vector3.ZERO,Vector3.DOWN*.242,.071,complexion,.63,9)
		sleeve.rod(Vector3.DOWN*.205,Vector3.DOWN*.222,.049,lining,.96,9)
		var elbow := sleeve.place(shoulder,Vector3.DOWN*.288)
		forearms.append(elbow)
		var palm := Shapes.new()
		palm.oval(Vector3.DOWN*.031,Vector3(.042,.058,.051),complexion)
		for finger in 4:
			var base := Vector3(.0,-.061,.022*(finger-1.5))
			var tip := base+Vector3(-.012*side,-.054+.011*absf(finger-1.3),.002*(finger-1.5))
			var shade := complexion.darkened(.027*finger)
			palm.rod(base,tip,.014,shade,.74,6)
			palm.oval(tip,Vector3(.01,.012,.01),shade,0,5)
		palm.oval(Vector3(-side*.036,-.032,-.032),Vector3(.017,.041,.021),complexion,.39)
		wrists.append(palm.place(elbow,Vector3.DOWN*.23))
		arms.append(shoulder)
		legs.append(Gait.make(self,side,.79,.108,Color("454044"),BOOT))
	chest = vest.place(self,Vector3.UP*.83,Paint.paint(Paint.Kind.WEAVE))
	chest.scale = Vector3(_build,_height,_depth)
	var shawl := Shapes.new()
	var wool := coat.lerp(Color("8a372b"),.42)
	Tailoring.garment(shawl,[Vector4(.21,.264,.188,-.01),Vector4(.34,.272,.176,-.01),Vector4(.45,.178,.158,0),Vector4(.51,.16,.149,0)],wool,.027)
	for j in 13:
		var ray := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/13.)
		var knot := Vector3(0,.215,-.01)+ray*Vector3(.26,0,.19)
		shawl.rod(knot,knot-Vector3.UP*(.047+.018*cos(j)),.009,lining,.63,4)
	_shawl = shawl.place(chest)
	_shawl.visibility_range_end = 29.
	_shawl.hide()
	head = portrait.place(chest,Vector3.ZERO,Paint.paint(Paint.Kind.PORTRAIT))
	_day_head = head.mesh
	_skeleton.portrait = _day_head
	_skeleton.silhouette = Tailoring.distant(complexion,hair,coat,_cap,not keeper or mender,Paint.paint(Paint.Kind.PORTRAIT))
	if identity>=0:
		var rest := Shapes.new()
		Tailoring.face(rest,complexion,hair,false,true,identity,false)
		_rest_head = rest.finish(Paint.paint(Paint.Kind.PORTRAIT))
	head.scale = Vector3(.675/_build,.704/_height,.71/_depth)
	head.position = NECK-head.basis*NECK
	var strip := Shapes.new()
	for k in 6:
		var left := Vector3(-.045,-.061*k,.018*sin(k*1.4))
		var right := left+Vector3(.08,.0,.016)
		var fall := Vector3(.011,-.062,.018*(sin((k+1)*1.4)-sin(k*1.4)))
		strip.quad(left,right,right+fall,left+fall,lining if k in [1,4] else coat.lightened(.14))
	_scarf = strip.place(chest,Vector3(.123,.418,.122))
	_scarf.visibility_range_end = 19.
	for side: int in [-1,1]:
		var lid := Shapes.new()
		lid.oval(Vector3.ZERO,Vector3(.029,.019,.013),complexion,0,8)
		for arc in 4:
			var from := (arc-2)*.011
			var to := from+.011
			lid.rod(Vector3(from,from*from*11.-.005,-.012),Vector3(to,to*to*11.-.005,-.012),.0027,hair,.92,4)
		var eyelid := lid.place(head,Vector3(.053*side,.67,-.169))
		eyelid.visibility_range_end = 25.
		_lids.append(eyelid)
	var bundle := Shapes.new()
	bundle.box(Vector3.ZERO,Vector3(.43,.168,.291),Color("bd8052") if keeper else Color("376b9d"))
	bundle.box(Vector3.ZERO,Vector3(.036,.174,.303),SHIRT)
	bundle.box(Vector3.ZERO,Vector3(.435,.174,.027),SHIRT)
	for side: int in [-1,1]:
		var loop := Vector3(side*.022,.098,0)
		bundle.oval(loop,Vector3(.024,.013,.009),SHIRT,.17*side,6)
		bundle.rod(loop,Vector3(.067*side,.091,.038),.005,SHIRT,.6,4)
	parcel = bundle.place(self,Vector3(0,1.01,-.404),Paint.paint(Paint.Kind.WEAVE))
	add_child(_skeleton)
	for joint: MeshInstance3D in [chest,arms[0],arms[1],legs[0],legs[1]]:
		joint.reparent(_skeleton,false)
	var skirt := apron.place(chest,Vector3.ZERO,Paint.paint(Paint.Kind.WEAVE)) if not keeper else null
	_skeleton.fit(chest,head,NECK,arms,legs,skirt,linen,coat,complexion)


func recline(amount: float,t: float,side: float) -> void:
	_skeleton.seated = .0
	_skeleton.grip = Vector2(.24,.31)
	if _rest_head:
		_skeleton.reclining = amount>.08
		head.mesh = _rest_head if _skeleton.reclining else _day_head
	var curl := smoothstep(.0,.38,amount)*(1.-smoothstep(.38,.93,amount))
	var down := smoothstep(.17,1.,amount)
	var breath := sin(t*1.61*tempo+_phase)
	var tilt := Basis(Vector3.RIGHT,PI*.5*down)
	_skeleton.transform = Transform3D(tilt,Vector3.UP*(.79-.37*curl-.361*down)-tilt.y*.79)
	chest.rotation = Vector3(-.22*curl,.08*down*side,.0)
	chest.position = Vector3(0,.83,-.008*breath*down)
	head.rotation = Vector3(-.13*down,side*down*(.32+.055*breath),.0)
	head.position = NECK-head.basis*NECK
	for i in 2:
		var shin := legs[i].get_child(0) as Node3D
		legs[i].position.y = .79
		legs[i].rotation.x = 1.41*curl+.18*down
		shin.rotation.x = -1.52*curl-.32*down
		(shin.get_child(0) as Node3D).rotation = Vector3.ZERO
		wrists[i].rotation = Vector3(.08,.0,.0)
		arms[i].rotation = Vector3(.03,.0,(1. if i==0 else -1.)*.13)
		forearms[i].rotation = Vector3(.04+.06*i,.0,(1. if i==0 else -1.)*.76)
		_lids[i].visible = down>.66
		_lids[i].scale.y = maxf(.01,down)
	_scarf.visible = amount<.23
	if amount>.23: _shawl.hide()
	parcel.hide()


# A route already supplies the next root position. Free walkers still approach
# their destination here, using the same distance for shoulders and footsteps.
func work(point: Vector3, aim: Vector3, t: float, delta: float, waving: bool, loaded: bool, following := false, ground := Callable()) -> void:
	_skeleton.seated = .0
	_skeleton.grip = Vector2.ONE*(.69 if loaded else .19+.13*pace)
	var nodding := waving and loaded
	if nodding: waving = false
	var motion := point-position
	var distance := motion.length()
	var speed := .93 if loaded else 1.13
	var travel := distance if following else minf(distance,delta*speed*maxf(.21,pace))
	var moving := motion.slide(Vector3.UP).length()
	var walking := moving>.001 and (not following or distance<maxf(.41,delta*7.))
	var direction := motion if walking else aim-position
	var previous_yaw := rotation.y
	if direction.slide(Vector3.UP).length_squared()>.000001:
		rotation.y = lerp_angle(rotation.y,atan2(-direction.x,-direction.z),1.-exp(-delta*(11. if walking else 5.)))
	var yaw_rate := wrapf(rotation.y-previous_yaw,-PI,PI)/maxf(delta,.001)
	_bank = lerpf(_bank,clampf(yaw_rate*.034,-.14,.14) if walking else .0,1.-exp(-delta*6.))
	var want := smoothstep(.07,.79,moving/maxf(delta,.001)) if walking else .0
	pace = move_toward(pace,want,delta*6.)
	var grade := clampf(motion.y/maxf(.001,moving),-.51,.51) if walking else .0
	_incline = lerpf(_incline,grade,1.-exp(-delta*7.))
	var length_m := 1.06*sqrt(tempo)*(1.-.39*absf(_incline))*(1.-.13*fatigue)
	position = point if following else position.move_toward(point,travel)
	if walking: stride = fposmod(stride+travel*moving/distance*TAU/length_m,TAU)
	var step := sin(stride)*pace
	var shift := cos(stride)*pace
	var sink := .018+.037*step*step
	if following:
		var left := Gait.footprint(transform,ground,-1.,stride,pace,length_m,_incline)
		var right := Gait.footprint(transform,ground,1.,stride+PI,pace,length_m,_incline)
		sink = clampf(maxf(sink,maxf(Gait.lower(left),Gait.lower(right))+.006),.0,.19)
		Gait.plant(legs[0],left,sink)
		Gait.plant(legs[1],right,sink)
	chest.rotation.z = _bank*pace-.041*shift+.017*(1.-pace)*sin(t*.91*tempo+_phase)
	chest.rotation.y = -.094*step
	chest.position.z = .0
	chest.position.x = -.029*shift
	var breath := sin(t*(1.74+.082*_phase+.54*fatigue)+_phase)
	chest.position.y = .83-sink+(.007+.006*fatigue)*breath
	chest.position.x += .011*sin(t*.91*tempo+_phase)*(1.-pace)
	chest.scale.z = _depth*(1.+.017*breath)
	_scarf.rotation.x = -.24-.32*pace+.052*breath-_swing.x
	_scarf.rotation.z = .18+.12*step+_swing.y
	chest.rotation.x = -.057-.05*pace-.39*_incline-.018*breath-.089*fatigue
	var blink := smoothstep(.0,.081,absf(fposmod(t+_phase,3.27+.19*_phase)-.09))
	for lid in _lids:
		lid.visible = blink<.98
		lid.scale.y = maxf(.01,1.-blink)
	var focus := basis.inverse()*(aim-position)
	var turn := clampf(atan2(-focus.x,-focus.z),-.51,.51) if focus.length_squared()>.001 else .0
	var glance := sin(t*.86+_phase)*(.052 if walking else .093)+turn*(1.-.69*pace)
	_gaze = lerp_angle(_gaze,glance,1.-exp(-delta*6.1))
	head.rotation.y = _gaze
	head.rotation.z = -.046*step+.024*sin(t*.75+_phase)
	var pitch := clampf(atan2(focus.y-1.42,maxf(.15,Vector2(focus.x,focus.z).length())),-.32,.26)
	head.rotation.x = .12 if waving else lerpf(.064+.36*_incline,pitch,.49*(1.-pace))-.024*cos(t*1.43*tempo+_phase)
	if nodding: head.rotation.x -= .11*(1.-cos(t*4.2))
	head.position = NECK-head.basis*NECK
	_attention = _attention.lerp(Vector2(turn-_gaze,pitch-head.rotation.x).limit_length(.43),1.-exp(-delta*16.))
	for i in 2:
		var gait := step*(1. if i else -1.)
		if not following:
			Gait.pose(legs[i],stride+PI*i,pace,.79,length_m,sink)
			(legs[i].get_child(0).get_child(0) as Node3D).rotation.z = .0
		var side := 1. if i else -1.
		var lift := .032 if waving and i==1 else (.012 if loaded else .0)
		arms[i].position = chest.transform*Vector3(.205*side*_shoulders,.36+lift-.008*gait,-.018*gait)
		forearms[i].rotation.y = lerp_angle(forearms[i].rotation.y,0.,1.-exp(-delta*10.))
		var loose := Vector3(.08+.077*gait,.055*side,.041*side)
		wrists[i].rotation = wrists[i].rotation.lerp(loose,1.-exp(-delta*9.))
		arms[i].rotation.y = .0
		arms[i].rotation.z = lerp_angle(arms[i].rotation.z,side*.071,1.-exp(-delta*9.))
		var shoulder := -(.39-.13*fatigue)*gait+.041+.044*sin(t*1.71+i+_phase)
		var elbow := .24+.19*pace+.073*cos(t*1.7+i+_phase)
		if loaded:
			# Solve both links to the underside of the parcel, even when the torso bobs.
			var drop := arms[i].position.y-(chest.position.y+.101)
			var forward := .36+arms[i].position.z
			var reach := Vector2(drop,forward).length()
			elbow = acos(clampf((reach*reach-.288*.288-.261*.261)/(2.*.288*.261),-1.,1.))
			shoulder = atan2(forward,drop)-atan2(.261*sin(elbow),.288+.261*cos(elbow))
			wrists[i].rotation = Vector3(PI*.5-shoulder-elbow,-side*1.24,.0)
		if waving and i==1:
			shoulder = 1.97
			elbow = .83+.14*sin(t*5.4)
			wave(i,t,1.)
		arms[i].rotation.x = lerp_angle(arms[i].rotation.x,shoulder,minf(1.,delta*10.))
		forearms[i].rotation.x = lerp_angle(forearms[i].rotation.x,elbow,minf(1.,delta*10.))
	parcel.position.y = chest.position.y+.18
	parcel.visible = loaded


func wave(index: int,time: float,amount: float) -> void:
	var side := 1. if index else -1.
	var beat := sin(time*6.)
	_skeleton.grip[index] = lerpf(_skeleton.grip[index],.0,amount)
	var arm := arms[index]
	arm.rotation.z = lerp_angle(arm.rotation.z,side*(.32+.11*beat),amount)
	var wrist := wrists[index]
	wrist.rotation = wrist.rotation.lerp(Vector3(.11*cos(time*6.),side*1.32,.44*sin(time*6.-.57)),amount)
