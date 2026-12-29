class_name CarriedPostHud
extends Control

## Top-left HUD slot and claim-only overlay for the player's carried post.

signal drop_requested
signal open_feed_requested

const WAITING_FOR_POSTS_TEXT := "Waiting for posts..."
const OPEN_FEED_PROMPT_TEXT := "Carry a post from Feed"
const COUNTS_FORMAT := "%d likes · %d shares"

var _carried_post: FeedPost = null
var _has_open_posts := false

@onready var _empty_button: Button = %EmptyButton
@onready var _compact_button: Button = %CompactButton
@onready var _compact_source_label: Label = %CompactSourceLabel
@onready var _compact_text_label: Label = %CompactTextLabel
@onready var _expanded_overlay: Control = %ExpandedOverlay
@onready var _expanded_backdrop: ColorRect = %ExpandedBackdrop
@onready var _expanded_card: PanelContainer = %ExpandedCard
@onready var _expanded_source_label: Label = %ExpandedSourceLabel
@onready var _expanded_posted_at_label: Label = %ExpandedPostedAtLabel
@onready var _expanded_body_label: Label = %ExpandedBodyLabel
@onready var _expanded_counts_label: Label = %ExpandedCountsLabel
@onready var _drop_button: Button = %DropButton
@onready var _switch_button: Button = %SwitchButton
@onready var _collapse_button: Button = %CollapseButton


func _ready() -> void:
	_empty_button.pressed.connect(_on_empty_button_pressed)
	_compact_button.pressed.connect(_on_compact_button_pressed)
	_collapse_button.pressed.connect(collapse)
	_drop_button.pressed.connect(_on_drop_button_pressed)
	_switch_button.pressed.connect(_on_switch_button_pressed)
	_expanded_backdrop.gui_input.connect(_on_expanded_backdrop_gui_input)
	for button: Button in [
		_empty_button,
		_compact_button,
		_drop_button,
		_switch_button,
		_collapse_button,
	]:
		button.button_down.connect(UiMotion.press_button.bind(button))
	_expanded_overlay.visible = false
	_refresh_view()


func set_carried_post(post: FeedPost) -> void:
	_carried_post = post
	if _carried_post == null:
		collapse()
	if is_node_ready():
		_refresh_view()


func set_has_open_posts(has_open: bool) -> void:
	_has_open_posts = has_open
	if is_node_ready():
		_refresh_empty_button()


func collapse() -> void:
	if is_node_ready():
		_expanded_overlay.visible = false


func is_expanded() -> bool:
	return is_node_ready() and _expanded_overlay.visible


func _refresh_view() -> void:
	var has_post := _carried_post != null
	_empty_button.visible = not has_post
	_compact_button.visible = has_post
	_refresh_empty_button()
	if not has_post:
		_compact_source_label.text = ""
		_compact_text_label.text = ""
		_expanded_source_label.text = ""
		_expanded_posted_at_label.text = ""
		_expanded_body_label.text = ""
		_expanded_counts_label.text = ""
		return
	_compact_source_label.text = _carried_post.source
	_compact_text_label.text = _carried_post.text
	_expanded_source_label.text = _carried_post.source
	_expanded_posted_at_label.text = _carried_post.posted_at
	_expanded_body_label.text = _carried_post.text
	_expanded_counts_label.text = (
		COUNTS_FORMAT % [maxi(_carried_post.likes, 0), maxi(_carried_post.shares, 0)]
	)


func _refresh_empty_button() -> void:
	_empty_button.disabled = not _has_open_posts
	_empty_button.text = OPEN_FEED_PROMPT_TEXT if _has_open_posts else WAITING_FOR_POSTS_TEXT


func _on_empty_button_pressed() -> void:
	if _has_open_posts:
		open_feed_requested.emit()


func _on_compact_button_pressed() -> void:
	if _carried_post == null:
		return
	_expanded_overlay.visible = true
	if is_inside_tree():
		UiMotion.fold_in(_expanded_card)


func _on_drop_button_pressed() -> void:
	collapse()
	drop_requested.emit()


func _on_switch_button_pressed() -> void:
	collapse()
	open_feed_requested.emit()


func _on_expanded_backdrop_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			collapse()
	elif event is InputEventScreenTouch:
		var touch_event: InputEventScreenTouch = event
		if touch_event.pressed:
			collapse()
