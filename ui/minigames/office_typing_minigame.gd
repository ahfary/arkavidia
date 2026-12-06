# OfficeTypingMinigame: key-sequence "Revisi & Ketik Cepat" minigame for Office Stage 3/5, Overtime, and Kos Freelance Desk.
class_name OfficeTypingMinigame
extends CanvasLayer

signal round_completed(rounds_done: int, combo: int)
signal completed(total_rounds: int, total_earned: int)
signal cancelled()

const PANEL_TEX: Texture2D = preload("res://assets/ui/dialogue_panel_9patch.png")
const BTN_NORMAL_TEX: Texture2D = preload("res://assets/ui/choice_button_normal_9patch.png")
const BTN_ACTIVE_TEX: Texture2D = preload("res://assets/ui/choice_button_active_9patch.png")
const FONT_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const FONT_REG: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")

const KEYS_POOL: Array[String] = ["W", "A", "S", "D", "E", "R"]
const TASK_PROMPTS: Array[String] = [
	"Revisi Anggaran Q4",
	"Audit Draft Kontrak",
	"Rapiin Slide Klien",
	"Kode Fitur Freelance",
	"Rekap Catatan Rapat",
	"Balas Email Prioritas",
]

var _active: bool = false
var _title_str: String = "Revisi & Ketik Cepat"
var _mode: String = "story"
var _rounds_target: int = 2
var _rounds_done: int = 0
var _seq_len: int = 4
var _sequence: Array[String] = []
var _seq_index: int = 0
var _combo: int = 0
var _base_payout: int = 0
var _total_earned: int = 0
var _is_overtime: bool = false
var _base_round_time: float = 9.0
var _round_time_max: float = 9.0
var _round_time_rem: float = 9.0
var _input_guard: float = 0.0
var _current_prompt: String = ""

var _on_round_cb: Callable = Callable()
var _on_complete_cb: Callable = Callable()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _panel: PanelContainer = null
var _title_label: Label = null
var _combo_label: Label = null
var _prompt_label: Label = null
var _seq_box: HBoxContainer = null
var _timer_bar: ProgressBar = null
var _feedback_label: Label = null
var _slot_buttons: Array[Button] = []

var _style_card: StyleBoxTexture = null
var _style_key_wait: StyleBoxFlat = null
var _style_key_next: StyleBoxFlat = null
var _style_key_done: StyleBoxFlat = null
var _style_key_miss: StyleBoxFlat = null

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
	_round_time_rem = maxf(0.0, _round_time_rem - delta * slow_mult)
	if _timer_bar != null and _round_time_max > 0.0:
		_timer_bar.value = _round_time_rem / _round_time_max
	if _round_time_rem <= 0.0:
		_combo = 0
		_start_next_round()
		_set_feedback("Waktu baris habis — ketik urutan baru!", Color(0.76, 0.34, 0.10, 1.0))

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
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo:
			var kid: String = _keycode_to_id(kev.keycode)
			if not kid.is_empty():
				get_viewport().set_input_as_handled()
				submit_key(kid)

func is_active() -> bool:
	return _active

func open_typing_minigame(config: Dictionary) -> void:
	_active = true
	_title_str = String(config.get("title", "Revisi & Ketik Cepat"))
	_mode = String(config.get("mode", "story"))
	_rounds_target = maxi(1, int(config.get("rounds_target", 2)))
	_seq_len = clampi(int(config.get("seq_len", 4)), 3, 6)
	_rounds_done = 0
	_combo = 0
	_base_payout = int(config.get("payout_per_round", 0))
	_total_earned = 0
	_is_overtime = bool(config.get("is_overtime", false))
	_base_round_time = maxf(4.0, float(config.get("round_time", 9.0)))
	_on_round_cb = config.get("on_round", Callable()) as Callable
	_on_complete_cb = config.get("on_complete", Callable()) as Callable
	_input_guard = 0.14

	if GameState != null:
		GameState.minigame_active = true

	_start_next_round()
	_set_feedback("Tekan tombol [W A S D E R] sesuai urutan kiri -> kanan!", Color(0.20, 0.26, 0.38, 1.0))
	show()

func close_minigame() -> void:
	_active = false
	_on_round_cb = Callable()
	_on_complete_cb = Callable()
	if GameState != null:
		GameState.minigame_active = false
	hide()

func get_state() -> Dictionary:
	var exp_key: String = _sequence[_seq_index] if _seq_index >= 0 and _seq_index < _sequence.size() else ""
	return {
		"active": _active,
		"rounds_done": _rounds_done,
		"rounds_target": _rounds_target,
		"expected_key": exp_key,
		"seq_index": _seq_index,
		"sequence": _sequence.duplicate(),
		"combo": _combo,
		"earned": _total_earned,
		"time_rem": _round_time_rem,
	}

func submit_key(key_id: String) -> bool:
	if not _active or _seq_index < 0 or _seq_index >= _sequence.size():
		return false
	var upper: String = key_id.to_upper()
	var expected: String = _sequence[_seq_index]
	if upper == expected:
		_combo += 1
		_seq_index += 1
		if _seq_index >= _sequence.size():
			_rounds_done += 1
			if AudioManager != null:
				AudioManager.play_sfx_id("puzzle_ok", -2.0, 0.04)
			if _base_payout > 0:
				var mult: float = GameState.get_payout_multiplier(_mode) if GameState != null else 1.0
				_total_earned += int(round(float(_base_payout + mini(_combo, 8) * 400) * mult))
			var round_cb: Callable = _on_round_cb
			var complete_cb: Callable = _on_complete_cb
			var done: bool = _rounds_done >= _rounds_target
			if round_cb.is_valid():
				round_cb.call()
			round_completed.emit(_rounds_done, _combo)
			if done:
				var payout: int = _total_earned
				if GameState != null:
					if payout > 0:
						GameState.add_money(payout, "office_typing")
					if _mode == "freelance":
						GameState.record_freelance_session()
						GameState.add_work_stress(1)
					elif _is_overtime:
						GameState.record_part_time_shift()
						if not bool(GameState.get_flag("rina_favor_done", false)):
							GameState.add_work_stress(1)
					if (_is_overtime or _mode == "freelance") and GameState.has_buff("kopi_instan"):
						GameState.consume_buff("kopi_instan")
				close_minigame()
				if complete_cb.is_valid():
					complete_cb.call()
				completed.emit(_rounds_done, payout)
			else:
				_input_guard = 0.08
				_start_next_round()
				_set_feedback("Revisi beres! (%d/%d) Combo x%d" % [_rounds_done, _rounds_target, _combo], Color(0.12, 0.48, 0.18, 1.0))
		else:
			if AudioManager != null:
				AudioManager.play_typing_key_burst()
			_refresh_ui()
			_set_feedback("Tepat! Lanjut [%s]" % _sequence[_seq_index], Color(0.14, 0.44, 0.22, 1.0))
		return true

	if GameState != null:
		var shield_used: String = GameState.consume_mistake_shield()
		if not shield_used.is_empty():
			_set_feedback("Perisai Fokus menahan salah ketik!", Color(0.18, 0.46, 0.72, 1.0))
			return true

	_combo = 0
	_seq_index = 0
	_input_guard = 0.14
	if AudioManager != null:
		AudioManager.play_sfx_id("puzzle_error", -2.0, 0.04)
	_refresh_ui(true)
	_set_feedback("Typo! Ulang dari huruf pertama [%s]" % _sequence[0], Color(0.72, 0.16, 0.16, 1.0))
	return false

func _start_next_round() -> void:
	_sequence.clear()
	for _i: int in range(_seq_len):
		_sequence.append(KEYS_POOL[_rng.randi_range(0, KEYS_POOL.size() - 1)])
	_seq_index = 0
	_current_prompt = TASK_PROMPTS[_rng.randi_range(0, TASK_PROMPTS.size() - 1)]
	var t_mult: float = GameState.get_minigame_time_multiplier() if GameState != null else 1.0
	_round_time_max = _base_round_time * t_mult
	_round_time_rem = _round_time_max
	if _timer_bar != null:
		_timer_bar.value = 1.0
	_rebuild_keycap_slots()
	_refresh_ui()

func _rebuild_keycap_slots() -> void:
	if _seq_box == null:
		return
	for ch: Node in _seq_box.get_children():
		_seq_box.remove_child(ch)
		ch.queue_free()
	_slot_buttons.clear()

	for i: int in range(_sequence.size()):
		var kid: String = _sequence[i]
		var btn: Button = Button.new()
		btn.text = kid
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(36, 30)
		btn.add_theme_font_override("font", FONT_BOLD)
		btn.add_theme_font_size_override("font_size", 10)
		btn.add_theme_color_override("font_color", Color(0.16, 0.12, 0.08, 1.0))
		btn.pressed.connect(_on_slot_btn_pressed.bind(kid))
		_seq_box.add_child(btn)
		_slot_buttons.append(btn)

func _on_slot_btn_pressed(kid: String) -> void:
	submit_key(kid)

func _refresh_ui(flash_miss: bool = false) -> void:
	if _title_label != null:
		_title_label.text = "%s (%d/%d)" % [_title_str, _rounds_done, _rounds_target]
	if _combo_label != null:
		var focus_tag: String = " [Q] Fokus" if (TimeManager != null and TimeManager.is_slow_mo_active()) else ""
		_combo_label.text = "Combo x%d%s" % [_combo, focus_tag]
	if _prompt_label != null:
		_prompt_label.text = "Tugas: %s" % _current_prompt
	for i: int in range(_slot_buttons.size()):
		var btn: Button = _slot_buttons[i]
		if btn == null:
			continue
		if i < _seq_index:
			btn.add_theme_stylebox_override("normal", _style_key_done)
		elif i == _seq_index:
			btn.add_theme_stylebox_override("normal", _style_key_miss if flash_miss else _style_key_next)
		else:
			btn.add_theme_stylebox_override("normal", _style_key_wait)

func _keycode_to_id(code: int) -> String:
	match code:
		KEY_W:
			return "W"
		KEY_A:
			return "A"
		KEY_S:
			return "S"
		KEY_D:
			return "D"
		KEY_E:
			return "E"
		KEY_R:
			return "R"
		_:
			return ""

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

	_style_key_wait = StyleBoxFlat.new()
	_style_key_wait.bg_color = Color(0.92, 0.88, 0.80, 1.0)
	_style_key_wait.border_color = Color(0.55, 0.44, 0.30, 1.0)
	_style_key_wait.set_border_width_all(2)
	_style_key_wait.set_corner_radius_all(4)

	_style_key_next = _style_key_wait.duplicate() as StyleBoxFlat
	_style_key_next.bg_color = Color(0.99, 0.85, 0.38, 1.0)
	_style_key_next.border_color = Color(0.45, 0.24, 0.04, 1.0)
	_style_key_next.set_border_width_all(3)

	_style_key_done = _style_key_wait.duplicate() as StyleBoxFlat
	_style_key_done.bg_color = Color(0.60, 0.90, 0.64, 1.0)
	_style_key_done.border_color = Color(0.14, 0.48, 0.20, 1.0)

	_style_key_miss = _style_key_wait.duplicate() as StyleBoxFlat
	_style_key_miss.bg_color = Color(0.96, 0.56, 0.56, 1.0)
	_style_key_miss.border_color = Color(0.62, 0.14, 0.14, 1.0)

func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.offset_left = -190
	_panel.offset_top = -156
	_panel.offset_right = 190
	_panel.offset_bottom = -20
	_panel.add_theme_stylebox_override("panel", _style_card)
	add_child(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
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

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_override("font", FONT_BOLD)
	_prompt_label.add_theme_font_size_override("font_size", 8)
	_prompt_label.add_theme_color_override("font_color", Color(0.18, 0.22, 0.34, 1.0))
	vbox.add_child(_prompt_label)

	var center_row: CenterContainer = CenterContainer.new()
	vbox.add_child(center_row)

	_seq_box = HBoxContainer.new()
	_seq_box.add_theme_constant_override("separation", 6)
	center_row.add_child(_seq_box)

	_timer_bar = ProgressBar.new()
	_timer_bar.max_value = 1.0
	_timer_bar.value = 1.0
	_timer_bar.show_percentage = false
	_timer_bar.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(_timer_bar)

	_feedback_label = Label.new()
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_label.add_theme_font_override("font", FONT_REG)
	_feedback_label.add_theme_font_size_override("font_size", 7)
	vbox.add_child(_feedback_label)
