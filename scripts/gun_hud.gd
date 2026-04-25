extends Node2D

const BULLET_W := 4
const BULLET_H := 6
const BULLET_GAP := 2
const BAR_H := 6
const ELEM_DOT_RADIUS := 3.0
const ELEM_DOT_GAP := 6.0

var ELEMENT_COLORS: Dictionary = {
	ElementSystem.Element.NONE:      Color(0.65, 0.65, 0.65),
	ElementSystem.Element.FIRE:      Color(1.0, 0.3, 0.05),
	ElementSystem.Element.WATER:     Color(0.15, 0.5, 1.0),
	ElementSystem.Element.ICE:       Color(0.5, 0.9, 1.0),
	ElementSystem.Element.LIGHTNING: Color(1.0, 0.95, 0.1),
	ElementSystem.Element.EARTH:     Color(0.45, 0.65, 0.15),
}

var _ammo: int = 10
var _max_ammo: int = 10
var _is_reloading: bool = false
var _reload_progress: float = 0.0
var _current_element: ElementSystem.Element = ElementSystem.Element.NONE
var _next_element: ElementSystem.Element = ElementSystem.Element.NONE

func refresh(ammo: int, max_ammo: int, reloading: bool, reload_progress: float, current_elem: ElementSystem.Element, next_elem: ElementSystem.Element) -> void:
	_ammo = ammo
	_max_ammo = max_ammo
	_is_reloading = reloading
	_reload_progress = reload_progress
	_current_element = current_elem
	_next_element = next_elem
	queue_redraw()

func _draw() -> void:
	var bar_w := _max_ammo * (BULLET_W + BULLET_GAP) - BULLET_GAP
	var origin_x := -bar_w * 0.5

	if _is_reloading:
		draw_rect(Rect2(origin_x, -BAR_H * 0.5, bar_w, BAR_H), Color(0.15, 0.15, 0.15, 0.85))
		var fill_w := bar_w * (1.0 - _reload_progress)
		draw_rect(Rect2(origin_x, -BAR_H * 0.5, fill_w, BAR_H), Color(1.0, 0.75, 0.1))
		draw_rect(Rect2(origin_x, -BAR_H * 0.5, bar_w, BAR_H), Color(0.0, 0.0, 0.0, 0.55), false, 1.0)
	else:
		var loaded_color: Color = ELEMENT_COLORS.get(_current_element, Color.WHITE)
		for i in _max_ammo:
			var x := origin_x + i * (BULLET_W + BULLET_GAP)
			var color := loaded_color if i < _ammo else Color(0.2, 0.2, 0.2, 0.65)
			draw_rect(Rect2(x, -BULLET_H * 0.5, BULLET_W, BULLET_H), color)

	var elem_color: Color = ELEMENT_COLORS.get(_next_element, Color.WHITE)
	draw_circle(Vector2(bar_w * 0.5 + ELEM_DOT_GAP + ELEM_DOT_RADIUS, 0.0), ELEM_DOT_RADIUS, elem_color)
