# AudioManager autoload: manages playlist looping across background music tracks and volume control across scenes.
extends Node

signal track_changed(track_path: String, playlist_index: int)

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

var _bgm_player: AudioStreamPlayer = null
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
	_bgm_player.volume_db = bgm_volume_db
	_bgm_player.finished.connect(_on_bgm_finished)
	add_child(_bgm_player)

	if autoplay_bgm:
		start_playlist(0)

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
	var clamped: float = clampf(linear, 0.0, 1.5)
	if clamped <= 0.0001:
		set_bgm_volume_db(-80.0)
	else:
		set_bgm_volume_db(linear_to_db(clamped))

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
