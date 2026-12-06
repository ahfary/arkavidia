# TrashPile: Y-sorted floor trash interactable cleaned with [E], advancing INTERACT_OBJECT objectives.
class_name TrashPile
extends Interactable

signal cleaned(trash: TrashPile)

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var marker_label: Label = get_node_or_null("MarkerLabel") as Label

var _cleaned: bool = false
var _marker_base_y: float = -34.0
var _bob_time: float = 0.0

func _ready() -> void:
	if interactable_id.is_empty():
		interactable_id = "sampah"
	if display_name_key.is_empty():
		display_name_key = "OBJ_TRASH_NAME"
	if prompt_action_key == "PROMPT_INTERACT":
		prompt_action_key = "PROMPT_CLEAN"
	if required_flag.is_empty():
		required_flag = "park_cutscene_done"
	notify_quest_on_interact = true

	super._ready()
	if marker_label != null:
		_marker_base_y = marker_label.position.y
	highlight_changed.connect(_on_highlight_changed)
	QuestManager.quests_changed.connect(_refresh_objective_marker)
	GameState.flag_changed.connect(_on_flag_changed)
	_refresh_objective_marker()

func _process(delta: float) -> void:
	if marker_label != null and marker_label.visible:
		_bob_time += TimeManager.get_world_delta(delta) * 4.5
		marker_label.position.y = _marker_base_y + sin(_bob_time) * 2.0

func can_interact(actor: Node2D) -> bool:
	if _cleaned or bool(GameState.get_flag("in_past", false)) or GameState.is_stage_3_active():
		return false
	return super.can_interact(actor)

func interact(actor: Node2D) -> void:
	if _cleaned or not can_interact(actor):
		return
	_cleaned = true
	enabled = false
	set_highlighted(false)
	if AudioManager != null:
		AudioManager.play_sfx_id("pickup", -3.0, 0.06)
	if marker_label != null:
		marker_label.hide()

	interacted.emit(actor)
	if notify_quest_on_interact and not interactable_id.is_empty():
		QuestManager.notify_object_interacted(interactable_id)
	cleaned.emit(self)

	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "scale", Vector2(1.15, 0.45), 0.16)
	tween.tween_property(self, "modulate:a", 0.0, 0.16)
	tween.chain().tween_callback(queue_free)

func _on_highlight_changed(highlighted: bool) -> void:
	if sprite != null and not _cleaned:
		sprite.modulate = Color(1.18, 1.18, 1.0, 1.0) if highlighted else Color.WHITE

func _on_flag_changed(_flag_name: String, _value: Variant) -> void:
	_refresh_objective_marker()

func _refresh_objective_marker() -> void:
	if marker_label == null or _cleaned:
		return
	marker_label.visible = can_interact(null) and QuestManager.is_target_objective_active(
		QuestObjective.ObjectiveType.INTERACT_OBJECT,
		interactable_id
	)
