class_name FeedPostCard
extends PanelContainer

## Single post card displayed inside the match feed drawer.

var _post: FeedPost = null

@onready var _source_label: Label = %SourceLabel
@onready var _posted_at_label: Label = %PostedAtLabel
@onready var _body_label: Label = %BodyLabel
@onready var _likes_label: Label = %LikesLabel
@onready var _action_row: HBoxContainer = %ActionRow


static func _format_likes(likes: int) -> String:
	var safe_likes := maxi(likes, 0)
	var formatted := _format_with_commas(safe_likes)
	var unit := "like" if safe_likes == 1 else "likes"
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
	_action_row.visible = false
	_apply_post()


func set_post(post: FeedPost) -> void:
	_post = post
	if is_node_ready():
		_apply_post()


func get_post_id() -> StringName:
	return _post.id if _post != null else &""


func _apply_post() -> void:
	if _post == null:
		_source_label.text = ""
		_posted_at_label.text = ""
		_body_label.text = ""
		_likes_label.text = ""
		return
	_source_label.text = _post.source
	_posted_at_label.text = _post.posted_at
	_body_label.text = _post.text
	_likes_label.text = _format_likes(_post.likes)
