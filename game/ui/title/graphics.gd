extends RefCounted

const Plants := preload("../../prototypes/01_riverbank/lightweight_objects/riverbank_plants.gd")
const Meadow := preload("../../prototypes/01_riverbank/grass/meadow.gd")
const Habitat := preload("../../prototypes/01_riverbank/integrated/habitat.gd")
const Landscape := preload("../../prototypes/01_riverbank/integrated/landscape.gd")
const Rig := preload("../../prototypes/01_riverbank/integrated/resident_rig.gd")
const PROFILES := [
	{"name":"FRONT_ECONOMY","shadow":0.,"grass":.38,"forest":146.,"detail":22.,"people":9.},
	{"name":"FRONT_BALANCED","shadow":34.,"grass":.74,"forest":236.,"detail":39.,"people":14.},
	{"name":"FRONT_HIGH","shadow":64.,"grass":1.,"forest":345.,"detail":60.,"people":19.}
]
const SCALES := [.6,.75,1.]
const SIZES := [Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]


static func apply(scene: Node,quality: int,resolution: int) -> void:
	var profile: Dictionary = PROFILES[quality]
	Rig.detail_distance = profile.people
	var world := scene.get_node("World")
	var land := world.get_node("Landscape") as Landscape
	for mapped in [false,true]:
		for kind in [Landscape.Surfaces.Kind.TIMBER,Landscape.Surfaces.Kind.TILE]:
			Landscape.Surfaces.paint(kind,mapped).set_shader_parameter("relief_range",profile.detail*.78)
	var sun := land.daylight.sun
	sun.shadow_enabled = profile.shadow>0.
	sun.directional_shadow_max_distance = maxf(1.,profile.shadow)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality==2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	scene.get_viewport().scaling_3d_scale = SCALES[resolution]
	(world.get_node("Meadow") as Meadow).set_density(profile.grass,profile.detail,quality==0)
	(world.get_node("Plants") as Plants).set_detail(quality==0)
	scene.get_node("Guide/FieldGuide").memory.flowers.detail(profile.detail)
	land.shafts.visible = quality>0
	land.canopy_distance(profile.detail,profile.forest,quality==0)
	scene.get_node("Guide/FieldGuide").hours.threads.games.islands.detail(profile.detail*3.6)
	scene.get_node("Guide/FieldGuide").memory.life.weather._silk.volume.simple = quality==0
	scene.get_node("Guide/FieldGuide").memory.life.rain_threads.simple = quality==0
	land._sky.set_shader_parameter("simple_clouds",quality==0)
	(world.get_node("Habitat") as Habitat).set_distance(profile.forest,profile.detail)
	land.river._material.set_shader_parameter("simple_water",quality==0)
	land.hills.set_shader_parameter("simple_ground",quality==0)
