class_name DevSettings
extends Resource

## Specific debug-only toggles edited via res://debug/tools/dev_settings.tres.
## Always off in release builds, and safely ignored if game/debug/ is excluded from export.

## Skips loading and saving user://profile.json so each debug window starts fresh.
@export var skip_profile_save := false


func should_skip_profile_save(is_debug_build: bool = OS.is_debug_build()) -> bool:
	return is_debug_build and skip_profile_save
