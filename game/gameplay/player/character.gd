class_name Character
extends CharacterBody2D

const SPEED: float = 300.0
const CATCH_UP_SPEED: int = 10

@onready var character_sprite: AnimatedSprite2D = $Character
@onready var _camera: Camera2D = $Camera2D

var last_direction: String = "right"
var is_local: bool = false
var target_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	target_position = position
	# Only this phone's own character keeps its camera on.
	_camera.enabled = is_local

func _physics_process(delta: float) -> void:
	process_movement()
	move_and_slide()
	follow_target(delta)
	play_remote_animation()


func process_movement() -> void:
	# Get the input direction and handle the movement/deceleration.
	if not is_local:
		return
	var direction := Input.get_vector("left", "right","up","down")
	velocity = direction.normalized() * SPEED
	
	play_animation(direction)


func play_animation(direction: Vector2) -> void:
	if direction.x > 0:
		last_direction = "right"
		character_sprite.play("walk_right")
	elif direction.x < 0:
		last_direction = "left"
		character_sprite.play("walk_left")
	elif direction.y > 0 or direction.y < 0:
		character_sprite.play("walk_"+ last_direction)
	else:
		character_sprite.play("idle_"+last_direction)


func follow_target(delta: float)-> void:
	if is_local:
		return
	var weight: float = 1 - exp(- CATCH_UP_SPEED * delta)
	position = position.lerp(target_position, weight)


func play_remote_animation()-> void:
	if is_local:
		return
	var direction: Vector2 = target_position - position
	if direction.length() < 1:
		direction = Vector2.ZERO
	play_animation(direction)
