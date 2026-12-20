extends Node3D

const Shapes := preload("shapes.gd")
const Valley := preload("../flight/valley.gd")
const Landscape := preload("landscape.gd")
const Surfaces := preload("surfaces.gd")
const Villages := preload("village_lanes.gd")
const GROVE := 10
const GROVE_END := GROVE+4
const BERRY := Color("c74732")
const IVORY := Color("fff2c9")
const BRANCH := Color("70442a")

@onready var land: Landscape = $"../Landscape"
@onready var valley: Valley = land.valley
const COVER_SPAN := 256.0
var _cover := Image.create(512,512,false,Image.FORMAT_R8)
var perches: Array[Marker3D] = []
var _rng := RandomNumberGenerator.new()
var _forest_distance := 345.
var _detail := 60.
var _silhouettes: Dictionary[int,Mesh] = {}
var _meshes: Array[Mesh] = []
var _placements: Array = []


func _ready() -> void:
	_rng.seed = 514
	for tint: Color in [Color("236350"), Color("528433"), Color("347565"), Color("8e9639")]:
		_register(_shrub(tint, _meshes.size()))
	_register(_fern())
	_register(_broadleaf(Color("34583b"),false))
	_register(_broadleaf(Color("627c39"),true))
	_register(_outcrop())
	_register(_lily())
	_register(_dry_grass())
	for color: Color in [Color("416449"),Color("759344"),Color("53805b"),Color("a99d47")]:
		_register(_broadleaf(color,false,_meshes.size()-GROVE+1))
	_scatter()
	_ponds()
	_hazels()
	_irises()
	_highlands()
	_batch.call_deferred()
	for node: Node3D in valley.get_node("Vegetation").get_children():
		_crown_shade(node.position,4.3*node.scale.x)
	# The trunk is grounded on the first physics tick, after this mask is baked.
	var tree := preload("../lightweight_objects/riverbank_plants.gd").TREE_ROOT
	var root := Vector3(tree.x,0,tree.y)
	_crown_shade(root,4.2)
	_shade(root+Vector3(1.48,0.,-2.56),1.94)
	_shade(root+Vector3(-1.67,0.,-4.19),1.69)
	_shade(root+Vector3(.08,0.,-4.98),1.48)
	_shade(valley.get_node("Cottage").position,6.0)
	land.hills.set_shader_parameter("cover_span", COVER_SPAN)
	var mask := ImageTexture.create_from_image(_cover)
	land.hills.set_shader_parameter("cover",mask)
	land.river.set_canopy(mask,COVER_SPAN)
	land.meadow._material.set_shader_parameter("overhang",mask)
	land.meadow._material.set_shader_parameter("overhang_span",COVER_SPAN)


func _crown_shade(point: Vector3,radius: float) -> void:
	_shade(point,radius*.78)
	var angle := point.x*.42+point.z*.15
	for j in 4:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,angle+j*1.57)
		_shade(point+axis*radius*.42,radius*(.44+.08*sin(angle+j)),.69)


func _shade(point: Vector3, radius: float, strength := 1.) -> void:
	var density := _cover.get_width() / COVER_SPAN
	var center := (Vector2(point.x, point.z) + Vector2.ONE*COVER_SPAN*0.5) * density
	var r := radius * density
	for y in range(maxi(0, floori(center.y-r)),mini(_cover.get_height(),ceili(center.y+r))):
		for x in range(maxi(0,floori(center.x-r)),mini(_cover.get_width(),ceili(center.x+r))):
			var d := center.distance_squared_to(Vector2(x+.5,y+.5))/(r*r)
			if d < 1.0:
				var old := _cover.get_pixel(x,y).r
				_cover.set_pixel(x,y,Color(maxf(old,(1.-d)*(1.-d)*strength),0,0))


func _register(mesh: Mesh) -> void:
	_meshes.append(mesh)
	_placements.append([])


func _put(kind: int, point: Vector3, radius: float, stretch := 1.0) -> void:
	var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(radius, radius * stretch, radius))
	_placements[kind].append(Transform3D(basis, point))
	if (kind < 8 or kind>=GROVE and kind<GROVE_END) and absf(point.x)<128. and absf(point.z)<128.:
		_shade(point, radius * (2.92 if kind >= 5 else 1.38))


func _shrub(tint: Color, kind: int) -> Mesh:
	var bush := Shapes.new()
	bush.surface.set_uv(Vector2.ZERO)
	for i in 7:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var tip := axis * (0.29 + 0.41 * i / 10.0) + Vector3.UP * _rng.randf_range(0.34, 0.9)
		var side := axis.cross(Vector3.UP)
		bush.rod(Vector3.DOWN * 0.09, tip, 0.034, BRANCH, 0.29, 3)
		var color := tint.lightened(_rng.randf() * 0.12)
		# The inner leaves share a stem. Leave gaps between the outer shoots for backlight.
		for k in 5:
			var base := tip*(.29+.146*k)
			var ray := axis.rotated(Vector3.UP,2.4*k+i)
			var mid := base+ray*.42+Vector3.UP*(.13+.12*cos(k+i))
			_fold(bush,base,mid,.12,color.darkened(.61-.065*k))
		for j in 5:
			var bud := tip + side * (j - 2) * 0.14 + Vector3.UP * _rng.randf_range(-0.08, 0.16)
			var end := bud + axis * 0.32 + Vector3.UP * _rng.randf_range(-0.12, 0.25)
			var joint := tip*.83
			var edge := side*.014
			bush.triangle(joint-edge,joint+edge,bud,BRANCH)
			_fold(bush,bud,end,.078+.023*sin(i+j),color.darkened(.21+.15*cos(i*3.+j)))
			if j == 2 and kind < 2:
				var fruit := bud.lerp(end,.48)+Vector3.UP*.045
				if kind==0:
					bush.clump(fruit,Vector3.ONE*.045,BERRY,i+j)
				else:
					for k in 5:
						var ray := axis.rotated(Vector3.UP,k*TAU/5.)
						var span := ray.cross(Vector3.UP)*.027
						var mid := fruit+ray*.042+Vector3.UP*.013
						bush.quad(fruit,mid-span,fruit+ray*.075+Vector3.UP*.038,mid+span,IVORY)
						bush.triangle(fruit+Vector3.UP*.032,fruit+span,fruit+ray*.021,Color("e9ad36"))
	return bush.finish(land.foliage)


func _fold(bush: Shapes,base: Vector3,end: Vector3,width: float,tint: Color) -> void:
	var mid := base.lerp(end,.48)+Vector3.UP*(width*.52)
	var side := (end-base).cross(Vector3.UP).normalized()*width
	for half: int in [-1,1]:
		var edge := mid+side*half-Vector3.UP*(width*.31)
		for p: Vector3 in [base,mid,edge,mid,end,edge]:
			var paint := tint.darkened(.32 if p==base else .08)
			if p==mid: paint = tint.lightened(.09)
			if p==edge: paint = tint.darkened(.24 if half<0 else .12)
			var along := .0 if p==base else (1. if p==end else .48)
			bush.surface.set_uv(Vector2(half if p==edge else 0,along))
			bush.surface.set_color(paint)
			bush.surface.add_vertex(p)
	bush.surface.set_uv(Vector2.ZERO)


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


func _broadleaf(tint: Color,tall: bool,habit := 0) -> Mesh:
	var shape := Shapes.new()
	var bark := Shapes.new()
	var distant := Shapes.new()
	var lace := SurfaceTool.new()
	lace.begin(Mesh.PRIMITIVE_TRIANGLES)
	lace.set_material(land.leaf_paint)
	bark.bough([Vector3.DOWN*.62,Vector3(.12,1.46,-.07),Vector3(-.06,3.12,.12),Vector3.UP*4.21],[.36,.21,.154,.08],BRANCH.darkened(.23))
	distant.rod(Vector3.DOWN*.62,Vector3.UP*3.8,.23,BRANCH.darkened(.37),.49,4)
	for j in 5:
		var foot := Vector3.RIGHT.rotated(Vector3.UP,j*2.4+habit)
		bark.rod(Vector3.UP*.66,foot*.91-Vector3.UP*.21,.146,BRANCH.darkened(.3),.22,5)
	var form := Vector3(1.81,2.31,1.72) if tall else Vector3(2.26,1.81,2.09)
	var clusters := [4,5,3,5,4][habit] as int
	var spread := [1.,1.29,.68,.91,1.14][habit] as float
	var height := [1.,.81,1.41,1.17,.91][habit] as float
	form *= Vector3(spread,height,1.)
	for k in clusters:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,2.41*k+.47*habit)
		var center := axis*(1.04 if tall else 1.37)+Vector3.UP*(3.71+.36*k)
		center *= Vector3(spread,height,spread)
		if k==clusters-1:
			center = Vector3.UP*(5.37 if tall else 4.96)*height+axis*.29*habit
		var fork := Vector3.UP*(1.75+.26*k)
		var elbow := fork.lerp(center,.54)+axis*.28
		bark.bough([fork,elbow,center],[.17,.091,.031],BRANCH.darkened(.26))
		var size := form*_rng.randf_range(.87,1.16)
		size.y *= .81
		var shade := tint.darkened(.09+.059*(clusters-k))
		# Two crossed tapers connect each distant crown to its actual fork from every angle.
		for width: Vector3 in [axis*.17,axis.cross(Vector3.UP)*.17]:
			distant.triangle(fork-width,fork+width,center,BRANCH.darkened(.32))
		var rim := PackedVector3Array()
		for n in 6:
			var ray := Vector3.RIGHT.rotated(Vector3.UP,n*TAU/6.+k)
			var r := .87+.095*cos(n*2.7+k)
			rim.append(center+ray*size*r+Vector3.UP*size.y*.17*sin(n*2.29+k))
		var crest_tip := center+axis*.29+Vector3.UP*size.y*.81
		for n in 6:
			var left := rim[n]
			var right := rim[(n+1)%6]
			distant.triangle(crest_tip,right,left,shade.darkened(.09*(n%2)))
			distant.triangle(center-Vector3.UP*size.y*.74,left,right,shade.darkened(.31))
		for j in 8:
			var dir := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/8.+k)
			var next := dir.rotated(Vector3.UP,TAU/8.)
			var a := dir*size*(.69+.11*cos(j*PI*.75))
			var b := next*size*(.69+.11*cos((j+1)*PI*.75))
			var high := center+Vector3.UP*size.y*.78+axis*.16
			var low := center-Vector3.UP*size.y*.63
			var mid := center+Vector3.UP*size.y*.53+axis*.12
			var crest := mid+a*.71+Vector3.UP*.17*sin(j*PI*.75+k)
			var ridge := mid+b*.71+Vector3.UP*.17*sin((j+1)*PI*.75+k)
			var skirt := low.lerp(center+a,.58)
			var edge := low.lerp(center+b,.58)
			shape.triangle(low,skirt,edge,shade.darkened(.29))
			shape.quad(skirt,center+a,center+b,edge,shade.darkened(.16))
			shape.quad(center+a,crest,ridge,center+b,shade)
			shape.triangle(high,ridge,crest,shade.lightened(.048))
			if (k+j)%3==0:
				shape.clump(crest,Vector3(.69,.51,.72)*(.87+.19*sin(k+j)),shade.lerp(Color("99ab4d"),.17),j+k)
			var tuft := center+a+Vector3.UP*(.39*cos(k+j*3.1))
			var wide := dir.cross(Vector3.UP)*.43
			var tip := tuft+dir*.49-Vector3.UP*.19
			var sprig := tip-tuft+dir*.51+Vector3.UP*(.23+.6*sin(j+k))
			var reach := dir*.54+Vector3.UP*(.36+.44*cos(k+j))
			land.Arbor.card(lace,skirt,dir,reach+dir*.46,wide.rotated(dir,k*1.23+j)*1.91,shade.darkened(.13))
			land.Arbor.card(lace,crest,dir,reach+Vector3.UP*.44,wide.rotated(dir,j*.67)*2.1,shade.lightened(.056))
			land.Arbor.card(lace,tuft-dir*.37,dir,sprig,wide.rotated(dir,j*.83)*2.2,shade.lightened(.09))
	_silhouettes[_meshes.size()] = distant.finish(Surfaces.paint(Surfaces.Kind.CANOPY))
	var mesh := shape.finish(Surfaces.paint(Surfaces.Kind.CANOPY))
	bark.surface.generate_normals()
	bark.surface.set_material(Surfaces.paint(Surfaces.Kind.BARK))
	bark.surface.commit(mesh)
	lace.commit(mesh)
	return mesh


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
	return shape.finish(Surfaces.paint(Surfaces.Kind.STONE))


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
	return shape.finish(Surfaces.paint(Surfaces.Kind.LILY))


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
	var occupied: Dictionary[Vector2i,bool] = {}
	for rock: Vector4 in valley.ledges:
		_put(7,Vector3(rock.x,rock.y-.27,rock.z),rock.w/2.5)
	for tree: Node3D in valley.get_node("Vegetation").get_children():
		occupied[Vector2i(floori(tree.position.x/3.8),floori(tree.position.z/3.8))] = true
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var u := faces[i + 1] - a
		var v := faces[i + 2] - a
		var normal := u.cross(v)
		var area := absf(normal.y)*.5
		var up := absf(normal.normalized().y)
		if up<.787:
			continue
		var far := absf(a.z) > 115.0 or absf(a.x) > 92.0
		var density := .049 if far else .097
		for j in floori(area * density + _rng.randf()):
			var s := _rng.randf()
			var t := _rng.randf()
			var point := a + u * s + v * t if s + t < 1 else a + u * (1 - s) + v * (1 - t)
			var xz := Vector2(point.x, point.z)
			var coast := valley.water_distance(point)
			if point.y-valley.waterline(point.z)<.14 or coast<.29 or point.distance_to(house.position)<6.6 or valley.cultivated(point,1.) or valley.stone_at(point,.87):
				continue
			if xz.distance_to(Valley.WOODLAND) < 4.0 or xz.distance_to(Valley.KITE_HILL) < 3.5:
				continue
			var belt := sin(point.x * 0.175 + sin(point.z * 0.31)) + cos(point.z * 0.136 - point.x * 0.078)
			var wood := Valley.Country.woodland(xz)
			if far or (coast>25. and wood>.14):
				if up<.79 or coast<4.4 or point.y>72. or valley.stone_at(point,1.8):
					continue
				var density_limit := wood*smoothstep(.79,.936,up)*(1.-smoothstep(55.,72.,point.y))
				# Woodland follows folds of the hill, thinning out into sunny clearings.
				var fold := sin(point.y*.48+point.z*.066)+.64*cos(point.x*.138+point.z*.081)
				if _rng.randf()>density_limit*(.76+.18*belt+.28*fold):
					continue
				var cell := Vector2i(floori(point.x/3.8),floori(point.z/3.8))
				if not occupied.has(cell):
					occupied[cell] = true
					var patch := sin(point.x*.069+point.y*.12)+cos(point.z*.095-point.x*.03)
					var family := clampi(floori((patch+2.)*1.46+_rng.randf_range(-.63,.63)),0,5)
					var species: int = [5,GROVE,GROVE+2,6,GROVE+1,GROVE+3][family]
					var fringe := smoothstep(.14,.72,wood)*smoothstep(-1.45,.38,fold)
					_put(species,point,_rng.randf_range(.61,1.12)*(.83+.42*fringe),_rng.randf_range(.84,1.18))
				continue
			var local := house.to_local(point)
			if point.length() < 7 or (absf(local.x) < 3.0 and local.z > 0.0 and local.z < 18.0):
				continue
			if coast < 3.0 or belt > 0.02:
				var kind := _rng.randi_range(0, 4) if coast > 1.0 else 9
				_put(kind, point, _rng.randf_range(0.53, 1.27), _rng.randf_range(0.72, 1.17))
				if kind < 4 and _rng.randf() > .56:
					_put(4,point.lerp(a,.042),.81)
			if coast > 0.7 and coast < 5 and absf(point.z) > 20.0:
				_put(9,point, _rng.randf_range(.53,1.03))


func _ponds() -> void:
	for fork: Vector4 in Valley.FORKS:
		for i in 68:
			var z := _rng.randf_range(fork.x + 6, fork.y - 6)
			var arm := valley.channel(z, fork)
			var x := arm.x + (1.0 if i % 2 else -1.0) * arm.y * _rng.randf_range(0.56, 0.82)
			_put(8, Vector3(x,valley.waterline(z)+.033 + _rng.randf() * 0.009, z), _rng.randf_range(0.64, 1.18))


func _hazels() -> void:
	var sites: Array[Node3D] = [land.daylight.tree,valley.get_node("Vegetation/Oak"),valley.get_node("Vegetation/Willow"),valley.get_node("Vegetation/GardenTree")]
	var angles := [0.18,2.82,-1.23,-.86]
	var nests := preload("nest.gd")
	for i in sites.size():
		var tree := sites[i]
		var branch := Shapes.new()
		var frame := Basis(Vector3.UP,angles[i]).scaled(Vector3(1.+.14*sin(i*3.7),1.+.18*cos(i*2.4),1.))
		var foliage := Shapes.new()
		var root := Vector3.UP*(1.78+.18*sin(i*4.))
		var elbow := root+frame*Vector3(.58,.82,-.26)
		var fork := elbow+frame*Vector3(.55,.35,.19)
		var crook := fork+frame*Vector3(.49,.21,.37)
		var perch := crook+frame*Vector3(.73,.37,.09)
		var spur := fork+frame*Vector3(.21,.29,-.58)
		var tip := spur+frame*Vector3(.26,.56,-.63)
		branch.bough([root,elbow,fork,crook,perch],[.194,.152,.119,.079,.024],BRANCH)
		branch.bough([fork,spur,tip],[.103,.064,.017],BRANCH)
		branch.bough([crook,crook+frame*Vector3(.22,.19,.23),crook+frame*Vector3(.31,.62,.48)],[.055,.031,.009],BRANCH)
		var basket := fork+Vector3.UP*.076
		if i in [0,2]:
			nests.weave(foliage,basket,_rng)
		for bud: Vector3 in [tip,perch]:
			for k in 4:
				var axis := Vector3.RIGHT.rotated(Vector3.UP,k*2.42+i)*.25
				var end := bud+axis+Vector3.UP*_rng.randf_range(.14,.49)
				branch.rod(bud,end,.024,BRANCH,.25,4)
				for j in 5:
					var edge := axis.rotated(Vector3.UP,j*2.3)*.84
					var spread := edge.cross(Vector3.UP)*.36
					var leaf := end.lerp(bud,j*.108)
					foliage.quad(leaf,leaf+edge*.5+spread,leaf+edge+Vector3.DOWN*.06,leaf+edge*.5-spread,Color("669341").darkened(.07*j))
		branch.place(tree,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.BARK))
		foliage.place(tree)
		for point: Vector3 in [basket+Vector3.UP*(.172 if i in [0,2] else .045),spur+Vector3.UP*.069,crook.lerp(perch,.62)+Vector3.UP*.063]:
			var marker := Marker3D.new()
			tree.add_child(marker)
			marker.position = point
			perches.append(marker)


func set_distance(forest: float,detail: float) -> void:
	_forest_distance = forest
	_detail = detail
	for child in get_children():
		if child.has_meta(&"belt"):
			_range(child as MultiMeshInstance3D,child.get_meta(&"belt"))


func _range(group: MultiMeshInstance3D,kind: int) -> void:
	var split := _detail+minf(43.,minf(_detail,_forest_distance*.22))
	if _silhouettes.has(kind):
		var far := group.multimesh.mesh==_silhouettes[kind]
		group.visibility_range_begin = split if far else .0
		group.visibility_range_end = _forest_distance if far else split
	elif kind==7 or kind>GROVE_END:
		group.visibility_range_end = _forest_distance*1.47
	else:
		group.visibility_range_end = _detail+15.


# A boulder can overhang a walk even when its origin is far outside the tread.
func _blocks_lane(mask: Image,pose: Transform3D) -> bool:
	var size := pose.basis.get_scale()
	var radius := ceili(2.35*maxf(size.x,size.z)*2.)+1
	var pixel := Vector2i(Vector2(pose.origin.x,pose.origin.z)*2.+Vector2(800,800))
	for y in range(-radius,radius+1,2):
		for x in range(-radius,radius+1,2):
			if x*x+y*y>radius*radius: continue
			var p := pixel+Vector2i(x,y)
			if p.x>=0 and p.y>=0 and p.x<1600 and p.y<1600 and mask.get_pixelv(p).r>.03: return true
	return false


func _batch() -> void:
	var paths := valley.paths_mask
	for i in _meshes.size():
		var cells: Dictionary[Vector2i, Array] = {}
		for pose: Transform3D in _placements[i]:
			if paths and absf(pose.origin.x)<399. and absf(pose.origin.z)<399.:
				var uv := Vector2i(Vector2(pose.origin.x,pose.origin.z)*2.+Vector2(800,800))
				if paths.get_pixelv(uv).r>.05 or (i==7 and _blocks_lane(paths,pose)): continue
				if _silhouettes.has(i) and uv.x>4 and uv.y>4 and uv.x<1596 and uv.y<1596:
					if paths.get_pixelv(uv+Vector2i(3,0)).r>.12 or paths.get_pixelv(uv-Vector2i(3,0)).r>.12 or paths.get_pixelv(uv+Vector2i(0,3)).r>.12 or paths.get_pixelv(uv-Vector2i(0,3)).r>.12: continue
			var width := 62. if _silhouettes.has(i) else (79. if i==7 else 39.)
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
			group.set_meta(&"belt",i)
			_range(group,i)
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(group)
			if _silhouettes.has(i):
				var far := MultiMeshInstance3D.new()
				far.multimesh = MultiMesh.new()
				far.multimesh.transform_format = MultiMesh.TRANSFORM_3D
				far.multimesh.instance_count = batch.instance_count
				for j in batch.instance_count:
					far.multimesh.set_instance_transform(j,cells[cell][j])
				far.multimesh.mesh = _silhouettes[i]
				far.multimesh.custom_aabb = batch.get_aabb()
				far.set_meta(&"belt",i)
				far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_range(far,i)
				add_child(far)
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
		if absf(root.z)>112 or root.y-valley.waterline(root.z)<.07 or root.y-valley.waterline(root.z)>.71 or valley.cultivated(root,.3):
			continue
		if valley.water_distance(root) > 1.97 or sin(root.z*1.29+root.x*.47)<.38:
			continue
		if _rng.randf() < (.28 if absf(root.z)>16. else .56):
			_put(kind,root,_rng.randf_range(.66,1.24))



func _highlands() -> void:
	var base := _meshes.size()
	for j in 3:
		var pine := Shapes.new()
		var h := 6.7+1.3*j
		pine.rod(Vector3.DOWN*.49,Vector3.UP*h,.24,BRANCH,.14,5)
		var needles := Shapes.new()
		needles.rod(Vector3.DOWN*.59,Vector3.UP*h,.24,BRANCH,.17,7)
		for k in 6:
			var origin := Vector3.UP*(1.42+k*h*.139)
			var size := (1.-k*.121)*(1.91-.19*j)
			var tint := Color("204644").lerp(Color("68935a"),.1*j+.064*k)
			for l in 9:
				var axis := Vector3.RIGHT.rotated(Vector3.UP,l*TAU/9.+k*1.32)
				var next := axis.rotated(Vector3.UP,TAU/9.)
				var tip := origin+axis*size*(1.+.19*cos(l*2.6+k))
				var edge := origin+next*size*(1.+.19*cos(((l+1)%9)*2.6+k))
				var peak := origin+Vector3.UP*h*.29
				pine.triangle(tip,edge,peak,tint.lightened(.024*(l%4)))
				pine.triangle(tip,origin-Vector3.UP*.26,edge,tint.darkened(.31))
				var fork := origin+Vector3.UP*(.29+.079*k)
				var outer := tip+Vector3.UP*(.24*cos(l*4.+j)-.18)
				var side := axis.cross(Vector3.UP)*size*.23
				var bough := outer.lerp(fork,.36)+Vector3.UP*.29
				var hue := tint.lightened(.035*(l%4))
				needles.triangle(origin,outer-side,peak,tint.darkened(.19))
				needles.triangle(peak,outer-side,edge,hue)
				needles.triangle(outer-side,bough,outer+side,hue.lightened(.06))
				for m in 3:
					var start := fork.lerp(bough,(m+1)*.28)
					var end := start+axis*size*.41-Vector3.UP*(.21+.09*sin(m+l))
					var fin := side*(1.-m*.14)
					needles.triangle(start-fin,end+fin*.46,start+Vector3.UP*.18,hue)
					needles.triangle(start+fin,end-fin*.52,start+Vector3.UP*.18,tint.darkened(.14))
		_silhouettes[_meshes.size()] = pine.finish()
		_register(needles.finish(Surfaces.paint(Surfaces.Kind.PINE)))
	var outer := land.get_node("OuterHills") as MeshInstance3D
	var used: Dictionary[Vector2i,bool] = {}
	for mesh: Mesh in [outer.mesh,valley.terrain.mesh]:
		var faces := mesh.get_faces()
		for j in range(0,faces.size(),21 if mesh==outer.mesh else 9):
			var a := faces[j]
			if a.y<1.2 or (mesh!=outer.mesh and absf(a.x)<109. and absf(a.z)<141.):
				continue
			var u := faces[j+1]-a
			var v := faces[j+2]-a
			var n := u.cross(v)
			if absf(n.normalized().y)<.77:
				continue
			for k in mini(5,floori(absf(n.y)*.19+_rng.randf())):
				var s := _rng.randf()
				var t := _rng.randf()
				var p := a+u*s+v*t if s+t<1. else a+u*(1.-s)+v*(1.-t)
				var ridge := sin(.041*p.x+.063*p.z)+.7*cos(.105*p.x-.023*p.z)+sin(p.y*.29)
				if p.y<.94 or valley.cultivated(p,1.) or valley.stone_at(p,1.8) or p.y>113. or p.z>305.:
					continue
				if Villages.inside(Vector2(p.x,p.z),1.): continue
				var cell := Vector2i(floori(p.x/5.),floori(p.z/5.))
				if used.has(cell):
					continue
				if ridge>.42 and p.y>5. and p.y<86. and n.normalized().abs().y>.83:
					used[cell] = true
					_put(base+_rng.randi_range(0,2),p,_rng.randf_range(.57,1.22),_rng.randf_range(.82,1.17))
				elif ridge< -1.13 and p.y>14.:
					used[cell] = true
					_put(7,p-Vector3.UP*.4,_rng.randf_range(.78,2.13))
				elif ridge>-.34 and p.y<44.:
					_put(9,p,_rng.randf_range(.79,1.48))
