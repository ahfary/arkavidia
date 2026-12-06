# CreditsScreen: scrolling ending credits displaying all 7 game credit categories with fast-forward, skip, and post-credits actions.
extends Control

const FONT_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const FONT_REG: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")

const CREDITS_SECTIONS: Array[Dictionary] = [
	{"title_key": "CREDITS_SEC_CORE", "body_key": "CREDITS_CORE_LINES"},
	{"title_key": "CREDITS_SEC_TECH", "body_key": "CREDITS_TECH_LINES"},
	{"title_key": "CREDITS_SEC_ART", "body_key": "CREDITS_ART_LINES"},
	{"title_key": "CREDITS_SEC_AUDIO", "body_key": "CREDITS_AUDIO_LINES"},
	{"title_key": "CREDITS_SEC_QA", "body_key": "CREDITS_QA_LINES"},
	{"title_key": "CREDITS_SEC_ASSETS", "body_key": "CREDITS_ASSETS_LINES"},
	{"title_key": "CREDITS_SEC_THANKS", "body_key": "CREDITS_THANKS_LINES"},
]

@export var scroll_speed: float = 32.0
@export var fast_forward_multiplier: float = 3.2

@onready var clip_container: Control = $ClipContainer
@onready var scroll_content: VBoxContainer = $ClipContainer/ScrollContent
@onready var butterfly: AnimatedSprite2D = $AmbientButterfly
@onready var motes_root: Node2D = $AmbientMotes
@onready var hint_label: Label = $HintLabel
@onready var end_panel: PanelContainer = $EndButtonsPanel
@onready var ending_tag_label: Label = get_node_or_null("EndButtonsPanel/Margin/VBox/EndingTagLabel") as Label
@onready var ending_title_label: Label = get_node_or_null("EndButtonsPanel/Margin/VBox/EndingTitleLabel") as Label
@onready var quote_label: Label = $EndButtonsPanel/Margin/VBox/QuoteLabel
@onready var summary_label: Label = get_node_or_null("EndButtonsPanel/Margin/VBox/SummaryScroll/SummaryLabel") as Label
@onready var btn_main_menu: Button = $EndButtonsPanel/Margin/VBox/ButtonsRow/BtnMainMenu
@onready var btn_replay_credits: Button = $EndButtonsPanel/Margin/VBox/ButtonsRow/BtnReplayCredits
@onready var btn_exit: Button = $EndButtonsPanel/Margin/VBox/ButtonsRow/BtnExit

var _scrolling: bool = true
var _finished: bool = false
var _mote_time: float = 0.0
var _mote_base_ys: Array[float] = []

func _ready() -> void:
	get_tree().paused = false
	if DialogueManager != null:
		DialogueManager.close_dialogue()
	GameState.menu_active = false
	GameState.minigame_active = false

	end_panel.add_theme_stylebox_override("panel", MenuStyles.make_parchment_panel_style())
	for b: Button in [btn_main_menu, btn_replay_credits, btn_exit]:
		MenuStyles.style_menu_button(b, 7)

	_refresh_ending_summary()
	hint_label.text = GameState.translate_key("CREDITS_HINT", "Tahan [Space] Percepat  •  [Esc] Lewati")
	btn_main_menu.text = GameState.translate_key("CREDITS_BTN_MAIN_MENU", "Menu Utama")
	btn_replay_credits.text = GameState.translate_key("CREDITS_BTN_REPLAY_CREDITS", "Putar Ulang Credits")
	btn_exit.text = GameState.translate_key("CREDITS_BTN_EXIT", "Keluar Game")

	btn_main_menu.pressed.connect(_on_main_menu_pressed)
	btn_replay_credits.pressed.connect(_on_replay_credits_pressed)
	btn_exit.pressed.connect(_on_exit_pressed)

	_build_credits_rows()
	_cache_motes()

	if butterfly != null:
		butterfly.play(&"fly")

	_restart_scroll()
	await Director.fade_in()
	Director.busy = false

func _process(delta: float) -> void:
	_update_ambient(delta)
	if not _scrolling or _finished:
		return

	var fast: bool = (
		Input.is_action_pressed("attack")
		or Input.is_action_pressed("skip_dialogue")
		or Input.is_action_pressed("move_down")
		or Input.is_action_pressed("down")
	)
	var mult: float = fast_forward_multiplier if fast else 1.0
	scroll_content.position.y -= scroll_speed * mult * delta

	var content_height: float = maxf(scroll_content.size.y, scroll_content.get_combined_minimum_size().y)
	if scroll_content.position.y + content_height < 18.0:
		skip_to_end()

func _unhandled_input(event: InputEvent) -> void:
	if not _finished and event.is_action_pressed("pause") and not event.is_echo():
		get_viewport().set_input_as_handled()
		skip_to_end()

func get_section_keys() -> Array[String]:
	var keys: Array[String] = []
	for sec: Dictionary in CREDITS_SECTIONS:
		keys.append(String(sec.get("title_key", "")))
	return keys

func is_finished() -> bool:
	return _finished

func skip_to_end() -> void:
	if _finished:
		return
	_finished = true
	_scrolling = false
	hint_label.hide()
	_refresh_ending_summary()
	end_panel.modulate.a = 0.0
	end_panel.show()
	var tw: Tween = create_tween()
	tw.tween_property(end_panel, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)

func _refresh_ending_summary() -> void:
	var summary: Dictionary = GameState.get_journey_summary() if GameState != null else {}
	var is_secret: bool = bool(summary.get("is_secret", false))
	if ending_tag_label != null:
		ending_tag_label.text = "★ SECRET ENDING TERBUKA ★" if is_secret else "ENDING YANG KAMU DAPATKAN"
		var tag_col: Color = Color(0.72, 0.42, 0.04, 1.0) if is_secret else MenuStyles.INK_MUTED
		ending_tag_label.add_theme_color_override("font_color", tag_col)
	if ending_title_label != null:
		ending_title_label.text = String(summary.get("title", "Tamat — Datang Apa Adanya"))
		ending_title_label.add_theme_color_override("font_color", MenuStyles.INK_ACCENT)
	if quote_label != null:
		var custom_quote: String = String(summary.get("epilogue_quote", ""))
		quote_label.text = custom_quote if not custom_quote.is_empty() else GameState.translate_key("CREDITS_FINAL_QUOTE", "\"Tidak semua hal harus sempurna untuk tetap berarti.\"")
		quote_label.add_theme_color_override("font_color", MenuStyles.INK_DARK)
	if summary_label != null:
		summary_label.text = String(summary.get("desc", ""))
		summary_label.add_theme_color_override("font_color", MenuStyles.INK_DARK)

func _restart_scroll() -> void:
	_finished = false
	_scrolling = true
	end_panel.hide()
	hint_label.show()
	scroll_content.position.y = 328.0

func _build_credits_rows() -> void:
	for child: Node in scroll_content.get_children():
		scroll_content.remove_child(child)
		child.queue_free()

	_add_label(GameState.translate_key("CREDITS_END_TITLE", "TAMAT"), FONT_BOLD, 16, Color(1.0, 0.92, 0.72, 1.0))
	_add_label(GameState.translate_key("UI_GAME_TITLE", "SECOND CHANCE"), FONT_BOLD, 12, Color(0.95, 0.84, 0.56, 1.0))
	_add_label(GameState.translate_key("CREDITS_END_SUBTITLE", "Datang Apa Adanya — Terima Kasih Sudah Bermain"), FONT_REG, 8, Color(0.84, 0.86, 0.94, 1.0))
	_add_spacer(22.0)

	for sec: Dictionary in CREDITS_SECTIONS:
		var title_key: String = String(sec.get("title_key", ""))
		var body_key: String = String(sec.get("body_key", ""))
		_add_label(GameState.translate_key(title_key, title_key), FONT_BOLD, 9, Color(1.0, 0.85, 0.48, 1.0))
		_add_label(GameState.translate_key(body_key, ""), FONT_REG, 8, Color(0.93, 0.94, 0.98, 1.0))
		_add_spacer(18.0)

	_add_spacer(10.0)
	_add_label(GameState.translate_key("CREDITS_FINAL_QUOTE", "\"Tidak semua hal harus sempurna untuk tetap berarti.\""), FONT_REG, 8, Color(0.82, 0.90, 1.0, 0.95))
	_add_spacer(16.0)

func _add_label(text_str: String, font_res: FontFile, font_sz: int, col: Color) -> void:
	var lbl: Label = Label.new()
	lbl.text = text_str
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", font_res)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	scroll_content.add_child(lbl)

func _add_spacer(height_px: float) -> void:
	var sp: Control = Control.new()
	sp.custom_minimum_size = Vector2(0.0, height_px)
	scroll_content.add_child(sp)

func _cache_motes() -> void:
	_mote_base_ys.clear()
	if motes_root == null:
		return
	for child: Node in motes_root.get_children():
		if child is Node2D:
			_mote_base_ys.append((child as Node2D).position.y)

func _update_ambient(delta: float) -> void:
	_mote_time += delta
	if butterfly != null:
		butterfly.position.x = 520.0 + sin(_mote_time * 0.45) * 48.0
		butterfly.position.y = 48.0 + cos(_mote_time * 1.6) * 6.0
	if motes_root != null:
		var idx: int = 0
		for child: Node in motes_root.get_children():
			if child is Node2D and idx < _mote_base_ys.size():
				var n: Node2D = child as Node2D
				n.position.y = _mote_base_ys[idx] + sin(_mote_time * 1.2 + float(idx) * 1.3) * 4.0
			idx += 1

func _on_main_menu_pressed() -> void:
	SaveManager.return_to_main_menu()

func _on_replay_credits_pressed() -> void:
	_restart_scroll()

func _on_exit_pressed() -> void:
	get_tree().quit()
