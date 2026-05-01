class_name MainMenu
extends Control

const GAME_SCENE := "res://scenes/level_1.tscn"

@onready var _play_button: Button = $Center/Panel/VBox/PlayButton
@onready var _quit_button: Button = $Center/Panel/VBox/QuitButton

func _ready() -> void:
	get_tree().paused = false
	_play_button.pressed.connect(_on_play_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_play_button.grab_focus()

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)

func _on_quit_pressed() -> void:
	get_tree().quit()
