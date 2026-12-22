extends RefCounted

const Shapes := preload("shapes.gd")
const Surface := preload("surfaces.gd")
const RIDGES := [Color("834133"),Color("ac733c"),Color("3e555b")]
const WOOD := Color("624029")
const INK := Color("3c352e")
const REED := Color("cdae68")
const BONE := Color("efdbb2")


# Roof profiles share the old threshold, floor and post layout. Each skirt runs
# from the ridge down the slope, with its last course turned up over the drip.
static func build(root: Node3D, shell: Shapes,frame: Transform3D,w: float,h: float,kind: int,house: int) -> void:
	var tiles := Shapes.new()
	var oak := Shapes.new()
	var rise := [1.23,1.89,1.41][kind] as float
	var reach: float = w+[.39,.31,.51][kind]
	var peak := h+rise
	var coat: Color = RIDGES[kind].lightened(.028*house)
	var curve := .34 if kind==2 else .13
	var span := 2.32 if kind==0 else 2.48
	for side: int in [-1,1]:
		var x := float(side)
		var corner := Vector3(x*w,h,1.63)
		for k in 2:
			var support := corner-Vector3.BACK*(k*3.26)
			oak.rod(support-Vector3.UP*.64,support-Vector3.RIGHT*x*.67,.063,WOOD,.83,6)
			oak.rod(support-Vector3.UP*.51,support+Vector3.BACK*(1-k*2)*.51,.056,WOOD,.86,6)
		var previous := Vector3(0,peak,0)
		var forward := Vector3.BACK*span
		var rows := 7 if kind==1 else 9
		for j in rows:
			var u := float(j+1)/rows
			var lip := Vector3(x*reach*u,peak-(rise+.11)*u-sin(u*PI)*curve,0)
			var normal := Vector3.UP if kind!=2 else Vector3.UP*(1.+.4*u)
			var top := previous+normal*.026
			var bottom := lip+normal*.061
			var edge := frame.basis*forward
			var a := frame*previous
			var b := frame*lip
			if x<0.: shell.quad(a-edge,a+edge,b+edge,b-edge,coat.darkened(.18))
			else: shell.quad(b-edge,b+edge,a+edge,a-edge,coat.darkened(.18))
			if j%3==0 or j==rows-1:
				oak.rod(lip-forward,lip+forward,.072,WOOD,.97,7)
			for end: int in [-1,1]:
				oak.rod(previous+forward*end,lip+forward*end,.087,INK,1.,7)
				var ridge := Vector3(0,h-.22,1.66*end)
				oak.triangle(ridge,previous+Vector3.BACK*1.66*end,lip+Vector3.BACK*1.66*end,BONE.darkened(.22+.055*cos(j)))
			var columns := [11,19,16][kind] as int
			for i in columns:
				var width := forward*2./columns
				var z := -forward+width*i
				var light := sin(i*17.68+house+j*6.1)
				var tint := coat.lightened(.055+.053*light)
				var rim := bottom+z+Vector3(x*.027,.008*light,0)
				if kind==0:
					# Fired pan tiles carry a rolled seam and a dark undercut.
					tiles.quad(top+z,top+z+width,rim+width,rim,tint)
					tiles.rod(top+z,rim,.058,tint.lightened(.072),.96,7)
				elif kind==1:
					var end := rim+Vector3(.044*x*light,-.054,0)
					tiles.quad(top+z,top+z+width,end+width,end,tint)
					tiles.rod(top+z,end,.074,REED.darkened(.21+.11*light),1.39,6)
				else:
					var folded := rim+Vector3(0,.051*pow(absf(z.z)/span,5.),0)
					tiles.quad(top+z,top+z+width,folded+width,folded,tint)
					tiles.quad(folded,folded+width,folded+width-Vector3.UP*.049,folded-Vector3.UP*.049,INK)
					if i%4==0: tiles.rod(top+z,folded,.033,coat.lightened(.13),1.,6)
			previous = lip
		# An open front, a short return wall and a different gable for each trade.
		for end: int in [-1,1]:
			var p := Vector3(0,h-.22,end*1.71)
			oak.rod(p,p+Vector3.RIGHT*x*w,.082,WOOD)
			oak.rod(p,p+Vector3(x*w*.62,.47*rise,0),.045,WOOD)
			if end==1:
				oak.rod(p+Vector3.UP*.22,p+Vector3(x*(w+.09),.22,0),.069,WOOD)
				for i in 5:
					var post := p+Vector3(x*w*i*.19,.0,0)
					oak.rod(post,post+Vector3.UP*(rise*(1.-i*.19)),.022,WOOD)
		if kind==0 and house%2==0 and side==1:
			for row in 8:
				var flue := Vector3(w*.55,peak-.84+row*.19,-.94)
				oak.box(flue,Vector3(.54,.187,.52),Color("884534").lightened(.03*(row%4)))
			oak.box(Vector3(w*.55,peak+.62,-.94),Vector3(.68,.13,.63),INK)
		if kind==1:
			for i in 7:
				var joint := Vector3(.0,peak-.11,-2.1+i*.7)
				oak.rod(joint+Vector3(-x*.36,-.29,0),joint+Vector3(x*.24,.34,0),.052,WOOD,.67)
		if kind==2:
			var end := Vector3(0,peak,span*x)
			oak.rod(end,end+Vector3(0,.29,x*.31),.13,coat,.46,9)
			for i in 4:
				var p := Vector3(x*(w-.31),h-.24-i*.123,1.79)
				oak.box(p,Vector3(.42-i*.084,.104,.47-i*.074),WOOD)
	tiles.rod(Vector3(0,peak,-span),Vector3(0,peak,span),.13,coat.lightened(.11),1.,10)
	var courses := tiles.place(root,Vector3.ZERO,Surface.paint(Surface.Kind.TILE))
	courses.transform = frame
	courses.visibility_range_end = 64.
	var trim := oak.place(root,Vector3.ZERO,Surface.paint(Surface.Kind.TIMBER))
	trim.transform = frame
	trim.visibility_range_end = 102.
