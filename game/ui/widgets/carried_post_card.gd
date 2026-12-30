class_name CarriedPostCard
extends PanelContainer

## Compact carried-post card with a full-screen claim-only overlay on tap.

signal drop_requested
signal open_feed_requested

var _carried_post: FeedPost = null

@onready var _compact_button: BaseButton = %CompactButton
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
	_compact_button.pressed.connect(_on_compact_button_pressed)
	_compact_button.button_down.connect(UiMotion.press_button.bind(self))
	_collapse_button.pressed.connect(collapse)
	_drop_button.pressed.connect(_on_drop_button_pressed)
	_switch_button.pressed.connect(_on_switch_button_pressed)
	_expanded_backdrop.gui_input.connect(_on_expanded_backdrop_gui_input)
	for button: Button in [_drop_button, _switch_button, _collapse_button]:
		button.button_down.connect(UiMotion.press_button.bind(button))
	_expanded_overlay.visible = false
	_refresh_view()


func set_carried_post(post: FeedPost) -> void:
	var is_new_post := post != null and (_carried_post == null or post.id != _carried_post.id)
	_carried_post = post
	if _carried_post == null:
		collapse()
	if is_node_ready():
		_refresh_view()
		if is_new_post and is_inside_tree():
			UiMotion.fold_in(self)


func collapse() -> void:
	if is_node_ready():
		_expanded_overlay.visible = false


func is_expanded() -> bool:
	return is_node_ready() and _expanded_overlay.visible


func _refresh_view() -> void:
	visible = _carried_post != null
	if _carried_post == null:
		_expanded_overlay.visible = false
		return
	_compact_text_label.text = _carried_post.text
	_expanded_source_label.text = _carried_post.source
	_expanded_posted_at_label.text = _carried_post.posted_at
	_expanded_body_label.text = _carried_post.text
	_expanded_counts_label.text = (
		"%s · %s"
		% [
			FeedPostCard.format_count(_carried_post.likes, "like", "likes"),
			FeedPostCard.format_count(_carried_post.shares, "share", "shares"),
		]
	)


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
