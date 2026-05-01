@tool
class_name TutorialText
extends Node2D

@export_multiline var text: String = "Tutorial text" : set = set_text
@export var text_color: Color = Color.WHITE : set = set_text_color
@export var outline_color: Color = Color(0.0, 0.0, 0.0, 0.85) : set = set_outline_color
@export_range(8, 48, 1) var font_size: int = 14 : set = set_font_size
@export var max_width: float = 220.0 : set = set_max_width

@onready var _label: Label = $Label

func _ready() -> void:
	_refresh()

func set_text(value: String) -> void:
	text = value
	_refresh()

func set_text_color(value: Color) -> void:
	text_color = value
	_refresh()

func set_outline_color(value: Color) -> void:
	outline_color = value
	_refresh()

func set_font_size(value: int) -> void:
	font_size = value
	_refresh()

func set_max_width(value: float) -> void:
	max_width = value
	_refresh()

func _refresh() -> void:
	if not is_node_ready():
		return
	_label.text = text
	_label.custom_minimum_size.x = max_width
	_label.size.x = max_width
	_label.add_theme_color_override("font_color", text_color)
	_label.add_theme_color_override("font_outline_color", outline_color)
	_label.add_theme_constant_override("outline_size", 3)
	_label.add_theme_font_size_override("font_size", font_size)
