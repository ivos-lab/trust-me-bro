class_name AtmMinigame
extends Control

## The Supermarket's ATM activity: type the 8 numbers shown on the bank card.
##
## A wrong number is not typed and nothing else is lost. Finishing says nothing about the post.

signal completed
signal closed

const CODE_LENGTH := 8
const DIGIT_COUNT := 10
const EMPTY_DIGIT := "_"
# Long enough to read that the code was accepted.
const DONE_PAUSE_SEC := 0.8
const SHAKE_PX := 10.0
const SHAKE_STEP_SEC := 0.05
const PROMPT_START := "Type the code on the card"
const PROMPT_WRONG := "Wrong number! Check the card"
const PROMPT_DONE := "Code accepted!"

var _is_round_active := false
var _code := ""
var _typed_count := 0
var _screen_home: Vector2
var _shake_tween: Tween
var _done_tween: Tween
var _card_digits: Array[Label] = []
var _typed_digits: Array[Label] = []

@onready var _card_digits_parent: Control = %CardDigits
@onready var _typed_digits_parent: Control = %TypedDigits
@onready var _keys_parent: Control = %Keys
@onready var _prompt_label: Label = %PromptLabel
@onready var _close_button: TextureButton = %CloseButton


func _ready() -> void:
	_card_digits.assign(_card_digits_parent.get_children())
	_typed_digits.assign(_typed_digits_parent.get_children())
	_screen_home = _typed_digits_parent.position
	for key: AtmKey in _keys_parent.get_children():
		key.digit_pressed.connect(type_digit)
	_close_button.pressed.connect(_on_close_pressed)
	visibility_changed.connect(_on_visibility_changed)
	start()


## Clears the screen and puts a new random code on the card.
func start() -> void:
	_stop_round()
	_is_round_active = true
	_code = _make_code()
	_typed_count = 0
	for index: int in CODE_LENGTH:
		_card_digits[index].text = _code[index]
		_typed_digits[index].text = EMPTY_DIGIT
	_prompt_label.text = PROMPT_START


## Types one number, if it is the next one on the card.
func type_digit(digit: String) -> void:
	if not _is_round_active or _typed_count == CODE_LENGTH:
		return
	if digit != _code[_typed_count]:
		_prompt_label.text = PROMPT_WRONG
		_shake_screen()
		return

	_typed_digits[_typed_count].text = digit
	_typed_count += 1
	_prompt_label.text = PROMPT_START
	if _typed_count == CODE_LENGTH:
		_accept_code()


func get_code() -> String:
	return _code


func get_typed_count() -> int:
	return _typed_count


func _make_code() -> String:
	var code := ""
	for index: int in CODE_LENGTH:
		code += str(randi() % DIGIT_COUNT)
	return code


func _accept_code() -> void:
	_prompt_label.text = PROMPT_DONE
	_done_tween = create_tween()
	_done_tween.tween_interval(DONE_PAUSE_SEC)
	_done_tween.tween_callback(_finish_round)


func _finish_round() -> void:
	_is_round_active = false
	completed.emit()


# A round that ended early must never send completed from a pause that was still running.
func _stop_round() -> void:
	_is_round_active = false
	if _done_tween != null:
		_done_tween.kill()
	if _shake_tween != null:
		_shake_tween.kill()
	_typed_digits_parent.position = _screen_home


func _shake_screen() -> void:
	if _shake_tween != null:
		_shake_tween.kill()
	_shake_tween = create_tween()
	for offset_x: float in [SHAKE_PX, -SHAKE_PX, SHAKE_PX, 0.0]:
		_shake_tween.tween_property(
			_typed_digits_parent, ^"position:x", _screen_home.x + offset_x, SHAKE_STEP_SEC
		)


func _on_close_pressed() -> void:
	_stop_round()
	closed.emit()


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_stop_round()
