@tool
class_name Character
extends CharacterBody2D

## Playable town character controlled locally by input and remotely by synced positions.

const ACTION_LEFT := &"left"
const ACTION_RIGHT := &"right"
const ACTION_UP := &"up"
const ACTION_DOWN := &"down"
# One walking speed for every player. Starts from Godot's character template; tune it on phones.
const SPEED_PX_PER_SEC := 300.0
# Higher follows the network position faster; lower looks smoother.
const CATCH_UP_SPEED_PER_SEC := 10.0
# The tail puts the body this far off-center in the art.
# The sprite shifts, never the collision shape.
const BODY_OFFSET_PX := 18.0

@export var display_name := "":
	set(value):
		display_name = value
		if is_node_ready():
			_apply_display_name()

@export var color_id := &"":
	set(value):
		color_id = value
		if is_node_ready():
			_apply_color()

var is_local: bool = false
var target_position := Vector2.ZERO
var _last_direction := "right"
# Empty until a level sets it, and then the camera keeps the limits from its scene.
var _camera_limits := Rect2i()

@onready var _character_sprite: AnimatedSprite2D = $Character
@onready var _camera: Camera2D = $Camera2D
@onready var _name_label: Label = $NameLabel


func _ready() -> void:
	_apply_display_name()
	_apply_color()
	if Engine.is_editor_hint():
		set_physics_process(false)
		return
	target_position = position
	# Only this phone's own character keeps its camera on.
	_camera.enabled = is_local
	if _camera_limits.has_area():
		_apply_camera_limits()


func _physics_process(delta: float) -> void:
	_process_movement()
	move_and_slide()
	_follow_target(delta)
	_play_remote_animation()


func _notification(what: int) -> void:
	if not Engine.is_editor_hint() or not is_node_ready():
		return
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		_character_sprite.material = null
	elif what == NOTIFICATION_EDITOR_POST_SAVE:
		_apply_color()


# The camera stops at these edges, so the player never sees past the level.
func set_camera_limits(limits: Rect2i) -> void:
	_camera_limits = limits
	if is_node_ready():
		_apply_camera_limits()


func set_color(new_color_id: StringName) -> void:
	color_id = new_color_id


func _apply_camera_limits() -> void:
	_camera.limit_left = _camera_limits.position.x
	_camera.limit_top = _camera_limits.position.y
	_camera.limit_right = _camera_limits.end.x
	_camera.limit_bottom = _camera_limits.end.y


func _apply_display_name() -> void:
	if Engine.is_editor_hint() and display_name.is_empty():
		return
	_name_label.text = display_name


func _apply_color() -> void:
	_character_sprite.material = CharacterColorMaterials.get_material(color_id)


func _process_movement() -> void:
	# Get the input direction and handle the movement/deceleration.
	if not is_local:
		return
	var direction := Input.get_vector(ACTION_LEFT, ACTION_RIGHT, ACTION_UP, ACTION_DOWN)
	velocity = direction.normalized() * SPEED_PX_PER_SEC

	_play_animation(direction)


func _play_animation(direction: Vector2) -> void:
	if direction.x > 0:
		_last_direction = "right"
		_character_sprite.play("walk")
	elif direction.x < 0:
		_last_direction = "left"
		_character_sprite.play("walk")
	elif direction.y > 0 or direction.y < 0:
		_character_sprite.play("walk")
	else:
		_character_sprite.play("idle")

	_character_sprite.flip_h = _last_direction == "left"
	_character_sprite.position.x = -BODY_OFFSET_PX if _last_direction == "right" else BODY_OFFSET_PX


func _follow_target(delta: float) -> void:
	if is_local:
		return
	var weight := 1.0 - exp(-CATCH_UP_SPEED_PER_SEC * delta)
	position = position.lerp(target_position, weight)


func _play_remote_animation() -> void:
	if is_local:
		return
	var direction: Vector2 = target_position - position
	if direction.length() < 1:
		direction = Vector2.ZERO
	_play_animation(direction)
