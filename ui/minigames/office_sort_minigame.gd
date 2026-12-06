# OfficeSortMinigame: interactive "Sortir Berkas / Inbox Chaos" card routing minigame for Stage 3, Stage 5 & Overtime.
class_name OfficeSortMinigame
extends CanvasLayer

signal card_sorted(card: Dictionary, combo: int)
signal completed(sorted_count: int, total_bonus: int)
signal cancelled()

const PANEL_TEX: Texture2D = preload("res://assets/ui/dialogue_panel_9patch.png")
const BTN_NORMAL_TEX: Texture2D = preload("res://assets/ui/choice_button_normal_9patch.png")
const BTN_ACTIVE_TEX: Texture2D = preload("res://assets/ui/choice_button_active_9patch.png")
const FONT_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const FONT_REG: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")

const BIN_COLORS: Dictionary = {
	"archive": {
		"bg": Color(0.76, 0.87, 0.99, 1.0),
		"border": Color(0.20, 0.44, 0.78, 1.0),
		"text": Color(0.08, 0.18, 0.36, 1.0),
	},
	"reject": {
		"bg": Color(0.99, 0.79, 0.79, 1.0),
		"border": Color(0.76, 0.22, 0.22, 1.0),
		"text": Color(0.36, 0.08, 0.08, 1.0),
	},
	"boss": {
		"bg": Color(0.99, 0.90, 0.66, 1.0),
		"border": Color(0.74, 0.48, 0.08, 1.0),
		"text": Color(0.32, 0.18, 0.02, 1.0),
	},
}

const DOC_POOL: Array[Dictionary] = [
	{"title": "Laporan Klien Q3", "tag": "Prioritas Bos", "bin": "boss"},
	{"title": "Rekap Anggaran", "tag": "Tanda Tangan", "bin": "boss"},
	{"title": "Proposal Proyek Baru", "tag": "Urgent", "bin": "boss"},
	{"title": "Draft Kontrak Vendor", "tag": "Perlu Acc Bos", "bin": "boss"},
	{"title": "Notulen Rapat Pagi", "tag": "Laporan Inti", "bin": "boss"},
	{"title": "Evaluasi Tim Bulanan", "tag": "Deadline Sore", "bin": "boss"},
	{"title": "Faktur Lama 2024", "tag": "Dokumentasi", "bin": "archive"},
	{"title": "Bukti Transfer Lunas", "tag": "Data Arsip", "bin": "archive"},
	{"title": "Daftar Hadir Training", "tag": "Simpan Map", "bin": "archive"},
	{"title": "Kwitansi Listrik Kantor", "tag": "Arsip Admin", "bin": "archive"},
	{"title": "Surat Tugas Bulan Lalu", "tag": "Arsip HR", "bin": "archive"},
	{"title": "Log Inventaris Gudang", "tag": "Catat Arsip", "bin": "archive"},
	{"title": "Promo Pinjol Kilat", "tag": "Spam Iklan", "bin": "reject"},
	{"title": "Titipan Belanja Pribadi", "tag": "Bukan Tugasmu", "bin": "reject"},
	{"title": "Undian Berhadiah Palsu", "tag": "Phishing", "bin": "reject"},
	{"title": "Survei Tak Dikenal", "tag": "Spam Masuk", "bin": "reject"},
	{"title": "Revisi Dadakan Tanpa Izin", "tag": "Tolak Wajar", "bin": "reject"},
	{"title": "Link Aneh Chat Grup", "tag": "Blokir Spam", "bin": "reject"},
]

var _active: bool = false
var _title_str: String = "Sortir Berkas"
var _mode: String = "story"
var _target_cards: int = 3
var _sorted_count: int = 0
var _combo: int = 0
var _bonus_per_card: int = 0
var _total_bonus_earned: int = 0
var _is_overtime: bool = false
var _base_card_time: float = 7.0
var _card_time_max: float = 7.0
var _card_time_rem: float = 7.0
var _input_guard: float = 0.0

var _current_card: Dictionary = {}
var _next_card: Dictionary = {}
var _on_sorted_cb: Callable = Callable()
var _on_complete_cb: Callable = Callable()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _panel: PanelContainer = null
var _title_label: Label = null
var _combo_label: Label = null
var _card_box: PanelContainer = null
var _card_bg_style: StyleBoxFlat = null
var _card_title_label: Label = null
var _card_tag_label: Label = null
var _next_swatch: ColorRect = null
var _next_label: Label = null
var _patience_bar: ProgressBar = null
var _feedback_label: Label = null
var _bin_buttons: Dictionary = {}
var _bin_normal_styles: Dictionary = {}
var _bin_active_styles: Dictionary = {}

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
	if _active and GameState != null:
		GameState.minigame_active = false

func _process(delta: float) -> void:
	if not _active:
		return
	if GameState != null and GameState.is_input_locked():
		return
	if _input_guard > 0.0:
		_input_guard = maxf(0.0, _input_guard - delta)

	var slow_mult: float = 0.40 if (TimeManager != null and TimeManager.is_slow_mo_active()) else 1.0
	_card_time_rem = maxf(0.0, _card_time_rem - delta * slow_mult)
	if _patience_bar != null and _card_time_max > 0.0:
		_patience_bar.value = _card_time_rem / _card_time_max
	_refresh_bin_focus_highlights()
	if _card_time_rem <= 0.0:
		_combo = 0
		_deal_next_card()
		_set_feedback("Waktu kartu habis — lanjut kartu baru!", Color(0.75, 0.35, 0.12, 1.0))

func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if GameState != null and GameState.is_input_locked():
		return
	if _input_guard > 0.0:
		return
	if event.is_action_pressed("pause") and not event.is_echo():
		get_viewport().set_input_as_handled()
		close_minigame()
		cancelled.emit()
		return
	if (event.is_action_pressed("left") or event.is_action_pressed("move_left")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		submit_bin("archive")
	elif (event.is_action_pressed("down") or event.is_action_pressed("move_down")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		submit_bin("reject")
	elif (event.is_action_pressed("right") or event.is_action_pressed("move_right")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		submit_bin("boss")

func is_active() -> bool:
	return _active

func get_current_card() -> Dictionary:
	return _current_card.duplicate(true)

func get_bin_color(bin_id: String) -> Color:
	var palette: Dictionary = BIN_COLORS.get(bin_id, BIN_COLORS["boss"]) as Dictionary
	return palette.get("bg", Color.WHITE) as Color

func get_active_card_bg_color() -> Color:
	if _card_bg_style == null:
		return Color.TRANSPARENT
	return _card_bg_style.bg_color

func get_bin_button_bg_color(bin_id: String) -> Color:
	var btn: Button = _bin_buttons.get(bin_id, null) as Button
	if btn == null:
		return Color.TRANSPARENT
	var sb: StyleBoxFlat = btn.get_theme_stylebox("normal") as StyleBoxFlat
	if sb == null:
		return Color.TRANSPARENT
	return sb.bg_color

func open_sort_minigame(config: Dictionary) -> void:
	_active = true
	_title_str = String(config.get("title", "Sortir Berkas"))
	_mode = String(config.get("mode", "story"))
	_target_cards = maxi(1, int(config.get("target_cards", 3)))
	_sorted_count = 0
	_combo = 0
	_bonus_per_card = int(config.get("bonus_per_card", 0))
	_total_bonus_earned = 0
	_is_overtime = bool(config.get("is_overtime", false))
	_base_card_time = maxf(2.5, float(config.get("card_time", 7.0)))
	_on_sorted_cb = config.get("on_card_sorted", Callable()) as Callable
	_on_complete_cb = config.get("on_complete", Callable()) as Callable
	_input_guard = 0.14

	if GameState != null:
		GameState.minigame_active = true

	if AudioManager != null:
		AudioManager.play_sfx_id("card_shuffle", -3.0, 0.04)
	_next_card = _pick_card_for_mode(_mode)
	_deal_next_card()
	_set_feedback("Gunakan [A / S / D] atau klik kotak yang cocok!", Color(0.2, 0.25, 0.35, 1.0))
	show()

func close_minigame() -> void:
	_active = false
	_on_sorted_cb = Callable()
	_on_complete_cb = Callable()
	if GameState != null:
		GameState.minigame_active = false
	hide()

func submit_bin(bin_id: String) -> bool:
	if not _active:
		return false
	var expected_bin: String = String(_current_card.get("bin", "boss"))
	if bin_id == expected_bin:
		_combo += 1
		_sorted_count += 1
		if AudioManager != null:
			AudioManager.play_sfx_id("card_place", -2.0, 0.06)
		var card_snapshot: Dictionary = _current_card.duplicate(true)
		if _bonus_per_card > 0:
			var mult: float = GameState.get_payout_multiplier("office") if GameState != null else 1.0
			_total_bonus_earned += int(round(float(_bonus_per_card + mini(_combo - 1, 4) * 500) * mult))
		var sorted_cb: Callable = _on_sorted_cb
		var complete_cb: Callable = _on_complete_cb
		var done: bool = _sorted_count >= _target_cards

		if sorted_cb.is_valid():
			sorted_cb.call()
		card_sorted.emit(card_snapshot, _combo)

		if done:
			if AudioManager != null:
				AudioManager.play_sfx_id("puzzle_ok", -2.0, 0.0)
			var payout: int = _total_bonus_earned
			if GameState != null:
				if payout > 0:
					GameState.add_money(payout, "office_sort")
				if _is_overtime:
					GameState.record_part_time_shift()
					if not bool(GameState.get_flag("rina_favor_done", false)):
						GameState.add_work_stress(1)
					if GameState.has_buff("kopi_instan"):
						GameState.consume_buff("kopi_instan")
			close_minigame()
			if complete_cb.is_valid():
				complete_cb.call()
			completed.emit(_sorted_count, payout)
		else:
			_input_guard = 0.08
			_deal_next_card()
			_set_feedback("Tepat! Combo x%d (%d/%d)" % [_combo, _sorted_count, _target_cards], Color(0.12, 0.48, 0.18, 1.0))
		return true

	if GameState != null:
		var shield_used: String = GameState.consume_mistake_shield()
		if not shield_used.is_empty():
			_input_guard = 0.14
			_set_feedback("Perisai Fokus menahan salah sortir!", Color(0.18, 0.46, 0.72, 1.0))
			return true

	_combo = 0
	_input_guard = 0.18
	if AudioManager != null:
		AudioManager.play_sfx_id("puzzle_error", -2.0, 0.04)
	_set_feedback("Salah kategori! Perhatikan label dokumennya.", Color(0.68, 0.14, 0.14, 1.0))
	_refresh_labels()
	return false

func _deal_next_card() -> void:
	if AudioManager != null:
		AudioManager.play_sfx_id("card_slide", -3.0, 0.06)
	_current_card = _next_card.duplicate(true)
	_next_card = _pick_card_for_mode(_mode)
	var mult: float = GameState.get_minigame_time_multiplier() if GameState != null else 1.0
	_card_time_max = _base_card_time * mult
	_card_time_rem = _card_time_max
	if _patience_bar != null:
		_patience_bar.value = 1.0
	_refresh_labels()
	_refresh_bin_focus_highlights()

func _apply_card_color() -> void:
	var bin_id: String = String(_current_card.get("bin", "boss"))
	var palette: Dictionary = BIN_COLORS.get(bin_id, BIN_COLORS["boss"]) as Dictionary
	var bg_col: Color = palette.get("bg", Color(0.98, 0.96, 0.90, 1.0)) as Color
	var border_col: Color = palette.get("border", Color(0.55, 0.42, 0.25, 1.0)) as Color
	var text_col: Color = palette.get("text", Color(0.12, 0.14, 0.22, 1.0)) as Color
	if _card_bg_style != null:
		_card_bg_style.bg_color = bg_col
		_card_bg_style.border_color = border_col
	if _card_title_label != null:
		_card_title_label.add_theme_color_override("font_color", text_col)
	if _card_tag_label != null:
		_card_tag_label.add_theme_color_override("font_color", text_col)
	var next_bin: String = String(_next_card.get("bin", "boss"))
	var next_palette: Dictionary = BIN_COLORS.get(next_bin, BIN_COLORS["boss"]) as Dictionary
	if _next_swatch != null:
		_next_swatch.color = next_palette.get("bg", Color.WHITE) as Color

func _pick_card_for_mode(mode_id: String) -> Dictionary:
	var candidates: Array[Dictionary] = []
	for doc: Dictionary in DOC_POOL:
		var b: String = String(doc.get("bin", ""))
		if mode_id == "calm":
			if b != "reject":
				candidates.append(doc)
		elif mode_id == "storm":
			candidates.append(doc)
			if b == "reject":
				candidates.append(doc)
		else:
			candidates.append(doc)
	if candidates.is_empty():
		return DOC_POOL[0].duplicate(true)
	return candidates[_rng.randi_range(0, candidates.size() - 1)].duplicate(true)

func _refresh_labels() -> void:
	_apply_card_color()
	if _title_label != null:
		_title_label.text = "%s (%d/%d)" % [_title_str, _sorted_count, _target_cards]
	if _combo_label != null:
		var focus_tag: String = " [Q] Fokus" if (TimeManager != null and TimeManager.is_slow_mo_active()) else ""
		_combo_label.text = "Combo x%d%s" % [_combo, focus_tag]
	if _card_title_label != null:
		_card_title_label.text = String(_current_card.get("title", "Dokumen"))
	if _card_tag_label != null:
		_card_tag_label.text = "Kategori: %s" % String(_current_card.get("tag", "-"))
	if _next_label != null:
		_next_label.text = "Berikutnya: %s" % String(_next_card.get("title", "-"))

func _refresh_bin_focus_highlights() -> void:
	var slow_on: bool = TimeManager != null and TimeManager.is_slow_mo_active()
	var target_bin: String = String(_current_card.get("bin", ""))
	for bid: String in _bin_buttons.keys():
		var btn: Button = _bin_buttons[bid]
		if btn != null:
			var active_sb: StyleBox = _bin_active_styles.get(bid, _style_btn_a) as StyleBox
			var normal_sb: StyleBox = _bin_normal_styles.get(bid, _style_btn_n) as StyleBox
			btn.add_theme_stylebox_override("normal", active_sb if (slow_on and bid == target_bin) else normal_sb)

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
	_style_btn_n.content_margin_top = 4
	_style_btn_n.content_margin_right = 8
	_style_btn_n.content_margin_bottom = 4

	_style_btn_a = StyleBoxTexture.new()
	_style_btn_a.texture = BTN_ACTIVE_TEX
	_style_btn_a.texture_margin_left = 8
	_style_btn_a.texture_margin_top = 4
	_style_btn_a.texture_margin_right = 6
	_style_btn_a.texture_margin_bottom = 4
	_style_btn_a.content_margin_left = 8
	_style_btn_a.content_margin_top = 4
	_style_btn_a.content_margin_right = 8
	_style_btn_a.content_margin_bottom = 4

func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.offset_left = -190
	_panel.offset_top = -170
	_panel.offset_right = 190
	_panel.offset_bottom = -22
	_panel.add_theme_stylebox_override("panel", _style_card)
	add_child(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	_panel.add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	vbox.add_child(header)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_override("font", FONT_BOLD)
	_title_label.add_theme_font_size_override("font_size", 8)
	_title_label.add_theme_color_override("font_color", Color(0.32, 0.15, 0.06, 1.0))
	header.add_child(_title_label)

	_combo_label = Label.new()
	_combo_label.add_theme_font_override("font", FONT_BOLD)
	_combo_label.add_theme_font_size_override("font_size", 8)
	_combo_label.add_theme_color_override("font_color", Color(0.16, 0.42, 0.18, 1.0))
	header.add_child(_combo_label)

	_card_box = PanelContainer.new()
	_card_bg_style = StyleBoxFlat.new()
	_card_bg_style.bg_color = Color(0.98, 0.96, 0.90, 1.0)
	_card_bg_style.border_color = Color(0.55, 0.42, 0.25, 1.0)
	_card_bg_style.set_border_width_all(2)
	_card_bg_style.set_corner_radius_all(3)
	_card_bg_style.content_margin_left = 8
	_card_bg_style.content_margin_right = 8
	_card_bg_style.content_margin_top = 4
	_card_bg_style.content_margin_bottom = 4
	_card_box.add_theme_stylebox_override("panel", _card_bg_style)
	vbox.add_child(_card_box)

	var card_col: VBoxContainer = VBoxContainer.new()
	card_col.add_theme_constant_override("separation", 2)
	_card_box.add_child(card_col)

	_card_title_label = Label.new()
	_card_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_title_label.add_theme_font_override("font", FONT_BOLD)
	_card_title_label.add_theme_font_size_override("font_size", 9)
	_card_title_label.add_theme_color_override("font_color", Color(0.12, 0.14, 0.22, 1.0))
	card_col.add_child(_card_title_label)

	var sub_row: HBoxContainer = HBoxContainer.new()
	card_col.add_child(sub_row)

	_card_tag_label = Label.new()
	_card_tag_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_tag_label.add_theme_font_override("font", FONT_REG)
	_card_tag_label.add_theme_font_size_override("font_size", 7)
	_card_tag_label.add_theme_color_override("font_color", Color(0.32, 0.26, 0.20, 1.0))
	sub_row.add_child(_card_tag_label)

	_next_swatch = ColorRect.new()
	_next_swatch.custom_minimum_size = Vector2(8, 8)
	_next_swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sub_row.add_child(_next_swatch)

	_next_label = Label.new()
	_next_label.add_theme_font_override("font", FONT_REG)
	_next_label.add_theme_font_size_override("font_size", 7)
	_next_label.add_theme_color_override("font_color", Color(0.28, 0.24, 0.20, 1.0))
	sub_row.add_child(_next_label)

	_patience_bar = ProgressBar.new()
	_patience_bar.max_value = 1.0
	_patience_bar.value = 1.0
	_patience_bar.show_percentage = false
	_patience_bar.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(_patience_bar)

	var bins_row: HBoxContainer = HBoxContainer.new()
	bins_row.add_theme_constant_override("separation", 5)
	vbox.add_child(bins_row)

	var bin_defs: Array[Array] = [
		["archive", "[A] ARSIP"],
		["reject", "[S] TOLAK / SPAM"],
		["boss", "[D] KIRIM BOS"],
	]
	for bdef: Array in bin_defs:
		var bid: String = String(bdef[0])
		var btxt: String = String(bdef[1])
		var palette: Dictionary = BIN_COLORS.get(bid, BIN_COLORS["boss"]) as Dictionary
		var bg_col: Color = palette.get("bg", Color.WHITE) as Color
		var border_col: Color = palette.get("border", Color.GRAY) as Color
		var text_col: Color = palette.get("text", Color.BLACK) as Color

		var sb_n: StyleBoxFlat = StyleBoxFlat.new()
		sb_n.bg_color = bg_col
		sb_n.border_color = border_col
		sb_n.set_border_width_all(2)
		sb_n.set_corner_radius_all(3)
		sb_n.content_margin_left = 6
		sb_n.content_margin_top = 4
		sb_n.content_margin_right = 6
		sb_n.content_margin_bottom = 4

		var sb_a: StyleBoxFlat = StyleBoxFlat.new()
		sb_a.bg_color = bg_col
		sb_a.border_color = Color(0.10, 0.10, 0.12, 1.0)
		sb_a.set_border_width_all(3)
		sb_a.set_corner_radius_all(3)
		sb_a.content_margin_left = 6
		sb_a.content_margin_top = 4
		sb_a.content_margin_right = 6
		sb_a.content_margin_bottom = 4

		_bin_normal_styles[bid] = sb_n
		_bin_active_styles[bid] = sb_a

		var btn: Button = Button.new()
		btn.text = btxt
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_override("font", FONT_BOLD)
		btn.add_theme_font_size_override("font_size", 7)
		btn.add_theme_color_override("font_color", text_col)
		btn.add_theme_color_override("font_hover_color", text_col)
		btn.add_theme_color_override("font_pressed_color", text_col)
		btn.add_theme_stylebox_override("normal", sb_n)
		btn.add_theme_stylebox_override("hover", sb_a)
		btn.add_theme_stylebox_override("pressed", sb_a)
		btn.pressed.connect(submit_bin.bind(bid))
		bins_row.add_child(btn)
		_bin_buttons[bid] = btn

	_feedback_label = Label.new()
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_label.add_theme_font_override("font", FONT_REG)
	_feedback_label.add_theme_font_size_override("font_size", 7)
	vbox.add_child(_feedback_label)
