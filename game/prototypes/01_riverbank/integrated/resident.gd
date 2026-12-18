extends Node3D

const Gait := preload("gait.gd")
const Tailoring := preload("tailoring.gd")
const Shapes := preload("shapes.gd")
const BOOT := Color("362923")
const SKIN := Color("b97a55")
const SHIRT := Color("e8d6b3")
var leisure: Callable
var chest: MeshInstance3D
var arms: Array[MeshInstance3D] = []
var legs: Array[MeshInstance3D] = []
var parcel: MeshInstance3D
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
var _phase := .0
var _lids: Array[MeshInstance3D] = []


# A scheduled errand has first use of the hands and feet.
func free_time(delta: float) -> bool:
	return leisure.is_valid() and leisure.call(delta)


# Only a directed breeze reaches the face. A passing camera leaves people alone.
func feel(air: Vector3,delta: float) -> bool:
	_rest = maxf(0.,_rest-delta)
	var force := air.length()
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
	if force>=2.65:
		head.rotation.x = -.26
		arms[1].rotation.x = 1.68
		forearms[1].rotation.x = 1.53
	return noticed


func inhale(remaining: float,holding: bool) -> void:
	var ease := smoothstep(.0,.53,minf(remaining,2.14-remaining))
	head.rotation.x = lerpf(head.rotation.x,.21,ease)
	chest.scale.z = maxf(chest.scale.z,1.+.026*ease)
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


func dress(keeper: bool,mender := false,dye := Color.TRANSPARENT,thread := Color.TRANSPARENT,identity := -1) -> void:
	var coat := Color("375262") if keeper else Color("885039")
	var hair := Color("87766a") if keeper else Color("3f3027")
	if mender:
		hair = Color("c2b8a3")
		coat = Color("98462c")
	if dye.a>0.:
		coat = dye
		hair = BOOT.lerp(hair,.43)
	_phase = fposmod(coat.r*19.+coat.g*7.+coat.b*13.,TAU)
	coat = coat.darkened(.087)
	var lining := coat.lerp(Color("f4c780"),.51)
	var vest := Shapes.new()
	Tailoring.garment(vest,[Vector4(-.15,.239,.17,.021),Vector4(-.042,.223,.157,0),Vector4(.08,.181,.134,.0),Vector4(.27,.195,.149,-.018),Vector4(.365,.218,.126,0),Vector4(.432,.111,.091,-.01)],coat,.036)
	if not keeper:
		Tailoring.garment(vest,[Vector4(-.54,.278,.231,.028),Vector4(-.35,.262,.197,.018),Vector4(-.095,.228,.158,.014)],Color("354d50"),.084)
	Tailoring.garment(vest,[Vector4(.049,.201,.159,0),Vector4(.107,.192,.148,0)],BOOT,.0)
	vest.rod(Vector3.UP*.405,Vector3.UP*.556,.104,SKIN,1.,10)
	vest.rod(Vector3.UP*.411,Vector3.UP*.48,.175,SHIRT,.79,12)
	if dye.a>0.:
		for j in 3:
			var collar := Vector3(0,.442+j*.024,-.014)
			vest.rod(collar,collar+Vector3.UP*.026,.169-j*.009,dye.lightened(.21+.12*(j%2)),.97,14)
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
	vest.box(Vector3(-.197,.022,.029),Vector3(.081,.16,.164),Color("70462c"))
	vest.box(Vector3(-.203,.068,.029),Vector3(.088,.073,.173),Color("a56537"))
	vest.oval(Vector3(-.248,.055,.029),Vector3(.008,.014,.014),Tailoring.STITCH,0,6)
	var portrait := Shapes.new()
	var complexion := SKIN
	if identity>=0:
		complexion = SKIN.lerp(Color("f2b78d"),.18+.17*sin(identity*3.73))
		hair = hair.lerp(Color("783f2c"),.14+.13*cos(identity*1.71))
	Tailoring.face(portrait,complexion,hair,keeper,identity>=0)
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
			var glass := Vector3(side*.066,.657,-.188)
			for j in 10:
				var a := glass+Vector3.UP.rotated(Vector3.BACK,j*TAU/10.)*.047
				var b := glass+Vector3.UP.rotated(Vector3.BACK,(j+1)*TAU/10.)*.047
				portrait.rod(a,b,.004,BOOT)
			portrait.rod(glass+Vector3(side*.046,0,0),Vector3(side*.172,.659,.0),.005,BOOT)
		portrait.rod(Vector3(-.02,.662,-.188),Vector3(.02,.662,-.188),.005,BOOT)
	elif keeper:
		portrait.oval(Vector3(0,.816,0),Vector3(.168,.095,.177),coat)
		portrait.oval(Vector3(0,.784,-.141),Vector3(.139,.022,.116),BOOT)
		portrait.oval(Vector3(0,.794,-.148),Vector3(.142,.018,.119),coat.lightened(.11))
		for k in 12:
			var rim := Vector3(.164,.804,0).rotated(Vector3.UP,k*TAU/12.)
			portrait.rod(rim,rim.rotated(Vector3.UP,TAU/12.),.008,lining,1.,4)
		portrait.oval(Vector3(0,.91,0),Vector3(.023,.011,.023),lining,0.,6)
		portrait.oval(Vector3(0,.551,-.073),Vector3(.098,.055,.067),hair)
		for j in 4:
			vest.oval(Vector3(0,.149+j*.064,-.162),Vector3.ONE*.012,Color("cb9352"),0,6)
	else:
		portrait.oval(Vector3(0,.83,.132),Vector3(.105,.097,.101),hair)
		portrait.rod(Vector3(-.14,.799,.082),Vector3(.156,.839,.129),.008,Tailoring.STITCH)
		vest.box(Vector3(0,.105,-.164),Vector3(.295,.594,.032),Color("476e71"))
		for j in 3:
			vest.box(Vector3(0,-.132+.044*j,-.182),Vector3(.29,.013,.012),SHIRT)
	for side: int in [-1,1]:
		vest.rod(Vector3(side*.089,.409,-.073),Vector3(side*.021,.312,-.162),.021,SHIRT,.24,5)
		vest.oval(Vector3(side*.192,.368,.0),Vector3(.084,.084,.102),SHIRT)
		var arm := Shapes.new()
		arm.rod(Vector3.ZERO,Vector3.DOWN*.292,.081,SHIRT,.76,10)
		arm.oval(Vector3.DOWN*.264,Vector3(.086,.065,.085),SHIRT)
		var shoulder := arm.place(self,Vector3(side*.205,1.19,0))
		var sleeve := Shapes.new()
		sleeve.rod(Vector3.DOWN*.012,Vector3.DOWN*.061,.08,coat,.92,8)
		sleeve.rod(Vector3.DOWN*.051,Vector3.DOWN*.064,.079,lining,.96,8)
		sleeve.rod(Vector3.ZERO,Vector3.DOWN*.242,.071,SKIN,.63,9)
		sleeve.oval(Vector3.DOWN*.261,Vector3(.049,.061,.056),complexion)
		for finger in 4:
			var tip := Vector3(.009*side,-.308+.005*absf(finger-1.5),.023*(finger-1.5))
			sleeve.oval(tip,Vector3(.022,.033,.015),complexion.darkened(.027*finger),-.21,6)
		sleeve.oval(Vector3(-side*.042,-.256,-.028),Vector3(.021,.044,.025),SKIN,.39)
		forearms.append(sleeve.place(shoulder,Vector3.DOWN*.288))
		arms.append(shoulder)
		legs.append(Gait.make(self,side,.79,.108,Color("454044"),BOOT))
	chest = vest.place(self,Vector3.UP*.83)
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
	head = portrait.place(chest)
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
		lid.oval(Vector3.ZERO,Vector3(.029,.018,.012),complexion,0,8)
		lid.rod(Vector3(-.02,-.002,-.01),Vector3(.02,-.002,-.01),.003,hair)
		_lids.append(lid.place(head,Vector3(.053*side,.67,-.169)))
	var bundle := Shapes.new()
	bundle.box(Vector3.ZERO,Vector3(.43,.168,.291),Color("bd8052") if keeper else Color("376b9d"))
	bundle.box(Vector3.ZERO,Vector3(.036,.174,.303),SHIRT)
	parcel = bundle.place(self,Vector3(0,1.01,-.404))


func work(point: Vector3, aim: Vector3, t: float, delta: float, waving: bool, loaded: bool) -> void:
	var walking := position.distance_to(point)>.03
	var direction := (point if walking else aim)-position
	if direction.length_squared()>.001:
		rotation.y = lerp_angle(rotation.y,atan2(-direction.x,-direction.z),minf(1.,delta*6.))
	var distance := point.distance_to(position)
	var speed := .93 if loaded else 1.13
	pace = move_toward(pace,smoothstep(.012,.34,distance),delta*4.8)
	var travel := minf(distance,delta*speed*maxf(.21,pace))
	position = position.move_toward(point,travel)
	stride += travel*TAU/(1.06*sqrt(tempo))
	var step := sin(stride)*pace
	chest.rotation.z = .038*cos(stride)*pace+.017*(1.-pace)*sin(t*.91*tempo+_phase)
	chest.rotation.y = -.094*step
	chest.position.x = .022*cos(stride)*pace
	var breath := sin(t*(1.74+.082*_phase)+_phase)
	chest.position.y = .83-.028*step*step+.007*breath
	chest.position.x += .011*sin(t*.91*tempo+_phase)*(1.-pace)
	chest.scale.z = 1.+.017*breath
	_scarf.rotation.x = -.24-.32*pace+.052*breath-_swing.x
	_scarf.rotation.z = .18+.12*step+_swing.y
	chest.rotation.x = -.08 if walking else -.123-.073*sin(t*2.4)
	var blink := smoothstep(.0,.069,absf(fposmod(t+float(name.hash()%37)*.1,4.37)-.09))
	for lid in _lids:
		lid.visible = blink<.98
		lid.scale.y = maxf(.01,1.-blink)
	var focus := basis.inverse()*(aim-position)
	var glance := sin(t*.86+_phase)*(.053 if walking else .143)+clampf(atan2(-focus.x,-focus.z),-.43,.43)*(1.-pace)
	_gaze = lerp_angle(_gaze,glance,1.-exp(-delta*6.1))
	head.rotation.y = _gaze
	head.rotation.z = -.046*step+.024*sin(t*.75+_phase)
	var pitch := clampf(atan2(focus.y-1.42,maxf(.15,Vector2(focus.x,focus.z).length())),-.32,.26)
	head.rotation.x = .12 if waving else lerpf(-.087,pitch,.59*(1.-pace))-.037*cos(t*1.43*tempo+_phase)
	for i in 2:
		var gait := step*(1. if i else -1.)
		Gait.pose(legs[i],stride+PI*i,pace,.79,1.06,.028*step*step)
		arms[i].position.y = chest.position.y+.36
		arms[i].position.x = chest.position.x+(.205 if i else -.205)
		var shoulder := -.31*gait if walking else .25+.15*sin(t*2.7+i)
		var elbow := .19 if walking else .94+.22*cos(t*2.7+i)
		if loaded:
			shoulder = .53
			elbow = 1.27
		if waving and i==1:
			shoulder = 1.97
			elbow = .75+.31*sin(t*6.)
		arms[i].rotation.x = lerp_angle(arms[i].rotation.x,shoulder,minf(1.,delta*10.))
		forearms[i].rotation.x = lerp_angle(forearms[i].rotation.x,elbow,minf(1.,delta*10.))
	parcel.position.y = chest.position.y+.18
	parcel.visible = loaded and not waving
