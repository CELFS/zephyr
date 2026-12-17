extends Node3D

const Shapes := preload("shapes.gd")
const Valley := preload("../flight/valley.gd")
const Landscape := preload("landscape.gd")
const BERRY := Color("c74732")
const IVORY := Color("fff2c9")
const BRANCH := Color("70442a")

@onready var land: Landscape = $"../Landscape"
@onready var valley: Valley = land.valley
const COVER_SPAN := 256.0
var _cover := Image.create(512,512,false,Image.FORMAT_R8)
var perches: Array[Marker3D] = []
var _rng := RandomNumberGenerator.new()
var _meshes: Array[Mesh] = []
var _placements: Array = []


func _ready() -> void:
	_rng.seed = 514
	for tint: Color in [Color("236350"), Color("528433"), Color("347565"), Color("8e9639")]:
		_register(_shrub(tint, _meshes.size()))
	_register(_fern())
	_register(_fir(Color("215749")))
	_register(_fir(Color("2b665b")))
	_register(_outcrop())
	_register(_lily())
	_register(_dry_grass())
	_scatter()
	_ponds()
	_hazels()
	_irises()
	_batch()
	for node: Node3D in valley.get_node("Vegetation").get_children():
		_shade(node.position, 4.3 * node.scale.x)
	_shade(Vector3(-4.8,0,5.55),4.2)
	_shade(valley.get_node("Cottage").position,6.0)
	land.hills.set_shader_parameter("cover_span", COVER_SPAN)
	land.hills.set_shader_parameter("cover",ImageTexture.create_from_image(_cover))


func _shade(point: Vector3, radius: float) -> void:
	var density := _cover.get_width() / COVER_SPAN
	var center := (Vector2(point.x, point.z) + Vector2.ONE*COVER_SPAN*0.5) * density
	var r := radius * density
	for y in range(maxi(0, floori(center.y-r)),mini(_cover.get_height(),ceili(center.y+r))):
		for x in range(maxi(0,floori(center.x-r)),mini(_cover.get_width(),ceili(center.x+r))):
			var d := center.distance_squared_to(Vector2(x+.5,y+.5))/(r*r)
			if d < 1.0:
				var old := _cover.get_pixel(x,y).r
				_cover.set_pixel(x,y,Color(maxf(old,(1.-d)*(1.-d)),0,0))


func _register(mesh: Mesh) -> void:
	_meshes.append(mesh)
	_placements.append([])


func _put(kind: int, point: Vector3, radius: float, stretch := 1.0) -> void:
	var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(radius, radius * stretch, radius))
	_placements[kind].append(Transform3D(basis, point))
	if kind < 8:
		_shade(point, radius * (2.92 if kind >= 5 else 1.38))


func _shrub(tint: Color, kind: int) -> Mesh:
	var bush := Shapes.new()
	for i in 7:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var tip := axis * (0.29 + 0.41 * i / 10.0) + Vector3.UP * _rng.randf_range(0.34, 0.9)
		var side := axis.cross(Vector3.UP)
		bush.rod(Vector3.DOWN * 0.09, tip, 0.034, BRANCH, 0.29, 3)
		var color := tint.lightened(_rng.randf() * 0.12)
		bush.clump(tip * 0.82, Vector3(0.51, 0.37, 0.47), color, i)
		for j in 5:
			var bud := tip + side * (j - 2) * 0.14 + Vector3.UP * _rng.randf_range(-0.08, 0.16)
			var end := bud + axis * 0.32 + Vector3.UP * _rng.randf_range(-0.12, 0.25)
			bush.quad(bud, bud + side * 0.135 + axis * 0.09, end, bud - side * 0.092 + axis * 0.15, color.lightened(0.106))
			if j == 2 and kind < 2:
				var fruit := end - axis * 0.085 + Vector3.UP * 0.04
				bush.clump(fruit, Vector3.ONE * (0.045 if kind == 0 else 0.075), BERRY if kind == 0 else IVORY, i + j)
	return bush.finish(land.foliage)


func _fern() -> Mesh:
	var shape := Shapes.new()
	for j in 9:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4)
		var side := axis.cross(Vector3.UP)
		for i in 7:
			var t := (i + 1) / 8.0
			var mid := axis * t * 0.75 + Vector3.UP * (sin(t * 2.36) * 0.53 + 0.08 * sin(j))
			var tone := Color("387548").lerp(Color("afcb54"), t)
			for k: int in [-1, 1]:
				shape.triangle(mid, mid + axis * 0.14 + side * k * (0.19 - t * 0.115), mid + axis * 0.132 + Vector3.UP * 0.027, tone)
		shape.triangle(Vector3.ZERO, Vector3.UP * 0.57 + axis * 0.47, axis * 0.84 + Vector3.UP * 0.34, Color("488344"))
	return shape.finish(land.foliage)


func _fir(tint: Color) -> Mesh:
	var shape := Shapes.new()
	shape.rod(Vector3.DOWN * 0.67, Vector3.UP * 7.4, 0.23, BRANCH, 0.21)
	for layer in 6:
		var y := 1.42 + 1.03 * layer
		var radius := 1.97 - 0.22 * layer
		for j in 9:
			var axis := Vector3.RIGHT.rotated(Vector3.UP, j * TAU / 9.0 + 0.71 * layer)
			var edge := axis.rotated(Vector3.UP, TAU / 9.0)
			var tip := axis * radius * _rng.randf_range(0.87, 1.14) + Vector3.UP * (y - _rng.randf_range(0.16, 0.61))
			var base := Vector3.UP * (y + 0.18)
			var high := Vector3.UP * (y + 2.47)
			var paint := tint.lightened(0.038 * layer + 0.044 * _rng.randf())
			shape.triangle(high, tip, base + edge * radius, paint)
			for k in 3:
				var bough := tip.lerp(base+edge*radius,k/3.0)
				var spur := axis.rotated(Vector3.UP,k*.22)
				var needle := bough + spur*.24 - Vector3.UP * _rng.randf_range(.15,.47)
				shape.triangle(bough-spur*.29 + Vector3.UP*.51,needle,bough+spur.cross(Vector3.UP)*.36,paint.darkened(.06*k))
			shape.triangle(base, tip, base + edge * radius, paint.darkened(0.25))
			shape.triangle(high, tip, base + axis.rotated(Vector3.UP, -TAU / 9.0) * radius, paint.darkened(0.1))
	return shape.finish()


func _outcrop() -> Mesh:
	var shape := Shapes.new()
	for j in 4:
		var base := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4) * j * 0.48
		var span := Vector3(1.48,1.54,1.21)*(1.-j*.176)
		var ridge := base+Vector3(.17,span.y,-.21)
		for k in 9:
			var axis := Vector3.RIGHT.rotated(Vector3.UP,j+k*TAU/9.)
			var next := axis.rotated(Vector3.UP,TAU/9.)
			var a := axis*span*(.93+.14*sin(k*TAU/3.))
			var b := next*span*(.93+.14*sin((k+1)*TAU/3.))
			var upper := ridge+a*.64+Vector3.UP*(a.x*.19-.17)
			var end := ridge+b*.64+Vector3.UP*(b.x*.19-.17)
			var tone := Color("646362").lightened(.049*(k%4))
			var moss := Color("6e813d").lightened(.034*(k%3))
			shape.triangle(upper,end,ridge,moss if k<6 else tone.lightened(.16))
			var p := base+a-Vector3.UP*.63
			var q := base+b-Vector3.UP*.63
			var seam := upper.lerp(p,.21+.13*cos(k*TAU/3.))
			var cut := end.lerp(q,.21+.13*cos((k+1)*TAU/3.))
			shape.quad(p,q,cut,seam,tone)
			shape.quad(seam,cut,end,upper,moss.darkened(.21) if k<5 else tone.lightened(.048))
	return shape.finish()


func _lily() -> Mesh:
	var shape := Shapes.new()
	for i in 4:
		var root := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * i * 0.18
		for k in 10:
			var edge := Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 11.0 + i)
			shape.triangle(root, root + edge * 0.232, root + edge.rotated(Vector3.UP, TAU / 11.0) * 0.232, Color("397f5d").lightened(k * 0.013))
	for i in 12:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var side := axis.cross(Vector3.UP) * 0.045
		var mid := axis * 0.083 + Vector3.UP * 0.042
		shape.quad(Vector3.ZERO, mid + side, axis * 0.138 + Vector3.UP * (0.14 - i * 0.009), mid - side, Color("ffd7ce").lightened(i * 0.02))
	shape.clump(Vector3.UP * 0.054, Vector3.ONE * 0.048, Color("ffc449"), 0.3)
	return shape.finish()


func _dry_grass() -> Mesh:
	var stalks := Shapes.new()
	for i in 11:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var tip := axis * 0.41 + Vector3.UP * _rng.randf_range(0.56, 1.36)
		stalks.triangle(axis * 0.12, axis * 0.21, tip, Color("a4993c"))
		stalks.triangle(tip - axis * 0.085, tip + Vector3.UP * 0.24, tip, Color("ffe5a0"))
	return stalks.finish(land.foliage)


func _scatter() -> void:
	var faces := valley.terrain.mesh.get_faces()
	var house := valley.get_node("Cottage") as Node3D
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var u := faces[i + 1] - a
		var v := faces[i + 2] - a
		var area := absf(u.cross(v).y) * 0.5
		var far := absf(a.z) > 115.0 or absf(a.x) > 92.0
		var density := 0.008 if far else 0.097
		for j in floori(area * density + _rng.randf()):
			var s := _rng.randf()
			var t := _rng.randf()
			var point := a + u * s + v * t if s + t < 1 else a + u * (1 - s) + v * (1 - t)
			var xz := Vector2(point.x, point.z)
			var coast := valley.water_distance(point)
			if point.y < 0.14 or coast < 0.29 or point.distance_to(house.position) < 6.6:
				continue
			if xz.distance_to(Valley.WOODLAND) < 4.0 or xz.distance_to(Valley.KITE_HILL) < 3.5:
				continue
			var belt := sin(point.x * 0.175 + sin(point.z * 0.31)) + cos(point.z * 0.136 - point.x * 0.078)
			if far:
				if belt > 0.28 and point.y < 78 and coast > 4.0:
					_put(5 + j % 2, point, _rng.randf_range(0.65, 1.78), _rng.randf_range(0.83, 1.34))
				elif belt < -1.2 and point.y > 18:
					_put(7, point, _rng.randf_range(1.4, 5.0))
				continue
			var local := house.to_local(point)
			if point.length() < 7 or (absf(local.x) < 3.0 and local.z > 0.0 and local.z < 18.0):
				continue
			if coast > 11.0 and belt > 1.0 and absf(point.z) > 28.0:
				if _rng.randf() < 0.33:
					_put(5 + i % 2, point, _rng.randf_range(0.55, 1.36))
			elif coast > 6.0 and belt < -1.31:
				if _rng.randf() < 0.18:
					_put(7, point, _rng.randf_range(0.53, 2.2))
			elif coast < 3.0 or belt > 0.02:
				var kind := _rng.randi_range(0, 4) if coast > 1.0 else 9
				_put(kind, point, _rng.randf_range(0.53, 1.27), _rng.randf_range(0.72, 1.17))
				if kind < 4 and _rng.randf() > .56:
					_put(4,point + u * .16, .81)
			if coast > 0.7 and coast < 5 and absf(point.z) > 20.0:
				_put(9,point, _rng.randf_range(.53,1.03))


func _ponds() -> void:
	for fork: Vector4 in Valley.FORKS:
		for i in 68:
			var z := _rng.randf_range(fork.x + 6, fork.y - 6)
			var arm := valley.channel(z, fork)
			var x := arm.x + (1.0 if i % 2 else -1.0) * arm.y * _rng.randf_range(0.56, 0.82)
			_put(8, Vector3(x, 0.033 + _rng.randf() * 0.009, z), _rng.randf_range(0.64, 1.18))


func _hazels() -> void:
	var sites: Array[Node3D] = [land.daylight.tree,valley.get_node("Vegetation/Oak"),valley.get_node("Vegetation/Willow"),valley.get_node("Vegetation/GardenTree")]
	var angles := [0.18,2.82,-1.23,-.86]
	var nests := preload("nest.gd")
	for i in sites.size():
		var tree := sites[i]
		var branch := Shapes.new()
		var frame := Basis(Vector3.UP,angles[i])
		var root := Vector3.UP*(1.78+.18*sin(i*4.))
		var elbow := root+frame*Vector3(.76,.67,-.26)
		var fork := elbow+frame*Vector3(.55,.24,.19)
		var crook := fork+frame*Vector3(.49,.08,.37)
		var perch := crook+frame*Vector3(.73,.37,.09)
		var spur := fork+frame*Vector3(.21,.29,-.58)
		var tip := spur+frame*Vector3(.26,.56,-.63)
		branch.bough([root,elbow,fork,crook,perch],[.194,.152,.119,.079,.024],BRANCH)
		branch.bough([fork,spur,tip],[.103,.064,.017],BRANCH)
		branch.rod(crook,crook+frame*Vector3(.23,.48,.55),.058,BRANCH,.18)
		var basket := fork+Vector3.UP*.076
		if i in [0,2]:
			nests.weave(branch,basket,_rng)
		for bud: Vector3 in [tip,perch]:
			for k in 4:
				var axis := Vector3.RIGHT.rotated(Vector3.UP,k*2.42+i)*.25
				var end := bud+axis+Vector3.UP*_rng.randf_range(.14,.49)
				branch.rod(bud,end,.024,BRANCH,.25,4)
				for j in 5:
					var edge := axis.rotated(Vector3.UP,j*2.3)*.84
					var spread := edge.cross(Vector3.UP)*.36
					var leaf := end.lerp(bud,j*.108)
					branch.quad(leaf,leaf+edge*.5+spread,leaf+edge+Vector3.DOWN*.06,leaf+edge*.5-spread,Color("669341").darkened(.07*j))
		branch.place(tree)
		for point: Vector3 in [basket+Vector3.UP*(.172 if i in [0,2] else .045),spur+Vector3.UP*.069,crook.lerp(perch,.62)+Vector3.UP*.063]:
			var marker := Marker3D.new()
			tree.add_child(marker)
			marker.position = point
			perches.append(marker)


func _batch() -> void:
	for i in _meshes.size():
		var cells: Dictionary[Vector2i, Array] = {}
		for pose: Transform3D in _placements[i]:
			var width := 79.0 if i in [5, 6, 7] else 39.0
			var cell := Vector2i(floori(pose.origin.x / width), floori(pose.origin.z / width))
			if not cells.has(cell):
				cells[cell] = []
			cells[cell].append(pose)
		for cell: Vector2i in cells:
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = _meshes[i]
			batch.instance_count = cells[cell].size()
			for j in batch.instance_count:
				batch.set_instance_transform(j, cells[cell][j])
			var group := MultiMeshInstance3D.new()
			group.multimesh = batch
			if i not in [5, 6, 7]:
				group.visibility_range_end = 65
				group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				group.visibility_range_end = 360
			add_child(group)
	_placements.clear()


func _irises() -> void:
	# Wide falls, upright standards and narrow blades break up the reed beds.
	var iris := Shapes.new()
	for k in 6:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, k * 2.4)
		var wide := axis.cross(Vector3.UP)
		iris.quad(axis*.04-wide*.027, axis*.04+wide*.027, axis*.16+Vector3.UP*.48+wide*.037, axis*.29+Vector3.UP*(.59+.17*sin(k)), Color("37815b"))
	var crown := Vector3.UP * .76
	iris.rod(Vector3.ZERO,crown,.014,Color("428b52"),.71,4)
	for j in 3:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, j * TAU / 3.0)
		var across := axis.cross(Vector3.UP)
		var middle := crown + axis*.098 + Vector3.UP*.029
		iris.quad(crown,middle+across*.071,crown+axis*.164-Vector3.UP*.083,middle-across*.071,Color("7763d0"))
		iris.triangle(crown+across*.014,crown-across*.014,middle+Vector3.UP*.009,Color("ffbf38"))
		var high := crown + axis*.068 + Vector3.UP*.114
		iris.quad(crown,high+across*.059,crown + Vector3.UP*.184,high-across*.059,Color("c4a4f3"))
	var kind := _meshes.size()
	_register(iris.finish(land.foliage))
	var faces := valley.terrain.mesh.get_faces()
	for i in range(0,faces.size(),3):
		var root := (faces[i]+faces[i+1]+faces[i+2])/3.0
		if absf(root.z)>112 or root.y < 0.07 or root.y > 0.71:
			continue
		if valley.water_distance(root) > 1.97 or sin(root.z*1.29+root.x*.47)<.38:
			continue
		if _rng.randf() < .73:
			_put(kind,root,_rng.randf_range(.66,1.24))
