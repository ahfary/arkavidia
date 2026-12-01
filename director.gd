# Director autoload: handles room fade transitions and letterbox cutscenes.
extends CanvasLayer

var debug_replay_cutscenes: bool = false

const BAR_SIZE: float = 90.0

@onready var fade: ColorRect = $Fade
@onready var top_bar: ColorRect = $TopBar
@onready var bottom_bar: ColorRect = $BottomBar
@onready var dialogue: Label = $BottomBar/Dialogue

var busy: bool = false
var visited: Dictionary = {}
var next_spawn: String = ""

func change_room(path: String, spawn: String) -> void:
	if busy:
		return
	busy = true
	next_spawn = spawn
	var t: Tween = create_tween()
	t.tween_property(fade, "modulate:a", 1.0, 0.3)
	await t.finished
	get_tree().change_scene_to_file(path)

func fade_in() -> void:
	var t: Tween = create_tween()
	t.tween_property(fade, "modulate:a", 0.0, 0.3)
	await t.finished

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
