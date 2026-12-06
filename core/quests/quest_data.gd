# QuestData resource: defines a quest or level mission, its objectives, timer, and rewards.
class_name QuestData
extends Resource

@export var id: String = ""
@export var title_key: String = ""
@export var description_key: String = ""
@export var stage_tag: String = ""
@export var objectives: Array[QuestObjective] = []
@export var auto_complete: bool = true
@export var turn_in_npc_id: String = ""
@export var turn_in_prompt_key: String = "QUEST_TURN_IN_DEFAULT"
@export var time_limit_seconds: float = 0.0
@export var allow_partial_on_timeout: bool = false
@export var reward_skill_id: String = ""
@export var reward_items: Array[String] = []
@export var next_quest_id: String = ""
