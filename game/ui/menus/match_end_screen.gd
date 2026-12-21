class_name MatchEndScreen
extends Control

## Standalone placeholder end screen shown when a match ends.

# TEMP: placeholder end screen layout; replace with final end screen art, match summary, and play-again flow once ready.

signal return_to_menu_requested

const DEFAULT_OUTCOME_TITLE := "Match Over"
const DEFAULT_REASON_TEXT := "The match has ended."
const PEDDLER_OUT_OUTCOME_TITLE := "Citizens Win!"
const PEDDLER_OUT_REASON_TEXT := "The Peddler is out."

var _outcome_text := DEFAULT_OUTCOME_TITLE
var _reason_text := DEFAULT_REASON_TEXT

@onready var _outcome_label: Label = %OutcomeLabel
@onready var _reason_label: Label = %ReasonLabel
@onready var _return_button: Button = %ReturnButton


func _ready() -> void:
	_return_button.pressed.connect(return_to_menu_requested.emit)
	_apply_labels()


func show_result(reason: StringName) -> void:
	match reason:
		LobbyRules.END_REASON_PEDDLER_OUT:
			_outcome_text = PEDDLER_OUT_OUTCOME_TITLE
			_reason_text = PEDDLER_OUT_REASON_TEXT
		_:
			_outcome_text = DEFAULT_OUTCOME_TITLE
			var raw_reason := String(reason).strip_edges()
			_reason_text = (
				DEFAULT_REASON_TEXT if raw_reason.is_empty() else "Reason: %s" % raw_reason
			)

	if is_node_ready():
		_apply_labels()


func _apply_labels() -> void:
	_outcome_label.text = _outcome_text
	_reason_label.text = _reason_text
