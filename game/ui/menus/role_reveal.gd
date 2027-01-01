class_name RoleReveal
extends Control

## Private in-match role reveal modal shown when a match starts.
## Privacy invariant: both roles share the same purple card, neutral suspense stage,
## card dimensions, and UiMotion timing.

signal continue_requested

const CITIZEN_DESCRIPTION := "Check posts at workstations, give verdicts, and find the Peddler."
const PEDDLER_DESCRIPTION := "Upload fake posts, plant fake records, and trigger brownouts."
const CITIZEN_ICON := preload("res://assets/textures/ui/icons/icon_citizen.svg")
const PEDDLER_ICON := preload("res://assets/textures/ui/icons/icon_peddler.svg")
# Readable pause after fold_in before UiMotion.turn_card_over adds its 0.20 s wait.
const SUSPENSE_HOLD_SEC := 0.65

var _current_role := RoleRules.Role.NONE
var _reveal_sequence := 0
var _is_closing := false
var _turn_tween: Tween
var _details_tween: Tween

@onready var _role_card: PanelContainer = %RoleCard
@onready var _stage: Control = %Stage
@onready var _suspense_view: VBoxContainer = %SuspenseView
@onready var _suspense_box: PanelContainer = %SuspenseBox
@onready var _revealed_view: VBoxContainer = %RevealedView
@onready var _role_icon: TextureRect = %RoleIcon
@onready var _role_title_label: Label = %RoleTitleLabel
@onready var _mission_card: PanelContainer = %MissionCard
@onready var _role_description_label: Label = %RoleDescriptionLabel
@onready var _continue_button: Button = %ContinueButton


func _ready() -> void:
	_continue_button.button_down.connect(UiMotion.press_button.bind(_continue_button))
	_continue_button.pressed.connect(_on_continue_pressed)
	if get_tree().current_scene == self:
		show_role(RoleRules.Role.CITIZEN)


func show_role(role: RoleRules.Role) -> void:
	_current_role = role
	_reveal_sequence += 1
	_is_closing = false

	_role_title_label.text = RoleRules.get_role_name(role)
	match role:
		RoleRules.Role.CITIZEN:
			_role_description_label.text = CITIZEN_DESCRIPTION
			_role_icon.texture = CITIZEN_ICON
		RoleRules.Role.PEDDLER:
			_role_description_label.text = PEDDLER_DESCRIPTION
			_role_icon.texture = PEDDLER_ICON
		_:
			_cancel_inner_tweens()
			_role_description_label.text = ""
			_role_icon.texture = null
			return

	play_reveal()


func play_reveal() -> void:
	if _is_closing or not RoleRules.is_valid_assigned_role(_current_role):
		return
	_reveal_sequence += 1
	var sequence := _reveal_sequence
	_cancel_inner_tweens()
	_reset_pose(_stage)
	_reset_pose(_mission_card)
	_reset_pose(_continue_button)
	# Ignore early touches while the reveal and button fold-in are still playing.
	_continue_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_suspense_view.visible = true
	_revealed_view.visible = false
	var suspense_pieces: Array[Control] = [_suspense_box]
	var fold_tween := UiMotion.fold_in(_role_card, suspense_pieces)
	fold_tween.finished.connect(
		_on_fold_in_finished.bind(sequence), CONNECT_ONE_SHOT | CONNECT_DEFERRED
	)


func _on_fold_in_finished(sequence: int) -> void:
	if sequence != _reveal_sequence or _is_closing or not visible:
		return
	_turn_tween = create_tween()
	_turn_tween.tween_interval(SUSPENSE_HOLD_SEC)
	_turn_tween.finished.connect(
		_on_suspense_hold_finished.bind(sequence), CONNECT_ONE_SHOT | CONNECT_DEFERRED
	)


func _on_suspense_hold_finished(sequence: int) -> void:
	if sequence != _reveal_sequence or _is_closing or not visible:
		return
	_turn_tween = UiMotion.turn_card_over(_stage, _show_revealed_view.bind(sequence))


func _show_revealed_view(sequence: int) -> void:
	if sequence != _reveal_sequence or _is_closing or not visible:
		return
	_suspense_view.visible = false
	_revealed_view.visible = true
	_continue_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var detail_pieces: Array[Control] = [_continue_button]
	_details_tween = UiMotion.fold_in(_mission_card, detail_pieces)
	_details_tween.finished.connect(
		_on_details_fold_in_finished.bind(sequence), CONNECT_ONE_SHOT | CONNECT_DEFERRED
	)


func _on_details_fold_in_finished(sequence: int) -> void:
	if sequence != _reveal_sequence or _is_closing:
		return
	_continue_button.mouse_filter = Control.MOUSE_FILTER_STOP


func _on_continue_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	_reveal_sequence += 1
	var sequence := _reveal_sequence
	_cancel_inner_tweens()
	var close_tween := UiMotion.fold_out(_role_card)
	close_tween.finished.connect(
		_on_fold_out_finished.bind(sequence), CONNECT_ONE_SHOT | CONNECT_DEFERRED
	)


func _on_fold_out_finished(sequence: int) -> void:
	if sequence != _reveal_sequence:
		return
	_is_closing = false
	continue_requested.emit()


func _cancel_inner_tweens() -> void:
	if _turn_tween != null and _turn_tween.is_valid():
		_turn_tween.kill()
	_turn_tween = null
	if _details_tween != null and _details_tween.is_valid():
		_details_tween.kill()
	_details_tween = null


func _reset_pose(part: Control) -> void:
	part.offset_transform_scale = Vector2.ONE
	part.offset_transform_rotation = 0.0
