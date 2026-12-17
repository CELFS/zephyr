extends Node3D

@export var player_start: Marker3D

@onready var player: FlightPlayer = $Player


func _ready() -> void:
	player.start_at(player_start)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart_scene"):
		get_tree().reload_current_scene.call_deferred()
