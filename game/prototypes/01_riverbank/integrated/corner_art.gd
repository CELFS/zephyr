extends RefCounted

const Shape := preload("shapes.gd")
const Paper := preload("play_art.gd")
const Rig := preload("res://systems/wind/wind_rig.gd")
const Wood := Color("975538")
const Cedar := Color("d09657")
const Cream := Color("ffedbd")
const Brass := Color("f4b84a")
const Leaf := Color("427457")
const Inks := [Color("d65339"),Color("368c94"),Color("f7af3e"),Color("70659c"),Color("71a759")]
enum Kind { BED, DECK, BENCH, SHADE, BELL, WHEEL, FRAME }
const Keys := ["NOOK_BED","NOOK_DECK","NOOK_BENCH","NOOK_SHADE","NOOK_BELL","NOOK_WHEEL","NOOK_FRAME"]
const Notes := ["NOOK_DO","NOOK_RE","NOOK_MI","NOOK_SOL","NOOK_LA"]
const Heights := [.58,.05,.7,1.93,1.46,1.31,1.25]


static func _drawing(s: Shape,lines: Array,ink: Color) -> void:
	var bounds := AABB()
	var first := true
	for line: Array in lines:
		for p: Vector3 in line[0]:
			bounds = AABB(p,Vector3.ZERO) if first else bounds.expand(p)
			first = false
	var factor := minf(1.4,minf(1.21/maxf(.01,bounds.size.x),.94/maxf(.01,bounds.size.y)))
	for line: Array in lines:
		var path: PackedVector3Array = line[0]
		if path.size()<2: continue
		var tone: Color = line[Rig.TINT] if line.size()>Rig.TINT and line[Rig.TINT].a>.01 else ink
		var width := clampf(line[Rig.RADIUS]*factor,.014,.045)
		var n := mini(24,path.size()-1)
		var a := Vector3.ZERO
		for i in n+1:
			var p := (Rig.sample(path,float(i)/n)-bounds.get_center())*factor
			p.z = .045+.085*clampf(p.z,-.32,.32)
			if i>0 and a.distance_squared_to(p)>.000001: s.rod(a,p,width,tone,1.,4)
			a = p


static func build(data: Dictionary) -> Array[Mesh]:
	var base := Shape.new()
	var detail := Shape.new()
	var ink: Color = Inks[data.ink]
	var kind: int = data.kind
	var h: float = Heights[kind]
	var moving: Mesh
	for x in [-.65,.65]:
		for z in [-.65,.65]:
			base.box(Vector3(x,-.38,z),Vector3(.1,.75,.1),Wood)
	for j in 7:
		base.box(Vector3(0,-.055,(j-3)*.226),Vector3(1.59,.096,.219),Cedar.lightened(.035*(j%3)))
	for edge in [-.73,.73]:
		base.box(Vector3(edge,.0,0),Vector3(.047,.016,1.57),ink)
	match kind:
		Kind.BED:
			base.box(Vector3(0,.14,0),Vector3(1.27,.28,.66),Wood)
			for z in [-.34,.34]:
				base.box(Vector3(0,.24,z),Vector3(1.36,.095,.068),ink)
			for i in 7:
				var p := Vector3((i-3)*.17,.53+.1*sin(4.*i),.14*cos(i*3.))
				base.rod(Vector3(p.x,.28,p.z),p,.016,Leaf)
				base.clump(p+Vector3(.06,-.12,0),Vector3(.103,.051,.088),Leaf.lightened(.04*i),i)
				for j in 5:
					var d := Vector3.UP.rotated(Vector3.BACK,TAU*j/5.)
					base.oval(p+.06*d,Vector3.ONE*.052,ink if i%3 else Cream,.0,5)
				base.oval(p+Vector3.BACK*.032,Vector3.ONE*.046,Brass,.0,6)
		Kind.BENCH:
			for x in [-.56,.56]:
				for z in [-.19,.19]:
					base.box(Vector3(x,.21,z),Vector3(.08,.42,.08),Wood)
				base.rod(Vector3(x,.29,-.19),Vector3(x,.92,-.31),.041,Wood)
				base.box(Vector3(x,.172,0),Vector3(.062,.065,.42),Wood)
				base.box(Vector3(x,.412,0),Vector3(.093,.049,.56),Wood)
			for j in 4: base.box(Vector3(0,.45,(j-1.5)*.14),Vector3(1.42,.073,.132),Cedar)
			for j in 2: base.box(Vector3(0,.68+.16*j,-.25-.03*j),Vector3(1.39,.14,.052),ink)
			base.oval(Vector3(.31,.537,.02),Vector3(.32,.077,.235),Cream,0,12)
			for i in 12:
				var a := TAU*i/12.
				var b := TAU*(i+1)/12.
				base.rod(Vector3(.31+.32*cos(a),.537,.02+.235*sin(a)),Vector3(.31+.32*cos(b),.537,.02+.235*sin(b)),.008,ink,1.,4)
		Kind.SHADE:
			for x in [-.68,.68]:
				for z in [-.68,.68]: base.rod(Vector3(x,0,z),Vector3(x,1.93,z),.045,Wood)
			base.rod(Vector3(-.79,2.247,0),Vector3(.79,2.247,0),.023,Wood)
			for sign_x: int in [-1,1]:
				for sign_z: int in [-1,1]:
					base.rod(Vector3(sign_x*.68,1.92,sign_z*.74),Vector3(sign_x*.68,2.247,0),.026,Wood)
			for j in 8:
				var x := j*.2-.8
				var dye := ink if j%2 else Cream
				for side in [-1,1]:
					var a := Vector3(x,1.92,side*.8)
					var b := Vector3(x,2.27,0)
					var d := Vector3.RIGHT*.2
					base.quad(a,a+d,b+d,b,dye)
					base.triangle(a,a+d,a+d*.5+Vector3.DOWN*.14,dye)
		Kind.FRAME:
			for x in [-.6,.6]:
				base.rod(Vector3(x,0,-.32),Vector3(x,1.92,0),.043,Wood)
				base.rod(Vector3(x,0,.32),Vector3(x,.9,-.17),.035,Wood)
			base.box(Vector3(0,h+.64,0),Vector3(1.55,.067,.085),Cedar)
			detail.box(Vector3.ZERO,Vector3(1.43,1.15,.036),Wood)
			detail.box(Vector3(0,0,.02),Vector3(1.345,1.065,.012),Cream)
			_drawing(detail,data.lines,ink)
			moving = detail.finish()
		Kind.WHEEL:
			base.rod(Vector3.ZERO,Vector3.UP*h,.043,Wood)
			base.rod(Vector3.UP*h,Vector3(0,h,.13),.031,Brass)
			moving = Paper.pinwheel([ink,Cream,Brass])
		Kind.BELL:
			for x in [-.48,.48]: base.rod(Vector3(x,0,0),Vector3(x,h+.27,0),.04,Wood)
			base.box(Vector3(0,h+.27,0),Vector3(1.19,.08,.1),Cedar)
			for j in 3:
				var p := Vector3((j-1)*.28,.12,0)
				detail.rod(p,p+Vector3.UP*.15,.011,Wood)
				detail.oval(p,Vector3(.11,.103,.11),Brass,.0,8)
				detail.rod(p,p+Vector3.DOWN*.079,.11,Brass.darkened(.09),1.12,10)
				detail.rod(p+Vector3.DOWN*.076,p+Vector3.DOWN*.09,.128,Wood,.97,10)
				detail.oval(p+Vector3.DOWN*.111,Vector3.ONE*.031,Brass,.0,6)
				detail.rod(p,p+Vector3.DOWN*.24,.009,Wood)
				detail.box(p+Vector3.DOWN*.4,Vector3(.118,.36-.034*data.ink,.016),ink if j!=1 else Cream)
			moving = detail.finish()
	return [base.finish(),moving]
