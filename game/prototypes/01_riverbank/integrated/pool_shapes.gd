extends RefCounted

const Shapes := preload("shapes.gd")
const INK := Color("172f38")
const CREAM := Color("ffedbd")
const SPINES := [Vector3(-.38,.012,.016),Vector3(-.304,.071,.072),Vector3(-.18,.092,.109),Vector3(-.042,.087,.12),Vector3(.127,.061,.085),Vector3(.271,.026,.04),Vector3(.334,.014,.035)]


static func _section(index: int, k: int) -> Vector3:
	var s: Vector3 = SPINES[index]
	var angle := k * TAU / 12.
	return Vector3(s.y*cos(angle),s.z*sin(angle),s.x)


static func fish(kind: int, paint: Material) -> Mesh:
	var body := Shapes.new()
	var coat: Color = [Color("f57a28"),Color("3e847f"),Color("7ab2bb")][kind]
	var fins: Color = [Color("ffad47"),Color("df8142"),Color("ffe4af")][kind]
	for j in SPINES.size()-1:
		for k in 12:
			var tone := coat
			if k >= 7 and k <= 10:
				tone = CREAM
			elif kind == 0 and (j == 2 or (j == 4 and k > 1)):
				tone = Color("ffefd4")
			elif k == 0 or k == 5:
				tone = Color("ffbc82") if kind == 1 else CREAM
			elif kind != 0 and k in [2,3]:
				tone = coat.darkened(.42)
			body.quad(_section(j,k),_section(j,k+1),_section(j+1,k+1),_section(j+1,k),tone)
	for side: int in [-1,1]:
		var eye := Vector3(side*.073,.03,-.261)
		body.oval(eye,Vector3.ONE*.024,CREAM,0,6)
		body.oval(eye+Vector3(side*.009,.01,-.006),Vector3.ONE*.019,INK,0,6)
		body.quad(Vector3(side*.068,0,-.183),Vector3(side*.194,.015,-.041),Vector3(side*.16,.005,.017),Vector3(side*.073,0,-.06),fins)
		body.quad(Vector3(0,side*.042,.29),Vector3(0,side*.144,.495),Vector3(0,side*.047,.45),Vector3(0,0,.332),fins)
		body.triangle(Vector3.ZERO+Vector3.BACK*.302,Vector3(side*.097,side*.044,.493),Vector3(0,0,.414),fins)
		if kind == 1:
			for n in 9:
				var dot_pos := Vector3(side*(.053-.013*cos(n)),.083+.018*sin(4*n),-.177+.034*n)
				body.oval(dot_pos,Vector3.ONE*.015,INK,0,4)
	body.triangle(Vector3(0,.106,-.125),Vector3(0,.187,.088),Vector3(0,.071,.19),coat)
	return body.finish(paint)


static func frog() -> Mesh:
	var body := Shapes.new()
	var green := Color("6c9137")
	body.oval(Vector3(0,.061,.031),Vector3(.081,.062,.12),green)
	body.oval(Vector3(0,.069,-.054),Vector3(.092,.053,.073),CREAM)
	body.oval(Vector3(0,.094,-.063),Vector3(.095,.048,.08),green)
	for side: int in [-1,1]:
		var eye := Vector3(side*.057,.139,-.083)
		body.oval(eye,Vector3.ONE*.032,green)
		body.oval(eye+Vector3(0,.006,-.015),Vector3.ONE*.025,Color("ecb742"))
		body.oval(eye+Vector3(0,.006,-.033),Vector3(.02,.009,.009),INK)
		var knee := Vector3(side*.113,.052,.012)
		body.rod(Vector3(0,.071,.099),knee,.046,green,.79)
		body.rod(knee,Vector3(side*.103,.012,.163),.029,green,.5)
		var palm := Vector3(side*.093,.016,-.091)
		body.rod(Vector3(side*.063,.082,-.021),palm,.023,green,.6)
		for toe in 3:
			body.rod(palm,palm+Vector3((toe-1)*.032,0,-.042),.007,green)
		for spot in 4:
			body.oval(Vector3(side*.035,.119-spot*.003,spot*.027),Vector3.ONE*.011,Color("315438"),0,4)
	return body.finish()


static func rosette(bloom: bool) -> Mesh:
	var pad := Shapes.new()
	for k in 16:
		var edge := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/17.)
		var next := edge.rotated(Vector3.UP,TAU/17.)
		var rim := edge*.236+Vector3.UP*.014
		pad.triangle(Vector3.ZERO,rim,next*.236+Vector3.UP*.014,Color("368662").lightened(.033*(k%3)))
		pad.triangle(Vector3.UP*.003,rim,rim+.011*next,Color("9db94e"))
		if bloom:
			var tip := edge*(.19-.054*(k%2))+Vector3.UP*(.066+.079*(k%2))
			var width := edge.cross(Vector3.UP)*.049
			var mid := tip*.63+Vector3.DOWN*.02
			pad.quad(Vector3.UP*.018,mid+width,tip,mid-width,Color("ef8388").lightened(.39*(k%2)))
	if bloom:
		pad.oval(Vector3.UP*.068,Vector3(.059,.047,.059),Color("ffc22c"))
	return pad.finish()
