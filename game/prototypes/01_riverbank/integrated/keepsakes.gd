extends RefCounted

const Art := preload("garden_craft.gd")
const Shapes := preload("shapes.gd")
const Surfaces := preload("surfaces.gd")


static func shelf(parent: Node3D,tone: Color) -> void:
	var plank := Shapes.new()
	for i in 5:
		plank.box(Vector3(-.931,.64,(i-2)*.425),Vector3(.58,.062,.416),Art.OAK.lightened(i*.035))
	plank.support(parent,Surfaces.paint(Surfaces.Kind.TIMBER))
	var trim := Shapes.new()
	for j: int in [-1,1]:
		var foot := Vector3(-1.09,.68,j*.93)
		trim.rod(foot-Vector3.UP*1.48,foot,.036,Art.OAK)
		for i in 4:
			var end := foot+Vector3.UP*(.022*i)
			trim.rod(end,end+Vector3.UP*.017,.049,Art.REED if i%2 else tone)
	for i in 14:
		var x := -1.178+i*.038
		var j := Vector3(x,.675,0)
		trim.rod(j-Vector3.BACK*.954,j+Vector3.BACK*.954,.015,Art.LINEN if i%3 else tone,1.,5)
	trim.place(parent).visibility_range_end = 52.


static func sash() -> Mesh:
	var silk := Shapes.new()
	for j in 16:
		var a := j/16.
		var b := (j+1)/16.
		var p := Vector3((a-.5)*.44,.037+.023*sin(12.*a),.025*sin(5.*a))
		var q := Vector3((b-.5)*.44,.037+.023*sin(12.*b),.025*sin(5.*b))
		for k in 5:
			var edge := Vector3.BACK*(k-2.5)*.038
			var end := edge+Vector3.BACK*.038
			silk.quad(p+edge,q+edge,q+end,p+end,Art.LINEN if k==1 or k==3 else Color("cc4852"))
		if j%3==1:
			silk.oval(p+Vector3.UP*.006,Vector3(.015,.005,.017),Art.REED,0,6)
	for j in 8:
		var p := Vector3(-.22,.035,j*.024-.068)
		silk.rod(p,p+Vector3(-.045,-.015,.014*cos(j)),.006,Art.REED)
	return silk.finish()


static func bark() -> Mesh:
	var fan := Shapes.new()
	for j in 13:
		var left := Vector3.FORWARD.rotated(Vector3.UP,(j-6.5)*.153)
		var right := Vector3.FORWARD.rotated(Vector3.UP,(j-5.5)*.153)
		var root := Vector3(.0,.019,.101)
		fan.quad(root+left*.066,root+left*.247,root+right*.247,root+right*.066,Art.REED if j%2 else Color("d48446"))
		fan.rod(root,root+left*.254,.006,Art.OAK,.38)
		fan.oval(root+(left+right)*.103+Vector3.UP*.005,Vector3(.011,.006,.011),Art.LEAF,0,5)
	fan.rod(Vector3.BACK*.216,Vector3.BACK*.081,.017,Art.OAK)
	return fan.finish()


static func raft() -> Mesh:
	var straw := Shapes.new()
	for j in 7:
		var start := Vector3((j-3)*.038,.018,-.159+.02*sin(j))
		straw.rod(start,start+Vector3.BACK*.314,.021,Art.REED.lightened(.045*(j%4)))
	for side: int in [-1,1]:
		var tie := Vector3(-.14,.043,.095*side)
		straw.rod(tie,tie+Vector3.RIGHT*.28,.009,Art.INK)
	for j in 11:
		var root := Vector3(.081*cos(j*2.4),.049,.055*sin(j*2.4))
		straw.oval(root,Vector3(.031,.028,.033),Art.CLAY if j%2 else Art.LINEN,0,6)
		straw.rod(root,root+Vector3(.02,.076+.04*cos(j),.01),.014,Art.LEAF,.12)
	return straw.finish()


static func bottle() -> Mesh:
	var clay := Shapes.new()
	clay.oval(Vector3.UP*.093,Vector3(.113,.111,.113),Art.CLAY,0,14)
	clay.rod(Vector3.UP*.139,Vector3.UP*.235,.073,Art.CLAY,.67,14)
	for i in 3:
		var p := Vector3.UP*(.073+.018*i)
		clay.rod(p,p+Vector3.UP*.014,.114,Art.LINEN if i!=1 else Art.INK,1.,18)
	clay.rod(Vector3.UP*.211,Vector3.UP*.236,.058,Art.LEAF,1.,12)
	clay.rod(Vector3.UP*.236,Vector3.UP*.268,.032,Art.REED,1.2,8)
	for j in 11:
		var a := Vector3(.103+.055*sin(j*PI/11.),.123+.061*cos(j*PI/11.),0)
		var b := Vector3(.103+.055*sin((j+1)*PI/11.),.123+.061*cos((j+1)*PI/11.),0)
		clay.rod(a,b,.013,Art.CLAY)
	return clay.finish()
