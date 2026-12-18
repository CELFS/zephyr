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
	var width := .137+.008*sin(identity*2.81)
	var rings: Array[Vector4] = [
		Vector4(.498,.018,.031,-.069),Vector4(.518,.064,.083,-.053),
		Vector4(.555,jaw,.117,-.034),Vector4(.592,.122,.139,-.022),
		Vector4(.627,width,.147,-.019),Vector4(.668,.139,.146,-.022),
		Vector4(.701,.138,.15,-.014),Vector4(.749,width,.14,-.011),
		Vector4(.797,.109,.104,.004),Vector4(.836,.031,.054,.02)]
	for j in rings.size()-1:
		for k in 24:
			var a := TAU*k/24.
			var b := TAU*(k+1)/24.
			var warm := maxf(.0,cos(a*2.3+3.52))*float(j in [3,4])
			var tone := skin.lerp(Color("d97c54"),.14*warm).darkened(.058*maxf(.0,3.-j))
			body.quad(_hem(rings[j],a,0.),_hem(rings[j],b,0.),_hem(rings[j+1],b,0.),_hem(rings[j+1],a,0.),tone)


static func face(body: Shapes, skin: Color, hair: Color, keeper: bool, expressive := false,identity := -1,mender := false) -> void:
	var center := Vector3(0,.658,-.022)
	_portrait(body,skin,identity)
	var capped := keeper and not mender
	body.oval(center+Vector3(0,.068,.043),Vector3(.149,.104 if capped else .151,.15),hair,.14,16)
	body.rod(center+Vector3(0,.021,-.141),center+Vector3(0,-.026,-.156),.012,skin.lightened(.051),1.32,8)
	body.oval(center+Vector3(0,-.027,-.156),Vector3(.019,.013,.015),skin.lerp(Color("d98765"),.28))
	var part := -1. if identity%2==0 else 1.
	for j in 9:
		var u := (j-4)*.027
		var root := center+Vector3(u,.136-.021*absf(j-4),-.077)
		var end := root+Vector3(part*.032,-.036-.017*cos(j*1.27+identity),-.056)
		if capped:
			root.y -= .033
			end.y = minf(end.y,.732)
		var bend := root.lerp(end,.57)+Vector3(-part*.013,.0,-.015)
		var tint := hair.lightened(.026*(j%3))
		body.rod(root,bend,.024,tint,.88,7)
		body.rod(bend,end,.021,tint,.09,6)
	for j in 13:
		var angle := -.34+j*(PI+.68)/12.
		var tuft := Vector3(cos(angle)*.124,.077+.013*sin(j*3.7),sin(angle)*.136+.025)
		body.oval(center+tuft,Vector3(.038,.043 if capped else .064,.042),hair.lightened(.027*(j%3)),.18*sin(j),6)
	var lip := center+Vector3(0,-.065,-.139)
	for sign_x: int in [-1,1]:
		var eye := center+Vector3(sign_x*.053,.012,-.139)
		var cheek := center+Vector3(sign_x*.073,-.025,-.12)
		body.oval(cheek,Vector3(.027,.012,.009),skin.lerp(Color("e47754"),.32),-.22,9)
		body.oval(eye,Vector3(.026,.016,.009),Color("ffebc8"),0,9)
		if not expressive:
			body.oval(eye+Vector3(0,0,-.005),Vector3(.014,.014,.009),INK,0,9)
		body.rod(eye+Vector3(-sign_x*.018,.008,-.004),eye+Vector3(sign_x*.024,.01,.003),.004,hair,.56,6)
		for fleck in 3:
			var mark := cheek+Vector3(sign_x*(fleck-1)*.009,.005*sin(fleck*3.8),-.011)
			body.oval(mark,Vector3.ONE*.0019,skin.darkened(.19),0,5)
		body.rod(eye+Vector3(-.013,.009,-.008),eye+Vector3(.015,.013,-.005),.003,INK,.65,4)
		if not expressive:
			body.oval(eye+Vector3(.004,.005,-.014),Vector3.ONE*.005,STITCH,0,6)
			body.rod(eye+Vector3(-sign_x*.019,.029,.001),eye+Vector3(sign_x*.029,.033,.013),.006,hair,.65)
			body.rod(lip,lip+Vector3(sign_x*.032,.006,.004),.004,Color("854534"),.51,4)
		body.oval(center+Vector3(sign_x*.137,-.004,.008),Vector3(.028,.042,.023),skin)
		body.oval(center+Vector3(sign_x*.146,-.003,-.007),Vector3(.013,.023,.009),skin.darkened(.2))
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
