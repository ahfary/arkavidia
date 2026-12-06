# SkillManager autoload: loads SkillData resources, listens for skill input actions, and manages durations/cooldowns.
extends Node

signal skill_activated(skill_id: String)
signal skill_ended(skill_id: String)

const SKILLS_DIR: String = "res://data/skills"

var _skills: Dictionary = {}
var _active_timers: Dictionary = {}
var _cooldown_timers: Dictionary = {}

func _ready() -> void:
	_load_skills_from_dir(SKILLS_DIR)
	GameState.run_state_reset.connect(_on_run_state_reset)
	GameState.dev_mode_changed.connect(_on_dev_mode_changed)

func _process(delta: float) -> void:
	if GameState.is_input_locked():
		return

	var active_ids: Array = _active_timers.keys()
	for id_var: Variant in active_ids:
		var skill_id: String = String(id_var)
		if skill_id == "dash" and _is_player_dashing():
			continue
		var rem: float = maxf(0.0, float(_active_timers[skill_id]) - delta)
		if rem <= 0.0:
			_end_skill(skill_id)
		else:
			_active_timers[skill_id] = rem

	var cd_ids: Array = _cooldown_timers.keys()
	for id_var: Variant in cd_ids:
		var skill_id: String = String(id_var)
		var rem: float = maxf(0.0, float(_cooldown_timers[skill_id]) - delta)
		if rem <= 0.0:
			_cooldown_timers.erase(skill_id)
		else:
			_cooldown_timers[skill_id] = rem

func _unhandled_input(event: InputEvent) -> void:
	if GameState.is_input_locked():
		return
	for skill_var: Variant in _skills.values():
		var skill: SkillData = skill_var as SkillData
		if skill == null or skill.input_action.is_empty():
			continue
		# Movement skills like Dash are triggered in PlayerController._physics_process with live movement direction.
		if skill.id == "dash":
			continue
		if event.is_action_pressed(skill.input_action):
			if activate_skill(skill.id):
				get_viewport().set_input_as_handled()
				return

func _load_skills_from_dir(dir_path: String) -> void:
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
				if res is SkillData:
					register_skill(res as SkillData)
		file_name = dir.get_next()
	dir.list_dir_end()

func register_skill(skill: SkillData) -> void:
	if skill == null or skill.id.is_empty():
		return
	_skills[skill.id] = skill
	if skill.unlocked_by_default:
		GameState.unlock_skill(skill.id)

func get_skill_data(skill_id: String) -> SkillData:
	return _skills.get(skill_id, null) as SkillData

func get_all_skill_ids() -> Array[String]:
	var ids: Array[String] = []
	for k_var: Variant in _skills.keys():
		ids.append(String(k_var))
	ids.sort()
	return ids

func reset_cooldowns() -> void:
	_cooldown_timers.clear()

func is_skill_unlocked(skill_id: String) -> bool:
	if GameState != null and GameState.is_dev_mode():
		return true
	var skill: SkillData = get_skill_data(skill_id)
	if skill == null:
		return GameState.has_skill(skill_id)
	return skill.unlocked_by_default or GameState.has_skill(skill_id)

func is_skill_active(skill_id: String) -> bool:
	return _active_timers.has(skill_id)

func get_active_remaining(skill_id: String) -> float:
	return float(_active_timers.get(skill_id, 0.0))

func get_cooldown_remaining(skill_id: String) -> float:
	return float(_cooldown_timers.get(skill_id, 0.0))

func can_activate_skill(skill_id: String) -> bool:
	var skill: SkillData = get_skill_data(skill_id)
	if skill == null:
		return false
	if not is_skill_unlocked(skill_id):
		return false
	if _active_timers.has(skill_id) or _cooldown_timers.has(skill_id):
		return false
	return true

func activate_skill(skill_id: String) -> bool:
	if not can_activate_skill(skill_id):
		return false
	var skill: SkillData = get_skill_data(skill_id)
	if skill_id == "dash":
		var player: Node = get_tree().get_first_node_in_group("player")
		if player != null and player.has_method("start_dash"):
			return bool(player.call("start_dash"))
		return false

	_active_timers[skill_id] = maxf(0.1, skill.duration)

	if skill_id == "hyper_focus":
		TimeManager.activate_slow_mo(skill.world_time_scale, skill.duration, skill.tint_color)
		if QuestManager != null:
			QuestManager.notify_control_used("ctrl_focus")

	skill_activated.emit(skill_id)
	return true

func begin_external_skill(skill_id: String, duration_override: float = -1.0) -> void:
	var skill: SkillData = get_skill_data(skill_id)
	var dur: float = duration_override if duration_override > 0.0 else (skill.duration if skill != null else 0.16)
	_active_timers[skill_id] = maxf(0.05, dur)
	skill_activated.emit(skill_id)

func end_external_skill(skill_id: String, cooldown_override: float = -1.0) -> void:
	if not _active_timers.has(skill_id) and _cooldown_timers.has(skill_id):
		return
	_active_timers.erase(skill_id)
	var skill: SkillData = get_skill_data(skill_id)
	var cd: float = cooldown_override
	if cd < 0.0:
		cd = skill.cooldown if skill != null else 0.0
		if GameState != null and GameState.has_buff("kopi_instan"):
			cd *= 0.65
	if cd > 0.0:
		_cooldown_timers[skill_id] = cd
	skill_ended.emit(skill_id)

func reset_skills() -> void:
	var active_ids: Array = _active_timers.keys()
	for id_var: Variant in active_ids:
		_end_skill(String(id_var), false)
	_active_timers.clear()
	_cooldown_timers.clear()
	TimeManager.deactivate_slow_mo()

func _end_skill(skill_id: String, start_cooldown: bool = true) -> void:
	_active_timers.erase(skill_id)
	var skill: SkillData = get_skill_data(skill_id)
	if start_cooldown and skill != null and skill.cooldown > 0.0:
		var cd_val: float = skill.cooldown
		if GameState != null and GameState.has_buff("kopi_instan"):
			cd_val *= 0.65
		_cooldown_timers[skill_id] = cd_val
	if skill_id == "hyper_focus":
		TimeManager.deactivate_slow_mo()
	skill_ended.emit(skill_id)

func _on_run_state_reset() -> void:
	reset_skills()

func _on_dev_mode_changed(enabled: bool) -> void:
	if not enabled:
		reset_skills()

func _is_player_dashing() -> bool:
	var player: Node = get_tree().get_first_node_in_group("player")
	return player != null and player.has_method("is_dashing") and bool(player.call("is_dashing"))
