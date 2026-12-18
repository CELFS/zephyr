extends RefCounted

const Shape := preload("shapes.gd")
const Art := preload("garden_craft.gd")
const Surface := preload("surfaces.gd")
const Moss := Color("849746")
const Clay := Color("ad623c")
const Cream := Color("fff1cf")
const Slate := Color("62635c")


static func hollow(root: Node3D,index: int,depth: float) -> void:
	var rock := Shape.new()
	var garden := Shape.new()
	var rim := Vector3.UP*.33
	var stone := Slate.lerp(Clay,.26+.22*sin(index*1.23))
	for j in 21:
		var a := j*TAU/21.
		var b := (j+1)*TAU/21.
		var x := Vector3(cos(a)*.95,0,sin(a)*.68)
		var y := Vector3(cos(b)*.95,0,sin(b)*.68)
		var h := .08+.052*sin(j*5.71+index)
		var lip := rim+x
		rock.triangle(rim-Vector3.UP*.21,x*.89+Vector3.UP*.23,y*.89+Vector3.UP*.23,Clay)
		rock.quad(x*.89+Vector3.UP*.23,lip,y+rim,y*.89+Vector3.UP*.23,Clay)
		rock.quad(lip,x-Vector3.UP*depth,y-Vector3.UP*depth,y+rim,stone.lightened(.08*sin(j)))
		if j!=5:
			garden.clump(lip,Vector3(.19,h+.057,.153),stone.lerp(Art.REED,.41+.18*sin(j+index)),j)
		if j%3==0:
			garden.oval(lip+Vector3.UP*h,Vector3(.161,.082,.119),Moss,0,6)
		if j%4==1:
			for k in 6:
				var foot := lip+Vector3.UP*.023
				var tip := foot+Vector3(.23*cos(k),.27+.22*sin(k*5.4+j),.24*sin(k))
				garden.rod(foot,tip,.019,Moss,.31)
				garden.oval(tip,Vector3(.023,.074,.023),Art.REED,.34,5)
	var log_end := Vector3(-.94,.42,-.51)
	var log_tip := Vector3(.37,.45,-.69)
	rock.rod(log_end,log_tip,.183,Art.OAK,.79,10)
	for j in 5:
		var face := log_tip+Vector3.RIGHT*.006*j
		garden.rod(face,face+Vector3.RIGHT*.016,.14-.024*j,Art.REED if j%2==0 else Clay,1.,10)
	for j in 9:
		var p := log_end.lerp(log_tip,j*.11)
		garden.oval(p+Vector3.UP*.143,Vector3(.147,.063,.103),Moss.lightened(.096*cos(j)),0,6)
	for j in ceili(depth/.27):
		var stripe := Vector3.DOWN*(j*.27)
		for k in 7:
			var a := .19+k*.42
			var foot := Vector3(.92*cos(a),.0,.65*sin(a))+stripe
			garden.clump(foot,Vector3(.224,.18,.183),stone.lightened(.16*sin(j*3.+k)),j*2.2+k)
			if (k+j)%3==0:
				garden.oval(foot+Vector3(.0,.11,.1),Vector3(.19,.08,.14),Moss,0,5)
	var stand := Vector3(.99,.0,-.26)
	rock.rod(stand-Vector3.UP*depth,stand+Vector3.UP*.48,.283,Art.OAK,.84,9)
	rock.rod(stand+Vector3.UP*.47,stand+Vector3.UP*.5,.231,Art.REED,1.,9)
	rock.support(root,Surface.paint(Surface.Kind.TIMBER))
	garden.place(root).visibility_range_end = 48.


static func pool(tint: Color) -> Mesh:
	var face := Shape.new()
	face.oval(Vector3.ZERO,Vector3(.94,.024,.665),tint,0,14)
	for j in 12:
		var p := Vector3(.63*sin(j*3.72),.022,.32*cos(j*4.3))
		face.oval(p,Vector3(.063,.004,.014),tint.lerp(Cream,.63),0,5)
	return face.finish()


static func ring_mesh() -> Mesh:
	var ring := Shape.new()
	for j in 28:
		var a := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/28.)
		var b := Vector3.RIGHT.rotated(Vector3.UP,(j+1)*TAU/28.)
		ring.quad(a*.96,a,b,b*.96,Cream)
	return ring.finish()


static func fern() -> Mesh:
	var bush := Shape.new()
	for j in 9:
		var stem := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		var edge := stem.cross(Vector3.UP)
		var prev := Vector3.ZERO
		for k in 8:
			var u := (k+1)*.125
			var v := stem*u*.42+Vector3.UP*sin(u*2.34)*(.24+.09*cos(j))
			bush.rod(prev,v,.008,Art.LEAF)
			for side: int in [-1,1]:
				var tip := v+edge*side*(.094-.071*u)+stem*.044
				bush.triangle(prev,tip,v,Moss.lightened(.16*u))
			prev = v
	return bush.finish()


static func moth() -> Mesh:
	var wing := Shape.new()
	wing.triangle(Vector3.ZERO,Vector3(.82,.21,-.73),Vector3(.63,.33,.37),Color.WHITE)
	wing.triangle(Vector3.ZERO,Vector3(.63,.33,.37),Vector3(.29,.14,.84),Art.REED)
	return wing.finish()


static func prop(root: Node3D,mesh: Mesh,point: Vector3) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = point
	item.visibility_range_end = 46.
	root.add_child(item)
	return item
