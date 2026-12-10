class_name ProfileStore

## Reads and writes the local player profile JSON with atomic replace and backup fallback.

const DEFAULT_PATH := "user://profile.json"
const PROFILE_ARG_PREFIX := "--profile="
const PROFILE_SLOT_PATH_FORMAT := "user://profile_%s.json"
const SCHEMA_VERSION := 1
const TMP_SUFFIX := ".tmp"
const BAK_SUFFIX := ".bak"
# Allows short safe filenames for --profile=<slot> without path separators or traversal.
const PROFILE_SLOT_PATTERN := "\\A[A-Za-z0-9_-]{1,32}\\z"

static var _slot_regex: RegEx


static func _static_init() -> void:
	_slot_regex = RegEx.new()
	if _slot_regex.compile(PROFILE_SLOT_PATTERN) != OK:
		push_error("ProfileStore failed to compile profile slot regex")


static func resolve_profile_path(
	cmdline_user_args: PackedStringArray = OS.get_cmdline_user_args()
) -> String:
	for arg: String in cmdline_user_args:
		if not arg.begins_with(PROFILE_ARG_PREFIX):
			continue
		var slot := arg.trim_prefix(PROFILE_ARG_PREFIX)
		if _slot_regex.search(slot) != null:
			return PROFILE_SLOT_PATH_FORMAT % slot
	return DEFAULT_PATH


static func load_profile(path: String = DEFAULT_PATH) -> PlayerProfile:
	if path.is_empty():
		return PlayerProfile.new()

	var primary := _try_load_from_file(path)
	if primary != null:
		return primary

	var backup := _try_load_from_file(path + BAK_SUFFIX)
	if backup != null:
		return backup

	return PlayerProfile.new()


static func save_profile(profile: PlayerProfile, path: String = DEFAULT_PATH) -> Error:
	if profile == null or path.is_empty():
		return ERR_INVALID_PARAMETER

	var tmp_path := path + TMP_SUFFIX
	var bak_path := path + BAK_SUFFIX
	var abs_path := ProjectSettings.globalize_path(path)
	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_bak := ProjectSettings.globalize_path(bak_path)

	var dir_err := DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	if dir_err != OK:
		return dir_err

	var payload := profile.to_dict()
	payload["version"] = SCHEMA_VERSION
	var serialized := JSON.stringify(payload)

	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		var open_err := FileAccess.get_open_error()
		return open_err if open_err != OK else ERR_FILE_CANT_OPEN

	var stored := file.store_string(serialized)
	var write_err := file.get_error()
	file.flush()
	var flush_err := file.get_error()
	file.close()
	# Release the file handle before rename so Windows does not reject the replace.
	file = null

	if not stored or write_err != OK or flush_err != OK:
		_remove_file_if_exists(abs_tmp)
		if write_err != OK:
			return write_err
		if flush_err != OK:
			return flush_err
		return ERR_FILE_CANT_WRITE

	# Back up only a valid primary profile so a corrupt primary never wipes a working backup.
	if _try_load_from_file(path) != null:
		var backup_err := DirAccess.copy_absolute(abs_path, abs_bak)
		if backup_err != OK:
			_remove_file_if_exists(abs_tmp)
			return backup_err

	var rename_err := DirAccess.rename_absolute(abs_tmp, abs_path)
	if rename_err != OK:
		_remove_file_if_exists(abs_tmp)
		return rename_err

	return OK


static func _try_load_from_file(file_path: String) -> PlayerProfile:
	if not FileAccess.file_exists(file_path):
		return null

	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return null
	var raw_text := file.get_as_text()
	file.close()

	var json := JSON.new()
	if json.parse(raw_text) != OK:
		return null
	if not (json.data is Dictionary):
		return null

	var data: Dictionary = json.data
	if not data.has("version") or not _is_supported_version(data["version"]):
		return null

	return PlayerProfile.try_from_dict(data)


static func _is_supported_version(raw_version: Variant) -> bool:
	if raw_version is int:
		var version: int = raw_version
		return version >= 1 and version <= SCHEMA_VERSION
	if raw_version is float:
		var version_float: float = raw_version
		if not is_finite(version_float) or version_float != floorf(version_float):
			return false
		return version_float >= 1.0 and version_float <= float(SCHEMA_VERSION)
	return false


static func _remove_file_if_exists(abs_path: String) -> void:
	if FileAccess.file_exists(abs_path):
		DirAccess.remove_absolute(abs_path)
