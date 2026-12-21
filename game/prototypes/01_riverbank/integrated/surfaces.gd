extends RefCounted

enum Kind { BARK, CANOPY, COAT, TIMBER, LIME, TILE, PINE, STONE, WEAVE, PORTRAIT, VERGE, LILY }
static var _paints: Dictionary[int,ShaderMaterial] = {}


static func paint(kind: Kind, mapped := false) -> ShaderMaterial:
	var key := kind+Kind.size() if mapped else kind
	if not _paints.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("surface.gdshader")
		mat.set_shader_parameter("grain",preload("grain.tres"))
		if kind in [Kind.LIME,Kind.TILE,Kind.TIMBER]:
			mat.set_shader_parameter("finishes",preload("finishes.png"))
		if kind in [Kind.TIMBER,Kind.TILE]:
			var relief := preload("oak_relief.png") if kind==Kind.TIMBER else preload("slate_relief.png")
			mat.set_shader_parameter("relief",relief)
			mat.set_shader_parameter("grain_uv",mapped)
		mat.set_shader_parameter("finish_kind",kind)
		_paints[key] = mat
	return _paints[key]
