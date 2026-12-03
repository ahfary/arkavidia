# SkillData resource: defines an active player skill, input action, duration, cooldown, and world time scaling.
class_name SkillData
extends Resource

@export var id: String = ""
@export var name_key: String = ""
@export var description_key: String = ""
@export var input_action: String = "skill_2"
@export var duration: float = 4.0
@export var cooldown: float = 6.0
@export_range(0.05, 1.0, 0.05) var world_time_scale: float = 0.25
@export var unlocked_by_default: bool = false
@export var tint_color: Color = Color(0.06, 0.14, 0.36, 0.38)
