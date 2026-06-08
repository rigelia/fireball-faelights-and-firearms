class_name Entity
extends CharacterBody2D

const ELEMENT_POPUP_SCENE := preload("res://entities/element_popup.gd")

# ── Exported stats ────────────────────────────────────────────────────────────
@export var max_health: float = 100.0
@export var entity_element: ElementSystem.Element = ElementSystem.Element.EARTH

# ── Runtime state ─────────────────────────────────────────────────────────────
var current_health: float
var current_shield: float = 0.0
var max_shield: float = 0.0
var shield_element: ElementSystem.Element = ElementSystem.Element.EARTH

var active_effects: Array[StatusEffect] = []
var is_dead: bool = false
var _element_popup_offset: Vector2 = Vector2(0.0, -28.0)

# ── Signals ───────────────────────────────────────────────────────────────────
signal health_changed(new_val: float, maximum: float)
signal shield_changed(new_val: float, maximum: float)
signal died
signal effect_applied(effect: StatusEffect)
signal effect_removed(effect: StatusEffect)

# ── Lifecycle ─────────────────────────────────────────────────────────────────
func _ready() -> void:
	current_health = max_health

func _physics_process(delta: float) -> void:
	_process_effects(delta)

# ── Damage & Healing ──────────────────────────────────────────────────────────
func take_damage(amount: float, element: ElementSystem.Element = ElementSystem.Element.EARTH) -> void:
	if is_dead:
		return
	var remaining := amount
	var showed_element_popup := false
	if current_shield > 0.0:
		var shield_mult := ElementSystem.get_multiplier(element, shield_element)
		var shield_damage := remaining * shield_mult
		var shield_popup_text := _get_damage_popup_text(shield_damage, shield_mult)
		if shield_damage >= current_shield:
			# Damage bleeds through the shield into HP
			remaining = (shield_damage - current_shield) / shield_mult
			current_shield = 0.0
		else:
			current_shield -= shield_damage
			remaining = 0.0
		shield_changed.emit(current_shield, max_shield)
		if shield_popup_text != "":
			_show_element_popup(shield_popup_text)
			showed_element_popup = true

	if remaining > 0.0:
		var body_mult := ElementSystem.get_multiplier(element, entity_element)
		var body_damage := remaining * body_mult
		var body_popup_text := _get_damage_popup_text(body_damage, body_mult)
		if body_popup_text != "" and not showed_element_popup:
			_show_element_popup(body_popup_text)
		current_health -= body_damage
		current_health = max(current_health, 0.0)
		health_changed.emit(current_health, max_health)
		if current_health <= 0.0:
			_die()

func heal(amount: float) -> void:
	if is_dead:
		return
	current_health = min(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)

func apply_shield(amount: float, element: ElementSystem.Element) -> void:
	max_shield = amount
	current_shield = amount
	shield_element = element
	shield_changed.emit(current_shield, max_shield)

# ── Status Effects ────────────────────────────────────────────────────────────
func apply_effect(effect: StatusEffect) -> void:
	active_effects.append(effect)
	effect.on_apply(self)
	effect_applied.emit(effect)

func remove_effect(effect: StatusEffect) -> void:
	if active_effects.has(effect):
		active_effects.erase(effect)
		effect.on_remove(self)
		effect_removed.emit(effect)

func _process_effects(delta: float) -> void:
	var expired: Array[StatusEffect] = []
	for effect in active_effects:
		if effect.process(delta, self):
			expired.append(effect)
	for effect in expired:
		remove_effect(effect)

# ── Death ─────────────────────────────────────────────────────────────────────
# Override in subclasses to add death animation, loot drops, etc.
func _die() -> void:
	is_dead = true
	died.emit()

func _get_damage_popup_text(damage: float, multiplier: float) -> String:
	var text := str(roundi(damage))
	if multiplier > 1.0:
		return text + "!"
	if multiplier < 1.0:
		return text + "X"
	return text

func _show_element_popup(text: String, color: Color = Color.WHITE) -> void:
	var popup := ELEMENT_POPUP_SCENE.new() as ElementPopup
	popup.z_index = 100
	popup.setup(text, _get_damage_popup_color(text) if color == Color.WHITE else color, global_position + _element_popup_offset)
	get_tree().current_scene.add_child(popup)

func _get_damage_popup_color(text: String) -> Color:
	if text.ends_with("!"):
		return Color(1.0, 0.95, 0.1)
	if text.ends_with("X"):
		return Color(0.75, 0.8, 0.9)
	return Color(1.0, 1.0, 1.0)
