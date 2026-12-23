extends GdUnitTestSuite

## Tests for DevSettings debug-only profile save overrides.


func test_skip_profile_save_defaults_to_false() -> void:
	var settings := DevSettings.new()

	assert_bool(settings.skip_profile_save).is_false()


func test_should_skip_profile_save_returns_true_in_debug_when_enabled() -> void:
	var settings := DevSettings.new()
	settings.skip_profile_save = true

	var should_skip := settings.should_skip_profile_save(true)

	assert_bool(should_skip).is_true()


func test_should_skip_profile_save_returns_false_in_release_when_enabled() -> void:
	var settings := DevSettings.new()
	settings.skip_profile_save = true

	var should_skip := settings.should_skip_profile_save(false)

	assert_bool(should_skip).is_false()
