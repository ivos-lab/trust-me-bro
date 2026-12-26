class_name ArrangeGroceriesMinigame
extends Control

## The Supermarket's arranging activity: each finished section leads to the next one.
##
## The sections play in their order in the scene tree. Finishing says nothing about the post.

signal completed
signal closed

# Long enough to see the finished section before the next one takes its place.
const SECTION_PAUSE_SEC := 0.7
const FADE_SEC := 0.25
const PROMPT_START := "Arrange the %s"
const PROMPT_PLACED := "Nice!"
const PROMPT_REJECTED := "Wrong spot! Try another"
const PROMPT_SECTION_DONE := "The %s is done!"
const PROMPT_ALL_DONE := "No tasks left!"

var _is_round_active := false
var _section_index := 0
var _sections: Array[ArrangeSection] = []
var _section_tween: Tween

@onready var _sections_parent: Control = %Sections
@onready var _prompt_label: Label = %PromptLabel
@onready var _progress_label: Label = %ProgressLabel
@onready var _close_button: TextureButton = %CloseButton


func _ready() -> void:
	for section: ArrangeSection in _sections_parent.get_children():
		_sections.append(section)
		section.item_placed.connect(_on_item_placed)
		section.item_rejected.connect(_on_item_rejected)
		section.finished.connect(_on_section_finished)
	_close_button.pressed.connect(_on_close_pressed)
	visibility_changed.connect(_on_visibility_changed)
	start()


## Resets every section and begins again from the first one.
func start() -> void:
	_stop_round()
	_is_round_active = true
	for section: ArrangeSection in _sections:
		section.start()
	_show_section(0)


func get_current_section() -> ArrangeSection:
	return _sections[_section_index]


func get_sections() -> Array[ArrangeSection]:
	return _sections


func _show_section(index: int) -> void:
	_section_index = index
	for section: ArrangeSection in _sections:
		section.visible = section == get_current_section()
		section.modulate.a = 1.0
	_prompt_label.text = PROMPT_START % get_current_section().section_name
	_progress_label.text = "%d/%d" % [index + 1, _sections.size()]


# A round that ended early must never send completed from a pause that was still running.
func _stop_round() -> void:
	_is_round_active = false
	if _section_tween != null:
		_section_tween.kill()
	for section: ArrangeSection in _sections:
		section.stop()


func _go_to_next_section() -> void:
	_show_section(_section_index + 1)
	get_current_section().modulate.a = 0.0
	_section_tween = create_tween()
	_section_tween.tween_property(get_current_section(), ^"modulate:a", 1.0, FADE_SEC)


func _finish_round() -> void:
	_is_round_active = false
	completed.emit()


func _on_item_placed() -> void:
	_prompt_label.text = PROMPT_PLACED


func _on_item_rejected() -> void:
	_prompt_label.text = PROMPT_REJECTED


func _on_section_finished() -> void:
	if not _is_round_active:
		return

	var is_last := _section_index == _sections.size() - 1
	_prompt_label.text = (
		PROMPT_ALL_DONE if is_last else PROMPT_SECTION_DONE % get_current_section().section_name
	)
	_section_tween = create_tween()
	_section_tween.tween_interval(SECTION_PAUSE_SEC)
	_section_tween.tween_callback(_finish_round if is_last else _go_to_next_section)


func _on_close_pressed() -> void:
	_stop_round()
	closed.emit()


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_stop_round()
