class_name AtmKey
extends Button

## One number key on the ATM keypad.
##
## It listens to touches, not to pressed, because Godot turns only the first finger into a mouse
## click. A player who types with two thumbs would lose numbers.

signal digit_pressed(digit: String)

const FLASH_COLOR := Color(0.65, 0.75, 0.8)
const FLASH_SEC := 0.15

var _flash_tween: Tween


func _ready() -> void:
	gui_input.connect(_on_gui_input)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_flash()
		digit_pressed.emit(text)


func _flash() -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	self_modulate = FLASH_COLOR
	_flash_tween = create_tween()
	_flash_tween.tween_property(self, ^"self_modulate", Color.WHITE, FLASH_SEC)
