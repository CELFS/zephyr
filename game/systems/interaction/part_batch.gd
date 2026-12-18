extends MultiMeshInstance3D

const Matter := preload("matter.gd")
const Current := preload("res://systems/wind/holding_current.gd")

@export var gather_separately := false

enum State { ATTACHED, AIRBORNE, RESTING, REGROWING }

signal settled(part: Part, support: CollisionObject3D)

class Part:
	var matter: Matter
	var lasting := false
	var current: Current
	var dormant := false
	var placed := false
	var draft := Vector3.ZERO
	var travelled := false
	var carrier: Node3D
	var attachment: Transform3D
	var pose: Transform3D
	var color: Color
	var phase: float
	var sensitivity: float
	var velocity := Vector3.ZERO
	var state := State.ATTACHED
	var age: float = 0.0
	var outside_seconds := 0.0

	func lift(flow: Current) -> void:
		placed = false
		draft = Vector3.ZERO
		travelled = false
		current = flow
		state = State.AIRBORNE
		age = 0.0
		outside_seconds = 0.0

	func regrow() -> void:
		if matter and not lasting:
			matter = Matter.new(matter.kind)
		placed = false
		draft = Vector3.ZERO
		travelled = false
		current = null
		state = State.REGROWING
		age = 0.0
		outside_seconds = 0.0
		velocity = Vector3.ZERO
		pose = carrier.global_transform * attachment

var parts: Array[Part] = []


func reset_simulation() -> void:
	var inverse := global_transform.affine_inverse()
	for i in parts.size():
		var part := parts[i]
		part.regrow()
		part.state = State.ATTACHED
		multimesh.set_instance_transform(i, inverse * part.pose)
