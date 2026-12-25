class_name CheckRefusal

## Explains why the host refused to start a check, with the line the player sees.

enum Reason { POST_MISSING, WORKSTATION_UNKNOWN, WORKSTATION_UNPOWERED, POST_CLOSED }

const MESSAGES := {
	Reason.POST_MISSING: "This post is no longer in the feed.",
	Reason.WORKSTATION_UNKNOWN: "This workstation isn't working right now.",
	Reason.WORKSTATION_UNPOWERED: "This workstation is not powered.",
	Reason.POST_CLOSED: "You already gave a verdict for this post.",
}

var reason: Reason
var message: String


static func from_dict(data: Dictionary) -> CheckRefusal:
	return CheckRefusal.new(data["reason"])


func _init(p_reason: Reason) -> void:
	reason = p_reason
	message = MESSAGES[reason]


func to_dict() -> Dictionary:
	return {
		"reason": reason,
		"message": message,
	}
