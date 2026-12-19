extends Node

const Interaction := preload("res://systems/interaction/interaction_system.gd")

@export var interaction: Interaction


func _input(event: InputEvent) -> void:
	if interaction.active != null and event is InputEventMouseButton and event.alt_pressed:
		var step := int(event.is_action_pressed(&"wind_increase")) - int(event.is_action_pressed(&"wind_decrease"))
		if step != 0:
			interaction.adjust_height(step)
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if interaction.direct and event.is_action_pressed(&"look"):
		interaction.queue_action(&"single" if Input.is_action_pressed(&"brake") else &"context")
		return
	for action: StringName in [&"gather", &"wrap", &"anchor", &"release_parts", &"pick_part"]:
		if event.is_action_pressed(action):
			if action == &"pick_part":
				interaction.cursor = get_viewport().get_visible_rect().size*.5 if interaction.direct else event.position
			if action == &"release_parts" and event.shift_pressed:
				action = &"drop"
			interaction.queue_action(action)
			return
