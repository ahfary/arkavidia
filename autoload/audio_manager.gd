# AudioManager autoload: manages BGM playlist looping, Master/BGM/SFX volumes, mute/fullscreen toggles, and ConfigFile settings persistence.
extends Node

signal track_changed(track_path: String, playlist_index: int)
signal settings_changed()

const DEFAULT_SETTINGS_PATH: String = "user://settings.cfg"
const BASE_BGM_HEADROOM_DB: float = -6.0
const BASE_SFX_HEADROOM_DB: float = -4.0

const DEFAULT_PLAYLIST: Array[String] = [
	"res://assets/audio/bgm_daily_01.wav",
	"res://assets/audio/bgm_daily_02.wav",
]

@export var bgm_playlist: Array[String] = [
	"res://assets/audio/bgm_daily_01.wav",
	"res://assets/audio/bgm_daily_02.wav",
]
@export_range(-60.0, 6.0, 0.5) var bgm_volume_db: float = -12.0
@export var autoplay_bgm: bool = true
@export var loop_bgm: bool = true

var settings_path: String = DEFAULT_SETTINGS_PATH
var master_volume: float = 1.0
var bgm_volume: float = 0.75
var sfx_volume: float = 0.85
var muted: bool = false
var fullscreen: bool = false

var _bgm_player: AudioStreamPlayer = null
var _sfx_player: AudioStreamPlayer = null
var _ui_chime_stream: AudioStreamWAV = null
var _current_bgm_path: String = ""
var _playlist_index: int = 0
var _using_playlist: bool = true
var _should_loop: bool = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if bgm_playlist.is_empty():
		bgm_playlist = DEFAULT_PLAYLIST.duplicate()

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	_bgm_player.bus = &"Master"
	_bgm_player.finished.connect(_on_bgm_finished)
	add_child(_bgm_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "SfxPlayer"
	_sfx_player.bus = &"Master"
	add_child(_sfx_player)

	load_settings()

	if autoplay_bgm:
		start_playlist(0)

func _exit_tree() -> void:
	_should_loop = false
	if _bgm_player != null:
		_bgm_player.stop()
		_bgm_player.stream = null
	if _sfx_player != null:
		_sfx_player.stop()
		_sfx_player.stream = null
	_ui_chime_stream = null

func start_playlist(start_index: int = 0) -> bool:
	if bgm_playlist.is_empty():
		return false
	_using_playlist = true
	_should_loop = loop_bgm
	_playlist_index = posmod(start_index, bgm_playlist.size())
	return _play_playlist_index(_playlist_index)

func next_bgm() -> bool:
	if bgm_playlist.is_empty():
		return false
	_using_playlist = true
	_should_loop = loop_bgm
	_playlist_index = (_playlist_index + 1) % bgm_playlist.size()
	return _play_playlist_index(_playlist_index)

func play_bgm_path(path: String, volume_db_override: float = NAN) -> bool:
	if path.is_empty():
		return false
	if not is_nan(volume_db_override):
		set_bgm_volume_db(volume_db_override)
	if _current_bgm_path == path and _bgm_player.playing:
		return true
	if not ResourceLoader.exists(path):
		push_warning("AudioManager: BGM resource not found at '%s'" % path)
		return false
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		push_warning("AudioManager: Failed to load AudioStream at '%s'" % path)
		return false
	var idx: int = bgm_playlist.find(path)
	if idx >= 0:
		_using_playlist = true
		_playlist_index = idx
	else:
		_using_playlist = false
	_current_bgm_path = path
	_play_stream(stream)
	track_changed.emit(_current_bgm_path, _playlist_index)
	return true

func play_bgm(stream: AudioStream, volume_db_override: float = NAN) -> void:
	if stream == null or _bgm_player == null:
		return
	_using_playlist = false
	_current_bgm_path = stream.resource_path
	if not is_nan(volume_db_override):
		set_bgm_volume_db(volume_db_override)
	_play_stream(stream)
	track_changed.emit(_current_bgm_path, -1)

func stop_bgm() -> void:
	_should_loop = false
	if _bgm_player != null:
		_bgm_player.stop()

func set_bgm_volume_db(db: float) -> void:
	bgm_volume_db = clampf(db, -80.0, 6.0)
	if _bgm_player != null:
		_bgm_player.volume_db = bgm_volume_db

func get_bgm_volume_db() -> float:
	return bgm_volume_db

func set_bgm_volume_linear(linear: float) -> void:
	set_bgm_volume(linear, false)

func set_master_volume(linear: float, persist: bool = true) -> void:
	master_volume = clampf(linear, 0.0, 1.0)
	_apply_audio_settings()
	if persist:
		save_settings()
	settings_changed.emit()

func get_master_volume() -> float:
	return master_volume

func set_bgm_volume(linear: float, persist: bool = true) -> void:
	bgm_volume = clampf(linear, 0.0, 1.0)
	_apply_audio_settings()
	if persist:
		save_settings()
	settings_changed.emit()

func get_bgm_volume() -> float:
	return bgm_volume

func set_sfx_volume(linear: float, persist: bool = true) -> void:
	sfx_volume = clampf(linear, 0.0, 1.0)
	_apply_audio_settings()
	if persist:
		save_settings()
	settings_changed.emit()

func get_sfx_volume() -> float:
	return sfx_volume

func set_muted(is_muted: bool, persist: bool = true) -> void:
	muted = is_muted
	_apply_audio_settings()
	if persist:
		save_settings()
	settings_changed.emit()

func is_muted() -> bool:
	return muted

func set_fullscreen(enabled: bool, persist: bool = true) -> void:
	fullscreen = enabled
	_apply_display_settings()
	if persist:
		save_settings()
	settings_changed.emit()

func is_fullscreen() -> bool:
	return fullscreen

func play_sfx(stream: AudioStream, volume_offset_db: float = 0.0) -> void:
	if stream == null or _sfx_player == null or muted or sfx_volume <= 0.001:
		return
	_sfx_player.stream = stream
	_sfx_player.volume_db = clampf(BASE_SFX_HEADROOM_DB + linear_to_db(sfx_volume) + volume_offset_db, -80.0, 6.0)
	_sfx_player.play()

func play_ui_test_chime() -> void:
	if _ui_chime_stream == null:
		_ui_chime_stream = _build_ui_test_chime()
	play_sfx(_ui_chime_stream)

func save_settings() -> bool:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "bgm_volume", bgm_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "muted", muted)
	cfg.set_value("display", "fullscreen", fullscreen)
	var err: Error = cfg.save(settings_path)
	return err == OK

func load_settings() -> bool:
	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load(settings_path)
	if err == OK:
		master_volume = clampf(float(cfg.get_value("audio", "master_volume", 1.0)), 0.0, 1.0)
		bgm_volume = clampf(float(cfg.get_value("audio", "bgm_volume", 0.75)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.85)), 0.0, 1.0)
		muted = bool(cfg.get_value("audio", "muted", false))
		fullscreen = bool(cfg.get_value("display", "fullscreen", false))
	else:
		master_volume = 1.0
		bgm_volume = 0.75
		sfx_volume = 0.85
		muted = false
		fullscreen = false
	_apply_audio_settings()
	_apply_display_settings()
	settings_changed.emit()
	return err == OK

func reset_settings() -> void:
	master_volume = 1.0
	bgm_volume = 0.75
	sfx_volume = 0.85
	muted = false
	fullscreen = false
	_apply_audio_settings()
	_apply_display_settings()
	save_settings()
	settings_changed.emit()

func is_bgm_playing() -> bool:
	return _bgm_player != null and _bgm_player.playing

func get_bgm_player() -> AudioStreamPlayer:
	return _bgm_player

func get_current_bgm_path() -> String:
	return _current_bgm_path

func get_current_playlist_index() -> int:
	return _playlist_index

func get_playlist() -> Array[String]:
	return bgm_playlist.duplicate()

func _apply_audio_settings() -> void:
	var master_db: float = -80.0 if master_volume <= 0.001 else clampf(linear_to_db(master_volume), -80.0, 6.0)
	AudioServer.set_bus_volume_db(0, master_db)
	AudioServer.set_bus_mute(0, muted)

	var target_bgm_db: float = -80.0 if bgm_volume <= 0.001 else clampf(BASE_BGM_HEADROOM_DB + linear_to_db(bgm_volume), -80.0, 6.0)
	set_bgm_volume_db(target_bgm_db)

	if _sfx_player != null:
		_sfx_player.volume_db = -80.0 if sfx_volume <= 0.001 else clampf(BASE_SFX_HEADROOM_DB + linear_to_db(sfx_volume), -80.0, 6.0)

func _apply_display_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var target_mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != target_mode:
		DisplayServer.window_set_mode(target_mode)

func _build_ui_test_chime() -> AudioStreamWAV:
	var mix_rate: int = 22050
	var duration: float = 0.18
	var sample_count: int = int(float(mix_rate) * duration)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(sample_count * 2)
	for i: int in range(sample_count):
		var t: float = float(i) / float(mix_rate)
		var env: float = minf(1.0, t / 0.008) * exp(-t * 14.0)
		var wave: float = (sin(TAU * 660.0 * t) * 0.65 + sin(TAU * 990.0 * t) * 0.35) * env * 0.45
		var s16: int = clampi(int(round(wave * 32767.0)), -32768, 32767)
		var u16: int = s16 & 0xFFFF
		bytes[i * 2] = u16 & 0xFF
		bytes[i * 2 + 1] = (u16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = bytes
	return wav

func _play_playlist_index(index: int) -> bool:
	if bgm_playlist.is_empty():
		return false
	var count: int = bgm_playlist.size()
	for offset: int in range(count):
		var candidate_idx: int = (index + offset) % count
		var path: String = bgm_playlist[candidate_idx]
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path) as AudioStream
			if stream != null:
				_playlist_index = candidate_idx
				_current_bgm_path = path
				_play_stream(stream)
				track_changed.emit(_current_bgm_path, _playlist_index)
				return true
		push_warning("AudioManager: Failed to load playlist BGM at '%s'" % path)
	return false

func _play_stream(stream: AudioStream) -> void:
	_should_loop = loop_bgm
	_bgm_player.stream = stream
	_bgm_player.volume_db = bgm_volume_db
	_bgm_player.play()

func _on_bgm_finished() -> void:
	if not _should_loop or _bgm_player == null:
		return
	if _using_playlist and bgm_playlist.size() > 1:
		next_bgm()
	elif _bgm_player.stream != null:
		_bgm_player.play()
