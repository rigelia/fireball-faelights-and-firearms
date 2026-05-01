class_name Enemy
extends Entity

@export var target_group: StringName = &"player"
@export var move_speed: float = 45.0
@export var detection_range: float = 350
@export var contact_damage: float = 10.0
@export var contact_damage_cooldown: float = 0.8
@export var contact_element: ElementSystem.Element = ElementSystem.Element.EARTH
@export var element_flash_duration: float = 0.18

var target: Node2D
var facing_dir: int = 1
var _touching_bodies: Array[Node2D] = []
var _contact_cooldown_left: float = 0.0
var _element_flash_tween: Tween

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var contact_area: Area2D = $ContactArea

func _ready() -> void:
	super()
	add_to_group("enemies")
	contact_area.body_entered.connect(_on_contact_body_entered)
	contact_area.body_exited.connect(_on_contact_body_exited)
	_find_target()

func _physics_process(delta: float) -> void:
	super(delta)
	if is_dead:
		return
	if target == null or not is_instance_valid(target):
		_find_target()
	_contact_cooldown_left = maxf(_contact_cooldown_left - delta, 0.0)
	_update_behavior(delta)
	_apply_contact_damage()

func take_damage(amount: float, element: ElementSystem.Element = ElementSystem.Element.EARTH) -> void:
	var was_dead := is_dead
	super.take_damage(amount, element)
	if not was_dead:
		_flash_assigned_element()
	if not was_dead and not is_dead:
		_play_hit()

func _update_behavior(_delta: float) -> void:
	pass

func _find_target() -> void:
	target = get_tree().get_first_node_in_group(target_group) as Node2D
	if target != null:
		return
	target = _find_player(get_tree().current_scene)

func _find_player(node: Node) -> Node2D:
	if node is Player:
		return node
	for child in node.get_children():
		var found := _find_player(child)
		if found != null:
			return found
	return null

func _has_target_in_range(range: float = detection_range) -> bool:
	return target != null and is_instance_valid(target) and global_position.distance_to(target.global_position) <= range

func _direction_to_target() -> Vector2:
	if target == null or not is_instance_valid(target):
		return Vector2.ZERO
	return global_position.direction_to(target.global_position)

func _face_target() -> void:
	if target == null or not is_instance_valid(target):
		return
	_set_facing(signi(int(target.global_position.x - global_position.x)))

func _set_facing(direction: int) -> void:
	if direction == 0:
		return
	facing_dir = 1 if direction > 0 else -1
	sprite.flip_h = facing_dir < 0

func _apply_contact_damage() -> void:
	if _contact_cooldown_left > 0.0:
		return
	for body in _touching_bodies:
		if is_instance_valid(body) and body.has_method("take_damage"):
			body.take_damage(contact_damage, contact_element)
			_contact_cooldown_left = contact_damage_cooldown
			_on_contact_damage_dealt(body)
			return

func _on_contact_body_entered(body: Node2D) -> void:
	if not (body is Player):
		return
	if not _touching_bodies.has(body):
		_touching_bodies.append(body)

func _on_contact_body_exited(body: Node2D) -> void:
	_touching_bodies.erase(body)

func _on_contact_damage_dealt(_body: Node2D) -> void:
	pass

func _flash_assigned_element() -> void:
	if sprite == null:
		return
	if _element_flash_tween:
		_element_flash_tween.kill()
	sprite.modulate = ElementSystem.get_color(entity_element)
	_element_flash_tween = create_tween()
	_element_flash_tween.tween_property(sprite, "modulate", Color.WHITE, element_flash_duration)

func _play_hit() -> void:
	_play_sprite(&"hit")

func _die() -> void:
	super()
	velocity = Vector2.ZERO
	set_physics_process(false)
	if contact_area:
		contact_area.monitoring = false
		contact_area.monitorable = false
	if sprite:
		_play_sprite(&"death")
		if not sprite.animation_finished.is_connected(_on_death_animation_finished):
			sprite.animation_finished.connect(_on_death_animation_finished)
	else:
		queue_free()

func _on_death_animation_finished() -> void:
	if sprite.animation == &"death":
		queue_free()

func _play_sprite(animation_name: StringName) -> void:
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation(animation_name):
		if sprite.animation != animation_name or not sprite.is_playing():
			sprite.play(animation_name)

func _build_sprite_frames(definitions: Array[Dictionary]) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for definition in definitions:
		var animation_name: StringName = definition["name"]
		var strip: Texture2D = definition["texture"]
		var frame_count: int = max(definition["frames"], 1)
		var fps: float = definition.get("fps", 8.0)
		var loops: bool = definition.get("loop", true)
		var frame_width := int(strip.get_width() / frame_count)
		var frame_height := strip.get_height()
		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, fps)
		frames.set_animation_loop(animation_name, loops)
		for frame_index in frame_count:
			var frame_texture := AtlasTexture.new()
			frame_texture.atlas = strip
			frame_texture.region = Rect2(frame_index * frame_width, 0, frame_width, frame_height)
			frames.add_frame(animation_name, frame_texture)
	return frames
