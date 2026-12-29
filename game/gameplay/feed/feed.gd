class_name Feed
extends Control

## Handheld phone button and center-bottom social feed overlay for the match HUD.

signal opened
signal closed
signal carry_requested(post_id: StringName)
signal drop_requested

enum FilterMode {
	TO_CHECK,
	ANSWERED,
	ALL,
}

const POST_CARD_SCENE := preload("res://gameplay/feed/feed_post_card.tscn")
# Keeps the unread badge compact ("99+") on the 96x116 mini-phone button.
const MAX_BADGE_COUNT := 99

var _is_open := false
var _unread_count := 0
var _post_count := 0
var _has_unseen_while_scrolled := false
var _carried_post_id: StringName = &""
var _closed_post_ids: Dictionary[StringName, bool] = {}
var _filter_mode: FilterMode = FilterMode.TO_CHECK

@onready var _dim_backdrop: ColorRect = %DimBackdrop
@onready var _phone_panel: PanelContainer = %PhonePanel
@onready var _post_count_label: Label = %PostCountLabel
@onready var _close_button: Button = %CloseButton
@onready var _to_check_filter_button: Button = %ToCheckFilterButton
@onready var _answered_filter_button: Button = %AnsweredFilterButton
@onready var _all_filter_button: Button = %AllFilterButton
@onready var _feed_scroll: ScrollContainer = %FeedScroll
@onready var _card_list: VBoxContainer = %CardList
@onready var _empty_label: Label = %EmptyLabel
@onready var _new_posts_pill: Button = %NewPostsPill
@onready var _phone_button: Button = %PhoneButton
@onready var _unread_badge: PanelContainer = %UnreadBadge
@onready var _unread_count_label: Label = %UnreadCountLabel
@onready var _phone_anim: AnimationPlayer = %PhoneAnim
@onready var _button_anim: AnimationPlayer = %ButtonAnim


func _ready() -> void:
	_clear_cards()
	_phone_button.pressed.connect(_on_phone_button_pressed)
	_close_button.pressed.connect(close)
	_to_check_filter_button.pressed.connect(_on_filter_button_pressed.bind(FilterMode.TO_CHECK))
	_answered_filter_button.pressed.connect(_on_filter_button_pressed.bind(FilterMode.ANSWERED))
	_all_filter_button.pressed.connect(_on_filter_button_pressed.bind(FilterMode.ALL))
	_new_posts_pill.pressed.connect(_on_new_posts_pill_pressed)
	_dim_backdrop.gui_input.connect(_on_dim_backdrop_gui_input)
	var scroll_bar: VScrollBar = _feed_scroll.get_v_scroll_bar()
	if scroll_bar != null:
		scroll_bar.value_changed.connect(_on_scroll_value_changed)
	_dim_backdrop.visible = _is_open
	_phone_panel.visible = _is_open
	_phone_button.visible = not _is_open
	_new_posts_pill.visible = false
	_update_filter_buttons()
	_update_post_count()
	_update_empty_state()
	_update_unread_badge()


func set_posts(posts_newest_first: Array[FeedPost]) -> void:
	# shortcut: derives seen count from length because match feeds only append;
	# track seen IDs if posts can ever be removed mid-match.
	var seen_count := maxi(_post_count - _unread_count, 0)
	_has_unseen_while_scrolled = false
	_clear_cards()
	_populate_cards(posts_newest_first)
	_feed_scroll.scroll_vertical = 0
	_new_posts_pill.visible = false
	_unread_count = 0 if _is_open else maxi(_post_count - seen_count, 0)
	_update_post_count()
	_update_empty_state()
	_update_unread_badge()


func add_post(post: FeedPost) -> void:
	if post == null:
		return
	var was_scrolled := _is_open and _feed_scroll.scroll_vertical > 0
	var card := _create_card(post)
	_card_list.add_child(card)
	_card_list.move_child(card, 0)
	card.play_landed_feedback()
	_post_count += 1
	_update_post_count()
	_update_empty_state()
	if _is_open:
		_unread_count = 0
		_update_unread_badge()
		if was_scrolled and card.visible:
			_has_unseen_while_scrolled = true
			_new_posts_pill.visible = true
			_preserve_scroll_for_card(card)
	else:
		_unread_count += 1
		_update_unread_badge()
		_play_notify_anim()


func open() -> void:
	if _is_open:
		return
	_is_open = true
	var had_unread := _unread_count > 0
	_unread_count = 0
	if is_node_ready():
		_button_anim.stop()
		_phone_button.rotation_degrees = 0.0
		_dim_backdrop.visible = true
		_phone_panel.visible = true
		if had_unread:
			_feed_scroll.scroll_vertical = 0
		_update_unread_badge()
		if is_inside_tree() and _phone_anim.has_animation(&"open_phone"):
			_phone_anim.play(&"open_phone")
		else:
			_phone_button.visible = false
	opened.emit()


func close() -> void:
	if not _is_open:
		return
	_is_open = false
	_has_unseen_while_scrolled = false
	if is_node_ready():
		_new_posts_pill.visible = false
		if is_inside_tree() and _phone_anim.has_animation(&"close_phone"):
			_phone_anim.play(&"close_phone")
		else:
			_dim_backdrop.visible = false
			_phone_panel.visible = false
			_phone_button.visible = true
	closed.emit()


func is_open() -> bool:
	return _is_open


func get_unread_count() -> int:
	return _unread_count


func set_carried_post_id(post_id: StringName) -> void:
	_carried_post_id = post_id
	if is_node_ready():
		_refresh_cards()


func set_closed_post_ids(post_ids: Array[StringName]) -> void:
	_closed_post_ids.clear()
	for post_id: StringName in post_ids:
		if not String(post_id).strip_edges().is_empty():
			_closed_post_ids[post_id] = true
	if is_node_ready():
		_refresh_cards()


func set_filter(mode: FilterMode) -> void:
	var changed := _filter_mode != mode
	_filter_mode = mode
	if is_node_ready():
		_update_filter_buttons()
		_refresh_cards()
		if changed:
			_feed_scroll.scroll_vertical = 0


func get_filter() -> FilterMode:
	return _filter_mode


func _create_card(post: FeedPost) -> FeedPostCard:
	var card: FeedPostCard = POST_CARD_SCENE.instantiate()
	card.set_post(post)
	card.carry_action_pressed.connect(_on_card_carry_action_pressed)
	_apply_card_state(card)
	return card


func _populate_cards(posts_newest_first: Array[FeedPost]) -> void:
	_post_count = 0
	for post: FeedPost in posts_newest_first:
		if post == null:
			continue
		var card := _create_card(post)
		_card_list.add_child(card)
		_post_count += 1


func _clear_cards() -> void:
	for child: Node in _card_list.get_children():
		_card_list.remove_child(child)
		child.free()
	_post_count = 0


func _preserve_scroll_for_card(card: FeedPostCard) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_instance_valid(self) or not is_inside_tree():
		return
	if not is_instance_valid(card) or not card.visible or not _is_open:
		return
	if _feed_scroll.scroll_vertical <= 0:
		return
	var separation: int = _card_list.get_theme_constant(&"separation")
	_feed_scroll.scroll_vertical += ceili(card.size.y) + separation


func _play_notify_anim() -> void:
	if not is_inside_tree() or not _button_anim.has_animation(&"notify"):
		return
	_button_anim.stop()
	_button_anim.play(&"notify")


func _update_unread_badge() -> void:
	var has_unread := _unread_count > 0
	_unread_badge.visible = has_unread
	if has_unread:
		_unread_count_label.text = (
			"%d+" % MAX_BADGE_COUNT if _unread_count > MAX_BADGE_COUNT else str(_unread_count)
		)
	else:
		_unread_count_label.text = "0"


func _update_post_count() -> void:
	_post_count_label.text = "(%d)" % _post_count


func _update_empty_state() -> void:
	if _post_count == 0:
		_empty_label.text = "Waiting for posts..."
		_empty_label.visible = true
		return
	var has_visible_card := false
	for child: Node in _card_list.get_children():
		if child is FeedPostCard and (child as FeedPostCard).visible:
			has_visible_card = true
			break
	if has_visible_card:
		_empty_label.visible = false
		return
	match _filter_mode:
		FilterMode.TO_CHECK:
			_empty_label.text = "No posts left to check."
		FilterMode.ANSWERED:
			_empty_label.text = "No answered posts yet."
		_:
			_empty_label.text = "Waiting for posts..."
	_empty_label.visible = true


func _refresh_cards() -> void:
	for child: Node in _card_list.get_children():
		if child is FeedPostCard:
			_apply_card_state(child as FeedPostCard)
	_update_empty_state()


func _apply_card_state(card: FeedPostCard) -> void:
	var post_id := card.get_post_id()
	var is_closed := _closed_post_ids.has(post_id)
	if is_closed:
		card.set_carry_mode(FeedPostCard.CarryMode.ANSWERED)
	elif _carried_post_id != &"" and post_id == _carried_post_id:
		card.set_carry_mode(FeedPostCard.CarryMode.CARRIED)
	else:
		card.set_carry_mode(FeedPostCard.CarryMode.AVAILABLE)
	match _filter_mode:
		FilterMode.TO_CHECK:
			card.visible = not is_closed
		FilterMode.ANSWERED:
			card.visible = is_closed
		FilterMode.ALL:
			card.visible = true


func _update_filter_buttons() -> void:
	_to_check_filter_button.set_pressed_no_signal(_filter_mode == FilterMode.TO_CHECK)
	_answered_filter_button.set_pressed_no_signal(_filter_mode == FilterMode.ANSWERED)
	_all_filter_button.set_pressed_no_signal(_filter_mode == FilterMode.ALL)


func _on_filter_button_pressed(mode: FilterMode) -> void:
	set_filter(mode)


func _on_card_carry_action_pressed(post_id: StringName) -> void:
	if post_id == &"":
		return
	if post_id == _carried_post_id:
		drop_requested.emit()
		return
	if _closed_post_ids.has(post_id):
		return
	carry_requested.emit(post_id)
	close()


func _on_phone_button_pressed() -> void:
	if _is_open:
		close()
	else:
		open()


func _on_new_posts_pill_pressed() -> void:
	_feed_scroll.scroll_vertical = 0
	_has_unseen_while_scrolled = false
	_new_posts_pill.visible = false


func _on_scroll_value_changed(value: float) -> void:
	if value <= 0.0 and _has_unseen_while_scrolled:
		_has_unseen_while_scrolled = false
		_new_posts_pill.visible = false


func _on_dim_backdrop_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			close()
	elif event is InputEventScreenTouch:
		var touch_event: InputEventScreenTouch = event
		if touch_event.pressed:
			close()
