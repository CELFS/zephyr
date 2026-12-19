extends RefCounted

enum Kind { BARK, CANOPY, COAT, TIMBER, LIME, TILE, PINE, STONE, WEAVE, PORTRAIT }
static var _paints: Dictionary[int,ShaderMaterial] = {}


static func paint(kind: Kind) -> ShaderMaterial:
	if not _paints.has(kind):
		var mat := ShaderMaterial.new()
		mat.shader = preload("surface.gdshader")
		mat.set_shader_parameter("grain",preload("grain.tres"))
		mat.set_shader_parameter("finish_kind",kind)
		_paints[kind] = mat
	return _paints[kind]
