# Stage 5 Storm Scene: Completion-driven Biggest Storm ("Complete 1 -> Add 2"), gentle & angry
# shakes + red stress tint, exhaustion pause, blue soul-Laura auto-triage, calm core work with
# healthy boundaries, right-side Boss BS-5 check, and transition back home.
extends StageArea

signal triage_confirmed()

const BG_OFFICE: Texture2D = preload("res://assets/backgrounds/bg_office_workspace_morning.png")
const BG_OFFICE_EVENING: Texture2D = preload("res://assets/backgrounds/bg_office_workspace_evening.png")
const BG_OFFICE_NIGHT: Texture2D = preload("res://assets/backgrounds/bg_office_workspace_night.png")
const FORMAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_extra_frames.tres")
const CASUAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_casual_extra_frames.tres")
const FONT_REG: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")
const FONT_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const OFFICE_SORT_SCENE = preload("res://ui/minigames/office_sort_minigame.gd")
const OFFICE_TYPING_SCENE = preload("res://ui/minigames/office_typing_minigame.gd")
const OFFICE_FOCUS_SCENE = preload("res://ui/minigames/office_focus_minigame.gd")
const PANEL_TEX: Texture2D = preload("res://assets/ui/dialogue_panel_9patch.png")
const BTN_NORMAL_TEX: Texture2D = preload("res://assets/ui/choice_button_normal_9patch.png")
const BTN_ACTIVE_TEX: Texture2D = preload("res://assets/ui/choice_button_active_9patch.png")

const LIGHT_MORNING: Color = Color(1.0, 1.0, 1.0, 1.0)
const LIGHT_EXHAUSTED: Color = Color(0.76, 0.78, 0.86, 1.0)
const LIGHT_SOUL_BLUE: Color = Color(0.82, 0.90, 1.0, 1.0)
const LIGHT_CALM_AFTERNOON: Color = Color(1.0, 0.93, 0.84, 1.0)

const TASK_KEYS: Array[String] = [
	"UI_S5_TASK_1",
	"UI_S5_TASK_2",
	"UI_S5_TASK_3",
	"UI_S5_TASK_4",
	"UI_S5_TASK_5",
	"UI_S5_TASK_6",
	"UI_S5_TASK_7",
	"UI_S5_TASK_8",
	"UI_S5_TASK_9",
	"UI_S5_TASK_10",
	"UI_S5_TASK_11",
	"UI_S5_TASK_12",
	"UI_S5_TASK_13",
]

const _STORM_WAVE_PAIRS: Array = [
	[{"key": "UI_S5_TASK_2", "core": true}, {"key": "UI_S5_TASK_4", "core": false}],
	[{"key": "UI_S5_TASK_3", "core": true}, {"key": "UI_S5_TASK_6", "core": false}],
	[{"key": "UI_S5_TASK_5", "core": false}, {"key": "UI_S5_TASK_7", "core": false}],
	[{"key": "UI_S5_TASK_8", "core": false}, {"key": "UI_S5_TASK_9", "core": false}],
	[{"key": "UI_S5_TASK_10", "core": false}, {"key": "UI_S5_TASK_11", "core": false}],
	[{"key": "UI_S5_TASK_12", "core": false}, {"key": "UI_S5_TASK_13", "core": false}],
]

const NOTIF_KEYS: Array[String] = [
	"UI_S5_NOTIF_1",
	"UI_S5_NOTIF_2",
	"UI_S5_NOTIF_3",
	"UI_S5_NOTIF_4",
	"UI_S5_NOTIF_5",
]

@onready var background: Sprite2D = $Background
@onready var time_modulate: CanvasModulate = get_node_or_null("TimeModulate") as CanvasModulate
@onready var player: CharacterBody2D = $CharacterBody2D
@onready var player_anim: AnimatedSprite2D = $CharacterBody2D/AnimatedSprite2D
@onready var extra_anim: AnimatedSprite2D = get_node_or_null("CharacterBody2D/ExtraActionSprite") as AnimatedSprite2D
@onready var hand_glow_light: Polygon2D = get_node_or_null("CharacterBody2D/HandGlowLight") as Polygon2D
@onready var camera: Camera2D = get_node_or_null("CharacterBody2D/Camera2D") as Camera2D
@onready var dimas_actor: AnimatedSprite2D = get_node_or_null("DimasActor") as AnimatedSprite2D
@onready var coworker_actor: AnimatedSprite2D = get_node_or_null("CoworkerActor") as AnimatedSprite2D
@onready var rekan_b_actor: AnimatedSprite2D = get_node_or_null("RekanBActor") as AnimatedSprite2D
@onready var boss_actor: AnimatedSprite2D = get_node_or_null("BossActor") as AnimatedSprite2D
@onready var laura_soul: Node2D = get_node_or_null("LauraSoulEntity") as Node2D
@onready var laura_soul_anim: AnimatedSprite2D = get_node_or_null("LauraSoulEntity/AnimatedSprite2D") as AnimatedSprite2D
@onready var laura_soul_aura: Polygon2D = get_node_or_null("LauraSoulEntity/SoulAura") as Polygon2D
@onready var laura_soul_wisps: Node2D = get_node_or_null("LauraSoulEntity/SoulWisps") as Node2D
@onready var messy_papers: Node2D = get_node_or_null("MessyPapers") as Node2D

@onready var spot_admin_desk: Interactable = $Spots/SpotAdminDesk
@onready var spot_dimas_desk: Interactable = $Spots/SpotDimasDesk
@onready var spot_mc_desk: Interactable = $Spots/SpotMCDesk
@onready var spot_rina_desk: Interactable = $Spots/SpotRinaDesk
@onready var spot_rekan_b_desk: Interactable = $Spots/SpotRekanBDesk

@onready var stress_tint: ColorRect = get_node_or_null("StormHUD/StressTintRect") as ColorRect
@onready var status_panel: PanelContainer = get_node_or_null("StormHUD/WorkStatusPanel") as PanelContainer
@onready var status_label: Label = get_node_or_null("StormHUD/WorkStatusPanel/Margin/StatusLabel") as Label
@onready var tasklist_panel: PanelContainer = get_node_or_null("StormHUD/TaskListPanel") as PanelContainer
@onready var tasklist_header: Label = get_node_or_null("StormHUD/TaskListPanel/Margin/VBox/HeaderLabel") as Label
@onready var task_rows_box: VBoxContainer = get_node_or_null("StormHUD/TaskListPanel/Margin/VBox/TaskRows") as VBoxContainer
@onready var notif_stack: VBoxContainer = get_node_or_null("StormHUD/NotifStack") as VBoxContainer
@onready var mg_panel: PanelContainer = get_node_or_null("StormHUD/WorkMinigamePanel") as PanelContainer
@onready var mg_title_label: Label = get_node_or_null("StormHUD/WorkMinigamePanel/Margin/VBox/HeaderRow/MinigameTitle") as Label
@onready var mg_hint_label: Label = get_node_or_null("StormHUD/WorkMinigamePanel/Margin/VBox/HeaderRow/MinigameHint") as Label
@onready var mg_bar_track: ColorRect = get_node_or_null("StormHUD/WorkMinigamePanel/Margin/VBox/BarTrack") as ColorRect
@onready var mg_green_zone: ColorRect = get_node_or_null("StormHUD/WorkMinigamePanel/Margin/VBox/BarTrack/GreenZone") as ColorRect
@onready var mg_cursor: ColorRect = get_node_or_null("StormHUD/WorkMinigamePanel/Margin/VBox/BarTrack/Cursor") as ColorRect
@onready var mg_feedback_label: Label = get_node_or_null("StormHUD/WorkMinigamePanel/Margin/VBox/FeedbackLabel") as Label

@onready var triage_overlay: PanelContainer = get_node_or_null("StormHUD/TriageOverlay") as PanelContainer
@onready var triage_title_label: Label = get_node_or_null("StormHUD/TriageOverlay/Margin/VBox/TitleLabel") as Label
@onready var triage_hint_label: Label = get_node_or_null("StormHUD/TriageOverlay/Margin/VBox/HintLabel") as Label
@onready var triage_items_box: VBoxContainer = get_node_or_null("StormHUD/TriageOverlay/Margin/VBox/ItemsBox") as VBoxContainer
@onready var triage_warn_label: Label = get_node_or_null("StormHUD/TriageOverlay/Margin/VBox/WarnLabel") as Label
@onready var triage_confirm_btn: Button = get_node_or_null("StormHUD/TriageOverlay/Margin/VBox/ConfirmBtn") as Button
@onready var quest_hud: CanvasLayer = get_node_or_null("QuestHUD") as CanvasLayer

var _storm_phase: int = 1
var _storm_tasks: Array[Dictionary] = []
var _storm_completions: int = 0
var _notif_idx: int = 0
var _escalation_beat_shown: bool = false
var _resolving_sequence: bool = false
var _ambient_shake: float = 0.0
var _pulse_shake_timer: float = 0.0
var _base_red_alpha: float = 0.0
var _soul_float_t: float = 0.0

# Calm Phase 3 completion flags.
var _calm_mc_hits: int = 0
var _calm_admin_done: bool = false
var _calm_boundary_done: bool = false

# Interactive / Laura-driven Triage UI state.
var _triage_active: bool = false
var _triage_items: Array[Dictionary] = []
var _triage_buttons: Array[Button] = []

# Work timing-bar minigame state.
var _minigame_active: bool = false
var _mg_title: String = ""
var _mg_hits_done: int = 0
var _mg_hits_needed: int = 2
var _mg_cursor_t: float = 0.0
var _mg_dir: float = 1.0
var _mg_speed: float = 1.0
var _mg_zone_start: float = 0.38
var _mg_zone_width: float = 0.24
var _mg_guard: float = 0.0
var _mg_on_hit: Callable = Callable()
var _mg_on_complete: Callable = Callable()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _sort_minigame: OfficeSortMinigame = null
var _typing_minigame: OfficeTypingMinigame = null
var _focus_minigame: OfficeFocusMinigame = null
var _coffee_calm_bonus: bool = false

func _ready() -> void:
	_rng.randomize()
	if not GameState.is_stage_5_active():
		GameState.start_stage_5(1)
	_storm_phase = clampi(int(GameState.get_flag("stage5_storm_phase", 1)), 1, 3)

	# Initialize storm task list synchronously so frame-1 assertions see 1 simple task immediately.
	if _storm_phase != 3:
		_storm_tasks = [{"key": "UI_S5_TASK_1", "core": true, "crossed": false}]
		_storm_completions = 0

	if background != null:
		background.texture = BG_OFFICE
	if dimas_actor != null:
		dimas_actor.play(&"sit_male")
	if coworker_actor != null:
		coworker_actor.play(&"sit_female")
	if rekan_b_actor != null:
		rekan_b_actor.flip_h = true
		rekan_b_actor.play(&"idle")
	if boss_actor != null:
		boss_actor.hide()
		boss_actor.flip_h = false
		boss_actor.position = Vector2(604.0, 272.0)
	if laura_soul != null:
		laura_soul.hide()
		laura_soul.modulate.a = 0.0
	if messy_papers != null:
		messy_papers.hide()
	if stress_tint != null:
		stress_tint.color = Color(0.85, 0.14, 0.12, 0.0)
	if status_panel != null:
		status_panel.hide()
	if tasklist_panel != null:
		tasklist_panel.hide()
	if mg_panel != null:
		mg_panel.hide()
	if triage_overlay != null:
		triage_overlay.hide()
	if triage_confirm_btn != null and not triage_confirm_btn.pressed.is_connected(confirm_triage):
		triage_confirm_btn.pressed.connect(confirm_triage)
	if time_modulate != null:
		time_modulate.color = LIGHT_MORNING

	if not GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.connect(_on_outfit_changed)
	_sync_extra_outfit()
	if _sort_minigame == null:
		_sort_minigame = OFFICE_SORT_SCENE.new()
		add_child(_sort_minigame)
	if _typing_minigame == null:
		_typing_minigame = OFFICE_TYPING_SCENE.new()
		add_child(_typing_minigame)
	if _focus_minigame == null:
		_focus_minigame = OFFICE_FOCUS_SCENE.new()
		add_child(_focus_minigame)
	_connect_spots()
	_disable_all_spots()

	await super._ready()

	if _storm_phase == 3:
		await _start_storm_calm_phase(true)
	else:
		await _start_storm_attempt_1()

func _exit_tree() -> void:
	if GameState != null:
		GameState.minigame_active = false
		if _triage_active:
			GameState.menu_active = false

func _process(delta: float) -> void:
	if _minigame_active and not _resolving_sequence and not GameState.is_input_locked():
		if _mg_guard > 0.0:
			_mg_guard = maxf(0.0, _mg_guard - delta)
		var slow_mult: float = 0.42 if TimeManager.is_slow_mo_active() else 1.0
		_mg_cursor_t += _mg_dir * _mg_speed * delta * slow_mult
		if _mg_cursor_t >= 1.0:
			_mg_cursor_t = 1.0
			_mg_dir = -1.0
		elif _mg_cursor_t <= 0.0:
			_mg_cursor_t = 0.0
			_mg_dir = 1.0
		_mg_layout_bar()
		if mg_hint_label != null:
			mg_hint_label.text = GameState.translate_key("UI_S3_MG_SLOWMO", "[Q] Slow-Mo!") if TimeManager.is_slow_mo_active() else "[Space / E]"

	if _pulse_shake_timer > 0.0:
		_pulse_shake_timer = maxf(0.0, _pulse_shake_timer - delta)
	elif camera != null:
		if _ambient_shake > 0.0 and not _resolving_sequence:
			camera.offset = Vector2(
				_rng.randf_range(-_ambient_shake, _ambient_shake),
				_rng.randf_range(-_ambient_shake * 0.7, _ambient_shake * 0.7)
			)
		elif not _resolving_sequence and camera.offset != Vector2.ZERO:
			camera.offset = Vector2.ZERO

	if laura_soul != null and laura_soul.visible:
		_soul_float_t += delta
		var bob_y: float = -45.0 + sin(_soul_float_t * 2.2) * 3.0
		if laura_soul_anim != null:
			laura_soul_anim.position.y = bob_y
		if laura_soul_aura != null:
			laura_soul_aura.position.y = bob_y
		if laura_soul_wisps != null:
			laura_soul_wisps.position.y = bob_y
			var w_idx: int = 0
			for wisp: Node in laura_soul_wisps.get_children():
				if wisp is Node2D:
					var base_x: float = [-18.0, 20.0, 14.0][w_idx % 3]
					var base_wy: float = [-12.0, -20.0, 16.0][w_idx % 3]
					(wisp as Node2D).position = Vector2(
						base_x + cos(_soul_float_t * 1.9 + float(w_idx) * 2.1) * 3.5,
						base_wy + sin(_soul_float_t * 2.5 + float(w_idx) * 1.7) * 4.0
					)
				w_idx += 1

func _unhandled_input(event: InputEvent) -> void:
	if _restarting or _triage_active or GameState.is_input_locked():
		return
	if _minigame_active and not _resolving_sequence:
		if _mg_guard <= 0.0 and (event.is_action_pressed("attack") or event.is_action_pressed("skip_dialogue") or event.is_action_pressed("interact")) and not event.is_echo():
			get_viewport().set_input_as_handled()
			attempt_minigame_hit()
			return
		if event.is_action_pressed("pause") and not event.is_echo():
			get_viewport().set_input_as_handled()
			close_work_minigame()
			return
	super._unhandled_input(event)

# ---------------------------------------------------------------------------
# Work Timing-Bar Minigame
# ---------------------------------------------------------------------------
func is_minigame_active() -> bool:
	return (
		_minigame_active
		or (_sort_minigame != null and _sort_minigame.is_active())
		or (_typing_minigame != null and _typing_minigame.is_active())
		or (_focus_minigame != null and _focus_minigame.is_active())
	)

func open_work_minigame(
	title_str: String,
	needed_hits: int,
	speed: float,
	zone_width: float,
	on_hit: Callable = Callable(),
	on_complete: Callable = Callable()
) -> void:
	_minigame_active = true
	if GameState != null:
		GameState.minigame_active = true
	_mg_title = title_str
	_mg_hits_done = 0
	_mg_hits_needed = maxi(1, needed_hits)
	_mg_speed = maxf(0.35, speed)
	_mg_zone_width = clampf(zone_width, 0.12, 0.45)
	_mg_cursor_t = 0.0
	_mg_dir = 1.0
	_mg_guard = 0.15
	_mg_on_hit = on_hit
	_mg_on_complete = on_complete
	_mg_randomize_zone()
	_mg_update_labels(GameState.translate_key("UI_S3_MG_HINT", "Tekan [Space] / [E] di area hijau!"), Color(0.92, 0.95, 1.0, 1.0))
	_mg_layout_bar()
	if mg_panel != null:
		mg_panel.show()

func close_work_minigame() -> void:
	_minigame_active = false
	_mg_on_hit = Callable()
	_mg_on_complete = Callable()
	if _sort_minigame != null and _sort_minigame.is_active():
		_sort_minigame.close_minigame()
	if _typing_minigame != null and _typing_minigame.is_active():
		_typing_minigame.close_minigame()
	if _focus_minigame != null and _focus_minigame.is_active():
		_focus_minigame.close_minigame()
	if GameState != null:
		GameState.minigame_active = false
	if mg_panel != null:
		mg_panel.hide()

func _open_office_typing(
	title_str: String,
	rounds_needed: int,
	round_time: float,
	mode_id: String,
	payout_per_round: int,
	on_round: Callable,
	on_done: Callable
) -> void:
	if _typing_minigame != null:
		_typing_minigame.open_typing_minigame({
			"title": title_str,
			"rounds_target": rounds_needed,
			"round_time": round_time,
			"mode": mode_id,
			"payout_per_round": payout_per_round,
			"on_round": on_round,
			"on_complete": on_done,
		})
	else:
		open_work_minigame(title_str, rounds_needed, 1.0, 0.25, on_round, on_done)

func _open_office_focus(
	title_str: String,
	hits_needed: int,
	speed: float,
	zone_width: float,
	mode_id: String,
	payout_per_hit: int,
	on_hit: Callable,
	on_done: Callable
) -> void:
	if _focus_minigame != null:
		_focus_minigame.open_focus_minigame({
			"title": title_str,
			"target_hits": hits_needed,
			"speed": speed,
			"zone_width": zone_width,
			"mode": mode_id,
			"payout_per_hit": payout_per_hit,
			"on_hit": on_hit,
			"on_complete": on_done,
		})
	else:
		open_work_minigame(title_str, hits_needed, speed, zone_width, on_hit, on_done)

func _open_office_sort(
	title_str: String,
	cards_needed: int,
	card_time: float,
	mode_id: String,
	bonus_per_card: int,
	on_sorted: Callable,
	on_done: Callable
) -> void:
	if _sort_minigame != null:
		_sort_minigame.open_sort_minigame({
			"title": title_str,
			"target_cards": cards_needed,
			"card_time": card_time,
			"mode": mode_id,
			"bonus_per_card": bonus_per_card,
			"on_card_sorted": on_sorted,
			"on_complete": on_done,
		})
	else:
		open_work_minigame(title_str, cards_needed, 1.0, 0.25, on_sorted, on_done)

func attempt_minigame_hit() -> bool:
	if not _minigame_active:
		return false
	var hit: bool = _mg_cursor_t >= (_mg_zone_start - 0.025) and _mg_cursor_t <= (_mg_zone_start + _mg_zone_width + 0.025)
	if hit:
		_mg_hits_done += 1
		var hit_cb: Callable = _mg_on_hit
		var done_cb: Callable = _mg_on_complete
		var finished: bool = _mg_hits_done >= _mg_hits_needed
		if finished:
			close_work_minigame()
		else:
			_mg_guard = 0.10
			_mg_randomize_zone()
			var fmt_hit: String = GameState.translate_key("UI_S3_MG_HIT", "Pas! (%d/%d)")
			_mg_update_labels(fmt_hit % [_mg_hits_done, _mg_hits_needed], Color(0.55, 1.0, 0.65, 1.0))
			_mg_layout_bar()
		if hit_cb.is_valid():
			hit_cb.call()
		if finished and done_cb.is_valid():
			done_cb.call()
		return true

	_mg_guard = 0.22
	_mg_update_labels(GameState.translate_key("UI_S3_MG_MISS", "Melenceng! Coba lagi!"), Color(1.0, 0.58, 0.55, 1.0))
	return false

func _mg_randomize_zone() -> void:
	var max_start: float = maxf(0.16, 0.84 - _mg_zone_width)
	_mg_zone_start = _rng.randf_range(0.16, max_start)

func _mg_layout_bar() -> void:
	if mg_bar_track == null:
		return
	var track_w: float = mg_bar_track.size.x if mg_bar_track.size.x > 10.0 else mg_bar_track.custom_minimum_size.x
	if mg_green_zone != null:
		mg_green_zone.offset_left = _mg_zone_start * track_w
		mg_green_zone.offset_right = (_mg_zone_start + _mg_zone_width) * track_w
	if mg_cursor != null:
		var c_left: float = clampf(_mg_cursor_t * track_w - 2.5, 0.0, maxf(0.0, track_w - 5.0))
		mg_cursor.offset_left = c_left
		mg_cursor.offset_right = c_left + 5.0

func _mg_update_labels(feedback_text: String, feedback_color: Color) -> void:
	if mg_title_label != null:
		mg_title_label.text = "%s (%d/%d)" % [_mg_title, _mg_hits_done, _mg_hits_needed]
	if mg_feedback_label != null:
		mg_feedback_label.text = feedback_text
		mg_feedback_label.add_theme_color_override("font_color", feedback_color)

# ---------------------------------------------------------------------------
# Responsibility Triage UI (Interactive Helpers + Laura Soul Auto-Triage)
# ---------------------------------------------------------------------------
func is_triage_active() -> bool:
	return _triage_active

func open_triage_ui() -> void:
	_triage_active = true
	if GameState != null:
		GameState.menu_active = true
	_triage_items = [
		{"key": "UI_S5_TASK_1", "core": true, "crossed": false},
		{"key": "UI_S5_TASK_2", "core": true, "crossed": false},
		{"key": "UI_S5_TASK_3", "core": true, "crossed": false},
		{"key": "UI_S5_TASK_4", "core": false, "crossed": false},
		{"key": "UI_S5_TASK_6", "core": false, "crossed": false},
		{"key": "UI_S5_TASK_7", "core": false, "crossed": false},
	]
	if triage_title_label != null:
		triage_title_label.text = GameState.translate_key("UI_S5_TRIAGE_TITLE", "Pilah Tanggung Jawab")
	if triage_hint_label != null:
		triage_hint_label.text = GameState.translate_key("UI_S5_TRIAGE_HINT", "Coret 3 permintaan yang bukan kewajibanmu, lalu konfirmasi!")
	if triage_warn_label != null:
		triage_warn_label.text = ""
	if triage_confirm_btn != null:
		triage_confirm_btn.show()
		triage_confirm_btn.text = GameState.translate_key("UI_S5_TRIAGE_CONFIRM", "Lanjut Kerja Tenang")

	_rebuild_triage_buttons()
	_refresh_triage_ui()
	if triage_overlay != null:
		triage_overlay.show()

func toggle_triage_item(idx: int) -> bool:
	if not _triage_active or idx < 0 or idx >= _triage_items.size():
		return false
	var item: Dictionary = _triage_items[idx]
	if bool(item.get("core", false)):
		if triage_warn_label != null:
			triage_warn_label.text = GameState.translate_key("UI_S5_TRIAGE_CORE_WARN", "Ini memang tugas utamamu — jangan dicoret!")
		return false

	item["crossed"] = not bool(item.get("crossed", false))
	_triage_items[idx] = item
	if triage_warn_label != null:
		triage_warn_label.text = ""
	_refresh_triage_ui()
	return true

func is_triage_ready() -> bool:
	var extra_total: int = 0
	var extra_crossed: int = 0
	for item: Dictionary in _triage_items:
		if not bool(item.get("core", false)):
			extra_total += 1
			if bool(item.get("crossed", false)):
				extra_crossed += 1
	return extra_total > 0 and extra_crossed == extra_total

func confirm_triage() -> bool:
	if not _triage_active or not is_triage_ready():
		return false
	_triage_active = false
	if GameState != null:
		GameState.menu_active = false
	if triage_overlay != null:
		triage_overlay.hide()
	triage_confirmed.emit()
	return true

func run_laura_auto_triage(instant: bool = false) -> void:
	_triage_items = [
		{"key": "UI_S5_TASK_1", "core": true, "crossed": false},
		{"key": "UI_S5_TASK_2", "core": true, "crossed": false},
		{"key": "UI_S5_TASK_3", "core": true, "crossed": false},
	]
	var added_extras: Dictionary = {}
	for t: Dictionary in _storm_tasks:
		var t_key: String = String(t.get("key", ""))
		if not bool(t.get("core", false)) and not t_key.is_empty() and not added_extras.has(t_key):
			added_extras[t_key] = true
			_triage_items.append({"key": t_key, "core": false, "crossed": false})

	for fallback_key: String in ["UI_S5_TASK_4", "UI_S5_TASK_6", "UI_S5_TASK_7"]:
		if added_extras.size() >= 3:
			break
		if not added_extras.has(fallback_key):
			added_extras[fallback_key] = true
			_triage_items.append({"key": fallback_key, "core": false, "crossed": false})

	if triage_title_label != null:
		triage_title_label.text = GameState.translate_key("UI_S5_LAURA_SORT_TITLE", "Laura Memilah Tugas...")
	if triage_hint_label != null:
		triage_hint_label.text = GameState.translate_key("UI_S5_LAURA_SORT_HINT", "Laura mencoret permintaan yang bukan tanggung jawabmu.")
	if triage_warn_label != null:
		triage_warn_label.text = ""
	if triage_confirm_btn != null:
		triage_confirm_btn.hide()

	_rebuild_triage_buttons()
	_refresh_triage_ui()

	if instant:
		for i: int in range(_triage_items.size()):
			if not bool(_triage_items[i].get("core", false)):
				_triage_items[i]["crossed"] = true
		_storm_tasks = _triage_items.duplicate(true)
		_refresh_triage_ui()
		_refresh_task_list_from_items()
		if triage_overlay != null:
			triage_overlay.hide()
		if triage_confirm_btn != null:
			triage_confirm_btn.show()
		return

	if triage_overlay != null:
		triage_overlay.modulate.a = 0.0
		triage_overlay.show()
		var card_in: Tween = triage_overlay.create_tween()
		card_in.tween_property(triage_overlay, "modulate:a", 1.0, 0.35)
		await card_in.finished

	for i: int in range(_triage_items.size()):
		if bool(_triage_items[i].get("core", false)):
			continue
		await get_tree().create_timer(0.48).timeout
		_triage_items[i]["crossed"] = true
		_storm_tasks = _triage_items.duplicate(true)
		_refresh_triage_ui()
		_refresh_task_list_from_items()
		if i < _triage_buttons.size() and _triage_buttons[i] != null:
			var btn: Button = _triage_buttons[i]
			btn.modulate = Color(0.55, 0.88, 1.0, 1.0)
			var b_tw: Tween = btn.create_tween()
			b_tw.tween_property(btn, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.32)
		if laura_soul_aura != null:
			var aura_tw: Tween = laura_soul_aura.create_tween()
			aura_tw.tween_property(laura_soul_aura, "scale", Vector2(1.25, 1.25), 0.18).set_trans(Tween.TRANS_SINE)
			aura_tw.tween_property(laura_soul_aura, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_SINE)

	await get_tree().create_timer(0.65).timeout
	if triage_overlay != null:
		var card_out: Tween = triage_overlay.create_tween()
		card_out.tween_property(triage_overlay, "modulate:a", 0.0, 0.30)
		await card_out.finished
		triage_overlay.hide()
		triage_overlay.modulate.a = 1.0
	if triage_confirm_btn != null:
		triage_confirm_btn.show()

func _rebuild_triage_buttons() -> void:
	_triage_buttons.clear()
	if triage_items_box == null:
		return
	for child: Node in triage_items_box.get_children():
		triage_items_box.remove_child(child)
		child.queue_free()

	for i: int in range(_triage_items.size()):
		var btn: Button = Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_override("font", FONT_REG)
		btn.add_theme_font_size_override("font_size", 7)
		btn.pressed.connect(toggle_triage_item.bind(i))
		triage_items_box.add_child(btn)
		_triage_buttons.append(btn)

func _refresh_triage_ui() -> void:
	for i: int in range(mini(_triage_items.size(), _triage_buttons.size())):
		var item: Dictionary = _triage_items[i]
		var btn: Button = _triage_buttons[i]
		var base_label: String = GameState.translate_key(String(item.get("key", "")), String(item.get("key", "")))
		var is_core: bool = bool(item.get("core", false))
		var is_crossed: bool = bool(item.get("crossed", false))
		if is_core:
			btn.text = "[*] " + base_label
			btn.add_theme_color_override("font_color", Color(0.14, 0.34, 0.16, 1.0))
		elif is_crossed:
			btn.text = "[X] ~ %s ~" % base_label
			btn.add_theme_color_override("font_color", Color(0.32, 0.48, 0.68, 0.78))
		else:
			btn.text = "[ ] " + base_label
			btn.add_theme_color_override("font_color", Color(0.22, 0.14, 0.10, 1.0))

	if triage_confirm_btn != null:
		triage_confirm_btn.disabled = not is_triage_ready()

# ---------------------------------------------------------------------------
# Stage 5 Storm Phases (Simple 1 Task -> +2 Multiplication -> Exhaustion & Soul Laura -> Calm)
# ---------------------------------------------------------------------------
func _start_storm_attempt_1() -> void:
	_reset_storm_round(1)
	GameState.set_flag("stage5_phase", 1)
	GameState.set_flag("stage5_storm_phase", 1)
	Director.busy = true
	_set_hud_visible(false)

	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2(280.0, 224.0), Vector2(1.24, 1.24), 0.7)
	await DialogueManager.play_and_wait("stage5_bs1_intro")
	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.55)

	_set_hud_visible(true)
	QuestManager.force_start_quest("stage5_1_badai_kantor", true)
	_storm_tasks = [{"key": "UI_S5_TASK_1", "core": true, "crossed": false}]
	_storm_completions = 0
	_refresh_task_list_from_items()
	_configure_storm_spots_for_wave()
	if tasklist_panel != null:
		tasklist_panel.show()
	_update_storm_status_ui()
	Director.busy = false

func complete_storm_task_and_multiply(spot: Interactable = null) -> void:
	if _storm_tasks.size() > 0:
		var remove_idx: int = 0
		if _storm_completions >= 2:
			for i: int in range(_storm_tasks.size()):
				if not bool(_storm_tasks[i].get("core", false)):
					remove_idx = i
					break
		elif spot != null and (spot == spot_dimas_desk or spot == spot_rina_desk or spot == spot_rekan_b_desk):
			for i: int in range(_storm_tasks.size()):
				if not bool(_storm_tasks[i].get("core", false)):
					remove_idx = i
					break
		_storm_tasks.remove_at(remove_idx)

	var wave_idx: int = clampi(_storm_completions, 0, _STORM_WAVE_PAIRS.size() - 1)
	var pair: Array = _STORM_WAVE_PAIRS[wave_idx]
	for entry: Variant in pair:
		if entry is Dictionary:
			var d: Dictionary = entry as Dictionary
			_storm_tasks.append({
				"key": String(d.get("key", "")),
				"core": bool(d.get("core", false)),
				"crossed": false,
			})

	_storm_completions += 1

	var nkey: String = NOTIF_KEYS[_notif_idx % NOTIF_KEYS.size()]
	_notif_idx += 1
	_push_notif(GameState.translate_key(nkey, nkey))
	var coworkers: Array[AnimatedSprite2D] = [dimas_actor, coworker_actor, rekan_b_actor]
	var actor: AnimatedSprite2D = coworkers[_notif_idx % coworkers.size()]
	if actor != null:
		Director.show_actor_emote(actor, "!")

	if _storm_completions >= 3 and messy_papers != null:
		messy_papers.show()

	_configure_storm_spots_for_wave()
	_refresh_task_list_from_items()
	_update_storm_status_ui()

	if _storm_completions == 3:
		_ambient_shake = 0.75
	elif _storm_completions == 4:
		_ambient_shake = 1.25
		_trigger_mc_angry_pulse(1)
	elif _storm_completions == 5:
		_ambient_shake = 1.80
		if player_anim != null:
			player_anim.speed_scale = 0.85
		_trigger_mc_angry_pulse(2)
	elif _storm_completions >= 6:
		_ambient_shake = 2.15
		_trigger_mc_angry_pulse(3)

func _trigger_mc_angry_pulse(level: int) -> void:
	var lv: int = clampi(level, 1, 3)
	_base_red_alpha = [0.0, 0.07, 0.13, 0.18][lv]
	var flash_alpha: float = [0.0, 0.18, 0.28, 0.36][lv]

	if stress_tint != null:
		stress_tint.color = Color(0.85, 0.14, 0.12, flash_alpha)
		var red_tw: Tween = stress_tint.create_tween()
		red_tw.tween_property(stress_tint, "color:a", _base_red_alpha, 0.45).set_trans(Tween.TRANS_SINE)

	if camera != null:
		_pulse_shake_timer = 0.45
		Director.shake_camera(camera, 1.8 + float(lv) * 1.1, 0.32 + float(lv) * 0.05)

	if player != null:
		Director.show_actor_emote(player, "!")

	if player_anim != null:
		var shudder_tw: Tween = player_anim.create_tween()
		shudder_tw.tween_property(player_anim, "position:x", -3.5, 0.05)
		shudder_tw.tween_property(player_anim, "position:x", 3.5, 0.05)
		shudder_tw.tween_property(player_anim, "position:x", -3.0, 0.05)
		shudder_tw.tween_property(player_anim, "position:x", 2.5, 0.05)
		shudder_tw.tween_property(player_anim, "position:x", 0.0, 0.05)

func _play_exhaustion_and_laura_soul_beat() -> void:
	if _resolving_sequence:
		return
	_resolving_sequence = true
	_ambient_shake = 0.0
	_pulse_shake_timer = 0.0
	_base_red_alpha = 0.0
	close_work_minigame()
	_disable_all_spots()
	Director.busy = true
	if status_panel != null:
		status_panel.hide()
	_set_hud_visible(false)
	if TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()

	if camera != null:
		camera.offset = Vector2.ZERO
	if stress_tint != null:
		var red_out: Tween = stress_tint.create_tween()
		red_out.tween_property(stress_tint, "color:a", 0.0, 0.4)
	if background != null:
		background.texture = BG_OFFICE_NIGHT
	if time_modulate != null:
		var dim_tw: Tween = time_modulate.create_tween()
		dim_tw.tween_property(time_modulate, "color", LIGHT_EXHAUSTED, 0.6).set_trans(Tween.TRANS_SINE)

	# 1. MC freezes in exhaustion, slumping slightly with heavy breathing.
	if player != null:
		player.velocity = Vector2.ZERO
		Director.show_actor_emote(player, "...")
	if player_anim != null:
		player_anim.speed_scale = 0.55
		player_anim.play(&"idle")
		var slump_tw: Tween = player_anim.create_tween().set_parallel()
		slump_tw.tween_property(player_anim, "position:y", -26.0, 0.45).set_trans(Tween.TRANS_SINE)
		slump_tw.tween_property(player_anim, "rotation_degrees", 8.0, 0.45).set_trans(Tween.TRANS_SINE)
		await slump_tw.finished
		var breath_tw: Tween = player_anim.create_tween()
		breath_tw.tween_property(player_anim, "position:y", -27.5, 0.45).set_trans(Tween.TRANS_SINE)
		breath_tw.tween_property(player_anim, "position:y", -26.0, 0.45).set_trans(Tween.TRANS_SINE)
		breath_tw.tween_property(player_anim, "position:y", -27.5, 0.45).set_trans(Tween.TRANS_SINE)
		breath_tw.tween_property(player_anim, "position:y", -26.0, 0.45).set_trans(Tween.TRANS_SINE)
		await breath_tw.finished

	await DialogueManager.play_and_wait("stage5_bs3_exhausted")

	# 2. Sudden silence: clear notifs, keep overwhelming task pile visible, pause for 2.0s.
	_clear_notifs()
	if camera != null:
		await Director.focus_camera(camera, Vector2(320.0, 210.0), Vector2(1.22, 1.22), 1.1)
	await get_tree().create_timer(2.0).timeout

	# 3. Blue, soul-like Laura materializes softly beside MC.
	var soul_x: float = 380.0
	if player != null:
		soul_x = player.global_position.x + 68.0 if player.global_position.x <= 440.0 else player.global_position.x - 68.0
		if laura_soul != null:
			laura_soul.position = Vector2(soul_x, player.global_position.y)
	if laura_soul_anim != null and player != null:
		laura_soul_anim.flip_h = soul_x > player.global_position.x
		laura_soul_anim.play(&"idle")
	if background != null:
		background.texture = BG_OFFICE_NIGHT
	if time_modulate != null:
		var blue_tw: Tween = time_modulate.create_tween()
		blue_tw.tween_property(time_modulate, "color", LIGHT_SOUL_BLUE, 1.0).set_trans(Tween.TRANS_SINE)
	if laura_soul != null:
		laura_soul.modulate.a = 0.0
		laura_soul.show()
		var soul_in: Tween = laura_soul.create_tween()
		soul_in.tween_property(laura_soul, "modulate:a", 0.85, 1.1).set_trans(Tween.TRANS_SINE)
		await soul_in.finished

	# MC lifts his head to face Laura; soft two-shot conversation.
	if player_anim != null:
		var stand_tw: Tween = player_anim.create_tween().set_parallel()
		stand_tw.tween_property(player_anim, "position:y", -30.0, 0.35).set_trans(Tween.TRANS_SINE)
		stand_tw.tween_property(player_anim, "rotation_degrees", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
		await stand_tw.finished
		player_anim.speed_scale = 1.0
		if player != null:
			player_anim.flip_h = soul_x < player.global_position.x

	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2((player.global_position.x + soul_x) * 0.5, 224.0), Vector2(1.42, 1.42), 0.75)

	if laura_soul_anim != null:
		laura_soul_anim.play(&"talk")
	await DialogueManager.play_and_wait("stage5_bs3_laura_memory")
	if GameState != null and GameState.laura_bond >= 3:
		await DialogueManager.play_and_wait("stage5_bs3_laura_bond_high")
		GameState.reduce_work_stress(2)
	if laura_soul_anim != null:
		laura_soul_anim.play(&"idle")

	# 4. Laura steps in and crosses out all unnecessary tasks on the list one by one.
	await run_laura_auto_triage(false)

	if laura_soul_anim != null:
		laura_soul_anim.play(&"talk")
	await DialogueManager.play_and_wait("stage5_bs3_realize")
	if laura_soul_anim != null:
		laura_soul_anim.play(&"idle")

	if laura_soul != null:
		var soul_out: Tween = laura_soul.create_tween()
		soul_out.tween_property(laura_soul, "modulate:a", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
		await soul_out.finished
		laura_soul.hide()

	await _start_storm_calm_phase(false)

func _start_storm_calm_phase(reset_pos: bool) -> void:
	_reset_storm_round(3)
	if reset_pos and player != null:
		player.global_position = Vector2(280.0, 282.0)
	GameState.set_flag("stage5_phase", 1)
	GameState.set_flag("stage5_storm_phase", 3)
	Director.busy = true
	_set_hud_visible(false)

	if player_anim != null:
		player_anim.speed_scale = 1.0
		player_anim.position = Vector2(0.0, -30.0)
		player_anim.rotation_degrees = 0.0
	if messy_papers != null:
		messy_papers.hide()
	if background != null:
		background.texture = BG_OFFICE_EVENING
	if time_modulate != null:
		var calm_tw: Tween = time_modulate.create_tween()
		calm_tw.tween_property(time_modulate, "color", LIGHT_CALM_AFTERNOON, 0.85).set_trans(Tween.TRANS_SINE)

	if _storm_tasks.is_empty():
		_storm_tasks = [
			{"key": "UI_S5_TASK_1", "core": true, "crossed": false},
			{"key": "UI_S5_TASK_2", "core": true, "crossed": false},
			{"key": "UI_S5_TASK_3", "core": true, "crossed": false},
			{"key": "UI_S5_TASK_4", "core": false, "crossed": true},
			{"key": "UI_S5_TASK_6", "core": false, "crossed": true},
			{"key": "UI_S5_TASK_7", "core": false, "crossed": true},
		]
	else:
		for i: int in range(_storm_tasks.size()):
			if not bool(_storm_tasks[i].get("core", false)):
				_storm_tasks[i]["crossed"] = true
	_refresh_task_list_from_items()
	if tasklist_panel != null:
		tasklist_panel.show()
	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.6)

	await DialogueManager.play_and_wait("stage5_bs4_calm_start")
	await _maybe_offer_calm_coffee_boost()

	_set_hud_visible(true)
	QuestManager.force_start_quest("stage5_1b_pilah_tugas", true)
	if _calm_mc_hits > 0:
		QuestManager.notify_object_interacted("s5_meja_raka_calm")
	_configure_calm_spots()
	_show_static_status(GameState.translate_key("UI_S5_CALM_STATUS", "Kerjakan tugas inti dengan tenang & beri batas wajar ke rekan."))
	Director.busy = false

func _configure_storm_spots_for_wave() -> void:
	_disable_all_spots()
	_enable_spot(spot_mc_desk, "PROMPT_WORK")
	if _storm_completions >= 1:
		_enable_spot(spot_admin_desk, "PROMPT_DELIVER")
		_enable_spot(spot_dimas_desk, "PROMPT_HELP")
	if _storm_completions >= 2:
		_enable_spot(spot_rina_desk, "PROMPT_HELP")
	if _storm_completions >= 3:
		_enable_spot(spot_rekan_b_desk, "PROMPT_HELP")

func _configure_calm_spots() -> void:
	_disable_all_spots()
	if _calm_mc_hits < 2:
		_enable_spot(spot_mc_desk, "PROMPT_WORK")
	if not _calm_admin_done:
		_enable_spot(spot_admin_desk, "PROMPT_DELIVER")
	if not _calm_boundary_done:
		_enable_spot(spot_dimas_desk, "PROMPT_REPLY")
		_enable_spot(spot_rina_desk, "PROMPT_REPLY")

func _play_bs5_and_e1_transition() -> void:
	if _resolving_sequence:
		return
	_resolving_sequence = true
	close_work_minigame()
	_disable_all_spots()
	Director.busy = true
	_set_hud_visible(false)
	if status_panel != null:
		status_panel.hide()
	if tasklist_panel != null:
		tasklist_panel.hide()

	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2(360.0, 224.0), Vector2(1.40, 1.40), 0.55)
	await _enter_boss_npc()
	await DialogueManager.play_and_wait("stage5_bs5_boss_check")
	if GameState != null and GameState.coworker_bond >= 3:
		await DialogueManager.play_and_wait("stage5_bs5_bond_praise")
	await _exit_boss_npc()

	# Faint hand glow after BS-5, then MC lowers his hand without rewinding.
	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2(player.global_position.x, 226.0), Vector2(1.55, 1.55), 0.5)
	if player_anim != null:
		player_anim.hide()
	if extra_anim != null:
		extra_anim.flip_h = false
		extra_anim.show()
		extra_anim.speed_scale = 0.75
		extra_anim.play(&"hand_action")
	await get_tree().create_timer(0.35).timeout
	if extra_anim != null:
		extra_anim.play(&"hand_glow")
	if hand_glow_light != null:
		hand_glow_light.modulate.a = 0.0
		hand_glow_light.scale = Vector2(0.55, 0.55)
		hand_glow_light.show()
		var glow_in: Tween = hand_glow_light.create_tween().set_parallel()
		glow_in.tween_property(hand_glow_light, "modulate:a", 0.38, 0.32)
		glow_in.tween_property(hand_glow_light, "scale", Vector2(0.9, 0.9), 0.32)
		await glow_in.finished
	await get_tree().create_timer(0.45).timeout
	if hand_glow_light != null:
		var glow_out: Tween = hand_glow_light.create_tween()
		glow_out.tween_property(hand_glow_light, "modulate:a", 0.0, 0.35)
		await glow_out.finished
		hand_glow_light.hide()
	if extra_anim != null:
		extra_anim.speed_scale = 1.0
		extra_anim.hide()
	if player_anim != null:
		player_anim.show()

	# Head home tired first; Laura's text arrives later while MC is about to rest.
	await DialogueManager.play_and_wait("stage5_bs5_head_home")

	GameState.set_flag("stage5_phase", 2)
	GameState.set_flag("stage5_storm_done", true)
	GameState.set_flag("stage5_returning_kos", true)
	if _coffee_calm_bonus:
		GameState.add_money(30000, "stage5_calm_bonus")
	Director.busy = false
	Director.change_room("res://levels/stage_1/street_scene.tscn", "SpawnFromOffice")

# ---------------------------------------------------------------------------
# Spot Interactions & Escalation
# ---------------------------------------------------------------------------
func _on_spot_interacted(_actor: Node2D, spot: Interactable) -> void:
	if _resolving_sequence or _triage_active or GameState.is_input_locked() or is_minigame_active() or spot == null:
		return
	if _storm_phase == 3:
		await _handle_calm_spot(spot)
	else:
		await _handle_storm_spot(spot)

func _handle_storm_spot(spot: Interactable) -> void:
	var c_time: float = clampf(5.0 - float(_storm_completions) * 0.4, 3.0, 5.0)
	var desk_title: String = GameState.translate_key(spot.display_name_key, spot.interactable_id)
	if spot == spot_dimas_desk or spot == spot_rekan_b_desk:
		_open_office_typing(
			desk_title + " — Ketik Cepat",
			1,
			c_time + 3.0,
			"storm",
			4000,
			Callable(),
			func() -> void:
				await _on_storm_task_step(spot)
		)
	elif spot == spot_rina_desk or spot == spot_admin_desk:
		_open_office_focus(
			desk_title + " — Audit Cepat",
			1,
			1.20 + float(_storm_completions) * 0.08,
			0.24,
			"storm",
			4000,
			Callable(),
			func() -> void:
				await _on_storm_task_step(spot)
		)
	else:
		_open_office_sort(
			desk_title,
			1,
			c_time,
			"storm",
			4000,
			Callable(),
			func() -> void:
				await _on_storm_task_step(spot)
		)

func get_storm_wave_dialogue_id(completion_num: int) -> String:
	match completion_num:
		1:
			return "stage5_bs_req_wave1"
		2:
			return "stage5_bs_req_wave2"
		3:
			return "stage5_bs2_escalation_1"
		4:
			return "stage5_bs_req_wave4"
		5:
			return "stage5_bs_req_wave5"
		_:
			return "stage5_bs_req_wave6"

func _on_storm_task_step(spot: Interactable) -> void:
	if spot == spot_mc_desk or spot == spot_admin_desk:
		QuestManager.notify_object_interacted("s5_core_work")
	else:
		QuestManager.notify_object_interacted("s5_extra_req")

	complete_storm_task_and_multiply(spot)

	var wave_dlg: String = get_storm_wave_dialogue_id(_storm_completions)
	Director.busy = true
	if _storm_completions == 3:
		_escalation_beat_shown = true
	await DialogueManager.play_and_wait(wave_dlg)

	if _storm_completions >= 6:
		await _play_exhaustion_and_laura_soul_beat()
	else:
		Director.busy = false

func _handle_calm_spot(spot: Interactable) -> void:
	if spot == spot_mc_desk and _calm_mc_hits < 2:
		if _calm_mc_hits == 0:
			_open_office_sort(
				GameState.translate_key("OBJ_MEJA_RAKA", "Meja Raka"),
				2,
				8.0,
				"calm",
				15000,
				func() -> void:
					_calm_mc_hits += 1
					QuestManager.notify_object_interacted("s5_meja_raka_calm")
					_configure_calm_spots(),
				func() -> void:
					await _check_calm_all_done()
			)
		else:
			_open_office_focus(
				GameState.translate_key("OBJ_MEJA_RAKA", "Meja Raka — Fokus Tenang"),
				1,
				1.05,
				0.30,
				"calm",
				15000,
				func() -> void:
					_calm_mc_hits += 1
					QuestManager.notify_object_interacted("s5_meja_raka_calm")
					_configure_calm_spots(),
				func() -> void:
					await _check_calm_all_done()
			)
		return

	if spot == spot_admin_desk and not _calm_admin_done:
		Director.busy = true
		_calm_admin_done = true
		QuestManager.notify_object_interacted("s5_admin_calm")
		await DialogueManager.play_and_wait("stage5_bs4_admin_done")
		_configure_calm_spots()
		Director.busy = false
		await _check_calm_all_done()
		return

	if (spot == spot_dimas_desk or spot == spot_rina_desk) and not _calm_boundary_done:
		Director.busy = true
		_calm_boundary_done = true
		QuestManager.notify_object_interacted("s5_rekan_boundary")
		await DialogueManager.play_and_wait("stage5_bs4_boundary")
		if GameState != null and GameState.coworker_bond >= 2:
			await DialogueManager.play_and_wait("stage5_bs4_bond_support")
			_calm_mc_hits = mini(2, _calm_mc_hits + 1)
			QuestManager.notify_object_interacted("s5_meja_raka_calm")
			GameState.add_money(20000, "s5_coworker_support")
		_configure_calm_spots()
		Director.busy = false
		await _check_calm_all_done()

func _check_calm_all_done() -> void:
	if _calm_mc_hits >= 2 and _calm_admin_done and _calm_boundary_done:
		await _play_bs5_and_e1_transition()

func _refresh_task_list_from_items() -> void:
	var active_count: int = 0
	for t: Dictionary in _storm_tasks:
		if not bool(t.get("crossed", false)):
			active_count += 1
	if tasklist_header != null:
		tasklist_header.text = GameState.translate_key("UI_S5_TASKLIST_HEADER", "Daftar Tugas (%d)") % active_count
	if task_rows_box == null:
		return
	for child: Node in task_rows_box.get_children():
		task_rows_box.remove_child(child)
		child.queue_free()

	for t: Dictionary in _storm_tasks:
		var lbl: Label = Label.new()
		var key_str: String = String(t.get("key", ""))
		var text_val: String = GameState.translate_key(key_str, key_str)
		lbl.add_theme_font_override("font", FONT_REG)
		lbl.add_theme_font_size_override("font_size", 6)
		if bool(t.get("crossed", false)):
			lbl.text = "x ~ %s ~" % text_val
			lbl.add_theme_color_override("font_color", Color(0.55, 0.72, 0.90, 0.55))
		elif bool(t.get("core", false)):
			lbl.text = "• " + text_val
			lbl.add_theme_color_override("font_color", Color(0.62, 0.96, 0.68, 1.0))
		else:
			lbl.text = "! " + text_val
			lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.62, 1.0))
		task_rows_box.add_child(lbl)

# ---------------------------------------------------------------------------
# Boss Entrance (From Right, Facing Left) & Shared Helpers
# ---------------------------------------------------------------------------
func _enter_boss_npc() -> void:
	if boss_actor == null:
		return
	boss_actor.flip_h = false
	boss_actor.position = Vector2(604.0, 272.0)
	boss_actor.modulate.a = 0.0
	boss_actor.show()
	boss_actor.play(&"idle_stand")
	if player_anim != null:
		player_anim.flip_h = false
	var boss_in: Tween = create_tween().set_parallel()
	boss_in.tween_property(boss_actor, "position:x", 416.0, 0.70).set_trans(Tween.TRANS_SINE)
	boss_in.tween_property(boss_actor, "modulate:a", 1.0, 0.35)
	await boss_in.finished

func _exit_boss_npc() -> void:
	if boss_actor == null:
		return
	boss_actor.flip_h = true
	var boss_out: Tween = create_tween().set_parallel()
	boss_out.tween_property(boss_actor, "position:x", 616.0, 0.65).set_trans(Tween.TRANS_SINE)
	boss_out.tween_property(boss_actor, "modulate:a", 0.0, 0.45)
	await boss_out.finished
	boss_actor.hide()
	boss_actor.flip_h = false

func _reset_storm_round(phase_num: int) -> void:
	_resolving_sequence = false
	_storm_phase = phase_num
	if background != null:
		background.texture = BG_OFFICE_EVENING if phase_num == 3 else BG_OFFICE
	_ambient_shake = 0.0
	_pulse_shake_timer = 0.0
	_base_red_alpha = 0.0
	_calm_mc_hits = 0
	_calm_admin_done = false
	_calm_boundary_done = false
	close_work_minigame()
	if TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	if camera != null:
		camera.offset = Vector2.ZERO
	if stress_tint != null:
		stress_tint.color.a = 0.0
	if extra_anim != null:
		extra_anim.hide()
	if hand_glow_light != null:
		hand_glow_light.hide()
	if laura_soul != null:
		laura_soul.hide()
	if player_anim != null:
		player_anim.show()
		player_anim.flip_h = false
		player_anim.speed_scale = 1.0
		player_anim.position = Vector2(0.0, -30.0)
		player_anim.rotation_degrees = 0.0

func _connect_spots() -> void:
	for sp: Interactable in [spot_admin_desk, spot_dimas_desk, spot_mc_desk, spot_rina_desk, spot_rekan_b_desk]:
		if sp != null and not sp.interacted.is_connected(_on_spot_interacted):
			sp.interacted.connect(_on_spot_interacted.bind(sp))

func _disable_all_spots() -> void:
	for sp: Interactable in [spot_admin_desk, spot_dimas_desk, spot_mc_desk, spot_rina_desk, spot_rekan_b_desk]:
		if sp != null:
			sp.enabled = false
			sp.set_highlighted(false)
			_set_spot_marker(sp, false)

func _enable_spot(sp: Interactable, prompt_key: String, highlight_marker: bool = true) -> void:
	if sp == null:
		return
	sp.prompt_action_key = prompt_key
	sp.enabled = true
	sp.refresh_prompt()
	_set_spot_marker(sp, highlight_marker)

func _set_spot_marker(sp: Interactable, visible_flag: bool) -> void:
	if sp == null:
		return
	var lbl: Label = sp.get_node_or_null("MarkerLabel") as Label
	if lbl != null:
		lbl.visible = visible_flag

func _update_storm_status_ui() -> void:
	if status_panel != null:
		status_panel.show()
	if status_label != null:
		var fmt: String = GameState.translate_key("UI_S5_STORM_STATUS_FMT", "Tugas Aktif: %d  |  Selesai: %d")
		status_label.text = fmt % [_storm_tasks.size(), _storm_completions]

func _show_static_status(text_str: String) -> void:
	if status_panel != null:
		status_panel.show()
	if status_label != null:
		status_label.text = text_str

func _set_hud_visible(hud_visible: bool) -> void:
	if quest_hud != null:
		quest_hud.visible = hud_visible

func _push_notif(msg: String) -> void:
	if notif_stack == null or msg.is_empty():
		return
	while notif_stack.get_child_count() >= 3:
		var oldest: Node = notif_stack.get_child(0)
		notif_stack.remove_child(oldest)
		oldest.queue_free()
	var pnl: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.11, 0.18, 0.90)
	sb.border_color = Color(0.95, 0.72, 0.35, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	pnl.add_theme_stylebox_override("panel", sb)
	var lbl: Label = Label.new()
	lbl.text = msg
	lbl.add_theme_font_override("font", FONT_REG)
	lbl.add_theme_font_size_override("font_size", 6)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85, 1.0))
	pnl.add_child(lbl)
	notif_stack.add_child(pnl)

func _clear_notifs() -> void:
	if notif_stack == null:
		return
	for child: Node in notif_stack.get_children():
		notif_stack.remove_child(child)
		child.queue_free()

func _on_outfit_changed(_outfit_id: String) -> void:
	_sync_extra_outfit()

func _sync_extra_outfit() -> void:
	if extra_anim == null:
		return
	var target: SpriteFrames = FORMAL_EXTRA_FRAMES if GameState.get_outfit() == "formal" else CASUAL_EXTRA_FRAMES
	if extra_anim.sprite_frames != target:
		extra_anim.sprite_frames = target

func _maybe_offer_calm_coffee_boost() -> void:
	if not GameState.has_item("kopi_traktiran", 1):
		return
	GameState.menu_active = true
	var layer_ui: CanvasLayer = CanvasLayer.new()
	layer_ui.layer = 26
	add_child(layer_ui)

	var sb_card: StyleBoxTexture = StyleBoxTexture.new()
	sb_card.texture = PANEL_TEX
	sb_card.texture_margin_left = 6
	sb_card.texture_margin_top = 6
	sb_card.texture_margin_right = 6
	sb_card.texture_margin_bottom = 6
	sb_card.content_margin_left = 10
	sb_card.content_margin_top = 8
	sb_card.content_margin_right = 10
	sb_card.content_margin_bottom = 8

	var sb_n: StyleBoxTexture = StyleBoxTexture.new()
	sb_n.texture = BTN_NORMAL_TEX
	sb_n.texture_margin_left = 8
	sb_n.texture_margin_top = 4
	sb_n.texture_margin_right = 6
	sb_n.texture_margin_bottom = 4
	sb_n.content_margin_left = 8
	sb_n.content_margin_top = 4
	sb_n.content_margin_right = 8
	sb_n.content_margin_bottom = 4

	var sb_a: StyleBoxTexture = StyleBoxTexture.new()
	sb_a.texture = BTN_ACTIVE_TEX
	sb_a.texture_margin_left = 8
	sb_a.texture_margin_top = 4
	sb_a.texture_margin_right = 6
	sb_a.texture_margin_bottom = 4
	sb_a.content_margin_left = 8
	sb_a.content_margin_top = 4
	sb_a.content_margin_right = 8
	sb_a.content_margin_bottom = 4

	var pnl: PanelContainer = PanelContainer.new()
	pnl.set_anchors_preset(Control.PRESET_CENTER)
	pnl.offset_left = -175
	pnl.offset_top = -52
	pnl.offset_right = 175
	pnl.offset_bottom = 52
	pnl.add_theme_stylebox_override("panel", sb_card)
	layer_ui.add_child(pnl)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	pnl.add_child(vbox)

	var t_lbl: Label = Label.new()
	t_lbl.text = "Traktir Kopi Dimas & Rina?"
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.add_theme_font_override("font", FONT_BOLD)
	t_lbl.add_theme_font_size_override("font_size", 9)
	t_lbl.add_theme_color_override("font_color", Color(0.35, 0.16, 0.06, 1.0))
	vbox.add_child(t_lbl)

	var picked: Array[int] = [0]
	for pair: Array in [
		[1, "[1] Bagikan Kopi (-1 Tugas, +2 Bond, +Rp 30k Bonus)"],
		[2, "[2] Fokus Kerja Tenang Saja"],
	]:
		var idx: int = int(pair[0])
		var btn: Button = Button.new()
		btn.text = String(pair[1])
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_override("font", FONT_REG)
		btn.add_theme_font_size_override("font_size", 7)
		btn.add_theme_color_override("font_color", Color(0.16, 0.11, 0.08, 1.0))
		btn.add_theme_stylebox_override("normal", sb_n)
		btn.add_theme_stylebox_override("hover", sb_a)
		btn.add_theme_stylebox_override("pressed", sb_a)
		btn.pressed.connect(func() -> void: picked[0] = idx)
		vbox.add_child(btn)

	while picked[0] == 0 and is_inside_tree():
		if Input.is_action_just_pressed("choice_1"):
			picked[0] = 1
		elif Input.is_action_just_pressed("choice_2"):
			picked[0] = 2
		await get_tree().process_frame

	layer_ui.queue_free()
	GameState.menu_active = false
	if picked[0] == 1 and GameState.remove_item("kopi_traktiran", 1):
		GameState.add_coworker_bond(2)
		_calm_mc_hits = mini(1, _calm_mc_hits + 1)
		_coffee_calm_bonus = true
		if dimas_actor != null:
			Director.show_actor_emote(dimas_actor, "!")
		if coworker_actor != null:
			Director.show_actor_emote(coworker_actor, "!")
