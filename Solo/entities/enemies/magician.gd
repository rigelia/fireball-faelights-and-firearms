class_name Magician
extends Enemy

const IDLE := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Magician/going right animations/magician_idle_right_anim.png")
const RUN := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Magician/going right animations/magician_run_right_anim.png")
const ATTACK := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Magician/going right animations/magician_attacking_complete_right_anim.png")
const DEATH := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Magician/death animation/magician_death.png")
const PROJECTILE_SCENE := preload("res://entities/enemies/enemy_projectile.tscn")

@export var preferred_range: float = 200
@export var retreat_range: float = 160.0
@export var cast_range: float = 300.0
@export var cast_cooldown: float = 1.6
@export var projectile_damage: float = 12.0
@export var projectile_element: ElementSystem.Element = ElementSystem.Element.EARTH
@export var cast_offset: Vector2 = Vector2(10, -8)

var _cast_cooldown_left: float = 0.4
var _casting: bool = false

func _ready() -> void:
	super()
	sprite.sprite_frames = _build_sprite_frames([
		{"name": &"idle", "texture": IDLE, "frames": 6, "fps": 8.0, "loop": true},
		{"name": &"run", "texture": RUN, "frames": 4, "fps": 9.0, "loop": true},
		{"name": &"attack", "texture": ATTACK, "frames": 11, "fps": 12.0, "loop": false},
		{"name": &"hit", "texture": IDLE, "frames": 6, "fps": 12.0, "loop": false},
		{"name": &"death", "texture": DEATH, "frames": 8, "fps": 10.0, "loop": false},
	])
	sprite.animation_finished.connect(_on_sprite_animation_finished)
	_play_sprite(&"idle")

func _update_behavior(delta: float) -> void:
	_cast_cooldown_left = maxf(_cast_cooldown_left - delta, 0.0)
	if not _has_target_in_range(cast_range):
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * delta))
		if not _casting:
			_play_sprite(&"idle")
		move_and_slide()
		return

	_face_target()
	var distance := global_position.distance_to(target.global_position)
	if not _casting and _cast_cooldown_left <= 0.0:
		_start_cast()
	elif not _casting:
		var move_dir := Vector2.ZERO
		var target_direction := global_position.direction_to(target.global_position)
		if distance < retreat_range:
			move_dir = -target_direction
		elif distance > preferred_range:
			move_dir = target_direction
		velocity = velocity.move_toward(move_dir * move_speed, move_speed * 4.0 * delta)
		_play_sprite(&"run" if move_dir != Vector2.ZERO else &"idle")
	else:
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-12.0 * delta))
	move_and_slide()

func _start_cast() -> void:
	_casting = true
	_cast_cooldown_left = cast_cooldown
	sprite.play(&"attack")
	await get_tree().create_timer(0.35).timeout
	if is_dead or not _casting or target == null or not is_instance_valid(target):
		return
	_spawn_projectile()

func _spawn_projectile() -> void:
	var projectile := PROJECTILE_SCENE.instantiate() as EnemyProjectile
	get_tree().current_scene.add_child(projectile)
	var offset := Vector2(cast_offset.x * facing_dir, cast_offset.y)
	projectile.launch(global_position + offset, global_position.direction_to(target.global_position), self, projectile_damage, projectile_element)

func _on_sprite_animation_finished() -> void:
	if sprite.animation == &"attack":
		_casting = false
