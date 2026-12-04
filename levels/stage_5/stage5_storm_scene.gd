# Stage 5 Storm Scene: Biggest Storm task overload, Laura memory beat, interactive responsibility
# triage UI, calm core work with healthy boundaries, right-side Boss BS-5 check, and E1 Laura text.
extends StageArea

signal triage_confirmed()

const BG_OFFICE: Texture2D = preload("res://assets/backgrounds/bg_office_workspace_morning.png")
const FORMAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_extra_frames.tres")
const CASUAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_casual_extra_frames.tres")
const FONT_REG: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")
const FONT_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")

const LIGHT_MORNING: Color = Color(1.0, 1.0, 1.0, 1.0)
const LIGHT_STRESS: Color = Color(0.95, 0.87, 0.84, 1.0)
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
@onready var messy_papers: Node2D = get_node_or_null("MessyPapers") as Node2D

@onready var spot_admin_desk: Interactable = $Spots/SpotAdminDesk
@onready var spot_dimas_desk: Interactable = $Spots/SpotDimasDesk
@onready var spot_mc_desk: Interactable = $Spots/SpotMCDesk
@onready var spot_rina_desk: Interactable = $Spots/SpotRinaDesk
@onready var spot_rekan_b_desk: Interactable = $Spots/SpotRekanBDesk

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

@onready var laura_memory_overlay: Control = get_node_or_null("StormHUD/LauraMemoryOverlay") as Control
@onready var laura_memory_tag: Label = get_node_or_null("StormHUD/LauraMemoryOverlay/MemoryBanner/HBox/MemoryTag") as Label

@onready var triage_overlay: PanelContainer = get_node_or_null("StormHUD/TriageOverlay") as PanelContainer
@onready var triage_title_label: Label = get_node_or_null("StormHUD/TriageOverlay/Margin/VBox/TitleLabel") as Label
@onready var triage_hint_label: Label = get_node_or_null("StormHUD/TriageOverlay/Margin/VBox/HintLabel") as Label
@onready var triage_items_box: VBoxContainer = get_node_or_null("StormHUD/TriageOverlay/Margin/VBox/ItemsBox") as VBoxContainer
@onready var triage_warn_label: Label = get_node_or_null("StormHUD/TriageOverlay/Margin/VBox/WarnLabel") as Label
@onready var triage_confirm_btn: Button = get_node_or_null("StormHUD/TriageOverlay/Margin/VBox/ConfirmBtn") as Button
@onready var quest_hud: CanvasLayer = get_node_or_null("QuestHUD") as CanvasLayer

var _storm_phase: int = 1
var _timed_round_active: bool = false
var _round_time: float = 0.0
var _escalate_timer: float = 0.0
var _visible_task_count: int = 3
var _notif_idx: int = 0
var _escalation_beat_shown: bool = false
var _p1_interactions: int = 0
var _p2_interactions: int = 0
var _resolving_sequence: bool = false

# Calm Phase 3 completion flags.
var _calm_mc_hits: int = 0
var _calm_admin_done: bool = false
var _calm_boundary_done: bool = false

# Interactive Triage UI state.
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

func _ready() -> void:
	_rng.randomize()
	if not GameState.is_stage_5_active():
		GameState.start_stage_5(1)
	_storm_phase = clampi(int(GameState.get_flag("stage5_storm_phase", 1)), 1, 3)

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
		boss_actor.position = Vector2(604.0, 240.0)
	if messy_papers != null:
		messy_papers.hide()
	if status_panel != null:
		status_panel.hide()
	if tasklist_panel != null:
		tasklist_panel.hide()
	if mg_panel != null:
		mg_panel.hide()
	if laura_memory_overlay != null:
		laura_memory_overlay.hide()
	if triage_overlay != null:
		triage_overlay.hide()
	if triage_confirm_btn != null and not triage_confirm_btn.pressed.is_connected(confirm_triage):
		triage_confirm_btn.pressed.connect(confirm_triage)
	if time_modulate != null:
		time_modulate.color = LIGHT_MORNING

	if not GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.connect(_on_outfit_changed)
	_sync_extra_outfit()
	_connect_spots()
	_disable_all_spots()

	await super._ready()

	if _storm_phase == 3:
		await _start_storm_calm_phase(true)
	elif _storm_phase == 2:
		await _start_storm_attempt_2(true)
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

	if not _timed_round_active or _resolving_sequence or GameState.is_input_locked():
		return

	var q_delta: float = TimeManager.get_quest_timer_delta(delta)
	_round_time = maxf(0.0, _round_time - q_delta)
	_escalate_timer += q_delta
	var step_interval: float = 3.2 if _storm_phase == 2 else 4.2
	if _escalate_timer >= step_interval and _visible_task_count < TASK_KEYS.size():
		_escalate_timer = 0.0
		_escalate_task_list(2)

	_update_timed_status_ui()

	if _round_time <= 0.0:
		_timed_round_active = false
		if _storm_phase == 1:
			_play_overload_rewind()
		elif _storm_phase == 2:
			_play_stop_and_triage_beat()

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
	return _minigame_active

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
	if GameState != null:
		GameState.minigame_active = false
	if mg_panel != null:
		mg_panel.hide()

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
# Interactive Responsibility Triage UI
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
			btn.add_theme_color_override("font_color", Color(0.48, 0.42, 0.38, 0.72))
		else:
			btn.text = "[ ] " + base_label
			btn.add_theme_color_override("font_color", Color(0.22, 0.14, 0.10, 1.0))

	if triage_confirm_btn != null:
		triage_confirm_btn.disabled = not is_triage_ready()

# ---------------------------------------------------------------------------
# Stage 5 Storm Phases (BS-1/2 Overload -> BS-3 Stop & Triage -> BS-4/5 & E1)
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
	_visible_task_count = 3
	_round_time = 24.0
	_timed_round_active = true
	_refresh_task_list(false)
	_enable_all_storm_spots()
	if tasklist_panel != null:
		tasklist_panel.show()
	_update_timed_status_ui()
	Director.busy = false

func _start_storm_attempt_2(reset_pos: bool) -> void:
	_reset_storm_round(2)
	if reset_pos and player != null:
		player.global_position = Vector2(64.0, 284.0)
	GameState.set_flag("stage5_phase", 1)
	GameState.set_flag("stage5_storm_phase", 2)
	Director.busy = true
	_set_hud_visible(false)

	if player_anim != null:
		player_anim.speed_scale = 0.85
	if messy_papers != null:
		messy_papers.show()
	if time_modulate != null:
		time_modulate.color = LIGHT_STRESS

	await DialogueManager.play_and_wait("stage5_bs3_try_fast")
	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.45)

	_set_hud_visible(true)
	QuestManager.force_start_quest("stage5_1_badai_kantor", true)
	_visible_task_count = 6
	_round_time = 16.0
	_timed_round_active = true
	_refresh_task_list(false)
	_enable_all_storm_spots()
	if tasklist_panel != null:
		tasklist_panel.show()
	_update_timed_status_ui()
	Director.busy = false

func _play_overload_rewind() -> void:
	if _resolving_sequence:
		return
	_resolving_sequence = true
	_timed_round_active = false
	close_work_minigame()
	_disable_all_spots()
	Director.busy = true
	_set_hud_visible(false)
	if status_panel != null:
		status_panel.hide()
	if TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()

	await DialogueManager.play_and_wait("stage5_bs2_overload")
	await _play_mid_office_rewind(func() -> void:
		if player != null:
			player.global_position = Vector2(64.0, 284.0)
		_clear_notifs()
	)
	await _start_storm_attempt_2(false)

func _play_stop_and_triage_beat() -> void:
	if _resolving_sequence:
		return
	_resolving_sequence = true
	_timed_round_active = false
	close_work_minigame()
	_disable_all_spots()
	Director.busy = true
	_set_hud_visible(false)
	if status_panel != null:
		status_panel.hide()
	if TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()

	# Sudden silence: clear notifications and slowly zoom out showing MC small amidst the storm.
	_clear_notifs()
	if camera != null:
		await Director.focus_camera(camera, Vector2(320.0, 180.0), Vector2.ONE, 1.1)
	await get_tree().create_timer(1.1).timeout

	await DialogueManager.play_and_wait("stage5_bs3_stop")

	if laura_memory_tag != null:
		laura_memory_tag.text = GameState.translate_key("UI_S5_LAURA_MEM_TAG", "Ingatan — Taman")
	if laura_memory_overlay != null:
		laura_memory_overlay.modulate.a = 0.0
		laura_memory_overlay.show()
		var mem_in: Tween = laura_memory_overlay.create_tween()
		mem_in.tween_property(laura_memory_overlay, "modulate:a", 1.0, 0.45)
		await mem_in.finished

	await DialogueManager.play_and_wait("stage5_bs3_laura_memory")

	if laura_memory_overlay != null:
		var mem_out: Tween = laura_memory_overlay.create_tween()
		mem_out.tween_property(laura_memory_overlay, "modulate:a", 0.0, 0.4)
		await mem_out.finished
		laura_memory_overlay.hide()

	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2(player.global_position.x, 226.0), Vector2(1.48, 1.48), 0.65)
	await DialogueManager.play_and_wait("stage5_bs3_realize")

	open_triage_ui()
	await triage_confirmed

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
	if messy_papers != null:
		messy_papers.hide()
	if time_modulate != null:
		var calm_tw: Tween = time_modulate.create_tween()
		calm_tw.tween_property(time_modulate, "color", LIGHT_CALM_AFTERNOON, 0.85).set_trans(Tween.TRANS_SINE)

	_visible_task_count = 6
	_refresh_task_list(true)
	if tasklist_panel != null:
		tasklist_panel.show()
	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.6)

	await DialogueManager.play_and_wait("stage5_bs4_calm_start")

	_set_hud_visible(true)
	QuestManager.force_start_quest("stage5_1b_pilah_tugas", true)
	_configure_calm_spots()
	_show_static_status(GameState.translate_key("UI_S5_CALM_STATUS", "Kerjakan tugas inti dengan tenang & beri batas wajar ke rekan."))
	Director.busy = false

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

	# E1: Laura's text buzzes on MC's phone -> head to the park.
	_push_notif(GameState.translate_key("UI_S5_NOTIF_6", "[Pesan] Laura: Kamu jadi ke taman sore ini?"))
	if player != null:
		Director.show_actor_emote(player, "!")
	await get_tree().create_timer(0.45).timeout
	await DialogueManager.play_and_wait("stage5_e1_laura_msg")

	GameState.set_flag("stage5_phase", 2)
	GameState.set_flag("stage5_storm_done", true)
	Director.busy = false
	Director.change_room("res://levels/stage_1/street_scene.tscn", "SpawnStage5Walk")

# ---------------------------------------------------------------------------
# Spot Interactions & Escalation
# ---------------------------------------------------------------------------
func _on_spot_interacted(_actor: Node2D, spot: Interactable) -> void:
	if _resolving_sequence or _triage_active or GameState.is_input_locked() or _minigame_active or spot == null:
		return
	if _storm_phase == 3:
		await _handle_calm_spot(spot)
	else:
		await _handle_storm_spot(spot)

func _handle_storm_spot(spot: Interactable) -> void:
	open_work_minigame(
		GameState.translate_key(spot.display_name_key, spot.interactable_id),
		1,
		1.15 if _storm_phase == 1 else 1.28,
		0.22 if _storm_phase == 1 else 0.19,
		Callable(),
		func() -> void:
			await _on_storm_task_step(spot)
	)

func _on_storm_task_step(spot: Interactable) -> void:
	if _storm_phase == 1:
		_p1_interactions += 1
		if spot == spot_mc_desk or spot == spot_admin_desk:
			QuestManager.notify_object_interacted("s5_core_work")
		else:
			QuestManager.notify_object_interacted("s5_extra_req")
		_escalate_task_list(2)
		if not _escalation_beat_shown:
			_escalation_beat_shown = true
			_timed_round_active = false
			Director.busy = true
			await DialogueManager.play_and_wait("stage5_bs2_escalation_1")
			Director.busy = false
			_timed_round_active = true
		if _p1_interactions >= 3:
			await _play_overload_rewind()
	elif _storm_phase == 2:
		_p2_interactions += 1
		_escalate_task_list(2)
		if _p2_interactions >= 3:
			await _play_stop_and_triage_beat()

func _handle_calm_spot(spot: Interactable) -> void:
	if spot == spot_mc_desk and _calm_mc_hits < 2:
		open_work_minigame(
			GameState.translate_key("OBJ_MEJA_RAKA", "Meja Raka"),
			maxi(1, 2 - _calm_mc_hits),
			0.92,
			0.28,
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
		_configure_calm_spots()
		Director.busy = false
		await _check_calm_all_done()

func _check_calm_all_done() -> void:
	if _calm_mc_hits >= 2 and _calm_admin_done and _calm_boundary_done:
		await _play_bs5_and_e1_transition()

func _escalate_task_list(add_count: int) -> void:
	_visible_task_count = mini(TASK_KEYS.size(), _visible_task_count + add_count)
	_refresh_task_list(false)
	var nkey: String = NOTIF_KEYS[_notif_idx % NOTIF_KEYS.size()]
	_notif_idx += 1
	_push_notif(GameState.translate_key(nkey, nkey))
	var coworkers: Array[AnimatedSprite2D] = [dimas_actor, coworker_actor, rekan_b_actor]
	var actor: AnimatedSprite2D = coworkers[_notif_idx % coworkers.size()]
	if actor != null:
		Director.show_actor_emote(actor, "!")

func _refresh_task_list(crossed_extras: bool) -> void:
	if tasklist_header != null:
		var count_shown: int = 3 if crossed_extras else _visible_task_count
		tasklist_header.text = GameState.translate_key("UI_S5_TASKLIST_HEADER", "Daftar Tugas (%d)") % count_shown
	if task_rows_box == null:
		return
	for child: Node in task_rows_box.get_children():
		task_rows_box.remove_child(child)
		child.queue_free()

	for i: int in range(mini(_visible_task_count, TASK_KEYS.size())):
		var lbl: Label = Label.new()
		var text_val: String = GameState.translate_key(TASK_KEYS[i], TASK_KEYS[i])
		lbl.add_theme_font_override("font", FONT_REG)
		lbl.add_theme_font_size_override("font_size", 6)
		if crossed_extras and i >= 3:
			lbl.text = "x " + text_val
			lbl.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65, 0.55))
		elif i < 3:
			lbl.text = "• " + text_val
			lbl.add_theme_color_override("font_color", Color(0.62, 0.96, 0.68, 1.0))
		else:
			lbl.text = "! " + text_val
			lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.62, 1.0))
		task_rows_box.add_child(lbl)

# ---------------------------------------------------------------------------
# Boss Entrance (From Right, Facing Left), Mid-Office Rewind & Shared Helpers
# ---------------------------------------------------------------------------
func _enter_boss_npc() -> void:
	if boss_actor == null:
		return
	boss_actor.flip_h = false
	boss_actor.position = Vector2(604.0, 240.0)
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

func _play_mid_office_rewind(on_peak: Callable = Callable()) -> void:
	close_work_minigame()
	if player_anim != null:
		player_anim.hide()
	if extra_anim != null:
		extra_anim.flip_h = false
		extra_anim.show()
		extra_anim.play(&"hand_action")
	await get_tree().create_timer(0.42).timeout
	if extra_anim != null:
		extra_anim.play(&"hand_glow")
	if hand_glow_light != null:
		hand_glow_light.modulate.a = 0.0
		hand_glow_light.scale = Vector2(0.6, 0.6)
		hand_glow_light.show()
		var tw: Tween = hand_glow_light.create_tween().set_parallel()
		tw.tween_property(hand_glow_light, "modulate:a", 1.0, 0.35)
		tw.tween_property(hand_glow_light, "scale", Vector2(1.3, 1.3), 0.35)
		await tw.finished

	await Director.play_time_travel_surge(true)
	if hand_glow_light != null:
		hand_glow_light.hide()
	if extra_anim != null:
		extra_anim.hide()
	if player_anim != null:
		player_anim.show()
	if on_peak.is_valid():
		on_peak.call()
	await Director.fade_in()

func _reset_storm_round(phase_num: int) -> void:
	_resolving_sequence = false
	_timed_round_active = false
	_storm_phase = phase_num
	_escalate_timer = 0.0
	_p1_interactions = 0
	_p2_interactions = 0
	_calm_mc_hits = 0
	_calm_admin_done = false
	_calm_boundary_done = false
	close_work_minigame()
	if TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	if extra_anim != null:
		extra_anim.hide()
	if hand_glow_light != null:
		hand_glow_light.hide()
	if player_anim != null:
		player_anim.show()
		player_anim.flip_h = false

func _connect_spots() -> void:
	for sp: Interactable in [spot_admin_desk, spot_dimas_desk, spot_mc_desk, spot_rina_desk, spot_rekan_b_desk]:
		if sp != null and not sp.interacted.is_connected(_on_spot_interacted):
			sp.interacted.connect(_on_spot_interacted.bind(sp))

func _enable_all_storm_spots() -> void:
	_enable_spot(spot_mc_desk, "PROMPT_WORK")
	_enable_spot(spot_admin_desk, "PROMPT_DELIVER")
	_enable_spot(spot_dimas_desk, "PROMPT_HELP")
	_enable_spot(spot_rina_desk, "PROMPT_HELP")
	_enable_spot(spot_rekan_b_desk, "PROMPT_HELP")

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

func _update_timed_status_ui() -> void:
	if status_panel != null:
		status_panel.show()
	if status_label != null:
		var fmt: String = GameState.translate_key("UI_S5_CLOCK_FMT", "Percobaan %d  |  Sisa: %.0fs  |  Tugas: %d")
		status_label.text = fmt % [_storm_phase, _round_time, _visible_task_count]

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
