# GameState autoload: manages player inventory, persistent story flags, skill unlocks, input locking, and localization bootstrap.
extends Node

signal item_added(item_id: String, amount: int)
signal item_removed(item_id: String, amount: int)
signal inventory_changed(item_id: String, new_count: int)
signal flag_changed(flag_name: String, value: Variant)
signal skill_unlocked(skill_id: String)
signal run_state_reset()

const TRANSLATIONS_CSV_PATH: String = "res://data/translations/translations.csv"
const DEFAULT_LOCALE: String = "id"

var items: Dictionary = {}
var flags: Dictionary = {}
var unlocked_skills: Array[String] = []
var quest_outcomes: Dictionary = {}

var dialogue_active: bool = false
var menu_active: bool = false

func _ready() -> void:
	_load_translations_if_needed()

func _load_translations_if_needed() -> void:
	if TranslationServer.get_loaded_locales().has(DEFAULT_LOCALE):
		TranslationServer.set_locale(DEFAULT_LOCALE)
		return
	var file: FileAccess = FileAccess.open(TRANSLATIONS_CSV_PATH, FileAccess.READ)
	if file == null:
		return
	var header: PackedStringArray = file.get_csv_line()
	if header.size() < 2:
		return
	var translations: Dictionary = {}
	for col: int in range(1, header.size()):
		var locale: String = header[col].strip_edges()
		if locale.is_empty():
			continue
		var tr_res: Translation = Translation.new()
		tr_res.locale = locale
		translations[col] = tr_res
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() == 0 or (row.size() == 1 and row[0].is_empty()):
			continue
		var key: String = row[0]
		if key.is_empty():
			continue
		for col_var: Variant in translations.keys():
			var col: int = int(col_var)
			if col < row.size() and not row[col].is_empty():
				var tr_res: Translation = translations[col]
				tr_res.add_message(key, row[col].c_unescape())
	for col_var: Variant in translations.keys():
		var col: int = int(col_var)
		TranslationServer.add_translation(translations[col])
	TranslationServer.set_locale(DEFAULT_LOCALE)

func is_input_locked() -> bool:
	if dialogue_active or menu_active:
		return true
	var director: Node = get_node_or_null("/root/Director")
	if director != null and bool(director.get("busy")):
		return true
	return false

func translate_key(key: String, fallback: String = "") -> String:
	if key.is_empty():
		return fallback
	var translated: String = tr(key)
	if translated == key and not fallback.is_empty():
		return fallback
	return translated

func get_item_display_name(item_id: String) -> String:
	if item_id.is_empty():
		return ""
	var key: String = "ITEM_" + item_id.to_upper()
	return translate_key(key, item_id.replace("_", " ").capitalize())

func add_item(item_id: String, amount: int = 1) -> void:
	if item_id.is_empty() or amount <= 0:
		return
	var new_count: int = get_item_count(item_id) + amount
	items[item_id] = new_count
	item_added.emit(item_id, amount)
	inventory_changed.emit(item_id, new_count)

func remove_item(item_id: String, amount: int = 1) -> bool:
	if item_id.is_empty() or amount <= 0:
		return false
	var current: int = get_item_count(item_id)
	if current < amount:
		return false
	var new_count: int = current - amount
	if new_count == 0:
		items.erase(item_id)
	else:
		items[item_id] = new_count
	item_removed.emit(item_id, amount)
	inventory_changed.emit(item_id, new_count)
	return true

func has_item(item_id: String, amount: int = 1) -> bool:
	return get_item_count(item_id) >= maxi(1, amount)

func get_item_count(item_id: String) -> int:
	return int(items.get(item_id, 0))

func get_all_items() -> Dictionary:
	return items.duplicate()

func clear_inventory() -> void:
	var old_keys: Array = items.keys()
	items.clear()
	for k: Variant in old_keys:
		inventory_changed.emit(String(k), 0)

func set_flag(flag_name: String, value: Variant = true) -> void:
	if flag_name.is_empty():
		return
	flags[flag_name] = value
	flag_changed.emit(flag_name, value)

func get_flag(flag_name: String, default_value: Variant = false) -> Variant:
	return flags.get(flag_name, default_value)

func unlock_skill(skill_id: String) -> void:
	if skill_id.is_empty() or unlocked_skills.has(skill_id):
		return
	unlocked_skills.append(skill_id)
	skill_unlocked.emit(skill_id)

func has_skill(skill_id: String) -> bool:
	return unlocked_skills.has(skill_id)

func record_quest_outcome(quest_id: String, outcome: int) -> void:
	if quest_id.is_empty():
		return
	quest_outcomes[quest_id] = outcome

func get_quest_outcome(quest_id: String) -> int:
	return int(quest_outcomes.get(quest_id, 0))

func reset_run_state(clear_persistent: bool = false) -> void:
	items.clear()
	flags.clear()
	dialogue_active = false
	menu_active = false
	if clear_persistent:
		unlocked_skills.clear()
		quest_outcomes.clear()
	run_state_reset.emit()
