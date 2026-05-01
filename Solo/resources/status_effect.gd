class_name StatusEffect
extends Resource

@export var effect_name: String = ""
@export var duration: float = 3.0    # seconds; -1 = permanent until manually removed
@export var tick_interval: float = 1.0

var _tick_timer: float = 0.0
var elapsed: float = 0.0

# Override in subclasses to define behavior.
func on_apply(entity: Node) -> void:  pass
func on_tick(entity: Node) -> void:   pass
func on_remove(entity: Node) -> void: pass

# Called each physics frame by Entity. Returns true when the effect has expired.
func process(delta: float, entity: Node) -> bool:
	elapsed += delta
	_tick_timer += delta
	if _tick_timer >= tick_interval:
		_tick_timer -= tick_interval
		on_tick(entity)
	if duration >= 0.0 and elapsed >= duration:
		return true
	return false
