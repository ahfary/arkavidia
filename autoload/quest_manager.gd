# QuestManager autoload: tracks active/completed/failed quests, handles objective completion, timers, and NPC/item marker states.
extends Node

enum MarkerState {
	NONE,
	QUEST_AVAILABLE,
	OBJECTIVE_TARGET,
	IN_PROGRESS,
	TURN_IN_READY,
}

signal quest_started(quest_id: String)
signal objective_updated(quest_id: String, objective_id: String, current_count: int, required_count: int)
signal objective_completed(quest_id: String, objective_id: String)
signal quest_ready_to_turn_in(quest_id: String)
signal quest_completed(quest_id: String, outcome: int)
signal quest_failed(quest_id: String, outcome: int)
signal quest_timer_updated(quest_id: String, time_remaining: float, time_limit: float)
signal quests_changed()

const QUESTS_DIR: String = "res://data/quests"
const TUTORIAL_QUEST_PREFIX: String = "tut_"

var _quest_catalog: Dictionary = {}
var active_quests: Dictionary = {}
var completed_quests: Dictionary = {}
var failed_quests: Dictionary = {}
var focused_quest_id: String = ""

func _ready() -> void:
	_load_quests_from_dir(QUESTS_DIR)
	GameState.item_added.connect(_on_item_added)
	GameState.item_removed.connect(_on_item_removed)

func _process(delta: float) -> void:
	if GameState.is_input_locked():
		return
	if active_quests.is_empty():
		return
	var quest_ids: Array = active_quests.keys()
	for qid_var: Variant in quest_ids:
		var qid: String = String(qid_var)
		if not active_quests.has(qid):
			continue
		var progress: QuestProgress = active_quests[qid]
		if progress.status != QuestProgress.Status.ACTIVE and progress.status != QuestProgress.Status.READY_TO_TURN_IN:
			continue
		if progress.quest.time_limit_seconds <= 0.0:
			continue
		var scaled_delta: float = TimeManager.get_quest_timer_delta(delta)
		progress.time_remaining = maxf(0.0, progress.time_remaining - scaled_delta)
		quest_timer_updated.emit(qid, progress.time_remaining, progress.quest.time_limit_seconds)
		if progress.time_remaining <= 0.0:
			fail_quest(qid, progress.quest.allow_partial_on_timeout)

func _load_quests_from_dir(dir_path: String) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while not file_name.is_empty():
		if not dir.current_is_dir():
			var clean_name: String = file_name.trim_suffix(".remap")
			if clean_name.ends_with(".tres"):
				var res: Resource = load(dir_path.path_join(clean_name))
				if res is QuestData:
					register_quest(res as QuestData)
		file_name = dir.get_next()
	dir.list_dir_end()

func register_quest(quest: QuestData) -> void:
	if quest == null or quest.id.is_empty():
		return
	_quest_catalog[quest.id] = quest

func get_quest_data(quest_id: String) -> QuestData:
	return _quest_catalog.get(quest_id, null) as QuestData

func get_catalog_ids() -> Array[String]:
	var ids: Array[String] = []
	for qid_var: Variant in _quest_catalog.keys():
		ids.append(String(qid_var))
	ids.sort()
	return ids

func is_tutorial_quest(quest_id: String) -> bool:
	return quest_id.begins_with(TUTORIAL_QUEST_PREFIX)

func is_tutorial_done(quest_id: String) -> bool:
	return GameState != null and bool(GameState.get_flag("tut_done_" + quest_id, false))

func start_tutorial_quest(quest_id: String) -> bool:
	if quest_id.is_empty() or is_tutorial_done(quest_id) or is_quest_active(quest_id) or is_quest_completed(quest_id):
		return false
	var prev_focus: String = focused_quest_id
	var started: bool = start_quest_by_id(quest_id)
	if started and not prev_focus.is_empty() and active_quests.has(prev_focus) and not is_tutorial_quest(prev_focus):
		focused_quest_id = prev_focus
		quests_changed.emit()
	return started

func notify_control_used(control_id: String) -> bool:
	if control_id.is_empty():
		return false
	var has_active_tutorial: bool = false
	for qid_var: Variant in active_quests.keys():
		if is_tutorial_quest(String(qid_var)):
			has_active_tutorial = true
			break
	if not has_active_tutorial:
		return false
	return notify_object_interacted(control_id)

func force_start_quest(quest_id: String, clear_others: bool = false) -> bool:
	var quest: QuestData = get_quest_data(quest_id)
	if quest == null:
		push_warning("QuestManager: Unknown quest id '%s'" % quest_id)
		return false
	var preserved_tutorials: Dictionary = {}
	if clear_others:
		if not is_tutorial_quest(quest_id):
			for qid_var: Variant in active_quests.keys():
				var tid: String = String(qid_var)
				if is_tutorial_quest(tid):
					preserved_tutorials[tid] = active_quests[qid_var]
		reset_all_quests()
	else:
		active_quests.erase(quest_id)
		completed_quests.erase(quest_id)
		failed_quests.erase(quest_id)
	var started: bool = start_quest(quest)
	if not preserved_tutorials.is_empty():
		for tid_var: Variant in preserved_tutorials.keys():
			var tid: String = String(tid_var)
			if not active_quests.has(tid) and not is_tutorial_done(tid):
				active_quests[tid] = preserved_tutorials[tid_var]
	if started:
		focused_quest_id = quest.id
		quests_changed.emit()
	return started

func start_quest_by_id(quest_id: String) -> bool:
	var quest: QuestData = get_quest_data(quest_id)
	if quest == null:
		push_warning("QuestManager: Unknown quest id '%s'" % quest_id)
		return false
	return start_quest(quest)

func start_quest_if_not_started(quest_id: String) -> bool:
	if quest_id.is_empty():
		return false
	if get_quest_status(quest_id) != QuestProgress.Status.NOT_STARTED:
		return false
	return start_quest_by_id(quest_id)

func start_quest(quest: QuestData) -> bool:
	if quest == null or quest.id.is_empty():
		push_warning("QuestManager: Cannot start null or empty-id quest.")
		return false
	register_quest(quest)
	if active_quests.has(quest.id) or completed_quests.has(quest.id):
		return false
	if failed_quests.has(quest.id):
		failed_quests.erase(quest.id)

	var progress: QuestProgress = QuestProgress.new(quest)
	active_quests[quest.id] = progress
	if focused_quest_id.is_empty() or not active_quests.has(focused_quest_id):
		focused_quest_id = quest.id

	quest_started.emit(quest.id)
	_sync_inventory_objectives(progress)
	_evaluate_progress_completion(progress)
	quests_changed.emit()
	return true

func get_quest_status(quest_id: String) -> int:
	if active_quests.has(quest_id):
		return (active_quests[quest_id] as QuestProgress).status
	if completed_quests.has(quest_id):
		return QuestProgress.Status.COMPLETED
	if failed_quests.has(quest_id):
		return QuestProgress.Status.FAILED
	return QuestProgress.Status.NOT_STARTED

func get_quest_progress(quest_id: String) -> QuestProgress:
	if active_quests.has(quest_id):
		return active_quests[quest_id] as QuestProgress
	if completed_quests.has(quest_id):
		return completed_quests[quest_id] as QuestProgress
	if failed_quests.has(quest_id):
		return failed_quests[quest_id] as QuestProgress
	return null

func get_focused_quest() -> QuestProgress:
	if not focused_quest_id.is_empty() and active_quests.has(focused_quest_id):
		return active_quests[focused_quest_id] as QuestProgress
	if not active_quests.is_empty():
		var first_key: String = String(active_quests.keys()[0])
		focused_quest_id = first_key
		return active_quests[first_key] as QuestProgress
	return null

func get_active_quests_list() -> Array[QuestProgress]:
	var result: Array[QuestProgress] = []
	for progress_var: Variant in active_quests.values():
		result.append(progress_var as QuestProgress)
	return result

func is_quest_active(quest_id: String) -> bool:
	return active_quests.has(quest_id)

func is_quest_completed(quest_id: String) -> bool:
	return completed_quests.has(quest_id)

func is_quest_failed(quest_id: String) -> bool:
	return failed_quests.has(quest_id)

func notify_item_collected(item_id: String, amount: int = 1) -> void:
	_apply_item_collected(item_id, amount)

func notify_npc_talked(npc_id: String) -> bool:
	var progressed: bool = _advance_interaction_objectives(QuestObjective.ObjectiveType.TALK_TO_NPC, npc_id)
	var turned_in: Array[String] = try_turn_in_to_npc(npc_id)
	return progressed or not turned_in.is_empty()

func notify_object_interacted(interactable_id: String) -> bool:
	return _advance_interaction_objectives(QuestObjective.ObjectiveType.INTERACT_OBJECT, interactable_id)

func notify_location_reached(zone_id: String) -> bool:
	return _advance_interaction_objectives(QuestObjective.ObjectiveType.REACH_LOCATION, zone_id)

# Captures which NPC objectives/turn-ins were already valid before opening dialogue
# so accepting a quest from an NPC never auto-completes that same NPC's later step in one talk.
func begin_npc_interaction(npc_id: String) -> Dictionary:
	var eligible_objectives: Array[String] = []
	var eligible_turn_ins: Array[String] = []
	for qid_var: Variant in active_quests.keys():
		var qid: String = String(qid_var)
		var progress: QuestProgress = active_quests[qid]
		if progress.status == QuestProgress.Status.READY_TO_TURN_IN and progress.quest.turn_in_npc_id == npc_id:
			eligible_turn_ins.append(qid)
		elif progress.status == QuestProgress.Status.ACTIVE:
			for obj: QuestObjective in progress.quest.objectives:
				if obj.type != QuestObjective.ObjectiveType.TALK_TO_NPC or obj.target_id != npc_id:
					continue
				if progress.is_objective_completed(obj.id) or not progress.is_objective_unlocked(obj):
					continue
				if _can_complete_interaction_objective(obj):
					eligible_objectives.append(_make_obj_key(qid, obj.id))
	return {
		"objectives": eligible_objectives,
		"turn_ins": eligible_turn_ins,
	}

func finish_npc_interaction(npc_id: String, context: Dictionary) -> bool:
	var raw_objs: Array = context.get("objectives", [])
	var allowed_objs: Array[String] = []
	var touched_quests: Dictionary = {}
	for entry: Variant in raw_objs:
		var key_str: String = String(entry)
		allowed_objs.append(key_str)
		var sep_idx: int = key_str.find("::")
		if sep_idx > 0:
			touched_quests[key_str.substr(0, sep_idx)] = true

	var progressed: bool = _advance_interaction_objectives(
		QuestObjective.ObjectiveType.TALK_TO_NPC,
		npc_id,
		allowed_objs,
		true
	)

	var turned_in_any: bool = false
	var turn_in_candidates: Dictionary = {}
	for qid_var: Variant in context.get("turn_ins", []):
		turn_in_candidates[String(qid_var)] = true
	for qid_var: Variant in touched_quests.keys():
		turn_in_candidates[String(qid_var)] = true

	for qid_var: Variant in turn_in_candidates.keys():
		var qid: String = String(qid_var)
		if not active_quests.has(qid):
			continue
		var progress: QuestProgress = active_quests[qid]
		if progress.status == QuestProgress.Status.READY_TO_TURN_IN and progress.quest.turn_in_npc_id == npc_id:
			if complete_quest(qid):
				turned_in_any = true

	return progressed or turned_in_any

func try_turn_in_to_npc(npc_id: String) -> Array[String]:
	var completed_ids: Array[String] = []
	var quest_ids: Array = active_quests.keys()
	for qid_var: Variant in quest_ids:
		var qid: String = String(qid_var)
		if not active_quests.has(qid):
			continue
		var progress: QuestProgress = active_quests[qid]
		if progress.status == QuestProgress.Status.READY_TO_TURN_IN and progress.quest.turn_in_npc_id == npc_id:
			if complete_quest(qid):
				completed_ids.append(qid)
	return completed_ids

func complete_quest(quest_id: String) -> bool:
	if not active_quests.has(quest_id):
		return false
	var progress: QuestProgress = active_quests[quest_id]
	if not progress.are_required_objectives_completed():
		return false

	# Verify collectible items flagged for consumption are still available before finishing.
	for obj: QuestObjective in progress.quest.objectives:
		if obj.type == QuestObjective.ObjectiveType.COLLECT_ITEM and obj.consume_required_item and progress.is_objective_completed(obj.id):
			if not GameState.has_item(obj.target_id, obj.get_target_count()):
				return false

	active_quests.erase(quest_id)
	progress.status = QuestProgress.Status.COMPLETED
	progress.outcome = QuestProgress.Outcome.PERFECT if progress.are_all_objectives_completed() else QuestProgress.Outcome.SUCCESS
	completed_quests[quest_id] = progress

	for obj: QuestObjective in progress.quest.objectives:
		if obj.type == QuestObjective.ObjectiveType.COLLECT_ITEM and obj.consume_required_item and progress.is_objective_completed(obj.id):
			GameState.remove_item(obj.target_id, obj.get_target_count())

	if not progress.quest.reward_skill_id.is_empty():
		GameState.unlock_skill(progress.quest.reward_skill_id)
	for reward_item: String in progress.quest.reward_items:
		GameState.add_item(reward_item, 1)

	if is_tutorial_quest(quest_id) and GameState != null:
		GameState.set_flag("tut_done_" + quest_id, true)
	GameState.record_quest_outcome(quest_id, progress.outcome)
	_refresh_focused_quest(quest_id)
	quest_completed.emit(quest_id, progress.outcome)
	quests_changed.emit()

	if not progress.quest.next_quest_id.is_empty():
		if is_tutorial_quest(progress.quest.next_quest_id):
			start_tutorial_quest(progress.quest.next_quest_id)
		else:
			start_quest_by_id(progress.quest.next_quest_id)

	return true

func fail_quest(quest_id: String, allow_partial: bool = false) -> void:
	if not active_quests.has(quest_id):
		return
	var progress: QuestProgress = active_quests[quest_id]
	active_quests.erase(quest_id)

	var is_partial: bool = allow_partial and progress.are_any_required_objectives_completed()
	progress.outcome = QuestProgress.Outcome.PARTIAL if is_partial else QuestProgress.Outcome.FAIL
	progress.status = QuestProgress.Status.COMPLETED if is_partial else QuestProgress.Status.FAILED

	if is_partial:
		completed_quests[quest_id] = progress
	else:
		failed_quests[quest_id] = progress

	GameState.record_quest_outcome(quest_id, progress.outcome)
	_refresh_focused_quest(quest_id)

	if is_partial:
		quest_completed.emit(quest_id, progress.outcome)
	else:
		quest_failed.emit(quest_id, progress.outcome)
	quests_changed.emit()

func dismiss_quest(quest_id: String) -> void:
	if not active_quests.has(quest_id):
		return
	active_quests.erase(quest_id)
	_refresh_focused_quest(quest_id)
	quests_changed.emit()

func is_target_objective_active(obj_type: int, target_id: String) -> bool:
	if target_id.is_empty():
		return false
	for progress_var: Variant in active_quests.values():
		var progress: QuestProgress = progress_var as QuestProgress
		if progress.status != QuestProgress.Status.ACTIVE:
			continue
		for obj: QuestObjective in progress.quest.objectives:
			if obj.type == obj_type and obj.target_id == target_id:
				if not progress.is_objective_completed(obj.id) and progress.is_objective_unlocked(obj):
					return true
	return false

func has_locked_or_missing_objective_for_npc(npc_id: String) -> bool:
	for progress_var: Variant in active_quests.values():
		var progress: QuestProgress = progress_var as QuestProgress
		if progress.status != QuestProgress.Status.ACTIVE:
			continue
		for obj: QuestObjective in progress.quest.objectives:
			if obj.type == QuestObjective.ObjectiveType.TALK_TO_NPC and obj.target_id == npc_id and not progress.is_objective_completed(obj.id):
				if not progress.is_objective_unlocked(obj) or not _can_complete_interaction_objective(obj):
					return true
	return false

func get_npc_marker_state(npc_id: String, offered_quest_ids: Array[String]) -> MarkerState:
	for progress_var: Variant in active_quests.values():
		var progress: QuestProgress = progress_var as QuestProgress
		if progress.status == QuestProgress.Status.READY_TO_TURN_IN and progress.quest.turn_in_npc_id == npc_id:
			return MarkerState.TURN_IN_READY

	for progress_var: Variant in active_quests.values():
		var progress: QuestProgress = progress_var as QuestProgress
		if progress.status != QuestProgress.Status.ACTIVE:
			continue
		for obj: QuestObjective in progress.quest.objectives:
			if obj.type == QuestObjective.ObjectiveType.TALK_TO_NPC and obj.target_id == npc_id:
				if not progress.is_objective_completed(obj.id) and progress.is_objective_unlocked(obj):
					if _can_complete_interaction_objective(obj):
						return MarkerState.OBJECTIVE_TARGET

	for qid: String in offered_quest_ids:
		if get_quest_status(qid) == QuestProgress.Status.NOT_STARTED:
			return MarkerState.QUEST_AVAILABLE

	for qid: String in offered_quest_ids:
		var st: int = get_quest_status(qid)
		if st == QuestProgress.Status.ACTIVE or st == QuestProgress.Status.READY_TO_TURN_IN:
			return MarkerState.IN_PROGRESS

	if has_locked_or_missing_objective_for_npc(npc_id):
		return MarkerState.IN_PROGRESS

	return MarkerState.NONE

func get_objective_display_text(progress: QuestProgress, obj: QuestObjective) -> String:
	var base_text: String = GameState.translate_key(obj.description_key, obj.id)
	if obj.is_optional:
		base_text += " " + GameState.translate_key("UI_OPTIONAL_TAG", "(Opsional)")
	if not progress.is_objective_unlocked(obj):
		return GameState.translate_key("UI_LOCKED_PREFIX", "[Terkunci] ") + base_text
	var req: int = obj.get_target_count()
	if obj.type == QuestObjective.ObjectiveType.COLLECT_ITEM or req > 1:
		var cur: int = progress.get_objective_count(obj.id)
		return "%s (%d/%d)" % [base_text, cur, req]
	return base_text

func reset_all_quests() -> void:
	active_quests.clear()
	completed_quests.clear()
	failed_quests.clear()
	focused_quest_id = ""
	quests_changed.emit()

func serialize_state() -> Dictionary:
	return {
		"focused_quest_id": focused_quest_id,
		"active_quests": _serialize_progress_map(active_quests),
		"completed_quests": _serialize_progress_map(completed_quests),
		"failed_quests": _serialize_progress_map(failed_quests),
	}

func deserialize_state(data: Dictionary) -> void:
	active_quests.clear()
	completed_quests.clear()
	failed_quests.clear()
	focused_quest_id = String(data.get("focused_quest_id", ""))

	var raw_active: Variant = data.get("active_quests", {})
	if raw_active is Dictionary:
		_deserialize_progress_map(raw_active as Dictionary, active_quests)

	var raw_completed: Variant = data.get("completed_quests", {})
	if raw_completed is Dictionary:
		_deserialize_progress_map(raw_completed as Dictionary, completed_quests)

	var raw_failed: Variant = data.get("failed_quests", {})
	if raw_failed is Dictionary:
		_deserialize_progress_map(raw_failed as Dictionary, failed_quests)

	if not focused_quest_id.is_empty() and not active_quests.has(focused_quest_id):
		focused_quest_id = String(active_quests.keys()[0]) if not active_quests.is_empty() else ""
	quests_changed.emit()

func _serialize_progress_map(source: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for qid_var: Variant in source.keys():
		var qid: String = String(qid_var)
		var progress: QuestProgress = source[qid_var] as QuestProgress
		if progress == null:
			continue
		out[qid] = {
			"status": int(progress.status),
			"outcome": int(progress.outcome),
			"objective_counts": progress.objective_counts.duplicate(),
			"objective_completed": progress.objective_completed.duplicate(),
			"time_remaining": progress.time_remaining,
		}
	return out

func _deserialize_progress_map(raw_map: Dictionary, target: Dictionary) -> void:
	for qid_var: Variant in raw_map.keys():
		var qid: String = String(qid_var)
		var quest: QuestData = get_quest_data(qid)
		if quest == null:
			continue
		var entry_var: Variant = raw_map[qid_var]
		if not (entry_var is Dictionary):
			continue
		var entry: Dictionary = entry_var as Dictionary
		var progress: QuestProgress = QuestProgress.new(quest)
		progress.status = int(entry.get("status", int(QuestProgress.Status.ACTIVE))) as QuestProgress.Status
		progress.outcome = int(entry.get("outcome", int(QuestProgress.Outcome.NONE))) as QuestProgress.Outcome
		progress.time_remaining = float(entry.get("time_remaining", progress.time_remaining))

		var raw_counts: Variant = entry.get("objective_counts", {})
		if raw_counts is Dictionary:
			for obj_id_var: Variant in (raw_counts as Dictionary).keys():
				progress.objective_counts[String(obj_id_var)] = int((raw_counts as Dictionary)[obj_id_var])

		var raw_done: Variant = entry.get("objective_completed", {})
		if raw_done is Dictionary:
			for obj_id_var: Variant in (raw_done as Dictionary).keys():
				progress.objective_completed[String(obj_id_var)] = bool((raw_done as Dictionary)[obj_id_var])

		target[qid] = progress

func _on_item_added(item_id: String, amount: int) -> void:
	_apply_item_collected(item_id, amount)
	if item_id == "koin_pancing":
		start_tutorial_quest("tut_decoy_coin")

func _on_item_removed(item_id: String, _amount: int) -> void:
	var changed: bool = false
	var quest_ids: Array = active_quests.keys()
	for qid_var: Variant in quest_ids:
		var qid: String = String(qid_var)
		if not active_quests.has(qid):
			continue
		var progress: QuestProgress = active_quests[qid]
		for obj: QuestObjective in progress.quest.objectives:
			if obj.type != QuestObjective.ObjectiveType.COLLECT_ITEM or obj.target_id != item_id:
				continue
			if not obj.check_existing_inventory or not progress.is_objective_unlocked(obj):
				continue
			# Only revert a completed collection objective if the item itself must be held until turn-in
			# and no downstream objective depending on it has already been completed.
			if progress.is_objective_completed(obj.id):
				if not obj.consume_required_item or _has_completed_dependent_objective(progress, obj.id):
					continue
			var req: int = obj.get_target_count()
			var count: int = mini(GameState.get_item_count(item_id), req)
			var prev: int = progress.get_objective_count(obj.id)
			var was_done: bool = progress.is_objective_completed(obj.id)
			var now_done: bool = count >= req
			if count != prev or was_done != now_done:
				progress.objective_counts[obj.id] = count
				progress.objective_completed[obj.id] = now_done
				if not now_done and progress.status == QuestProgress.Status.READY_TO_TURN_IN:
					progress.status = QuestProgress.Status.ACTIVE
				objective_updated.emit(qid, obj.id, count, req)
				changed = true
	if changed:
		quests_changed.emit()

func _has_completed_dependent_objective(progress: QuestProgress, obj_id: String) -> bool:
	for other: QuestObjective in progress.quest.objectives:
		if other.prerequisite_ids.has(obj_id) and progress.is_objective_completed(other.id):
			return true
	return false

func _apply_item_collected(item_id: String, amount: int) -> void:
	if item_id.is_empty() or amount <= 0:
		return
	var changed: bool = false
	var quest_ids: Array = active_quests.keys()
	for qid_var: Variant in quest_ids:
		var qid: String = String(qid_var)
		if not active_quests.has(qid):
			continue
		var progress: QuestProgress = active_quests[qid]
		if progress.status != QuestProgress.Status.ACTIVE and progress.status != QuestProgress.Status.READY_TO_TURN_IN:
			continue
		var quest_updated: bool = false
		for obj: QuestObjective in progress.quest.objectives:
			if obj.type != QuestObjective.ObjectiveType.COLLECT_ITEM or obj.target_id != item_id:
				continue
			if not progress.is_objective_unlocked(obj):
				continue
			var req: int = obj.get_target_count()
			var prev: int = progress.get_objective_count(obj.id)
			var new_count: int = prev
			if obj.check_existing_inventory:
				new_count = mini(GameState.get_item_count(item_id), req)
			elif not progress.is_objective_completed(obj.id):
				new_count = mini(prev + amount, req)
			if new_count != prev:
				progress.objective_counts[obj.id] = new_count
				objective_updated.emit(qid, obj.id, new_count, req)
				quest_updated = true
			if new_count >= req and not progress.is_objective_completed(obj.id):
				progress.objective_completed[obj.id] = true
				objective_completed.emit(qid, obj.id)
				quest_updated = true
		if quest_updated:
			_sync_inventory_objectives(progress)
			_evaluate_progress_completion(progress)
			changed = true
	if changed:
		quests_changed.emit()

func _sync_inventory_objectives(progress: QuestProgress) -> void:
	var guard: int = 0
	var max_passes: int = progress.quest.objectives.size() + 1
	while guard < max_passes:
		guard += 1
		var any_completed_this_pass: bool = false
		for obj: QuestObjective in progress.quest.objectives:
			if obj.type != QuestObjective.ObjectiveType.COLLECT_ITEM or not obj.check_existing_inventory:
				continue
			if not progress.is_objective_unlocked(obj):
				continue
			var req: int = obj.get_target_count()
			var count: int = mini(GameState.get_item_count(obj.target_id), req)
			var prev: int = progress.get_objective_count(obj.id)
			if count != prev:
				progress.objective_counts[obj.id] = count
				objective_updated.emit(progress.quest.id, obj.id, count, req)
			if count >= req and not progress.is_objective_completed(obj.id):
				progress.objective_completed[obj.id] = true
				objective_completed.emit(progress.quest.id, obj.id)
				any_completed_this_pass = true
		if not any_completed_this_pass:
			break

func _advance_interaction_objectives(
	obj_type: QuestObjective.ObjectiveType,
	target_id: String,
	allowed_objective_keys: Array[String] = [],
	restrict_to_allowed: bool = false
) -> bool:
	if target_id.is_empty():
		return false
	var any_progressed: bool = false
	var quest_ids: Array = active_quests.keys()
	for qid_var: Variant in quest_ids:
		var qid: String = String(qid_var)
		if not active_quests.has(qid):
			continue
		var progress: QuestProgress = active_quests[qid]
		if progress.status != QuestProgress.Status.ACTIVE:
			continue
		var quest_progressed: bool = false
		for obj: QuestObjective in progress.quest.objectives:
			if obj.type != obj_type or obj.target_id != target_id:
				continue
			if progress.is_objective_completed(obj.id) or not progress.is_objective_unlocked(obj):
				continue
			if restrict_to_allowed and not allowed_objective_keys.has(_make_obj_key(qid, obj.id)):
				continue
			if not _can_complete_interaction_objective(obj):
				continue

			var req: int = obj.get_target_count()
			var new_count: int = mini(progress.get_objective_count(obj.id) + 1, req)
			progress.objective_counts[obj.id] = new_count
			objective_updated.emit(qid, obj.id, new_count, req)
			if new_count >= req:
				progress.objective_completed[obj.id] = true
				if obj.consume_required_item and not obj.required_item_id.is_empty():
					GameState.remove_item(obj.required_item_id, obj.get_required_item_amount())
				objective_completed.emit(qid, obj.id)
			quest_progressed = true
			any_progressed = true
		if quest_progressed:
			_sync_inventory_objectives(progress)
			_evaluate_progress_completion(progress)
	if any_progressed:
		quests_changed.emit()
	return any_progressed

func _can_complete_interaction_objective(obj: QuestObjective) -> bool:
	if obj.required_item_id.is_empty():
		return true
	return GameState.has_item(obj.required_item_id, obj.get_required_item_amount())

func _evaluate_progress_completion(progress: QuestProgress) -> void:
	if not active_quests.has(progress.quest.id):
		return
	if not progress.are_required_objectives_completed():
		return
	if progress.quest.auto_complete:
		complete_quest(progress.quest.id)
	elif progress.status != QuestProgress.Status.READY_TO_TURN_IN:
		progress.status = QuestProgress.Status.READY_TO_TURN_IN
		quest_ready_to_turn_in.emit(progress.quest.id)

func _refresh_focused_quest(closed_quest_id: String) -> void:
	if focused_quest_id == closed_quest_id:
		if active_quests.is_empty():
			focused_quest_id = ""
		else:
			focused_quest_id = String(active_quests.keys()[0])

func _make_obj_key(quest_id: String, obj_id: String) -> String:
	return "%s::%s" % [quest_id, obj_id]
