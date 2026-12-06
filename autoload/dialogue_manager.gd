# DialogueManager autoload: loads JSON dialogue data, drives DialogueBox UI, handles branching choices, and dispatches dialogue events.
extends Node

signal dialogue_started(dialogue_id: String)
signal dialogue_finished(dialogue_id: String)

const DIALOGUE_DIR: String = "res://data/dialogue"
const DIALOGUE_BOX_SCENE: PackedScene = preload("res://ui/dialogue_box/dialogue_box.tscn")

var _dialogues: Dictionary = {}
var _box: DialogueBox = null
var _active_root_id: String = ""
var _current_block_id: String = ""
var _current_lines: Array = []
var _line_index: int = 0
var _is_open: bool = false

func _ready() -> void:
	_load_dialogues_from_dir(DIALOGUE_DIR)
	_ensure_dialogue_box()

func _load_dialogues_from_dir(dir_path: String) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while not file_name.is_empty():
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			load_dialogue_file(dir_path.path_join(file_name))
		file_name = dir.get_next()
	dir.list_dir_end()

func load_dialogue_file(path: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("DialogueManager: Could not open '%s'" % path)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		register_dialogue_dict(parsed as Dictionary)
	else:
		push_warning("DialogueManager: Invalid JSON dictionary in '%s'" % path)

func register_dialogue_dict(data: Dictionary) -> void:
	for key_var: Variant in data.keys():
		var key: String = String(key_var)
		if data[key_var] is Dictionary:
			_dialogues[key] = data[key_var]

func has_dialogue(dialogue_id: String) -> bool:
	return _dialogues.has(dialogue_id)

func get_all_dialogue_ids() -> Array[String]:
	var ids: Array[String] = []
	for k: Variant in _dialogues.keys():
		ids.append(String(k))
	return ids

func get_dialogue_block(block_id: String) -> Dictionary:
	return _dialogues.get(block_id, {}) as Dictionary

func is_dialogue_open() -> bool:
	return _is_open

func start_dialogue(dialogue_id: String) -> bool:
	if dialogue_id.is_empty() or not _dialogues.has(dialogue_id):
		push_warning("DialogueManager: Unknown dialogue id '%s'" % dialogue_id)
		return false
	_ensure_dialogue_box()
	_active_root_id = dialogue_id
	_is_open = true
	GameState.dialogue_active = true
	dialogue_started.emit(dialogue_id)
	_enter_block(dialogue_id)
	return true

func play_and_wait(dialogue_id: String) -> void:
	if dialogue_id.is_empty() or not has_dialogue(dialogue_id):
		return
	if start_dialogue(dialogue_id):
		while is_dialogue_open():
			await dialogue_finished

func play_dynamic_line(speaker_name: String, portrait_id: String, body_text: String) -> bool:
	if body_text.is_empty() or _is_open:
		return false
	_ensure_dialogue_box()
	_active_root_id = "_dynamic_line"
	_current_block_id = ""
	_current_lines = [
		{
			"speaker": speaker_name,
			"portrait": portrait_id,
			"text": body_text,
		}
	]
	_line_index = 0
	_is_open = true
	if GameState != null:
		GameState.dialogue_active = true
	dialogue_started.emit(_active_root_id)
	_show_current_line()
	return true

func validate_all_dialogues() -> Array[String]:
	var issues: Array[String] = []
	for block_id: String in get_all_dialogue_ids():
		var block: Dictionary = get_dialogue_block(block_id)
		var next_block: String = String(block.get("next_id", ""))
		if not next_block.is_empty() and not has_dialogue(next_block):
			issues.append("%s: missing next_id '%s'" % [block_id, next_block])
		var lines_var: Variant = block.get("lines", [])
		if not (lines_var is Array):
			issues.append("%s: lines is not an Array" % block_id)
			continue
		var lines: Array = lines_var as Array
		for i: int in range(lines.size()):
			var line_var: Variant = lines[i]
			if not (line_var is Dictionary):
				continue
			var line: Dictionary = line_var as Dictionary
			for field: String in ["speaker", "text"]:
				var key: String = String(line.get(field, ""))
				if not key.is_empty() and GameState.translate_key(key) == key:
					issues.append("%s[%d].%s: missing translation '%s'" % [block_id, i, field, key])
			var choices_var: Variant = line.get("choices", [])
			if choices_var is Array:
				var choices: Array = choices_var as Array
				for j: int in range(choices.size()):
					if not (choices[j] is Dictionary):
						continue
					var ch: Dictionary = choices[j] as Dictionary
					var ch_key: String = String(ch.get("text", ""))
					if not ch_key.is_empty() and GameState.translate_key(ch_key) == ch_key:
						issues.append("%s[%d].choices[%d]: missing translation '%s'" % [block_id, i, j, ch_key])
					var ch_next: String = String(ch.get("next_id", ""))
					if not ch_next.is_empty() and not has_dialogue(ch_next):
						issues.append("%s[%d].choices[%d]: missing next_id '%s'" % [block_id, i, j, ch_next])
	return issues

func close_dialogue() -> void:
	if not _is_open:
		return
	_is_open = false
	GameState.dialogue_active = false
	if _box != null:
		_box.hide_box()
	var finished_id: String = _active_root_id
	_active_root_id = ""
	_current_block_id = ""
	_current_lines = []
	_line_index = 0
	dialogue_finished.emit(finished_id)

func _ensure_dialogue_box() -> void:
	if _box != null and is_instance_valid(_box):
		return
	if DIALOGUE_BOX_SCENE == null:
		return
	_box = DIALOGUE_BOX_SCENE.instantiate() as DialogueBox
	add_child(_box)
	_box.advance_requested.connect(_on_advance_requested)
	_box.choice_selected.connect(_on_choice_selected)
	_box.hide_box()

func _enter_block(block_id: String) -> void:
	if not _dialogues.has(block_id):
		close_dialogue()
		return
	_current_block_id = block_id
	var block: Dictionary = _dialogues[block_id] as Dictionary
	var lines_var: Variant = block.get("lines", [])
	_current_lines = lines_var as Array if lines_var is Array else []
	_line_index = 0
	if _current_lines.is_empty():
		_execute_events(block.get("on_finish_events", []))
		close_dialogue()
		return
	_show_current_line()

func _show_current_line() -> void:
	if _line_index < 0 or _line_index >= _current_lines.size():
		var block: Dictionary = _dialogues.get(_current_block_id, {}) as Dictionary
		_execute_events(block.get("on_finish_events", []))
		var next_block: String = String(block.get("next_id", ""))
		if not next_block.is_empty():
			_enter_block(next_block)
		else:
			close_dialogue()
		return

	var line_var: Variant = _current_lines[_line_index]
	if not (line_var is Dictionary):
		_line_index += 1
		_show_current_line()
		return
	var line: Dictionary = line_var as Dictionary
	_execute_events(line.get("events", []))

	var speaker: String = GameState.translate_key(String(line.get("speaker", "")))
	var text: String = GameState.translate_key(String(line.get("text", "")))
	var portrait_id: String = String(line.get("portrait", ""))
	var pre_delay: float = float(line.get("delay", 0.0))
	var raw_choices: Array = line.get("choices", []) as Array if line.get("choices", []) is Array else []
	var choices_display: Array[String] = []
	for choice_var: Variant in raw_choices:
		if choice_var is Dictionary:
			var choice_dict: Dictionary = choice_var as Dictionary
			choices_display.append(GameState.translate_key(String(choice_dict.get("text", ""))))

	if _box != null:
		_box.show_line(speaker, text, portrait_id, choices_display, pre_delay)

func _on_advance_requested() -> void:
	if not _is_open:
		return
	_line_index += 1
	_show_current_line()

func _on_choice_selected(choice_index: int) -> void:
	if not _is_open or _line_index < 0 or _line_index >= _current_lines.size():
		return
	var line: Dictionary = _current_lines[_line_index] as Dictionary
	var raw_choices: Array = line.get("choices", []) as Array if line.get("choices", []) is Array else []
	if choice_index < 0 or choice_index >= raw_choices.size():
		return
	var choice: Dictionary = raw_choices[choice_index] as Dictionary
	_execute_events(choice.get("events", []))
	var next_id: String = String(choice.get("next_id", ""))
	if not next_id.is_empty():
		_enter_block(next_id)
	else:
		_line_index += 1
		_show_current_line()

func _execute_events(events_var: Variant) -> void:
	if not (events_var is Array):
		return
	for ev_var: Variant in (events_var as Array):
		if not (ev_var is Dictionary):
			continue
		var ev: Dictionary = ev_var as Dictionary
		var ev_type: String = String(ev.get("type", ""))
		match ev_type:
			"start_quest":
				QuestManager.start_quest_by_id(String(ev.get("quest_id", "")))
			"give_item":
				GameState.add_item(String(ev.get("item_id", "")), int(ev.get("amount", 1)))
			"remove_item":
				GameState.remove_item(String(ev.get("item_id", "")), int(ev.get("amount", 1)))
			"set_flag":
				GameState.set_flag(String(ev.get("flag", "")), ev.get("value", true))
			"unlock_skill":
				GameState.unlock_skill(String(ev.get("skill_id", "")))
			"notify_npc":
				QuestManager.notify_npc_talked(String(ev.get("npc_id", "")))
			"notify_object":
				QuestManager.notify_object_interacted(String(ev.get("interactable_id", "")))
			"complete_quest":
				QuestManager.complete_quest(String(ev.get("quest_id", "")))
			"add_bond":
				if GameState != null:
					var npc_id: String = String(ev.get("npc", ""))
					var bond_amt: int = int(ev.get("amount", 1))
					if bond_amt >= 0:
						GameState.apply_social_bond_bonus(npc_id, bond_amt)
					else:
						match npc_id.to_lower():
							"laura":
								GameState.add_laura_bond(bond_amt)
							"coworker", "dimas", "rina", "rekan":
								GameState.add_coworker_bond(bond_amt)
							"ibu_kos":
								GameState.add_ibu_kos_bond(bond_amt)
			"add_stress":
				if GameState != null:
					GameState.add_work_stress(int(ev.get("amount", 0)))
			"add_money":
				if GameState != null:
					GameState.add_money(int(ev.get("amount", 0)), String(ev.get("reason", "dialogue")))
			"activate_buff":
				if GameState != null:
					GameState.activate_buff(String(ev.get("buff_id", "")))
			"mark_social":
				if GameState != null:
					GameState.mark_social_talk(String(ev.get("talk_id", "")))
			"set_favor":
				if GameState != null:
					GameState.set_favor_stage(String(ev.get("npc", "")), int(ev.get("stage", 1)))
			"restore_energy":
				if GameState != null:
					GameState.restore_energy(int(ev.get("amount", 0)))
			"rewind_choice":
				if GameState != null:
					GameState.record_rewind_choice(bool(ev.get("did_rewind", false)), String(ev.get("flag", "")))
			"emote":
				var target: Node2D = _resolve_emote_target(String(ev.get("target", "player")))
				if target != null:
					Director.show_actor_emote(target, String(ev.get("symbol", "!")), float(ev.get("duration", 1.6)))
			"camera_shake":
				var cam: Camera2D = get_viewport().get_camera_2d()
				if cam != null:
					Director.shake_camera(cam, float(ev.get("intensity", 3.0)), float(ev.get("duration", 0.22)))

func _resolve_emote_target(target_id: String) -> Node2D:
	if target_id.is_empty() or target_id == "player":
		var players: Array[Node] = get_tree().get_nodes_in_group("player")
		if not players.is_empty() and players[0] is Node2D:
			return players[0] as Node2D
		var current_sc: Node = get_tree().current_scene
		if current_sc != null:
			return current_sc.get_node_or_null("MCActor") as Node2D
	return null
