class_name Player
extends Entity

func _ready() -> void:
      super()          # runs Entity._ready() → sets current_health
      # player-specific setup here

func _physics_process(delta: float) -> void:
      super(delta)     # runs Entity._physics_process() → ticks status effects
      # movement, input, etc.

func _die() -> void:
      super()          # sets is_dead = true, emits died
      # play death animation, drop loot, etc.
