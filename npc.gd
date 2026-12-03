# QuestNPC: interactive NPC supporting quest offers, talk-to-NPC objective completion, turn-ins, and overhead markers.
class_name QuestNPC
extends StaticBody2D

@export var npc_id: String = ""
@export var display_name_key: String = ""
@export var sprite_texture: Texture2D = null
@export var flip_sprite_h: bool = false
@export var offered_quest_ids: Array[String] = []
@export var default_dialogue_id: String = ""
@export var offer_dialogue_ids: Dictionary = {}
@export var in_progress_dialogue_ids: Dictionary = {}
@export var objective_dialogue_ids: Dictionary = {}
@export var objective_blocked_dialogue_ids: Dictionary = {}
@export var turn_in_dialogue_ids: Dictionary = {}
@export var completed_dialogue_ids: Dictionary = {}

@onready var sprite: Sprite2D = $Sprite2D
@onready var interaction_area: Interactable = $InteractionArea as Interactable
@onready var dialogue_label: Label = get_node_or_null("DialogueLabel") as Label

var _marker_label: Label = null
var _marker_base_y: float = -34.0
var _bob_time: float = 0.0
var _talking: bool = false

func _ready() -> void:
	if dialogue_label != null:
		dialogue_label.hide()
	if sprite != null:
		if sprite_texture != null:
			sprite.texture = sprite_texture
		sprite.flip_h = flip_sprite_h

	_ensure_marker_label()

	if interaction_area != null:
		if not npc_id.is_empty():
			interaction_area.interactable_id = npc_id
		if not display_name_key.is_empty():
			interaction_area.display_name_key = display_name_key
		interaction_area.prompt_action_key = "PROMPT_TALK"
		interaction_area.refresh_prompt()
		interaction_area.interacted.connect(_on_interacted)
		interaction_area.highlight_changed.connect(_on_highlight_changed)

	QuestManager.quests_changed.connect(_refresh_marker)
	_refresh_marker()

func _process(delta: float) -> void:
	if _marker_label != null and _marker_label.visible:
		_bob_time += TimeManager.get_world_delta(delta) * 4.0
		_marker_label.position.y = _marker_base_y + sin(_bob_time) * 2.0

func _on_interacted(_actor: Node2D) -> void:
	if _talking:
		return
	_talking = true

	var context: Dictionary = QuestManager.begin_npc_interaction(npc_id)
	var dialogue_id: String = _resolve_dialogue_id()

	if not dialogue_id.is_empty() and DialogueManager.has_dialogue(dialogue_id):
		if DialogueManager.start_dialogue(dialogue_id):
			while DialogueManager.is_dialogue_open():
				await DialogueManager.dialogue_finished

	QuestManager.finish_npc_interaction(npc_id, context)
	_talking = false
	_refresh_marker()

func _resolve_dialogue_id() -> String:
	# 1. Turn-in ready quests targeting this NPC.
	for qid_var: Variant in QuestManager.active_quests.keys():
		var qid: String = String(qid_var)
		var progress: QuestProgress = QuestManager.active_quests[qid]
		if progress.status == QuestProgress.Status.READY_TO_TURN_IN and progress.quest.turn_in_npc_id == npc_id:
			if turn_in_dialogue_ids.has(qid):
				return String(turn_in_dialogue_ids[qid])

	# 2. Active unlocked TALK_TO_NPC objective targeting this NPC.
	for qid_var: Variant in QuestManager.active_quests.keys():
		var qid: String = String(qid_var)
		var progress: QuestProgress = QuestManager.active_quests[qid]
		if progress.status != QuestProgress.Status.ACTIVE:
			continue
		for obj: QuestObjective in progress.quest.objectives:
			if obj.type != QuestObjective.ObjectiveType.TALK_TO_NPC or obj.target_id != npc_id:
				continue
			if progress.is_objective_completed(obj.id):
				continue
			if progress.is_objective_unlocked(obj) and _has_required_item(obj):
				if objective_dialogue_ids.has(obj.id):
					return String(objective_dialogue_ids[obj.id])
				if objective_dialogue_ids.has(qid):
					return String(objective_dialogue_ids[qid])
				if turn_in_dialogue_ids.has(qid):
					return String(turn_in_dialogue_ids[qid])
			else:
				if objective_blocked_dialogue_ids.has(obj.id):
					return String(objective_blocked_dialogue_ids[obj.id])
				if objective_blocked_dialogue_ids.has(qid):
					return String(objective_blocked_dialogue_ids[qid])

	# 3. Offered quest not yet started.
	for qid: String in offered_quest_ids:
		if QuestManager.get_quest_status(qid) == QuestProgress.Status.NOT_STARTED:
			if offer_dialogue_ids.has(qid):
				return String(offer_dialogue_ids[qid])

	# 4. Offered quest currently in progress.
	for qid: String in offered_quest_ids:
		var status: int = QuestManager.get_quest_status(qid)
		if status == QuestProgress.Status.ACTIVE or status == QuestProgress.Status.READY_TO_TURN_IN:
			if in_progress_dialogue_ids.has(qid):
				return String(in_progress_dialogue_ids[qid])

	# 5. Completed quests (either offered or related to this NPC).
	for qid: String in offered_quest_ids:
		if QuestManager.is_quest_completed(qid) and completed_dialogue_ids.has(qid):
			return String(completed_dialogue_ids[qid])
	for qid_var: Variant in completed_dialogue_ids.keys():
		var qid: String = String(qid_var)
		if QuestManager.is_quest_completed(qid):
			return String(completed_dialogue_ids[qid])

	return default_dialogue_id

func _has_required_item(obj: QuestObjective) -> bool:
	if obj.required_item_id.is_empty():
		return true
	return GameState.has_item(obj.required_item_id, obj.get_required_item_amount())

func _ensure_marker_label() -> void:
	_marker_label = get_node_or_null("QuestMarker") as Label
	if _marker_label == null:
		_marker_label = Label.new()
		_marker_label.name = "QuestMarker"
		_marker_label.z_index = 11
		_marker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_marker_label.position = Vector2(-12.0, -34.0)
		_marker_label.size = Vector2(24.0, 16.0)
		_marker_label.add_theme_font_size_override("font_size", 10)
		_marker_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
		_marker_label.add_theme_constant_override("shadow_offset_x", 1)
		_marker_label.add_theme_constant_override("shadow_offset_y", 1)
		add_child(_marker_label)
	_marker_base_y = _marker_label.position.y

func _refresh_marker() -> void:
	if _marker_label == null:
		return
	var state: QuestManager.MarkerState = QuestManager.get_npc_marker_state(npc_id, offered_quest_ids)
	match state:
		QuestManager.MarkerState.TURN_IN_READY:
			_marker_label.text = "?"
			_marker_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25, 1.0))
			_marker_label.show()
		QuestManager.MarkerState.OBJECTIVE_TARGET:
			_marker_label.text = "!"
			_marker_label.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0, 1.0))
			_marker_label.show()
		QuestManager.MarkerState.QUEST_AVAILABLE:
			_marker_label.text = "!"
			_marker_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25, 1.0))
			_marker_label.show()
		QuestManager.MarkerState.IN_PROGRESS:
			_marker_label.text = "?"
			_marker_label.add_theme_color_override("font_color", Color(0.72, 0.72, 0.76, 1.0))
			_marker_label.show()
		_:
			_marker_label.hide()

func _on_highlight_changed(highlighted: bool) -> void:
	if sprite != null:
		sprite.modulate = Color(1.16, 1.16, 1.0, 1.0) if highlighted else Color.WHITE
