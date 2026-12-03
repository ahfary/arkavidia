# StageArea: shared scene controller for exterior/stage rooms supporting spawn markers, fade-in, and [R] restart.
class_name StageArea
extends Node2D

@export var location_name_key: String = ""

var _restarting: bool = false

func _ready() -> void:
	y_sort_enabled = true
	if Director.next_spawn != "":
		var spawn: Node2D = get_node_or_null(Director.next_spawn) as Node2D
		var player: Node2D = get_node_or_null("CharacterBody2D") as Node2D
		if spawn != null and player != null:
			player.global_position = spawn.global_position
		Director.next_spawn = ""

	await Director.fade_in()
	Director.busy = false
	Director.show_location_banner(location_name_key)

func _unhandled_input(event: InputEvent) -> void:
	if _restarting or GameState.is_input_locked():
		return
	if event.is_action_pressed("restart"):
		_restarting = true
		get_viewport().set_input_as_handled()
		if GameState.is_stage_1_active():
			GameState.start_stage_1(1)
			Director.change_room("res://levels/stage_1/park_scene.tscn", "BenchSpot")
		else:
			GameState.reset_run_state()
			QuestManager.reset_all_quests()
			Director.change_room(scene_file_path, "")
