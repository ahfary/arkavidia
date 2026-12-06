# MainMenu: title screen with Start (New Game / Load Game), Settings (Audio & Display), and Exit Game.
extends Control

@onready var title_label: Label = $TitleBlock/TitleLabel
@onready var subtitle_label: Label = $TitleBlock/SubtitleLabel
@onready var butterfly: AnimatedSprite2D = $FloatingButterfly
@onready var menu_card: PanelContainer = $MenuCard
@onready var mc_sprite: AnimatedSprite2D = $McSprite
@onready var laura_sprite: AnimatedSprite2D = $LauraSprite

@onready var root_buttons: VBoxContainer = $MenuCard/Margin/RootButtons
@onready var btn_start: Button = $MenuCard/Margin/RootButtons/BtnStart
@onready var btn_settings: Button = $MenuCard/Margin/RootButtons/BtnSettings
@onready var btn_exit: Button = $MenuCard/Margin/RootButtons/BtnExit

@onready var start_submenu: VBoxContainer = $MenuCard/Margin/StartSubmenu
@onready var start_header: Label = $MenuCard/Margin/StartSubmenu/StartHeader
@onready var btn_new_game: Button = $MenuCard/Margin/StartSubmenu/BtnNewGame
@onready var btn_load_game: Button = $MenuCard/Margin/StartSubmenu/BtnLoadGame
@onready var btn_free_roam: Button = get_node_or_null("MenuCard/Margin/StartSubmenu/BtnFreeRoam") as Button
@onready var start_status: Label = $MenuCard/Margin/StartSubmenu/StartStatus
@onready var btn_start_back: Button = $MenuCard/Margin/StartSubmenu/BtnStartBack

@onready var load_slots_view: VBoxContainer = $MenuCard/Margin/LoadSlotsView
@onready var load_header: Label = $MenuCard/Margin/LoadSlotsView/LoadHeader
@onready var slots_list: VBoxContainer = $MenuCard/Margin/LoadSlotsView/SlotsList
@onready var load_status: Label = $MenuCard/Margin/LoadSlotsView/LoadStatus
@onready var btn_load_back: Button = $MenuCard/Margin/LoadSlotsView/BtnLoadBack

@onready var settings_view: VBoxContainer = $MenuCard/Margin/SettingsView
@onready var settings_header: Label = $MenuCard/Margin/SettingsView/SettingsHeader
@onready var master_label: Label = $MenuCard/Margin/SettingsView/MasterRow/MasterLabel
@onready var master_slider: HSlider = $MenuCard/Margin/SettingsView/MasterRow/MasterSlider
@onready var master_value: Label = $MenuCard/Margin/SettingsView/MasterRow/MasterValue
@onready var bgm_label: Label = $MenuCard/Margin/SettingsView/BgmRow/BgmLabel
@onready var bgm_slider: HSlider = $MenuCard/Margin/SettingsView/BgmRow/BgmSlider
@onready var bgm_value: Label = $MenuCard/Margin/SettingsView/BgmRow/BgmValue
@onready var sfx_label: Label = $MenuCard/Margin/SettingsView/SfxRow/SfxLabel
@onready var sfx_slider: HSlider = $MenuCard/Margin/SettingsView/SfxRow/SfxSlider
@onready var sfx_value: Label = $MenuCard/Margin/SettingsView/SfxRow/SfxValue
@onready var btn_test_sfx: Button = $MenuCard/Margin/SettingsView/SfxRow/BtnTestSfx
@onready var check_mute: CheckButton = $MenuCard/Margin/SettingsView/ToggleRow/CheckMute
@onready var check_fullscreen: CheckButton = $MenuCard/Margin/SettingsView/ToggleRow/CheckFullscreen
@onready var btn_reset_settings: Button = $MenuCard/Margin/SettingsView/SettingsActions/BtnResetSettings
@onready var btn_settings_back: Button = $MenuCard/Margin/SettingsView/SettingsActions/BtnSettingsBack

var _active_view: String = "root"
var _syncing_settings: bool = false
var _butterfly_t: float = 0.0
var _butterfly_base_y: float = 54.0

func _ready() -> void:
	get_tree().paused = false
	if DialogueManager != null:
		DialogueManager.close_dialogue()
	GameState.menu_active = false
	GameState.minigame_active = false

	menu_card.add_theme_stylebox_override("panel", MenuStyles.make_parchment_panel_style())
	_apply_localized_texts()
	_style_controls()
	_connect_signals()
	_sync_settings_ui()

	if butterfly != null:
		_butterfly_base_y = butterfly.position.y
		butterfly.play(&"fly")

	mc_sprite.play(&"idle")
	var ending_seen: bool = SaveManager.has_seen_ending()
	laura_sprite.visible = ending_seen
	if ending_seen:
		laura_sprite.play(&"idle")

	show_root()
	await Director.fade_in()
	Director.busy = false

func _process(delta: float) -> void:
	if butterfly != null:
		_butterfly_t += delta
		butterfly.position.y = _butterfly_base_y + sin(_butterfly_t * 2.2) * 4.0

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		if _active_view == "load":
			get_viewport().set_input_as_handled()
			show_start_submenu()
		elif _active_view == "start" or _active_view == "settings":
			get_viewport().set_input_as_handled()
			show_root()

func get_active_view() -> String:
	return _active_view

func show_root() -> void:
	_active_view = "root"
	root_buttons.show()
	start_submenu.hide()
	load_slots_view.hide()
	settings_view.hide()
	_layout_card(Vector2(210.0, 120.0), 148.0)

func show_start_submenu() -> void:
	if _active_view != "start":
		_play_ui_click()
	_active_view = "start"
	root_buttons.hide()
	start_submenu.show()
	load_slots_view.hide()
	settings_view.hide()
	_refresh_start_submenu()
	_layout_card(Vector2(236.0, 168.0), 132.0)

func show_load_slots() -> void:
	if _active_view != "load":
		_play_ui_click()
	_active_view = "load"
	root_buttons.hide()
	start_submenu.hide()
	load_slots_view.show()
	settings_view.hide()
	load_status.text = ""
	_populate_load_slots()
	_layout_card(Vector2(370.0, 186.0), 108.0)

func show_settings() -> void:
	if _active_view != "settings":
		_play_ui_click()
	_active_view = "settings"
	root_buttons.hide()
	start_submenu.hide()
	load_slots_view.hide()
	settings_view.show()
	_sync_settings_ui()
	_layout_card(Vector2(416.0, 206.0), 96.0)

func _apply_localized_texts() -> void:
	title_label.text = GameState.translate_key("UI_GAME_TITLE", "SECOND CHANCE")
	subtitle_label.text = GameState.translate_key("UI_GAME_SUBTITLE", "Kesempatan Kedua")
	btn_start.text = GameState.translate_key("UI_MENU_START", "Mulai")
	btn_settings.text = GameState.translate_key("UI_MENU_SETTINGS", "Pengaturan")
	btn_exit.text = GameState.translate_key("UI_MENU_EXIT", "Keluar Game")

	start_header.text = GameState.translate_key("UI_MENU_START_TITLE", "Pilih Mode Permainan")
	btn_new_game.text = GameState.translate_key("UI_MENU_NEW_GAME", "Permainan Baru")
	btn_load_game.text = GameState.translate_key("UI_MENU_LOAD_GAME", "Muat Permainan")
	if btn_free_roam != null:
		btn_free_roam.text = GameState.translate_key("UI_MENU_FREE_ROAM", "Jelajah Bebas")
	btn_start_back.text = GameState.translate_key("UI_MENU_BACK", "Kembali")

	load_header.text = GameState.translate_key("UI_LOAD_TITLE", "Muat Permainan")
	btn_load_back.text = GameState.translate_key("UI_MENU_BACK", "Kembali")

	settings_header.text = GameState.translate_key("UI_SETTINGS_TITLE", "Pengaturan Audio & Layar")
	master_label.text = GameState.translate_key("UI_SETTINGS_MASTER", "Volume Utama")
	bgm_label.text = GameState.translate_key("UI_SETTINGS_BGM", "Volume Musik (BGM)")
	sfx_label.text = GameState.translate_key("UI_SETTINGS_SFX", "Efek Suara (SFX)")
	btn_test_sfx.text = GameState.translate_key("UI_SETTINGS_TEST_SFX", "Tes")
	check_mute.text = GameState.translate_key("UI_SETTINGS_MUTE", "Senyapkan Semua Audio")
	check_fullscreen.text = GameState.translate_key("UI_SETTINGS_FULLSCREEN", "Layar Penuh")
	btn_reset_settings.text = GameState.translate_key("UI_SETTINGS_RESET", "Reset Default")
	btn_settings_back.text = GameState.translate_key("UI_MENU_BACK", "Kembali")

func _style_controls() -> void:
	for b: Button in [
		btn_start, btn_settings, btn_exit,
		btn_new_game, btn_load_game, btn_start_back,
		btn_load_back, btn_reset_settings, btn_settings_back,
	]:
		MenuStyles.style_menu_button(b, 8)
	if btn_free_roam != null:
		MenuStyles.style_menu_button(btn_free_roam, 8)
	MenuStyles.style_menu_button(btn_test_sfx, 7)

	for lbl: Label in [start_header, load_header, settings_header]:
		lbl.add_theme_color_override("font_color", MenuStyles.INK_ACCENT)
	for lbl: Label in [start_status, load_status]:
		lbl.add_theme_color_override("font_color", MenuStyles.INK_MUTED)
	for lbl: Label in [master_label, bgm_label, sfx_label, master_value, bgm_value, sfx_value]:
		lbl.add_theme_color_override("font_color", MenuStyles.INK_DARK)

	for sl: HSlider in [master_slider, bgm_slider, sfx_slider]:
		MenuStyles.style_slider(sl)
	MenuStyles.style_check_button(check_mute, 7)
	MenuStyles.style_check_button(check_fullscreen, 7)

func _connect_signals() -> void:
	btn_start.pressed.connect(show_start_submenu)
	btn_settings.pressed.connect(show_settings)
	btn_exit.pressed.connect(_on_exit_pressed)

	btn_new_game.pressed.connect(_on_new_game_pressed)
	btn_load_game.pressed.connect(show_load_slots)
	if btn_free_roam != null:
		btn_free_roam.pressed.connect(_on_free_roam_pressed)
	btn_start_back.pressed.connect(func() -> void:
		_play_ui_click()
		show_root()
	)

	btn_load_back.pressed.connect(show_start_submenu)
	btn_settings_back.pressed.connect(func() -> void:
		_play_ui_click()
		show_root()
	)
	btn_reset_settings.pressed.connect(_on_reset_settings_pressed)
	btn_test_sfx.pressed.connect(_on_test_sfx_pressed)

	master_slider.value_changed.connect(_on_master_slider_changed)
	bgm_slider.value_changed.connect(_on_bgm_slider_changed)
	sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	check_mute.toggled.connect(_on_mute_toggled)
	check_fullscreen.toggled.connect(_on_fullscreen_toggled)

func _sync_settings_ui() -> void:
	if AudioManager == null:
		return
	_syncing_settings = true
	var m_pct: int = roundi(AudioManager.get_master_volume() * 100.0)
	var b_pct: int = roundi(AudioManager.get_bgm_volume() * 100.0)
	var s_pct: int = roundi(AudioManager.get_sfx_volume() * 100.0)
	master_slider.value = float(m_pct)
	bgm_slider.value = float(b_pct)
	sfx_slider.value = float(s_pct)
	master_value.text = "%d%%" % m_pct
	bgm_value.text = "%d%%" % b_pct
	sfx_value.text = "%d%%" % s_pct
	check_mute.button_pressed = AudioManager.is_muted()
	check_fullscreen.button_pressed = AudioManager.is_fullscreen()
	_syncing_settings = false

func _on_master_slider_changed(val: float) -> void:
	master_value.text = "%d%%" % roundi(val)
	if _syncing_settings or AudioManager == null:
		return
	AudioManager.set_master_volume(val / 100.0, true)

func _on_bgm_slider_changed(val: float) -> void:
	bgm_value.text = "%d%%" % roundi(val)
	if _syncing_settings or AudioManager == null:
		return
	AudioManager.set_bgm_volume(val / 100.0, true)

func _on_sfx_slider_changed(val: float) -> void:
	sfx_value.text = "%d%%" % roundi(val)
	if _syncing_settings or AudioManager == null:
		return
	AudioManager.set_sfx_volume(val / 100.0, true)

func _on_test_sfx_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_test_chime()

func _on_mute_toggled(pressed: bool) -> void:
	if _syncing_settings or AudioManager == null:
		return
	AudioManager.set_muted(pressed, true)

func _on_fullscreen_toggled(pressed: bool) -> void:
	if _syncing_settings or AudioManager == null:
		return
	AudioManager.set_fullscreen(pressed, true)

func _on_reset_settings_pressed() -> void:
	if AudioManager != null:
		AudioManager.reset_settings()
		_sync_settings_ui()
		AudioManager.play_ui_test_chime()

func _refresh_start_submenu() -> void:
	var has_save: bool = SaveManager.has_any_save()
	btn_load_game.disabled = not has_save
	start_status.text = "" if has_save else GameState.translate_key("UI_MENU_NO_SAVE", "Belum ada data simpanan")
	start_status.visible = not has_save

func _populate_load_slots() -> void:
	for child: Node in slots_list.get_children():
		slots_list.remove_child(child)
		child.queue_free()

	for info: Dictionary in SaveManager.get_all_slot_infos():
		var slot: int = int(info.get("slot", 1))
		var exists: bool = bool(info.get("exists", false))

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)

		var slot_btn: Button = Button.new()
		slot_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var slot_prefix: String = GameState.translate_key("UI_SAVE_SLOT_LABEL", "Slot %d") % slot
		if exists:
			var ch: String = String(info.get("chapter_label", ""))
			var ts: String = String(info.get("timestamp", ""))
			slot_btn.text = "%s — %s (%s)" % [slot_prefix, ch, ts]
			slot_btn.pressed.connect(_on_load_slot_pressed.bind(slot))
		else:
			slot_btn.text = "%s — %s" % [slot_prefix, GameState.translate_key("UI_SAVE_EMPTY", "Kosong")]
			slot_btn.disabled = true
		MenuStyles.style_menu_button(slot_btn, 7)
		row.add_child(slot_btn)

		if exists:
			var del_btn: Button = Button.new()
			del_btn.text = GameState.translate_key("UI_SAVE_DELETE", "Hapus")
			del_btn.custom_minimum_size = Vector2(54.0, 0.0)
			del_btn.pressed.connect(_on_delete_slot_pressed.bind(slot))
			MenuStyles.style_menu_button(del_btn, 7)
			row.add_child(del_btn)

		slots_list.add_child(row)

func _on_new_game_pressed() -> void:
	_play_ui_click()
	SaveManager.start_new_game()

func _on_free_roam_pressed() -> void:
	_play_ui_click()
	SaveManager.start_free_roam()

func _on_load_slot_pressed(slot: int) -> void:
	_play_ui_click()
	if not SaveManager.load_game(slot, true):
		load_status.text = GameState.translate_key("UI_LOAD_FAILED", "Gagal memuat data dari Slot %d.") % slot

func _on_delete_slot_pressed(slot: int) -> void:
	_play_ui_click()
	if SaveManager.delete_slot(slot):
		load_status.text = GameState.translate_key("UI_SAVE_DELETED", "Slot %d dihapus.") % slot
		_populate_load_slots()

func _play_ui_click() -> void:
	if AudioManager != null:
		AudioManager.play_sfx_id("ui_click", -6.0, 0.05)

func _on_exit_pressed() -> void:
	get_tree().quit()

func _layout_card(card_size: Vector2, top_y: float) -> void:
	var vp_w: float = 640.0
	var half_w: float = card_size.x * 0.5
	menu_card.anchor_left = 0.5
	menu_card.anchor_right = 0.5
	menu_card.anchor_top = 0.0
	menu_card.anchor_bottom = 0.0
	menu_card.offset_left = -half_w
	menu_card.offset_right = half_w
	menu_card.offset_top = top_y
	menu_card.offset_bottom = minf(310.0, top_y + card_size.y)
	menu_card.custom_minimum_size = Vector2(minf(vp_w - 24.0, card_size.x), 0.0)
	menu_card.reset_size()
