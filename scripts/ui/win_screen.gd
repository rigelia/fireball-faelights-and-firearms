class_name WinScreen
extends CanvasLayer

const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"

@onready var _main_menu_button: Button = $Root/Panel/VBox/MainMenuButton

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main_menu_button.pressed.connect(_on_main_menu_pressed)
	_main_menu_button.grab_focus()

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
