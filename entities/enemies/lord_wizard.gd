class_name LordWizard
extends Enemy

enum BossState { DORMANT, INTRO_EMERGING, PHASE_1, PHASE_2, DEATH }
enum MovementState { ORBIT_FOLLOW, REPOSITION, DRIFT_BACK }
enum AttackState { IDLE_COOLDOWN, WINDUP, SINGLE_ORB, TRIPLE_BURST, RECOVERY }
enum SummonState { SUMMON_READY, SUMMON_WINDUP, SPAWN_BATEYES, SUMMON_COOLDOWN }

const WIN_SCREEN:= preload("res://scenes/ui/win_screen.tscn")
const IDLE := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Boss/static-vertical-idle-effect sprites/lord_wizard_idle_anim.png")
const BEFORE_EMERGING := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Boss/static-vertical-idle-effect sprites/lord_wizard_before_emerging_anim.png")
const EMERGING := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Boss/facing right animations/lord_wizard_emerging_right_anim.png")
const ATTACK := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Boss/facing right animations/lord_wizard_attack_00_right_anim.png")
const HIT := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Boss/facing right animations/lord_wizard_hit_right_anim.png")
const DEATH := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Boss/static-vertical-idle-effect sprites/lord_wizard_death_anim.png")
const PROJECTILE_SCENE := preload("res://entities/enemies/boss_orb_projectile.tscn")
const BATEYE_SCENE := preload("res://entities/enemies/bateye.tscn")

@export var activation_range: float = 330.0
@export var orbit_radius: float = 150.0
@export var safe_distance: float = 88.0
@export var orbit_reposition_interval: float = 2.2
@export var phase_1_speed: float = 72.0
@export var phase_2_speed: float = 92.0
@export var attack_cooldown_phase_1: float = 1.9
@export var attack_cooldown_phase_2: float = 1.25
@export var summon_cooldown_phase_1: float = 7.0
@export var summon_cooldown_phase_2: float = 4.8
@export var summoned_bateye_cap: int = 4
@export var summoned_bateyes_per_cast: int = 2
@export var projectile_damage: float = 13.0
@export var projectile_speed: float = 100.0
@export var projectile_element: ElementSystem.Element = ElementSystem.Element.EARTH
@export var cast_offset: Vector2 = Vector2(24.0, -8.0)
@export var shot_gap: float = 0.16
@export var burst_gap: float = 0.45

var boss_state: BossState = BossState.DORMANT
var movement_state: MovementState = MovementState.ORBIT_FOLLOW
var attack_state: AttackState = AttackState.IDLE_COOLDOWN
var summon_state: SummonState = SummonState.SUMMON_COOLDOWN

var _orbit_angle: float = 0.0
var _reposition_time_left: float = 0.0
var _attack_cooldown_left: float = 1.0
var _summon_cooldown_left: float = 2.6
var _attack_busy: bool = false
var _summon_busy: bool = false
var _intro_busy: bool = false
var _death_started: bool = false
var _summoned_bateyes: Array[Bateye] = []
var _rng := RandomNumberGenerator.new()

@onready var _boss_hud = $BossHUD/BossHealthBar

func _ready() -> void:
	super()
	add_to_group("bosses")
	set_collision_mask_value(2, false)
	health_changed.connect(_boss_hud.refresh_health)
	_boss_hud.refresh_health(current_health, max_health)
	move_speed = phase_1_speed
	sprite.sprite_frames = _build_sprite_frames([
		{"name": &"idle", "texture": IDLE, "frames": 6, "fps": 8.0, "loop": true},
		{"name": &"before_emerging", "texture": BEFORE_EMERGING, "frames": 24, "fps": 14.0, "loop": false},
		{"name": &"emerging", "texture": EMERGING, "frames": 8, "fps": 12.0, "loop": false},
		{"name": &"attack", "texture": ATTACK, "frames": 10, "fps": 12.0, "loop": false},
		{"name": &"summon", "texture": ATTACK, "frames": 10, "fps": 10.0, "loop": false},
		{"name": &"hit", "texture": HIT, "frames": 5, "fps": 12.0, "loop": false},
		{"name": &"death", "texture": DEATH, "frames": 15, "fps": 11.0, "loop": false},
	])
	_rng.randomize()
	_pick_new_orbit_offset()
	_play_sprite(&"before_emerging")
	sprite.pause()

func _update_behavior(delta: float) -> void:
	_cleanup_summons()
	if boss_state == BossState.DEATH:
		velocity = velocity.move_toward(Vector2.ZERO, move_speed * 4.0 * delta)
		move_and_slide()
		return
	if target == null or not is_instance_valid(target):
		velocity = velocity.move_toward(Vector2.ZERO, phase_1_speed * delta)
		move_and_slide()
		return

	match boss_state:
		BossState.DORMANT:
			_update_dormant()
		BossState.INTRO_EMERGING:
			velocity = velocity.move_toward(Vector2.ZERO, phase_1_speed * delta)
			move_and_slide()
		BossState.PHASE_1, BossState.PHASE_2:
			_update_phase(delta)

func take_damage(amount: float, element: ElementSystem.Element = ElementSystem.Element.EARTH) -> void:
	if boss_state == BossState.DORMANT or boss_state == BossState.INTRO_EMERGING:
		return
	super.take_damage(amount, element)

func _update_dormant() -> void:
	if _has_target_in_range(activation_range) and not _intro_busy:
		_start_intro()

func _start_intro() -> void:
	_intro_busy = true
	boss_state = BossState.INTRO_EMERGING
	await _play_animation_and_wait(&"before_emerging")
	if is_dead:
		return
	await _play_animation_and_wait(&"emerging")
	if is_dead:
		return
	_boss_hud.show_bar()
	boss_state = BossState.PHASE_1
	attack_state = AttackState.IDLE_COOLDOWN
	summon_state = SummonState.SUMMON_COOLDOWN
	_attack_cooldown_left = 0.8
	_summon_cooldown_left = 2.8
	_intro_busy = false
	_play_sprite(&"idle")

func _update_phase(delta: float) -> void:
	if boss_state == BossState.PHASE_1 and current_health <= max_health * 0.5:
		boss_state = BossState.PHASE_2

	move_speed = phase_2_speed if boss_state == BossState.PHASE_2 else phase_1_speed
	_update_movement(delta)
	_update_attack(delta)
	_update_summon(delta)

func _update_movement(delta: float) -> void:
	_reposition_time_left = maxf(_reposition_time_left - delta, 0.0)
	var to_player := target.global_position - global_position
	var distance := to_player.length()

	if distance < safe_distance:
		movement_state = MovementState.DRIFT_BACK
	elif _reposition_time_left <= 0.0:
		movement_state = MovementState.REPOSITION
		_pick_new_orbit_offset()
	else:
		movement_state = MovementState.ORBIT_FOLLOW

	var desired_velocity := Vector2.ZERO
	if movement_state == MovementState.DRIFT_BACK and distance > 0.0:
		desired_velocity = -to_player.normalized() * move_speed
	else:
		var desired_position := target.global_position + Vector2.from_angle(_orbit_angle) * orbit_radius
		desired_velocity = global_position.direction_to(desired_position) * move_speed
		if global_position.distance_to(desired_position) < 10.0:
			desired_velocity *= 0.25

	velocity = velocity.lerp(desired_velocity, 1.0 - exp(-7.0 * delta))
	_face_target()
	if not _attack_busy and not _summon_busy:
		_play_sprite(&"idle")
	move_and_slide()

func _pick_new_orbit_offset() -> void:
	_orbit_angle = _rng.randf_range(0.0, TAU)
	_reposition_time_left = orbit_reposition_interval

func _update_attack(delta: float) -> void:
	if _attack_busy:
		return
	_attack_cooldown_left = maxf(_attack_cooldown_left - delta, 0.0)
	if _attack_cooldown_left > 0.0:
		attack_state = AttackState.IDLE_COOLDOWN
		return
	if _rng.randf() < 0.55:
		_start_triple_burst()
	else:
		_start_single_orb()

func _start_single_orb() -> void:
	_attack_busy = true
	attack_state = AttackState.WINDUP
	_play_sprite(&"attack")
	await get_tree().create_timer(0.32).timeout
	if _can_continue_attack():
		attack_state = AttackState.SINGLE_ORB
		_fire_orb()
	await get_tree().create_timer(0.28).timeout
	_finish_attack()

func _start_triple_burst() -> void:
	_attack_busy = true
	attack_state = AttackState.WINDUP
	_play_sprite(&"attack")
	await get_tree().create_timer(0.28).timeout
	if not _can_continue_attack():
		_finish_attack()
		return
	attack_state = AttackState.TRIPLE_BURST
	for burst_index in 3:
		for shot_index in 3:
			if not _can_continue_attack():
				_finish_attack()
				return
			_fire_orb()
			if shot_index < 2:
				await get_tree().create_timer(shot_gap).timeout
		if burst_index < 2:
			await get_tree().create_timer(burst_gap).timeout
	await get_tree().create_timer(0.18).timeout
	_finish_attack()

func _can_continue_attack() -> bool:
	return not is_dead and (boss_state == BossState.PHASE_1 or boss_state == BossState.PHASE_2) and target != null and is_instance_valid(target)

func _finish_attack() -> void:
	attack_state = AttackState.RECOVERY
	_attack_cooldown_left = attack_cooldown_phase_2 if boss_state == BossState.PHASE_2 else attack_cooldown_phase_1
	_attack_busy = false
	if not _summon_busy and boss_state != BossState.DEATH:
		_play_sprite(&"idle")

func _fire_orb() -> void:
	_face_target()
	var projectile := PROJECTILE_SCENE.instantiate() as EnemyProjectile
	projectile.speed = projectile_speed
	var offset := Vector2(cast_offset.x * facing_dir, cast_offset.y)
	projectile.launch(global_position + offset, global_position.direction_to(target.global_position), self, projectile_damage, projectile_element)
	get_tree().current_scene.add_child(projectile)

func _update_summon(delta: float) -> void:
	if _summon_busy:
		return
	_summon_cooldown_left = maxf(_summon_cooldown_left - delta, 0.0)
	if _summon_cooldown_left > 0.0:
		summon_state = SummonState.SUMMON_COOLDOWN
		return
	if _summoned_bateyes.size() >= summoned_bateye_cap:
		summon_state = SummonState.SUMMON_READY
		_summon_cooldown_left = 0.5
		return
	_start_summon()

func _start_summon() -> void:
	_summon_busy = true
	summon_state = SummonState.SUMMON_WINDUP
	if not _attack_busy:
		_play_sprite(&"summon")
	await get_tree().create_timer(0.55).timeout
	if not is_dead and (boss_state == BossState.PHASE_1 or boss_state == BossState.PHASE_2):
		summon_state = SummonState.SPAWN_BATEYES
		_spawn_bateyes()
	summon_state = SummonState.SUMMON_COOLDOWN
	_summon_cooldown_left = summon_cooldown_phase_2 if boss_state == BossState.PHASE_2 else summon_cooldown_phase_1
	_summon_busy = false
	if not _attack_busy and boss_state != BossState.DEATH:
		_play_sprite(&"idle")

func _spawn_bateyes() -> void:
	var available_slots := summoned_bateye_cap - _summoned_bateyes.size()
	var spawn_count := mini(summoned_bateyes_per_cast, available_slots)
	for index in spawn_count:
		var bateye := BATEYE_SCENE.instantiate() as Bateye
		get_tree().current_scene.add_child(bateye)
		bateye.global_position = _get_bateye_spawn_position(index)
		bateye.detection_range = 900.0
		bateye.move_speed = 64.0 if boss_state == BossState.PHASE_1 else 74.0
		_summoned_bateyes.append(bateye)

func _get_bateye_spawn_position(index: int) -> Vector2:
	if target == null or not is_instance_valid(target):
		return global_position
	var side := -1.0 if index % 2 == 0 else 1.0
	if _rng.randf() < 0.5:
		return target.global_position + Vector2(side * _rng.randf_range(190.0, 250.0), _rng.randf_range(-130.0, -70.0))
	return global_position + Vector2(side * _rng.randf_range(48.0, 88.0), _rng.randf_range(-40.0, 40.0))

func _cleanup_summons() -> void:
	for index in range(_summoned_bateyes.size() - 1, -1, -1):
		if not is_instance_valid(_summoned_bateyes[index]) or _summoned_bateyes[index].is_dead:
			_summoned_bateyes.remove_at(index)

func _play_animation_and_wait(animation_name: StringName) -> void:
	_play_sprite(animation_name)
	if sprite == null:
		return
	while sprite.animation == animation_name and sprite.is_playing():
		await sprite.animation_finished

func _die() -> void:
	if _death_started:
		return
	_death_started = true
	_boss_hud.hide_bar()
	boss_state = BossState.DEATH
	attack_state = AttackState.RECOVERY
	summon_state = SummonState.SUMMON_COOLDOWN
	_attack_busy = false
	_summon_busy = false
	velocity = Vector2.ZERO
	
	super()

func _on_death_animation_finished() -> void:
	if sprite.animation == &"death":
		_show_win_screen()
		queue_free()

func _show_win_screen() -> void:
	if get_tree().current_scene.has_node("WinScreen"):
		return
	var screen := WIN_SCREEN.instantiate()
	get_tree().current_scene.add_child(screen)
	get_tree().paused = true
