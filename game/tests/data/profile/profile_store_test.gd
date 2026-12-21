extends GdUnitTestSuite

## Tests for ProfileStore persistence, backup fallback, and profile slot resolution.

const TEST_PROFILE_PATH := "user://test_profile_store.json"
const TEST_BLOCKER_PATH := "user://test_profile_store_blocker"
const FALLBACK_NAME := "Backup Player"


func before_test() -> void:
	_cleanup_test_files()


func after_test() -> void:
	_cleanup_test_files()


func test_load_profile_missing_file_returns_empty_profile() -> void:
	var profile := ProfileStore.load_profile(TEST_PROFILE_PATH)

	assert_object(profile).is_not_null()
	assert_str(profile.display_name).is_empty()


func test_save_and_load_profile_round_trip_preserves_display_name(
	case_name: String,
	display_name: String,
	_test_parameters := [
		["ascii name", "Juan Dela Cruz"],
		["unicode name", "Peña"],
	]
) -> void:
	var save_err := ProfileStore.save_profile(PlayerProfile.new(display_name), TEST_PROFILE_PATH)
	var loaded := ProfileStore.load_profile(TEST_PROFILE_PATH)

	assert_int(save_err).append_failure_message(case_name).is_equal(OK)
	assert_str(loaded.display_name).append_failure_message(case_name).is_equal(display_name)
	assert_bool(FileAccess.file_exists(TEST_PROFILE_PATH + ProfileStore.TMP_SUFFIX)).is_false()


func test_save_profile_overwrite_creates_backup_of_previous_profile() -> void:
	ProfileStore.save_profile(PlayerProfile.new("First Name"), TEST_PROFILE_PATH)
	ProfileStore.save_profile(PlayerProfile.new("Second Name"), TEST_PROFILE_PATH)

	var save_err := ProfileStore.save_profile(PlayerProfile.new("Third Name"), TEST_PROFILE_PATH)

	assert_int(save_err).is_equal(OK)
	assert_bool(FileAccess.file_exists(TEST_PROFILE_PATH + ProfileStore.BAK_SUFFIX)).is_true()
	(
		assert_str(
			ProfileStore.load_profile(TEST_PROFILE_PATH + ProfileStore.BAK_SUFFIX).display_name
		)
		. is_equal("Second Name")
	)


func test_load_profile_corrupt_primary_falls_back_to_backup() -> void:
	_seed_backup_profile("Second Name")
	_write_raw_text(TEST_PROFILE_PATH, "{broken json")

	var loaded := ProfileStore.load_profile(TEST_PROFILE_PATH)

	assert_str(loaded.display_name).is_equal("Second Name")


func test_save_profile_corrupt_primary_preserves_valid_backup() -> void:
	_seed_backup_profile(FALLBACK_NAME)
	_write_raw_text(TEST_PROFILE_PATH, "{broken json")

	var save_err := ProfileStore.save_profile(
		PlayerProfile.new("Recovered Name"), TEST_PROFILE_PATH
	)

	assert_int(save_err).is_equal(OK)
	assert_str(ProfileStore.load_profile(TEST_PROFILE_PATH).display_name).is_equal("Recovered Name")
	(
		assert_str(
			ProfileStore.load_profile(TEST_PROFILE_PATH + ProfileStore.BAK_SUFFIX).display_name
		)
		. is_equal(FALLBACK_NAME)
	)


func test_corrupt_primary_field_types_fall_back_to_backup(
	case_name: String,
	raw_json: String,
	_test_parameters := [
		["numeric display_name", '{"version": 1, "display_name": 123}'],
		["null display_name", '{"version": 1, "display_name": null}'],
		["missing display_name", '{"version": 1}'],
	]
) -> void:
	_seed_backup_profile(FALLBACK_NAME)
	_write_raw_text(TEST_PROFILE_PATH, raw_json)

	var loaded := ProfileStore.load_profile(TEST_PROFILE_PATH)

	assert_str(loaded.display_name).append_failure_message(case_name).is_equal(FALLBACK_NAME)


func test_non_dictionary_json_root_fails_safely(
	case_name: String,
	raw_json: String,
	_test_parameters := [
		["array root", "[]"],
		["null root", "null"],
		["number root", "123"],
	]
) -> void:
	_seed_backup_profile(FALLBACK_NAME)
	_write_raw_text(TEST_PROFILE_PATH, raw_json)

	var loaded := ProfileStore.load_profile(TEST_PROFILE_PATH)

	assert_str(loaded.display_name).append_failure_message(case_name).is_equal(FALLBACK_NAME)


func test_invalid_schema_version_falls_back_to_backup(
	case_name: String,
	raw_json: String,
	_test_parameters := [
		["zero version", '{"version": 0, "display_name": "Bad"}'],
		["negative version", '{"version": -1, "display_name": "Bad"}'],
		["fractional version", '{"version": 1.5, "display_name": "Bad"}'],
		["string version", '{"version": "1", "display_name": "Bad"}'],
		["null version", '{"version": null, "display_name": "Bad"}'],
		["future version", '{"version": 999, "display_name": "Bad"}'],
		["missing version", '{"display_name": "Bad"}'],
	]
) -> void:
	_seed_backup_profile(FALLBACK_NAME)
	_write_raw_text(TEST_PROFILE_PATH, raw_json)

	var loaded := ProfileStore.load_profile(TEST_PROFILE_PATH)

	assert_str(loaded.display_name).append_failure_message(case_name).is_equal(FALLBACK_NAME)


func test_both_primary_and_backup_corrupt_returns_empty_profile() -> void:
	_write_raw_text(TEST_PROFILE_PATH, "{corrupt primary")
	_write_raw_text(TEST_PROFILE_PATH + ProfileStore.BAK_SUFFIX, "{corrupt backup")

	var loaded := ProfileStore.load_profile(TEST_PROFILE_PATH)

	assert_object(loaded).is_not_null()
	assert_str(loaded.display_name).is_empty()


func test_save_profile_null_returns_invalid_parameter() -> void:
	var save_err := ProfileStore.save_profile(null, TEST_PROFILE_PATH)

	assert_int(save_err).is_equal(ERR_INVALID_PARAMETER)
	assert_bool(FileAccess.file_exists(TEST_PROFILE_PATH)).is_false()


func test_save_profile_unwritable_path_returns_error() -> void:
	# Place a regular file where a parent directory is required so creation fails on every OS.
	_write_raw_text(TEST_BLOCKER_PATH, "not a directory")
	var blocked_path := TEST_BLOCKER_PATH + "/profile.json"

	var save_err := ProfileStore.save_profile(PlayerProfile.new("Blocked"), blocked_path)

	assert_int(save_err).is_not_equal(OK)


func test_resolve_profile_path_uses_valid_slot_or_default(
	case_name: String,
	args: PackedStringArray,
	expected_path: String,
	_test_parameters := [
		["no args", PackedStringArray(), ProfileStore.DEFAULT_PATH],
		["numeric slot", PackedStringArray(["--profile=2"]), "user://profile_2.json"],
		[
			"named slot",
			PackedStringArray(["--other", "--profile=host_1"]),
			"user://profile_host_1.json"
		],
		["empty slot", PackedStringArray(["--profile="]), ProfileStore.DEFAULT_PATH],
		[
			"path traversal rejected",
			PackedStringArray(["--profile=../evil"]),
			ProfileStore.DEFAULT_PATH
		],
		["slash rejected", PackedStringArray(["--profile=a/b"]), ProfileStore.DEFAULT_PATH],
		["space rejected", PackedStringArray(["--profile=bad name"]), ProfileStore.DEFAULT_PATH],
	]
) -> void:
	var resolved := ProfileStore.resolve_profile_path(args)

	assert_str(resolved).append_failure_message(case_name).is_equal(expected_path)


func _seed_backup_profile(display_name: String) -> void:
	ProfileStore.save_profile(PlayerProfile.new(display_name), TEST_PROFILE_PATH)
	ProfileStore.save_profile(PlayerProfile.new("Latest"), TEST_PROFILE_PATH)


func _write_raw_text(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)
	file.close()


func _cleanup_test_files() -> void:
	var paths: Array[String] = [
		TEST_PROFILE_PATH,
		TEST_PROFILE_PATH + ProfileStore.TMP_SUFFIX,
		TEST_PROFILE_PATH + ProfileStore.BAK_SUFFIX,
		TEST_BLOCKER_PATH,
	]
	for path: String in paths:
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			DirAccess.remove_absolute(abs_path)
