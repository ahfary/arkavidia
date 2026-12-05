# BedInteractable: bed interactable for sleeping after cleaning the room, showing an active quest marker.
class_name BedInteractable
extends Interactable

@onready var marker_label: Label = get_node_or_null("MarkerLabel") as Label

var _marker_base_y: float = -34.0
var _bob_time: float = 0.0

func _ready() -> void:
	if interactable_id.is_empty():
		interactable_id = "kasur"
	if display_name_key.is_empty():
		display_name_key = "OBJ_BED_NAME"
	if prompt_action_key == "PROMPT_INTERACT":
		prompt_action_key = "PROMPT_SLEEP"
	super._ready()
	if marker_label != null:
		_marker_base_y = marker_label.position.y
	QuestManager.quests_changed.connect(_refresh_marker)
	GameState.flag_changed.connect(_on_flag_changed)
	_refresh_marker()

func _process(delta: float) -> void:
	if marker_label != null and marker_label.visible:
		_bob_time += TimeManager.get_world_delta(delta) * 4.0
		marker_label.position.y = _marker_base_y + sin(_bob_time) * 2.0

func _on_flag_changed(_flag_name: String, _value: Variant) -> void:
	_refresh_marker()

func _refresh_marker() -> void:
	if marker_label == null:
		return
	marker_label.visible = can_interact(null) and QuestManager.is_target_objective_active(
		QuestObjective.ObjectiveType.INTERACT_OBJECT,
		interactable_id
	)
