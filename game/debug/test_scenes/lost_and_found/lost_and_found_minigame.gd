class_name LostAndFoundMinigame
extends Control

## The Lost and Found activity: pull the drawer open, then tap the folder on the card.
##
## A wrong tap or a short pull only resets that gesture. Finishing says nothing about the post.

signal completed
signal closed

# How far the drawer front slides before every folder shows.
const DRAWER_TRAVEL_PX := 130.0
# A pull past this part of the way opens the drawer, so a short thumb swipe is enough.
const OPEN_THRESHOLD := 0.5
const SLIDE_SEC := 0.25
const FOLDER_RISE_PX := 36.0
const FOLDER_DELAY_SEC := 0.05
const SHAKE_PX := 10.0
const SHAKE_STEP_SEC := 0.05
const POP_SEC := 0.3
const PROMPT_PULL := "Pull!"
const PROMPT_FIND := "Find it!"

var _target_folder: TextureButton
var _is_dragging := false
var _is_open := false
var _drawer_closed_y: float
var _drawer_tween: Tween
var _folder_tweens: Dictionary[TextureButton, Tween] = {}

@onready var _drawer_front: TextureRect = %DrawerFront
@onready var _hand_hint: TextureRect = %HandHint
@onready var _arrow_hint: TextureRect = %ArrowHint
@onready var _hint_animation: AnimationPlayer = %HintAnimation
@onready var _prompt_label: Label = %PromptLabel
@onready var _target_picture: TextureRect = %TargetFolder
@onready var _target_name: Label = %TargetName
@onready var _close_button: TextureButton = %CloseButton
@onready var _folder_names: Dictionary[TextureButton, String] = {
	%FolderBlue: "blue",
	%FolderGreen: "green",
	%FolderPurple: "purple",
	%FolderYellow: "yellow",
	%FolderRed: "red",
}


func _ready() -> void:
	_drawer_closed_y = _drawer_front.position.y
	_drawer_front.gui_input.connect(_on_drawer_input)
	_close_button.pressed.connect(closed.emit)
	for folder: TextureButton in _folder_names:
		folder.offset_transform_enabled = true
		folder.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		folder.pressed.connect(_on_folder_pressed.bind(folder))
	start()


## Closes the drawer and picks a new folder to find.
func start() -> void:
	_stop_tweens()
	_is_dragging = false
	_is_open = false
	_drawer_front.position.y = _drawer_closed_y
	_target_folder = _folder_names.keys().pick_random()
	_target_picture.texture = _target_folder.texture_normal
	_target_name.text = _folder_names[_target_folder].to_upper()
	_prompt_label.text = PROMPT_PULL
	for folder: TextureButton in _folder_names:
		folder.disabled = true
		folder.offset_transform_position = Vector2(0, FOLDER_RISE_PX)
		folder.offset_transform_scale = Vector2.ONE
	_set_hint_visible(true)


func get_target_folder() -> TextureButton:
	return _target_folder


# Touches arrive here as mouse events, because Godot emulates the mouse from touch.
func _on_drawer_input(event: InputEvent) -> void:
	if _is_open:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_dragging = event.pressed
		if event.pressed:
			_set_hint_visible(false)
		else:
			_release_drawer()
	elif event is InputEventMouseMotion and _is_dragging:
		_drawer_front.position.y = clampf(
			_drawer_front.position.y + event.relative.y,
			_drawer_closed_y,
			_drawer_closed_y + DRAWER_TRAVEL_PX
		)


func _release_drawer() -> void:
	var pulled := (_drawer_front.position.y - _drawer_closed_y) / DRAWER_TRAVEL_PX
	if pulled >= OPEN_THRESHOLD:
		_open_drawer()
	else:
		_slide_drawer_to(_drawer_closed_y)
		_set_hint_visible(true)


func _open_drawer() -> void:
	_is_open = true
	_prompt_label.text = PROMPT_FIND
	_slide_drawer_to(_drawer_closed_y + DRAWER_TRAVEL_PX)
	var delay := 0.0
	for folder: TextureButton in _folder_names:
		folder.disabled = false
		var tween := _start_folder_tween(folder)
		tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		(
			tween
			. tween_property(folder, ^"offset_transform_position", Vector2.ZERO, SLIDE_SEC)
			. set_delay(delay)
		)
		delay += FOLDER_DELAY_SEC


func _on_folder_pressed(folder: TextureButton) -> void:
	if folder != _target_folder:
		_shake_folder(folder)
		return

	for other: TextureButton in _folder_names:
		other.disabled = true
	var tween := _start_folder_tween(folder)
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(folder, ^"offset_transform_position", Vector2(0, -FOLDER_RISE_PX), POP_SEC)
	tween.parallel().tween_property(folder, ^"offset_transform_scale", Vector2.ONE * 1.25, POP_SEC)
	tween.tween_callback(completed.emit)


func _shake_folder(folder: TextureButton) -> void:
	var tween := _start_folder_tween(folder)
	for offset_x: float in [SHAKE_PX, -SHAKE_PX, SHAKE_PX, 0.0]:
		tween.tween_property(
			folder, ^"offset_transform_position", Vector2(offset_x, 0), SHAKE_STEP_SEC
		)


func _slide_drawer_to(target_y: float) -> void:
	if _drawer_tween != null:
		_drawer_tween.kill()
	_drawer_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_drawer_tween.tween_property(_drawer_front, ^"position:y", target_y, SLIDE_SEC)


func _start_folder_tween(folder: TextureButton) -> Tween:
	var running: Tween = _folder_tweens.get(folder)
	if running != null:
		running.kill()
	_folder_tweens[folder] = create_tween()
	return _folder_tweens[folder]


func _stop_tweens() -> void:
	if _drawer_tween != null:
		_drawer_tween.kill()
	for tween: Tween in _folder_tweens.values():
		tween.kill()
	_folder_tweens.clear()


func _set_hint_visible(is_shown: bool) -> void:
	_hand_hint.visible = is_shown
	_arrow_hint.visible = is_shown
	if is_shown:
		_hint_animation.play(&"hint_loop")
	else:
		_hint_animation.stop()
