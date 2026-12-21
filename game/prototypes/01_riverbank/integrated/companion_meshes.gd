extends RefCounted

const Shapes := preload("shapes.gd")
const Parts := preload("companions.glb")
static var _parts: Dictionary[StringName,Mesh] = {}


static func piece(label: StringName) -> Mesh:
	if _parts.is_empty():
		var source := Parts.instantiate()
		for item: MeshInstance3D in source.get_children():
			_parts[item.name] = item.mesh
		source.free()
	return _parts[label]


static func attach(parent: Node3D,label: StringName,at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = piece(label)
	part.position = at
	parent.add_child(part)
	return part


# Bake headwear into the portrait so the existing distance cut also removes it.
static func wear(portrait: Shapes,label: StringName,dye := Color.WHITE) -> void:
	var arrays := piece(label).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in order:
		portrait.surface.set_color(colours[i]*dye)
		portrait.surface.add_vertex(points[i])
