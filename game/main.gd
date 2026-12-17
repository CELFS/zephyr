extends Node3D

signal simulation_reset

@export var player_start: Marker3D

@onready var player: FlightPlayer = $Player
var _reset_pending := false


func _ready() -> void:
	player.start_at(player_start)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart_scene") and not _reset_pending:
		_reset_pending = true
		_restart.call_deferred()


func _restart() -> void:
	_reset_pending = false
	player.start_at(player_start)
	simulation_reset.emit()
