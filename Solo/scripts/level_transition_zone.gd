class_name LevelTransitionZone
extends Area2D

@export var target_scene: String = "res://scenes/level_2.tscn"
@export var trigger_once: bool = true

var _triggered: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if _triggered and trigger_once:
		return
	if not body.is_in_group("player"):
		return
	_triggered = true
	get_tree().call_deferred("change_scene_to_file", target_scene)
