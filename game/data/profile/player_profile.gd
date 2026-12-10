class_name PlayerProfile

## Stores local player settings persisted on the device.

var display_name := ""


static func try_from_dict(data: Dictionary) -> PlayerProfile:
	if not data.has("display_name"):
		return null
	var raw_name: Variant = data["display_name"]
	if not (raw_name is String):
		return null
	return PlayerProfile.new(raw_name as String)


func _init(p_display_name: String = "") -> void:
	display_name = p_display_name


func to_dict() -> Dictionary:
	return {
		"display_name": display_name,
	}
