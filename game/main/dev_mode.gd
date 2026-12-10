class_name DevMode
## Global dev-mode toggle for debug builds; always false in release builds.

static var enabled := false


static func set_enabled(value: bool) -> void:
	enabled = OS.is_debug_build() and value
