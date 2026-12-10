class_name DevSettings
extends Resource
## Specific debug-only toggles editable in the Inspector; always disabled in release builds.

static var current := DevSettings.new()

## Skips loading and saving user://profile.json so each editor window starts fresh.
@export var skip_profile_save := false


static func apply(settings: DevSettings) -> void:
	if not OS.is_debug_build() or settings == null:
		current = DevSettings.new()
		return
	current = settings.duplicate(true)
