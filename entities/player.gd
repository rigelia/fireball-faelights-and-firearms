class_name Player
extends Entity

const GAME_OVER_SCREEN := preload("res://scenes/ui/game_over_screen.tscn")

const SPEED := 120.0
const JUMP_VELOCITY := -250.0
const PISTOL_FLIP_OFFSET_Y := 1.50
const WALL_LATCH_FALL_SPEED := 0.0
const WALL_JUMP_PUSH_SPEED := 180.0
const DROP_THROUGH_TIME := 0.2

const CAMERA_MAX_OFFSET := 90
const CAMERA_LOOK_STRENGTH := 0.30
const CAMERA_SMOOTH_SPEED := 8.0
const CAMERA_MOUSE_DEADZONE := 40.0

var LASER_TRAIL_COLORS: Dictionary = {
	ElementSystem.Element.FIRE:      Color(1.0, 0.35, 0.05),
	ElementSystem.Element.WATER:     Color(0.2, 0.55, 1.0),
	ElementSystem.Element.LIGHTNING: Color(1.0, 0.97, 0.2),
	ElementSystem.Element.EARTH:     Color(0.5, 0.75, 0.2),
}
const LASER_TRAIL_DURATION := 0.3

@export var camera_zoom: float = 1.0
@export var clip_size: int = 10
@export var reload_time: float = 1.5
@export var base_damage: float = 10.0
@export_range(1, 32) var one_way_platform_layer: int = 2

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

var _ammo: int
var _is_reloading: bool = false
var _reload_timer: float = 0.0
var _current_element: ElementSystem.Element = ElementSystem.Element.EARTH
var _next_element: ElementSystem.Element = ElementSystem.Element.EARTH
var _double_jump_available: bool = true
var _wall_jump_locked_input_direction: float = 0.0
var _wall_jump_push_direction: float = 0.0
var _dropping_through_platform: bool = false
var _platform_being_dropped_through: TileMapLayer

@onready var _body: Sprite2D = $Body
@onready var _arm: Sprite2D = $Body/Arm
@onready var _pistol: Sprite2D = $Body/Arm/Pistol
@onready var _camera: Camera2D = $Camera2D
@onready var _gun_hud: Node2D = $GunHUD
@onready var _screen_hud = $ScreenHUD/PlayerHUD
@onready var _double_jump_cloud: GPUParticles2D = $DoubleJumpCloud
@onready var _muzzle_flash: GPUParticles2D = $Body/Arm/Pistol/MuzzleFlash
@onready var _bullet_trail: GPUParticles2D = $Body/Arm/Pistol/BulletTrail

func _ready() -> void:
	super()
	add_to_group("player")
	set_collision_mask_value(one_way_platform_layer, true)
	_camera.zoom = Vector2.ONE * camera_zoom
	_ammo = clip_size
	health_changed.connect(_screen_hud.refresh_health)
	_screen_hud.refresh_health(current_health, max_health)
	_update_hud()

func _process(delta: float) -> void:
	if is_dead:
		return
	_aim_at_mouse()
	_update_camera()
	if _is_reloading:
		_reload_timer += delta
		_update_hud()
		if _reload_timer >= reload_time:
			_finish_reload()

func _physics_process(delta: float) -> void:
	super(delta)
	if is_dead:
		velocity = Vector2.ZERO
		return
	var raw_input_axis := Input.get_axis("move_left", "move_right")
	var input_axis := _get_wall_jump_limited_input_axis(raw_input_axis)
	var wall_latching := _is_wall_latching(input_axis)
	var wall_normal := get_wall_normal() if wall_latching else Vector2.ZERO
	if is_on_floor():
		_double_jump_available = true
		_clear_wall_jump_control_lock()
	elif wall_latching and _is_wall_jump_control_locked():
		_clear_wall_jump_control_lock()
	if not is_on_floor():
		velocity.y += _gravity * delta
		if wall_latching:
			velocity.y = min(velocity.y, WALL_LATCH_FALL_SPEED)
	if Input.is_action_just_pressed("jump"):
		if is_on_floor():
			velocity.y = JUMP_VELOCITY
		elif wall_latching:
			velocity.y = JUMP_VELOCITY
			_wall_jump_push_direction = signf(wall_normal.x)
			_wall_jump_locked_input_direction = -signf(wall_normal.x)
		elif _double_jump_available:
			velocity.y = JUMP_VELOCITY
			_double_jump_available = false
			_emit_double_jump_cloud()
	var one_way_platform := _get_one_way_platform_floor()
	if Input.is_action_just_pressed("drop_down") and one_way_platform != null:
		_drop_through_platform(one_way_platform)
	if _is_wall_jump_control_locked():
		velocity.x = _wall_jump_push_direction * WALL_JUMP_PUSH_SPEED
	else:
		velocity.x = input_axis * SPEED
	move_and_slide()

func _is_wall_latching(input_axis: float) -> bool:
	if is_on_floor() or not is_on_wall_only() or is_zero_approx(input_axis):
		return false
	var wall_normal := get_wall_normal()
	return signf(input_axis) == -signf(wall_normal.x)

func _get_wall_jump_limited_input_axis(input_axis: float) -> float:
	if is_zero_approx(_wall_jump_locked_input_direction) or is_zero_approx(input_axis):
		return input_axis
	if signf(input_axis) == _wall_jump_locked_input_direction:
		return 0.0
	return input_axis

func _is_wall_jump_control_locked() -> bool:
	return not is_zero_approx(_wall_jump_push_direction)

func _clear_wall_jump_control_lock() -> void:
	_wall_jump_push_direction = 0.0
	_wall_jump_locked_input_direction = 0.0

func _get_one_way_platform_floor() -> TileMapLayer:
	if not is_on_floor():
		return null
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		if collision.get_normal().dot(Vector2.UP) < 0.7:
			continue
		var collider := collision.get_collider()
		if collider is TileMapLayer:
			if collider.name == "Platform":
				return collider
			if collider.has_method("get_collision_layer_value") and collider.get_collision_layer_value(one_way_platform_layer):
				return collider
	return null

func _drop_through_platform(platform: TileMapLayer) -> void:
	if _dropping_through_platform:
		return
	_dropping_through_platform = true
	_platform_being_dropped_through = platform
	platform.collision_enabled = false
	await get_tree().create_timer(DROP_THROUGH_TIME).timeout
	if is_instance_valid(_platform_being_dropped_through):
		_platform_being_dropped_through.collision_enabled = true
	_platform_being_dropped_through = null
	_dropping_through_platform = false

func _input(event: InputEvent) -> void:
	if is_dead:
		return
	if event.is_action_pressed("shoot"):
		_try_shoot()
	elif event.is_action_pressed("reload") and not _is_reloading:
		_start_reload()
	_handle_element_select(event)

func _try_shoot() -> void:
	if _is_reloading or _ammo <= 0:
		return
	_ammo -= 1
	_fire_hitscan()
	_emit_muzzle_particles()
	_update_hud()
	if _ammo <= 0:
		_start_reload()

func _emit_muzzle_particles() -> void:
	_muzzle_flash.restart()
	_bullet_trail.restart()

func _emit_double_jump_cloud() -> void:
	_double_jump_cloud.restart()

func _fire_hitscan() -> void:
	var space := get_world_2d().direct_space_state
	var facing_left := get_global_mouse_position().x < global_position.x
	var from := _arm.global_position + Vector2.from_angle(_arm.global_rotation) * 14.0 + Vector2(0.0, -3.0)
	var direction := (get_global_mouse_position() - from).normalized()
	var to := from + direction * 2000.0
	var excluded_rids: Array[RID] = [self.get_rid()]
	var hit := _find_hitscan_damage_target(space, from, to, excluded_rids)
	var end_point: Vector2 = hit.position if hit else to
	if hit:
		hit.collider.take_damage(base_damage, _current_element)
	_spawn_laser_trail(from, end_point)

func _find_hitscan_damage_target(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2, excluded_rids: Array[RID]) -> Dictionary:
	while true:
		var query := PhysicsRayQueryParameters2D.create(from, to)
		query.exclude = excluded_rids
		query.collision_mask = collision_mask
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return {}
		if hit.collider.has_method("take_damage"):
			return hit
		excluded_rids.append(hit.rid)
	return {}

func _spawn_laser_trail(from: Vector2, to: Vector2) -> void:
	var line := Line2D.new()
	line.add_point(from)
	line.add_point(to)
	line.width = 1.5
	line.default_color = LASER_TRAIL_COLORS.get(_current_element, Color.WHITE)
	get_tree().current_scene.add_child(line)
	var tween := line.create_tween()
	tween.tween_property(line, "modulate:a", 0.0, LASER_TRAIL_DURATION)
	tween.tween_callback(line.queue_free)

func _start_reload() -> void:
	_is_reloading = true
	_reload_timer = 0.0
	_update_hud()

func _finish_reload() -> void:
	_is_reloading = false
	_reload_timer = 0.0
	_ammo = clip_size
	_current_element = _next_element
	_update_hud()

func _handle_element_select(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var prev := _next_element
	match event.keycode:
		KEY_1: _next_element = ElementSystem.Element.EARTH
		KEY_2: _next_element = ElementSystem.Element.FIRE
		KEY_3: _next_element = ElementSystem.Element.WATER
		KEY_4: _next_element = ElementSystem.Element.LIGHTNING
	if _next_element != prev:
		_update_hud()

func _update_hud() -> void:
	var progress := _reload_timer / reload_time if reload_time > 0.0 else 1.0
	_gun_hud.refresh(_ammo, clip_size, _is_reloading, progress, _current_element, _next_element)
	_screen_hud.refresh_elements(_current_element, _next_element)

func _aim_at_mouse() -> void:
	var mouse_pos := get_global_mouse_position()
	_arm.global_rotation = _arm.global_position.angle_to_point(mouse_pos)
	var facing_left := mouse_pos.x < global_position.x
	_arm.position.y = -PISTOL_FLIP_OFFSET_Y if facing_left else 0.0
	_body.flip_h = facing_left
	_pistol.flip_v = facing_left
	_muzzle_flash.position.y = -8 if facing_left else -12
	_bullet_trail.position.y = -8 if facing_left else -12

func _update_camera() -> void:
	var mouse_offset := get_global_mouse_position() - global_position
	var dist := mouse_offset.length()
	var target := Vector2.ZERO
	if dist > CAMERA_MOUSE_DEADZONE:
		var effective := (dist - CAMERA_MOUSE_DEADZONE) / dist
		target = (mouse_offset * effective * CAMERA_LOOK_STRENGTH).limit_length(CAMERA_MAX_OFFSET)
	_camera.offset = _camera.offset.lerp(target, 1.0 - exp(-CAMERA_SMOOTH_SPEED * get_process_delta_time()))

func _die() -> void:
	super()
	velocity = Vector2.ZERO
	set_process_input(false)
	_show_game_over_screen()

func _show_game_over_screen() -> void:
	if get_tree().current_scene.has_node("GameOverScreen"):
		return
	var screen := GAME_OVER_SCREEN.instantiate()
	get_tree().current_scene.add_child(screen)
	get_tree().paused = true
