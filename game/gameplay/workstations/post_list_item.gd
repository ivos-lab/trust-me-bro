class_name PostListItem
extends VBoxContainer

## One post in a workstation's post list, shown as the same card as in the feed.
##
## The card belongs to the feed, so a change to how posts look appears here too. This only adds
## the Saved label and the Check button that picks the post.

signal picked(post_id: StringName)

@onready var _card: FeedPostCard = %Card
@onready var _saved_label: Label = %SavedLabel
@onready var _check_button: Button = %CheckButton


func _ready() -> void:
	_card.add_action(_saved_label)
	_card.add_action(_check_button)
	_check_button.button_down.connect(UiMotion.press_button.bind(_check_button))
	_check_button.pressed.connect(func() -> void: picked.emit(_card.get_post_id()))


func show_option(option: PostOption) -> void:
	_card.set_post(option.post)
	_saved_label.visible = option.is_saved
