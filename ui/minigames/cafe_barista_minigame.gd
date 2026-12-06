# CafeBaristaMinigame: interactive "Barista Rush" side-job minigame for Kopi & Chill.
class_name CafeBaristaMinigame
extends CanvasLayer

signal order_served(earned: int, combo: int)
signal shift_finished(earned: int, served: int)
signal closed()

const PANEL_TEX: Texture2D = preload("res://assets/ui/dialogue_panel_9patch.png")
const BTN_NORMAL_TEX: Texture2D = preload("res://assets/ui/choice_button_normal_9patch.png")
const BTN_ACTIVE_TEX: Texture2D = preload("res://assets/ui/choice_button_active_9patch.png")
const FONT_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const FONT_REG: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")
const TEX_COFFEE: Texture2D = preload("res://assets/sprites/props/prop_cafe_coffee.png")
const TEX_TOAST: Texture2D = preload("res://assets/sprites/props/prop_cafe_toast.png")
const TEX_TRAY: Texture2D = preload("res://assets/sprites/props/prop_cafe_tray.png")

const MENU_ITEMS: Array[Dictionary] = [
	{"id": "kopi", "name": "Kopi Panas", "key": "1", "tint": Color(1, 1, 1, 1)},
	{"id": "roti", "name": "Roti Toast", "key": "2", "tint": Color(1, 1, 1, 1)},
	{"id": "es_kopi", "name": "Es Kopi", "key": "3", "tint": Color(0.72, 0.92, 1.0, 1.0)},
]
const SHIFT_DURATION: float = 35.0
const SHIFT_TARGET_ORDERS: int = 6

var _open: bool = false
var _active: bool = false
var _time_rem: float = SHIFT_DURATION
var _served: int = 0
var _combo: int = 0
var _earned: int = 0
var _target_order: Array[String] = []
var _current_tray: Array[String] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _dim_bg: ColorRect = null
var _panel: PanelContainer = null
var _stats_label: Label = null
var _order_icons_box: HBoxContainer = null
var _order_text_label: Label = null
var _tray_icons_box: HBoxContainer = null
var _tray_text_label: Label = null
var _feedback_label: Label = null
var _start_btn: Button = null
var _controls_box: VBoxContainer = null

var _style_card: StyleBoxTexture = null
var _style_btn_n: StyleBoxTexture = null
var _style_btn_a: StyleBoxTexture = null

func _ready() -> void:
	layer = 24
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_init_styles()
	_build_ui()
	hide()

func _exit_tree() -> void:
	if (_open or _active) and GameState != null:
		GameState.minigame_active = false

func _process(delta: float) -> void:
	if not _open or not _active:
		return
	var slow_mult: float = 0.35 if (TimeManager != null and TimeManager.is_slow_mo_active()) else 1.0
	_time_rem = maxf(0.0, _time_rem - delta * slow_mult)
	_refresh_labels()
	if _time_rem <= 0.0:
		_finish_shift("Waktu shift selesai!")

func _input(event: InputEvent) -> void:
	if not _open or not (event is InputEventKey):
		return
	var key_ev: InputEventKey = event as InputEventKey
	if not key_ev.pressed or key_ev.echo:
		return
	if key_ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_minigame()
		return
	if not _active:
		return
	if event.is_action_pressed("skill_2"):
		if SkillManager != null and SkillManager.can_activate_skill("hyper_focus"):
			SkillManager.activate_skill("hyper_focus")
			_refresh_labels()
			get_viewport().set_input_as_handled()
			return
	match key_ev.keycode:
		KEY_1:
			add_tray_item("kopi")
		KEY_2:
			add_tray_item("roti")
		KEY_3:
			add_tray_item("es_kopi")
		KEY_BACKSPACE:
			clear_tray()
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			serve_order()
		_:
			return
	get_viewport().set_input_as_handled()

func is_active() -> bool:
	return _active

func is_open() -> bool:
	return _open

func start_barista_shift() -> void:
	if GameState != null and bool(GameState.get_flag("beta_free_roam", false)):
		if GameState.get_energy() < 15:
			DialogueManager.play_dynamic_line("Raka", "mc", "Tenagaku habis (%d/%d Energi). Istirahat dulu di kos atau makan Roti/Kopi dari Tas [I]!" % [GameState.get_energy(), GameState.get_max_energy()])
			return
		GameState.spend_energy(15)
	_open = true
	_active = true
	var t_mult: float = GameState.get_minigame_time_multiplier() if GameState != null else 1.0
	_time_rem = SHIFT_DURATION * minf(t_mult, 1.35)
	_served = 0
	_combo = 0
	_earned = 0
	_current_tray.clear()
	if GameState != null:
		GameState.minigame_active = true
	if _start_btn != null:
		_start_btn.hide()
	if _controls_box != null:
		_controls_box.show()
	_spawn_next_order()
	_set_feedback("Susun pesanan [1/2/3] lalu [Space] Sajikan!", Color(0.2, 0.25, 0.35, 1.0))
	show()

func close_minigame() -> void:
	var was_active: bool = _active
	_active = false
	_open = false
	if was_active and TimeManager != null and TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	if GameState != null:
		GameState.minigame_active = false
	hide()
	closed.emit()

func add_tray_item(item_id: String) -> void:
	if not _active or _current_tray.size() >= 4:
		return
	_current_tray.append(item_id)
	if AudioManager != null:
		AudioManager.play_sfx_id("card_place", -4.0, 0.08)
	_refresh_labels()

func clear_tray() -> void:
	if not _active:
		return
	_current_tray.clear()
	if AudioManager != null:
		AudioManager.play_sfx_id("card_slide", -5.0, 0.06)
	_refresh_labels()

func serve_order() -> bool:
	if not _active:
		return false
	if _orders_match(_target_order, _current_tray):
		var mult: float = GameState.get_payout_multiplier("barista") if GameState != null else 1.0
		var pay: int = int(round(float(8000 + _combo * 1500) * mult))
		_combo += 1
		_served += 1
		_earned += pay
		if GameState != null:
			GameState.add_money(pay, "barista_shift")
		if AudioManager != null:
			AudioManager.play_sfx_id("coin_stack", -2.0, 0.05)
		_set_feedback("Pesanan cocok! +%s (Combo x%d)" % [_fmt_rp(pay), _combo], Color(0.12, 0.48, 0.18, 1.0))
		order_served.emit(pay, _combo)
		if _served >= SHIFT_TARGET_ORDERS:
			_finish_shift("Shift Barista selesai! Semua meja terlayani.")
		else:
			_spawn_next_order()
		return true

	_combo = 0
	_current_tray.clear()
	if AudioManager != null:
		AudioManager.play_sfx_id("puzzle_error", -2.0, 0.04)
	_set_feedback("Pesanan belum pas! Nampan dikosongkan.", Color(0.68, 0.14, 0.14, 1.0))
	_refresh_labels()
	return false

func get_barista_state() -> Dictionary:
	return {
		"open": _open,
		"active": _active,
		"time": _time_rem,
		"served": _served,
		"combo": _combo,
		"earned": _earned,
		"target_order": _target_order.duplicate(),
		"current_tray": _current_tray.duplicate(),
	}

func _finish_shift(reason: String) -> void:
	if not _active:
		return
	var earned_snap: int = _earned
	var served_snap: int = _served
	_active = false
	if TimeManager != null and TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	if GameState != null and served_snap > 0:
		GameState.record_part_time_shift()
	if _start_btn != null:
		_start_btn.text = "Mulai Shift Barista Lagi (35 dtk)"
		_start_btn.show()
	if _controls_box != null:
		_controls_box.hide()
	_set_feedback("%s Total hasil: %s (%d pesanan)" % [reason, _fmt_rp(earned_snap), served_snap], Color(0.28, 0.2, 0.08, 1.0))
	_refresh_labels()
	shift_finished.emit(earned_snap, served_snap)

func _spawn_next_order() -> void:
	_target_order.clear()
	_current_tray.clear()
	var count: int = 2 if _served < 2 else _rng.randi_range(2, 3)
	for i: int in range(count):
		var entry: Dictionary = MENU_ITEMS[_rng.randi_range(0, MENU_ITEMS.size() - 1)]
		_target_order.append(String(entry.get("id", "kopi")))
	_refresh_labels()

func _orders_match(a: Array[String], b: Array[String]) -> bool:
	if a.size() != b.size() or a.is_empty():
		return false
	var sa: Array[String] = a.duplicate()
	var sb: Array[String] = b.duplicate()
	sa.sort()
	sb.sort()
	return sa == sb

func _refresh_labels() -> void:
	if _stats_label != null:
		var focus_tag: String = " [FOKUS]" if (TimeManager != null and TimeManager.is_slow_mo_active()) else ""
		_stats_label.text = "Waktu: %.1fs | Pesanan: %d/%d | Combo: x%d | Hasil: %s%s" % [
			_time_rem,
			_served,
			SHIFT_TARGET_ORDERS,
			_combo,
			_fmt_rp(_earned),
			focus_tag,
		]
	_rebuild_icon_strip(_order_icons_box, _target_order)
	_rebuild_icon_strip(_tray_icons_box, _current_tray)
	if _order_text_label != null:
		_order_text_label.text = "Pesanan Pelanggan: " + (_format_item_names(_target_order) if not _target_order.is_empty() else "-")
	if _tray_text_label != null:
		_tray_text_label.text = "Nampanmu: " + (_format_item_names(_current_tray) if not _current_tray.is_empty() else "(Kosong)")

func _format_item_names(arr: Array[String]) -> String:
	var names: Array[String] = []
	for iid: String in arr:
		names.append(_item_name(iid))
	return " + ".join(names)

func _item_name(iid: String) -> String:
	for entry: Dictionary in MENU_ITEMS:
		if String(entry.get("id", "")) == iid:
			return String(entry.get("name", iid))
	return iid

func _rebuild_icon_strip(box: HBoxContainer, item_ids: Array[String]) -> void:
	if box == null:
		return
	for ch: Node in box.get_children():
		box.remove_child(ch)
		ch.queue_free()
	for iid: String in item_ids:
		var tr_icon: TextureRect = TextureRect.new()
		tr_icon.custom_minimum_size = Vector2(18, 18)
		tr_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if iid == "roti":
			tr_icon.texture = TEX_TOAST
		else:
			tr_icon.texture = TEX_COFFEE
		tr_icon.modulate = Color(0.72, 0.92, 1.0, 1.0) if iid == "es_kopi" else Color.WHITE
		box.add_child(tr_icon)

func _set_feedback(txt: String, col: Color) -> void:
	if _feedback_label != null:
		_feedback_label.text = txt
		_feedback_label.add_theme_color_override("font_color", col)

func _init_styles() -> void:
	_style_card = StyleBoxTexture.new()
	_style_card.texture = PANEL_TEX
	_style_card.texture_margin_left = 6
	_style_card.texture_margin_top = 6
	_style_card.texture_margin_right = 6
	_style_card.texture_margin_bottom = 6
	_style_card.content_margin_left = 10
	_style_card.content_margin_top = 8
	_style_card.content_margin_right = 10
	_style_card.content_margin_bottom = 8

	_style_btn_n = StyleBoxTexture.new()
	_style_btn_n.texture = BTN_NORMAL_TEX
	_style_btn_n.texture_margin_left = 8
	_style_btn_n.texture_margin_top = 4
	_style_btn_n.texture_margin_right = 6
	_style_btn_n.texture_margin_bottom = 4
	_style_btn_n.content_margin_left = 8
	_style_btn_n.content_margin_top = 3
	_style_btn_n.content_margin_right = 8
	_style_btn_n.content_margin_bottom = 3

	_style_btn_a = StyleBoxTexture.new()
	_style_btn_a.texture = BTN_ACTIVE_TEX
	_style_btn_a.texture_margin_left = 8
	_style_btn_a.texture_margin_top = 4
	_style_btn_a.texture_margin_right = 6
	_style_btn_a.texture_margin_bottom = 4
	_style_btn_a.content_margin_left = 8
	_style_btn_a.content_margin_top = 3
	_style_btn_a.content_margin_right = 8
	_style_btn_a.content_margin_bottom = 3

func _build_ui() -> void:
	_dim_bg = ColorRect.new()
	_dim_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim_bg.color = Color(0.05, 0.03, 0.02, 0.45)
	add_child(_dim_bg)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -210
	_panel.offset_top = -95
	_panel.offset_right = 210
	_panel.offset_bottom = 95
	_panel.add_theme_stylebox_override("panel", _style_card)
	add_child(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	_panel.add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	vbox.add_child(header)

	var tray_icon: TextureRect = TextureRect.new()
	tray_icon.texture = TEX_TRAY
	tray_icon.custom_minimum_size = Vector2(28, 16)
	tray_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tray_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(tray_icon)

	var t_lbl: Label = Label.new()
	t_lbl.text = "Shift Barista — Kopi & Chill (+Rp)"
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.add_theme_font_override("font", FONT_BOLD)
	t_lbl.add_theme_font_size_override("font_size", 8)
	t_lbl.add_theme_color_override("font_color", Color(0.35, 0.16, 0.06, 1.0))
	header.add_child(t_lbl)

	var close_btn: Button = _make_btn("[ESC] Tutup", false)
	close_btn.pressed.connect(close_minigame)
	header.add_child(close_btn)

	_stats_label = _make_label("", Color(0.24, 0.18, 0.12, 1.0), true)
	vbox.add_child(_stats_label)

	var ord_row: HBoxContainer = HBoxContainer.new()
	ord_row.add_theme_constant_override("separation", 6)
	vbox.add_child(ord_row)
	_order_text_label = _make_label("Pesanan:", Color(0.14, 0.2, 0.38, 1.0), true)
	_order_text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ord_row.add_child(_order_text_label)
	_order_icons_box = HBoxContainer.new()
	_order_icons_box.add_theme_constant_override("separation", 3)
	ord_row.add_child(_order_icons_box)

	var tray_row: HBoxContainer = HBoxContainer.new()
	tray_row.add_theme_constant_override("separation", 6)
	vbox.add_child(tray_row)
	_tray_text_label = _make_label("Nampanmu:", Color(0.12, 0.36, 0.14, 1.0), false)
	_tray_text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tray_row.add_child(_tray_text_label)
	_tray_icons_box = HBoxContainer.new()
	_tray_icons_box.add_theme_constant_override("separation", 3)
	tray_row.add_child(_tray_icons_box)

	_start_btn = _make_btn("Mulai Shift Barista (35 dtk)", true)
	_start_btn.visible = false
	_start_btn.pressed.connect(start_barista_shift)
	vbox.add_child(_start_btn)

	_controls_box = VBoxContainer.new()
	_controls_box.add_theme_constant_override("separation", 4)
	vbox.add_child(_controls_box)

	var menu_row: HBoxContainer = HBoxContainer.new()
	menu_row.add_theme_constant_override("separation", 5)
	_controls_box.add_child(menu_row)
	for entry: Dictionary in MENU_ITEMS:
		var iid: String = String(entry.get("id", ""))
		var btn: Button = _make_btn("[%s] +%s" % [String(entry.get("key", "")), String(entry.get("name", ""))], false)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(add_tray_item.bind(iid))
		menu_row.add_child(btn)

	var act_row: HBoxContainer = HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	_controls_box.add_child(act_row)
	var clr_btn: Button = _make_btn("[Bksp] Kosongkan", false)
	clr_btn.pressed.connect(clear_tray)
	act_row.add_child(clr_btn)
	var srv_btn: Button = _make_btn("[Space] Sajikan Pesanan", true)
	srv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srv_btn.pressed.connect(serve_order)
	act_row.add_child(srv_btn)

	_feedback_label = _make_label("", Color(0.24, 0.2, 0.12, 1.0), false)
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_feedback_label)

func _make_btn(text_val: String, active_style: bool) -> Button:
	var btn: Button = Button.new()
	btn.text = text_val
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", FONT_BOLD if active_style else FONT_REG)
	btn.add_theme_font_size_override("font_size", 7)
	btn.add_theme_color_override("font_color", Color(0.18, 0.11, 0.06, 1.0))
	btn.add_theme_stylebox_override("normal", _style_btn_a if active_style else _style_btn_n)
	btn.add_theme_stylebox_override("hover", _style_btn_a)
	btn.add_theme_stylebox_override("pressed", _style_btn_a)
	return btn

func _make_label(text_val: String, col: Color, bold: bool) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text_val
	lbl.add_theme_font_override("font", FONT_BOLD if bold else FONT_REG)
	lbl.add_theme_font_size_override("font_size", 7 if not bold else 8)
	lbl.add_theme_color_override("font_color", col)
	return lbl

func _fmt_rp(amount: int) -> String:
	if GameState != null:
		return GameState.format_rupiah(amount)
	return "Rp " + str(amount)
