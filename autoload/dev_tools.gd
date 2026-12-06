# DevTools autoload: global [P] popup overlay for Stage Selector, Quest Selector, and Skill Unlocks.
extends CanvasLayer

const FONT_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const FONT_REG: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")

const SKILL_ORDER: Array[String] = ["run", "dash", "hyper_focus"]

const STAGE_PRESETS: Array[Dictionary] = [
	{"id": "prolog_start", "label": "Prolog - Kos (Start)", "scene": "res://node_2d.tscn", "spawn": "", "stage": 0, "phase": 0},
	{"id": "prolog_past", "label": "Prolog - Past Wakeup", "scene": "res://node_2d.tscn", "spawn": "BedWakeSpawn", "stage": 0, "phase": 1},
	{"id": "stage1_1", "label": "Stage 1-1 - Park (Copet)", "scene": "res://levels/stage_1/park_scene.tscn", "spawn": "BenchSpot", "stage": 1, "phase": 1},
	{"id": "stage1_2", "label": "Stage 1-2 - Kos (Ibu Kos)", "scene": "res://node_2d.tscn", "spawn": "SpawnFromStreet", "stage": 1, "phase": 2},
	{"id": "stage1_3", "label": "Stage 1-3 - Street Chase 1", "scene": "res://levels/stage_1/street_scene.tscn", "spawn": "SpawnFromPark", "stage": 1, "phase": 3},
	{"id": "stage1_5", "label": "Stage 1-5 - Street Chase 2", "scene": "res://levels/stage_1/street_scene.tscn", "spawn": "SpawnFromPark", "stage": 1, "phase": 5},
	{"id": "stage1_6", "label": "Stage 1-6 - Kos Night Shop", "scene": "res://node_2d.tscn", "spawn": "BedWakeSpawn", "stage": 1, "phase": 6},
	{"id": "stage2_1", "label": "Stage 2-1 - Street Scream", "scene": "res://levels/stage_1/street_scene.tscn", "spawn": "SpawnFromMinimarket", "stage": 2, "phase": 1},
	{"id": "stage2_2", "label": "Stage 2-2 - Alley (Lose)", "scene": "res://levels/stage_2/stage2_alley_scene.tscn", "spawn": "SpawnLeft", "stage": 2, "phase": 2},
	{"id": "stage2_3", "label": "Stage 2-3 - Kos Prep", "scene": "res://node_2d.tscn", "spawn": "SpawnFromStreet", "stage": 2, "phase": 3},
	{"id": "stage2_4", "label": "Stage 2-4 - Alley Combat", "scene": "res://levels/stage_2/stage2_alley_scene.tscn", "spawn": "SpawnLeft", "stage": 2, "phase": 4},
	{"id": "stage2_5", "label": "Stage 2-5 - Kos Rest", "scene": "res://node_2d.tscn", "spawn": "SpawnFromStreet", "stage": 2, "phase": 5},
	{"id": "stage3_1", "label": "Stage 3-1 - Kos Morning", "scene": "res://node_2d.tscn", "spawn": "BedWakeSpawn", "stage": 3, "phase": 1},
	{"id": "stage3_2", "label": "Stage 3-2 - Office Loop 1 (Task)", "scene": "res://levels/stage_3/stage3_office_scene.tscn", "spawn": "SpawnEntry", "stage": 3, "phase": 2},
	{"id": "stage3_3", "label": "Stage 3-3 - Office Loop 2 (Dimas)", "scene": "res://levels/stage_3/stage3_office_scene.tscn", "spawn": "SpawnEntry", "stage": 3, "phase": 3},
	{"id": "stage3_4", "label": "Stage 3-4 - Office Loop 3 (Bonus)", "scene": "res://levels/stage_3/stage3_office_scene.tscn", "spawn": "SpawnEntry", "stage": 3, "phase": 4, "loop": 0},
	{"id": "stage3_4a", "label": "Stage 3-4A - Loop 4 (No SlowMo)", "scene": "res://levels/stage_3/stage3_office_scene.tscn", "spawn": "SpawnEntry", "stage": 3, "phase": 4, "loop": 4},
	{"id": "stage3_4b", "label": "Stage 3-4B - Loop 4 (SlowMo)", "scene": "res://levels/stage_3/stage3_office_scene.tscn", "spawn": "SpawnEntry", "stage": 3, "phase": 4, "loop": 5},
	{"id": "stage3_4c", "label": "Stage 3-4C - Loop 5 (Enough)", "scene": "res://levels/stage_3/stage3_office_scene.tscn", "spawn": "SpawnEntry", "stage": 3, "phase": 4, "loop": 6},
	{"id": "stage3_5", "label": "Stage 3-5 - Street -> Park", "scene": "res://levels/stage_1/street_scene.tscn", "spawn": "SpawnFromOffice", "stage": 3, "phase": 5},
	{"id": "stage4_1", "label": "Stage 4-1 - Park (Meet Laura)", "scene": "res://levels/stage_1/park_scene.tscn", "spawn": "SpawnFromStreet", "stage": 4, "phase": 1},
	{"id": "stage4_2", "label": "Stage 4-2 - Kos Prep Loops (C1)", "scene": "res://node_2d.tscn", "spawn": "BedWakeSpawn", "stage": 4, "phase": 2, "loop": 1},
	{"id": "stage4_2b", "label": "Stage 4-2B - Cycle 3 (Fall/Stain)", "scene": "res://node_2d.tscn", "spawn": "BedWakeSpawn", "stage": 4, "phase": 2, "loop": 3},
	{"id": "stage4_3", "label": "Stage 4-3 - Cafe Date (Imperfect)", "scene": "res://levels/stage_4/stage4_cafe_scene.tscn", "spawn": "SpawnDoor", "stage": 4, "phase": 3, "loop": 1},
	{"id": "stage5_1", "label": "Stage 5-1 - Biggest Storm", "scene": "res://levels/stage_5/stage5_storm_scene.tscn", "spawn": "SpawnEntry", "stage": 5, "phase": 1, "loop": 1},
	{"id": "stage5_1b", "label": "Stage 5-1B - Storm Calm", "scene": "res://levels/stage_5/stage5_storm_scene.tscn", "spawn": "SpawnEntry", "stage": 5, "phase": 1, "loop": 3},
	{"id": "stage5_2", "label": "Stage 5-2 - Home Rest & Text", "scene": "res://node_2d.tscn", "spawn": "SpawnFromStreet", "stage": 5, "phase": 2},
	{"id": "stage5_3", "label": "Stage 5-3 - Rush to Cafe (E2)", "scene": "res://levels/stage_1/street_scene.tscn", "spawn": "SpawnFromBedroom", "stage": 5, "phase": 3},
	{"id": "stage5_4", "label": "Stage 5-4 - Cafe Ending (E3/E4)", "scene": "res://levels/stage_4/stage4_cafe_scene.tscn", "spawn": "SpawnDoor", "stage": 5, "phase": 4},
	{"id": "beta_street_hub", "label": "BETA - Street Hub (Shop/Kasir/Barista)", "scene": "res://levels/stage_1/street_scene.tscn", "spawn": "SpawnFromBedroom", "stage": -1, "phase": 0},
	{"id": "beta_park_patrol", "label": "BETA - Park Patrol (Cari Copet)", "scene": "res://levels/stage_1/park_scene.tscn", "spawn": "SpawnFromStreet", "stage": -2, "phase": 0},
	{"id": "beta_alley_tactical", "label": "BETA - Alley (Koin Stealth + Perban)", "scene": "res://levels/stage_2/stage2_alley_scene.tscn", "spawn": "SpawnLeft", "stage": 2, "phase": 4},
	{"id": "beta_cafe_gift", "label": "BETA - Cafe Date (Gift + Cash)", "scene": "res://levels/stage_4/stage4_cafe_scene.tscn", "spawn": "SpawnDoor", "stage": 4, "phase": 3},
	{"id": "beta_stage1_shop", "label": "BETA - Stage 1-6 Minimarket Reserve (Rp 30k)", "scene": "res://levels/stage_1/street_scene.tscn", "spawn": "SpawnFromBedroom", "stage": 1, "phase": 6},
]

var _root: Control = null
var _quest_dropdown: OptionButton = null
var _status_label: Label = null
var _dev_mode_btn: Button = null
var _skill_buttons: Dictionary = {}
var _quest_ids_order: Array[String] = []

var _is_open: bool = false
var _prev_menu_active: bool = false
var _btn_style_normal: StyleBoxFlat = null
var _btn_style_hover: StyleBoxFlat = null
var _btn_style_on: StyleBoxFlat = null

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root.hide()

	if GameState != null:
		GameState.skill_unlocked.connect(_on_state_refreshed)
		GameState.skill_locked.connect(_on_state_refreshed)
		GameState.dev_mode_changed.connect(_on_dev_mode_changed)
	if QuestManager != null:
		QuestManager.quests_changed.connect(_on_quests_refreshed)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_dev_mode") and not event.is_echo():
		toggle_menu()
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		return
	if _is_open and event.is_action_pressed("pause") and not event.is_echo():
		close_menu()
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()

func is_menu_open() -> bool:
	return _is_open

func open_menu() -> void:
	if _is_open:
		_refresh_all()
		return
	_is_open = true
	_prev_menu_active = GameState.menu_active if GameState != null else false
	if GameState != null:
		GameState.menu_active = true
	_refresh_all()
	_root.show()

func close_menu() -> void:
	if not _is_open:
		return
	_is_open = false
	_root.hide()
	if GameState != null:
		GameState.menu_active = _prev_menu_active

func toggle_menu() -> void:
	if _is_open:
		close_menu()
	else:
		open_menu()

func get_stage_presets() -> Array[Dictionary]:
	return STAGE_PRESETS.duplicate(true)

func jump_to_stage(preset_id: String) -> bool:
	var preset: Dictionary = _find_preset(preset_id)
	if preset.is_empty():
		_set_status("Preset not found: " + preset_id)
		return false

	_is_open = false
	_prev_menu_active = false
	_root.hide()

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
	if GameState != null:
		GameState.menu_active = false
		GameState.minigame_active = false
	if Director != null:
		Director.busy = false

	_apply_stage_preset(preset)

	var scene_path: String = String(preset.get("scene", ""))
	var spawn_name: String = String(preset.get("spawn", ""))
	if Director != null and not scene_path.is_empty():
		Director.change_room(scene_path, spawn_name)
	return true

func select_quest(quest_id: String, clear_others: bool = false) -> bool:
	if QuestManager == null or quest_id.is_empty():
		return false
	var started: bool = QuestManager.force_start_quest(quest_id, clear_others)
	if started:
		_set_status("Quest active: " + quest_id)
	else:
		_set_status("Failed quest: " + quest_id)
	_refresh_quest_dropdown_selection()
	return started

func set_skill_unlocked(skill_id: String, unlocked: bool) -> void:
	if GameState == null or skill_id.is_empty():
		return
	if unlocked:
		GameState.unlock_skill(skill_id)
		if SkillManager != null:
			SkillManager.reset_cooldowns()
		_set_status("Unlocked skill: " + skill_id)
	else:
		GameState.lock_skill(skill_id)
		if SkillManager != null:
			SkillManager.reset_cooldowns()
		_set_status("Locked skill: " + skill_id)
	_refresh_skill_buttons()

func unlock_all_skills() -> void:
	for skill_id: String in _collect_all_skill_ids():
		if GameState != null:
			GameState.unlock_skill(skill_id)
	if SkillManager != null:
		SkillManager.reset_cooldowns()
	_set_status("All skills unlocked")
	_refresh_skill_buttons()

func lock_all_skills() -> void:
	var to_lock: Array[String] = _collect_all_skill_ids()
	if GameState != null:
		for existing_id: String in GameState.unlocked_skills.duplicate():
			if not to_lock.has(existing_id):
				to_lock.append(existing_id)
		for skill_id: String in to_lock:
			GameState.lock_skill(skill_id)
	if SkillManager != null:
		SkillManager.reset_skills()
	_set_status("All skills locked")
	_refresh_skill_buttons()

func _find_preset(preset_id: String) -> Dictionary:
	for preset: Dictionary in STAGE_PRESETS:
		if String(preset.get("id", "")) == preset_id:
			return preset
	return {}

func _apply_stage_preset(preset: Dictionary) -> void:
	var preset_id: String = String(preset.get("id", ""))
	var stage_num: int = int(preset.get("stage", 0))
	var phase_num: int = int(preset.get("phase", 0))
	if GameState == null:
		return

	if preset_id == "prolog_start":
		GameState.reset_run_state(true)
		if QuestManager != null:
			QuestManager.reset_all_quests()
		return

	if preset_id == "prolog_past":
		GameState.reset_run_state(false)
		if QuestManager != null:
			QuestManager.reset_all_quests()
		GameState.set_flag("in_past", true)
		GameState.set_flag("sleep_cutscene_done", true)
		GameState.set_flag("past_wakeup_done", false)
		GameState.set_flag("park_cutscene_done", true)
		GameState.set_flag("room_cleaned_done", true)
		GameState.set_flag("office_rejected_done", true)
		GameState.set_flag("street_cutscene_done", true)
		return

	if preset_id == "beta_street_hub":
		GameState.reset_run_state(true)
		if QuestManager != null:
			QuestManager.reset_all_quests()
		GameState.set_flag("beta_free_roam", true)
		GameState.unlock_skill("run")
		GameState.unlock_skill("dash")
		GameState.unlock_skill("hyper_focus")
		GameState.set_money(150000)
		return

	if preset_id == "beta_park_patrol":
		GameState.reset_run_state(true)
		if QuestManager != null:
			QuestManager.reset_all_quests()
		GameState.set_flag("beta_free_roam", true)
		GameState.unlock_skill("run")
		GameState.unlock_skill("dash")
		GameState.unlock_skill("hyper_focus")
		return

	if preset_id == "beta_alley_tactical":
		GameState.start_stage_2(4, false)
		GameState.unlock_skill("hyper_focus")
		GameState.add_item("koin_pancing", 2)
		GameState.add_item("perban_tangan", 1)
		GameState.add_item("kopi_instan", 1)
		return

	if preset_id == "beta_cafe_gift":
		GameState.start_stage_4(3)
		GameState.set_money(120000)
		GameState.add_item("hadiah_laura", 1)
		return

	if preset_id == "beta_stage1_shop":
		GameState.start_stage_1(6)
		GameState.set_money(30000)
		return

	if stage_num == 1:
		GameState.start_stage_1(phase_num)
	elif stage_num == 2:
		GameState.start_stage_2(phase_num)
	elif stage_num == 3:
		var loop_num: int = int(preset.get("loop", 0))
		GameState.start_stage_3(phase_num, loop_num)
	elif stage_num == 4:
		var loop_num_4: int = int(preset.get("loop", 0))
		GameState.start_stage_4(phase_num, loop_num_4)
	elif stage_num == 5:
		var storm_num_5: int = int(preset.get("loop", 0))
		GameState.start_stage_5(phase_num, storm_num_5)

func _collect_all_skill_ids() -> Array[String]:
	var ids: Array[String] = []
	for sid: String in SKILL_ORDER:
		ids.append(sid)
	if SkillManager != null:
		for sid: String in SkillManager.get_all_skill_ids():
			if not ids.has(sid):
				ids.append(sid)
	return ids

func _is_skill_explicitly_unlocked(skill_id: String) -> bool:
	if GameState == null:
		return false
	if skill_id == "run":
		return GameState.has_skill("run") or bool(GameState.get_flag("run_unlocked", false))
	return GameState.has_skill(skill_id)

func _get_skill_display_label(skill_id: String) -> String:
	match skill_id:
		"run":
			return "Run [Shift]"
		"dash":
			return "Dash [R] / Atk [Space]"
		"hyper_focus":
			return "Hyper-Focus [Q]"
		_:
			return skill_id.capitalize()

func _build_ui() -> void:
	_btn_style_normal = _make_flat_box(Color(0.16, 0.18, 0.27, 0.96), Color(0.36, 0.41, 0.56, 0.9), 1, 2, 6, 3)
	_btn_style_hover = _make_flat_box(Color(0.24, 0.28, 0.42, 1.0), Color(0.92, 0.78, 0.42, 0.95), 1, 2, 6, 3)
	_btn_style_on = _make_flat_box(Color(0.14, 0.34, 0.25, 0.98), Color(0.45, 0.88, 0.58, 0.95), 1, 2, 6, 3)

	_root = Control.new()
	_root.name = "DevToolsRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.04, 0.08, 0.62)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(backdrop)

	var panel: PanelContainer = PanelContainer.new()
	panel.name = "DevPanel"
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -256.0
	panel.offset_top = -134.0
	panel.offset_right = 256.0
	panel.offset_bottom = 134.0
	panel.add_theme_stylebox_override("panel", _make_flat_box(Color(0.10, 0.11, 0.17, 0.97), Color(0.92, 0.78, 0.42, 0.92), 2, 4, 10, 8))
	_root.add_child(panel)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 6)
	panel.add_child(main_vbox)

	# Header bar
	var header: HBoxContainer = HBoxContainer.new()
	main_vbox.add_child(header)

	var title_lbl: Label = _make_label("DEV TOOL [P]", FONT_BOLD, 10, Color(1.0, 0.88, 0.48, 1.0))
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_lbl)

	var money_btn: Button = _make_button("+Rp 100k", 7, Color(0.75, 1.0, 0.72, 1.0))
	money_btn.pressed.connect(func() -> void:
		if GameState != null:
			GameState.add_money(100000, "devtools")
			_set_status("Wallet: " + GameState.format_rupiah(GameState.get_money()))
	)
	header.add_child(money_btn)

	var close_btn: Button = _make_button("[X]", 7, Color(0.98, 0.72, 0.72, 1.0))
	close_btn.pressed.connect(close_menu)
	header.add_child(close_btn)

	# 2-column content area
	var columns: HBoxContainer = HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 10)
	main_vbox.add_child(columns)

	# Left column: Stage Selector
	var stage_col: VBoxContainer = VBoxContainer.new()
	stage_col.custom_minimum_size = Vector2(236.0, 0.0)
	stage_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_col.add_theme_constant_override("separation", 4)
	columns.add_child(stage_col)

	stage_col.add_child(_make_label("STAGE SELECTOR", FONT_BOLD, 8, Color(0.75, 0.88, 1.0, 1.0)))

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stage_col.add_child(scroll)

	var stage_list: VBoxContainer = VBoxContainer.new()
	stage_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_list.add_theme_constant_override("separation", 3)
	scroll.add_child(stage_list)

	for preset: Dictionary in STAGE_PRESETS:
		var preset_id: String = String(preset.get("id", ""))
		var btn: Button = _make_button(String(preset.get("label", preset_id)), 7)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.pressed.connect(jump_to_stage.bind(preset_id))
		stage_list.add_child(btn)

	# Right column: Quest Selector + Skill Unlocks
	var right_col: VBoxContainer = VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(244.0, 0.0)
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 5)
	columns.add_child(right_col)

	right_col.add_child(_make_label("QUEST SELECTOR", FONT_BOLD, 8, Color(0.75, 0.88, 1.0, 1.0)))

	_quest_dropdown = OptionButton.new()
	_quest_dropdown.name = "QuestDropdown"
	_quest_dropdown.focus_mode = Control.FOCUS_NONE
	_quest_dropdown.clip_text = true
	_quest_dropdown.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_quest_dropdown.custom_minimum_size = Vector2(236.0, 18.0)
	_quest_dropdown.add_theme_font_override("font", FONT_REG)
	_quest_dropdown.add_theme_font_size_override("font_size", 7)
	_quest_dropdown.add_theme_stylebox_override("normal", _btn_style_normal)
	_quest_dropdown.add_theme_stylebox_override("hover", _btn_style_hover)
	_quest_dropdown.add_theme_stylebox_override("pressed", _btn_style_hover)
	var popup: PopupMenu = _quest_dropdown.get_popup()
	popup.max_size = Vector2i(260, 150)
	popup.add_theme_font_override("font", FONT_REG)
	popup.add_theme_font_size_override("font_size", 7)
	right_col.add_child(_quest_dropdown)

	var quest_btns: HBoxContainer = HBoxContainer.new()
	quest_btns.add_theme_constant_override("separation", 4)
	right_col.add_child(quest_btns)

	var start_q_btn: Button = _make_button("Start", 7)
	start_q_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_q_btn.pressed.connect(_on_start_selected_quest.bind(false))
	quest_btns.add_child(start_q_btn)

	var solo_q_btn: Button = _make_button("Set Only", 7)
	solo_q_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	solo_q_btn.pressed.connect(_on_start_selected_quest.bind(true))
	quest_btns.add_child(solo_q_btn)

	var clear_q_btn: Button = _make_button("Clear", 7, Color(1.0, 0.78, 0.72, 1.0))
	clear_q_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear_q_btn.pressed.connect(_on_clear_all_quests)
	quest_btns.add_child(clear_q_btn)

	right_col.add_child(_make_label("UNLOCK SKILLS", FONT_BOLD, 8, Color(0.75, 0.88, 1.0, 1.0)))

	for skill_id: String in _collect_all_skill_ids():
		var sk_btn: Button = _make_button(_get_skill_display_label(skill_id), 7)
		sk_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sk_btn.pressed.connect(_on_skill_button_pressed.bind(skill_id))
		right_col.add_child(sk_btn)
		_skill_buttons[skill_id] = sk_btn

	var skill_actions: HBoxContainer = HBoxContainer.new()
	skill_actions.add_theme_constant_override("separation", 4)
	right_col.add_child(skill_actions)

	var unlock_all_btn: Button = _make_button("Unlock All", 7, Color(0.72, 1.0, 0.78, 1.0))
	unlock_all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unlock_all_btn.pressed.connect(unlock_all_skills)
	skill_actions.add_child(unlock_all_btn)

	var lock_all_btn: Button = _make_button("Lock All", 7, Color(1.0, 0.78, 0.72, 1.0))
	lock_all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lock_all_btn.pressed.connect(lock_all_skills)
	skill_actions.add_child(lock_all_btn)

	_dev_mode_btn = _make_button("Dev Mode: OFF", 7)
	_dev_mode_btn.pressed.connect(_on_toggle_dev_mode_pressed)
	right_col.add_child(_dev_mode_btn)

	# Footer status line
	var footer: HBoxContainer = HBoxContainer.new()
	main_vbox.add_child(footer)

	_status_label = _make_label("Ready.", FONT_REG, 7, Color(0.84, 0.88, 0.94, 1.0))
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.clip_text = true
	footer.add_child(_status_label)

	var close_hint: Label = _make_label("[P] / [Esc] Close", FONT_REG, 7, Color(0.68, 0.74, 0.84, 1.0))
	footer.add_child(close_hint)

	_populate_quest_dropdown()
	_refresh_skill_buttons()

func _refresh_all() -> void:
	if _quest_dropdown != null and QuestManager != null and _quest_dropdown.item_count != QuestManager.get_catalog_ids().size():
		_populate_quest_dropdown()
	_refresh_quest_dropdown_selection()
	_refresh_skill_buttons()

func _populate_quest_dropdown() -> void:
	if _quest_dropdown == null or QuestManager == null:
		return
	_quest_dropdown.clear()
	_quest_ids_order = QuestManager.get_catalog_ids()
	for idx: int in range(_quest_ids_order.size()):
		var qid: String = _quest_ids_order[idx]
		var qdata: QuestData = QuestManager.get_quest_data(qid)
		var qtitle: String = GameState.translate_key(qdata.title_key, qid) if (qdata != null and GameState != null) else qid
		_quest_dropdown.add_item("%s (%s)" % [qid, qtitle], idx)

func _refresh_quest_dropdown_selection() -> void:
	if _quest_dropdown == null or _quest_ids_order.is_empty() or QuestManager == null:
		return
	var focused: QuestProgress = QuestManager.get_focused_quest()
	if focused != null and focused.quest != null:
		var idx: int = _quest_ids_order.find(focused.quest.id)
		if idx >= 0:
			_quest_dropdown.select(idx)

func _refresh_skill_buttons() -> void:
	for skill_var: Variant in _skill_buttons.keys():
		var skill_id: String = String(skill_var)
		var btn: Button = _skill_buttons[skill_id] as Button
		if btn == null:
			continue
		var explicit_on: bool = _is_skill_explicitly_unlocked(skill_id)
		var dev_on: bool = GameState != null and GameState.is_dev_mode()
		var state_tag: String = "[ON]" if explicit_on else ("[DEV]" if dev_on else "[OFF]")
		btn.text = "%s %s" % [_get_skill_display_label(skill_id), state_tag]
		btn.add_theme_stylebox_override("normal", _btn_style_on if explicit_on else _btn_style_normal)
		btn.add_theme_color_override("font_color", Color(0.75, 1.0, 0.82, 1.0) if explicit_on else Color(0.92, 0.94, 0.98, 1.0))

	if _dev_mode_btn != null:
		var dev_on: bool = GameState != null and GameState.is_dev_mode()
		_dev_mode_btn.text = "Dev Mode (All Free): ON" if dev_on else "Dev Mode (All Free): OFF"
		_dev_mode_btn.add_theme_stylebox_override("normal", _btn_style_on if dev_on else _btn_style_normal)
		_dev_mode_btn.add_theme_color_override("font_color", Color(0.75, 1.0, 0.82, 1.0) if dev_on else Color(0.92, 0.94, 0.98, 1.0))

func _on_start_selected_quest(clear_others: bool) -> void:
	if _quest_dropdown == null or _quest_ids_order.is_empty():
		return
	var sel: int = _quest_dropdown.selected
	if sel < 0 or sel >= _quest_ids_order.size():
		return
	select_quest(_quest_ids_order[sel], clear_others)

func _on_clear_all_quests() -> void:
	if QuestManager != null:
		QuestManager.reset_all_quests()
	_set_status("All quests cleared")

func _on_skill_button_pressed(skill_id: String) -> void:
	set_skill_unlocked(skill_id, not _is_skill_explicitly_unlocked(skill_id))

func _on_toggle_dev_mode_pressed() -> void:
	if GameState == null:
		return
	var enabled: bool = GameState.toggle_dev_mode()
	_set_status("Dev Mode: ON" if enabled else "Dev Mode: OFF")
	_refresh_skill_buttons()

func _on_state_refreshed(_arg: String) -> void:
	if _is_open:
		_refresh_skill_buttons()

func _on_dev_mode_changed(_enabled: bool) -> void:
	if _is_open:
		_refresh_skill_buttons()

func _on_quests_refreshed() -> void:
	if _is_open:
		_refresh_quest_dropdown_selection()

func _set_status(msg: String) -> void:
	if _status_label != null:
		_status_label.text = msg

func _make_label(text_str: String, font_file: FontFile, font_sz: int, col: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text_str
	lbl.add_theme_font_override("font", font_file)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	return lbl

func _make_button(text_str: String, font_sz: int, col: Color = Color(0.92, 0.94, 0.98, 1.0)) -> Button:
	var btn: Button = Button.new()
	btn.text = text_str
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", FONT_REG)
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.72, 1.0))
	btn.add_theme_stylebox_override("normal", _btn_style_normal)
	btn.add_theme_stylebox_override("hover", _btn_style_hover)
	btn.add_theme_stylebox_override("pressed", _btn_style_hover)
	return btn

func _make_flat_box(bg: Color, border: Color, border_w: int, corner_r: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(corner_r)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb
