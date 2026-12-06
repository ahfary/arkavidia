# PauseMenu autoload: global [Esc] pause overlay with Resume, Save Game, Load Game, Tutorial, Main Menu, and Exit.
extends CanvasLayer

signal pause_opened()
signal pause_closed()

const BLOCKED_SCENES: Array[String] = [
	"res://ui/menus/main_menu.tscn",
	"res://ui/menus/credits_screen.tscn",
]

@onready var root: Control = $Root
@onready var center_card: PanelContainer = $Root/CenterCard

@onready var main_pause_view: VBoxContainer = $Root/CenterCard/Margin/MainPauseView
@onready var pause_title_label: Label = $Root/CenterCard/Margin/MainPauseView/TitleLabel
@onready var btn_resume: Button = $Root/CenterCard/Margin/MainPauseView/BtnResume
@onready var btn_save: Button = $Root/CenterCard/Margin/MainPauseView/BtnSave
@onready var btn_load: Button = $Root/CenterCard/Margin/MainPauseView/BtnLoad
@onready var btn_tutorial: Button = $Root/CenterCard/Margin/MainPauseView/BtnTutorial
@onready var btn_main_menu: Button = $Root/CenterCard/Margin/MainPauseView/BtnMainMenu
@onready var btn_exit: Button = $Root/CenterCard/Margin/MainPauseView/BtnExit

@onready var slots_view: VBoxContainer = $Root/CenterCard/Margin/SlotsView
@onready var slots_title_label: Label = $Root/CenterCard/Margin/SlotsView/SlotsTitleLabel
@onready var slots_box: VBoxContainer = $Root/CenterCard/Margin/SlotsView/SlotsBox
@onready var slots_status_label: Label = $Root/CenterCard/Margin/SlotsView/SlotsStatusLabel
@onready var btn_slots_back: Button = $Root/CenterCard/Margin/SlotsView/BtnSlotsBack

@onready var tutorial_view: VBoxContainer = $Root/CenterCard/Margin/TutorialView
@onready var tutorial_title_label: Label = $Root/CenterCard/Margin/TutorialView/TutorialTitleLabel
@onready var tutorial_content: VBoxContainer = $Root/CenterCard/Margin/TutorialView/Scroll/TutorialContent
@onready var btn_tutorial_back: Button = $Root/CenterCard/Margin/TutorialView/BtnTutorialBack

var _is_open: bool = false
var _active_view: String = "main"
var _slots_mode: String = "save"
var _prev_menu_active: bool = false

func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	center_card.add_theme_stylebox_override("panel", MenuStyles.make_parchment_panel_style())
	_apply_localized_texts()
	_style_buttons()
	_connect_signals()
	MenuStyles.populate_tutorial_content(tutorial_content)
	root.hide()

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause") or event.is_echo():
		return
	if _is_open:
		get_viewport().set_input_as_handled()
		if _active_view != "main":
			show_main_pause()
		else:
			close_pause()
		return
	if can_open_pause():
		get_viewport().set_input_as_handled()
		open_pause()

func can_open_pause() -> bool:
	if _is_open:
		return false
	if DevTools != null and DevTools.is_menu_open():
		return false
	if DialogueManager != null and DialogueManager.is_dialogue_open():
		return false
	if GameState != null and (GameState.minigame_active or GameState.menu_active):
		return false
	if Director != null and bool(Director.busy):
		return false
	var tree: SceneTree = get_tree()
	if tree == null or tree.current_scene == null:
		return false
	var scene_path: String = tree.current_scene.scene_file_path
	if scene_path.is_empty() or BLOCKED_SCENES.has(scene_path) or scene_path.begins_with("res://tests/"):
		return false
	return true

func is_open() -> bool:
	return _is_open

func get_active_view() -> String:
	return _active_view

func open_pause() -> void:
	if _is_open:
		return
	_is_open = true
	_prev_menu_active = GameState.menu_active if GameState != null else false
	if GameState != null:
		GameState.menu_active = true
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = true
	_apply_localized_texts()
	show_main_pause()
	root.show()
	pause_opened.emit()

func close_pause() -> void:
	if not _is_open:
		return
	_is_open = false
	root.hide()
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = false
	if GameState != null:
		GameState.menu_active = _prev_menu_active
	pause_closed.emit()

func show_main_pause() -> void:
	_active_view = "main"
	main_pause_view.show()
	slots_view.hide()
	tutorial_view.hide()
	btn_save.disabled = not SaveManager.can_save_current_scene()
	btn_load.disabled = not SaveManager.has_any_save()
	_layout_card(Vector2(232.0, 214.0))

func show_slots_view(mode: String) -> void:
	_slots_mode = "load" if mode == "load" else "save"
	_active_view = _slots_mode
	main_pause_view.hide()
	slots_view.show()
	tutorial_view.hide()
	slots_title_label.text = GameState.translate_key(
		"UI_LOAD_TITLE" if _slots_mode == "load" else "UI_SAVE_TITLE",
		"Muat Permainan" if _slots_mode == "load" else "Simpan Permainan"
	)
	slots_status_label.text = ""
	_populate_slots()
	_layout_card(Vector2(376.0, 196.0))

func show_tutorial() -> void:
	_active_view = "tutorial"
	main_pause_view.hide()
	slots_view.hide()
	tutorial_view.show()
	MenuStyles.populate_tutorial_content(tutorial_content)
	_layout_card(Vector2(476.0, 224.0))

func _apply_localized_texts() -> void:
	pause_title_label.text = GameState.translate_key("UI_PAUSE_TITLE", "Permainan Dijeda")
	btn_resume.text = GameState.translate_key("UI_PAUSE_RESUME", "Lanjutkan")
	btn_save.text = GameState.translate_key("UI_PAUSE_SAVE", "Simpan Permainan")
	btn_load.text = GameState.translate_key("UI_PAUSE_LOAD", "Muat Permainan")
	btn_tutorial.text = GameState.translate_key("UI_PAUSE_TUTORIAL", "Tutorial")
	btn_main_menu.text = GameState.translate_key("UI_PAUSE_MAIN_MENU", "Menu Utama")
	btn_exit.text = GameState.translate_key("UI_PAUSE_EXIT", "Keluar Game")

	btn_slots_back.text = GameState.translate_key("UI_MENU_BACK", "Kembali")
	tutorial_title_label.text = GameState.translate_key("UI_TUTORIAL_TITLE", "Tutorial & Kontrol")
	btn_tutorial_back.text = GameState.translate_key("UI_MENU_BACK", "Kembali")

func _style_buttons() -> void:
	for b: Button in [
		btn_resume, btn_save, btn_load, btn_tutorial, btn_main_menu, btn_exit,
		btn_slots_back, btn_tutorial_back,
	]:
		MenuStyles.style_menu_button(b, 8)
	pause_title_label.add_theme_color_override("font_color", MenuStyles.INK_ACCENT)
	slots_title_label.add_theme_color_override("font_color", MenuStyles.INK_ACCENT)
	slots_status_label.add_theme_color_override("font_color", MenuStyles.INK_MUTED)
	tutorial_title_label.add_theme_color_override("font_color", MenuStyles.INK_ACCENT)

func _connect_signals() -> void:
	btn_resume.pressed.connect(close_pause)
	btn_save.pressed.connect(show_slots_view.bind("save"))
	btn_load.pressed.connect(show_slots_view.bind("load"))
	btn_tutorial.pressed.connect(show_tutorial)
	btn_main_menu.pressed.connect(_on_main_menu_pressed)
	btn_exit.pressed.connect(_on_exit_pressed)

	btn_slots_back.pressed.connect(show_main_pause)
	btn_tutorial_back.pressed.connect(show_main_pause)

func _populate_slots() -> void:
	for child: Node in slots_box.get_children():
		slots_box.remove_child(child)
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
		else:
			slot_btn.text = "%s — %s" % [slot_prefix, GameState.translate_key("UI_SAVE_EMPTY", "Kosong")]
			if _slots_mode == "load":
				slot_btn.disabled = true

		slot_btn.pressed.connect(_on_slot_pressed.bind(slot))
		MenuStyles.style_menu_button(slot_btn, 7)
		row.add_child(slot_btn)

		if exists:
			var del_btn: Button = Button.new()
			del_btn.text = GameState.translate_key("UI_SAVE_DELETE", "Hapus")
			del_btn.custom_minimum_size = Vector2(54.0, 0.0)
			del_btn.pressed.connect(_on_delete_slot_pressed.bind(slot))
			MenuStyles.style_menu_button(del_btn, 7)
			row.add_child(del_btn)

		slots_box.add_child(row)

func _on_slot_pressed(slot: int) -> void:
	if _slots_mode == "save":
		if SaveManager.save_game(slot):
			slots_status_label.text = GameState.translate_key("UI_SAVE_SUCCESS", "Berhasil disimpan ke Slot %d!") % slot
			_populate_slots()
		else:
			slots_status_label.text = GameState.translate_key("UI_SAVE_FAILED", "Gagal menyimpan permainan.")
	else:
		close_pause()
		if not SaveManager.load_game(slot, true):
			open_pause()
			show_slots_view("load")
			slots_status_label.text = GameState.translate_key("UI_LOAD_FAILED", "Gagal memuat data dari Slot %d.") % slot

func _on_delete_slot_pressed(slot: int) -> void:
	if SaveManager.delete_slot(slot):
		slots_status_label.text = GameState.translate_key("UI_SAVE_DELETED", "Slot %d dihapus.") % slot
		_populate_slots()

func _on_main_menu_pressed() -> void:
	close_pause()
	SaveManager.return_to_main_menu()

func _on_exit_pressed() -> void:
	get_tree().quit()

func _layout_card(card_size: Vector2) -> void:
	var half_w: float = card_size.x * 0.5
	var half_h: float = card_size.y * 0.5
	center_card.anchor_left = 0.5
	center_card.anchor_right = 0.5
	center_card.anchor_top = 0.5
	center_card.anchor_bottom = 0.5
	center_card.offset_left = -half_w
	center_card.offset_right = half_w
	center_card.offset_top = -half_h
	center_card.offset_bottom = half_h
	center_card.custom_minimum_size = card_size
	center_card.reset_size()
