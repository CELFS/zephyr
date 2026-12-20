extends RefCounted

const Shapes := preload("shapes.gd")
const INK := Color("322727")
const STITCH := Color("d4b887")


# Sections run from hem to shoulder. The two radii allow a fitted back and a flared skirt.
static func garment(body: Shapes, rows: Array[Vector4], dye: Color, pleats: float) -> void:
	for j in rows.size()-1:
		for k in 20:
			var u := TAU*k/20.
			var v := TAU*(k+1)/20.
			var tone := dye.darkened(.16*maxf(.0,sin(u))+.055*(k%2))
			var a := _hem(rows[j],u,pleats)
			var b := _hem(rows[j],v,pleats)
			var c := _hem(rows[j+1],v,pleats)
			var d := _hem(rows[j+1],u,pleats)
			body.quad(a,b,c,d,tone)
			if j==0:
				body.triangle(Vector3(0,a.y,0),b,a,tone.darkened(.33))
				body.rod(a,b,.004,STITCH,1.,3)


static func _hem(row: Vector4,angle: float,pleats: float) -> Vector3:
	var fold := 1.+pleats*cos(angle*10.)*(1.-smoothstep(-.28,.39,row.x))
	return Vector3(cos(angle)*row.y*fold,row.x,sin(angle)*row.z*fold+row.w)


# Horizontal sections from chin to hairline. The eyes stay in the same
# sockets while the cheeks, temples and jaw vary with the wearer.
static func _portrait(body: Shapes,skin: Color,identity: int) -> void:
	var jaw := .097+.014*cos(identity*3.17)
	var chin := .008*sin(identity*2.03)
	var temple := .006*cos(identity*1.36)
	var width := .137+.008*sin(identity*2.81)
	var rings: Array[Vector4] = [
		Vector4(.498+chin,.018,.031,-.069),Vector4(.518+chin*.62,.064,.083,-.053),
		Vector4(.538,jaw*.87,.106,-.042),Vector4(.555,jaw,.117,-.034),
		Vector4(.578,.116,.134,-.025),Vector4(.592,.122,.139,-.022),
		Vector4(.613,width*.96,.141,-.022),Vector4(.627,width,.147,-.019),
		Vector4(.649,width,.148,-.019),Vector4(.668,.139,.146,-.022),
		Vector4(.701,.138+temple,.15,-.014),Vector4(.749,width+temple,.14,-.011),
		Vector4(.797,.109,.104,.004),Vector4(.836,.031,.054,.02)]
	for j in rings.size()-1:
		for k in 24:
			var a := TAU*k/24.
			var b := TAU*(k+1)/24.
			# Paint the cheeks into the face. Shared edge colours preserve the jaw's curve.
			for corner: int in [0,1,2,0,2,3]:
				var section := rings[j+int(corner>=2)]
				var p := _hem(section,b if corner==1 or corner==2 else a,0.)
				var offset := Vector2((absf(p.x)-.078)/.051,(p.y-.628)/.037)
				var glow := maxf(0.,1.-offset.length_squared())*smoothstep(.02,.09,-p.z)
				var socket := Vector2((absf(p.x)-.053)/.041,(p.y-.667)/.029)
				var recess := maxf(.0,1.-socket.length_squared())*smoothstep(.08,.14,-p.z)
				p.z += .005*recess-.006*glow
				var mouth := Vector2(p.x/.049,(p.y-.589)/.027)
				p.z -= .004*maxf(.0,1.-mouth.length_squared())*smoothstep(.11,.15,-p.z)
				var tint := skin.lerp(Color("df7758"),.43*glow).darkened(.103*recess)
				body.surface.set_color(tint.darkened(.18*(1.-smoothstep(.5,.606,p.y))))
				body.surface.add_vertex(p)


static func distant(skin: Color,hair: Color,coat: Color,cap: bool,bun: bool,paint: Material) -> Mesh:
	var head := Shapes.new()
	head.oval(Vector3(0,.658,-.019),Vector3(.142,.166,.151),skin,0.,9)
	head.oval(Vector3(0,.731,.025),Vector3(.157,.125,.158),hair,.12,9)
	if cap:
		head.oval(Vector3(0,.824,0),Vector3(.18,.093,.185),coat,.0,8)
		head.oval(Vector3(0,.791,-.145),Vector3(.146,.019,.117),coat,.0,7)
	elif bun:
		head.oval(Vector3(0,.81,.154),Vector3(.112,.092,.102),hair,.0,7)
	for side: int in [-1,1]:
		head.rod(Vector3(.029*side,.672,-.165),Vector3(.073*side,.669,-.144),.011,INK,.7,4)
	return head.finish(paint)


# The parting and tapered tips follow the skull, leaving the eyelids clear.
static func _lock(body: Shapes,a: Vector3,b: Vector3,c: Vector3,wide: float,tint: Color) -> void:
	var last := a
	var span := Vector3.RIGHT*wide*.64
	var ridge := Vector3.FORWARD*wide*.35
	for i in 4:
		var t := (i+1)*.25
		var next := a.lerp(b,t).lerp(b.lerp(c,t),t)
		var across := Vector3.RIGHT*wide*(.09+.91*sin(.46+t*2.66))
		var crest := Vector3.FORWARD*wide*.54
		body.quad(last-span,last+ridge,next+crest*(1.-t),next-across,tint)
		body.quad(last+ridge,last+span,next+across,next+crest*(1.-t),tint.darkened(.19))
		last = next
		span = across
		ridge = crest*(1.-t)


static func face(body: Shapes, skin: Color, hair: Color, keeper: bool, expressive := false,identity := -1,mender := false) -> void:
	var center := Vector3(0,.658,-.022)
	_portrait(body,skin,identity)
	var capped := keeper and not mender
	body.oval(center+Vector3(0,.068,.043),Vector3(.149,.104 if capped else .151,.15),hair,.14,16)
	# A narrow bridge widens into the tip, blending back into the cheeks.
	var nose: Array[Vector4] = [Vector4(.69,.008,-.166,-.165),Vector4(.653,.012,-.181,-.164),
		Vector4(.635,.019,-.192,-.164),Vector4(.628,.021,-.188,-.165),Vector4(.621,.012,-.166,-.163)]
	for i in nose.size()-1:
		var a := nose[i]
		var b := nose[i+1]
		for side: int in [-1,1]:
			var tint := skin.lerp(Color("d97958"),.07*i).darkened(.14 if i==3 else .0)
			var top := Vector3(0,a.x,a.z)
			var base := Vector3(0,b.x,b.z)
			var ridge := Vector3(side*a.y*.46,a.x,lerpf(a.z,a.w,.26))
			var tip := Vector3(side*b.y*.46,b.x,lerpf(b.z,b.w,.26))
			body.quad(top,ridge,tip,base,tint.lightened(.034))
			body.quad(ridge,Vector3(side*a.y,a.x,a.w),Vector3(side*b.y,b.x,b.w),tip,tint)
	var part := -1. if identity%2==0 else 1.
	for j in 9:
		var u := (j-4)*.026
		var rise := 1.-absf(u)*4.
		var root := Vector3(u*.83,.76+.053*rise,-.088+.024*absf(u)*8.)
		if capped: root.y = .785
		var tip_x := u+part*(.011+.015*rise)
		var tip_y := .711+.021*rise+.013*cos(j*1.31+identity)
		var taper := Vector3(tip_x,tip_y,-.024-.151*sqrt(1.-pow(tip_x/.154,2.)))
		var bend := Vector3(u-part*.013,.751+.021*rise,-.203+.051*absf(u)*8.)
		var tint := hair.lightened(.026*(j%3))
		_lock(body,root,bend,taper,.023+.004*cos(j+identity),tint)
		var sweep := Vector3(.006*part,.001,-.011)
		_lock(body,root+sweep,bend+sweep,taper+sweep*.26,.004,tint.lightened(.074))
	for j in 13:
		var angle := -.34+j*(PI+.68)/12.
		var tuft := Vector3(cos(angle)*.124,.077+.013*sin(j*3.7),sin(angle)*.136+.025)
		var wave := sin(1.78*identity+2.33*j)
		var fall := .042 if capped else .065+.019*wave
		body.oval(center+tuft,Vector3(.039,fall,.043),hair.lightened(.021*(j%3)),.31*wave,6)
	var lip := center+Vector3(0,-.065,-.139)
	var rim := skin.lerp(Color("a95042"),.42)
	for side: int in [-1,1]:
		var wing := Vector3(side*.013,.626,-.18)
		body.oval(wing,Vector3(.008,.006,.008),rim,0,5)
		body.rod(wing+Vector3.FORWARD*.007,wing+Vector3(side*.005,-.002,-.004),.002,skin.darkened(.42),.74,4)
	for sign_x: int in [-1,1]:
		var eye := center+Vector3(sign_x*.053,.012,-.139)
		body.oval(eye,Vector3(.026,.015,.009),Color("ffe5c6"),0,10)
		body.rod(eye+Vector3(-sign_x*.018,-.009,-.006),eye+Vector3(sign_x*.021,-.008,.001),.0027,skin.darkened(.16),.56,4)
		if not expressive:
			body.oval(eye+Vector3(0,0,-.005),Vector3(.014,.014,.009),INK,0,9)
		body.rod(eye+Vector3(-sign_x*.018,.008,-.004),eye+Vector3(sign_x*.024,.01,.003),.004,hair,.56,6)
		for fleck in (3 if identity%3==0 else 1):
			var x := .064+fleck*.009
			var z := -.019-.147*sqrt(1.-pow(x/(.137+.008*sin(identity*2.81)),2.))
			var mark := Vector3(sign_x*x,.628+.004*sin(fleck*3.8),z)
			mark.z -= .006*maxf(0.,1.-pow((x-.078)/.051,2.))
			body.triangle(mark+Vector3.UP*.002,mark-Vector3(.002,.001,0),mark+Vector3(.002,-.001,.001),skin.darkened(.31))
		body.rod(eye+Vector3(-.013,.009,-.008),eye+Vector3(.015,.013,-.005),.003,INK,.65,4)
		if not expressive:
			body.oval(eye+Vector3(.004,.005,-.014),Vector3.ONE*.005,STITCH,0,6)
			body.rod(eye+Vector3(-sign_x*.019,.029,.001),eye+Vector3(sign_x*.029,.033,.013),.006,hair,.65)
			body.rod(lip,lip+Vector3(sign_x*.032,.006,.004),.004,Color("854534"),.51,4)
		body.oval(center+Vector3(sign_x*.137,-.004,.008),Vector3(.028,.042,.023),skin)
		body.oval(center+Vector3(sign_x*.146,-.003,-.007),Vector3(.013,.023,.009),skin.lerp(Color("a44e38"),.38),0,6)
		var helix := center+Vector3(sign_x*.15,.0,-.015)
		body.rod(helix+Vector3(-sign_x*.011,.016,0),helix+Vector3(sign_x*.005,.018,0),.005,skin,.81,5)
		body.rod(helix+Vector3(sign_x*.005,.018,0),helix+Vector3(sign_x*.004,-.009,0),.004,skin,.61,5)
		body.oval(center+Vector3(sign_x*.121,.055,-.041),Vector3(.031,.074,.055),hair,.23)
		if not keeper:
			body.oval(center+Vector3(sign_x*.142,-.046,-.004),Vector3.ONE*.014,STITCH,0,6)
			for k in 3:
				var lock := center+Vector3(sign_x*(.059+.023*k),.123-.013*k,-.061)
				body.oval(lock,Vector3(.045,.053,.044),hair.lightened(.018*k),.37)
		elif not mender:
			if identity<0 or identity%3==0:
				body.rod(lip+Vector3(0,.02,-.004),lip+Vector3(sign_x*.056,.011,.011),.009,hair,.37)
			if identity>=0 and identity%4!=0: continue
			body.rod(eye+Vector3(0,.002,-.014),eye+Vector3(sign_x*.084,.014,.129),.003,STITCH)
			for k in 14:
				var edge := eye+Vector3.FORWARD*.012
				var axis := Vector3.RIGHT.rotated(Vector3.BACK,k*TAU/14.)*.039
				body.rod(edge+axis,edge+axis.rotated(Vector3.BACK,TAU/14.),.0027,STITCH,1.,3)
