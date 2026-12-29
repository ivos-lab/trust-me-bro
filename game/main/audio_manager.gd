extends Node

## Autoload playing named SFX/UI sounds and controlling per-bus volume.

# Caps overlapping one-shots to keep audio mixing light on low-end Android phones.
const POOL_SIZE := 8
const BUS_SFX := &"SFX"
const BUS_UI := &"UI"
const SOUND_DIRS: Dictionary[String, StringName] = {
	"res://assets/audio/sfx": BUS_SFX,
	"res://assets/audio/ui": BUS_UI,
}
const SUPPORTED_EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]
const MIN_VOLUME_LINEAR := 0.0
const MAX_VOLUME_LINEAR := 1.0

var _players: Array[AudioStreamPlayer] = []
var _sounds: Dictionary[StringName, _SoundEntry] = {}
var _next_player_index := 0


func _ready() -> void:
	for i: int in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_load_sound_dirs()


func play(sound_name: StringName) -> void:
	var entry: _SoundEntry = _sounds.get(sound_name)
	if entry == null:
		push_warning("AudioManager: unknown sound '%s'" % sound_name)
		return
	var player := _acquire_player()
	player.stream = entry.stream
	player.bus = entry.bus
	player.play()


func set_bus_volume(bus_name: StringName, volume_linear: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_warning("AudioManager: unknown audio bus '%s'" % bus_name)
		return
	if is_nan(volume_linear):
		push_warning("AudioManager: ignoring NaN volume for bus '%s'" % bus_name)
		return
	var clamped := clampf(volume_linear, MIN_VOLUME_LINEAR, MAX_VOLUME_LINEAR)
	# Mute at zero so AudioServer does not store -inf dB.
	AudioServer.set_bus_mute(bus_index, clamped <= MIN_VOLUME_LINEAR)
	if clamped > MIN_VOLUME_LINEAR:
		AudioServer.set_bus_volume_linear(bus_index, clamped)


func get_bus_volume(bus_name: StringName) -> float:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_warning("AudioManager: unknown audio bus '%s'" % bus_name)
		return MIN_VOLUME_LINEAR
	if AudioServer.is_bus_mute(bus_index):
		return MIN_VOLUME_LINEAR
	return AudioServer.get_bus_volume_linear(bus_index)


func _load_sound_dirs(
	list_directory: Callable = Callable(),
	load_resource: Callable = Callable(),
) -> void:
	_sounds.clear()
	for dir_path: String in SOUND_DIRS:
		var bus_name: StringName = SOUND_DIRS[dir_path]
		var file_names: PackedStringArray = (
			list_directory.call(dir_path)
			if list_directory.is_valid()
			else ResourceLoader.list_directory(dir_path)
		)
		file_names.sort()
		for file_name: String in file_names:
			if file_name.ends_with("/"):
				continue
			if not SUPPORTED_EXTENSIONS.has(file_name.get_extension().to_lower()):
				continue
			var sound_path := dir_path.path_join(file_name)
			var sound_name := StringName(file_name.get_basename())
			if _sounds.has(sound_name):
				push_warning(
					(
						"AudioManager: duplicate sound '%s' at '%s'; keeping first"
						% [sound_name, sound_path]
					)
				)
				continue
			var loaded: Variant = (
				load_resource.call(sound_path)
				if load_resource.is_valid()
				else ResourceLoader.load(sound_path)
			)
			var stream := loaded as AudioStream
			if stream == null:
				push_warning("AudioManager: failed to load sound '%s'" % sound_path)
				continue
			_sounds[sound_name] = _SoundEntry.new(stream, bus_name)


func _acquire_player() -> AudioStreamPlayer:
	for player: AudioStreamPlayer in _players:
		if not player.playing:
			return player
	var player := _players[_next_player_index]
	_next_player_index = (_next_player_index + 1) % POOL_SIZE
	return player


class _SoundEntry:
	var stream: AudioStream
	var bus: StringName

	func _init(p_stream: AudioStream, p_bus: StringName) -> void:
		stream = p_stream
		bus = p_bus
