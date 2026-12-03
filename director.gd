# Director autoload: handles room fade transitions, subtle location banners, and letterbox cutscenes.
extends CanvasLayer

var debug_replay_cutscenes: bool = false

const BAR_SIZE: float = 90.0

@onready var fade: ColorRect = $Fade
@onready var top_bar: ColorRect = $TopBar
@onready var bottom_bar: ColorRect = $BottomBar
@onready var dialogue: Label = $BottomBar/Dialogue
@onready var location_banner: PanelContainer = get_node_or_null("LocationBanner") as PanelContainer
@onready var location_label: Label = get_node_or_null("LocationBanner/Margin/LocationLabel") as Label

var busy: bool = false
var visited: Dictionary = {}
var next_spawn: String = ""

var _location_tween: Tween = null

func _ready() -> void:
	if location_banner != null:
		location_banner.hide()
		location_banner.modulate.a = 0.0

func change_room(path: String, spawn: String) -> void:
	if busy:
		return
	busy = true
	next_spawn = spawn
	hide_location_banner()
	var t: Tween = create_tween()
	t.tween_property(fade, "modulate:a", 1.0, 0.3)
	await t.finished
	get_tree().change_scene_to_file(path)

func fade_in() -> void:
	var t: Tween = create_tween()
	t.tween_property(fade, "modulate:a", 0.0, 0.3)
	await t.finished

func show_location_banner(location_key: String) -> void:
	if location_key.is_empty() or location_banner == null or location_label == null:
		return
	var display_name: String = GameState.translate_key(location_key, location_key)
	if display_name.is_empty():
		return
	if _location_tween != null and _location_tween.is_valid():
		_location_tween.kill()
	location_label.text = display_name
	location_banner.reset_size()
	location_banner.show()
	location_banner.modulate.a = 0.0
	_location_tween = create_tween()
	_location_tween.tween_property(location_banner, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_location_tween.tween_interval(1.1)
	_location_tween.tween_property(location_banner, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_location_tween.tween_callback(location_banner.hide)

func hide_location_banner() -> void:
	if _location_tween != null and _location_tween.is_valid():
		_location_tween.kill()
	if location_banner != null:
		location_banner.modulate.a = 0.0
		location_banner.hide()

func get_location_banner() -> PanelContainer:
	return location_banner

func get_location_label() -> Label:
	return location_label

func play_cutscene(lines: Array[String]) -> void:
	busy = true
	var t: Tween = create_tween().set_parallel()
	t.tween_property(top_bar, "offset_bottom", BAR_SIZE, 0.6)
	t.tween_property(bottom_bar, "offset_top", -BAR_SIZE, 0.6)
	await t.finished

	for line: String in lines:
		dialogue.text = GameState.translate_key(line, line)
		dialogue.show()
		await _wait_for_interact()

	dialogue.hide()
	var t2: Tween = create_tween().set_parallel()
	t2.tween_property(top_bar, "offset_bottom", 0.0, 0.6)
	t2.tween_property(bottom_bar, "offset_top", 0.0, 0.6)
	await t2.finished
	busy = false

func _wait_for_interact() -> void:
	await get_tree().process_frame
	while not (
		Input.is_action_just_pressed("interact")
		or Input.is_action_just_pressed("skip_dialogue")
		or Input.is_action_just_pressed("confirm")
	):
		await get_tree().process_frame
