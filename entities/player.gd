class_name Player
extends Entity

const SPEED := 250.0
const JUMP_VELOCITY := -480.0
const PISTOL_FLIP_OFFSET_Y := 15.0

# Camera look-ahead: how far the camera can pan toward the cursor (pixels)
const CAMERA_MAX_OFFSET := 450
# Fraction of the mouse distance applied as camera offset (0.0–1.0)
const CAMERA_LOOK_STRENGTH := 0.25

# Values below 1.0 zoom out (e.g. 0.5 shows twice as much world)
@export var camera_zoom: float = 1.0

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

@onready var _body: Sprite2D = $Body
@onready var _arm: Sprite2D = $Body/Arm
@onready var _pistol: Sprite2D = $Body/Arm/Pistol
@onready var _camera: Camera2D = $Camera2D

func _ready() -> void:
	super()
	_camera.zoom = Vector2.ONE * camera_zoom

func _process(_delta: float) -> void:
	_aim_at_mouse()
	_update_camera()

func _physics_process(delta: float) -> void:
	super(delta)
	if not is_on_floor():
		velocity.y += _gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	velocity.x = Input.get_axis("move_left", "move_right") * SPEED
	move_and_slide()

func _aim_at_mouse() -> void:
	var mouse_pos := get_global_mouse_position()
	_arm.global_rotation = _arm.global_position.angle_to_point(mouse_pos)
	var facing_left := mouse_pos.x < global_position.x
	_arm.position.y = -PISTOL_FLIP_OFFSET_Y if facing_left else 0.0
	_body.flip_h = facing_left
	_pistol.flip_v = facing_left
	_pistol.position.y = PISTOL_FLIP_OFFSET_Y if facing_left else (PISTOL_FLIP_OFFSET_Y - 35)

func _update_camera() -> void:
	var mouse_offset := get_global_mouse_position() - global_position
	_camera.offset = (mouse_offset * CAMERA_LOOK_STRENGTH).limit_length(CAMERA_MAX_OFFSET)

func _die() -> void:
	super()
