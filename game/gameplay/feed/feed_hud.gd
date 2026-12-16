class_name FeedHud
extends Control

## Phone toggle button and right-side feed drawer overlay for the match HUD.

signal drawer_opened
signal drawer_closed

const POST_CARD_SCENE: PackedScene = preload("res://gameplay/feed/feed_post_card.tscn")
const MAX_BADGE_COUNT := 99
const POP_SCALE := Vector2(1.14, 1.14)
const POP_UP_SEC := 0.10
const POP_DOWN_SEC := 0.14

var _is_drawer_open := false
var _unread_count := 0
var _post_count := 0
var _pending_posts: Array[FeedPost] = []
var _pop_tween: Tween = null

@onready var _safe_area_root: Control = %SafeAreaRoot
@onready var _phone_toggle_button: Button = %PhoneToggleButton
@onready var _unread_badge: PanelContainer = %UnreadBadge
@onready var _unread_count_label: Label = %UnreadCountLabel
@onready var _drawer_panel: PanelContainer = %DrawerPanel
@onready var _post_count_label: Label = %PostCountLabel
@onready var _close_button: Button = %CloseButton
@onready var _feed_scroll: ScrollContainer = %FeedScroll
@onready var _card_list: VBoxContainer = %CardList
@onready var _empty_label: Label = %EmptyLabel


func _ready() -> void:
	resized.connect(_apply_safe_area)
	_phone_toggle_button.pressed.connect(_on_phone_toggle_pressed)
	_close_button.pressed.connect(_on_close_pressed)
	_apply_safe_area()
	if not _pending_posts.is_empty():
		_populate_cards(_pending_posts)
		_pending_posts.clear()
	_drawer_panel.visible = _is_drawer_open
	_update_post_count()
	_update_empty_state()
	_update_unread_badge()


func set_posts(posts_newest_first: Array[FeedPost]) -> void:
	_unread_count = 0
	if not is_node_ready():
		_pending_posts.clear()
		for post: FeedPost in posts_newest_first:
			if post != null:
				_pending_posts.append(post)
		_post_count = _pending_posts.size()
		return
	_clear_cards()
	_populate_cards(posts_newest_first)
	_feed_scroll.scroll_vertical = 0
	_update_post_count()
	_update_empty_state()
	_update_unread_badge()


func add_post(post: FeedPost) -> void:
	if post == null:
		return
	if not is_node_ready():
		_pending_posts.push_front(post)
		_post_count = _pending_posts.size()
		if not _is_drawer_open:
			_unread_count += 1
		return
	var was_scrolled := _is_drawer_open and _feed_scroll.scroll_vertical > 0
	var card := _create_card(post)
	_card_list.add_child(card)
	_card_list.move_child(card, 0)
	_post_count += 1
	_update_post_count()
	_update_empty_state()
	if _is_drawer_open:
		_unread_count = 0
		_update_unread_badge()
		if was_scrolled:
			_preserve_scroll_for_card(card)
	else:
		_unread_count += 1
		_update_unread_badge()
		_play_button_pop()


func open_drawer() -> void:
	if _is_drawer_open:
		return
	_is_drawer_open = true
	_unread_count = 0
	if is_node_ready():
		_drawer_panel.visible = true
		_update_unread_badge()
	drawer_opened.emit()


func close_drawer() -> void:
	if not _is_drawer_open:
		return
	_is_drawer_open = false
	if is_node_ready():
		_drawer_panel.visible = false
	drawer_closed.emit()


func is_drawer_open() -> bool:
	return _is_drawer_open


func get_unread_count() -> int:
	return _unread_count


func _apply_safe_area() -> void:
	if not is_node_ready():
		return
	if not OS.has_feature("mobile"):
		_safe_area_root.offset_left = 0.0
		_safe_area_root.offset_top = 0.0
		_safe_area_root.offset_right = 0.0
		_safe_area_root.offset_bottom = 0.0
		return
	var window_size := Vector2(DisplayServer.window_get_size())
	var viewport_size := get_viewport_rect().size
	var safe_area := DisplayServer.get_display_safe_area()
	if window_size.x <= 0.0 or window_size.y <= 0.0:
		return
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	if safe_area.size.x <= 0 or safe_area.size.y <= 0:
		return
	var scale_x := viewport_size.x / window_size.x
	var scale_y := viewport_size.y / window_size.y
	var inset_left := maxf(0.0, float(safe_area.position.x) * scale_x)
	var inset_top := maxf(0.0, float(safe_area.position.y) * scale_y)
	var inset_right := maxf(0.0, (window_size.x - float(safe_area.end.x)) * scale_x)
	var inset_bottom := maxf(0.0, (window_size.y - float(safe_area.end.y)) * scale_y)
	_safe_area_root.offset_left = inset_left
	_safe_area_root.offset_top = inset_top
	_safe_area_root.offset_right = -inset_right
	_safe_area_root.offset_bottom = -inset_bottom


func _create_card(post: FeedPost) -> FeedPostCard:
	var card := POST_CARD_SCENE.instantiate() as FeedPostCard
	card.set_post(post)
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
	if not is_instance_valid(card) or not _is_drawer_open:
		return
	if _feed_scroll.scroll_vertical <= 0:
		return
	var separation: int = _card_list.get_theme_constant(&"separation")
	_feed_scroll.scroll_vertical += ceili(card.size.y) + separation


func _play_button_pop() -> void:
	if not is_inside_tree():
		return
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	_phone_toggle_button.pivot_offset = _phone_toggle_button.size * 0.5
	_phone_toggle_button.scale = Vector2.ONE
	_pop_tween = create_tween()
	(
		_pop_tween
		. tween_property(_phone_toggle_button, "scale", POP_SCALE, POP_UP_SEC)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	(
		_pop_tween
		. tween_property(_phone_toggle_button, "scale", Vector2.ONE, POP_DOWN_SEC)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_IN_OUT)
	)


func _update_unread_badge() -> void:
	var has_unread := _unread_count > 0
	_unread_badge.visible = has_unread
	if has_unread:
		_unread_count_label.text = (
			"99+" if _unread_count > MAX_BADGE_COUNT else str(_unread_count)
		)
	else:
		_unread_count_label.text = "0"


func _update_post_count() -> void:
	_post_count_label.text = "(%d)" % _post_count


func _update_empty_state() -> void:
	_empty_label.visible = _post_count == 0


func _on_phone_toggle_pressed() -> void:
	if _is_drawer_open:
		close_drawer()
	else:
		open_drawer()


func _on_close_pressed() -> void:
	close_drawer()
