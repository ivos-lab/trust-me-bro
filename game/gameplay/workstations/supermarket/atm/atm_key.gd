class_name AtmKey
extends Label

## One number key on the ATM screen.
##
## It is not a Button, because Godot turns only the first finger into a mouse click. A player who
## types with two thumbs would lose numbers, so the key listens to touches itself.

signal digit_pressed(digit: String)

# Long enough to see which key was tapped, short enough to tap it again.
const PRESSED_LOOK_SEC := 0.15
const NORMAL_COLOR := Color("2b1a57")
const PRESSED_COLOR := Color("fff8e8")
const LOCKED_COLOR := Color("7b6ba8")

@export var normal_style: StyleBox
@export var pressed_style: StyleBox

var _is_locked := false
var _look_tween: Tween


func _ready() -> void:
	gui_input.connect(_on_gui_input)
	_show_resting_look()


## A locked key types nothing and looks faded.
func set_locked(is_locked: bool) -> void:
	_is_locked = is_locked
	_show_resting_look()


func is_showing_pressed() -> bool:
	return get_theme_stylebox(&"normal") == pressed_style


func _on_gui_input(event: InputEvent) -> void:
	if _is_locked:
		return

	if event is InputEventScreenTouch and event.pressed:
		_show_pressed_look()
		digit_pressed.emit(text)


func _show_pressed_look() -> void:
	_stop_look()
	_set_look(pressed_style, PRESSED_COLOR)
	_look_tween = create_tween()
	_look_tween.tween_interval(PRESSED_LOOK_SEC)
	_look_tween.tween_callback(_show_resting_look)


func _show_resting_look() -> void:
	_stop_look()
	_set_look(normal_style, LOCKED_COLOR if _is_locked else NORMAL_COLOR)


func _set_look(style: StyleBox, font_color: Color) -> void:
	add_theme_stylebox_override(&"normal", style)
	add_theme_color_override(&"font_color", font_color)


func _stop_look() -> void:
	if _look_tween != null:
		_look_tween.kill()
