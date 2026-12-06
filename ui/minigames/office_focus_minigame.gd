# OfficeFocusMinigame: "Audit Angka & Prioritas" timing lock minigame with Green Zone & Gold Core bonus.
class_name OfficeFocusMinigame
extends CanvasLayer

signal hit_scored(hits: int, is_gold: bool)
signal completed(total_hits: int, total_earned: int)
signal cancelled()

const PANEL_TEX: Texture2D = preload("res://assets/ui/dialogue_panel_9patch.png")
const FONT_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const FONT_REG: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")

const AUDIT_TOPICS: Array[String] = [
	"Audit Angka Keuangan",
	"Sinkronisasi Slide Tim",
	"Verifikasi Prioritas Bos",
	"Tinjau Anggaran Mingguan",
]

var _active: bool = false
var _title_str: String = "Audit Prioritas"
var _mode: String = "story"
var _target_hits: int = 3
var _hits_done: int = 0
var _combo: int = 0
var _payout_per_hit: int = 0
var _total_earned: int = 0
var _is_overtime: bool = false

var _cursor_t: float = 0.0
var _dir: float = 1.0
var _base_speed: float = 1.25
var _zone_start: float = 0.34
var _zone_width: float = 0.26
var _gold_start: float = 0.43
var _gold_width: float = 0.08
var _input_guard: float = 0.0

var _on_hit_cb: Callable = Callable()
var _on_complete_cb: Callable = Callable()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _panel: PanelContainer = null
var _title_label: Label = null
var _combo_label: Label = null
var _track: ColorRect = null
var _green_zone: ColorRect = null
var _gold_zone: ColorRect = null
var _cursor: ColorRect = null
var _lock_btn: Button = null
var _feedback_label: Label = null
var _style_card: StyleBoxTexture = null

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
	var buff_slow: float = 1.0
	if GameState != null:
		if GameState.has_buff("kopi_instan"):
			buff_slow *= 0.80
		if GameState.has_buff("bangun_segar"):
			buff_slow *= 0.88
	_cursor_t += _dir * _base_speed * buff_slow * slow_mult * delta
	if _cursor_t >= 1.0:
		_cursor_t = 1.0
		_dir = -1.0
	elif _cursor_t <= 0.0:
		_cursor_t = 0.0
		_dir = 1.0
	_layout_bar()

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
	if (event.is_action_pressed("attack") or event.is_action_pressed("skip_dialogue") or event.is_action_pressed("interact")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		attempt_lock()

func is_active() -> bool:
	return _active

func open_focus_minigame(config: Dictionary) -> void:
	_active = true
	_title_str = String(config.get("title", AUDIT_TOPICS[_rng.randi_range(0, AUDIT_TOPICS.size() - 1)]))
	_mode = String(config.get("mode", "story"))
	_target_hits = maxi(1, int(config.get("target_hits", 3)))
	_hits_done = 0
	_combo = 0
	_payout_per_hit = int(config.get("payout_per_hit", 0))
	_total_earned = 0
	_is_overtime = bool(config.get("is_overtime", false))
	_base_speed = maxf(0.65, float(config.get("speed", 1.25)))
	var base_w: float = clampf(float(config.get("zone_width", 0.26)), 0.14, 0.45)
	if GameState != null:
		if GameState.has_buff("fokus_tajam"):
			base_w = minf(0.48, base_w * 1.35)
		if GameState.has_room_upgrade("lampu_belajar"):
			base_w = minf(0.48, base_w * 1.15)
	_zone_width = base_w
	_cursor_t = 0.05
	_dir = 1.0
	_input_guard = 0.14
	_on_hit_cb = config.get("on_hit", Callable()) as Callable
	_on_complete_cb = config.get("on_complete", Callable()) as Callable

	if GameState != null:
		GameState.minigame_active = true

	_randomize_zone()
	_refresh_labels()
	_set_feedback("Tekan [Space / E] tepat di Zona Hijau (Emas = Bonus +2 Combo!)", Color(0.20, 0.25, 0.36, 1.0))
	show()

func close_minigame() -> void:
	_active = false
	_on_hit_cb = Callable()
	_on_complete_cb = Callable()
	if GameState != null:
		GameState.minigame_active = false
	hide()

func get_state() -> Dictionary:
	return {
		"active": _active,
		"hits": _hits_done,
		"target_hits": _target_hits,
		"cursor_t": _cursor_t,
		"zone_start": _zone_start,
		"zone_width": _zone_width,
		"gold_start": _gold_start,
		"gold_width": _gold_width,
		"combo": _combo,
		"earned": _total_earned,
	}

func attempt_lock() -> bool:
	if not _active:
		return false
	var in_gold: bool = _cursor_t >= (_gold_start - 0.015) and _cursor_t <= (_gold_start + _gold_width + 0.015)
	var in_green: bool = _cursor_t >= (_zone_start - 0.025) and _cursor_t <= (_zone_start + _zone_width + 0.025)
	if in_green or in_gold:
		_combo += 2 if in_gold else 1
		_hits_done += 1
		if AudioManager != null:
			AudioManager.play_sfx_id("puzzle_ok", -2.0, 0.08)
		if _payout_per_hit > 0:
			var mult: float = GameState.get_payout_multiplier(_mode) if GameState != null else 1.0
			var hit_pay: int = _payout_per_hit + (2500 if in_gold else 0) + mini(_combo, 6) * 400
			_total_earned += int(round(float(hit_pay) * mult))
		var hit_cb: Callable = _on_hit_cb
		var complete_cb: Callable = _on_complete_cb
		var done: bool = _hits_done >= _target_hits
		if hit_cb.is_valid():
			hit_cb.call()
		hit_scored.emit(_hits_done, in_gold)

		if done:
			var payout: int = _total_earned
			if GameState != null:
				if payout > 0:
					GameState.add_money(payout, "office_focus")
				if _is_overtime:
					GameState.record_part_time_shift()
					if not bool(GameState.get_flag("rina_favor_done", false)):
						GameState.add_work_stress(1)
					if GameState.has_buff("kopi_instan"):
						GameState.consume_buff("kopi_instan")
			close_minigame()
			if complete_cb.is_valid():
				complete_cb.call()
			completed.emit(_hits_done, payout)
		else:
			_input_guard = 0.09
			_randomize_zone()
			_refresh_labels()
			if in_gold:
				_set_feedback("CORE EMAS! Presisi Tinggi (%d/%d)" % [_hits_done, _target_hits], Color(0.64, 0.42, 0.04, 1.0))
			else:
				_set_feedback("Pas! Audit beres (%d/%d)" % [_hits_done, _target_hits], Color(0.12, 0.48, 0.18, 1.0))
		return true

	if GameState != null:
		var shield_used: String = GameState.consume_mistake_shield()
		if not shield_used.is_empty():
			_input_guard = 0.12
			_set_feedback("Perisai Fokus menahan geseran kursor!", Color(0.18, 0.46, 0.72, 1.0))
			return true

	_combo = 0
	_input_guard = 0.18
	if AudioManager != null:
		AudioManager.play_sfx_id("puzzle_error", -2.0, 0.04)
	_refresh_labels()
	_set_feedback("Meleset! Fokus di area hijau/emas.", Color(0.70, 0.16, 0.16, 1.0))
	return false

func _randomize_zone() -> void:
	var max_start: float = maxf(0.14, 0.86 - _zone_width)
	_zone_start = _rng.randf_range(0.14, max_start)
	_gold_width = clampf(_zone_width * 0.28, 0.05, 0.10)
	_gold_start = _zone_start + (_zone_width - _gold_width) * 0.5
	_layout_bar()

func _layout_bar() -> void:
	if _track == null:
		return
	var track_w: float = _track.size.x if _track.size.x > 10.0 else _track.custom_minimum_size.x
	if _green_zone != null:
		_green_zone.offset_left = _zone_start * track_w
		_green_zone.offset_right = (_zone_start + _zone_width) * track_w
	if _gold_zone != null:
		_gold_zone.offset_left = _gold_start * track_w
		_gold_zone.offset_right = (_gold_start + _gold_width) * track_w
	if _cursor != null:
		var c_left: float = clampf(_cursor_t * track_w - 2.5, 0.0, maxf(0.0, track_w - 5.0))
		_cursor.offset_left = c_left
		_cursor.offset_right = c_left + 5.0

func _refresh_labels() -> void:
	if _title_label != null:
		_title_label.text = "%s (%d/%d)" % [_title_str, _hits_done, _target_hits]
	if _combo_label != null:
		var focus_tag: String = " [Q] Fokus" if (TimeManager != null and TimeManager.is_slow_mo_active()) else ""
		_combo_label.text = "Combo x%d%s" % [_combo, focus_tag]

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

func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.offset_left = -190
	_panel.offset_top = -148
	_panel.offset_right = 190
	_panel.offset_bottom = -20
	_panel.add_theme_stylebox_override("panel", _style_card)
	add_child(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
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

	_track = ColorRect.new()
	_track.custom_minimum_size = Vector2(340, 22)
	_track.color = Color(0.20, 0.16, 0.12, 1.0)
	vbox.add_child(_track)

	_green_zone = ColorRect.new()
	_green_zone.color = Color(0.32, 0.80, 0.44, 0.88)
	_green_zone.offset_top = 2
	_green_zone.offset_bottom = 20
	_track.add_child(_green_zone)

	_gold_zone = ColorRect.new()
	_gold_zone.color = Color(0.98, 0.82, 0.24, 0.96)
	_gold_zone.offset_top = 1
	_gold_zone.offset_bottom = 21
	_track.add_child(_gold_zone)

	_cursor = ColorRect.new()
	_cursor.color = Color(1.0, 1.0, 1.0, 1.0)
	_cursor.offset_top = -1
	_cursor.offset_bottom = 23
	_track.add_child(_cursor)

	_lock_btn = Button.new()
	_lock_btn.text = "[Space / E / Klik] KUNCI PRIORITAS"
	_lock_btn.focus_mode = Control.FOCUS_NONE
	MenuStyles.style_menu_button(_lock_btn, 7)
	_lock_btn.pressed.connect(attempt_lock)
	vbox.add_child(_lock_btn)

	_feedback_label = Label.new()
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_label.add_theme_font_override("font", FONT_REG)
	_feedback_label.add_theme_font_size_override("font_size", 7)
	vbox.add_child(_feedback_label)
