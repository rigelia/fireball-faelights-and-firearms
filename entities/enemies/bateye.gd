class_name Bateye
extends Enemy

const IDLE := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Bateye/going right animations/bateye_idle_right_anim.png")
const RUN := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Bateye/going right animations/bateye_run_right_anim.png")
const ATTACK := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Bateye/going right animations/bateye_attacking_loop_right_anim.png")
const HIT := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Bateye/going right animations/bateye_hit_right_anim.png")
const DEATH := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Bateye/death animation/bateye_death_anim.png")

@export var chase_acceleration: float = 10.0
@export var recoil_speed: float = 180.0
@export var recoil_acceleration: float = 18.0
@export var recoil_duration: float = 0.45

var _recoil_time_left: float = 0.0
var _recoil_direction: Vector2 = Vector2.RIGHT
var _player_collision_exception: Node2D

func _ready() -> void:
	super()
	set_collision_mask_value(2, false)
	sprite.sprite_frames = _build_sprite_frames([
		{"name": &"idle", "texture": IDLE, "frames": 6, "fps": 8.0, "loop": true},
		{"name": &"run", "texture": RUN, "frames": 5, "fps": 10.0, "loop": true},
		{"name": &"attack", "texture": ATTACK, "frames": 4, "fps": 10.0, "loop": true},
		{"name": &"hit", "texture": HIT, "frames": 2, "fps": 12.0, "loop": false},
		{"name": &"death", "texture": DEATH, "frames": 6, "fps": 10.0, "loop": false},
	])
	_play_sprite(&"idle")

func _update_behavior(delta: float) -> void:
	_update_player_collision_exception()
	if _recoil_time_left > 0.0:
		_recoil_time_left = maxf(_recoil_time_left - delta, 0.0)
		velocity = velocity.lerp(_recoil_direction * recoil_speed, 1.0 - exp(-recoil_acceleration * delta))
		_set_facing(signi(int(velocity.x)))
		_play_sprite(&"run")
		move_and_slide()
		return

	if _has_target_in_range():
		var desired := _direction_to_target() * move_speed
		velocity = velocity.lerp(desired, 1.0 - exp(-chase_acceleration * delta))
		_face_target()
		_play_sprite(&"attack" if _touching_bodies.size() > 0 else &"run")
	else:
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-chase_acceleration * delta))
		_play_sprite(&"idle")
	move_and_slide()

func _on_contact_damage_dealt(body: Node2D) -> void:
	_recoil_direction = body.global_position.direction_to(global_position)
	if _recoil_direction.length_squared() == 0.0:
		_recoil_direction = Vector2(-facing_dir, 0.0)
	_recoil_time_left = recoil_duration

func _update_player_collision_exception() -> void:
	if target == null or not is_instance_valid(target) or target == _player_collision_exception:
		return
	if _player_collision_exception != null and is_instance_valid(_player_collision_exception):
		remove_collision_exception_with(_player_collision_exception)
	_player_collision_exception = target
	add_collision_exception_with(_player_collision_exception)
