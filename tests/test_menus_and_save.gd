# Automated test suite for MainMenu, PauseMenu, SaveManager round-trip, and CreditsScreen.
extends Node

const MAIN_MENU_SCENE: PackedScene = preload("res://ui/menus/main_menu.tscn")
const CREDITS_SCENE: PackedScene = preload("res://ui/menus/credits_screen.tscn")
const TEST_SAVE_DIR: String = "user://test_saves_arkavidia"
const TEST_SETTINGS_PATH: String = "user://test_settings_arkavidia.cfg"

var _failures: Array[String] = []
var _passed: int = 0

func _ready() -> void:
	await get_tree().process_frame
	print("=== RUNNING MENU, SAVE/LOAD & CREDITS TESTS ===")

	await _test_save_and_load_round_trip()
	await _test_audio_settings_persistence()
	await _test_main_menu_views()
	await _test_pause_menu_lifecycle()
	await _test_credits_screen_sections()
	await _test_phone_menu_lifecycle()

	print("=== MENU/SAVE TEST SUMMARY: %d passed, %d failed ===" % [_passed, _failures.size()])
	for err: String in _failures:
		push_error("TEST FAILURE: " + err)
	if _failures.is_empty():
		print("ALL MENU, SAVE/LOAD & CREDITS TESTS PASSED!")
	if DisplayServer.get_name() == "headless":
		get_tree().quit(0 if _failures.is_empty() else 1)

func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)
		print("FAIL: " + msg)

func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual == expected:
		_passed += 1
	else:
		var detail: String = "%s (expected=%s, actual=%s)" % [msg, str(expected), str(actual)]
		_failures.append(detail)
		print("FAIL: " + detail)

func _reset_all() -> void:
	if PauseMenu != null and PauseMenu.is_open():
		PauseMenu.close_pause()
	get_tree().paused = false
	DialogueManager.close_dialogue()
	GameState.reset_run_state(true)
	QuestManager.reset_all_quests()
	Director.busy = false

func _test_save_and_load_round_trip() -> void:
	_reset_all()
	var prev_dir: String = SaveManager.save_dir
	SaveManager.save_dir = TEST_SAVE_DIR
	SaveManager.delete_slot(1)

	GameState.start_stage_2(4, false)
	GameState.set_money(185000)
	GameState.add_money(15000, "test_bonus")
	GameState.buy_shop_item("lampu_belajar")
	GameState.activate_buff("kopi_instan")
	GameState.add_laura_bond(3)
	GameState.add_coworker_bond(2)
	GameState.add_ibu_kos_bond(2)
	GameState.add_rewind_count(3)
	GameState.mark_social_talk("laura_formal_remark")
	GameState.set_favor_stage("laura", 2)
	GameState.free_roam_time_of_day = "evening"
	GameState.day_number = 4
	GameState.energy = 75
	GameState.manual_rewinds = 2
	GameState.accepted_mistakes = 1
	GameState.record_freelance_session()
	GameState.add_work_stress(1)
	GameState.record_part_time_shift()
	GameState.add_item("kunci_kost", 1)
	GameState.set_flag("custom_test_flag", "ok")
	GameState.set_outfit_from_wardrobe("formal")
	GameState.record_quest_outcome("prolog_0_ganti_baju", QuestProgress.Outcome.PERFECT)

	QuestManager.start_quest_by_id("side_bersihin_sampah")
	QuestManager.notify_object_interacted("sampah")
	QuestManager.start_quest_by_id("prolog_0_ganti_baju")
	QuestManager.notify_object_interacted("lemari")

	var saved: bool = SaveManager.save_game(1)
	_assert_true(saved, "SaveManager.save_game(1) writes save slot JSON")
	_assert_true(SaveManager.has_save(1), "Save slot 1 exists after save")

	var info: Dictionary = SaveManager.get_slot_info(1)
	_assert_true(bool(info.get("exists", false)), "get_slot_info reports existing save")
	_assert_eq(String(info.get("chapter_key", "")), "CHAPTER_STAGE_2", "Slot metadata records Stage 2 chapter key")

	# Wipe runtime state completely before loading without changing away from test scene.
	GameState.reset_run_state(true)
	QuestManager.reset_all_quests()
	_assert_true(not GameState.has_item("kunci_kost"), "State cleared before load")

	var loaded: bool = SaveManager.load_game(1, false)
	_assert_true(loaded, "SaveManager.load_game(1, false) restores state")
	_assert_true(GameState.has_item("kunci_kost"), "Inventory item restored from save")
	_assert_eq(String(GameState.get_flag("custom_test_flag", "")), "ok", "Story flag restored from save")
	_assert_eq(GameState.get_outfit(), "formal", "Outfit restored from save")
	_assert_true(GameState.has_skill("dash"), "Unlocked skill restored from save")
	_assert_eq(GameState.get_quest_outcome("prolog_0_ganti_baju"), QuestProgress.Outcome.PERFECT, "Quest outcome restored")
	_assert_eq(GameState.get_money(), 155000, "Wallet money restored from save")
	_assert_true(GameState.has_room_upgrade("lampu_belajar"), "Room upgrades restored from save")
	_assert_true(GameState.has_buff("kopi_instan"), "Active buffs restored from save")
	_assert_eq(GameState.laura_bond, 3, "Laura bond restored from save")
	_assert_eq(GameState.coworker_bond, 2, "Coworker bond restored from save")
	_assert_eq(GameState.ibu_kos_bond, 2, "Ibu Kos bond restored from save")
	_assert_eq(GameState.rewind_count, 3, "Rewind count restored from save")
	_assert_true(GameState.has_social_talk("laura_formal_remark"), "Social talks dictionary restored from save")
	_assert_eq(GameState.get_favor_stage("laura"), 2, "NPC favors dictionary restored from save")
	_assert_eq(GameState.free_roam_time_of_day, "evening", "Free roam time of day restored from save")
	_assert_eq(GameState.day_number, 4, "Day number restored from save")
	_assert_eq(GameState.energy, 75, "Energy restored from save")
	_assert_eq(GameState.manual_rewinds, 2, "Manual rewinds count restored from save")
	_assert_eq(GameState.accepted_mistakes, 1, "Accepted mistakes count restored from save")
	_assert_eq(GameState.freelance_sessions_done, 1, "Freelance sessions count restored from save")
	_assert_eq(GameState.work_stress, 1, "Work stress restored from save")
	_assert_eq(GameState.part_time_shifts_done, 1, "Part-time shifts count restored from save")
	_assert_eq(GameState.total_money_earned, 15000, "Total money earned restored from save")
	_assert_eq(GameState.total_money_spent, 45000, "Total money spent restored from save")

	SkillManager.end_external_skill("dash", 1.3)
	_assert_true(
		is_equal_approx(SkillManager.get_cooldown_remaining("dash"), 1.3),
		"SkillManager.end_external_skill does not double-multiply kopi_instan cooldown override"
	)
	SkillManager.reset_skills()

	var active_prog: QuestProgress = QuestManager.get_quest_progress("side_bersihin_sampah")
	_assert_true(active_prog != null, "Active quest restored from save")
	if active_prog != null:
		_assert_eq(active_prog.get_objective_count("bersihkan_sampah"), 1, "Active quest objective count restored")
	_assert_true(QuestManager.is_quest_completed("prolog_0_ganti_baju"), "Completed quest restored from save")

	SaveManager.delete_slot(1)
	_assert_true(not SaveManager.has_save(1), "SaveManager.delete_slot(1) removes save file")
	SaveManager.save_dir = prev_dir
	_reset_all()

func _test_main_menu_views() -> void:
	_reset_all()
	var prev_dir: String = SaveManager.save_dir
	SaveManager.save_dir = TEST_SAVE_DIR
	SaveManager.delete_slot(1)

	var menu: Control = MAIN_MENU_SCENE.instantiate() as Control
	add_child(menu)
	await get_tree().process_frame
	Director.busy = false

	_assert_eq(String(menu.call("get_active_view")), "root", "MainMenu starts on root view")
	_assert_true(menu.get_node_or_null("MenuCard/Margin/RootButtons/BtnStart") != null, "MainMenu has Start button")
	_assert_true(menu.get_node_or_null("MenuCard/Margin/RootButtons/BtnSettings") != null, "MainMenu has Settings button")
	_assert_true(menu.get_node_or_null("MenuCard/Margin/RootButtons/BtnExit") != null, "MainMenu has Exit button")

	menu.call("show_start_submenu")
	_assert_eq(String(menu.call("get_active_view")), "start", "MainMenu switches to Start submenu")
	var btn_new: Button = menu.get_node_or_null("MenuCard/Margin/StartSubmenu/BtnNewGame") as Button
	var btn_load: Button = menu.get_node_or_null("MenuCard/Margin/StartSubmenu/BtnLoadGame") as Button
	var btn_free: Button = menu.get_node_or_null("MenuCard/Margin/StartSubmenu/BtnFreeRoam") as Button
	_assert_true(btn_new != null and btn_load != null, "Start submenu has New Game and Load Game buttons")
	_assert_true(btn_free == null, "Start submenu hides removed Free Roam button")
	_assert_true(btn_load.disabled, "Load Game button disabled when no save exists")

	menu.call("show_load_slots")
	_assert_eq(String(menu.call("get_active_view")), "load", "MainMenu switches to Load Slots view")

	menu.call("show_settings")
	_assert_eq(String(menu.call("get_active_view")), "settings", "MainMenu switches to Settings view")
	_assert_true(menu.get_node_or_null("MenuCard/Margin/SettingsView/MasterRow/MasterSlider") != null, "Settings has MasterSlider")
	_assert_true(menu.get_node_or_null("MenuCard/Margin/SettingsView/BgmRow/BgmSlider") != null, "Settings has BgmSlider")
	_assert_true(menu.get_node_or_null("MenuCard/Margin/SettingsView/SfxRow/SfxSlider") != null, "Settings has SfxSlider")
	_assert_true(menu.get_node_or_null("MenuCard/Margin/SettingsView/ToggleRow/CheckMute") != null, "Settings has Mute toggle")
	_assert_true(menu.get_node_or_null("MenuCard/Margin/SettingsView/ToggleRow/CheckFullscreen") != null, "Settings has Fullscreen toggle")
	menu.call("show_root")
	var menu_card: Control = menu.get_node_or_null("MenuCard") as Control
	_assert_true(menu_card != null and is_equal_approx(menu_card.offset_left, -menu_card.offset_right), "MenuCard stays horizontally centered after shrinking back from Settings")

	menu.queue_free()
	SaveManager.save_dir = prev_dir
	await get_tree().process_frame

func _test_audio_settings_persistence() -> void:
	_reset_all()
	var prev_path: String = AudioManager.settings_path
	AudioManager.settings_path = TEST_SETTINGS_PATH

	AudioManager.set_master_volume(0.6)
	AudioManager.set_bgm_volume(0.4)
	AudioManager.set_sfx_volume(0.5)
	AudioManager.set_muted(true)

	# Reset in-memory values, then reload from ConfigFile.
	AudioManager.set_master_volume(1.0, false)
	AudioManager.set_bgm_volume(1.0, false)
	AudioManager.set_sfx_volume(1.0, false)
	AudioManager.set_muted(false, false)

	var loaded: bool = AudioManager.load_settings()
	_assert_true(loaded, "AudioManager loads persisted settings file")
	_assert_true(is_equal_approx(AudioManager.get_master_volume(), 0.6), "Master volume persisted cleanly")
	_assert_true(is_equal_approx(AudioManager.get_bgm_volume(), 0.4), "BGM volume persisted cleanly")
	_assert_true(is_equal_approx(AudioManager.get_sfx_volume(), 0.5), "SFX volume persisted cleanly")
	_assert_true(AudioManager.is_muted(), "Mute state persisted cleanly")

	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	AudioManager.settings_path = prev_path
	AudioManager.load_settings()

func _test_pause_menu_lifecycle() -> void:
	_reset_all()
	_assert_true(PauseMenu != null, "PauseMenu autoload is registered")
	if PauseMenu == null:
		return

	PauseMenu.open_pause()
	_assert_true(PauseMenu.is_open(), "PauseMenu opens cleanly")
	_assert_true(get_tree().paused, "PauseMenu pauses SceneTree when open")
	_assert_true(GameState.menu_active, "PauseMenu sets GameState.menu_active")
	_assert_eq(PauseMenu.get_active_view(), "main", "PauseMenu starts on main view")

	PauseMenu.show_slots_view("save")
	_assert_eq(PauseMenu.get_active_view(), "save", "PauseMenu switches to Save slots view")
	PauseMenu.show_slots_view("load")
	_assert_eq(PauseMenu.get_active_view(), "load", "PauseMenu switches to Load slots view")
	_assert_true(PauseMenu.get_node_or_null("Root/CenterCard/Margin/MainPauseView/BtnTutorial") == null, "PauseMenu removes BtnTutorial")
	_assert_true(PauseMenu.get_node_or_null("Root/CenterCard/Margin/TutorialView") == null, "PauseMenu removes TutorialView")

	PauseMenu.close_pause()
	_assert_true(not PauseMenu.is_open(), "PauseMenu closes cleanly")
	_assert_true(not get_tree().paused, "PauseMenu unpauses SceneTree on close")
	_assert_true(not GameState.menu_active, "PauseMenu restores GameState.menu_active on close")

func _test_credits_screen_sections() -> void:
	_reset_all()
	GameState.record_rewind_choice(false, "s3_chose_accept")
	GameState.record_rewind_choice(false, "s4_arrived_clean")
	GameState.record_rewind_choice(false, "s5_chose_accept")
	var credits: Control = CREDITS_SCENE.instantiate() as Control
	add_child(credits)
	await get_tree().process_frame
	Director.busy = false

	var keys: Array[String] = credits.call("get_section_keys")
	var expected_keys: Array[String] = [
		"CREDITS_SEC_CORE",
		"CREDITS_SEC_TECH",
		"CREDITS_SEC_ART",
		"CREDITS_SEC_AUDIO",
		"CREDITS_SEC_QA",
		"CREDITS_SEC_ASSETS",
		"CREDITS_SEC_THANKS",
	]
	_assert_eq(keys, expected_keys, "CreditsScreen contains all 7 requested credit categories")
	for k: String in expected_keys:
		_assert_true(tr(k) != k, "Credit section key '%s' is localized" % k)

	credits.call("skip_to_end")
	_assert_true(bool(credits.call("is_finished")), "CreditsScreen skip_to_end marks credits finished")
	var end_panel: Control = credits.get_node_or_null("EndButtonsPanel") as Control
	_assert_true(end_panel != null and end_panel.visible, "CreditsScreen reveals post-credits buttons")
	var tag_lbl: Label = credits.get_node_or_null("EndButtonsPanel/Margin/VBox/EndingTagLabel") as Label
	var end_title_lbl: Label = credits.get_node_or_null("EndButtonsPanel/Margin/VBox/EndingTitleLabel") as Label
	var summary_lbl: Label = credits.get_node_or_null("EndButtonsPanel/Margin/VBox/SummaryScroll/SummaryLabel") as Label
	_assert_true(tag_lbl != null and tag_lbl.text.contains("SECRET ENDING"), "CreditsScreen post-credits shows Secret Ending banner")
	_assert_true(end_title_lbl != null and end_title_lbl.text == "Tamat Rahasia — Detik yang Tak Pernah Diulang", "CreditsScreen post-credits shows unlocked Ending Title")
	_assert_true(summary_lbl != null and summary_lbl.text.contains("Dompet:") and summary_lbl.text.contains("Penjaga Detik"), "CreditsScreen post-credits displays gameplay summary & badges")

	credits.queue_free()
	await get_tree().process_frame

func _test_phone_menu_lifecycle() -> void:
	_reset_all()
	_assert_true(PhoneMenu != null, "PhoneMenu autoload is registered")
	if PhoneMenu == null:
		return

	GameState.set_money(100000)
	GameState.buy_shop_item("kopi_instan")
	GameState.buy_shop_item("roti_hangat")
	GameState.buy_shop_item("energi_mint")
	GameState.spend_energy(50)
	GameState.add_laura_bond(2)
	GameState.add_ibu_kos_bond(2)

	PhoneMenu.open_phone("bonds")
	_assert_true(PhoneMenu.is_open(), "PhoneMenu opens cleanly")
	_assert_true(GameState.menu_active, "PhoneMenu sets GameState.menu_active")
	_assert_eq(PhoneMenu.get_active_tab(), "bonds", "PhoneMenu opens on bonds tab")

	PhoneMenu.switch_tab("bag")
	_assert_eq(PhoneMenu.get_active_tab(), "bag", "PhoneMenu switches to bag tab")
	var drink_btn: Button = PhoneMenu.find_child("PhoneDrinkCoffeeBtn", true, false) as Button
	_assert_true(drink_btn != null and not drink_btn.disabled, "PhoneMenu shows enabled PhoneDrinkCoffeeBtn when carrying Kopi Instan")
	if drink_btn != null:
		drink_btn.pressed.emit()
	_assert_true(GameState.has_buff("kopi_instan"), "Clicking PhoneDrinkCoffeeBtn consumes Kopi Instan and activates buff")

	var roti_btn: Button = PhoneMenu.find_child("PhoneEatRotiBtn", true, false) as Button
	_assert_true(roti_btn != null and not roti_btn.disabled, "PhoneMenu shows enabled PhoneEatRotiBtn when carrying Roti & Susu Hangat")
	var e_before_roti: int = GameState.get_energy()
	if roti_btn != null:
		roti_btn.pressed.emit()
	_assert_true(GameState.get_energy() > e_before_roti, "Clicking PhoneEatRotiBtn restores energy")

	var mint_btn: Button = PhoneMenu.find_child("PhoneUseMintBtn", true, false) as Button
	_assert_true(mint_btn != null and not mint_btn.disabled, "PhoneMenu shows enabled PhoneUseMintBtn when carrying Permen Mint Fokus")
	if mint_btn != null:
		mint_btn.pressed.emit()
	_assert_true(GameState.has_buff("fokus_tajam"), "Clicking PhoneUseMintBtn activates fokus_tajam buff")

	PhoneMenu.switch_tab("messages")
	_assert_eq(PhoneMenu.get_active_tab(), "messages", "PhoneMenu switches to messages tab")

	PhoneMenu.close_phone()
	_assert_true(not PhoneMenu.is_open(), "PhoneMenu closes cleanly")
	_assert_true(not GameState.menu_active, "PhoneMenu restores GameState.menu_active on close")
	_reset_all()
