extends Node3D

const Arbor := preload("arbor.gd")
const Climate := preload("res://systems/wind/air_mass.gd")
# Share the climate grid across snow cover, woodlands, water margins and coastal terraces.
var _powder := Image.create(Climate.WIDTH,Climate.ROWS,false,Image.FORMAT_RGBA8)
var _cover := ImageTexture.new()
var _last_snow := -100.
var _banks: Array[MultiMeshInstance3D] = []
var _stones: Array[MultiMesh] = []
var _stone_meshes: Array[Mesh] = []
var _sprays: Array[MeshInstance3D] = []
var _spray_meshes: Array[ArrayMesh] = []
var _spray_tints: Array[int] = []
var _blooms: Array[MultiMesh] = []
var _crowns: Array[MeshInstance3D] = []
var _crown_meshes: Array[ArrayMesh] = []
var _tints := PackedInt32Array()
var _stems: Array[MeshInstance3D] = []
var leaf_paint := ShaderMaterial.new()
const Surfaces := preload("surfaces.gd")
const Daylight := preload("daylight.gd")
const Shapes := preload("shapes.gd")
const FOLIAGE := preload("foliage.gdshader")
const Valley := preload("../flight/valley.gd")
const Wind := preload("res://systems/wind/wind_system.gd")

@onready var valley: Valley = $"../Riverbank"
@onready var field: Wind = $"../WindSystem"
const Meadow := preload("../grass/meadow.gd")
@onready var meadow: Meadow = $"../Meadow"
const River := preload("../water/riverbank_water.gd")
@onready var river: River = $"../WaterSystem"
var hills := ShaderMaterial.new()
var shafts := preload("canopy_light.gd").new()
var foliage := ShaderMaterial.new()
var fabric := ShaderMaterial.new()
var dusk := 0.0
var _sky := ShaderMaterial.new()
var _cloud_travel := Vector2.ZERO
var _sky_time := -1.
var _last_wetness := -1.
@onready var environment: Environment = (valley.get_node("WorldEnvironment") as WorldEnvironment).environment
@onready var daylight: Daylight = $"../Daylight"
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 403
	_sky.shader = preload("valley_sky.gdshader")
	_sky.set_shader_parameter("humidity",preload("grain.tres"))
	environment.sky = Sky.new()
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = .98
	environment.tonemap_white = 4.7
	environment.fog_enabled = true
	environment.fog_density = .00151
	environment.fog_sun_scatter = .19
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.087
	environment.adjustment_saturation = 1.014
	environment.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	environment.sky.radiance_size = Sky.RADIANCE_SIZE_64
	environment.sky.sky_material = _sky
	hills.shader = preload("hills.gdshader")
	hills.set_shader_parameter("sward",preload("sward.png"))
	hills.set_shader_parameter("grain",preload("grain.tres"))
	_cover = ImageTexture.create_from_image(_powder)
	hills.set_shader_parameter("powder",_cover)
	valley.terrain.material_override = hills
	_shadow_relief()
	_river_slopes()
	daylight.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	daylight.sun.directional_shadow_split_1 = .26
	daylight.sun.directional_shadow_max_distance = 64.
	Valley.Country.horizon(self,valley.perimeter(),hills)
	foliage.shader = FOLIAGE
	fabric.shader = FOLIAGE
	fabric.set_shader_parameter("fabric", true)
	leaf_paint.shader = preload("leaf_spray.gdshader")
	leaf_paint.set_shader_parameter("branch",Arbor.texture())
	leaf_paint.set_shader_parameter("grain",preload("grain.tres"))
	add_child(shafts)
	_canopies()
	_borders()


func _process(_delta: float) -> void:
	var time := (daylight.day-1)*24.+daylight.hour
	var wind := field.climate.flow(field.player.position)+field.breeze
	if _sky_time>=.0 and time>=_sky_time:
		_cloud_travel += Vector2(wind.x,wind.z)*(time-_sky_time)*daylight.day_seconds/96.
	else:
		_cloud_travel = Vector2.ZERO
	_sky_time = time
	var camera := get_viewport().get_camera_3d()
	var eye := camera.global_position if camera else field.player.position
	var advection := _cloud_travel*4.
	var drift := Vector2(eye.x,eye.z)-advection
	_sky.set_shader_parameter("upper_travel",Vector2(eye.x,eye.z)-advection.rotated(.31)*1.31)
	_sky.set_shader_parameter("evolution",time*.004)
	_sky.set_shader_parameter("travel",drift)
	var height := field.climate.altitude(eye)
	_sky.set_shader_parameter("altitude",height)
	_sky.set_shader_parameter("stars_frame",daylight.stars)
	_sky.set_shader_parameter("moon_axis",daylight.lunar_axis)
	_sky.set_shader_parameter("phase",daylight.phase)
	hills.set_shader_parameter("advection",advection)
	hills.set_shader_parameter("cloud_cover",field.climate.cover)
	river._material.set_shader_parameter("advection",advection)
	river._material.set_shader_parameter("cloud_cover",field.climate.cover)
	dusk = daylight.dusk
	var night := daylight.night
	var sky := field.climate
	if not is_equal_approx(_last_snow,sky.clock):
		_last_snow = sky.clock
		for i in sky.SIZE:
			var cell := sky.terrain[i]
			_powder.set_pixel(i%sky.WIDTH,floori(float(i)/sky.WIDTH),Color(sky.snow[i],cell.z,cell.y,cell.w))
		_cover.update(_powder)
		for paint: ShaderMaterial in [hills,leaf_paint,foliage,meadow._material,Surfaces.paint(Surfaces.Kind.CANOPY),Surfaces.paint(Surfaces.Kind.PINE),Surfaces.paint(Surfaces.Kind.TILE),Surfaces.paint(Surfaces.Kind.TILE,true),Surfaces.paint(Surfaces.Kind.VERGE),Surfaces.paint(Surfaces.Kind.LILY)]:
			paint.set_shader_parameter("seasons",sky.season)
		meadow._material.set_shader_parameter("powder",_cover)
	var nearby := field.breeze+field.climate.flow(field.player.position)*.18
	leaf_paint.set_shader_parameter("elapsed",field.elapsed)
	leaf_paint.set_shader_parameter("cloud_cover",sky.cover)
	leaf_paint.set_shader_parameter("advection",advection)
	leaf_paint.set_shader_parameter("breeze",nearby)
	leaf_paint.set_shader_parameter("eye",field.player.position)
	leaf_paint.set_shader_parameter("eye_wind",field.sample_at(field.player.position,false))
	leaf_paint.set_shader_parameter("dusk",dusk)
	river.set_night(night)
	var sun_dir := daylight.solar_axis
	var sky_light := maxf(.0,sun_dir.y)*(1.-sky.cover*.74)
	var wetness := clampf(sky.shower+sky.mist*.41,.0,1.)
	hills.set_shader_parameter("wind_time",field.elapsed)
	if absf(_last_wetness-wetness)>.005:
		_last_wetness = wetness
		hills.set_shader_parameter("wetness",wetness)
		for mapped in [false,true]:
			Surfaces.paint(Surfaces.Kind.TIMBER,mapped).set_shader_parameter("wetness",wetness)
			Surfaces.paint(Surfaces.Kind.TILE,mapped).set_shader_parameter("wetness",wetness)
		Surfaces.paint(Surfaces.Kind.LIME).set_shader_parameter("wetness",wetness)
	hills.set_shader_parameter("sun_ray",sun_dir)
	leaf_paint.set_shader_parameter("sun_ray",sun_dir)
	foliage.set_shader_parameter("sun_ray",sun_dir)
	fabric.set_shader_parameter("sun_ray",sun_dir*(1.-sky.cover*.78))
	river._material.set_shader_parameter("sun_ray",sun_dir)
	river._material.set_shader_parameter("moon_ray",daylight.lunar_axis)
	river._material.set_shader_parameter("moonlight",(.5+.5*cos(daylight.phase))*night*(1.-sky.cover))
	river._material.set_shader_parameter("sunset",daylight.twilight)
	river._material.set_shader_parameter("sky_light",sky_light)
	meadow._material.set_shader_parameter("sun_ray",sun_dir)
	meadow._material.set_shader_parameter("cloud_shadow",sky.cover)
	var morning := daylight.hour+1.45*(sky.season.y-sky.season.w)
	var dew := smoothstep(5.62,6.47,morning)*(1.-smoothstep(7.18,9.28,morning))
	meadow.morning(dew)
	shafts.light(sun_dir,field.elapsed,sky.cover,dew,daylight.twilight)
	leaf_paint.set_shader_parameter("moisture",maxf(wetness,dew*.58)*(1.-sky.season.w))
	var low := 1.-smoothstep(5.,33.,height)
	var haze := .00091+.00062*low+.00164*dew*low+.00069*low*sky_light
	environment.fog_sun_scatter = (.15+.21*dew+.19*daylight.twilight)*(1.-sky.cover)*(1.-night)
	var inside := smoothstep(Climate.CLOUD_BASE,Climate.CLOUD_BASE+8.,height)*(1.-smoothstep(Climate.CLOUD_TOP-8.,Climate.CLOUD_TOP,height))
	# Mist settles near the floodplain before the sun clears the valley.
	var mist_layer := dew*low*(1.-sky.cover*.56)
	environment.fog_height = 2.4+mist_layer*4.
	environment.fog_height_density = .058*mist_layer
	environment.fog_density = haze+(.0036+.017*inside)*sky.mist+.00135*sky.shower
	_sky.set_shader_parameter("overcast",field.climate.cover)
	var amber := daylight.twilight
	_sky.set_shader_parameter("axis", daylight.solar_axis)
	_sky.set_shader_parameter("night", night)
	_sky.set_shader_parameter("amber", amber)
	environment.fog_light_color = Color("83acbf").lerp(Color("f39b79"), amber).lerp(Color("28375b"), night)
	environment.ambient_light_color = Color("b5d6ec").lerp(Color("ffdbab"),sky.season.z*.46).lerp(Color("bfd4ff"),sky.season.w*.81).lerp(Color("f7bac2"), amber).lerp(Color("849fc6"), night)
	environment.ambient_light_energy = .251-night*.045+sky.cover*.092+.025*sky_light
	environment.tonemap_exposure = .972+.086*daylight.twilight+.042*night
	for mat: ShaderMaterial in [foliage, fabric]:
		mat.set_shader_parameter("elapsed", field.elapsed)
		mat.set_shader_parameter("breeze", nearby)
		mat.set_shader_parameter("source_count", field.count)
		mat.set_shader_parameter("swirl_count", field.swirl_count)
		if field.count:
			mat.set_shader_parameter("regions", field.regions)
			mat.set_shader_parameter("flows", field.flows)


func reflect_rings(amount: float) -> void:
	_sky.set_shader_parameter("echo",amount)


# Sample existing ground vertices for the sun. Keep the complete mesh for flight,
# contacts, planting and grazing angles along the water.
func _shadow_relief() -> void:
	var columns := valley._profile().size()+1
	var rows := valley._rows().size()
	var source: PackedVector3Array = valley.terrain.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := ceili((columns-1)/3.)+1
	var height := ceili((rows-1)/3.)+1
	for bank in 2:
		for y in height:
			var start := (bank*rows+mini(y*3,rows-1))*columns
			for x in width:
				mesh.add_vertex(source[start+mini(x*3,columns-1)]-Vector3.UP*.064)
				if x==0 or y==0: continue
				var n := (bank*height+y)*width+x
				var a := n-width-1
				for index: int in [a,n-width,n,a,n,n-1]: mesh.add_index(index)
	var relief := MeshInstance3D.new()
	relief.mesh = mesh.commit()
	relief.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	relief.material_override = mat
	valley.terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(relief)


# Keep one continuous surface for planting and collision. Draw adjoining strips
# with identical boundary vertices and normals so the camera can cull each bank.
func _river_slopes() -> void:
	if not valley.braided: return
	var rows := valley._rows().size()
	var cols := valley._profile().size()+1
	var source := valley.terrain.mesh.surface_get_arrays(0)
	var triangles: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	var per_row := (cols-1)*6
	var patterns: Dictionary[Vector2i,PackedInt32Array] = {}
	for bank in 2:
		for row in range(0,rows-1,56):
			var count := mini(rows-1-row,56)
			var first := (row+bank*rows)*cols
			var end := first+(count+1)*cols
			var block := []
			block.resize(Mesh.ARRAY_MAX)
			for key: int in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV2]:
				block[key] = source[key].slice(first,end)
			var pattern := Vector2i(bank,count)
			if not patterns.has(pattern):
				var from := (bank*(rows-1)+row)*per_row
				var indices := triangles.slice(from,from+count*per_row)
				for j in indices.size(): indices[j] -= first
				patterns[pattern] = indices
			block[Mesh.ARRAY_INDEX] = patterns[pattern]
			var section := ArrayMesh.new()
			section.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,block)
			var strip := MeshInstance3D.new()
			strip.mesh = section
			strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			strip.material_override = hills
			add_child(strip)
	valley.terrain.hide()


# Keep the same branch tips and colour patches when changing graphics profiles.
static func _lobe(leaves: Shapes,root: Vector3,tuft: Vector3,step: Vector3,dye: Color,i: int,lobe: int,sides: int) -> void:
	var peak := root+Vector3.UP*tuft.y+step*.18
	var bottom := root-Vector3.UP*tuft.y*.68
	var a := root+Vector3.RIGHT.rotated(Vector3.UP,lobe)*tuft*.78
	for k in sides:
		var angle := (k+1)*TAU/sides
		var axis := Vector3.RIGHT.rotated(Vector3.UP,angle+lobe)
		var b := root+axis*tuft*.78+Vector3.UP*.106*sin(angle*3.)
		leaves.triangle(peak,b,a,dye.lightened(.04*sin(i+k)))
		leaves.triangle(bottom,a,b,dye.darkened(.24))
		a = b


func _canopies() -> void:
	var twigs := RandomNumberGenerator.new()
	twigs.seed = 520
	var sparse := RandomNumberGenerator.new()
	sparse.seed = twigs.seed
	for shade: Color in [Color("163e32"), Color("365e34"), Color("648937"), Color("ca7332")]:
		var leaves := Shapes.new()
		var outline_leaves := Shapes.new()
		for i in 27:
			var t := float(i) / 27.0
			var point := Vector3(sqrt(t) * 2.16, 1.45 - 2.5 * t + rng.randf_range(-0.45, 0.45), 0).rotated(Vector3.UP, i * 2.4)
			var size := rng.randf_range(0.68, 1.24)
			var paint := shade.darkened(t * 0.29).lightened(rng.randf() * 0.068)
			var lean := Vector3(.37*sin(i*1.74),.26*sin(i*2.78),.21*cos(i*3.71))
			point += lean
			var tuft := Vector3(.94,.42+.14*cos(i),.78)*size
			for lobe in 3:
				var step := Vector3.RIGHT.rotated(Vector3.UP,i+lobe*2.12)
				var root := point+step*size*.43-Vector3.UP*(lobe-.6)*.18
				var dye := paint.darkened(.064*lobe)
				_lobe(leaves,root,tuft,step,dye,i,lobe,8)
				_lobe(outline_leaves,root,tuft*Vector3(1.1,1.,1.1),step,dye,i,lobe,4)
		_spray_meshes.append(Arbor.crown(shade,twigs,leaf_paint))
		_spray_meshes.append(Arbor.crown(shade,sparse,leaf_paint,true))
		var paint_leaf := Surfaces.paint(Surfaces.Kind.CANOPY)
		_crown_meshes.append(leaves.finish(paint_leaf))
		_crown_meshes.append(outline_leaves.finish(paint_leaf))
	var bark := Shapes.new()
	for foot: Vector3 in [Vector3(-.96,-.19,-.49),Vector3(.58,-.23,-.77),Vector3(.76,-.11,.39),Vector3(-.21,-.16,1.08)]:
		bark.rod(Vector3.UP*.86,foot,.31,Color("53372b"),.21,7)
	for bend: Vector3 in [Vector3(-.97,3.16,.13),Vector3(.69,3.91,-.64),Vector3(.26,3.44,.83)]:
		var axis := bend.slide(Vector3.UP)
		var fork := bend+axis*.54+Vector3.UP*.77
		bark.bough([Vector3.UP*(bend.y-.99),bend,fork,fork+axis*.73+Vector3.UP*.39],[.238,.172,.116,.033],Color("603d2c"))
		bark.rod(fork,fork+axis.rotated(Vector3.UP,1.44)*.75+Vector3.UP*1.01,.09,Color("654430"),.17,6)
	for j in 9:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, j*TAU/9.0)
		var next := axis.rotated(Vector3.UP, TAU/9.0)
		var paint := Color("58372a").lightened(.036 * (j % 3))
		bark.quad(axis*.5,axis*.199+Vector3.UP*4.8,next*.199+Vector3.UP*4.8,next*.5,paint)
	for k in 32:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,k*2.4)
		var right := axis.cross(Vector3.UP)
		var h := .19+fmod(k*1.77,3.2)
		var root := axis*(.51-h*.064)+Vector3.UP*h
		var cut := root+Vector3.UP*(.49+.29*sin(k))+right*.049-axis*.034
		bark.triangle(root,cut,root+right*.066,Color("372721") if k%3 else Color("925b3a"))
	var frame := bark.finish(Surfaces.paint(Surfaces.Kind.BARK))
	# Retain a shared trunk silhouette beyond the reach of the full bark and roots.
	var far := Shapes.new()
	far.rod(Vector3.DOWN*.24,Vector3.UP*4.86,.46,Color("543b2e"),.38,5)
	for j in 3:
		var direction := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/3.)
		far.rod(Vector3.UP*2.43,Vector3.UP*4.61+direction*1.22,.18,Color("57402c"),.29,3)
	var outline := far.finish()
	var trees := valley.get_node("Vegetation").get_children()
	trees.append($"../Plants/NearTree")
	Arbor.overhang($"../Plants/NearTree",leaf_paint,Surfaces.paint(Surfaces.Kind.BARK))
	for tree in trees:
		if tree.position.length_squared()<6400. and (tree==daylight.tree or valley.water_distance(tree.global_position)<4.): shafts.below(tree)
		(tree.get_node("Trunk") as MeshInstance3D).hide()
		(tree.get_node("Branch") as MeshInstance3D).hide()
		var branches := MeshInstance3D.new()
		branches.visibility_range_end = 92.
		branches.mesh = frame
		tree.add_child(branches)
		var stem := MeshInstance3D.new()
		stem.mesh = outline
		stem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stem.visibility_range_begin = 88.
		stem.visibility_range_end = 275.
		tree.add_child(stem)
		_stems.append(stem)
		var autumn := rng.randf() < 0.14
		var level := 0
		for name_part: String in ["LowerCrown", "Crown", "UpperCrown"]:
			var crown := tree.get_node(name_part) as MeshInstance3D
			crown.material_override = null
			crown.visibility_range_end = 275.
			var tint := 3 if autumn and level > 0 else level
			crown.mesh = _crown_meshes[tint*2]
			_tints.append(tint)
			_crowns.append(crown)
			if tree != daylight.tree:
				crown.scale *= Vector3(1.0+.24*sin(tree.position.x+level),1.0+.31*cos(tree.position.z),1.0+.18*sin(tree.position.z+level))
			if tree.position.length_squared() < 10000.0:
				# Close passes see through the branches. Only distant trees need a solid core.
				crown.visibility_range_begin = 23.
				crown.visibility_range_begin_margin = 2.
				var details := MeshInstance3D.new()
				details.mesh = _spray_meshes[tint*2]
				_spray_tints.append(tint)
				_sprays.append(details)
				details.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tree.position.length_squared()<550. else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				details.visibility_range_end = 54.
				details.visibility_range_end_margin = 4.
				crown.add_child(details)
			crown.rotation.y = rng.randf() * TAU
			level += 1


func canopy_distance(detail: float,forest: float,simple := false) -> void:
	leaf_paint.set_shader_parameter("simple",simple)
	Surfaces.paint(Surfaces.Kind.CANOPY).set_shader_parameter("simple_canopy",simple)
	for batch in _stones: batch.mesh = _stone_meshes[int(simple)]
	for batch in _blooms:
		batch.visible_instance_count = ceili(batch.instance_count*.58) if simple else -1
	for patch in _banks: patch.visibility_range_end = detail+24.
	for i in _crowns.size():
		_crowns[i].mesh = _crown_meshes[_tints[i]*2+int(simple)]
		_crowns[i].visibility_range_end = minf(275.,forest)
	for stem in _stems: stem.visibility_range_end = minf(275.,forest)
	# Keep the leaf sprays overlapping the solid crown during the handover.
	for i in _sprays.size():
		_sprays[i].mesh = _spray_meshes[_spray_tints[i]*2+int(simple)]
		_sprays[i].visibility_range_end = clampf(detail+9.,31.,54.)


func _borders() -> void:
	var meshes: Array[ArrayMesh] = []
	for color: Color in [Color("f6cf6c"), Color("fffced"), Color("fff2dc"), Color("b7afd4")]:
		var flower := Shapes.new()
		var kind := meshes.size()
		var tip := Vector3(.082,.5+.09*sin(kind*2.4),.035)
		for k in 4:
			var p := tip*(.14+.111*k)
			var blade := Vector3(.14,.09,0).rotated(Vector3.UP,k*2.4)
			var side := blade.cross(Vector3.UP)*.22
			flower.quad(p,p+blade*.42+side,p+blade,p+blade*.55-side,Color("61933e"))
		flower.rod(Vector3.ZERO,tip,.009,Color("618336"),.54,3)
		var petals := 9 if kind in [1,2] else 5
		var tilt := Basis(Vector3.FORWARD,.31+.2*cos(kind))
		for i in petals:
			var ray := tilt*Basis(Vector3.UP,-i*TAU/petals)
			var edge := ray.z*(.023 if petals==9 else .035)
			var end := tip+ray.x*(.088+.009*sin(i*8.))+ray.y*(.012+.016*cos(i*3.+kind))
			var mid := tip.lerp(end,.68)+ray.y*.01
			flower.quad(tip,mid-edge,end,mid+edge,color.darkened(.06*(i%2)))
			var next := tilt*Vector3.RIGHT.rotated(Vector3.UP,-(i+1)*TAU/petals)
			flower.triangle(tip+ray.y*.029,tip+ray.x*.029,tip+next*.029,Color("efa929") if i%2 else Color("ffc94b"))
		meshes.append(flower.finish(foliage))
	var rush := Shapes.new()
	for i in 11:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var wide := axis.cross(Vector3.UP) * 0.031
		var root := axis * 0.07
		var tip := axis * 0.39 + Vector3.UP * rng.randf_range(0.38, 1.2)
		var joint := root.lerp(tip,.59)-axis*.143+Vector3.UP*.082
		var shade := Color("476d37").lightened(i*.021)
		var ridge := joint-axis*.014
		for side: int in [-1,1]:
			var lip := wide*side
			var half := shade.darkened(.13 if side<0 else .0)
			rush.quad(root,root+lip,joint+lip*.67,ridge,half.darkened(.21))
			rush.triangle(ridge,joint+lip*.67,tip,half)
	rush.rod(Vector3.ZERO, Vector3.UP, 0.015, Color("79913e"))
	rush.rod(Vector3.UP * 0.85, Vector3.UP * 1.09, 0.047, Color("954d28"))
	meshes.append(rush.finish(foliage))
	var rock := Shapes.new()
	_river_rock(rock,9)
	rock.clump(Vector3(.28,.006,.18),Vector3(.205,.139,.15),Color("858073"),1.73)
	rock.clump(Vector3(-.24,-.032,.22),Vector3(.136,.102,.115),Color("9e927a"),.51)
	var granite := Surfaces.paint(Surfaces.Kind.STONE).duplicate() as ShaderMaterial
	granite.set_shader_parameter("river_stone",true)
	var stone_kind := meshes.size()
	var cobble := Shapes.new()
	_river_rock(cobble,6)
	_stone_meshes.assign([rock.finish(granite),cobble.finish(granite)])
	meshes.append(_stone_meshes[0])
	var groups: Dictionary[Vector3i,Array] = {}
	var cottage := valley.get_node("Cottage") as Node3D
	var faces := valley.terrain.mesh.get_faces()
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var u := faces[i + 1] - a
		var v := faces[i + 2] - a
		if absf(a.z) > 75 or absf(a.x) > 66:
			continue
		var shore := valley.water_distance(a) < 1.3
		var density := 3.8 if shore else .91
		if Vector2(a.x, a.z).distance_to(Valley.KITE_HILL) < 19.0:
			density = 5.2
		for j in floori(u.cross(v).length()*.5*density+rng.randf()):
			var s := rng.randf()
			var t := rng.randf()
			var root := a + u * s + v * t if s + t < 1 else a + u * (1 - s) + v * (1 - t)
			if root.distance_squared_to(Vector3(-6.1,1.,1.35))<1.8 or root.y < valley.waterline(root.z)+.028 or valley.cultivated(root,.46) or valley.stone_at(root,.28):
				continue
			var noise := sin(root.x * 0.72 + sin(root.z)) + cos(root.z * 0.49 - root.x * 0.35)
			var kind := 4 if noise > 0.18 else stone_kind
			if not shore:
				var hillside := Vector2(root.x, root.z).distance_to(Valley.KITE_HILL)
				if hillside < 19.0:
					noise += 1.28 * (1.0 - smoothstep(7.0, 19.0, hillside))
				if noise < 0.77 or root.distance_squared_to(cottage.position) < 19:
					continue
				kind = posmod(floori(root.z * 0.21 + sin(root.x * 0.8) * 0.65 + rng.randf() * 0.6), 4)
			var size := rng.randf_range(.38,.86)
			if kind == stone_kind:
				size *= rng.randf_range(.69,1.95)
			elif kind<4:
				# Keep the low ground cover below the flowers with detachable petals.
				size *= .79
			var pose := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
			if kind==stone_kind:
				pose = pose.scaled(Vector3(1.+.26*cos(root.z*3.7),.81+.19*sin(root.x*5.1),1.+.19*sin(root.z*4.7)))
			# Give each stretch of river its own bounds for frustum and distance culling.
			var cell := Vector3i(floori(root.x/22.),floori(root.z/22.),kind)
			if not groups.has(cell): groups[cell] = []
			groups[cell].append(Transform3D(pose, root - Vector3.UP * 0.035))
	# Interleave ornamental flowers within each cell, independent of terrain traversal.
	var mix_rng := RandomNumberGenerator.new()
	mix_rng.seed = 7521
	for i in groups:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = meshes[i.z]
		if i.z<4:
			_blooms.append(batch)
			var poses: Array = groups[i]
			for j in range(poses.size()-1,0,-1):
				var k := mix_rng.randi_range(0,j)
				var swap: Transform3D = poses[j]
				poses[j] = poses[k]
				poses[k] = swap
		if i.z==stone_kind:
			batch.use_custom_data = true
			_stones.append(batch)
		batch.instance_count = groups[i].size()
		for j in batch.instance_count:
			var pose: Transform3D = groups[i][j]
			batch.set_instance_transform(j,pose)
			if batch.use_custom_data:
				batch.set_instance_custom_data(j,Color(valley.waterline(pose.origin.z),.5+.5*sin(pose.origin.dot(Vector3(2.1,0,4.7))),0.))
		var patch := MultiMeshInstance3D.new()
		patch.multimesh = batch
		patch.visibility_range_end = 84.
		patch.visibility_range_end_margin = 4.
		patch.extra_cull_margin = 1.2
		_banks.append(patch)
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(patch)


func _river_rock(rock: Shapes,sides: int) -> void:
	var foot := PackedVector3Array()
	var lip := PackedVector3Array()
	var cap := PackedVector3Array()
	for i in sides:
		var angle := i*TAU/sides
		var rim := Vector3(.43*cos(angle),0.,.31*sin(angle))*(.94+.1*cos(3.*angle+.45))
		foot.append(rim*.83-Vector3.UP*.18)
		lip.append(rim+Vector3.UP*(.059+.044*sin(angle*2.+1.)))
		cap.append(rim*(.62+.16*cos(angle+.51))+Vector3(.05,.215-.13*rim.x+.022*sin(angle*3.),-.038))
	for i in sides:
		var j := (i+1)%sides
		var face := Color("898574").darkened(.08*absf(sin(i*2.3)))
		rock.quad(foot[i],foot[j],lip[j],lip[i],face.darkened(.19))
		rock.quad(lip[i],lip[j],cap[j],cap[i],face)
		rock.triangle(Vector3(.05,.246,-.038),cap[i],cap[j],face.lightened(.08))
		rock.triangle(Vector3.DOWN*.21,foot[j],foot[i],face.darkened(.32))
