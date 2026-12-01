# Level1Room: sets up the initial Stage 1-1 mission quest and handles level restart.
extends Node2D

@export var initial_quest_id: String = "level_1_persiapan"
@export var intro_lines: Array[String] = []

var _restarting: bool = false

func _ready() -> void:
	if Director.next_spawn != "":
		var spawn: Node2D = get_node_or_null(Director.next_spawn) as Node2D
		if spawn != null:
			$CharacterBody2D.global_position = spawn.global_position

	await Director.fade_in()

	if Director.debug_replay_cutscenes and intro_lines.size() > 0:
		Director.visited[scene_file_path] = true
		await Director.play_cutscene(intro_lines)

	Director.busy = false

	if not initial_quest_id.is_empty():
		if QuestManager.get_quest_status(initial_quest_id) == QuestProgress.Status.NOT_STARTED:
			QuestManager.start_quest_by_id(initial_quest_id)

func _unhandled_input(event: InputEvent) -> void:
	if _restarting or GameState.is_input_locked():
		return
	if event.is_action_pressed("restart"):
		_restarting = true
		get_viewport().set_input_as_handled()
		GameState.reset_run_state()
		QuestManager.reset_all_quests()
		Director.change_room(scene_file_path, "")
