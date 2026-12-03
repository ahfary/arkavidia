# RoomExitDoor: room exit interactable that checks quest prerequisites, plays departure dialogue, and completes the stage quest.
class_name RoomExitDoor
extends Interactable

signal exit_completed(quest_id: String)

@export var quest_id: String = "level_1_persiapan"
@export var exit_objective_id: String = "temui_ibu_kos"
@export var npc_target_id: String = "ibu_kos"
@export var locked_dialogue_id: String = "raka_door_locked"
@export var complete_dialogue_id: String = ""
@export var done_dialogue_id: String = ""
@export var next_scene_path: String = ""
@export var next_spawn_name: String = ""

@onready var marker_label: Label = get_node_or_null("MarkerLabel") as Label

var _busy: bool = false
var _marker_base_y: float = -48.0
var _bob_time: float = 0.0

func _ready() -> void:
	if display_name_key.is_empty():
		display_name_key = "OBJ_DOOR_NAME"
	if prompt_action_key == "PROMPT_INTERACT":
		prompt_action_key = "PROMPT_OPEN"
	super._ready()
	if marker_label != null:
		_marker_base_y = marker_label.position.y
	QuestManager.quests_changed.connect(_refresh_marker)
	_refresh_marker()

func _process(delta: float) -> void:
	if marker_label != null and marker_label.visible:
		_bob_time += TimeManager.get_world_delta(delta) * 4.0
		marker_label.position.y = _marker_base_y + sin(_bob_time) * 2.0

func interact(actor: Node2D) -> void:
	if _busy or not can_interact(actor):
		return
	_busy = true
	interacted.emit(actor)

	if not quest_id.is_empty() and QuestManager.is_quest_completed(quest_id):
		await _play_dialogue(done_dialogue_id)
		_busy = false
		if not next_scene_path.is_empty():
			Director.change_room(next_scene_path, next_spawn_name)
		return

	if not _is_ready_to_exit():
		await _play_dialogue(locked_dialogue_id)
		_busy = false
		return

	await _play_dialogue(complete_dialogue_id)
	if not npc_target_id.is_empty():
		QuestManager.notify_npc_talked(npc_target_id)
	_refresh_marker()
	exit_completed.emit(quest_id)
	_busy = false

	if not next_scene_path.is_empty():
		Director.change_room(next_scene_path, next_spawn_name)

func is_ready_to_exit() -> bool:
	return _is_ready_to_exit()

func _is_ready_to_exit() -> bool:
	var progress: QuestProgress = QuestManager.get_quest_progress(quest_id)
	if progress == null:
		return true
	var obj: QuestObjective = progress.get_objective(exit_objective_id)
	if obj == null:
		return true
	return progress.is_objective_unlocked(obj)

func _play_dialogue(dialogue_id: String) -> void:
	if dialogue_id.is_empty() or not DialogueManager.has_dialogue(dialogue_id):
		return
	if DialogueManager.start_dialogue(dialogue_id):
		while DialogueManager.is_dialogue_open():
			await DialogueManager.dialogue_finished

func _refresh_marker() -> void:
	if marker_label == null:
		return
	if quest_id.is_empty() or QuestManager.is_quest_completed(quest_id):
		marker_label.hide()
		return
	if _is_ready_to_exit():
		marker_label.text = "!"
		marker_label.add_theme_color_override("font_color", Color(0.45, 0.96, 0.55, 1.0))
		marker_label.show()
	else:
		marker_label.hide()
