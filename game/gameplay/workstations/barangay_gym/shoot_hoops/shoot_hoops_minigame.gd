class_name ShootHoopsMinigame
extends Control

## The Barangay Gym's activity: flick one ball into the hoop until enough shots go in.
##
## A miss only sends the ball back. Finishing says nothing about the post, and the court never
## shows a crowd or an event, because that is what the record is for.

signal completed
signal closed

enum Shot { IN, RIM, MISS }

const BASKETS_NEEDED := 5
# How far from the middle of the hoop a shot may cross it and still go in. Bigger is easier.
const IN_RANGE_PX := 62.0
# Past this the ball does not even touch the rim.
const RIM_RANGE_PX := 125.0
const HOOP_CENTER := Vector2(640.0, 242.0)
const RIM_RADIUS_PX := 66.0
# Keeps a wild shot close enough to the screen to come back quickly.
const MAX_MISS_PX := 740.0
# One spot for each basket. The ball moves sideways after a basket, so every shot needs a new aim.
const SPOTS: Array[Vector2] = [
	Vector2(640.0, 590.0),
	Vector2(500.0, 590.0),
	Vector2(770.0, 590.0),
	Vector2(560.0, 590.0),
	Vector2(710.0, 590.0),
]
const DROP_VELOCITY := Vector2(0.0, 200.0)
const RIM_BOUNCE_VELOCITY := Vector2(210.0, -280.0)
# How far the shadow lies from the middle of the ball.
const SHADOW_OFFSET := Vector2(12.0, 72.0)
const NET_STRETCH := 1.17
const NET_SETTLE_SEC := 0.5
const PROMPT_START := "Flick it in %d times"
const PROMPT_PROGRESS := "%d in, %d to go"
const PROMPT_WEAK := "Flick it up"
const PROMPT_RIM := "So close!"
const PROMPT_MISS := "Try again"
const PROMPT_DONE := "All in!"

var _is_round_active := false
var _baskets_made := 0
var _shot := Shot.MISS
# Which side of the hoop the shot went to: -1 for left, 1 for right.
var _shot_side := 1.0
var _net_tween: Tween

@onready var _ball: Basketball = %Ball
@onready var _ball_shadow: TextureRect = %BallShadow
@onready var _net: TextureRect = %Net
@onready var _prompt_label: Label = %PromptLabel
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	_ball.flicked.connect(_on_ball_flicked)
	_ball.flick_failed.connect(_on_ball_flick_failed)
	_ball.reached_hoop.connect(_on_ball_reached_hoop)
	_ball.landed.connect(_on_ball_landed)
	_close_button.pressed.connect(_on_close_pressed)
	visibility_changed.connect(_on_visibility_changed)
	start()


## Puts the ball back at the first spot and begins a new round.
func start() -> void:
	_stop_round()
	_is_round_active = true
	_baskets_made = 0
	_ball.rest_at(_get_spot())
	_show_shadow()
	_prompt_label.text = PROMPT_START % BASKETS_NEEDED


## Says how a shot ends from how far off the middle of the hoop it crosses.
static func judge_shot(offset_px: float) -> Shot:
	if absf(offset_px) < IN_RANGE_PX:
		return Shot.IN
	if absf(offset_px) < RIM_RANGE_PX:
		return Shot.RIM
	return Shot.MISS


func get_baskets_made() -> int:
	return _baskets_made


func _get_spot() -> Vector2:
	return SPOTS[_baskets_made % SPOTS.size()]


func _show_shadow() -> void:
	_ball_shadow.position = _get_spot() + SHADOW_OFFSET - _ball_shadow.size / 2.0
	_ball_shadow.visible = true


# A good shot is pulled to the middle of the hoop, so it always looks like a clean basket.
func _get_shot_target(offset_px: float) -> Vector2:
	match _shot:
		Shot.IN:
			return HOOP_CENTER
		Shot.RIM:
			return HOOP_CENTER + Vector2(_shot_side * RIM_RADIUS_PX, 0.0)
		_:
			return HOOP_CENTER + Vector2(clampf(offset_px, -MAX_MISS_PX, MAX_MISS_PX), 0.0)


func _swish_net() -> void:
	_stop_net()
	_net.scale.y = NET_STRETCH
	_net_tween = create_tween()
	_net_tween.tween_property(_net, ^"scale:y", 1.0, NET_SETTLE_SEC)


func _stop_net() -> void:
	if _net_tween != null:
		_net_tween.kill()
	_net.scale.y = 1.0


# A round that ended early must never send completed from an animation that was still playing.
func _stop_round() -> void:
	_is_round_active = false
	_ball.stop()
	_stop_net()


func _on_ball_flicked(slope: float) -> void:
	var spot := _get_spot()
	var offset_px := spot.x + slope * (spot.y - HOOP_CENTER.y) - HOOP_CENTER.x
	_shot = judge_shot(offset_px)
	_shot_side = -1.0 if offset_px < 0.0 else 1.0
	_ball_shadow.visible = false
	_ball.shoot_to(_get_shot_target(offset_px))


func _on_ball_flick_failed() -> void:
	_prompt_label.text = PROMPT_WEAK


func _on_ball_reached_hoop() -> void:
	match _shot:
		Shot.IN:
			_baskets_made += 1
			_swish_net()
			_prompt_label.text = _get_progress_text()
			_ball.fall(DROP_VELOCITY)
		Shot.RIM:
			_prompt_label.text = PROMPT_RIM
			_ball.fall(RIM_BOUNCE_VELOCITY * Vector2(_shot_side, 1.0))
		_:
			_prompt_label.text = PROMPT_MISS
			_ball.fall(DROP_VELOCITY)


func _get_progress_text() -> String:
	if _baskets_made == BASKETS_NEEDED:
		return PROMPT_DONE
	return PROMPT_PROGRESS % [_baskets_made, BASKETS_NEEDED - _baskets_made]


func _on_ball_landed() -> void:
	if not _is_round_active:
		return

	if _baskets_made == BASKETS_NEEDED:
		_is_round_active = false
		completed.emit()
		return

	_show_shadow()
	_ball.return_to(_get_spot())


func _on_close_pressed() -> void:
	_stop_round()
	closed.emit()


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_stop_round()
