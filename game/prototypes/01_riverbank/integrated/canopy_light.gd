extends Node3D

var paint := ShaderMaterial.new()


func _ready() -> void:
	paint.shader = preload("canopy_light.gdshader")


func below(tree: Node3D) -> void:
	var crown := tree.get_node("LowerCrown") as Node3D
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 12:
		var angle := j*2.4+tree.position.z
		var base := Vector3(cos(angle),.0,sin(angle))*(.68+.51*sin(j*3.97))
		mesh.set_color(Color(.5+.5*cos(angle),.5+.48*sin(angle*4.3),0))
		for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
			mesh.set_uv(uv)
			mesh.add_vertex(base)
	var shafts := MeshInstance3D.new()
	shafts.mesh = mesh.commit()
	shafts.material_override = paint
	shafts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shafts)
	shafts.global_position = crown.global_position
	shafts.visibility_range_end = 28.
	shafts.extra_cull_margin = 13.


func light(axis: Vector3,time: float,cover: float,dew: float,dusk: float) -> void:
	if not visible: return
	paint.set_shader_parameter("sun_axis",axis)
	paint.set_shader_parameter("clock",time)
	paint.set_shader_parameter("strength",smoothstep(.12,.46,axis.y)*(.17+.19*dew)*(1.-cover)*(1.-cover))
	paint.set_shader_parameter("hue",Color("ffe9b4").lerp(Color("ff9964"),dusk))
