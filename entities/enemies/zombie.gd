class_name Zombie
extends Enemy

const IDLE := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Zombie/going right animations/zombie_idle_right_anim.png")
const RUN := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Zombie/going right animations/zombie_run_right_anim.png")
const ATTACK := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Zombie/going right animations/zombie_attack_right_anim.png")
const HIT := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Zombie/going right animations/zombie_hit_right_anim.png")
const DEATH := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Zombie/death animation/zombie_death_anim.png")
const PROJECTILE_SCENE := preload("res://entities/enemies/enemy_projectile.tscn")

@export var chase_acceleration: float = 5.0
@export var jump_velocity: float = -230.0
@export var obstacle_jump_cooldown: float = 0.8
@export var projectile_attack_range: float = 340.0
@export var projectile_attack_cooldown: float = 5.0
@export var projectile_channel_time: float = 1.5
@export var projectile_damage: float = 10.0
@export var projectile_element: ElementSystem.Element = ElementSystem.Element.EARTH
@export var projectile_spawn_offset: Vector2 = Vector2(12, -10)
@export var fan_angle_degrees: float = 24.0
@export var fan_projectile_count: int = 3
@export var fan_volley_count: int = 3
@export var fan_volley_interval: float = 0.28

@onready var health_bar: ProgressBar = $HealthBar

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var _jump_cooldown_left: float = 0.0
var _projectile_cooldown_left: float = 1.2
var _channeling: bool = false

func _ready() -> void:
	super()
	sprite.sprite_frames = _build_sprite_frames([
		{"name": &"idle", "texture": IDLE, "frames": 6, "fps": 5.0, "loop": true},
		{"name": &"run", "texture": RUN, "frames": 6, "fps": 6.0, "loop": true},
		{"name": &"attack", "texture": ATTACK, "frames": 16, "fps": 12.0, "loop": true},
		{"name": &"hit", "texture": HIT, "frames": 5, "fps": 12.0, "loop": false},
		{"name": &"death", "texture": DEATH, "frames": 6, "fps": 8.0, "loop": false},
	])
	_setup_health_bar()
	_play_sprite(&"idle")

func _update_behavior(delta: float) -> void:
	_jump_cooldown_left = maxf(_jump_cooldown_left - delta, 0.0)
	_projectile_cooldown_left = maxf(_projectile_cooldown_left - delta, 0.0)

	if not is_on_floor():
		velocity.y += _gravity * delta

	if _channeling:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 8.0 * delta)
		_play_sprite(&"attack")
		move_and_slide()
		return

	if _can_start_projectile_attack():
		_start_projectile_attack()
		velocity.x = 0.0
		move_and_slide()
		return

	if _has_target_in_range():
		var target_direction := _direction_to_target()
		var desired_x := target_direction.x * move_speed
		velocity.x = lerpf(velocity.x, desired_x, 1.0 - exp(-chase_acceleration * delta))
		_face_target()
		_jump_if_blocked(target_direction)
		_play_sprite(&"attack" if _touching_bodies.size() > 0 else &"run")
	else:
		velocity.x = lerpf(velocity.x, 0.0, 1.0 - exp(-chase_acceleration * delta))
		_play_sprite(&"idle")
	move_and_slide()

func _can_start_projectile_attack() -> bool:
	return _projectile_cooldown_left <= 0.0 and _has_target_in_range(projectile_attack_range)

func _start_projectile_attack() -> void:
	_channeling = true
	_projectile_cooldown_left = projectile_attack_cooldown
	_face_target()
	_play_sprite(&"attack")
	_channel_and_fire()

func _channel_and_fire() -> void:
	await get_tree().create_timer(projectile_channel_time).timeout
	if is_dead or not _channeling:
		return
	for volley_index in fan_volley_count:
		if is_dead or target == null or not is_instance_valid(target):
			break
		_face_target()
		_fire_fan()
		if volley_index < fan_volley_count - 1:
			await get_tree().create_timer(fan_volley_interval).timeout
	_channeling = false

func _fire_fan() -> void:
	var base_direction := _direction_to_target()
	if base_direction.length_squared() == 0.0:
		base_direction = Vector2(facing_dir, 0.0)
	var spread := deg_to_rad(fan_angle_degrees)
	var projectile_total := maxi(fan_projectile_count, 1)
	for projectile_index in projectile_total:
		var offset_ratio := 0.0
		if projectile_total > 1:
			offset_ratio = float(projectile_index) / float(projectile_total - 1) - 0.5
		var projectile := PROJECTILE_SCENE.instantiate() as EnemyProjectile
		get_tree().current_scene.add_child(projectile)
		var spawn_offset := Vector2(projectile_spawn_offset.x * facing_dir, projectile_spawn_offset.y)
		projectile.launch(
			global_position + spawn_offset,
			base_direction.rotated(spread * offset_ratio),
			self,
			projectile_damage,
			projectile_element
		)

func _jump_if_blocked(target_direction: Vector2) -> void:
	if _jump_cooldown_left > 0.0 or not is_on_floor():
		return
	var moving_toward_target := absf(target_direction.x) > 0.1
	var target_is_higher := target != null and is_instance_valid(target) and target.global_position.y < global_position.y - 12.0
	if moving_toward_target and (is_on_wall() or target_is_higher):
		velocity.y = jump_velocity
		_jump_cooldown_left = obstacle_jump_cooldown

func _setup_health_bar() -> void:
	health_bar.max_value = max_health
	health_bar.value = current_health
	health_changed.connect(_on_health_changed)

func _on_health_changed(new_val: float, maximum: float) -> void:
	health_bar.max_value = maximum
	health_bar.value = new_val
