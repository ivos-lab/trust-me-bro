class_name CheckRefusal
extends WorkstationRefusal

## Explains why the host refused to start a check.

enum Reason { POST_MISSING, WORKSTATION_UNKNOWN, WORKSTATION_UNPOWERED, POST_CLOSED }

const MESSAGES: Dictionary[Reason, String] = {
	Reason.POST_MISSING: "This post is no longer in the feed.",
	Reason.WORKSTATION_UNKNOWN: "This workstation isn't working right now.",
	Reason.WORKSTATION_UNPOWERED: UNPOWERED_MESSAGE,
	Reason.POST_CLOSED: "You already gave a verdict for this post.",
}

var reason: Reason


func _init(p_reason: Reason) -> void:
	reason = p_reason
	message = MESSAGES[reason]
