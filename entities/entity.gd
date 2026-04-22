class_name Entity
extends CharacterBody2D

# ── Exported stats ────────────────────────────────────────────────────────────
@export var max_health: float = 100.0
@export var entity_element: ElementSystem.Element = ElementSystem.Element.NONE

# ── Runtime state ─────────────────────────────────────────────────────────────
var current_health: float
var current_shield: float = 0.0
var max_shield: float = 0.0
var shield_element: ElementSystem.Element = ElementSystem.Element.NONE

var active_effects: Array[StatusEffect] = []
var is_dead: bool = false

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
func take_damage(amount: float, element: ElementSystem.Element = ElementSystem.Element.NONE) -> void:
	if is_dead:
		return
	var remaining := amount
	if current_shield > 0.0:
		var shield_mult := ElementSystem.get_multiplier(element, shield_element)
		var shield_damage := remaining * shield_mult
		if shield_damage >= current_shield:
			# Damage bleeds through the shield into HP
			remaining = (shield_damage - current_shield) / shield_mult
			current_shield = 0.0
		else:
			current_shield -= shield_damage
			remaining = 0.0
		shield_changed.emit(current_shield, max_shield)

	if remaining > 0.0:
		var body_mult := ElementSystem.get_multiplier(element, entity_element)
		current_health -= remaining * body_mult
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
