class_name FarmMinigame
extends Control

signal completed
signal closed

const COW_HUNGRY := preload(
	"res://assets/textures/workstations/farm/placeholder_farm_cow_hungry.svg"
)
const COW_EATING := preload(
	"res://assets/textures/workstations/farm/placeholder_farm_cow_eating.svg"
)
const BUCKET_EMPTY := preload(
	"res://assets/textures/workstations/farm/placeholder_farm_bucket_empty.svg"
)
const BUCKET_FULL := preload(
	"res://assets/textures/workstations/farm/placeholder_farm_bucket_full.svg"
)

const DROP_MARGIN_PX := 24.0
const SNAP_SEC := 0.2
const BOUNCE_SEC := 0.25
const FINISH_DELAY_SEC := 0.45

var _wheat_home := Vector2.ZERO
var _drag_offset := Vector2.ZERO
var _is_dragging := false
var _is_done := false
var _filled: Dictionary[TextureRect, bool] = {}
var _wheat_tween: Tween
var _finish_tween: Tween

@onready var _prompt_label: Label = %PromptLabel
@onready var _close_button: Button = %CloseButton
@onready var _wheat: TextureRect = %Wheat
@onready var _cow_by_bucket: Dictionary[TextureRect, TextureRect] = {
	%Bucket1: %Cow1,
	%Bucket2: %Cow2,
	%Bucket3: %Cow3,
}


func _ready() -> void:
	_wheat_home = _wheat.position
	_close_button.pressed.connect(closed.emit)
	_wheat.gui_input.connect(_on_wheat_input)

	for cow: TextureRect in _cow_by_bucket.values():
		cow.offset_transform_enabled = true
		cow.offset_transform_pivot_ratio = Vector2(0.5, 0.5)


func start() -> void:
	_stop_tweens()
	_is_dragging = false
	_is_done = false
	_filled.clear()
	_wheat.position = _wheat_home

	for bucket: TextureRect in _cow_by_bucket:
		bucket.texture = BUCKET_EMPTY
		var cow := _cow_by_bucket[bucket]
		cow.texture = COW_HUNGRY
		cow.offset_transform_scale = Vector2.ONE

	_update_prompt()


func _on_wheat_input(event: InputEvent) -> void:
	if _is_done:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_stop_wheat_tween()
			_is_dragging = true
			_drag_offset = _wheat.global_position - event.global_position
		elif _is_dragging:
			_is_dragging = false
			_try_drop_wheat()

	elif event is InputEventMouseMotion and _is_dragging:
		_wheat.global_position = event.global_position + _drag_offset


func _try_drop_wheat() -> void:
	var drop_point := _wheat.get_global_rect().get_center()
	for bucket: TextureRect in _cow_by_bucket:
		if _filled.get(bucket, false):
			continue
		if bucket.get_global_rect().grow(DROP_MARGIN_PX).has_point(drop_point):
			_feed_cow(bucket)
			return

	_snap_wheat_home()


func _feed_cow(bucket: TextureRect) -> void:
	_filled[bucket] = true
	bucket.texture = BUCKET_FULL
	var cow := _cow_by_bucket[bucket]
	cow.texture = COW_EATING
	_bounce_cow(cow)
	_snap_wheat_home()
	_update_prompt()

	if _filled.size() == _cow_by_bucket.size():
		_is_done = true
		_finish_tween = create_tween()
		_finish_tween.tween_interval(FINISH_DELAY_SEC)
		_finish_tween.tween_callback(completed.emit)


func _update_prompt() -> void:
	_prompt_label.text = (
		"Feed the cows! %d/%d"
		% [
			_filled.size(),
			_cow_by_bucket.size(),
		]
	)


func _bounce_cow(cow: TextureRect) -> void:
	cow.offset_transform_scale = Vector2(1.12, 0.92)
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(cow, ^"offset_transform_scale", Vector2.ONE, BOUNCE_SEC)


func _snap_wheat_home() -> void:
	_stop_wheat_tween()
	_wheat_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_wheat_tween.tween_property(_wheat, ^"position", _wheat_home, SNAP_SEC)


func _stop_wheat_tween() -> void:
	if _wheat_tween != null:
		_wheat_tween.kill()
		_wheat_tween = null


func _stop_tweens() -> void:
	_stop_wheat_tween()
	if _finish_tween != null:
		_finish_tween.kill()
		_finish_tween = null
