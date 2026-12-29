class_name CarriedPostHud
extends Control

## Top-left HUD card and claim-only overlay for the player's carried post.

signal drop_requested
signal open_feed_requested

var _carried_post: FeedPost = null

@onready var _compact_card: PanelContainer = %CompactCard
@onready var _compact_button: BaseButton = %CompactButton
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


static func _format_counts(likes: int, shares: int) -> String:
	return (
		"%s · %s"
		% [
			_format_count(likes, "like", "likes"),
			_format_count(shares, "share", "shares"),
		]
	)


static func _format_count(value: int, singular: String, plural: String) -> String:
	var safe_value := maxi(value, 0)
	var formatted := _format_with_commas(safe_value)
	var unit := singular if safe_value == 1 else plural
	return "%s %s" % [formatted, unit]


static func _format_with_commas(value: int) -> String:
	var digits := str(value)
	var length := digits.length()
	if length <= 3:
		return digits
	var parts := PackedStringArray()
	var first_len := length % 3
	if first_len > 0:
		parts.append(digits.substr(0, first_len))
	var index := first_len
	while index < length:
		parts.append(digits.substr(index, 3))
		index += 3
	return ",".join(parts)


func _ready() -> void:
	_compact_button.pressed.connect(_on_compact_button_pressed)
	_compact_button.button_down.connect(UiMotion.press_button.bind(_compact_card))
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
			UiMotion.fold_in(_compact_card)


func collapse() -> void:
	if is_node_ready():
		_expanded_overlay.visible = false


func is_expanded() -> bool:
	return is_node_ready() and _expanded_overlay.visible


func is_carrying_visible() -> bool:
	return is_node_ready() and _compact_card.visible


func _refresh_view() -> void:
	var has_post := _carried_post != null
	_compact_card.visible = has_post
	if not has_post:
		_expanded_overlay.visible = false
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
	_expanded_counts_label.text = _format_counts(_carried_post.likes, _carried_post.shares)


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
