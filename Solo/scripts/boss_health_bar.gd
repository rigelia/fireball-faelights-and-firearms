extends Control

const BAR_SIZE := Vector2(420.0, 22.0)
const TOP_MARGIN := 18.0
const NAME_GAP := 6.0
const BASE_VIEWPORT_SIZE := Vector2(1152.0, 648.0)
const MIN_UI_SCALE := 0.8
const MAX_UI_SCALE := 1.65

@export var boss_name: String = "Grand Wizard"

var _health: float = 1.0
var _max_health: float = 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	resized.connect(queue_redraw)

func show_bar() -> void:
	visible = true
	queue_redraw()

func hide_bar() -> void:
	visible = false

func refresh_health(health: float, maximum: float) -> void:
	_health = maxf(health, 0.0)
	_max_health = maxf(maximum, 1.0)
	queue_redraw()

func _draw() -> void:
	var ui_scale := _get_ui_scale()
	var rect := _get_health_rect(ui_scale)
	_draw_name(rect, ui_scale)
	_draw_health_bar(rect, ui_scale)

func _get_ui_scale() -> float:
	if size.x <= 0.0 or size.y <= 0.0:
		return 1.0
	var width_scale := size.x / BASE_VIEWPORT_SIZE.x
	var height_scale := size.y / BASE_VIEWPORT_SIZE.y
	return clampf(minf(width_scale, height_scale), MIN_UI_SCALE, MAX_UI_SCALE)

func _scaled(value: float, ui_scale: float) -> float:
	return value * ui_scale

func _scaled_font_size(value: int, ui_scale: float) -> int:
	return maxi(1, roundi(value * ui_scale))

func _get_health_rect(ui_scale: float) -> Rect2:
	var bar_size := BAR_SIZE * ui_scale
	var pos := Vector2((size.x - bar_size.x) * 0.5, _scaled(TOP_MARGIN + 20.0, ui_scale))
	return Rect2(pos, bar_size)

func _draw_name(rect: Rect2, ui_scale: float) -> void:
	var font := get_theme_default_font()
	var font_size := _scaled_font_size(16, ui_scale)
	var text_size := font.get_string_size(boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	var text_pos := Vector2(
		rect.get_center().x - text_size.x * 0.5,
		rect.position.y - _scaled(NAME_GAP, ui_scale)
	)
	var shadow_offset := Vector2.ONE * _scaled(1.0, ui_scale)
	draw_string(font, text_pos + shadow_offset, boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(0.0, 0.0, 0.0, 0.85))
	draw_string(font, text_pos, boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(0.96, 0.88, 1.0))

func _draw_health_bar(rect: Rect2, ui_scale: float) -> void:
	var pct := clampf(_health / _max_health, 0.0, 1.0)
	var border := _scaled(4.0, ui_scale)
	draw_rect(rect.grow(border), Color(0.02, 0.015, 0.03, 0.9))
	draw_rect(rect.grow(_scaled(2.0, ui_scale)), Color(0.32, 0.12, 0.42, 0.95), false, _scaled(2.0, ui_scale))
	draw_rect(rect, Color(0.1, 0.025, 0.07, 0.92))

	var fill_w := rect.size.x * pct
	if fill_w > 0.0:
		var fill_rect := Rect2(rect.position, Vector2(fill_w, rect.size.y))
		var health_color := Color(0.85, 0.1, 0.18).lerp(Color(0.62, 0.18, 0.9), pct)
		draw_rect(fill_rect, health_color)
		draw_rect(Rect2(fill_rect.position, Vector2(fill_rect.size.x, fill_rect.size.y * 0.45)), Color(1.0, 1.0, 1.0, 0.16))

	draw_rect(rect, Color(0.0, 0.0, 0.0, 0.78), false, _scaled(1.0, ui_scale))

	var text := "%d/%d" % [roundi(_health), roundi(_max_health)]
	var font := get_theme_default_font()
	var font_size := _scaled_font_size(12, ui_scale)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	var text_pos := rect.position + (rect.size - text_size) * 0.5 + Vector2(0.0, font_size - _scaled(1.0, ui_scale))
	var shadow_offset := Vector2.ONE * _scaled(1.0, ui_scale)
	draw_string(font, text_pos + shadow_offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(0.0, 0.0, 0.0, 0.85))
	draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color.WHITE)
