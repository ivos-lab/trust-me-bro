class_name PostDrawer
extends Control

## Sliding drawer showing the carried post inside a workstation screen.
##
## Reads only public FeedPost fields (source, posted_at, text, likes, shares).
## Never receives comments, segment, or host-only factuality.

# Open by default so the carried post sits beside RecordSlot without covering it.
const CLOSED_WIDTH_PX := 112.0
const OPEN_WIDTH_PX := 360.0

@onready var _tab_button: Button = %PostDrawerTab
@onready var _panel: PanelContainer = %PostDrawerPanel
@onready var _source_label: Label = %DrawerPostSource
@onready var _posted_at_label: Label = %DrawerPostedAt
@onready var _text_label: Label = %DrawerPostText
@onready var _counts_label: Label = %DrawerCounts
@onready var _hide_button: Button = %HidePostButton


func _ready() -> void:
	_tab_button.pressed.connect(set_open.bind(true))
	_hide_button.pressed.connect(set_open.bind(false))
	set_open(false)


func show_post(post: FeedPost) -> void:
	if post == null:
		clear()
		return
	_source_label.text = post.source
	_posted_at_label.text = post.posted_at
	_text_label.text = post.text
	_counts_label.text = "%d likes · %d shares" % [post.likes, post.shares]
	set_open(true)


func clear() -> void:
	_source_label.text = ""
	_posted_at_label.text = ""
	_text_label.text = ""
	_counts_label.text = ""
	set_open(false)


func set_open(is_open: bool) -> void:
	_panel.visible = is_open
	_tab_button.visible = not is_open
	custom_minimum_size.x = OPEN_WIDTH_PX if is_open else CLOSED_WIDTH_PX


func is_open() -> bool:
	return _panel.visible
