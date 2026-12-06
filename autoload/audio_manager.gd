# AudioManager autoload: manages BGM playlist looping, Master/BGM/SFX volumes, mute/fullscreen toggles, and ConfigFile settings persistence.
extends Node

signal track_changed(track_path: String, playlist_index: int)
signal settings_changed()

const DEFAULT_SETTINGS_PATH: String = "user://settings.cfg"
const BASE_BGM_HEADROOM_DB: float = -6.0
const BASE_SFX_HEADROOM_DB: float = -4.0
const SFX_POOL_SIZE: int = 8
const WALK_SFX_PATH: String = "res://assets/audio/sfx/walk/u_3x9ga8wevj-walking-sound-effect-272246.mp3"
const TYPING_LOOP_PATHS: Dictionary = {
	"typewriter": "res://assets/audio/sfx/typing/mixkit-old-typewriter-typing-1372.wav",
	"keyboard": "res://assets/audio/sfx/typing/mixkit-keyboard-slow-typing-1391.wav",
}
const SFX_LIBRARY: Dictionary = {
	"attack_swing": [
		"res://assets/audio/sfx/attack/mixkit-sword-slash-swoosh-1476.mp3",
		"res://assets/audio/sfx/attack/daviddumaisaudio-sword-slash-and-swing-185432.mp3",
		"res://assets/audio/sfx/attack/freesound_community-slashkut-108175.mp3",
	],
	"enemy_attack": [
		"res://assets/audio/sfx/attack/freesound_community-sword-sound-2-36274.mp3",
		"res://assets/audio/sfx/attack/yodguard-spider-attack-1-482542.mp3",
	],
	"hit_impact": [
		"res://assets/audio/sfx/hit/mixkit-impact-of-a-blow-2150.wav",
		"res://assets/audio/sfx/hit/mixkit-impact-of-a-strong-punch-2155.mp3",
		"res://assets/audio/sfx/hit/mixkit-hitting-the-ball-on-the-ground-2083.wav",
	],
	"player_hurt": [
		"res://assets/audio/sfx/hit/mixkit-impact-of-a-strong-punch-2155.mp3",
		"res://assets/audio/sfx/hit/mixkit-impact-of-a-blow-2150.wav",
	],
	"dash": [
		"res://assets/audio/sfx/jump/lumora_studios-pixel-jump-319167.mp3",
		"res://assets/audio/sfx/jump/vadim_makes_sound-retro-arcade-player-jump-622945.mp3",
	],
	"interact": [
		"res://assets/audio/sfx/card/card-place-1.ogg",
		"res://assets/audio/sfx/card/card-place-2.ogg",
	],
	"pickup": [
		"res://assets/audio/sfx/puzzle/freesound_community-puzzle-pieces-2-89249.mp3",
	],
	"puzzle_ok": [
		"res://assets/audio/sfx/puzzle/freesound_community-puzzle-pieces-2-89249.mp3",
	],
	"puzzle_error": [
		"res://assets/audio/sfx/puzzle/freesound_community-puzzle-error-47187.mp3",
	],
	"card_slide": [
		"res://assets/audio/sfx/card/card-slide-1.ogg",
		"res://assets/audio/sfx/card/card-slide-2.ogg",
		"res://assets/audio/sfx/card/card-slide-3.ogg",
		"res://assets/audio/sfx/card/card-slide-4.ogg",
		"res://assets/audio/sfx/card/card-slide-5.ogg",
		"res://assets/audio/sfx/card/card-slide-6.ogg",
	],
	"card_place": [
		"res://assets/audio/sfx/card/card-place-1.ogg",
		"res://assets/audio/sfx/card/card-place-2.ogg",
		"res://assets/audio/sfx/card/card-place-3.ogg",
		"res://assets/audio/sfx/card/card-place-4.ogg",
	],
	"card_shuffle": [
		"res://assets/audio/sfx/card/card-shuffle.ogg",
		"res://assets/audio/sfx/card/card-fan-1.ogg",
	],
	"coin_lay": [
		"res://assets/audio/sfx/card/chip-lay-1.ogg",
		"res://assets/audio/sfx/card/chip-lay-2.ogg",
		"res://assets/audio/sfx/card/chip-lay-3.ogg",
		"res://assets/audio/sfx/card/chips-handle-1.ogg",
		"res://assets/audio/sfx/card/chips-handle-2.ogg",
		"res://assets/audio/sfx/card/chips-handle-3.ogg",
	],
	"coin_stack": [
		"res://assets/audio/sfx/card/chips-stack-1.ogg",
		"res://assets/audio/sfx/card/chips-stack-2.ogg",
		"res://assets/audio/sfx/card/chips-stack-3.ogg",
	],
	"ui_click": [
		"res://assets/audio/sfx/card/card-place-2.ogg",
		"res://assets/audio/sfx/card/card-place-3.ogg",
	],
}
const DEFAULT_MAX_DURATIONS: Dictionary = {
	"pickup": 0.65,
	"puzzle_ok": 0.65,
	"attack_swing": 0.75,
	"enemy_attack": 0.85,
	"hit_impact": 0.75,
	"player_hurt": 0.85,
}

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
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_stop_timers: Array[float] = []
var _sfx_pool_cursor: int = 0
var _sfx_cache: Dictionary = {}
var _sfx_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _footstep_player: AudioStreamPlayer = null
var _footsteps_active: bool = false
var _typing_player: AudioStreamPlayer = null
var _typing_active: bool = false
var _typing_style: String = "typewriter"
var _ui_chime_stream: AudioStreamWAV = null
var _current_bgm_path: String = ""
var _playlist_index: int = 0
var _using_playlist: bool = true
var _should_loop: bool = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sfx_rng.randomize()
	if bgm_playlist.is_empty():
		bgm_playlist = DEFAULT_PLAYLIST.duplicate()

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	_bgm_player.bus = &"Master"
	_bgm_player.finished.connect(_on_bgm_finished)
	add_child(_bgm_player)

	_sfx_pool.clear()
	_sfx_stop_timers.clear()
	for i: int in range(SFX_POOL_SIZE):
		var sp: AudioStreamPlayer = AudioStreamPlayer.new()
		sp.name = "SfxPlayer" if i == 0 else ("SfxPool_%d" % i)
		sp.bus = &"Master"
		add_child(sp)
		_sfx_pool.append(sp)
		_sfx_stop_timers.append(0.0)
	_sfx_player = _sfx_pool[0]

	_footstep_player = AudioStreamPlayer.new()
	_footstep_player.name = "FootstepPlayer"
	_footstep_player.bus = &"Master"
	_footstep_player.finished.connect(_on_footstep_finished)
	add_child(_footstep_player)

	_typing_player = AudioStreamPlayer.new()
	_typing_player.name = "TypingLoopPlayer"
	_typing_player.bus = &"Master"
	_typing_player.finished.connect(_on_typing_finished)
	add_child(_typing_player)

	load_settings()

	if autoplay_bgm:
		start_playlist(0)

func _process(delta: float) -> void:
	for i: int in range(_sfx_stop_timers.size()):
		if _sfx_stop_timers[i] > 0.0:
			_sfx_stop_timers[i] = maxf(0.0, _sfx_stop_timers[i] - delta)
			if _sfx_stop_timers[i] <= 0.0 and i < _sfx_pool.size() and _sfx_pool[i] != null:
				_sfx_pool[i].stop()

func _exit_tree() -> void:
	_should_loop = false
	stop_looping_sfx()
	if _bgm_player != null:
		_bgm_player.stop()
		_bgm_player.stream = null
	for i: int in range(_sfx_pool.size()):
		if _sfx_pool[i] != null:
			_sfx_pool[i].stop()
			_sfx_pool[i].stream = null
	_sfx_pool.clear()
	_sfx_stop_timers.clear()
	_sfx_player = null
	if _footstep_player != null:
		_footstep_player.stream = null
	if _typing_player != null:
		_typing_player.stream = null
	_sfx_cache.clear()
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

func play_sfx(stream: AudioStream, volume_offset_db: float = 0.0, pitch_scale: float = 1.0, from_pos: float = 0.0, max_duration: float = 0.0) -> void:
	if stream == null or _sfx_pool.is_empty() or muted or sfx_volume <= 0.001:
		return
	var slot_idx: int = _acquire_sfx_slot()
	var player: AudioStreamPlayer = _sfx_pool[slot_idx]
	if player == null:
		return
	player.stop()
	player.stream = stream
	player.volume_db = _compute_sfx_db(volume_offset_db)
	player.pitch_scale = clampf(pitch_scale, 0.5, 2.0)
	_sfx_stop_timers[slot_idx] = maxf(0.0, max_duration)
	player.play(maxf(0.0, from_pos))

func play_sfx_id(sfx_id: String, volume_offset_db: float = 0.0, pitch_jitter: float = 0.0, from_pos: float = 0.0, max_duration: float = 0.0) -> bool:
	if not SFX_LIBRARY.has(sfx_id):
		return false
	var candidates: Array = SFX_LIBRARY[sfx_id] as Array
	if candidates.is_empty():
		return false
	var chosen_path: String = String(candidates[_sfx_rng.randi_range(0, candidates.size() - 1)])
	var stream: AudioStream = _load_cached_sfx(chosen_path)
	if stream == null:
		return false
	var effective_max_dur: float = max_duration
	if effective_max_dur <= 0.0 and DEFAULT_MAX_DURATIONS.has(sfx_id):
		effective_max_dur = float(DEFAULT_MAX_DURATIONS[sfx_id])
	var pitch: float = 1.0
	if pitch_jitter > 0.0:
		pitch = clampf(1.0 + _sfx_rng.randf_range(-pitch_jitter, pitch_jitter), 0.7, 1.5)
	play_sfx(stream, volume_offset_db, pitch, from_pos, effective_max_dur)
	return true

func set_footsteps_active(active: bool, running: bool = false) -> void:
	var can_play: bool = active and not muted and sfx_volume > 0.001
	if not can_play:
		_footsteps_active = false
		if _footstep_player != null and _footstep_player.playing:
			_footstep_player.stop()
		return
	_footsteps_active = true
	if _footstep_player == null:
		return
	if _footstep_player.stream == null:
		_footstep_player.stream = _load_cached_sfx(WALK_SFX_PATH)
	if _footstep_player.stream == null:
		return
	_footstep_player.volume_db = _compute_sfx_db(-10.0)
	_footstep_player.pitch_scale = 1.32 if running else 1.0
	if not _footstep_player.playing:
		_footstep_player.play(0.0)

func set_typing_loop_active(active: bool, style: String = "typewriter") -> void:
	var can_play: bool = active and not muted and sfx_volume > 0.001
	if not can_play:
		_typing_active = false
		if _typing_player != null and _typing_player.playing:
			_typing_player.stop()
		return
	var resolved_style: String = style if TYPING_LOOP_PATHS.has(style) else "typewriter"
	var style_changed: bool = _typing_style != resolved_style
	_typing_style = resolved_style
	_typing_active = true
	if _typing_player == null:
		return
	if style_changed or _typing_player.stream == null:
		_typing_player.stream = _load_cached_sfx(String(TYPING_LOOP_PATHS[_typing_style]))
	if _typing_player.stream == null:
		return
	_typing_player.volume_db = _compute_sfx_db(-14.0)
	if style_changed or not _typing_player.playing:
		_typing_player.play(_sfx_rng.randf_range(0.0, 18.0))

func play_typing_key_burst() -> void:
	var kb_path: String = String(TYPING_LOOP_PATHS.get("keyboard", ""))
	var stream: AudioStream = _load_cached_sfx(kb_path)
	if stream == null:
		return
	var offset: float = _sfx_rng.randf_range(0.5, 18.0)
	play_sfx(stream, -6.0, _sfx_rng.randf_range(0.95, 1.08), offset, 0.13)

func stop_looping_sfx() -> void:
	_footsteps_active = false
	_typing_active = false
	if _footstep_player != null:
		_footstep_player.stop()
	if _typing_player != null:
		_typing_player.stop()

func get_sfx_paths(sfx_id: String) -> Array:
	if not SFX_LIBRARY.has(sfx_id):
		return []
	return (SFX_LIBRARY[sfx_id] as Array).duplicate()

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

	var target_sfx_db: float = -80.0 if sfx_volume <= 0.001 else clampf(BASE_SFX_HEADROOM_DB + linear_to_db(sfx_volume), -80.0, 6.0)
	for sp: AudioStreamPlayer in _sfx_pool:
		if sp != null:
			sp.volume_db = target_sfx_db
	if muted or sfx_volume <= 0.001:
		stop_looping_sfx()
	else:
		if _footstep_player != null:
			_footstep_player.volume_db = _compute_sfx_db(-10.0)
		if _typing_player != null:
			_typing_player.volume_db = _compute_sfx_db(-14.0)

func _compute_sfx_db(volume_offset_db: float = 0.0) -> float:
	if muted or sfx_volume <= 0.001:
		return -80.0
	return clampf(BASE_SFX_HEADROOM_DB + linear_to_db(sfx_volume) + volume_offset_db, -80.0, 6.0)

func _acquire_sfx_slot() -> int:
	if _sfx_pool.is_empty():
		return 0
	for i: int in range(_sfx_pool.size()):
		if _sfx_pool[i] != null and not _sfx_pool[i].playing:
			return i
	var chosen: int = _sfx_pool_cursor % _sfx_pool.size()
	_sfx_pool_cursor = (_sfx_pool_cursor + 1) % _sfx_pool.size()
	return chosen

func _load_cached_sfx(path: String) -> AudioStream:
	if path.is_empty():
		return null
	if _sfx_cache.has(path):
		return _sfx_cache[path] as AudioStream
	if not ResourceLoader.exists(path):
		push_warning("AudioManager: SFX resource not found at '%s'" % path)
		return null
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		push_warning("AudioManager: Failed to load SFX at '%s'" % path)
		return null
	_sfx_cache[path] = stream
	return stream

func _on_footstep_finished() -> void:
	if _footsteps_active and not muted and sfx_volume > 0.001 and _footstep_player != null and _footstep_player.stream != null:
		_footstep_player.play(0.0)

func _on_typing_finished() -> void:
	if _typing_active and not muted and sfx_volume > 0.001 and _typing_player != null and _typing_player.stream != null:
		_typing_player.play(0.0)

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
