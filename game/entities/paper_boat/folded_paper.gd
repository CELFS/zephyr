extends MeshInstance3D

const PAPER := Color("fff6d9")
const FOLD := Color("c99758")
const INSIDE := Color("ecd193")


func _ready() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := ShaderMaterial.new()
	material.shader = preload("res://entities/paper_boat/paper.gdshader")
	surface.set_material(material)
	for side: int in [-1, 1]:
		var rim := Vector3(0.26 * side, 0.14, 0.0)
		var seam := Vector3(0.14 * side, -0.07, 0.0)
		var ridge := Vector3(0.0, 0.51, 0.0)
		var foot := Vector3(0.115 * side, 0.085, 0.0)
		for end: int in [-1, 1]:
			var tip := Vector3(0.0, 0.34, end * 0.72)
			var keel := Vector3(0.0, -0.07, end * 0.37)
			var crease := Vector3(0.0, 0.085, end * 0.41)
			# A rolled lip along the open side catches the light above the wet fold.
			var lip := Vector3(.005*side,.003,0)
			var hem := rim.lerp(seam,.067)+lip
			var point := tip.lerp(seam,.03)+lip
			_fold(surface, rim+lip, hem, point, FOLD)
			_fold(surface, rim+lip, point, tip+lip, PAPER)
			_fold(surface, rim, rim+lip, tip+lip, INSIDE)
			_fold(surface, rim, tip+lip, tip, INSIDE)
			_fold(surface, seam, rim, tip, PAPER)
			_fold(surface, seam, tip, keel, INSIDE)
			_fold(surface, seam, keel, Vector3(0, -0.07, 0), FOLD)
			_fold(surface, ridge, foot, crease, PAPER if end > 0 else INSIDE)
			_fold(surface, foot, crease, rim, FOLD)
			_fold(surface, rim, crease, tip, INSIDE)
	surface.generate_normals()
	mesh = surface.commit()


func _fold(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	surface.set_color(color)
	surface.set_smooth_group(-1)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
