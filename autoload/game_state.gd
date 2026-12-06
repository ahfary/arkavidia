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
	"s4_arrived_stained",
	"s4_tray_perfect",
	"fed_park_cat",
	"s4_tray_spilled",
	"ibu_kos_care_pkg_given",
	"rina_tip_given",
	"dimas_tip_given",
	"s3_chose_rewind",
	"s3_chose_accept",
	"s4_puddle_rewound",
	"s4_qte_rewound",
	"s5_final_rewound",
	"s5_chose_accept",
	"dimas_favor_done",
	"rina_favor_done",
	"ibukos_favor_done",
	"laura_favor_done",
	"kos_coffee_brewed_today",
	"kos_tidy_done_today",
	"park_cat_gift_today",
	"street_echo_done",
	"dimas_coffee_treated",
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
var ibu_kos_bond: int = 0
var work_stress: int = 0
var rewind_count: int = 0
var manual_rewinds: int = 0
var accepted_mistakes: int = 0
var energy: int = 100
var day_number: int = 1
var part_time_shifts_done: int = 0
var freelance_sessions_done: int = 0
var total_money_earned: int = 0
var total_money_spent: int = 0
var social_talks_done: Dictionary = {}
var npc_favors: Dictionary = {}
var free_roam_time_of_day: String = "afternoon"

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
	restore_energy(35)
	return true

func use_roti_hangat() -> bool:
	if not remove_item("roti_hangat", 1):
		return false
	restore_energy(45)
	reduce_work_stress(2)
	return true

func use_energi_mint() -> bool:
	if has_buff("fokus_tajam"):
		return false
	if not remove_item("energi_mint", 1):
		return false
	activate_buff("fokus_tajam")
	return true

func use_perban_buff() -> bool:
	if has_buff("tahan_banting"):
		return false
	if not remove_item("perban_tangan", 1):
		return false
	activate_buff("tahan_banting")
	return true

func get_max_energy() -> int:
	return 130 if has_room_upgrade("jam_weker") else 100

func get_energy() -> int:
	return clampi(energy, 0, get_max_energy())

func spend_energy(amount: int) -> bool:
	if amount <= 0:
		return true
	var actual: int = maxi(1, int(ceil(float(amount) * 0.5))) if has_buff("tahan_banting") else amount
	if energy < actual:
		return false
	energy = maxi(0, energy - actual)
	economy_stat_changed.emit("energy", energy)
	return true

func restore_energy(amount: int) -> void:
	if amount <= 0:
		return
	energy = mini(get_max_energy(), energy + amount)
	economy_stat_changed.emit("energy", energy)

func advance_day() -> void:
	day_number += 1
	free_roam_time_of_day = "morning"
	energy = get_max_energy()
	reduce_work_stress(3 if has_room_upgrade("jam_weker") else 2)
	for daily_flag: String in ["kos_coffee_brewed_today", "kos_tidy_done_today", "park_cat_gift_today"]:
		set_flag(daily_flag, false)
	if has_room_upgrade("jam_weker"):
		activate_buff("bangun_segar")
	economy_stat_changed.emit("day_number", day_number)
	economy_stat_changed.emit("energy", energy)
	flag_changed.emit("free_roam_time_of_day", free_roam_time_of_day)

func record_rewind_choice(did_rewind: bool, context_flag: String = "") -> void:
	if did_rewind:
		manual_rewinds += 1
		add_rewind_count(1)
		add_work_stress(1)
		economy_stat_changed.emit("manual_rewinds", manual_rewinds)
	else:
		accepted_mistakes += 1
		reduce_work_stress(1)
		economy_stat_changed.emit("accepted_mistakes", accepted_mistakes)
	if not context_flag.is_empty():
		set_flag(context_flag, true)

func get_rewind_tendency() -> String:
	if manual_rewinds >= 2 and manual_rewinds > accepted_mistakes:
		return "perfectionist"
	if manual_rewinds == 0 and accepted_mistakes >= 1:
		return "honest_present"
	return "balanced"

func is_secret_no_rewind_ending() -> bool:
	return manual_rewinds == 0 and accepted_mistakes >= 3 and not bool(get_flag("s5_final_rewound", false))

func set_favor_stage(npc_id: String, stage: int) -> void:
	if npc_id.is_empty():
		return
	var clamped: int = clampi(stage, 0, 2)
	npc_favors[npc_id] = clamped
	if clamped >= 2:
		match npc_id:
			"dimas":
				set_flag("dimas_favor_done", true)
			"rina":
				set_flag("rina_favor_done", true)
			"ibu_kos":
				set_flag("ibukos_favor_done", true)
			"laura":
				set_flag("laura_favor_done", true)
	economy_stat_changed.emit("favor_" + npc_id, clamped)

func get_favor_stage(npc_id: String) -> int:
	return int(npc_favors.get(npc_id, 0))

func get_completed_favors_count() -> int:
	var done: int = 0
	for k: String in ["laura", "dimas", "rina", "ibu_kos"]:
		if get_favor_stage(k) >= 2:
			done += 1
	return done

func get_payout_multiplier(job_type: String = "") -> float:
	var mult: float = 1.0
	if has_room_upgrade("cermin_rapi") and (job_type == "barista" or job_type == "cashier" or job_type == "freelance"):
		mult += 0.35
	if has_item("payung_lipat", 1) and free_roam_time_of_day != "morning":
		mult += 0.20
	if (bool(get_flag("dimas_favor_done", false)) or bool(get_flag("dimas_coffee_treated", false))) and (job_type == "office" or job_type == "overtime"):
		mult += 0.30
	if has_room_upgrade("lampu_belajar") and job_type == "freelance":
		mult += 1.00
	if work_stress <= 1:
		mult += 0.10
	return mult

func get_minigame_time_multiplier() -> float:
	var mult: float = 1.0
	if has_buff("kopi_instan"):
		mult *= 1.25
	if has_room_upgrade("lampu_belajar"):
		mult *= 1.30
	if has_buff("fokus_tajam"):
		mult *= 1.35
	if has_buff("bangun_segar"):
		mult *= 1.15
	if work_stress >= 5:
		mult *= 0.88
	return mult

func consume_mistake_shield() -> String:
	if has_buff("fokus_tajam"):
		consume_buff("fokus_tajam")
		return "fokus_tajam"
	if has_buff("percaya_diri"):
		consume_buff("percaya_diri")
		return "percaya_diri"
	return ""

func record_freelance_session() -> void:
	freelance_sessions_done += 1
	economy_stat_changed.emit("freelance_sessions_done", freelance_sessions_done)

func launch_story_chapter_preserving_progress(stage_num: int) -> String:
	var kept_money: int = money
	set_flag("beta_free_roam", false)
	var target_scene: String = "res://node_2d.tscn"
	match clampi(stage_num, 1, 5):
		1:
			start_stage_1(1)
			set_money(maxi(money, kept_money))
			target_scene = "res://node_2d.tscn"
		2:
			start_stage_2(1, true)
			set_money(kept_money)
			target_scene = "res://levels/stage_1/street_scene.tscn"
		3:
			start_stage_3(1)
			set_money(kept_money)
			target_scene = "res://levels/stage_3/stage3_office_scene.tscn"
		4:
			start_stage_4(1)
			set_money(kept_money)
			target_scene = "res://node_2d.tscn"
		5:
			start_stage_5(1)
			set_money(kept_money)
			target_scene = "res://levels/stage_5/stage5_storm_scene.tscn"
	set_flag("beta_free_roam", false)
	return target_scene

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

func reduce_work_stress(amount: int) -> void:
	if amount <= 0:
		return
	add_work_stress(-amount)

func add_ibu_kos_bond(delta: int) -> void:
	if delta == 0:
		return
	ibu_kos_bond = maxi(0, ibu_kos_bond + delta)
	economy_stat_changed.emit("ibu_kos_bond", ibu_kos_bond)

func add_rewind_count(delta: int = 1) -> void:
	if delta == 0:
		return
	rewind_count = maxi(0, rewind_count + delta)
	economy_stat_changed.emit("rewind_count", rewind_count)

func get_bond_value(npc_id: String) -> int:
	match npc_id.to_lower():
		"laura":
			return laura_bond
		"coworker", "dimas", "rina", "rekan":
			return coworker_bond
		"ibu_kos":
			return ibu_kos_bond
		_:
			return 0

func get_bond_level(npc_id: String) -> int:
	var val: int = get_bond_value(npc_id)
	if val <= 0:
		return 0
	if val <= 2:
		return 1
	if val <= 4:
		return 2
	return 3

func get_bond_title(npc_id: String) -> String:
	match get_bond_level(npc_id):
		0:
			return "Kenalan"
		1:
			return "Akrab"
		2:
			return "Dekat"
		_:
			return "Sangat Dekat"

func apply_social_bond_bonus(npc_id: String, base_amount: int) -> int:
	if base_amount == 0:
		return 0
	var total: int = base_amount
	if base_amount > 0 and has_buff("percaya_diri"):
		consume_buff("percaya_diri")
		total += 1
	match npc_id.to_lower():
		"laura":
			add_laura_bond(total)
		"coworker", "dimas", "rina", "rekan":
			add_coworker_bond(total)
		"ibu_kos":
			add_ibu_kos_bond(total)
	return total

func mark_social_talk(talk_id: String) -> void:
	if talk_id.is_empty():
		return
	social_talks_done[talk_id] = true

func has_social_talk(talk_id: String) -> bool:
	return bool(social_talks_done.get(talk_id, false))

func get_kos_rent_cost() -> int:
	return 80000 if ibu_kos_bond >= 2 else 100000

func cycle_free_roam_time_of_day() -> String:
	match free_roam_time_of_day:
		"morning":
			free_roam_time_of_day = "afternoon"
		"afternoon":
			free_roam_time_of_day = "evening"
		_:
			free_roam_time_of_day = "morning"
	flag_changed.emit("free_roam_time_of_day", free_roam_time_of_day)
	return free_roam_time_of_day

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
	if bool(get_flag("fed_park_cat", false)):
		badges.append("Pecinta Kucing")
	if ibu_kos_bond >= 2:
		badges.append("Tetangga Akrab")
	if get_completed_favors_count() >= 3:
		badges.append("Sahabat Sejati")
	var is_secret: bool = is_secret_no_rewind_ending()
	if is_secret:
		badges.append("Tamat Rahasia: Penjaga Detik")
	elif manual_rewinds == 0 and accepted_mistakes >= 1:
		badges.append("Berani Tanpa Rewind")
	elif manual_rewinds >= 3:
		badges.append("Pengejar Sempurna")

	var tendency: String = get_rewind_tendency()
	var favors_done: int = get_completed_favors_count()
	var ending_id: String = "as_is"
	var title: String = "Tamat — Datang Apa Adanya"
	var desc: String = "Raka memilih berhenti mengulang waktu demi kesempurnaan. Hari ini tetap berantakan, tetapi ia tetap datang menemui Laura apa adanya."
	var epilogue_quote: String = "\"Tidak semua hal harus sempurna untuk tetap berarti.\""

	if is_secret:
		ending_id = "secret_untouched_time"
		title = "Tamat Rahasia — Detik yang Tak Pernah Diulang"
		desc = "Di setiap persimpangan sulit, Raka memilih melangkah maju tanpa sekali pun memutar ulang waktu. Kekuatan di tangannya perlahan padam dengan sendirinya—bukan karena hilang, melainkan karena ia akhirnya mencintai hari ini apa adanya."
		epilogue_quote = "\"Keajaiban terbesar bukan mampu memutar waktu, melainkan berani hidup penuh di detik yang hanya datang sekali.\""
	elif bool(get_flag("s5_final_rewound", false)) or tendency == "perfectionist":
		ending_id = "perfectionist_weary"
		title = "Tamat — Sempurna Tapi Lelah"
		desc = "Raka berkali-kali memutar waktu demi menjaga penampilan rapi dan kendali. Laura tersenyum menyambutnya, tetapi diam-diam mengingatkan bahwa ia tak harus selalu terlihat sempurna."
		epilogue_quote = "\"Waktu bisa diulang berkali-kali, tapi hati hanya tenang saat kita berani hadir jujur.\""
	elif laura_bond >= 3 and coworker_bond >= 2 and work_stress <= 2:
		ending_id = "balanced_warm"
		title = "Tamat — Hidup Seimbang & Hangat"
		desc = "Raka belajar merawat hubungan, berbagi beban di kantor, dan tidak terobsesi menyempurnakan waktu. Di Kopi & Chill, ia duduk tenang bersama Laura."
		epilogue_quote = "\"Saat kita berhenti mengejar sempurna, kebahagiaan kecil justru duduk di depan mata.\""
	elif tendency == "honest_present" or bool(get_flag("s4_arrived_stained", false)):
		ending_id = "honest_present"
		title = "Tamat — Jujur di Masa Kini"
		desc = "Meski baju kotor atau kopinya sempat goyang, Raka memilih merangkul setiap kekacauan kecil tanpa lari ke masa lalu. Kejujuran itu jadi awal baru bersama Laura."
		epilogue_quote = "\"Noda hujan dan hari berantakan adalah bukti bahwa hari ini benar-benar kita jalani.\""
	elif part_time_shifts_done >= 2 or money >= 200000 or favors_done >= 2:
		ending_id = "independent_as_is"
		title = "Tamat — Mandiri & Apa Adanya"
		desc = "Usaha kerja keras dan pilihanmu membuat keuangan Raka jauh lebih tertata. Namun pelajaran terbesarnya tetap sama: hadir jujur jauh lebih berarti dari sempurna."
		epilogue_quote = "\"Kerja keras membangun hidup, tetapi kehangatan menjaga artinya.\""
	elif laura_bond >= 2:
		ending_id = "honest_heart"
		title = "Tamat — Hati yang Jujur"
		desc = "Meski tak semua hari berjalan mulus, perhatian kecil Raka membuat senyum Laura merekah di sore itu."
		epilogue_quote = "\"Perhatian kecil di hari biasa selalu lebih hangat dari janji yang sempurna.\""

	var stats_line: String = "\n\nDompet: %s | Laura: %d | Kantor: %d | Shift: %d | Favor: %d/4 | Rewind: %d vs Terima: %d | Kos: %d/4" % [
		format_rupiah(money),
		laura_bond,
		coworker_bond,
		part_time_shifts_done,
		favors_done,
		manual_rewinds,
		accepted_mistakes,
		room_upgrades.size(),
	]
	if not badges.is_empty():
		stats_line += "\nLencana: " + ", ".join(badges)

	return {
		"ending_id": ending_id,
		"is_secret": is_secret,
		"ending_category": "SECRET ENDING" if is_secret else "ENDING",
		"title": title,
		"desc": desc + stats_line,
		"epilogue_quote": epilogue_quote,
		"badges": badges,
		"money": money,
		"laura_bond": laura_bond,
		"coworker_bond": coworker_bond,
		"ibu_kos_bond": ibu_kos_bond,
		"work_stress": work_stress,
		"rewind_count": rewind_count,
		"manual_rewinds": manual_rewinds,
		"accepted_mistakes": accepted_mistakes,
		"favors_done": favors_done,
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
		ibu_kos_bond = 0
		work_stress = 0
		rewind_count = 0
		manual_rewinds = 0
		accepted_mistakes = 0
		energy = 100
		day_number = 1
		part_time_shifts_done = 0
		freelance_sessions_done = 0
		total_money_earned = 0
		total_money_spent = 0
		social_talks_done.clear()
		npc_favors.clear()
		free_roam_time_of_day = "afternoon"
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
	if start_phase == 0 or start_phase == 1:
		add_item("uang_gaji", 1)
		set_money(maxi(money, 200000))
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
	if total_money_earned == 0 and total_money_spent == 0 and part_time_shifts_done == 0 and freelance_sessions_done == 0 and money == STARTING_MONEY:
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
	if total_money_earned == 0 and total_money_spent == 0 and part_time_shifts_done == 0 and freelance_sessions_done == 0 and money == STARTING_MONEY:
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
	if total_money_earned == 0 and total_money_spent == 0 and part_time_shifts_done == 0 and freelance_sessions_done == 0 and money == STARTING_MONEY:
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
	if total_money_earned == 0 and total_money_spent == 0 and part_time_shifts_done == 0 and freelance_sessions_done == 0 and money == STARTING_MONEY:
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

func is_story_explore_window() -> bool:
	if is_stage_1_active() and get_stage_1_phase() == 0:
		return true
	if is_stage_4_active() and get_stage_4_phase() == 0:
		return true
	if is_stage_5_active() and get_stage_5_phase() == 0:
		return true
	return false
