extends GdUnitTestSuite

## Tests for AudioManager bus layout, per-bus volume control, and pooled playback.

const AUDIO_MANAGER_SCRIPT := preload("res://main/audio_manager.gd")
const TEST_SAMPLE_RATE := 8000
const VOLUME_TOLERANCE := 0.001

var _saved_volumes_db: Array[float] = []
var _saved_muted: Array[bool] = []


func before_test() -> void:
	_saved_volumes_db.clear()
	_saved_muted.clear()
	for i: int in AudioServer.get_bus_count():
		_saved_volumes_db.append(AudioServer.get_bus_volume_db(i))
		_saved_muted.append(AudioServer.is_bus_mute(i))


func after_test() -> void:
	for i: int in _saved_volumes_db.size():
		AudioServer.set_bus_volume_db(i, _saved_volumes_db[i])
		AudioServer.set_bus_mute(i, _saved_muted[i])


func test_autoload_is_registered_on_scene_tree_root() -> void:
	var autoload := get_tree().root.get_node_or_null("AudioManager")

	assert_object(autoload).is_not_null()
	assert_object(autoload.get_script()).is_same(AUDIO_MANAGER_SCRIPT)


func test_bus_layout_defines_required_buses_routed_to_master() -> void:
	var required_buses: Array[StringName] = [&"Master", &"Music", &"SFX", &"UI"]
	for bus_name: StringName in required_buses:
		var bus_index := AudioServer.get_bus_index(bus_name)
		assert_int(bus_index).is_greater_equal(0)
		if bus_name != &"Master":
			assert_str(String(AudioServer.get_bus_send(bus_index))).is_equal("Master")


func test_set_bus_volume_updates_only_target_bus() -> void:
	var manager := _create_manager()

	manager.set_bus_volume(&"SFX", 0.5)

	assert_float(manager.get_bus_volume(&"SFX")).is_equal_approx(0.5, VOLUME_TOLERANCE)
	assert_float(manager.get_bus_volume(&"Master")).is_equal_approx(1.0, VOLUME_TOLERANCE)
	assert_float(manager.get_bus_volume(&"Music")).is_equal_approx(1.0, VOLUME_TOLERANCE)
	assert_float(manager.get_bus_volume(&"UI")).is_equal_approx(1.0, VOLUME_TOLERANCE)


func test_set_bus_volume_clamps_bounds_and_mutes_at_zero() -> void:
	var manager := _create_manager()
	var sfx_index := AudioServer.get_bus_index(&"SFX")

	manager.set_bus_volume(&"SFX", -0.5)
	assert_bool(AudioServer.is_bus_mute(sfx_index)).is_true()
	assert_bool(is_finite(AudioServer.get_bus_volume_db(sfx_index))).is_true()
	assert_float(manager.get_bus_volume(&"SFX")).is_equal(0.0)

	manager.set_bus_volume(&"SFX", 1.5)
	assert_bool(AudioServer.is_bus_mute(sfx_index)).is_false()
	assert_float(manager.get_bus_volume(&"SFX")).is_equal_approx(1.0, VOLUME_TOLERANCE)


func test_set_bus_volume_above_zero_unmutes_bus() -> void:
	var manager := _create_manager()
	var music_index := AudioServer.get_bus_index(&"Music")
	manager.set_bus_volume(&"Music", 0.0)
	assert_bool(AudioServer.is_bus_mute(music_index)).is_true()
	assert_float(manager.get_bus_volume(&"Music")).is_equal(0.0)

	manager.set_bus_volume(&"Music", 0.4)

	assert_bool(AudioServer.is_bus_mute(music_index)).is_false()
	assert_float(manager.get_bus_volume(&"Music")).is_equal_approx(0.4, VOLUME_TOLERANCE)


func test_set_bus_volume_nan_keeps_muted_bus_muted() -> void:
	var manager := _create_manager()
	var sfx_index := AudioServer.get_bus_index(&"SFX")
	manager.set_bus_volume(&"SFX", 0.0)

	manager.set_bus_volume(&"SFX", NAN)

	assert_bool(AudioServer.is_bus_mute(sfx_index)).is_true()
	assert_float(manager.get_bus_volume(&"SFX")).is_equal(0.0)


func test_unknown_bus_volume_operations_fail_safely() -> void:
	var manager := _create_manager()

	manager.set_bus_volume(&"MissingBus", 0.5)
	var volume: float = manager.get_bus_volume(&"MissingBus")

	assert_float(volume).is_equal(0.0)


func test_play_starts_registered_sound_on_assigned_bus() -> void:
	var manager := _create_manager()
	var stream := _create_silent_wav()
	_register_test_sound(manager, &"tap", stream, &"UI")

	manager.play(&"tap")

	var player: AudioStreamPlayer = manager._players[0]
	assert_bool(player.playing).is_true()
	assert_object(player.stream).is_same(stream)
	assert_str(String(player.bus)).is_equal("UI")


func test_play_overlaps_concurrent_sounds_and_wraps_pool() -> void:
	var manager := _create_manager()
	var pool_size: int = AUDIO_MANAGER_SCRIPT.POOL_SIZE
	for i: int in pool_size:
		_register_test_sound(manager, StringName("sfx_%d" % i), _create_silent_wav(), &"SFX")
		manager.play(StringName("sfx_%d" % i))

	for i: int in pool_size:
		var player: AudioStreamPlayer = manager._players[i]
		assert_bool(player.playing).is_true()

	var extra_streams: Array[AudioStreamWAV] = []
	for i: int in pool_size + 1:
		var extra_stream := _create_silent_wav()
		extra_streams.append(extra_stream)
		var sound_name := StringName("extra_%d" % i)
		_register_test_sound(manager, sound_name, extra_stream, &"SFX")
		manager.play(sound_name)

	var first_player: AudioStreamPlayer = manager._players[0]
	var second_player: AudioStreamPlayer = manager._players[1]
	assert_bool(first_player.playing).is_true()
	assert_object(first_player.stream).is_same(extra_streams[pool_size])
	assert_bool(second_player.playing).is_true()
	assert_object(second_player.stream).is_same(extra_streams[1])


func test_load_sound_dirs_loads_supported_extensions_and_routes_by_folder() -> void:
	var manager := _create_manager()
	var streams_by_path: Dictionary[String, AudioStreamWAV] = {
		"res://assets/audio/sfx/bell.ogg": _create_silent_wav(),
		"res://assets/audio/sfx/vote.WAV": _create_silent_wav(),
		"res://assets/audio/ui/tap.mp3": _create_silent_wav(),
	}
	var list_dir := func(dir_path: String) -> PackedStringArray:
		if dir_path == "res://assets/audio/sfx":
			return PackedStringArray(["bell.ogg", "vote.WAV", "sub/", "notes.txt"])
		if dir_path == "res://assets/audio/ui":
			return PackedStringArray(["tap.mp3"])
		return PackedStringArray()
	var load_res := func(path: String) -> Resource: return streams_by_path.get(path, null)

	manager._load_sound_dirs(list_dir, load_res)

	assert_int(manager._sounds.size()).is_equal(3)
	assert_str(String(manager._sounds[&"bell"].bus)).is_equal("SFX")
	assert_object(manager._sounds[&"bell"].stream).is_same(
		streams_by_path["res://assets/audio/sfx/bell.ogg"]
	)
	assert_str(String(manager._sounds[&"vote"].bus)).is_equal("SFX")
	assert_object(manager._sounds[&"vote"].stream).is_same(
		streams_by_path["res://assets/audio/sfx/vote.WAV"]
	)
	assert_str(String(manager._sounds[&"tap"].bus)).is_equal("UI")
	assert_object(manager._sounds[&"tap"].stream).is_same(
		streams_by_path["res://assets/audio/ui/tap.mp3"]
	)


func test_load_sound_dirs_keeps_first_sorted_duplicate_without_loading_extras() -> void:
	var manager := _create_manager()
	var ogg_stream := _create_silent_wav()
	var loaded_paths: Array[String] = []
	var list_dir := func(dir_path: String) -> PackedStringArray:
		if dir_path == "res://assets/audio/sfx":
			return PackedStringArray(["tap.wav", "tap.ogg"])
		if dir_path == "res://assets/audio/ui":
			return PackedStringArray(["tap.mp3"])
		return PackedStringArray()
	var load_res := func(path: String) -> Resource:
		loaded_paths.append(path)
		return ogg_stream if path == "res://assets/audio/sfx/tap.ogg" else _create_silent_wav()

	manager._load_sound_dirs(list_dir, load_res)

	assert_array(loaded_paths).contains_exactly(["res://assets/audio/sfx/tap.ogg"])
	assert_int(manager._sounds.size()).is_equal(1)
	assert_str(String(manager._sounds[&"tap"].bus)).is_equal("SFX")
	assert_object(manager._sounds[&"tap"].stream).is_same(ogg_stream)


func test_load_sound_dirs_skips_unreadable_or_non_audio_resources() -> void:
	var manager := _create_manager()
	var list_dir := func(dir_path: String) -> PackedStringArray:
		if dir_path == "res://assets/audio/sfx":
			return PackedStringArray(["missing.ogg", "wrong_type.wav"])
		return PackedStringArray()
	var load_res := func(path: String) -> Resource:
		return Resource.new() if path.ends_with("wrong_type.wav") else null

	manager._load_sound_dirs(list_dir, load_res)

	assert_int(manager._sounds.size()).is_equal(0)


func test_play_unknown_sound_starts_no_player() -> void:
	var manager := _create_manager()

	manager.play(&"does_not_exist")

	for player: AudioStreamPlayer in manager._players:
		assert_bool(player.playing).is_false()


func _create_manager() -> Node:
	var manager: Node = auto_free(AUDIO_MANAGER_SCRIPT.new())
	add_child(manager)
	return manager


func _create_silent_wav(duration_sec: float = 1.0) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = TEST_SAMPLE_RATE
	var data := PackedByteArray()
	data.resize(int(TEST_SAMPLE_RATE * duration_sec))
	stream.data = data
	return stream


func _register_test_sound(
	manager: Node, sound_name: StringName, stream: AudioStream, bus_name: StringName
) -> void:
	manager._sounds[sound_name] = AUDIO_MANAGER_SCRIPT._SoundEntry.new(stream, bus_name)
