@tool
class_name CityParallaxBackground
extends Node2D

const LAYER_TEXTURES := [
	preload("res://assets/background/1.png"),
	preload("res://assets/background/2.png"),
	preload("res://assets/background/3.png"),
	preload("res://assets/background/4.png"),
	preload("res://assets/background/5.png"),
]

const LAYER_FACTORS := [0.08, 0.16, 0.26, 0.38, 0.52]
const LAYER_OFFSETS := [
	Vector2(0.0, 0.0),
	Vector2(0.0, 0.0),
	Vector2(0.0, 0.0),
	Vector2(0.0, 0.0),
	Vector2(0.0, 0.0),
]

@export_range(1, 4, 1) var horizontal_repeats: int = 3 : set = set_horizontal_repeats
@export var follow_camera: bool = true
@export var camera_path: NodePath
@export var background_offset: Vector2 = Vector2(0.0, -162.0)
@export var background_scale: float = 1.3 : set = set_background_scale

var _follow_target: Node2D
var _layer_nodes: Array[Node2D] = []
var _origin_camera_position: Vector2 = Vector2.ZERO
var _has_origin_camera_position: bool = false

func _ready() -> void:
	z_index = -1000
	_build_layers()
	_find_follow_target()
	_update_layers()

func _process(_delta: float) -> void:
	if follow_camera:
		if _follow_target == null or not is_instance_valid(_follow_target):
			_find_follow_target()
		_update_layers()

func set_horizontal_repeats(value: int) -> void:
	horizontal_repeats = maxi(value, 1)
	_build_layers()
	_update_layers()

func set_background_scale(value: float) -> void:
	background_scale = maxf(value, 0.1)
	for layer in _layer_nodes:
		layer.scale = Vector2.ONE * background_scale
	_update_layers()

func _build_layers() -> void:
	for child in get_children():
		child.queue_free()
	_layer_nodes.clear()

	for layer_index in LAYER_TEXTURES.size():
		var layer := Node2D.new()
		layer.name = "Layer%d" % [layer_index + 1]
		layer.z_index = layer_index
		layer.scale = Vector2.ONE * background_scale
		add_child(layer)
		_layer_nodes.append(layer)

		var texture: Texture2D = LAYER_TEXTURES[layer_index]
		var texture_width := float(texture.get_width())
		for repeat_index in range(-horizontal_repeats, horizontal_repeats + 1):
			var sprite := Sprite2D.new()
			sprite.name = "Tile%d" % [repeat_index + horizontal_repeats + 1]
			sprite.centered = false
			sprite.texture = texture
			sprite.position = Vector2(texture_width * repeat_index, 0.0)
			layer.add_child(sprite)

func _find_follow_target() -> void:
	if get_viewport() != null:
		var viewport_camera := get_viewport().get_camera_2d()
		if viewport_camera != null:
			_follow_target = viewport_camera
			return
	if camera_path != NodePath("") and has_node(camera_path):
		var configured_target := get_node(camera_path) as Node2D
		if configured_target != null:
			_follow_target = configured_target

func _update_layers() -> void:
	var camera_position := Vector2.ZERO
	if follow_camera and _follow_target != null and is_instance_valid(_follow_target):
		camera_position = _follow_target.global_position
	if not _has_origin_camera_position:
		_origin_camera_position = camera_position
		_has_origin_camera_position = true

	for layer_index in _layer_nodes.size():
		var layer := _layer_nodes[layer_index]
		var texture_width := float(LAYER_TEXTURES[layer_index].get_width()) * background_scale
		var factor: float = LAYER_FACTORS[layer_index]
		var camera_delta := camera_position - _origin_camera_position
		var wrapped_x := fposmod(camera_delta.x * factor, texture_width)
		var target_position := Vector2(
			camera_position.x + background_offset.x - wrapped_x,
			camera_position.y + background_offset.y
		)
		layer.global_position = target_position + LAYER_OFFSETS[layer_index]
