class_name ElementPopup
extends Node2D

const DURATION := 1.6
const RISE_DISTANCE := 14.0

var text: String = "!"
var text_color: Color = Color(1.0, 0.95, 0.1)
var _age: float = 0.0
var _start_position: Vector2
var _configured: bool = false

func _init() -> void:
	visible = false

func _ready() -> void:
	if not _configured:
		_start_position = global_position

func setup(popup_text: String, color: Color, spawn_position: Vector2) -> void:
	text = popup_text
	text_color = color
	global_position = spawn_position
	_start_position = spawn_position
	_configured = true
	visible = true
	queue_redraw()

func _process(delta: float) -> void:
	_age += delta
	var progress := clampf(_age / DURATION, 0.0, 1.0)
	global_position = _start_position + Vector2(0.0, -RISE_DISTANCE * progress)
	modulate.a = 1.0 - progress
	if _age >= DURATION:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var font_size := 18
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	var pos := Vector2(-text_size.x * 0.5, text_size.y * 0.5)
	draw_string(font, pos + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(0.0, 0.0, 0.0, 0.85))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, text_color)
