class_name FeedPostCard
extends PanelContainer

## Single social-media post card displayed inside the match feed phone.

signal carry_action_pressed(post_id: StringName)

enum CarryMode {
	NONE,
	AVAILABLE,
	CARRIED,
	ANSWERED,
}

const COMMENT_ITEM_SCENE := preload("res://gameplay/feed/feed_comment_item.tscn")

var _post: FeedPost = null
var _comments_expanded := false
var _comments_built := false
var _carry_mode: CarryMode = CarryMode.NONE

@onready var _avatar_label: Label = %AvatarLabel
@onready var _source_label: Label = %SourceLabel
@onready var _posted_at_label: Label = %PostedAtLabel
@onready var _new_pill: PanelContainer = %NewPill
@onready var _status_pill: Control = %StatusPill
@onready var _carrying_pill: PanelContainer = %CarryingPill
@onready var _answered_pill: PanelContainer = %AnsweredPill
@onready var _body_label: Label = %BodyLabel
@onready var _likes_label: Label = %LikesLabel
@onready var _shares_label: Label = %SharesLabel
@onready var _comments_toggle_button: Button = %CommentsToggleButton
@onready var _carry_button: Button = %CarryButton
@onready var _drop_button: Button = %DropButton
@onready var _action_row: HBoxContainer = %ActionRow
@onready var _comments_section: VBoxContainer = %CommentsSection
@onready var _card_anim: AnimationPlayer = %CardAnim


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


static func _extract_avatar_initial(source_name: String) -> String:
	var trimmed := source_name.strip_edges()
	for index: int in range(trimmed.length()):
		var ch := trimmed.substr(index, 1)
		var code := ch.unicode_at(0)
		var is_upper := code >= 65 and code <= 90
		var is_lower := code >= 97 and code <= 122
		var is_digit := code >= 48 and code <= 57
		if is_upper or is_lower or is_digit:
			return ch.to_upper()
	return "?"


func _ready() -> void:
	_action_row.visible = false
	_new_pill.visible = false
	_comments_toggle_button.pressed.connect(toggle_comments)
	_carry_button.pressed.connect(_on_carry_action_pressed)
	_drop_button.pressed.connect(_on_carry_action_pressed)
	_clear_comment_items()
	_apply_post()
	_apply_carry_mode()


func set_post(post: FeedPost) -> void:
	_post = post
	_comments_expanded = false
	_comments_built = false
	if is_node_ready():
		_clear_comment_items()
		_apply_post()


func get_post_id() -> StringName:
	return _post.id if _post != null else &""


func play_landed_feedback() -> void:
	if not is_node_ready() or not is_inside_tree():
		return
	if _card_anim.has_animation(&"landed"):
		_card_anim.stop()
		_card_anim.play(&"landed")


## Moves a control into the card's button row, such as a workstation's Check button.
func add_action(action: Control) -> void:
	if action == null:
		return
	if action.get_parent() == null:
		_action_row.add_child(action)
	else:
		action.reparent(_action_row, false)
	_action_row.visible = true


func set_carry_mode(mode: CarryMode) -> void:
	_carry_mode = mode
	if is_node_ready():
		_apply_carry_mode()


func get_carry_mode() -> CarryMode:
	return _carry_mode


func toggle_comments() -> void:
	if _post == null or _post.comments.is_empty():
		return
	_comments_expanded = not _comments_expanded
	if is_node_ready():
		if _comments_expanded and not _comments_built:
			_build_comment_items()
		_update_comments_ui()


func is_comments_expanded() -> bool:
	return _comments_expanded


func _apply_post() -> void:
	if _post == null:
		_avatar_label.text = ""
		_source_label.text = ""
		_posted_at_label.text = ""
		_body_label.text = ""
		_likes_label.text = ""
		_shares_label.text = ""
		_comments_toggle_button.visible = false
		_comments_section.visible = false
		return
	_avatar_label.text = _extract_avatar_initial(_post.source)
	_source_label.text = _post.source
	_posted_at_label.text = _post.posted_at
	_body_label.text = _post.text
	_likes_label.text = _format_count(_post.likes, "like", "likes")
	_shares_label.text = _format_count(_post.shares, "share", "shares")
	_update_comments_ui()


func _update_comments_ui() -> void:
	var comment_count := _post.comments.size() if _post != null else 0
	_comments_toggle_button.visible = comment_count > 0
	_comments_section.visible = _comments_expanded and comment_count > 0
	if comment_count > 0:
		_comments_toggle_button.text = (
			"Hide comments" if _comments_expanded else "Comments (%d)" % comment_count
		)


func _build_comment_items() -> void:
	_clear_comment_items()
	for comment: CommentResource in _post.comments:
		if comment == null:
			continue
		var item: FeedCommentItem = COMMENT_ITEM_SCENE.instantiate()
		item.set_comment(comment)
		_comments_section.add_child(item)
	_comments_built = true


func _clear_comment_items() -> void:
	for child: Node in _comments_section.get_children():
		_comments_section.remove_child(child)
		child.free()
	_comments_built = false


func _apply_carry_mode() -> void:
	match _carry_mode:
		CarryMode.NONE:
			_status_pill.visible = false
			_carrying_pill.visible = false
			_answered_pill.visible = false
			_carry_button.visible = false
			_drop_button.visible = false
		CarryMode.AVAILABLE:
			_status_pill.visible = false
			_carrying_pill.visible = false
			_answered_pill.visible = false
			_carry_button.visible = true
			_drop_button.visible = false
		CarryMode.CARRIED:
			_status_pill.visible = true
			_carrying_pill.visible = true
			_answered_pill.visible = false
			_carry_button.visible = false
			_drop_button.visible = true
		CarryMode.ANSWERED:
			_status_pill.visible = true
			_carrying_pill.visible = false
			_answered_pill.visible = true
			_carry_button.visible = false
			_drop_button.visible = false


func _on_carry_action_pressed() -> void:
	if _post == null or _carry_mode == CarryMode.ANSWERED or _carry_mode == CarryMode.NONE:
		return
	carry_action_pressed.emit(get_post_id())
