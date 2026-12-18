extends RefCounted

# Stored on the current, so that even a wind without visible cargo can overwinter.
var stock := .0
var damp := .0
var humus := .0
var shelter := .0
var growth := .0
var fungus := .0
var lineage := PackedInt32Array()
var origin: int:
	get: return lineage[0] if not lineage.is_empty() else -1
var petals := Vector4.ZERO
var last_shed := -6.


func snapshot() -> Array:
	return [stock,damp,humus,shelter,growth,fungus,lineage,petals,last_shed]


func restore(row: Array) -> void:
	if row.size()<9: return
	stock = row[0]
	damp = row[1]
	humus = row[2]
	shelter = row[3]
	growth = row[4]
	fungus = row[5]
	lineage = row[6]
	petals = row[7]
	last_shed = row[8]
