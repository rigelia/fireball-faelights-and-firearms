extends Control

const HEALTH_BAR_SIZE := Vector2(220.0, 18.0)
const HEALTH_BAR_BOTTOM_MARGIN := 24.0
const HOTBAR_SLOT_SIZE := 34.0
const HOTBAR_SLOT_GAP := 8.0
const HOTBAR_HEALTH_GAP := 14.0
const HOTBAR_RADIUS := 13.0
const BASE_VIEWPORT_SIZE := Vector2(1152.0, 648.0)
const MIN_UI_SCALE := 0.85
const MAX_UI_SCALE := 2.25

const ELEMENTS := [
	{
		"element": ElementSystem.Element.NONE,
		"key": "1",
		"initial": "N",
		"color": Color(0.65, 0.65, 0.65),
	},
	{
		"element": ElementSystem.Element.FIRE,
		"key": "2",
		"initial": "F",
		"color": Color(1.0, 0.3, 0.05),
	},
	{
		"element": ElementSystem.Element.WATER,
		"key": "3",
		"initial": "W",
		"color": Color(0.15, 0.5, 1.0),
	},
	{
		"element": ElementSystem.Element.ICE,
		"key": "4",
		"initial": "I",
		"color": Color(0.5, 0.9, 1.0),
	},
	{
		"element": ElementSystem.Element.LIGHTNING,
		"key": "5",
		"initial": "L",
		"color": Color(1.0, 0.95, 0.1),
	},
	{
		"element": ElementSystem.Element.EARTH,
		"key": "6",
		"initial": "E",
		"color": Color(0.45, 0.65, 0.15),
	},
]

var _health: float = 100.0
var _max_health: float = 100.0
var _current_element: ElementSystem.Element = ElementSystem.Element.NONE
var _next_element: ElementSystem.Element = ElementSystem.Element.NONE

func _ready() -> void:
	resized.connect(queue_redraw)

func refresh_health(health: float, maximum: float) -> void:
	_health = maxf(health, 0.0)
	_max_health = maxf(maximum, 1.0)
	queue_redraw()

func refresh_elements(current_elem: ElementSystem.Element, next_elem: ElementSystem.Element) -> void:
	_current_element = current_elem
	_next_element = next_elem
	queue_redraw()

func _draw() -> void:
	var ui_scale: float = _get_ui_scale()
	var health_rect: Rect2 = _get_health_rect(ui_scale)
	_draw_element_hotbar(health_rect.position.y - _scaled(HOTBAR_HEALTH_GAP + HOTBAR_SLOT_SIZE, ui_scale), ui_scale)
	_draw_health_bar(health_rect, ui_scale)

func _get_ui_scale() -> float:
	if size.x <= 0.0 or size.y <= 0.0:
		return 1.0
	var width_scale: float = size.x / BASE_VIEWPORT_SIZE.x
	var height_scale: float = size.y / BASE_VIEWPORT_SIZE.y
	return clampf(minf(width_scale, height_scale), MIN_UI_SCALE, MAX_UI_SCALE)

func _scaled(value: float, ui_scale: float) -> float:
	return value * ui_scale

func _scaled_font_size(value: int, ui_scale: float) -> int:
	return maxi(1, roundi(value * ui_scale))

func _get_health_rect(ui_scale: float) -> Rect2:
	var health_bar_size: Vector2 = HEALTH_BAR_SIZE * ui_scale
	var pos: Vector2 = Vector2(
		(size.x - health_bar_size.x) * 0.5,
		size.y - _scaled(HEALTH_BAR_BOTTOM_MARGIN, ui_scale) - health_bar_size.y
	)
	return Rect2(pos, health_bar_size)

func _draw_health_bar(rect: Rect2, ui_scale: float) -> void:
	var pct: float = clampf(_health / _max_health, 0.0, 1.0)
	draw_rect(rect.grow(_scaled(3.0, ui_scale)), Color(0.02, 0.025, 0.03, 0.85))
	draw_rect(rect, Color(0.12, 0.02, 0.02, 0.9))

	var fill_w: float = rect.size.x * pct
	if fill_w > 0.0:
		var health_color: Color = Color(0.86, 0.08, 0.04).lerp(Color(0.1, 0.9, 0.25), pct)
		draw_rect(Rect2(rect.position, Vector2(fill_w, rect.size.y)), health_color)
		draw_rect(Rect2(rect.position, Vector2(fill_w, rect.size.y * 0.45)), Color(1.0, 1.0, 1.0, 0.16))

	draw_rect(rect, Color(0.0, 0.0, 0.0, 0.75), false, _scaled(1.0, ui_scale))

	var text: String = "%d/%d" % [roundi(_health), roundi(_max_health)]
	var font: Font = get_theme_default_font()
	var font_size: int = _scaled_font_size(12, ui_scale)
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	var text_pos: Vector2 = rect.position + (rect.size - text_size) * 0.5 + Vector2(0.0, font_size - _scaled(1.0, ui_scale))
	var shadow_offset: Vector2 = Vector2.ONE * _scaled(1.0, ui_scale)
	draw_string(font, text_pos + shadow_offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(0.0, 0.0, 0.0, 0.8))
	draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color.WHITE)

func _draw_element_hotbar(top_y: float, ui_scale: float) -> void:
	var slot_size: float = _scaled(HOTBAR_SLOT_SIZE, ui_scale)
	var slot_gap: float = _scaled(HOTBAR_SLOT_GAP, ui_scale)
	var slot_step: float = slot_size + slot_gap
	var total_w: float = ELEMENTS.size() * slot_size + (ELEMENTS.size() - 1) * slot_gap
	var start_x: float = (size.x - total_w) * 0.5
	var font: Font = get_theme_default_font()
	var key_font_size: int = _scaled_font_size(9, ui_scale)
	var initial_font_size: int = _scaled_font_size(14, ui_scale)
	var radius: float = _scaled(HOTBAR_RADIUS, ui_scale)
	var outline_w: float = _scaled(1.0, ui_scale)
	var selected_outline_w: float = _scaled(2.0, ui_scale)
	var shadow_offset: Vector2 = Vector2.ONE * _scaled(1.0, ui_scale)
	for i in ELEMENTS.size():
		var data: Dictionary = ELEMENTS[i]
		var slot_pos: Vector2 = Vector2(start_x + i * slot_step, top_y)
		var slot_rect: Rect2 = Rect2(slot_pos, Vector2.ONE * slot_size)
		var elem: ElementSystem.Element = data["element"]
		var selected: bool = elem == _next_element
		var loaded: bool = elem == _current_element
		var key_text: String = data["key"]
		var initial: String = data["initial"]
		var elem_color: Color = data["color"]

		draw_rect(slot_rect, Color(0.02, 0.025, 0.03, 0.82))
		draw_rect(slot_rect, Color(1.0, 1.0, 1.0, 0.95) if selected else Color(0.0, 0.0, 0.0, 0.75), false, selected_outline_w if selected else outline_w)
		if loaded and not selected:
			draw_rect(slot_rect.grow(-_scaled(2.0, ui_scale)), Color(1.0, 1.0, 1.0, 0.45), false, outline_w)

		draw_string(font, slot_pos + Vector2(_scaled(3.0, ui_scale), _scaled(10.0, ui_scale)), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, key_font_size, Color(0.9, 0.9, 0.9))
		var center: Vector2 = slot_rect.get_center() + Vector2(0.0, _scaled(2.0, ui_scale))
		draw_circle(center, radius, elem_color)
		draw_arc(center, radius, 0.0, TAU, 32, Color(0.0, 0.0, 0.0, 0.75), outline_w)

		var initial_size: Vector2 = font.get_string_size(initial, HORIZONTAL_ALIGNMENT_LEFT, -1.0, initial_font_size)
		var initial_pos: Vector2 = center - initial_size * 0.5 + Vector2(0.0, initial_font_size)
		draw_string(font, initial_pos + shadow_offset, initial, HORIZONTAL_ALIGNMENT_LEFT, -1.0, initial_font_size, Color(0.0, 0.0, 0.0, 0.8))
		draw_string(font, initial_pos, initial, HORIZONTAL_ALIGNMENT_LEFT, -1.0, initial_font_size, Color.WHITE)
