class_name PostDrawer
extends Control

## Sliding drawer showing the carried post inside a workstation screen.
##
## Reads only public FeedPost fields (source, posted_at, text, likes, shares).
## Never receives comments, segment, or host-only factuality.

# Open by default so the carried post sits beside RecordSlot without covering it.
const CLOSED_WIDTH_PX := 112.0
const OPEN_WIDTH_PX := 360.0

var _is_open := false
var _panel_motion: Tween

@onready var _tab_button: Button = %PostDrawerTab
@onready var _panel: PanelContainer = %PostDrawerPanel
@onready var _source_label: Label = %DrawerPostSource
@onready var _posted_at_label: Label = %DrawerPostedAt
@onready var _text_label: Label = %DrawerPostText
@onready var _counts_label: Label = %DrawerCounts
@onready var _hide_button: Button = %HidePostButton


func _ready() -> void:
	for button: Button in [_tab_button, _hide_button]:
		button.button_down.connect(UiMotion.press_button.bind(button))
	_tab_button.pressed.connect(set_open.bind(true))
	_hide_button.pressed.connect(set_open.bind(false))
	_reset_drawer()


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
	_reset_drawer()


func set_open(is_open: bool) -> void:
	if _is_open == is_open:
		return
	_is_open = is_open
	if is_open:
		_panel_motion = UiMotion.slide_in_left(_panel)
	else:
		_panel_motion = UiMotion.slide_out_left(_panel)
	_tab_button.visible = not is_open
	custom_minimum_size.x = OPEN_WIDTH_PX if is_open else CLOSED_WIDTH_PX


func is_open() -> bool:
	return _is_open


func _reset_drawer() -> void:
	if _panel_motion != null and _panel_motion.is_valid():
		_panel_motion.custom_step(UiMotion.FINISH_SEC)
	_is_open = false
	_panel.hide()
	_tab_button.show()
	custom_minimum_size.x = CLOSED_WIDTH_PX
