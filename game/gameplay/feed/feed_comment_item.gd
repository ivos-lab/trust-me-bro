class_name FeedCommentItem
extends PanelContainer

## Single comment bubble displayed inside an expanded FeedPostCard.

var _comment: CommentResource = null

@onready var _commenter_label: Label = %CommenterLabel
@onready var _comment_text_label: Label = %CommentTextLabel


func _ready() -> void:
	_apply_comment()


func set_comment(comment: CommentResource) -> void:
	_comment = comment
	if is_node_ready():
		_apply_comment()


func _apply_comment() -> void:
	if _comment == null:
		_commenter_label.text = ""
		_comment_text_label.text = ""
		return
	_commenter_label.text = _comment.commenter
	_comment_text_label.text = _comment.text
