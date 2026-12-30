extends Control

## Visual showcase for all 6 character colours, animations, head icons, and game backdrops.

const BACKDROP_GRASS := Color("#9baa40")
const BACKDROP_ROAD := Color("#786e55")
const BACKDROP_WALL := Color("#dde3dc")
const BACKDROP_PURPLE := Color("#5236a6")

var _characters: Array[Character] = []
var _is_flipped := false

@onready var _background: ColorRect = %Background
@onready var _characters_root: Node2D = %Characters


func _ready() -> void:
	%GrassButton.pressed.connect(_set_backdrop.bind(BACKDROP_GRASS))
	%RoadButton.pressed.connect(_set_backdrop.bind(BACKDROP_ROAD))
	%WallButton.pressed.connect(_set_backdrop.bind(BACKDROP_WALL))
	%PurpleButton.pressed.connect(_set_backdrop.bind(BACKDROP_PURPLE))

	%IdleButton.pressed.connect(_play_all.bind(&"idle"))
	%WalkButton.pressed.connect(_play_all.bind(&"walk"))
	%FallingButton.pressed.connect(_play_all.bind(&"falling"))
	%FlipButton.pressed.connect(_toggle_flip)

	for child: Node in _characters_root.get_children():
		if child is Character:
			var character: Character = child
			character.set_physics_process(false)
			_characters.append(character)


func _set_backdrop(color: Color) -> void:
	_background.color = color


func _play_all(animation_name: StringName) -> void:
	for character: Character in _characters:
		var sprite: AnimatedSprite2D = character.get_node("Character")
		sprite.play(animation_name)


func _toggle_flip() -> void:
	_is_flipped = not _is_flipped
	for character: Character in _characters:
		var sprite: AnimatedSprite2D = character.get_node("Character")
		sprite.flip_h = _is_flipped
		sprite.position.x = Character.BODY_OFFSET_PX if _is_flipped else -Character.BODY_OFFSET_PX
