# QuestObjective resource: defines a single data-driven objective within a quest.
class_name QuestObjective
extends Resource

enum ObjectiveType {
	COLLECT_ITEM,
	TALK_TO_NPC,
	INTERACT_OBJECT,
	REACH_LOCATION,
}

@export var id: String = ""
@export var description_key: String = ""
@export var type: ObjectiveType = ObjectiveType.COLLECT_ITEM
@export var target_id: String = ""
@export var required_count: int = 1
@export var required_item_id: String = ""
@export var required_item_count: int = 1
@export var consume_required_item: bool = false
@export var is_optional: bool = false
@export var prerequisite_ids: Array[String] = []
@export var hidden_until_unlocked: bool = false
@export var check_existing_inventory: bool = true

func get_target_count() -> int:
	return maxi(1, required_count)

func get_required_item_amount() -> int:
	return maxi(1, required_item_count)
