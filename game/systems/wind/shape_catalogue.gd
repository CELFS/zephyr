extends RefCounted

const Rig := preload("wind_rig.gd")
const Role := Rig.Role
const CREAM := Color("fff2bb")
const GOLD := Color("ffc054")
const ROSE := Color("ff806f")
const JADE := Color("65ecc3")
const BLUE := Color("77cafa")
const DARK := Color("243759")
const LILAC := Color("ceabff")
const WHITE := Color("fffdf1")
const GROUPS := {
	"GAGS":["QUESTION","BANG","SMUG","SWEAT","EYES","DOTS"],
	"ODD":["LEGFISH","PIG","SPUD","SHROOM"],
	"PALS":["PUP","BUNNY","JELLY","FOX","CAPY","PENGUIN"],
	"MYTH":["DRAGON","PHOENIX","NINE","KOI","CRANE"],
	"WILD":["CLOUD","DANDELION","LEAF","SUN","METEOR"],
	"THINGS":["PLANE","UMBRELLA","POT","KITE","STOOL"],
	"FEEL":["HEART","HUG","WAVE","FINGER","CRY"],
	"MATH":["MOBIUS","INFINITY","SNOW","FLOW"]
}
const STYLES := {
	"QUESTION":"ASK", "BANG":"STARTLE", "SMUG":"GRIN", "SWEAT":"SWEAT", "EYES":"PEEK", "DOTS":"WAIT",
	"LEGFISH":"STEP", "PIG":"SOAR", "SPUD":"SOAR", "SHROOM":"STEP",
	"PUP":"GREET", "BUNNY":"STEP", "JELLY":"SKIM", "FOX":"GREET", "CAPY":"REST", "PENGUIN":"STEP",
	"DRAGON":"SKIM", "PHOENIX":"SOAR", "NINE":"GRIN", "KOI":"SKIM", "CRANE":"SOAR",
	"CLOUD":"SOAR", "DANDELION":"PUFF", "LEAF":"PUFF", "SUN":"SOAR", "METEOR":"SOAR",
	"PLANE":"SOAR", "UMBRELLA":"SOAR", "POT":"REST", "KITE":"SOAR", "STOOL":"REST",
	"HEART":"WARM", "HUG":"WARM", "WAVE":"GREET", "FINGER":"WARM", "CRY":"SWEAT",
	"MOBIUS":"TURN", "INFINITY":"TURN", "SNOW":"TURN", "FLOW":"TURN"
}
const DUETS := {"QUESTION":"BANG","BANG":"QUESTION"}
const TRICKS := {"ASK":"ACT_ASK","STARTLE":"ACT_POP","TURN":"ACT_TWIRL"}
var lines: Array = []


static func talent(parts: Array,lead: int) -> String:
	if lead<0: return ""
	var part: Array = parts[lead]
	var role: String = Rig.TALENTS[part[Rig.ROLE]]
	if part[Rig.LEAD] or role!="ACT_SHOW": return role
	return TRICKS.get(STYLES.get(parts[0][Rig.PRESET],""),role)

# Stroke coordinates use hundredths of a body unit. Each entry stays editable in the shape book.
func _line(coords: Array,tint: Color,width := 5.,motion := "",role := Role.FREE,z := 0.) -> void:
	var path := PackedVector3Array()
	for k in range(0,coords.size(),2):
		path.append(Vector3(coords[k],coords[k+1],z)*.01)
	_add(path,tint,width,motion,role)


func _add(path: PackedVector3Array,tint: Color,width: float,motion: String,role: int) -> void:
	var points := Rig.resample(path,48)
	var parent := -1 if lines.is_empty() else 0
	lines.append([points,0,&"",width*.01,PackedVector3Array(),parent,tint,role,motion,""])


func _oval(x: float,y: float,w: float,h: float,tint: Color,width := 5.,motion := "",role := Role.FREE,z := 0.) -> void:
	var path := PackedVector3Array()
	for j in 49:
		var a := TAU*j/48.
		path.append(Vector3(x+w*cos(a),y+h*sin(a),z+minf(w,h)*.12*sin(2.*a))*.01)
	_add(path,tint,width,motion,role)


func _dot(x: float,y: float,tint: Color,r := 6.,motion := "") -> void:
	_line([x-2,y,x+2,y],tint,r,motion,Role.FREE,9.)


func _face(spread := 22.,y := 7.) -> void:
	for sign in [-1,1]: _dot(spread*sign,y,DARK,6.,"blink")
	_line([-12,y-16,-5,y-21,5,y-21,12,y-16],ROSE,3.7,"",Role.FREE,8.)


func _feet(x: float,y: float,end: float) -> void:
	for side in [-1,1]:
		_line([x*side,y,(x+5)*side,(end+y)*.5,x*side,end,(x+16)*side,end],GOLD,5.5,"step" if side<0 else "stride",Role.FOOT)


func _wings(x: float,y: float) -> void:
	for side in [-1,1]:
		_line([side*x,y,side*84,y+38,side*115,y+44,side*97,y+23,side*108,y+21,side*83,y+4,side*86,y-3,side*x,y-12],CREAM,5.4,"flap",Role.WING)


func _drop(x: float,y: float) -> void:
	_line([x,y,x-9,y-19,x-6,y-26,x+3,y-28,x+9,y-21,x,y],BLUE,4.5,"drip",Role.FREE,12.)


func _fish(y: float,tint: Color) -> void:
	_oval(-12,y,64,31,tint,6.,"rock",Role.BODY)
	_line([48,y,93,y+33,84,y,93,y-33,48,y],GOLD,5.,"wag",Role.TAIL)
	_dot(-48,y+7,DARK,6.,"blink")
	_line([-11,y,18,y-16,16,y+6,-11,y],CREAM,4.,"flap",Role.FIN)


func _heart(x: float,y: float,r: float) -> void:
	var path := PackedVector3Array()
	for j in 65:
		var a := j*TAU/64.
		path.append(Vector3(x+r*pow(sin(a),3.),y+r*(13.*cos(a)-5.*cos(2.*a)-2.*cos(3.*a)-cos(4.*a))/16.,9.)*.01)
	_add(path,ROSE,6.,"pulse",Role.FREE)


func make(key: String) -> Array:
	lines = []
	match key:
		"QUESTION":
			_line([-39,31,-35,49,-20,62,2,67,26,62,39,48,40,30,33,17,6,1,0,-11,0,-23],GOLD,10.,"puzzle")
			_dot(0,-55,CREAM,11.,"hop")
		"BANG":
			_line([-8,59,0,-17,8,59,-8,59],ROSE,9.,"pop")
			_dot(0,-52,GOLD,12.,"pulse")
			for side in [-1,1]:
				_line([26*side,39,48*side,56],GOLD,5.,"pop")
				_line([30*side,19,54*side,23],CREAM,4.,"pop")
		"SMUG":
			_oval(0,0,68,64,GOLD,8.,"smirk")
			for side in [-1,1]:
				var x := float(side)*29.
				_line([x-21,16,x-13,24,x+4,25,x+18,17,x-21,16],WHITE,5.)
				_dot(x+11,19,DARK,6.,"peek")
				_line([x-10,-1,x+9,-1],ROSE,4.)
			_line([-49,3,-38,-24,-20,-37,4,-40,28,-29,46,2],CREAM,5.,"wink")
		"SWEAT","CRY":
			var bean := key=="SWEAT"
			_oval(0,-5,53,51,JADE if bean else BLUE,7.,"shake" if bean else "rock")
			for side in [-1,1]:
				_line([32*side,15,16*side,7,32*side,2],CREAM,5.,"blink")
				if not bean: _drop(30*side,-5)
			_line([-16,-27,-6,-19,5,-19,16,-27],ROSE,4.)
			if bean: _drop(54,63)
		"EYES":
			for side in [-1,1]:
				var x := float(side)*39.
				_oval(x,0,33,48,WHITE,7.,"blink" if side==-1 else "")
				_oval(x,0,10,16,BLUE,8.,"peek",Role.FREE,7.)
				_dot(x,0,DARK,10.,"peek")
				_dot(x-5,9,WHITE,4.,"peek")
		"DOTS":
			for j in 3: _dot((j-1)*44,0,[GOLD,JADE,ROSE][j],12.,"dot"+str(j))
		"LEGFISH":
			_fish(33,BLUE)
			_feet(23,5,-68)
		"PIG","SPUD":
			_oval(0,0,55,45,ROSE if key=="PIG" else GOLD,8.,"bob")
			_wings(52,0)
			_face(24.,15.)
			if key=="PIG":
				for side in [-1,1]:
					_line([side*19,41,side*45,61,side*43,27],ROSE,6.,"wag")
					_dot(side*7,-10,DARK,4.)
				_oval(0,-10,18,11,CREAM,4.)
			else:
				for side in [-1,1]: _dot(side*38,-9,CREAM,4.)
		"SHROOM":
			_line([-66,8,-58,30,-34,53,0,64,34,53,58,30,66,8,29,4,-29,4,-66,8],ROSE,7.,"rock")
			_line([-26,4,-32,-31,0,-42,32,-31,26,4],CREAM,6.)
			_face(15.,-9.)
			for x in [-34,0,34]: _dot(x,38 if x==0 else 24,WHITE,8.)
			_feet(15,-37,-69)
		"PUP","BUNNY","FOX","CAPY":
			var bunny := key=="BUNNY"
			var y := -22 if bunny else -4
			var tint := WHITE if bunny else ROSE if key=="FOX" else GOLD
			_oval(0,y,59,44,tint,7.,"hop" if bunny else "rock")
			for side in [-1,1]:
				if bunny: _oval(side*24,44,13,33,ROSE,6.,"wag")
				elif key=="PUP": _line([side*33,30,side*68,36,side*81,6,side*73,-20,side*58,-10],ROSE,8.,"wag")
				elif key=="FOX": _line([side*22,35,side*56,64,side*50,17],GOLD,6.,"wag")
				else: _oval(side*38,34,10,10,CREAM)
			_face(24.,y+6.)
			if key=="CAPY": _oval(0,-20,25,14,CREAM,4.)
			_dot(0,y-4,DARK,5.)
			if key=="FOX": _line([54,-24,81,-32,110,1,98,20,77,6,54,-24],CREAM,7.,"wag",Role.TAIL)
		"JELLY":
			_line([-59,1,-53,25,-41,46,-19,58,0,61,19,58,41,46,53,25,59,1,41,-6,22,2,0,-6,-22,2,-41,-6,-59,1],LILAC,6.,"pulse",Role.FIN)
			for j in range(-2,3):
				var x := j*19
				_line([x,0,x+8,-21,x-4,-39,x+5,-67+abs(j)*8],JADE if j%2==0 else BLUE,4.,"wag",Role.TAIL)
			_face(17.,30.)
		"PENGUIN":
			_oval(0,4,51,57,BLUE,8.,"rock")
			_oval(0,-18,30,29,WHITE,6.)
			for side in [-1,1]:
				_dot(side*18,22,WHITE,7.,"blink")
				_line([side*49,13,side*71,-21,side*51,-11],BLUE,6.,"flap",Role.WING)
			_line([-11,11,0,1,11,11,-11,11],GOLD)
			_feet(21,-49,-65)
		"KOI":
			_fish(0,ROSE)
			for x in [-25,3,27]: _line([x,-22,x+9,-3,x,24],WHITE,6.)
		"NINE":
			_oval(0,-26,36,28,CREAM,7.,"bob",Role.HEAD,13.)
			for j in 9:
				var a := (j-4)*.45
				var tip := Vector2(104*sin(a),92*cos(a)-16)
				_line([0,-24,tip.x*.67-8,tip.y*.6,tip.x,tip.y,tip.x*.67+8,tip.y*.6,0,-24],GOLD if j%2==0 else ROSE,4.,"wag",Role.TAIL,-13.)
			for side in [-1,1]: _line([side*7,-23,side*20,-17],DARK,4.,"blink",Role.FREE,18.)
		"DRAGON":
			_line([-103,14,-90,40,-56,46,-24,20,-8,-20,22,-43,53,-27,71,9,95,22,121,12],JADE,9.,"swim",Role.FIN)
			_oval(-93,19,26,20,GOLD,6.)
			_dot(-104,23,CREAM)
			for side in [-1,1]: _line([-85,34,-68,54,-70,67,-54,55],CREAM,4.,"wag",Role.FREE,side*15.)
			_line([-112,10,-127,-2,-118,-22,-103,-26],GOLD,3.,"wag")
			for x in [-50,-10,45]:
				var y := 36 if x==-50 else -24
				_line([x,y,x+13,y+21,x+22,y+2],GOLD,4.)
			_line([83,17,104,42,124,22,133,49],ROSE,5.,"wag",Role.TAIL)
		"PHOENIX","CRANE":
			_line([0,-16,-20,19,-13,45,3,51,26,45,0,38,14,10,0,-16],ROSE if key=="PHOENIX" else WHITE,6.,"bob")
			if key=="CRANE": _wings(10,12)
			else:
				for side in [-1,1]:
					_line([side*10,2,side*55,27,side*93,69,side*86,37,side*118,52,side*93,18,side*129,17,side*78,-4,side*10,2],GOLD,5.,"flap",Role.WING)
					_line([side*20,2,side*66,15,side*88,32],ROSE,4.,"flap")
			for j in range(-1,2):
				_line([0,-12,28*j,-41,47*j,-68,29*j+12,-36,0,-12],GOLD if key=="PHOENIX" else BLUE,4.,"wag",Role.TAIL)
		"CLOUD":
			_line([-65,-27,-83,-19,-89,3,-80,19,-56,20,-49,40,-28,52,-6,44,4,28,31,36,51,25,54,11,73,10,87,-9,70,-27,-65,-27],WHITE,7.,"bob")
			_face(23.,6.)
		"DANDELION":
			_line([-17,-70,0,-32,0,18],JADE,5.,"rock")
			for j in 10:
				var a := TAU*j/10.
				var x := 46.*cos(a)
				var y := 46.*sin(a)
				_line([0,18,x,18+y,x*.83-y*.16,18+y*.83+x*.16,x,18+y,x*.83+y*.16,18+y*.83-x*.16],CREAM,3.,"wag")
		"LEAF":
			_line([-56,-44,-53,1,-27,32,16,49,75,59,56,13,25,-26,-19,-45,-56,-44],JADE,6.,"rock")
			_line([-77,-63,53,42],CREAM,4.)
			for j in range(-1,2): _line([j*25-17,j*20+24,j*25,j*20,j*25+33,j*20-3],GOLD,3.)
		"SUN":
			_oval(0,0,41,41,GOLD,7.,"pulse")
			_face(17.,8.)
			for j in 8:
				var a := TAU*j/8.
				_line([54*cos(a),54*sin(a),72*cos(a),72*sin(a)],ROSE,5.,"pop")
		"METEOR":
			var star := []
			for j in 11:
				var a := PI*.5+j*PI/5.
				var r := 41 if j%2==0 else 20
				star.append_array([-48+r*cos(a),r*sin(a)])
			_line(star,GOLD,6.,"rock")
			for j in range(-1,2): _line([-10,j*13,45,j*17+7,113-abs(j)*19,j*22+27],CREAM if j==0 else BLUE,4.,"wag",Role.TAIL)
		"PLANE":
			_line([-105,54,114,9,-66,-60,-45,-7,-105,54],WHITE,6.,"bank",Role.WING)
			_line([-66,-60,2,-15,-45,-7,114,9],BLUE,4.)
		"UMBRELLA":
			_line([-88,0,-74,29,-42,55,0,63,42,55,74,29,88,0,59,12,30,0,0,12,-30,0,-59,12,-88,0],ROSE,6.,"rock")
			_line([0,70,0,-51,-7,-65,-19,-66,-29,-55],CREAM,5.)
			for side in [-1,1]: _line([0,62,22*side,37,30*side,0],GOLD,4.)
		"POT":
			_oval(0,-11,54,39,JADE,6.,"pour")
			_line([-46,-26,-84,11,-95,38,-74,34,-64,16,-50,7],JADE,6.)
			_oval(64,-3,21,23,GOLD)
			_line([-40,25,-18,36,18,36,40,25,-40,25],CREAM,5.)
			_dot(0,43,GOLD,7.)
			_line([-91,45,-96,57,-89,71],WHITE,3.,"wag")
		"KITE":
			_line([0,68,55,23,0,-34,-55,23,0,68],ROSE,6.,"bank",Role.WING)
			_line([-53,23,54,23],GOLD)
			_line([0,67,0,-35,-19,-57,9,-70,43,-57],CREAM,4.,"wag",Role.TAIL)
		"STOOL":
			_oval(0,29,62,17,GOLD,7.,"rock")
			for side in [-1,1]: _line([side*45,18,side*56,-54],ROSE,7.,"",Role.FOOT)
			_line([-50,-27,50,-27],CREAM)
			_line([0,39,0,-29],GOLD,6.,"",Role.FOOT,-27.)
		"HEART": _heart(0,5,64)
		"HUG":
			_oval(0,4,47,49,CREAM,6.,"bob")
			_face()
			for side in [-1,1]: _line([side*34,-13,side*65,-34,side*97,-21,side*95,11,side*78,18],ROSE,8.,"fold")
		"WAVE":
			_line([-27,-57,-58,-5,-59,16,-47,16,-29,-2,-39,50,-30,60,-19,54,-10,15,-11,70,1,75,8,66,10,16,19,59,31,61,36,52,26,10,47,38,59,32,45,-21,28,-55,-27,-57],GOLD,6.,"wave")
			_line([-19,-3,-2,-9,8,-24],ROSE,4.)
		"FINGER":
			_line([-25,-66,-49,-20,-42,5,-17,5,26,46,38,39,15,3,42,-18,26,-66,-25,-66],GOLD,6.,"rock")
			_line([17,-15,-33,38,-20,44,26,9],CREAM,6.)
			_heart(0,58,17)
		"MOBIUS","INFINITY","FLOW":
			for side in [-1,1]:
				var path := PackedVector3Array()
				for j in 97:
					var a := TAU*j/96.
					var r: float = .88+side*.21*cos(a*.5)
					if key=="MOBIUS": path.append(Vector3(r*cos(a),r*.55*sin(a)+side*.22*sin(a*.5),r*.45*sin(a)))
					elif key=="INFINITY": path.append(Vector3(1.08*cos(a),.54*sin(2.*a),.21*sin(a)))
					else: path.append(Vector3(.89*cos(2.*a+side*.32),.62*sin(3.*a),.41*sin(a)))
				_add(path,JADE if side==-1 else LILAC,5.,"roll" if key=="MOBIUS" else "drift",Role.FREE)
				if key=="INFINITY": break
		"SNOW":
			for j in 6:
				var path := PackedVector3Array()
				for p in [Vector2(0,0),Vector2(0,32),Vector2(-16,46),Vector2(0,32),Vector2(16,46),Vector2(0,32),Vector2(0,52),Vector2(-13,63),Vector2(0,52),Vector2(13,63),Vector2(0,52),Vector2(0,74)]:
					var v: Vector2 = p.rotated(j*TAU/6.)*.01
					path.append(Vector3(v.x,v.y,0.))
				_add(path,BLUE if j%2==0 else WHITE,3.5,"spin" if j==0 else "",Role.FREE)
	if not lines.is_empty():
		lines[0][Rig.PRESET] = key
		if key in ["MOBIUS","FLOW"]: lines[1][Rig.PARENT] = -1
		if key=="DOTS":
			for line: Array in lines: line[Rig.PARENT] = -1
		Rig.prepare(lines)
	return lines
