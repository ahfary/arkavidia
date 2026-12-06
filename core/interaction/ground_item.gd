# GroundItem pickup: collectible item on the ground that grants inventory items and advances collect objectives.
class_name GroundItem
extends Interactable

signal collected(item_id: String, amount: int)

@export var item_id: String = ""
@export var amount: int = 1
@export var pickup_on_touch: bool = false
@export var item_texture: Texture2D = null
@export var flag_on_collect: String = ""

@onready var sprite: Sprite2D = $Sprite2D
@onready var marker_label: Label = $MarkerLabel

var _collected: bool = false
var _marker_base_y: float = -22.0
var _bob_time: float = 0.0

func _ready() -> void:
	if not flag_on_collect.is_empty() and bool(GameState.get_flag(flag_on_collect, false)):
		queue_free()
		return

	if interactable_id.is_empty():
		interactable_id = item_id
	if display_name_key.is_empty() and not item_id.is_empty():
		display_name_key = "ITEM_" + item_id.to_upper()
	if prompt_action_key == "PROMPT_INTERACT":
		prompt_action_key = "PROMPT_PICKUP"

	super._ready()
	monitoring = pickup_on_touch
	if pickup_on_touch:
		body_entered.connect(_on_body_entered)

	if item_texture != null and sprite != null:
		sprite.texture = item_texture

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
	if _collected:
		return false
	return super.can_interact(actor)

func interact(actor: Node2D) -> void:
	if _collected or not can_interact(actor):
		return
	_collect(actor)

func _on_body_entered(body: Node2D) -> void:
	if pickup_on_touch and not _collected and body.is_in_group("player"):
		_collect(body)

func _collect(actor: Node2D) -> void:
	_collected = true
	enabled = false
	set_highlighted(false)
	if marker_label != null:
		marker_label.hide()

	GameState.add_item(item_id, amount)
	if AudioManager != null:
		AudioManager.play_sfx_id("pickup", -3.0, 0.06)
	if not flag_on_collect.is_empty():
		GameState.set_flag(flag_on_collect, true)

	interacted.emit(actor)
	if notify_quest_on_interact and not interactable_id.is_empty():
		QuestManager.notify_object_interacted(interactable_id)
	collected.emit(item_id, amount)

	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y - 10.0, 0.16)
	tween.tween_property(self, "modulate:a", 0.0, 0.16)
	await tween.finished
	queue_free()

func _on_highlight_changed(highlighted: bool) -> void:
	if sprite != null:
		sprite.modulate = Color(1.22, 1.22, 1.0, 1.0) if highlighted else Color.WHITE

func _on_flag_changed(_flag_name: String, _value: Variant) -> void:
	_refresh_objective_marker()

func _refresh_objective_marker() -> void:
	if marker_label == null or _collected:
		return
	marker_label.visible = can_interact(null) and QuestManager.is_target_objective_active(
		QuestObjective.ObjectiveType.COLLECT_ITEM,
		item_id
	)
