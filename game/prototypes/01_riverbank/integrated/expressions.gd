extends RefCounted

const Days := preload("days_out.gd")
const Shapes := preload("shapes.gd")
const Batch := preload("herb_art.gd")
const NECK := Days.Body.NECK
const INK := Color("312324")
const LIP := Color("723a34")
var eyes: MultiMesh
var strokes: MultiMesh
var _dots := 0
var _lines := 0


func setup(root: Node3D) -> void:
	var dot := Shapes.new()
	dot.oval(Vector3.ZERO,Vector3.ONE,Color.WHITE,0,7)
	eyes = Batch.batch(root,dot.finish(),480)
	var line := Shapes.new()
	line.rod(Vector3.ZERO,Vector3.RIGHT,1.,Color.WHITE,.67,6)
	strokes = Batch.batch(root,line.finish(),640)


func clear() -> void:
	eyes.visible_instance_count = 0
	strokes.visible_instance_count = 0


func _dot(p: Vector3,frame: Basis,scale_m: Vector3,dye: Color) -> void:
	eyes.set_instance_transform(_dots,Transform3D(frame.scaled_local(scale_m),p))
	eyes.set_instance_color(_dots,dye)
	_dots += 1


func _stroke(p: Vector3,q: Vector3,width: float,dye: Color) -> void:
	var frame := Basis(Quaternion(Vector3.RIGHT,p.direction_to(q)))
	strokes.set_instance_transform(_lines,Transform3D(frame.scaled_local(Vector3(p.distance_to(q),width,width)),p))
	strokes.set_instance_color(_lines,dye)
	_lines += 1


func _face(a: Days.Local,t: float,asleep: bool) -> void:
	var h := a.heart
	var x := a.body.head.global_transform
	var joy := h.expression.x
	var tense := h.expression.y
	var soft := h.expression.z
	var look := -.017*a.body._attention.x+.0023*sin(t*1.81+a.id)
	var up := .012*a.body._attention.y
	var iris := Color("663e2b").lerp(Color("365047"),.5+.48*sin(a.id*2.13))
	var close := 1. if asleep else clampf(.26*maxf(joy,.0)+soft*.71+.16*a.tired,.0,.96)
	close = maxf(close,.86*a.body._squint)
	var lip := Vector3(0,.592-.004*joy,-.164)
	for j in 2:
		var side := 2.*j-1.
		var lid := a.body._lids[j]
		if close>.12:
			var blink := lid.scale.y if lid.visible else .0
			lid.visible = true
			lid.scale.y = maxf(blink,close)
		var eye := Vector3(side*.053+look,.67+tense*.002+up,-.171)
		if not asleep and (not lid.visible or lid.scale.y<.72):
			_dot(x*eye,x.basis,Vector3(.014,.015*(1.-close*.65),.004),iris)
			_dot(x*(eye+Vector3.FORWARD*.003),x.basis,Vector3(.008,.01*(1.-close*.65),.003),INK)
			_dot(x*(eye+Vector3(.004,.005,-.006)),x.basis,Vector3.ONE*.0038,Color("ffe4bb"))
		var inner := Vector3(side*.027,.705+.013*tense+.003*joy,-.169)
		var arch := Vector3(side*.056,.708+.004*joy+.004*tense,-.159)
		var outer := Vector3(side*.083,.701-.006*tense,-.145)
		_stroke(x*inner,x*arch,.0056,INK)
		_stroke(x*arch,x*outer,.0047,INK)
		var mid := lip+Vector3(side*.021,.002+.004*joy,.003)
		var corner := lip+Vector3(side*(.034+.006*joy),.004+.013*joy-.009*tense,.008)
		_stroke(x*lip,x*mid,.0046,LIP)
		_stroke(x*mid,x*corner,.0041,LIP)


func advance(days: Days,dt: float,hour: float,eye: Vector3) -> void:
	_dots = 0
	_lines = 0
	for a in days.people:
		if not a.body.visible: continue
		var body := a.body
		var h := a.heart
		var gap := body.position.distance_squared_to(eye)
		var t := days._wind.elapsed*a.rhythm.pace
		var recent := 1.-smoothstep(.018,.14,hour-h.seen)
		var asleep := a.indoors and days._bedtime(a) and hour-a.arrived>.46
		var waiting := h.waiting>=0 and a.action==Days.Hobby.REST and not a.homeward
		var worry := maxf(h.doubt,h.longing*.51)
		if waiting: worry = maxf(worry,.26+.38*smoothstep(.1,1.9,hour-h.arrived))
		var content := h.smile*recent+.21*h.ease+.11*(1.-a.tired)-.27*worry
		var target := Vector3(content,worry,h.ease)
		if asleep: target = Vector3(.02,.0,1.)
		h.expression = h.expression.lerp(target,1.-exp(-dt*4.3))
		if gap<400. and not asleep:
			var tilt := .088*sin(t*1.3+a.id)
			if waiting:
				body.head.rotation.y = .57*sin(t*1.14)+.14*sin(t*2.27)
				body.head.rotation.x = -.19+.18*cos(t*1.19)
				body.chest.rotation.y = .16*sin(t*1.14)
			elif recent>.0 and h.attention>=0 and a.pace<.15:
				var friend := days.people[h.attention]
				var delta := friend.body.position-body.position
				if delta.length_squared()<16.:
					var local := body.global_basis.inverse()*delta
					var angle := clampf(atan2(-local.x,-local.z),-.62,.62)
					body._attention.x = lerpf(body._attention.x,clampf(angle-body.head.rotation.y,-.42,.42),recent)
					var nod := sin(PI*clampf((hour-h.seen)*65.,.0,1.))*(.08+.081*a.rhythm.care)
					body.head.rotation.y = lerp_angle(body.head.rotation.y,angle,recent)
					body.head.rotation.x = lerpf(body.head.rotation.x,-.034+tilt*content-nod,recent)
			var free := a.pace<.1 and a.body._grip<.05 and not a.package and not a.hook and not a.jar.visible and a.dish<0 and a.rhythm.gesture<=.0
			if free and a.action in [Days.Hobby.REST,Days.Hobby.WALK,Days.Hobby.GATHER]:
				h.posture = lerpf(h.posture,maxf(worry,h.ease),1.-exp(-dt*3.4))
				body.head.rotation.z = lerpf(body.head.rotation.z,tilt-.13*worry,h.posture)
				body.chest.rotation.x = lerpf(body.chest.rotation.x,-.14-.19*worry+.11*h.ease,h.posture)
				for j in 2:
					var bend := .44+.13*sin(t*1.75+j)
					body.arms[j].rotation.x = lerpf(body.arms[j].rotation.x,bend,h.posture)
					body.forearms[j].rotation.x = lerpf(body.forearms[j].rotation.x,1.21+.44*worry,h.posture)
			else: h.posture = .0
		# The portrait mesh was modelled in torso space. Rotate about the neck.
		body.head.position = NECK-body.head.basis*NECK
		if gap<625.: _face(a,t,asleep)
	eyes.visible_instance_count = _dots
	strokes.visible_instance_count = _lines
