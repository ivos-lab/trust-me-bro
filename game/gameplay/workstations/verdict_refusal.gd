class_name VerdictRefusal
extends WorkstationRefusal

## Explains why the host refused a verdict.

enum Reason { NO_RECORD, POST_CLOSED, WORKSTATION_UNPOWERED }

const MESSAGES: Dictionary[Reason, String] = {
	Reason.NO_RECORD: "You need a record to give a verdict.",
	Reason.POST_CLOSED: "You already gave a verdict for this post.",
	Reason.WORKSTATION_UNPOWERED: UNPOWERED_MESSAGE,
}

var reason: Reason


func _init(p_reason: Reason) -> void:
	reason = p_reason
	message = MESSAGES[reason]
