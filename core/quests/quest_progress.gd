# QuestProgress: runtime state tracker for an active, completed, or failed quest.
class_name QuestProgress
extends RefCounted

enum Status {
	NOT_STARTED,
	ACTIVE,
	READY_TO_TURN_IN,
	COMPLETED,
	FAILED,
}

enum Outcome {
	NONE,
	PERFECT,
	SUCCESS,
	PARTIAL,
	FAIL,
}

var quest: QuestData
var status: Status = Status.ACTIVE
var outcome: Outcome = Outcome.NONE
var objective_counts: Dictionary = {}
var objective_completed: Dictionary = {}
var time_remaining: float = 0.0

func _init(p_quest: QuestData) -> void:
	quest = p_quest
	time_remaining = maxf(0.0, p_quest.time_limit_seconds)
	for obj: QuestObjective in p_quest.objectives:
		objective_counts[obj.id] = 0
		objective_completed[obj.id] = false

func get_objective(objective_id: String) -> QuestObjective:
	for obj: QuestObjective in quest.objectives:
		if obj.id == objective_id:
			return obj
	return null

func get_objective_count(objective_id: String) -> int:
	return int(objective_counts.get(objective_id, 0))

func is_objective_completed(objective_id: String) -> bool:
	return bool(objective_completed.get(objective_id, false))

func is_objective_unlocked(obj: QuestObjective) -> bool:
	for prereq_id: String in obj.prerequisite_ids:
		if not is_objective_completed(prereq_id):
			return false
	return true

func are_required_objectives_completed() -> bool:
	var has_required: bool = false
	for obj: QuestObjective in quest.objectives:
		if not obj.is_optional:
			has_required = true
			if not is_objective_completed(obj.id):
				return false
	if has_required:
		return true
	return are_all_objectives_completed()

func are_all_objectives_completed() -> bool:
	for obj: QuestObjective in quest.objectives:
		if not is_objective_completed(obj.id):
			return false
	return true

func are_any_required_objectives_completed() -> bool:
	for obj: QuestObjective in quest.objectives:
		if not obj.is_optional and is_objective_completed(obj.id):
			return true
	return false

func get_visible_objectives() -> Array[QuestObjective]:
	var visible: Array[QuestObjective] = []
	for obj: QuestObjective in quest.objectives:
		if obj.hidden_until_unlocked and not is_objective_unlocked(obj):
			continue
		visible.append(obj)
	return visible
