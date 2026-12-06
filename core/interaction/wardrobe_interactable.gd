# WardrobeInteractable: toggles MC outfit between casual and formal on [E] and advances formal-outfit quests.
extends Interactable

@onready var marker_label: Label = get_node_or_null("MarkerLabel") as Label

var _marker_base_y: float = -48.0
var _bob_time: float = 0.0

func _ready() -> void:
	if interactable_id.is_empty():
		interactable_id = "lemari"
	if display_name_key.is_empty():
		display_name_key = "OBJ_WARDROBE_NAME"
	_sync_prompt_key()
	super._ready()
	if marker_label != null:
		_marker_base_y = marker_label.position.y
	QuestManager.quests_changed.connect(_refresh_marker)
	GameState.outfit_changed.connect(_on_outfit_changed)
	_refresh_marker()

func _process(delta: float) -> void:
	if marker_label != null and marker_label.visible:
		_bob_time += TimeManager.get_world_delta(delta) * 4.0
		marker_label.position.y = _marker_base_y + sin(_bob_time) * 2.0

func interact(actor: Node2D) -> void:
	if not can_interact(actor):
		return
	var next_outfit: String = "formal" if GameState.get_outfit() == "casual" else "casual"
	GameState.set_outfit_from_wardrobe(next_outfit)
	if AudioManager != null:
		AudioManager.play_sfx_id("card_shuffle", -4.0, 0.05)
	var new_outfit: String = GameState.get_outfit()
	_sync_prompt_key()
	refresh_prompt()
	interacted.emit(actor)
	if new_outfit == "formal":
		QuestManager.notify_object_interacted(interactable_id)

func _on_outfit_changed(_outfit_id: String) -> void:
	_sync_prompt_key()
	refresh_prompt()
	_refresh_marker()

func _sync_prompt_key() -> void:
	if GameState != null and GameState.get_outfit() == "formal":
		prompt_action_key = "PROMPT_WEAR_CASUAL"
	else:
		prompt_action_key = "PROMPT_WEAR_FORMAL"

func _refresh_marker() -> void:
	if marker_label == null:
		return
	marker_label.visible = QuestManager.is_target_objective_active(
		QuestObjective.ObjectiveType.INTERACT_OBJECT,
		interactable_id
	)
