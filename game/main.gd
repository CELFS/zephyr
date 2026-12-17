extends Node3D

@onready var player: Node3D = $Player
@onready var player_camera: Camera3D = $Player/Camera3D
@onready var player_start: Marker3D = $World/Riverbank/PlayerStart


func _ready() -> void:
	player.global_transform = player_start.global_transform
	player_camera.make_current()
