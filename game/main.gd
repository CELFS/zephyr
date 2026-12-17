extends Node3D

@export var player_start: Marker3D

@onready var player: FlightPlayer = $Player


func _ready() -> void:
	player.start_at(player_start)
