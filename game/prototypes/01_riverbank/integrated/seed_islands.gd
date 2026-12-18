extends RefCounted

const Shapes := preload("shapes.gd")
const Surfaces := preload("surfaces.gd")
const WOOD := Color("674631")
const BLOOM := Color("ffd379")
const MILK := Color("fff2d7")
const ROSE := Color("ec7357")
const FRUIT := Color("ca4831")


static func samara() -> Mesh:
	var wings := Shapes.new()
	for side: int in [-1,1]:
		var nut := Vector3(side*.019,0,0)
		wings.oval(nut,Vector3(.026,.021,.032),Color("8a5933"),0,6)
		var tip := Vector3(.164*side,.062,-.052)
		var mid := tip*.7
		wings.quad(nut,mid+Vector3.BACK*.057,tip,mid+Vector3.FORWARD*.045,Color("ed9f3e"))
		wings.rod(nut,tip,.006,MILK,.27,4)
	return wings.finish()


static func tree(kind: int,berries := true,flowering := false,bare := false) -> Mesh:
	var stem := Shapes.new()
	var crown := Shapes.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4137+kind
	var green: Color = [Color("5c8c42"),Color("37785a"),Color("88923a")][kind]
	var trunk := Vector3(.096,1.05,-.075)
	stem.bough([Vector3.DOWN*.16,Vector3(.021,.36,.053),trunk,Vector3(-.12,1.81,.019)],[.113,.085,.053,.016],WOOD)
	for j in 9:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,j*2.398+kind)
		var side := axis.cross(Vector3.UP)
		var fork := trunk.lerp(Vector3(.019,.42,.052),maxf(0.,.72-j*.19))
		var end := fork+axis*(.94-.052*j)+Vector3.UP*(.42+.112*j)
		var bend := fork.lerp(end,.46)-Vector3.UP*.091+side*.116
		stem.bough([fork,bend,end],[.044,.028,.009],WOOD)
		for l in 4:
			var start := bend.lerp(end,l*.302)
			var dir := axis.rotated(Vector3.UP,1.12 if l%2 else -1.31)
			var tip := start+dir*.28+Vector3.UP*rng.randf_range(.16,.44)
			stem.rod(start,tip,.014,WOOD,.25,4)
			if bare: continue
			if flowering:
				for bud in 3:
					var heart := tip+side*(bud-1)*.125+axis*.078+Vector3.UP*.046*sin(j+bud)
					for petal in 5:
						var ray := axis.rotated(Vector3.UP,petal*TAU/5.)
						var rim := ray.cross(Vector3.UP)*.045
						var edge := heart+ray*.095+Vector3.UP*(.036+.018*sin(j+petal))
						crown.quad(heart,edge-rim-ray*.032,edge,edge+rim-ray*.032,MILK.lerp(ROSE,.09+.09*kind))
					crown.oval(heart+Vector3.UP*.022,Vector3.ONE*.024,BLOOM,.0,4)
			for k in (6 if flowering else 11):
				var ray := Vector3.RIGHT.rotated(Vector3.UP,2.4*k+j)
				var root := start.lerp(tip,.36+.061*k)
				var edge := ray.cross(Vector3.UP)*rng.randf_range(.069,.113)
				var leaf := root+ray*rng.randf_range(.19,.32)+Vector3.UP*(.019*k-.071)
				var rib := root.lerp(leaf,.46)+Vector3.UP*.074
				var tint := green.lerp(Color("bbca51"),rng.randf_range(.01,.46)).darkened(.13-.012*k)
				crown.quad(root,rib+edge,leaf,rib,tint)
				crown.quad(root,rib,leaf,rib-edge,tint.darkened(.18))
			if berries and (j+l)%3==0:
				for k in 3:
					var p := tip+axis*.046*k-Vector3.UP*.093
					crown.oval(p,Vector3.ONE*.043,FRUIT.lightened(.06*k),0,5)
	var mesh := stem.finish(Surfaces.paint(Surfaces.Kind.BARK))
	if bare: return mesh
	crown.surface.generate_normals()
	crown.surface.set_material(Surfaces.paint(Surfaces.Kind.CANOPY))
	crown.surface.commit(mesh)
	return mesh


static func patch(wet: bool,kind: int) -> Mesh:
	var tuft := Shapes.new()
	for j in 19:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,j*2.4+kind)
		var side := axis.cross(Vector3.UP)
		var root := axis*.102*sqrt(j)
		var tip := root+axis*.12+Vector3.UP*(.42+.21*sin(j*1.69))
		if wet:
			tuft.rod(root,tip,.008,Color("718138"),.7,4)
			tuft.quad(root,tip*.61+side*.042,tip+axis*.13,tip*.58-side*.032,Color("91a338"))
			if j%3==0:
				tuft.rod(tip,tip+Vector3.UP*.16,.031,Color("9d6335"),.88,7)
		else:
			var rib := root+axis*.14+Vector3.UP*.13
			tuft.quad(root,rib+side*.086,root+axis*.27+Vector3.UP*.06,rib-side*.086,Color("6f8d39"))
			if j%2:
				tuft.rod(root,tip,.007,Color("5b7127"),.66,4)
				for k in 6:
					var d := axis.rotated(Vector3.UP,k*TAU/6.)
					var mid := tip+d*.051+Vector3.UP*.025
					var w := d.cross(Vector3.UP)*.032
					tuft.quad(tip,mid+w,tip+d*.082+Vector3.UP*.057,mid-w,ROSE if kind==1 else MILK)
				tuft.oval(tip,Vector3(.026,.021,.026),BLOOM,0,5)
	return tuft.finish()


static func mushrooms() -> Mesh:
	var tuft := Shapes.new()
	for j in 10:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		var base := axis*.15*sqrt(j)
		var h := .18+.079*cos(j*4.6)
		var tip := base+Vector3.UP*h+axis*.036
		tuft.rod(base-Vector3.UP*.05,tip,h*.16,MILK,.73,6)
		tuft.oval(tip,Vector3(.7,.45,.7)*h,Color("bf622c").lightened(.09*sin(j)),.19,8)
		for k in 4:
			tuft.oval(tip+Vector3.UP*h*.36+axis.rotated(Vector3.UP,k*1.57)*h*.36,Vector3(.014,.008,.014),MILK,0,5)
	return tuft.finish()
