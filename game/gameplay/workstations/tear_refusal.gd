class_name TearRefusal
extends WorkstationRefusal

## Explains why the host refused to tear a record.

enum Reason { NOT_ALLOWED, NO_RECORD, WORKSTATION_UNPOWERED }

const MESSAGES: Dictionary[Reason, String] = {
	Reason.NOT_ALLOWED: "You can't tear records right now.",
	Reason.NO_RECORD: "There is no record to tear.",
	Reason.WORKSTATION_UNPOWERED: UNPOWERED_MESSAGE,
}

var reason: Reason


func _init(p_reason: Reason) -> void:
	reason = p_reason
	message = MESSAGES[reason]
