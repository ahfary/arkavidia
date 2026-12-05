# GameState autoload: manages player inventory, persistent story flags, skill unlocks, input locking, and localization bootstrap.
extends Node

signal item_added(item_id: String, amount: int)
signal item_removed(item_id: String, amount: int)
signal inventory_changed(item_id: String, new_count: int)
signal flag_changed(flag_name: String, value: Variant)
signal skill_unlocked(skill_id: String)
signal skill_locked(skill_id: String)
signal dev_mode_changed(enabled: bool)
signal outfit_changed(outfit_id: String)
signal run_state_reset()
signal money_changed(new_amount: int, delta: int)
signal economy_stat_changed(stat_name: String, new_value: int)
signal room_upgrade_purchased(upgrade_id: String)
signal buff_changed(buff_id: String, active: bool)

enum OutfitState {
	CASUAL,
	FORMAL,
}

const TRANSLATIONS_CSV_PATH: String = "res://data/translations/translations.csv"
const DEFAULT_LOCALE: String = "id"
const STARTING_MONEY: int = 35000
const SHOP_CATALOG_RES = preload("res://core/economy/shop_catalog.gd")
const PERSISTENT_STORY_FLAGS: Array[String] = [
	"ibu_kos_paid_early",
	"s4_gave_laura_gift",
	"s4_arrived_clean",
	"s4_tray_perfect",
]

var items: Dictionary = {}
var flags: Dictionary = {}
var unlocked_skills: Array[String] = []
var quest_outcomes: Dictionary = {}
var money: int = STARTING_MONEY
var room_upgrades: Array[String] = []
var active_buffs: Dictionary = {}
var laura_bond: int = 0
var coworker_bond: int = 0
var work_stress: int = 0
var part_time_shifts_done: int = 0
var total_money_earned: int = 0
var total_money_spent: int = 0

var dialogue_active: bool = false
var menu_active: bool = false
var minigame_active: bool = false
var dev_mode: bool = false
var _outfit_state: OutfitState = OutfitState.CASUAL
var current_outfit: String = "casual"

func _ready() -> void:
	_load_translations_if_needed()

func _load_translations_if_needed() -> void:
	var file: FileAccess = FileAccess.open(TRANSLATIONS_CSV_PATH, FileAccess.READ)
	if file == null:
		if TranslationServer.get_loaded_locales().has(DEFAULT_LOCALE):
			TranslationServer.set_locale(DEFAULT_LOCALE)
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
	var translated: String = tr(key)
	if translated != key:
		return translated
	var shop_entry: Dictionary = SHOP_CATALOG_RES.get_item(item_id)
	if not shop_entry.is_empty():
		return String(shop_entry.get("name", item_id.replace("_", " ").capitalize()))
	return item_id.replace("_", " ").capitalize()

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
	if skill_id.is_empty():
		return
	if skill_id == "run":
		set_flag("run_unlocked", true)
	if unlocked_skills.has(skill_id):
		return
	unlocked_skills.append(skill_id)
	skill_unlocked.emit(skill_id)

func lock_skill(skill_id: String) -> void:
	if skill_id.is_empty():
		return
	var removed: bool = false
	if unlocked_skills.has(skill_id):
		unlocked_skills.erase(skill_id)
		removed = true
	if skill_id == "run" and bool(get_flag("run_unlocked", false)):
		set_flag("run_unlocked", false)
		removed = true
	if skill_id == "hyper_focus" and TimeManager != null and TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	if removed:
		skill_locked.emit(skill_id)

func has_skill(skill_id: String) -> bool:
	return unlocked_skills.has(skill_id)

func is_dev_mode() -> bool:
	return dev_mode

func set_dev_mode(enabled: bool) -> void:
	if dev_mode == enabled:
		return
	dev_mode = enabled
	dev_mode_changed.emit(dev_mode)

func toggle_dev_mode() -> bool:
	set_dev_mode(not dev_mode)
	return dev_mode

func can_run() -> bool:
	return dev_mode or has_skill("run") or bool(get_flag("run_unlocked", false))

func get_outfit_state() -> OutfitState:
	return _outfit_state

func get_outfit() -> String:
	return "formal" if _outfit_state == OutfitState.FORMAL else "casual"

func set_outfit_from_wardrobe(outfit_id: String) -> void:
	var next_state: OutfitState = OutfitState.FORMAL if outfit_id == "formal" else OutfitState.CASUAL
	if _outfit_state == next_state:
		return
	_outfit_state = next_state
	current_outfit = get_outfit()
	outfit_changed.emit(current_outfit)

func set_outfit(outfit_id: String) -> void:
	set_outfit_from_wardrobe(outfit_id)

func toggle_outfit() -> String:
	set_outfit_from_wardrobe("formal" if _outfit_state == OutfitState.CASUAL else "casual")
	return get_outfit()

func record_quest_outcome(quest_id: String, outcome: int) -> void:
	if quest_id.is_empty():
		return
	quest_outcomes[quest_id] = outcome

func get_quest_outcome(quest_id: String) -> int:
	return int(quest_outcomes.get(quest_id, 0))

func get_money() -> int:
	return money

func format_rupiah(amount: int) -> String:
	var neg: bool = amount < 0
	var digits: String = str(absi(amount))
	var out: String = ""
	var count: int = 0
	for i: int in range(digits.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "." + out
		out = digits[i] + out
		count += 1
	return ("-Rp " if neg else "Rp ") + out

func add_money(amount: int, _reason: String = "") -> int:
	if amount <= 0:
		return money
	money += amount
	total_money_earned += amount
	money_changed.emit(money, amount)
	return money

func set_money(amount: int) -> void:
	var clamped: int = maxi(0, amount)
	var delta: int = clamped - money
	money = clamped
	money_changed.emit(money, delta)

func can_afford(amount: int) -> bool:
	return money >= maxi(0, amount)

func spend_money(amount: int) -> bool:
	if amount < 0:
		return false
	if amount == 0:
		return true
	if money < amount:
		return false
	money -= amount
	total_money_spent += amount
	money_changed.emit(money, -amount)
	return true

func has_room_upgrade(upgrade_id: String) -> bool:
	return room_upgrades.has(upgrade_id)

func get_required_mission_purchase() -> Dictionary:
	if is_stage_1_active() and get_stage_1_phase() == 6 and not bool(get_flag("stage1_dinner_bought", false)):
		return SHOP_CATALOG_RES.get_item("makan_malam")
	if is_stage_4_active() and get_stage_4_phase() >= 1 and not bool(get_flag("stage4_date_done", false)):
		return {
			"id": "cafe_date_budget",
			"name": "Kopi & Roti Kencan",
			"price": 25000,
			"category": "mission",
			"desc": "Dana kencan bersama Laura di kafe Kopi & Chill.",
		}
	return {}

func buy_shop_item(item_id: String, required_override: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = SHOP_CATALOG_RES.get_item(item_id)
	if entry.is_empty():
		return {"ok": false, "reason": "Barang tidak ditemukan."}
	var cat: String = String(entry.get("category", "consumable"))
	if cat == "upgrade" and has_room_upgrade(item_id):
		return {"ok": false, "reason": "Upgrade sudah terpasang di kos."}
	if cat == "story" and has_item(item_id, 1):
		return {"ok": false, "reason": "Barang ini sudah kamu miliki."}
	var price: int = int(entry.get("price", 0))
	if not can_afford(price):
		return {"ok": false, "reason": "Uang belum cukup (%s)." % format_rupiah(price)}
	var req: Dictionary = required_override if not required_override.is_empty() else get_required_mission_purchase()
	if not req.is_empty():
		var req_id: String = String(req.get("id", ""))
		var req_name: String = String(req.get("name", "Barang Misi"))
		var req_price: int = int(req.get("price", 0))
		if item_id != req_id and req_price > 0 and (money - price) < req_price:
			return {
				"ok": false,
				"blocked_by_reserve": true,
				"required_item": req.duplicate(true),
				"reason": "Harus simpan minimal %s untuk %s!" % [format_rupiah(req_price), req_name],
			}
	spend_money(price)
	if cat == "upgrade":
		room_upgrades.append(item_id)
		room_upgrade_purchased.emit(item_id)
	else:
		add_item(item_id, 1)
		if item_id == "makan_malam":
			set_flag("stage1_dinner_bought", true)
	return {"ok": true, "reason": "Berhasil membeli %s!" % String(entry.get("name", item_id))}

func activate_buff(buff_id: String) -> void:
	if buff_id.is_empty():
		return
	active_buffs[buff_id] = true
	buff_changed.emit(buff_id, true)

func has_buff(buff_id: String) -> bool:
	return bool(active_buffs.get(buff_id, false))

func consume_buff(buff_id: String) -> void:
	if active_buffs.erase(buff_id):
		buff_changed.emit(buff_id, false)

func use_kopi_instan() -> bool:
	if has_buff("kopi_instan"):
		return false
	if not remove_item("kopi_instan", 1):
		return false
	activate_buff("kopi_instan")
	return true

func add_laura_bond(delta: int) -> void:
	if delta == 0:
		return
	laura_bond = maxi(0, laura_bond + delta)
	economy_stat_changed.emit("laura_bond", laura_bond)

func add_coworker_bond(delta: int) -> void:
	if delta == 0:
		return
	coworker_bond = maxi(0, coworker_bond + delta)
	economy_stat_changed.emit("coworker_bond", coworker_bond)

func add_work_stress(delta: int) -> void:
	if delta == 0:
		return
	work_stress = maxi(0, work_stress + delta)
	economy_stat_changed.emit("work_stress", work_stress)

func record_part_time_shift() -> void:
	part_time_shifts_done += 1
	economy_stat_changed.emit("part_time_shifts_done", part_time_shifts_done)

func get_journey_summary() -> Dictionary:
	var badges: Array[String] = []
	if bool(get_flag("ibu_kos_paid_early", false)):
		badges.append("Sewa Kos Lunas")
	if bool(get_flag("s4_arrived_clean", false)):
		badges.append("Rapi Tanpa Rewind")
	if bool(get_flag("s4_gave_laura_gift", false)):
		badges.append("Hadiah Spesial Laura")
	if bool(get_flag("s4_tray_perfect", false)):
		badges.append("Barista Andal")
	if coworker_bond >= 2:
		badges.append("Rekan Kompak")
	if room_upgrades.size() >= 2:
		badges.append("Kamar Kos Nyaman")
	if part_time_shifts_done >= 2:
		badges.append("Pekerja Keras")

	var title: String = "Tamat — Datang Apa Adanya"
	var desc: String = "Raka memilih berhenti mengulang waktu demi kesempurnaan. Hari ini tetap berantakan, tetapi ia tetap datang menemui Laura apa adanya."
	if laura_bond >= 3 and coworker_bond >= 2 and work_stress <= 2:
		title = "Tamat — Hidup Seimbang & Hangat"
		desc = "Raka belajar merawat hubungan, berbagi beban di kantor, dan tidak terobsesi menyempurnakan waktu. Di Kopi & Chill, ia duduk tenang bersama Laura."
	elif part_time_shifts_done >= 2 or money >= 200000:
		title = "Tamat — Mandiri & Apa Adanya"
		desc = "Usaha kerja keras dan pilihanmu membuat keuangan Raka jauh lebih tertata. Namun pelajaran terbesarnya tetap sama: hadir jujur jauh lebih berarti dari sempurna."
	elif laura_bond >= 2:
		title = "Tamat — Hati yang Jujur"
		desc = "Meski tak semua hari berjalan mulus, perhatian kecil Raka membuat senyum Laura merekah di sore itu."

	var stats_line: String = "\n\nDompet: %s | Bond Laura: %d | Tim Kantor: %d | Shift Kerja: %d | Upgrade Kos: %d/3" % [
		format_rupiah(money),
		laura_bond,
		coworker_bond,
		part_time_shifts_done,
		room_upgrades.size(),
	]
	if not badges.is_empty():
		stats_line += "\nLencana: " + ", ".join(badges)

	return {
		"title": title,
		"desc": desc + stats_line,
		"badges": badges,
		"money": money,
		"laura_bond": laura_bond,
		"coworker_bond": coworker_bond,
		"work_stress": work_stress,
		"shifts_done": part_time_shifts_done,
		"upgrades_count": room_upgrades.size(),
	}

func reset_run_state(clear_persistent: bool = false) -> void:
	var kept_items: Dictionary = {}
	var kept_flags: Dictionary = {}
	if not clear_persistent:
		for pid: String in SHOP_CATALOG_RES.get_persistent_item_ids():
			var cnt: int = get_item_count(pid)
			if cnt > 0:
				kept_items[pid] = cnt
		for pflag: String in PERSISTENT_STORY_FLAGS:
			if bool(flags.get(pflag, false)):
				kept_flags[pflag] = flags[pflag]

	items.clear()
	flags.clear()
	dialogue_active = false
	menu_active = false
	minigame_active = false

	if clear_persistent:
		_outfit_state = OutfitState.CASUAL
		current_outfit = "casual"
		outfit_changed.emit(current_outfit)
		unlocked_skills.clear()
		quest_outcomes.clear()
		room_upgrades.clear()
		active_buffs.clear()
		money = STARTING_MONEY
		laura_bond = 0
		coworker_bond = 0
		work_stress = 0
		part_time_shifts_done = 0
		total_money_earned = 0
		total_money_spent = 0
		set_dev_mode(false)
		money_changed.emit(money, 0)
	else:
		for k_var: Variant in kept_items.keys():
			items[k_var] = kept_items[k_var]
		for f_var: Variant in kept_flags.keys():
			flags[f_var] = kept_flags[f_var]
	run_state_reset.emit()

func start_stage_1(start_phase: int = 1) -> void:
	reset_run_state(false)
	unlocked_skills.clear()
	quest_outcomes.clear()
	set_dev_mode(false)
	QuestManager.reset_all_quests()
	set_flag("stage2_active", false)
	set_flag("stage3_active", false)
	set_flag("stage4_active", false)
	set_flag("stage5_active", false)
	set_flag("story_chapter", "stage_1")
	set_flag("stage1_active", true)
	set_flag("stage1_phase", start_phase)
	set_flag("stage1_in_past", start_phase == 3 or start_phase == 5)
	set_flag("in_past", false)
	if start_phase == 1:
		add_item("uang_gaji", 1)
		set_money(200000)
	elif start_phase == 2:
		set_money(0)
	elif start_phase == 3:
		set_flag("stage1_park_intro_done", true)
		set_flag("stage1_kos_knock_done", true)
	elif start_phase == 4:
		set_flag("stage1_park_intro_done", true)
		set_flag("stage1_kos_knock_done", true)
		add_item("uang_gaji", 1)
		set_money(200000)
	elif start_phase == 5:
		set_flag("stage1_park_intro_done", true)
		set_flag("stage1_kos_knock_done", true)
		set_flag("stage1_step4_done", true)
	elif start_phase == 6:
		set_flag("stage1_park_intro_done", true)
		set_flag("stage1_kos_knock_done", true)
		set_flag("stage1_step4_done", true)
		set_flag("stage1_pickpocket_caught", true)
		unlock_skill("run")
		set_flag("run_unlocked", true)
		add_item("uang_gaji", 1)
		add_item("uang_upah", 1)
		set_money(maxi(money, 250000))

func is_stage_1_active() -> bool:
	return bool(get_flag("stage1_active", false))

func get_stage_1_phase() -> int:
	return int(get_flag("stage1_phase", 0))

func start_stage_2(start_phase: int = 1, preserve_run: bool = true) -> void:
	reset_run_state(not preserve_run)
	QuestManager.reset_all_quests()
	set_flag("stage1_active", false)
	set_flag("stage3_active", false)
	set_flag("stage4_active", false)
	set_flag("stage5_active", false)
	set_flag("story_chapter", "stage_2")
	set_flag("stage2_active", true)
	set_flag("stage2_phase", start_phase)
	set_flag("stage2_in_past", start_phase == 4)
	set_flag("in_past", false)
	unlock_skill("run")
	set_flag("run_unlocked", true)
	if total_money_earned == 0 and total_money_spent == 0:
		set_money(150000)
	if start_phase == 1:
		add_item("uang_gaji", 1)
		add_item("uang_upah", 1)
	elif start_phase == 2:
		set_flag("stage2_scream_done", true)
		set_flag("combat_enabled", false)
	elif start_phase == 3:
		set_flag("stage2_scream_done", true)
		set_flag("stage2_fail_done", true)
		set_flag("combat_enabled", false)
	elif start_phase == 4:
		set_flag("stage2_scream_done", true)
		set_flag("stage2_fail_done", true)
		set_flag("stage2_prep_done", true)
		set_flag("combat_enabled", true)
		add_item("paper_bag", 1)
		add_item("baseball_bat", 1)
		unlock_skill("dash")
	elif start_phase == 5:
		set_flag("stage2_scream_done", true)
		set_flag("stage2_fail_done", true)
		set_flag("stage2_prep_done", true)
		set_flag("stage2_laura_saved", true)
		set_flag("combat_enabled", false)
		unlock_skill("dash")

func is_stage_2_active() -> bool:
	return bool(get_flag("stage2_active", false))

func get_stage_2_phase() -> int:
	return int(get_flag("stage2_phase", 0))

func start_stage_3(start_phase: int = 1, start_loop: int = 0) -> void:
	reset_run_state(false)
	QuestManager.reset_all_quests()
	set_flag("stage1_active", false)
	set_flag("stage2_active", false)
	set_flag("stage4_active", false)
	set_flag("stage5_active", false)
	set_flag("story_chapter", "stage_3")
	set_flag("stage3_active", true)
	set_flag("stage3_phase", start_phase)
	set_flag("stage3_office_loop", start_loop)
	set_flag("stage3_in_past", start_phase == 4)
	set_flag("in_past", false)
	unlock_skill("run")
	set_flag("run_unlocked", true)
	unlock_skill("dash")
	if total_money_earned == 0 and total_money_spent == 0:
		set_money(120000)
	if start_phase == 2:
		set_flag("stage3_morning_done", true)
	elif start_phase == 3:
		set_flag("stage3_morning_done", true)
		set_flag("stage3_dimas_helped", true)
	elif start_phase == 4:
		set_flag("stage3_morning_done", true)
		set_flag("stage3_dimas_helped", true)
		set_flag("stage3_s3_rewind_done", true)
		if start_loop >= 5:
			unlock_skill("hyper_focus")
	elif start_phase == 5:
		set_flag("stage3_morning_done", true)
		set_flag("stage3_dimas_helped", true)
		set_flag("stage3_s3_rewind_done", true)
		set_flag("stage3_office_done", true)
		unlock_skill("hyper_focus")

func is_stage_3_active() -> bool:
	return bool(get_flag("stage3_active", false))

func get_stage_3_phase() -> int:
	return int(get_flag("stage3_phase", 0))

func start_stage_4(start_phase: int = 1, start_cycle: int = 0) -> void:
	reset_run_state(false)
	QuestManager.reset_all_quests()
	set_flag("stage1_active", false)
	set_flag("stage2_active", false)
	set_flag("stage3_active", false)
	set_flag("stage5_active", false)
	set_flag("story_chapter", "stage_4")
	set_flag("stage4_active", true)
	set_flag("stage4_phase", start_phase)
	set_flag("stage4_in_past", false)
	set_flag("in_past", false)
	unlock_skill("run")
	set_flag("run_unlocked", true)
	unlock_skill("dash")
	unlock_skill("hyper_focus")
	if total_money_earned == 0 and total_money_spent == 0:
		set_money(140000)
	if start_phase == 2:
		var cycle: int = clampi(start_cycle if start_cycle > 0 else 1, 1, 4)
		set_flag("stage4_park_done", true)
		set_flag("stage4_prep_cycle", cycle)
		set_flag("stage4_kos_cycle_intro_done", false)
		set_flag("stage4_cafe_loop", 0)
		if cycle == 4:
			set_flag("collected_dompet_raka", true)
			set_flag("collected_kunci_kost", true)
			set_flag("collected_parfum_raka", false)
			add_item("dompet_raka", 1)
			add_item("kunci_kost", 1)
	elif start_phase >= 3:
		set_flag("stage4_park_done", true)
		set_flag("stage4_kos_prep_done", true)
		set_flag("stage4_prep_cycle", 4)
		set_flag("stage4_cafe_loop", 1)
		set_flag("collected_dompet_raka", true)
		set_flag("collected_kunci_kost", true)
		set_flag("collected_parfum_raka", false)
		add_item("dompet_raka", 1)
		add_item("kunci_kost", 1)
	else:
		set_flag("stage4_prep_cycle", 1)
		set_flag("stage4_cafe_loop", 0)

func is_stage_4_active() -> bool:
	return bool(get_flag("stage4_active", false))

func get_stage_4_phase() -> int:
	return int(get_flag("stage4_phase", 0))

func get_stage_4_prep_cycle() -> int:
	return maxi(1, int(get_flag("stage4_prep_cycle", 1)))

func start_stage_5(start_phase: int = 1, start_storm: int = 0) -> void:
	reset_run_state(false)
	QuestManager.reset_all_quests()
	set_flag("stage1_active", false)
	set_flag("stage2_active", false)
	set_flag("stage3_active", false)
	set_flag("stage4_active", false)
	set_flag("story_chapter", "stage_5")
	set_flag("stage5_active", true)
	set_flag("stage5_phase", start_phase)
	set_flag("stage5_storm_phase", start_storm if start_storm > 0 else 1)
	set_flag("in_past", false)
	unlock_skill("run")
	set_flag("run_unlocked", true)
	unlock_skill("dash")
	unlock_skill("hyper_focus")
	if total_money_earned == 0 and total_money_spent == 0:
		set_money(160000)
	if start_phase >= 2:
		set_flag("stage5_storm_done", true)
	if start_phase >= 3:
		set_flag("stage5_home_intro_done", true)
		set_flag("stage5_text_received", true)
	if start_phase >= 4:
		set_flag("stage5_e2_done", true)

func is_stage_5_active() -> bool:
	return bool(get_flag("stage5_active", false))

func get_stage_5_phase() -> int:
	return int(get_flag("stage5_phase", 0))
