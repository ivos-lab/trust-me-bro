class_name AtmMinigame
extends Control

## The Supermarket's ATM activity: drag the card away to see the code, then type it from memory.
##
## The keys are locked while the card is held, so the player never types and looks at once.
## A wrong number is not typed and nothing else is lost. Finishing says nothing about the post.

signal completed
signal closed

const CODE_LENGTH := 7
# The code is split over two strips of tape, 3 and 4, which is easier to remember.
const TOP_TAPE_LENGTH := 3
const DIGIT_COUNT := 10
const EMPTY_DIGIT := ""
# Long enough to see the light turn on.
const DONE_PAUSE_SEC := 0.8
const SHAKE_PX := 10.0
const SHAKE_STEP_SEC := 0.05

var _is_round_active := false
var _code := ""
var _typed_count := 0
var _screen_home: Vector2
var _shake_tween: Tween
var _done_tween: Tween
var _typed_digits: Array[Label] = []
var _keys: Array[AtmKey] = []

@onready var _typed_digits_parent: Control = %TypedDigits
@onready var _keys_parent: Control = %Keys
@onready var _top_tape_label: Label = %TopTapeLabel
@onready var _bottom_tape_label: Label = %BottomTapeLabel
@onready var _card: AtmCard = %Card
@onready var _light: TextureRect = %Light
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	_typed_digits.assign(_typed_digits_parent.get_children())
	_screen_home = _typed_digits_parent.position
	_keys.assign(_keys_parent.get_children())
	for key: AtmKey in _keys:
		key.digit_pressed.connect(type_digit)
	_card.drag_started.connect(_set_keys_locked.bind(true))
	_card.dropped.connect(_set_keys_locked.bind(false))
	_close_button.pressed.connect(_on_close_pressed)
	visibility_changed.connect(_on_visibility_changed)
	start()


## Clears the screen and hides a new random code behind the card.
func start() -> void:
	_stop_round()
	_is_round_active = true
	_code = _make_code()
	_typed_count = 0
	_top_tape_label.text = _code.left(TOP_TAPE_LENGTH)
	_bottom_tape_label.text = _code.substr(TOP_TAPE_LENGTH)
	for label: Label in _typed_digits:
		label.text = EMPTY_DIGIT
	_light.visible = false


## Types one number, if it is the next one in the code.
func type_digit(digit: String) -> void:
	if not _is_round_active or _typed_count == CODE_LENGTH:
		return
	if digit != _code[_typed_count]:
		_shake_screen()
		return

	_typed_digits[_typed_count].text = digit
	_typed_count += 1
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
	_light.visible = true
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
	_card.reset()
	_set_keys_locked(false)


func _set_keys_locked(is_locked: bool) -> void:
	for key: AtmKey in _keys:
		key.set_locked(is_locked)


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
