extends Node3D

const Guide := preload("ui/guide/field_guide.gd")
signal simulation_reset

@export var player_start: Marker3D

@onready var player: FlightPlayer = $Player
var _reset_pending := false


func _ready() -> void:
	player.start_at(player_start)
	if has_node("Guide/FieldGuide"):
		var guide := get_node("Guide/FieldGuide") as Guide
		var airways := preload("prototypes/01_riverbank/integrated/airways.gd").new()
		add_child(airways)
		airways.setup(player,guide.hours.sky,guide.plants.valley)
		airways.rising.connect(guide.hours.remember.bind("THERMAL"))
		airways.racing.connect(guide.hours.remember.bind("UNDERBRIDGE"))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart_scene") and not _reset_pending:
		_reset_pending = true
		_restart.call_deferred()


func _restart() -> void:
	_reset_pending = false
	player.start_at(player_start)
	simulation_reset.emit()
