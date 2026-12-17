extends Node3D

@onready var overview: Camera3D = $Overview
@onready var bank_view: Camera3D = $PlayerStart/BankView


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"switch_camera"):
		return

	if overview.current:
		bank_view.make_current()
	else:
		bank_view = get_viewport().get_camera_3d()
		overview.make_current()
