class_name EnemyProjectile
extends Area2D

@export var speed: float = 115.0
@export var damage: float = 12.0
@export var lifetime: float = 3.0
@export var element: ElementSystem.Element = ElementSystem.Element.EARTH

var direction: Vector2 = Vector2.RIGHT
var caster: Node
var _age: float = 0.0

@onready var sprite: AnimatedSprite2D = $Sprite

const ORB := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Enemies/Magician/effects/magician_attack_orb_anim.png")

func _init() -> void:
	visible = false

func _ready() -> void:
	set_collision_mask_value(2, false)
	body_entered.connect(_on_body_entered)
	sprite.sprite_frames = _build_sprite_frames(ORB, 4, 12.0)
	sprite.play(&"fly")

func launch(from_position: Vector2, launch_direction: Vector2, launch_caster: Node, launch_damage: float, launch_element: ElementSystem.Element) -> void:
	global_position = from_position
	direction = launch_direction.normalized() if launch_direction.length_squared() > 0.0 else Vector2.RIGHT
	caster = launch_caster
	damage = launch_damage
	element = launch_element
	visible = true

func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	global_position += direction * speed * delta

func _on_body_entered(body: Node2D) -> void:
	if body == caster:
		return
	if body is Enemy:
		return
	if body is Player:
		body.take_damage(damage, element)
		queue_free()

func _build_sprite_frames(strip: Texture2D, frame_count: int, fps: float) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	frames.add_animation(&"fly")
	frames.set_animation_speed(&"fly", fps)
	frames.set_animation_loop(&"fly", true)
	var frame_width := int(strip.get_width() / frame_count)
	for frame_index in frame_count:
		var frame_texture := AtlasTexture.new()
		frame_texture.atlas = strip
		frame_texture.region = Rect2(frame_index * frame_width, 0, frame_width, strip.get_height())
		frames.add_frame(&"fly", frame_texture)
	return frames
