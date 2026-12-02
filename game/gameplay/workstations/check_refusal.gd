class_name CheckRefusal

## Explains why the host refused to start a check, with the line the player sees.

enum Reason { POST_MISSING, POST_CLOSED, WORKSTATION_UNKNOWN }

const MESSAGES := {
	Reason.POST_MISSING: "This post is no longer in the feed.",
	Reason.POST_CLOSED: "This post already has a verdict.",
	Reason.WORKSTATION_UNKNOWN: "This workstation isn't working right now.",
}

var reason: Reason
var message: String

func _init(p_reason: Reason) -> void:
	reason = p_reason
	message = MESSAGES[reason]

func to_dict() -> Dictionary:
	return {
		"reason": reason,
		"message": message,
	}

static func from_dict(p_dict: Dictionary) -> CheckRefusal:
	return CheckRefusal.new(p_dict["reason"])
