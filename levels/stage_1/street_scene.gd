# StreetScene: Stage 1 exterior street scene using bg_street_wide.png with horizontal camera scrolling.
extends Node2D

var _restarting: bool = false

func _ready() -> void:
	if Director.next_spawn != "":
		var spawn: Node2D = get_node_or_null(Director.next_spawn) as Node2D
		if spawn != null:
			$CharacterBody2D.global_position = spawn.global_position

	await Director.fade_in()
	Director.busy = false

func _unhandled_input(event: InputEvent) -> void:
	if _restarting or GameState.is_input_locked():
		return
	if event.is_action_pressed("restart"):
		_restarting = true
		get_viewport().set_input_as_handled()
		GameState.reset_run_state()
		QuestManager.reset_all_quests()
		Director.change_room(scene_file_path, "")
