# SaveManager autoload: handles JSON save/load slots in user://, run transitions (New Game / Main Menu / Credits), and post-load player position restoration.
extends Node

signal game_saved(slot: int)
signal game_loaded(slot: int)
signal save_deleted(slot: int)

const MAIN_MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const NEW_GAME_SCENE: String = "res://node_2d.tscn"
const CREDITS_SCENE: String = "res://ui/menus/credits_screen.tscn"
const SLOT_COUNT: int = 3
const SAVE_VERSION: int = 1
const NON_SAVEABLE_SCENES: Array[String] = [MAIN_MENU_SCENE, CREDITS_SCENE]

@export var save_dir: String = "user://"
var meta_path: String = "user://meta.cfg"

var _has_pending_position: bool = false
var _pending_position: Vector2 = Vector2.ZERO
var _pending_scene_path: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func get_slot_path(slot: int) -> String:
	var clamped: int = clampi(slot, 1, SLOT_COUNT)
	return save_dir.path_join("save_slot_%d.json" % clamped)

func has_save(slot: int) -> bool:
	return FileAccess.file_exists(get_slot_path(slot))

func has_any_save() -> bool:
	for slot: int in range(1, SLOT_COUNT + 1):
		if has_save(slot):
			return true
	return false

func get_all_slot_infos() -> Array[Dictionary]:
	var infos: Array[Dictionary] = []
	for slot: int in range(1, SLOT_COUNT + 1):
		infos.append(get_slot_info(slot))
	return infos

func get_slot_info(slot: int) -> Dictionary:
	var clamped: int = clampi(slot, 1, SLOT_COUNT)
	var empty_info: Dictionary = {
		"slot": clamped,
		"exists": false,
		"chapter_key": "",
		"chapter_label": "",
		"timestamp": "",
		"scene_path": "",
	}
	var path: String = get_slot_path(clamped)
	if not FileAccess.file_exists(path):
		return empty_info
	var data: Dictionary = _read_save_dict(path)
	if data.is_empty():
		return empty_info
	var scene_path: String = String(data.get("scene_path", ""))
	if scene_path.is_empty():
		return empty_info
	var chapter_key: String = String(data.get("chapter_key", ""))
	var raw_label: String = String(data.get("chapter_label", ""))
	var resolved_label: String = GameState.translate_key(chapter_key, raw_label) if not chapter_key.is_empty() else raw_label
	return {
		"slot": clamped,
		"exists": true,
		"chapter_key": chapter_key,
		"chapter_label": resolved_label,
		"timestamp": String(data.get("timestamp", "")),
		"scene_path": scene_path,
	}

func can_save_current_scene() -> bool:
	var tree: SceneTree = get_tree()
	if tree == null or tree.current_scene == null:
		return false
	var scene_path: String = tree.current_scene.scene_file_path
	if scene_path.is_empty():
		return false
	if NON_SAVEABLE_SCENES.has(scene_path):
		return false
	if scene_path.begins_with("res://tests/"):
		return false
	return true

func save_game(slot: int) -> bool:
	var clamped: int = clampi(slot, 1, SLOT_COUNT)
	var tree: SceneTree = get_tree()
	if tree == null or tree.current_scene == null:
		return false
	var scene_path: String = tree.current_scene.scene_file_path
	if scene_path.is_empty() or NON_SAVEABLE_SCENES.has(scene_path):
		return false

	var player_pos_dict: Dictionary = {}
	var player: Node2D = tree.get_first_node_in_group("player") as Node2D
	if player != null:
		player_pos_dict = {
			"x": player.global_position.x,
			"y": player.global_position.y,
		}

	var chapter_key: String = _get_current_chapter_key()
	var chapter_label: String = GameState.translate_key(chapter_key, chapter_key)
	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"slot": clamped,
		"timestamp": Time.get_datetime_string_from_system(false, true).replace("T", " "),
		"scene_path": scene_path,
		"chapter_key": chapter_key,
		"chapter_label": chapter_label,
		"player_position": player_pos_dict,
		"game_state": _serialize_game_state(),
		"quests": QuestManager.serialize_state(),
	}

	var abs_dir: String = ProjectSettings.globalize_path(save_dir)
	var err_dir: Error = DirAccess.make_dir_recursive_absolute(abs_dir)
	if err_dir != OK and err_dir != ERR_ALREADY_EXISTS:
		push_warning("SaveManager: Could not create save dir '%s' (err=%d)" % [abs_dir, err_dir])
		return false

	var path: String = get_slot_path(clamped)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: Could not open '%s' for writing." % path)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	game_saved.emit(clamped)
	return true

func load_game(slot: int, change_scene: bool = true) -> bool:
	var clamped: int = clampi(slot, 1, SLOT_COUNT)
	var path: String = get_slot_path(clamped)
	var data: Dictionary = _read_save_dict(path)
	if data.is_empty():
		return false

	var scene_path: String = String(data.get("scene_path", ""))
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_warning("SaveManager: Invalid scene_path '%s' in slot %d" % [scene_path, clamped])
		return false

	var phone: Node = get_node_or_null("/root/PhoneMenu")
	if phone != null and bool(phone.call("is_open")):
		phone.call("close_phone")
	if PauseMenu != null and PauseMenu.is_open():
		PauseMenu.close_pause()
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = false
	if DialogueManager != null:
		DialogueManager.close_dialogue()
	if TimeManager != null:
		TimeManager.deactivate_slow_mo()
	if SkillManager != null:
		SkillManager.reset_skills()
	GameState.menu_active = false
	GameState.minigame_active = false

	var raw_gs: Variant = data.get("game_state", {})
	if raw_gs is Dictionary:
		_apply_game_state(raw_gs as Dictionary)

	var raw_quests: Variant = data.get("quests", {})
	if raw_quests is Dictionary:
		QuestManager.deserialize_state(raw_quests as Dictionary)

	_has_pending_position = false
	var raw_pos: Variant = data.get("player_position", {})
	if raw_pos is Dictionary and (raw_pos as Dictionary).has("x") and (raw_pos as Dictionary).has("y"):
		var pos_dict: Dictionary = raw_pos as Dictionary
		_pending_position = Vector2(float(pos_dict["x"]), float(pos_dict["y"]))
		_pending_scene_path = scene_path
		_has_pending_position = true

	if change_scene:
		Director.next_spawn = ""
		Director.busy = false
		Director.change_room(scene_path, "")
		if _has_pending_position:
			_restore_player_position_after_load()

	game_loaded.emit(clamped)
	return true

func delete_slot(slot: int) -> bool:
	var clamped: int = clampi(slot, 1, SLOT_COUNT)
	var path: String = get_slot_path(clamped)
	if not FileAccess.file_exists(path):
		return false
	var abs_path: String = ProjectSettings.globalize_path(path)
	var err: Error = DirAccess.remove_absolute(abs_path)
	if err != OK:
		return false
	save_deleted.emit(clamped)
	return true

func start_new_game() -> void:
	var phone: Node = get_node_or_null("/root/PhoneMenu")
	if phone != null and bool(phone.call("is_open")):
		phone.call("close_phone")
	if PauseMenu != null and PauseMenu.is_open():
		PauseMenu.close_pause()
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = false
	if DialogueManager != null:
		DialogueManager.close_dialogue()
	if TimeManager != null:
		TimeManager.deactivate_slow_mo()
	if SkillManager != null:
		SkillManager.reset_skills()
	_has_pending_position = false
	GameState.reset_run_state(true)
	QuestManager.reset_all_quests()
	Director.visited.clear()
	Director.next_spawn = ""
	Director.busy = false
	Director.change_room(NEW_GAME_SCENE, "")

func start_free_roam() -> void:
	var phone: Node = get_node_or_null("/root/PhoneMenu")
	if phone != null and bool(phone.call("is_open")):
		phone.call("close_phone")
	if PauseMenu != null and PauseMenu.is_open():
		PauseMenu.close_pause()
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = false
	if DialogueManager != null:
		DialogueManager.close_dialogue()
	if TimeManager != null:
		TimeManager.deactivate_slow_mo()
	if SkillManager != null:
		SkillManager.reset_skills()
	_has_pending_position = false
	GameState.reset_run_state(true)
	QuestManager.reset_all_quests()
	GameState.set_flag("beta_free_roam", true)
	GameState.unlock_skill("run")
	GameState.unlock_skill("dash")
	GameState.unlock_skill("hyper_focus")
	GameState.money = 85000
	GameState.day_number = 1
	GameState.free_roam_time_of_day = "morning"
	GameState.energy = GameState.get_max_energy()
	GameState.money_changed.emit(85000, 0)
	Director.visited.clear()
	Director.next_spawn = ""
	Director.busy = false
	Director.change_room(NEW_GAME_SCENE, "")

func return_to_main_menu() -> void:
	var phone: Node = get_node_or_null("/root/PhoneMenu")
	if phone != null and bool(phone.call("is_open")):
		phone.call("close_phone")
	if PauseMenu != null and PauseMenu.is_open():
		PauseMenu.close_pause()
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = false
	if DialogueManager != null:
		DialogueManager.close_dialogue()
	if TimeManager != null:
		TimeManager.deactivate_slow_mo()
	if SkillManager != null:
		SkillManager.reset_skills()
	_has_pending_position = false
	GameState.menu_active = false
	GameState.minigame_active = false
	Director.next_spawn = ""
	Director.busy = false
	Director.change_room(MAIN_MENU_SCENE, "")

func has_seen_ending() -> bool:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(meta_path) != OK:
		return false
	return bool(cfg.get_value("progress", "ending_seen", false))

func mark_ending_seen() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(meta_path)
	cfg.set_value("progress", "ending_seen", true)
	cfg.save(meta_path)

func open_credits() -> void:
	mark_ending_seen()
	var phone: Node = get_node_or_null("/root/PhoneMenu")
	if phone != null and bool(phone.call("is_open")):
		phone.call("close_phone")
	if PauseMenu != null and PauseMenu.is_open():
		PauseMenu.close_pause()
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = false
	if DialogueManager != null:
		DialogueManager.close_dialogue()
	if TimeManager != null:
		TimeManager.deactivate_slow_mo()
	if SkillManager != null:
		SkillManager.reset_skills()
	_has_pending_position = false
	GameState.menu_active = false
	GameState.minigame_active = false
	Director.next_spawn = ""
	Director.busy = false
	Director.change_room(CREDITS_SCENE, "")

func _serialize_game_state() -> Dictionary:
	return {
		"items": GameState.items.duplicate(),
		"flags": GameState.flags.duplicate(),
		"unlocked_skills": GameState.unlocked_skills.duplicate(),
		"quest_outcomes": GameState.quest_outcomes.duplicate(),
		"outfit": GameState.get_outfit(),
		"money": GameState.money,
		"room_upgrades": GameState.room_upgrades.duplicate(),
		"active_buffs": GameState.active_buffs.duplicate(),
		"laura_bond": GameState.laura_bond,
		"coworker_bond": GameState.coworker_bond,
		"ibu_kos_bond": GameState.ibu_kos_bond,
		"work_stress": GameState.work_stress,
		"rewind_count": GameState.rewind_count,
		"manual_rewinds": GameState.manual_rewinds,
		"accepted_mistakes": GameState.accepted_mistakes,
		"energy": GameState.energy,
		"day_number": GameState.day_number,
		"part_time_shifts_done": GameState.part_time_shifts_done,
		"freelance_sessions_done": GameState.freelance_sessions_done,
		"total_money_earned": GameState.total_money_earned,
		"total_money_spent": GameState.total_money_spent,
		"social_talks_done": GameState.social_talks_done.duplicate(),
		"npc_favors": GameState.npc_favors.duplicate(),
		"free_roam_time_of_day": GameState.free_roam_time_of_day,
	}

func _apply_game_state(gs_data: Dictionary) -> void:
	GameState.reset_run_state(true)

	var raw_items: Variant = gs_data.get("items", {})
	if raw_items is Dictionary:
		for item_id_var: Variant in (raw_items as Dictionary).keys():
			var item_id: String = String(item_id_var)
			var amt: int = int((raw_items as Dictionary)[item_id_var])
			if not item_id.is_empty() and amt > 0:
				GameState.items[item_id] = amt
				GameState.inventory_changed.emit(item_id, amt)

	var raw_flags: Variant = gs_data.get("flags", {})
	if raw_flags is Dictionary:
		for flag_var: Variant in (raw_flags as Dictionary).keys():
			var flag_name: String = String(flag_var)
			var val: Variant = (raw_flags as Dictionary)[flag_var]
			GameState.set_flag(flag_name, val)

	var raw_skills: Variant = gs_data.get("unlocked_skills", [])
	if raw_skills is Array:
		for skill_var: Variant in (raw_skills as Array):
			GameState.unlock_skill(String(skill_var))

	var raw_outcomes: Variant = gs_data.get("quest_outcomes", {})
	if raw_outcomes is Dictionary:
		for qid_var: Variant in (raw_outcomes as Dictionary).keys():
			GameState.record_quest_outcome(String(qid_var), int((raw_outcomes as Dictionary)[qid_var]))

	var outfit_id: String = String(gs_data.get("outfit", "casual"))
	GameState.set_outfit_from_wardrobe(outfit_id)

	GameState.money = maxi(0, int(gs_data.get("money", GameState.STARTING_MONEY)))
	GameState.money_changed.emit(GameState.money, 0)

	var raw_upgrades: Variant = gs_data.get("room_upgrades", [])
	if raw_upgrades is Array:
		for upg_var: Variant in (raw_upgrades as Array):
			var upg_id: String = String(upg_var)
			if not upg_id.is_empty() and not GameState.room_upgrades.has(upg_id):
				GameState.room_upgrades.append(upg_id)
				GameState.room_upgrade_purchased.emit(upg_id)

	var raw_buffs: Variant = gs_data.get("active_buffs", {})
	if raw_buffs is Dictionary:
		for buff_var: Variant in (raw_buffs as Dictionary).keys():
			if bool((raw_buffs as Dictionary)[buff_var]):
				GameState.activate_buff(String(buff_var))

	GameState.laura_bond = maxi(0, int(gs_data.get("laura_bond", 0)))
	GameState.coworker_bond = maxi(0, int(gs_data.get("coworker_bond", 0)))
	GameState.ibu_kos_bond = maxi(0, int(gs_data.get("ibu_kos_bond", 0)))
	GameState.work_stress = maxi(0, int(gs_data.get("work_stress", 0)))
	GameState.rewind_count = maxi(0, int(gs_data.get("rewind_count", 0)))
	GameState.manual_rewinds = maxi(0, int(gs_data.get("manual_rewinds", 0)))
	GameState.accepted_mistakes = maxi(0, int(gs_data.get("accepted_mistakes", 0)))
	GameState.energy = clampi(int(gs_data.get("energy", GameState.get_max_energy())), 0, GameState.get_max_energy())
	GameState.day_number = maxi(1, int(gs_data.get("day_number", 1)))
	GameState.part_time_shifts_done = maxi(0, int(gs_data.get("part_time_shifts_done", 0)))
	GameState.freelance_sessions_done = maxi(0, int(gs_data.get("freelance_sessions_done", 0)))
	GameState.total_money_earned = maxi(0, int(gs_data.get("total_money_earned", 0)))
	GameState.total_money_spent = maxi(0, int(gs_data.get("total_money_spent", 0)))
	var raw_talks: Variant = gs_data.get("social_talks_done", {})
	if raw_talks is Dictionary:
		for talk_var: Variant in (raw_talks as Dictionary).keys():
			if bool((raw_talks as Dictionary)[talk_var]):
				GameState.mark_social_talk(String(talk_var))
	var raw_favors: Variant = gs_data.get("npc_favors", {})
	if raw_favors is Dictionary:
		for f_npc_var: Variant in (raw_favors as Dictionary).keys():
			GameState.set_favor_stage(String(f_npc_var), int((raw_favors as Dictionary)[f_npc_var]))
	var tod: String = String(gs_data.get("free_roam_time_of_day", "afternoon"))
	if tod == "morning" or tod == "afternoon" or tod == "evening":
		GameState.free_roam_time_of_day = tod
	GameState.economy_stat_changed.emit("laura_bond", GameState.laura_bond)
	GameState.economy_stat_changed.emit("coworker_bond", GameState.coworker_bond)
	GameState.economy_stat_changed.emit("ibu_kos_bond", GameState.ibu_kos_bond)
	GameState.economy_stat_changed.emit("work_stress", GameState.work_stress)
	GameState.economy_stat_changed.emit("rewind_count", GameState.rewind_count)
	GameState.economy_stat_changed.emit("energy", GameState.energy)
	GameState.economy_stat_changed.emit("day_number", GameState.day_number)
	GameState.economy_stat_changed.emit("part_time_shifts_done", GameState.part_time_shifts_done)

func _read_save_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}

func _get_current_chapter_key() -> String:
	if bool(GameState.get_flag("beta_free_roam", false)):
		return "CHAPTER_FREE_ROAM"
	if GameState.is_stage_5_active():
		return "CHAPTER_STAGE_5"
	if GameState.is_stage_4_active():
		return "CHAPTER_STAGE_4"
	if GameState.is_stage_3_active():
		return "CHAPTER_STAGE_3"
	if GameState.is_stage_2_active():
		return "CHAPTER_STAGE_2"
	if GameState.is_stage_1_active():
		return "CHAPTER_STAGE_1"
	return "CHAPTER_PROLOG"

func _restore_player_position_after_load() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var target_scene: String = _pending_scene_path
	var target_pos: Vector2 = _pending_position
	for _frame: int in range(120):
		await tree.process_frame
		if not _has_pending_position:
			return
		var cur: Node = tree.current_scene
		if cur != null and cur.scene_file_path == target_scene:
			await tree.process_frame
			var player: Node2D = tree.get_first_node_in_group("player") as Node2D
			if player != null and _has_pending_position:
				player.global_position = target_pos
			_has_pending_position = false
			return
	_has_pending_position = false
