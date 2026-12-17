extends RefCounted

const Shapes := preload("shapes.gd")


static func weave(tree: Shapes, center: Vector3, rng: RandomNumberGenerator) -> void:
	var straw := Color("ba8646")
	for k in 18:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/18.)
		var next := axis.rotated(Vector3.UP,TAU/18.)
		var lip := center+Vector3.UP*.157
		tree.quad(center+axis*.116,center+next*.116,lip+next*.253,lip+axis*.253,Color("674029"))
		tree.triangle(center,center+axis*.116,center+next*.116,Color("453327"))
	for k in 74:
		var a := Vector3.RIGHT.rotated(Vector3.UP,k*2.4)
		var tangent := a.cross(Vector3.UP)
		var h := rng.randf_range(.018,.164)
		var mid := center+a*(.134+h*.84)+Vector3.UP*h
		var tip := mid+tangent*rng.randf_range(.091,.224)-a*.052
		var base := mid-tangent*.148-a*.043+Vector3.UP*rng.randf_range(-.034,.036)
		var color := straw.darkened(rng.randf_range(.0,.59))
		tree.rod(base,mid,.012,color,.89,4)
		tree.rod(mid,tip,.011,color,.42,4)
	for i in 3:
		var root := center+Vector3(.066,.068,0).rotated(Vector3.UP,i*2.08)
		tree.oval(root,Vector3(.052,.067,.05),Color("b7dbd1"),i*.41,8)
