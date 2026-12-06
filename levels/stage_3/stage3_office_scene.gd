# Stage 3 Office Scene: hosts Stage 3's 6-beat office arc (Loops 1-3, Loop 4A/4B with [Q] Hyper-Focus unlock & inline stumble,
# and Loop 5 reduced Enlightenment task) using a single unified office background and timing-bar work minigame.
extends StageArea

const BG_OFFICE: Texture2D = preload("res://assets/backgrounds/bg_office_workspace_morning.png")
const BG_OFFICE_EVENING: Texture2D = preload("res://assets/backgrounds/bg_office_workspace_evening.png")
const BG_OFFICE_NIGHT: Texture2D = preload("res://assets/backgrounds/bg_office_workspace_night.png")
const FORMAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_extra_frames.tres")
const CASUAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_casual_extra_frames.tres")
const OFFICE_SORT_SCENE = preload("res://ui/minigames/office_sort_minigame.gd")
const OFFICE_TYPING_SCENE = preload("res://ui/minigames/office_typing_minigame.gd")
const OFFICE_FOCUS_SCENE = preload("res://ui/minigames/office_focus_minigame.gd")
const PANEL_TEX: Texture2D = preload("res://assets/ui/dialogue_panel_9patch.png")
const BTN_NORMAL_TEX: Texture2D = preload("res://assets/ui/choice_button_normal_9patch.png")
const BTN_ACTIVE_TEX: Texture2D = preload("res://assets/ui/choice_button_active_9patch.png")
const FONT_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const FONT_REG: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")

const LIGHT_MORNING: Color = Color(1.0, 1.0, 1.0, 1.0)
const LIGHT_AFTERNOON: Color = Color(1.0, 0.95, 0.87, 1.0)
const LIGHT_EVENING: Color = Color(0.90, 0.78, 0.72, 1.0)
const LIGHT_FRUSTRATION: Color = Color(0.82, 0.68, 0.70, 1.0)

@onready var background: Sprite2D = $Background
@onready var time_modulate: CanvasModulate = get_node_or_null("TimeModulate") as CanvasModulate
@onready var player: CharacterBody2D = $CharacterBody2D
@onready var player_anim: AnimatedSprite2D = $CharacterBody2D/AnimatedSprite2D
@onready var extra_anim: AnimatedSprite2D = get_node_or_null("CharacterBody2D/ExtraActionSprite") as AnimatedSprite2D
@onready var hand_glow_light: Polygon2D = get_node_or_null("CharacterBody2D/HandGlowLight") as Polygon2D
@onready var camera: Camera2D = get_node_or_null("CharacterBody2D/Camera2D") as Camera2D
@onready var dimas_actor: AnimatedSprite2D = get_node_or_null("DimasActor") as AnimatedSprite2D
@onready var coworker_actor: AnimatedSprite2D = get_node_or_null("CoworkerActor") as AnimatedSprite2D
@onready var boss_actor: AnimatedSprite2D = get_node_or_null("BossActor") as AnimatedSprite2D
@onready var messy_papers: Node2D = get_node_or_null("MessyPapers") as Node2D
@onready var blue_folder_prop: Node2D = get_node_or_null("BlueFolderProp") as Node2D

@onready var spot_filing_left: Interactable = $Spots/SpotFilingLeft
@onready var spot_dimas_desk: Interactable = $Spots/SpotDimasDesk
@onready var spot_mc_desk: Interactable = $Spots/SpotMCDesk
@onready var spot_coworker_desk: Interactable = $Spots/SpotCoworkerDesk
@onready var spot_cooler_corner: Interactable = $Spots/SpotCoolerCorner

@onready var status_panel: PanelContainer = get_node_or_null("OfficeHUD/WorkStatusPanel") as PanelContainer
@onready var status_label: Label = get_node_or_null("OfficeHUD/WorkStatusPanel/Margin/StatusLabel") as Label
@onready var notif_stack: VBoxContainer = get_node_or_null("OfficeHUD/NotifStack") as VBoxContainer
@onready var frustration_vignette: ColorRect = get_node_or_null("OfficeHUD/FrustrationVignette") as ColorRect
@onready var mg_panel: PanelContainer = get_node_or_null("OfficeHUD/WorkMinigamePanel") as PanelContainer
@onready var mg_title_label: Label = get_node_or_null("OfficeHUD/WorkMinigamePanel/Margin/VBox/HeaderRow/MinigameTitle") as Label
@onready var mg_hint_label: Label = get_node_or_null("OfficeHUD/WorkMinigamePanel/Margin/VBox/HeaderRow/MinigameHint") as Label
@onready var mg_bar_track: ColorRect = get_node_or_null("OfficeHUD/WorkMinigamePanel/Margin/VBox/BarTrack") as ColorRect
@onready var mg_green_zone: ColorRect = get_node_or_null("OfficeHUD/WorkMinigamePanel/Margin/VBox/BarTrack/GreenZone") as ColorRect
@onready var mg_cursor: ColorRect = get_node_or_null("OfficeHUD/WorkMinigamePanel/Margin/VBox/BarTrack/Cursor") as ColorRect
@onready var mg_feedback_label: Label = get_node_or_null("OfficeHUD/WorkMinigamePanel/Margin/VBox/FeedbackLabel") as Label
@onready var quest_hud: CanvasLayer = get_node_or_null("QuestHUD") as CanvasLayer

var _phase: int = 2
var _loop: int = 1
var _timed_round_active: bool = false
var _round_time: float = 0.0
var _mc_hits: int = 0
var _dimas_folder_delivered: bool = false
var _dimas_helped: bool = false
var _rina_helped: bool = false
var _l4b_tripped: bool = false
var _notif_timer: float = 0.0
var _notif_idx: int = 0
var _resolving_sequence: bool = false
var _player_anim_base_y: float = -30.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Work timing-bar minigame state.
var _minigame_active: bool = false
var _mg_title: String = ""
var _mg_hits_done: int = 0
var _mg_hits_needed: int = 3
var _mg_cursor_t: float = 0.0
var _mg_dir: float = 1.0
var _mg_speed: float = 1.0
var _mg_zone_start: float = 0.38
var _mg_zone_width: float = 0.24
var _mg_guard: float = 0.0
var _mg_on_hit: Callable = Callable()
var _mg_on_complete: Callable = Callable()
var _sort_minigame: OfficeSortMinigame = null
var _typing_minigame: OfficeTypingMinigame = null
var _focus_minigame: OfficeFocusMinigame = null
var _coffee_shared_this_stage: bool = false
var _l3_reward_paid: bool = false
var _l5_reward_paid: bool = false

func _ready() -> void:
	_rng.randomize()
	if not GameState.is_stage_3_active():
		GameState.start_stage_3(2)
	_phase = GameState.get_stage_3_phase()
	if _phase < 2 or _phase > 4:
		_phase = 2

	if background != null:
		background.texture = BG_OFFICE
	if player_anim != null:
		_player_anim_base_y = player_anim.position.y
	if dimas_actor != null:
		dimas_actor.play(&"sit_male")
	if coworker_actor != null:
		coworker_actor.play(&"sit_female")
	if boss_actor != null:
		boss_actor.hide()
	if messy_papers != null:
		messy_papers.hide()
	if status_panel != null:
		status_panel.hide()
	if mg_panel != null:
		mg_panel.hide()
	if frustration_vignette != null:
		frustration_vignette.hide()
		frustration_vignette.color = Color(0.55, 0.08, 0.12, 0.0)
	_set_office_lighting(LIGHT_MORNING)

	if not GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.connect(_on_outfit_changed)
	if QuestManager != null and not QuestManager.quest_completed.is_connected(_on_quest_completed_tutorial_guides):
		QuestManager.quest_completed.connect(_on_quest_completed_tutorial_guides)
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

	var start_loop: int = int(GameState.get_flag("stage3_office_loop", 0))
	if start_loop == 4:
		await _start_l4a_overreach_normal(true)
	elif start_loop == 5:
		if not GameState.has_skill("hyper_focus"):
			GameState.unlock_skill("hyper_focus")
		await _start_l4b_overreach_slowmo(true)
	elif start_loop == 6:
		if not GameState.has_skill("hyper_focus"):
			GameState.unlock_skill("hyper_focus")
		await _start_l5_enlightenment(true)
	elif _phase == 2:
		await _start_l1_own_task()
	elif _phase == 3:
		await _start_l2_help_dimas(true)
	else:
		await _start_l3_both_tasks(true)

func _exit_tree() -> void:
	if GameState != null:
		GameState.minigame_active = false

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
	_update_timed_status_ui()

	if _loop == 4 or _loop == 5:
		_notif_timer += q_delta
		if _notif_timer >= 3.2:
			_notif_timer = 0.0
			_push_next_notif()

	if _round_time <= 0.0:
		match _loop:
			3:
				await _play_l3_boss_no_bonus_and_rina()
			4:
				await _play_l4a_timeout_and_unlock()
			5:
				await _play_l4b_timeout_retry()

func _unhandled_input(event: InputEvent) -> void:
	if _restarting or GameState.is_input_locked():
		return
	if event.is_action_pressed("restart"):
		_restarting = true
		close_work_minigame()
		get_viewport().set_input_as_handled()
		GameState.start_stage_3(1)
		Director.change_room("res://node_2d.tscn", "BedWakeSpawn")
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
# Classic Timing-Bar Minigame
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
	on_done: Callable,
	is_overtime: bool = false
) -> void:
	if _typing_minigame != null:
		_typing_minigame.open_typing_minigame({
			"title": title_str,
			"rounds_target": rounds_needed,
			"round_time": round_time,
			"mode": mode_id,
			"payout_per_round": payout_per_round,
			"is_overtime": is_overtime,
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
	on_done: Callable,
	is_overtime: bool = false
) -> void:
	if _focus_minigame != null:
		_focus_minigame.open_focus_minigame({
			"title": title_str,
			"target_hits": hits_needed,
			"speed": speed,
			"zone_width": zone_width,
			"mode": mode_id,
			"payout_per_hit": payout_per_hit,
			"is_overtime": is_overtime,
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
	on_done: Callable,
	is_overtime: bool = false
) -> void:
	if _sort_minigame != null:
		_sort_minigame.open_sort_minigame({
			"title": title_str,
			"target_cards": cards_needed,
			"card_time": card_time,
			"mode": mode_id,
			"bonus_per_card": bonus_per_card,
			"is_overtime": is_overtime,
			"on_card_sorted": on_sorted,
			"on_complete": on_done,
		})
	else:
		open_work_minigame(title_str, cards_needed, 1.0, 0.25, on_sorted, on_done)

func start_overtime_shift(on_finished: Callable = Callable()) -> void:
	_open_office_sort(
		"Lembur Kantor (+Rp)",
		8,
		6.5,
		"overtime",
		4500,
		Callable(),
		on_finished,
		true
	)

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
# Spot & Scene Helpers
# ---------------------------------------------------------------------------
func _connect_spots() -> void:
	for sp: Interactable in [spot_filing_left, spot_dimas_desk, spot_mc_desk, spot_coworker_desk, spot_cooler_corner]:
		if sp != null and not sp.interacted.is_connected(_on_spot_interacted):
			sp.interacted.connect(_on_spot_interacted.bind(sp))

func _disable_all_spots() -> void:
	for sp: Interactable in [spot_filing_left, spot_dimas_desk, spot_mc_desk, spot_coworker_desk, spot_cooler_corner]:
		if sp != null:
			sp.enabled = false
			sp.set_highlighted(false)
			_set_spot_marker(sp, false)
			Director.set_tutorial_highlight(sp, false)

func _on_quest_completed_tutorial_guides(_quest_id: String, _outcome: int) -> void:
	_refresh_focus_tutorial_highlights()

func _refresh_focus_tutorial_highlights() -> void:
	var focus_tut_active: bool = QuestManager != null and QuestManager.is_quest_active("tut_skill_focus")
	for sp: Interactable in [spot_filing_left, spot_dimas_desk, spot_mc_desk, spot_coworker_desk, spot_cooler_corner]:
		if sp == null or not is_instance_valid(sp):
			continue
		if focus_tut_active and sp.enabled:
			Director.set_tutorial_highlight(sp, true, {
				"box_size": Vector2(46.0, 56.0),
				"box_offset": Vector2(0.0, -26.0),
				"zone_offset": Vector2(0.0, 8.0),
				"radius_x": 30.0,
				"radius_y": 11.0,
			})
		else:
			Director.set_tutorial_highlight(sp, false)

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

func _set_office_lighting(target_color: Color, duration: float = 0.0) -> void:
	if background != null:
		if target_color == LIGHT_FRUSTRATION:
			background.texture = BG_OFFICE_NIGHT
		elif target_color == LIGHT_EVENING:
			background.texture = BG_OFFICE_EVENING
		else:
			background.texture = BG_OFFICE
	if time_modulate == null:
		return
	if duration <= 0.0:
		time_modulate.color = target_color
		return
	var tw: Tween = create_tween()
	tw.tween_property(time_modulate, "color", target_color, duration).set_trans(Tween.TRANS_SINE)
	await tw.finished

func _reset_loop_state(loop_num: int, reset_player_pos: bool) -> void:
	close_work_minigame()
	_resolving_sequence = false
	_timed_round_active = false
	_loop = loop_num
	_mc_hits = 0
	_dimas_folder_delivered = false
	_dimas_helped = false
	_rina_helped = false
	_l4b_tripped = false
	_l3_reward_paid = false
	_l5_reward_paid = false
	_notif_timer = 0.0
	_notif_idx = 0
	_clear_notifs()

	if TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	if GameState.has_item("map_biru", 1):
		GameState.remove_item("map_biru", GameState.get_item_count("map_biru"))
	if blue_folder_prop != null:
		blue_folder_prop.show()
	if player_anim != null:
		player_anim.rotation_degrees = 0.0
		player_anim.position.y = _player_anim_base_y
	if camera != null:
		camera.offset = Vector2.ZERO
	if frustration_vignette != null:
		frustration_vignette.hide()
		frustration_vignette.color = Color(0.55, 0.08, 0.12, 0.0)
	var show_mess: bool = loop_num == 4 or loop_num == 5
	if messy_papers != null:
		messy_papers.visible = show_mess
		_update_messy_papers_level(1 if show_mess else 0)
	_set_office_lighting(LIGHT_MORNING)

	if reset_player_pos and player != null:
		player.global_position = Vector2(280.0, 282.0)

# ---------------------------------------------------------------------------
# LOOP 1 (S3-2): MC finishes his own task -> Boss cuts paychecks over missing folder.
# ---------------------------------------------------------------------------
func _start_l1_own_task() -> void:
	_reset_loop_state(1, false)
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false

	if player != null:
		player.call("set_cutscene_animation", &"walk", false)
		var walk_tw: Tween = create_tween()
		walk_tw.tween_property(player, "global_position", Vector2(276.0, 282.0), 0.95).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(280.0, 224.0), Vector2(1.25, 1.25), 0.95)
		await walk_tw.finished
		player.call("clear_cutscene_animation")

	await DialogueManager.play_and_wait("stage3_l1_arrive")
	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.55)

	if quest_hud != null:
		quest_hud.visible = true
	QuestManager.force_start_quest("stage3_2a_tugas_sendiri", true)
	_disable_all_spots()
	_enable_spot(spot_mc_desk, "PROMPT_WORK")
	_show_static_status(GameState.translate_key("UI_S3_L1_STATUS", "Kerjakan tugasmu sendiri di Meja Raka."))
	Director.busy = false

func _play_l1_boss_paycut() -> void:
	if _resolving_sequence:
		return
	_resolving_sequence = true
	close_work_minigame()
	Director.busy = true
	_disable_all_spots()
	if status_panel != null:
		status_panel.hide()
	if quest_hud != null:
		quest_hud.visible = false

	await _set_office_lighting(LIGHT_EVENING, 0.85)
	await _enter_boss_npc()
	await DialogueManager.play_and_wait("stage3_l1_boss_paycut")
	await _exit_boss_npc()

	if camera != null and player != null:
		await Director.focus_camera(camera, player.global_position + Vector2(0.0, -40.0), Vector2(1.48, 1.48), 0.5)
	await DialogueManager.play_and_wait("stage3_l1_rewind")

	GameState.set_flag("stage3_phase", 3)
	GameState.set_flag("stage3_in_past", true)
	_phase = 3

	await _play_mid_office_rewind(_prepare_loop_visual_on_peak.bind(2))
	await _start_l2_help_dimas(true)

# ---------------------------------------------------------------------------
# LOOP 2 (S3-3): Find blue folder & help Dimas -> Boss mad at MC's empty work.
# ---------------------------------------------------------------------------
func _start_l2_help_dimas(reset_player_pos: bool) -> void:
	_reset_loop_state(2, reset_player_pos)
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.45)
	await DialogueManager.play_and_wait("stage3_l2_start")

	if quest_hud != null:
		quest_hud.visible = true
	QuestManager.force_start_quest("stage3_2_cari_dokumen", true)
	_configure_l2_spots()
	_show_static_status(GameState.translate_key("UI_S3_L2_STATUS", "Cari Map Biru, antar ke meja Dimas, lalu bantu tugasnya."))
	Director.busy = false

func _configure_l2_spots() -> void:
	_disable_all_spots()
	if not GameState.has_item("map_biru", 1) and not _dimas_folder_delivered:
		_enable_spot(spot_filing_left, "PROMPT_SEARCH")
		_enable_spot(spot_coworker_desk, "PROMPT_SEARCH")
		_enable_spot(spot_cooler_corner, "PROMPT_SEARCH")
	elif not _dimas_folder_delivered:
		_enable_spot(spot_dimas_desk, "PROMPT_GIVE_FOLDER")
	elif not _dimas_helped:
		_enable_spot(spot_dimas_desk, "PROMPT_HELP")

func _play_l2_boss_angry_mc() -> void:
	if _resolving_sequence:
		return
	_resolving_sequence = true
	close_work_minigame()
	Director.busy = true
	_disable_all_spots()
	if status_panel != null:
		status_panel.hide()
	if quest_hud != null:
		quest_hud.visible = false

	if camera != null:
		await Director.focus_camera(camera, Vector2(154.0, 224.0), Vector2(1.42, 1.42), 0.5)
	await DialogueManager.play_and_wait("stage3_l2_dimas_helped")

	await _set_office_lighting(LIGHT_EVENING, 0.8)
	await _enter_boss_npc()
	await DialogueManager.play_and_wait("stage3_l2_boss_angry_mc")
	await _exit_boss_npc()

	GameState.set_flag("stage3_phase", 4)
	GameState.set_flag("stage3_in_past", true)
	GameState.set_flag("stage3_dimas_helped", true)
	GameState.set_flag("stage3_s3_rewind_done", true)
	_phase = 4

	await _play_mid_office_rewind(_prepare_loop_visual_on_peak.bind(3))
	await _start_l3_both_tasks(true)

# ---------------------------------------------------------------------------
# LOOP 3 (S3-4): Timed work for MC + Dimas -> Boss imperfect, no bonus -> Rina confesses.
# ---------------------------------------------------------------------------
func _start_l3_both_tasks(reset_player_pos: bool) -> void:
	_reset_loop_state(3, reset_player_pos)
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.45)
	await DialogueManager.play_and_wait("stage3_l3_start")
	await _maybe_offer_coworker_coffee_boost("meja_raka_kerja")

	_round_time = 28.0
	if GameState != null and GameState.coworker_bond >= 2:
		await DialogueManager.play_and_wait("stage3_l3_bond_help")
		_round_time = 34.0
		if GameState.coworker_bond >= 3:
			_mc_hits = mini(2, _mc_hits + 1)
			QuestManager.notify_object_interacted("meja_raka_kerja")
	if quest_hud != null:
		quest_hud.visible = true
	QuestManager.force_start_quest("stage3_4_multitasking", true)
	_configure_l3_spots()
	if status_panel != null:
		status_panel.show()
	_update_timed_status_ui()
	_timed_round_active = true
	Director.busy = false

func _configure_l3_spots() -> void:
	_disable_all_spots()
	if _mc_hits < 3:
		_enable_spot(spot_mc_desk, "PROMPT_WORK")
	if not GameState.has_item("map_biru", 1) and not _dimas_folder_delivered:
		_enable_spot(spot_cooler_corner, "PROMPT_SEARCH")
	elif not _dimas_folder_delivered:
		_enable_spot(spot_dimas_desk, "PROMPT_GIVE_FOLDER")
	elif not _dimas_helped:
		_enable_spot(spot_dimas_desk, "PROMPT_HELP")

func resolve_l3_choice_target_loop(chose_accept: bool) -> int:
	return 0 if chose_accept else 4

func _play_l3_boss_no_bonus_and_rina() -> void:
	if _resolving_sequence:
		return
	_resolving_sequence = true
	_timed_round_active = false
	close_work_minigame()
	Director.busy = true
	_disable_all_spots()
	if TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	if status_panel != null:
		status_panel.hide()
	if quest_hud != null:
		quest_hud.visible = false

	await _set_office_lighting(LIGHT_EVENING, 0.8)
	await _enter_boss_npc()
	await DialogueManager.play_and_wait("stage3_l3_boss_no_bonus")
	await _exit_boss_npc()

	if camera != null:
		await Director.focus_camera(camera, Vector2(400.0, 224.0), Vector2(1.40, 1.40), 0.55)
	if coworker_actor != null:
		Director.show_actor_emote(coworker_actor, "...")
	await DialogueManager.play_and_wait("stage3_l3_rina_confess")

	var rewind_pick: int = await _prompt_two_choice(
		"Gagal dapat bonus... Putar Waktu atau Terima Hari Ini?",
		"[1] Putar Balik Waktu — Kejar Sempurna (+Rewind, +1 Stres)",
		"[2] Terima Hari Ini — Tenangkan Diri & Rina (+1 Bond Tim, -1 Stres)"
	)
	if rewind_pick == 2:
		if GameState != null:
			GameState.record_rewind_choice(false, "s3_chose_accept")
			GameState.add_coworker_bond(1)
			if not GameState.has_skill("hyper_focus"):
				GameState.unlock_skill("hyper_focus")
		await DialogueManager.play_and_wait("stage3_l3_choice_accept")
		if camera != null:
			await Director.focus_camera(camera, Vector2(320.0, 160.0), Vector2.ONE, 0.85)
		await DialogueManager.play_and_wait("stage3_l5_head_to_park")
		await get_tree().create_timer(0.5).timeout

		QuestManager.dismiss_quest("stage3_4_multitasking")
		GameState.set_flag("stage3_phase", 5)
		GameState.set_flag("stage3_office_loop", 0)
		GameState.set_flag("stage3_in_past", false)
		GameState.set_flag("stage3_office_done", true)

		Director.busy = false
		Director.change_room("res://levels/stage_1/street_scene.tscn", "SpawnFromOffice")
		return
	if GameState != null:
		GameState.record_rewind_choice(true, "s3_chose_rewind")
	await DialogueManager.play_and_wait("stage3_l3_choice_rewind")
	await _play_mid_office_rewind(_prepare_loop_visual_on_peak.bind(4))
	await _start_l4a_overreach_normal(true)

# ---------------------------------------------------------------------------
# LOOP 4A -> 4B (S3-4): Too many tasks on normal timer -> unlocks [Q] Hyper-Focus -> Loop 4B with slow-mo,
# inline trip while grabbing folder, must actually finish Dimas + Rina + Own Desk before aftermath!
# ---------------------------------------------------------------------------
func _start_l4a_overreach_normal(reset_player_pos: bool) -> void:
	_reset_loop_state(4, reset_player_pos)
	GameState.set_flag("stage3_office_loop", 4)
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.45)
	await DialogueManager.play_and_wait("stage3_l4_start")

	_round_time = 14.0 if (GameState != null and bool(GameState.get_flag("s3_chose_accept", false))) else 10.0
	if quest_hud != null:
		quest_hud.visible = true
	QuestManager.force_start_quest("stage3_4_multitasking", true)
	_configure_l4_all_spots()
	if status_panel != null:
		status_panel.show()
	_update_timed_status_ui()
	_timed_round_active = true
	Director.busy = false

func _play_l4a_timeout_and_unlock() -> void:
	if _resolving_sequence:
		return
	_resolving_sequence = true
	_timed_round_active = false
	close_work_minigame()
	Director.busy = true
	_disable_all_spots()
	_clear_notifs()
	if status_panel != null:
		status_panel.hide()
	if quest_hud != null:
		quest_hud.visible = false

	if camera != null:
		Director.shake_camera(camera, 2.5, 0.22)
	GameState.unlock_skill("hyper_focus")
	await DialogueManager.play_and_wait("stage3_l4a_timeout_unlock_focus")

	await _play_mid_office_rewind(_prepare_loop_visual_on_peak.bind(5))
	await _start_l4b_overreach_slowmo(true)

func _start_l4b_overreach_slowmo(reset_player_pos: bool) -> void:
	_reset_loop_state(5, reset_player_pos)
	GameState.set_flag("stage3_office_loop", 5)
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false
	if not GameState.has_skill("hyper_focus"):
		GameState.unlock_skill("hyper_focus")

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.45)
	await DialogueManager.play_and_wait("stage3_l4b_start")

	_round_time = 18.0 if (GameState != null and bool(GameState.get_flag("s3_chose_accept", false))) else 14.0
	if quest_hud != null:
		quest_hud.visible = true
	QuestManager.force_start_quest("stage3_4_multitasking", true)
	QuestManager.start_tutorial_quest("tut_skill_focus")
	_configure_l4_all_spots()
	if camera != null and spot_cooler_corner != null:
		await Director.focus_camera(camera, spot_cooler_corner.global_position + Vector2(0.0, -34.0), Vector2(1.48, 1.48), 0.55)
		await get_tree().create_timer(0.55).timeout
		if camera != null and player != null:
			await Director.reset_camera(camera, player, 0.45)
	if status_panel != null:
		status_panel.show()
	_update_timed_status_ui()
	_timed_round_active = true
	Director.busy = false

func _play_l4b_timeout_retry() -> void:
	if _resolving_sequence:
		return
	_resolving_sequence = true
	_timed_round_active = false
	close_work_minigame()
	Director.busy = true
	_disable_all_spots()
	_clear_notifs()
	if TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	if status_panel != null:
		status_panel.hide()
	if quest_hud != null:
		quest_hud.visible = false

	await DialogueManager.play_and_wait("stage3_l4b_retry")
	await _play_mid_office_rewind(_prepare_loop_visual_on_peak.bind(5))
	await _start_l4b_overreach_slowmo(true)

func _configure_l4_all_spots() -> void:
	_disable_all_spots()
	if _mc_hits < 3:
		_enable_spot(spot_mc_desk, "PROMPT_WORK")
	if not _dimas_folder_delivered:
		if not GameState.has_item("map_biru", 1):
			_enable_spot(spot_cooler_corner, "PROMPT_SEARCH")
		else:
			_enable_spot(spot_dimas_desk, "PROMPT_GIVE_FOLDER")
	if not _rina_helped:
		_enable_spot(spot_coworker_desk, "PROMPT_HELP")
	_refresh_focus_tutorial_highlights()

func _play_inline_trip_stumble() -> void:
	Director.busy = true
	if messy_papers != null:
		messy_papers.show()
		_update_messy_papers_level(2)
	if player != null:
		Director.show_actor_emote(player, "!")
	if camera != null:
		Director.shake_camera(camera, 3.2, 0.22)
	if player_anim != null:
		var fall_tw: Tween = create_tween().set_parallel()
		fall_tw.tween_property(player_anim, "rotation_degrees", 78.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall_tw.tween_property(player_anim, "position:y", _player_anim_base_y + 12.0, 0.16).set_trans(Tween.TRANS_QUAD)
		await fall_tw.finished
		await get_tree().create_timer(0.14).timeout
		var rise_tw: Tween = create_tween().set_parallel()
		rise_tw.tween_property(player_anim, "rotation_degrees", 0.0, 0.18).set_trans(Tween.TRANS_SINE)
		rise_tw.tween_property(player_anim, "position:y", _player_anim_base_y, 0.18).set_trans(Tween.TRANS_SINE)
		await rise_tw.finished
		player_anim.rotation_degrees = 0.0
		player_anim.position.y = _player_anim_base_y
	Director.busy = false

func _check_l4b_all_done() -> void:
	if _loop != 5 or _resolving_sequence:
		return
	if _dimas_folder_delivered and _rina_helped and _mc_hits >= 3:
		await _play_l4b_aftermath_and_enlightenment()

func _play_l4b_aftermath_and_enlightenment() -> void:
	if _resolving_sequence:
		return
	_resolving_sequence = true
	_timed_round_active = false
	close_work_minigame()
	Director.busy = true
	_disable_all_spots()
	_clear_notifs()
	if TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	if status_panel != null:
		status_panel.hide()
	if quest_hud != null:
		quest_hud.visible = false

	await _set_office_lighting(LIGHT_AFTERNOON, 0.5)
	if camera != null:
		await Director.focus_camera(camera, Vector2(160.0, 224.0), Vector2(1.42, 1.42), 0.5)
	if dimas_actor != null:
		Director.show_actor_emote(dimas_actor, "!")
	await DialogueManager.play_and_wait("stage3_l4_wrong_doc")

	if camera != null:
		await Director.focus_camera(camera, Vector2(464.0, 224.0), Vector2(1.42, 1.42), 0.55)
	if coworker_actor != null:
		Director.show_actor_emote(coworker_actor, "!")
	await DialogueManager.play_and_wait("stage3_l4_rina_worse")

	# Future frustration beat with gradually escalating camera shake -> snap back to calm enlightenment.
	if player != null:
		player.global_position = Vector2(300.0, 278.0)
	_set_office_lighting(LIGHT_FRUSTRATION, 0.7)
	if camera != null:
		await Director.focus_camera(camera, Vector2(300.0, 220.0), Vector2(1.46, 1.46), 0.65)
	if frustration_vignette != null:
		frustration_vignette.color = Color(0.55, 0.08, 0.12, 0.0)
		frustration_vignette.show()

	await DialogueManager.play_and_wait("stage3_l4_frustration_1")
	await _play_escalating_frustration_shake(3.0)
	await DialogueManager.play_and_wait("stage3_l4_frustration_2")

	if camera != null:
		camera.offset = Vector2.ZERO
	if frustration_vignette != null:
		frustration_vignette.color.a = 0.0
		frustration_vignette.hide()
	await _set_office_lighting(LIGHT_MORNING, 0.35)
	await get_tree().create_timer(0.65).timeout

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.45)
	await DialogueManager.play_and_wait("stage3_l4_snap_reality")

	await _play_mid_office_rewind(_prepare_loop_visual_on_peak.bind(6))
	await _start_l5_enlightenment(true)

func _play_escalating_frustration_shake(duration: float) -> void:
	if camera == null:
		return
	var elapsed: float = 0.0
	var step_s: float = 0.033
	while elapsed < duration and is_inside_tree():
		var t: float = clampf(elapsed / duration, 0.0, 1.0)
		var intensity: float = lerpf(0.6, 8.0, t * t)
		camera.offset = Vector2(
			_rng.randf_range(-intensity, intensity),
			_rng.randf_range(-intensity * 0.75, intensity * 0.75)
		)
		if frustration_vignette != null:
			frustration_vignette.color.a = lerpf(0.05, 0.34, t)
		await get_tree().create_timer(step_s).timeout
		elapsed += step_s

# ---------------------------------------------------------------------------
# LOOP 5 (Enlightenment Cycle): Reduced calm task -> deliver blue folder & finish own work -> Enough.
# ---------------------------------------------------------------------------
func _start_l5_enlightenment(reset_player_pos: bool) -> void:
	_reset_loop_state(6, reset_player_pos)
	GameState.set_flag("stage3_office_loop", 6)
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.45)
	await DialogueManager.play_and_wait("stage3_l5_start")
	await _maybe_offer_coworker_coffee_boost("meja_raka_final")

	if quest_hud != null:
		quest_hud.visible = true
	QuestManager.force_start_quest("stage3_4b_cukup", true)
	if _coffee_shared_this_stage and _mc_hits > 0:
		QuestManager.notify_object_interacted("meja_raka_final")
	_configure_l5_spots()
	_show_static_status(GameState.translate_key("UI_S3_L5_STATUS", "Tenang: antar Map Biru ke Dimas & kerjakan tugasmu sendiri."))
	Director.busy = false

func _configure_l5_spots() -> void:
	_disable_all_spots()
	if _mc_hits < 3:
		_enable_spot(spot_mc_desk, "PROMPT_WORK")
	if not _dimas_folder_delivered:
		if not GameState.has_item("map_biru", 1):
			_enable_spot(spot_cooler_corner, "PROMPT_SEARCH")
		else:
			_enable_spot(spot_dimas_desk, "PROMPT_GIVE_FOLDER")

func _play_l5_final_acceptance() -> void:
	if _resolving_sequence:
		return
	_resolving_sequence = true
	_timed_round_active = false
	close_work_minigame()
	Director.busy = true
	_disable_all_spots()
	if TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	if status_panel != null:
		status_panel.hide()
	if quest_hud != null:
		quest_hud.visible = false

	await _set_office_lighting(LIGHT_EVENING, 0.9)
	await _enter_boss_npc()
	await DialogueManager.play_and_wait("stage3_l5_boss_enough")
	if GameState != null and GameState.coworker_bond >= 2:
		await DialogueManager.play_and_wait("stage3_l5_coworker_vouch")
		GameState.add_money(25000, "coworker_vouch_bonus")
	await _exit_boss_npc()
	if GameState != null:
		if bool(GameState.get_flag("s3_chose_accept", false)):
			await DialogueManager.play_and_wait("stage3_l5_accept_note")
		elif bool(GameState.get_flag("s3_chose_rewind", false)):
			await DialogueManager.play_and_wait("stage3_l5_rewind_note")

	if camera != null:
		await Director.focus_camera(camera, Vector2(320.0, 160.0), Vector2.ONE, 0.85)
	await DialogueManager.play_and_wait("stage3_l5_head_to_park")
	await get_tree().create_timer(0.5).timeout

	GameState.set_flag("stage3_phase", 5)
	GameState.set_flag("stage3_office_loop", 0)
	GameState.set_flag("stage3_in_past", false)
	GameState.set_flag("stage3_office_done", true)

	Director.busy = false
	Director.change_room("res://levels/stage_1/street_scene.tscn", "SpawnFromOffice")

# ---------------------------------------------------------------------------
# Unified Spot Interaction & Work Minigame Wiring
# ---------------------------------------------------------------------------
func _on_spot_interacted(_actor: Node2D, spot: Interactable) -> void:
	if _resolving_sequence or GameState.is_input_locked() or is_minigame_active() or spot == null:
		return

	match _loop:
		1:
			await _handle_l1_spot(spot)
		2:
			await _handle_l2_spot(spot)
		3:
			await _handle_l3_spot(spot)
		4:
			await _handle_l4a_spot(spot)
		5:
			await _handle_l4b_spot(spot)
		6:
			await _handle_l5_spot(spot)

func _handle_l1_spot(spot: Interactable) -> void:
	if spot != spot_mc_desk:
		return
	_open_office_sort(
		GameState.translate_key("OBJ_MEJA_RAKA", "Meja Raka"),
		maxi(1, 3 - _mc_hits),
		7.5,
		"story",
		0,
		func() -> void:
			_mc_hits += 1
			QuestManager.notify_object_interacted("meja_raka_l1")
			_show_static_status("%s (%d/3)" % [GameState.translate_key("OBJ_MEJA_RAKA", "Meja Raka"), _mc_hits]),
		func() -> void:
			if _mc_hits >= 3:
				GameState.add_money(15000, "stage3_l1")
				await _play_l1_boss_paycut()
	)

func _handle_l2_spot(spot: Interactable) -> void:
	if spot == spot_filing_left or spot == spot_coworker_desk:
		Director.busy = true
		await DialogueManager.play_and_wait("stage3_s2_search_empty")
		spot.enabled = false
		_set_spot_marker(spot, false)
		Director.busy = false
		return

	if spot == spot_cooler_corner and not GameState.has_item("map_biru", 1):
		Director.busy = true
		if blue_folder_prop != null:
			blue_folder_prop.hide()
		GameState.add_item("map_biru", 1)
		await DialogueManager.play_and_wait("stage3_s2_found_folder")
		_configure_l2_spots()
		Director.busy = false
		return

	if spot == spot_dimas_desk:
		if not _dimas_folder_delivered and GameState.has_item("map_biru", 1):
			Director.busy = true
			GameState.remove_item("map_biru", GameState.get_item_count("map_biru"))
			_dimas_folder_delivered = true
			QuestManager.notify_object_interacted("meja_dimas")
			await DialogueManager.play_and_wait("stage3_l2_got_folder")
			_configure_l2_spots()
			Director.busy = false
		elif _dimas_folder_delivered and not _dimas_helped:
			_open_office_typing(
				GameState.translate_key("OBJ_MEJA_DIMAS", "Meja Dimas — Ketik Cepat"),
				2,
				9.0,
				"story",
				0,
				Callable(),
				func() -> void:
					_dimas_helped = true
					QuestManager.notify_object_interacted("bantu_dimas_l2")
					GameState.add_money(15000, "stage3_l2")
					await _play_l2_boss_angry_mc()
			)

func _handle_l3_spot(spot: Interactable) -> void:
	if spot == spot_cooler_corner and not GameState.has_item("map_biru", 1):
		if blue_folder_prop != null:
			blue_folder_prop.hide()
		GameState.add_item("map_biru", 1)
		_configure_l3_spots()
	elif spot == spot_dimas_desk:
		if not _dimas_folder_delivered and GameState.has_item("map_biru", 1):
			GameState.remove_item("map_biru", GameState.get_item_count("map_biru"))
			_dimas_folder_delivered = true
			QuestManager.notify_object_interacted("bantu_tim_s3")
			_configure_l3_spots()
		elif _dimas_folder_delivered and not _dimas_helped:
			_dimas_helped = true
			QuestManager.notify_object_interacted("bantu_tim_s3")
			_configure_l3_spots()
	elif spot == spot_mc_desk and _mc_hits < 3:
		_open_office_focus(
			GameState.translate_key("OBJ_MEJA_RAKA", "Meja Raka — Audit Prioritas"),
			maxi(1, 3 - _mc_hits),
			1.18,
			0.26,
			"story",
			0,
			func() -> void:
				_mc_hits += 1
				QuestManager.notify_object_interacted("meja_raka_kerja")
				_configure_l3_spots()
				_update_timed_status_ui(),
			func() -> void:
				if _mc_hits >= 3 and _dimas_folder_delivered and _dimas_helped:
					if not _l3_reward_paid:
						_l3_reward_paid = true
						GameState.add_money(25000, "stage3_l3")
					await _play_l3_boss_no_bonus_and_rina()
		)
		return

	if _mc_hits >= 3 and _dimas_folder_delivered and _dimas_helped:
		if not _l3_reward_paid:
			_l3_reward_paid = true
			GameState.add_money(25000, "stage3_l3")
		await _play_l3_boss_no_bonus_and_rina()

func _handle_l4a_spot(spot: Interactable) -> void:
	if spot == spot_cooler_corner and not GameState.has_item("map_biru", 1):
		if blue_folder_prop != null:
			blue_folder_prop.hide()
		GameState.add_item("map_biru", 1)
		_configure_l4_all_spots()
	elif spot == spot_dimas_desk and not _dimas_folder_delivered and GameState.has_item("map_biru", 1):
		GameState.remove_item("map_biru", GameState.get_item_count("map_biru"))
		_dimas_folder_delivered = true
		QuestManager.notify_object_interacted("bantu_tim_s3")
		_configure_l4_all_spots()
	elif spot == spot_coworker_desk and not _rina_helped:
		_open_office_typing(
			GameState.translate_key("OBJ_MEJA_REKAN", "Meja Rina — Revisi Slide"),
			1,
			8.0,
			"story",
			0,
			Callable(),
			func() -> void:
				_rina_helped = true
				QuestManager.notify_object_interacted("bantu_tim_s3")
				_configure_l4_all_spots()
				if _dimas_folder_delivered and _rina_helped and _mc_hits >= 3:
					_round_time = 0.0
					await _play_l4a_timeout_and_unlock()
		)
		return
	elif spot == spot_mc_desk and _mc_hits < 3:
		_open_office_sort(
			GameState.translate_key("OBJ_MEJA_RAKA", "Meja Raka"),
			maxi(1, 3 - _mc_hits),
			5.5,
			"story",
			0,
			func() -> void:
				_mc_hits += 1
				QuestManager.notify_object_interacted("meja_raka_kerja")
				_configure_l4_all_spots()
				_update_timed_status_ui(),
			func() -> void:
				if _dimas_folder_delivered and _rina_helped and _mc_hits >= 3:
					_round_time = 0.0
					await _play_l4a_timeout_and_unlock()
		)
		return

	if _dimas_folder_delivered and _rina_helped and _mc_hits >= 3:
		_round_time = 0.0
		await _play_l4a_timeout_and_unlock()

func _handle_l4b_spot(spot: Interactable) -> void:
	if spot == spot_cooler_corner and not GameState.has_item("map_biru", 1) and not _dimas_folder_delivered:
		if blue_folder_prop != null:
			blue_folder_prop.hide()
		GameState.add_item("map_biru", 1)
		if not _l4b_tripped:
			_l4b_tripped = true
			await _play_inline_trip_stumble()
		_configure_l4_all_spots()
		return

	if spot == spot_dimas_desk and not _dimas_folder_delivered and GameState.has_item("map_biru", 1):
		GameState.remove_item("map_biru", GameState.get_item_count("map_biru"))
		_dimas_folder_delivered = true
		QuestManager.notify_object_interacted("bantu_tim_s3")
		if dimas_actor != null:
			Director.show_actor_emote(dimas_actor, "?")
		_configure_l4_all_spots()
		_update_timed_status_ui()
		await _check_l4b_all_done()
		return

	if spot == spot_coworker_desk and not _rina_helped:
		_open_office_typing(
			GameState.translate_key("OBJ_MEJA_REKAN", "Meja Rina — Revisi Slide"),
			1,
			8.5,
			"story",
			0,
			Callable(),
			func() -> void:
				_rina_helped = true
				QuestManager.notify_object_interacted("bantu_tim_s3")
				if coworker_actor != null:
					Director.show_actor_emote(coworker_actor, "!")
				if messy_papers != null:
					messy_papers.show()
					_update_messy_papers_level(3)
				_configure_l4_all_spots()
				_update_timed_status_ui()
				await _check_l4b_all_done()
		)
		return

	if spot == spot_mc_desk and _mc_hits < 3:
		_open_office_focus(
			GameState.translate_key("OBJ_MEJA_RAKA", "Meja Raka — Audit Fokus"),
			maxi(1, 3 - _mc_hits),
			1.24,
			0.25,
			"story",
			0,
			func() -> void:
				_mc_hits += 1
				QuestManager.notify_object_interacted("meja_raka_kerja")
				_configure_l4_all_spots()
				_update_timed_status_ui(),
			func() -> void:
				await _check_l4b_all_done()
		)

func _handle_l5_spot(spot: Interactable) -> void:
	if spot == spot_cooler_corner and not GameState.has_item("map_biru", 1) and not _dimas_folder_delivered:
		if blue_folder_prop != null:
			blue_folder_prop.hide()
		GameState.add_item("map_biru", 1)
		_configure_l5_spots()
	elif spot == spot_dimas_desk and not _dimas_folder_delivered and GameState.has_item("map_biru", 1):
		GameState.remove_item("map_biru", GameState.get_item_count("map_biru"))
		_dimas_folder_delivered = true
		QuestManager.notify_object_interacted("meja_dimas_final")
		_configure_l5_spots()
	elif spot == spot_mc_desk and _mc_hits < 3:
		_open_office_focus(
			GameState.translate_key("OBJ_MEJA_RAKA", "Meja Raka — Audit Tenang"),
			maxi(1, 3 - _mc_hits),
			1.05,
			0.30,
			"calm",
			0,
			func() -> void:
				_mc_hits += 1
				QuestManager.notify_object_interacted("meja_raka_final")
				_configure_l5_spots(),
			func() -> void:
				if _dimas_folder_delivered and _mc_hits >= 3:
					if not _l5_reward_paid:
						_l5_reward_paid = true
						GameState.add_money(35000, "stage3_l5")
					await _play_l5_final_acceptance()
		)
		return

	if _dimas_folder_delivered and _mc_hits >= 3:
		if not _l5_reward_paid:
			_l5_reward_paid = true
			GameState.add_money(35000, "stage3_l5")
		await _play_l5_final_acceptance()

# ---------------------------------------------------------------------------
# Shared Actor, Rewind, UI, and Outfit Helpers
# ---------------------------------------------------------------------------
func _enter_boss_npc() -> void:
	if boss_actor == null:
		return
	boss_actor.flip_h = false
	boss_actor.position = Vector2(604.0, 290.0)
	boss_actor.modulate.a = 0.0
	boss_actor.show()
	boss_actor.play(&"idle_stand")
	if player_anim != null:
		player_anim.flip_h = false
	var boss_in: Tween = create_tween().set_parallel()
	boss_in.tween_property(boss_actor, "position:x", 416.0, 0.70).set_trans(Tween.TRANS_SINE)
	boss_in.tween_property(boss_actor, "modulate:a", 1.0, 0.35)
	if camera != null:
		Director.start_camera_tween(camera, Vector2(360.0, 224.0), Vector2(1.40, 1.40), 0.70)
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

func _prepare_loop_visual_on_peak(loop_num: int) -> void:
	_set_office_lighting(LIGHT_MORNING)
	if TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	if blue_folder_prop != null:
		blue_folder_prop.show()
	if player != null:
		player.global_position = Vector2(280.0, 282.0)
	if player_anim != null:
		player_anim.rotation_degrees = 0.0
		player_anim.position.y = _player_anim_base_y
	var show_mess: bool = loop_num == 4 or loop_num == 5
	if messy_papers != null:
		messy_papers.visible = show_mess
		_update_messy_papers_level(1 if show_mess else 0)
	if frustration_vignette != null:
		frustration_vignette.color.a = 0.0
		frustration_vignette.hide()
	if camera != null and player != null:
		Director.snap_camera_focus(camera, player.global_position, Vector2.ONE)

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

func _show_static_status(text_str: String) -> void:
	if status_panel != null:
		status_panel.show()
	if status_label != null:
		status_label.text = text_str

func _format_l4_remaining() -> String:
	var rem: Array[String] = []
	if not _dimas_folder_delivered:
		rem.append("Dimas")
	if not _rina_helped:
		rem.append("Rina")
	if _mc_hits < 3:
		rem.append("Meja (%d/3)" % _mc_hits)
	return ", ".join(rem)

func _update_timed_status_ui() -> void:
	if status_label == null:
		return
	if _loop == 4:
		var fmt_4a: String = GameState.translate_key("UI_S3_L4A_STATUS", "Semua tugas (%.1fs)! Map Biru -> Dimas, Rina, & Meja Raka")
		status_label.text = fmt_4a % _round_time
		return
	if _loop == 5:
		var fmt_4b: String = GameState.translate_key("UI_S3_L4B_STATUS", "[Q] Slow-Mo! Selesaikan semua tugas: %s (%.1fs)")
		status_label.text = fmt_4b % [_format_l4_remaining(), _round_time]
		return
	var pct: int = mini(100, _mc_hits * 34)
	var fmt: String = GameState.translate_key("UI_S3_CLOCK_FMT", "Loop %d  |  Sisa Waktu: %.0fs  |  Tugas: %d%%")
	status_label.text = fmt % [_loop, _round_time, pct]

func _update_messy_papers_level(level: int) -> void:
	if messy_papers == null:
		return
	var idx: int = 0
	for child: Node in messy_papers.get_children():
		if child is CanvasItem:
			(child as CanvasItem).visible = idx < level * 4
		idx += 1

func _push_next_notif() -> void:
	var keys: Array[String] = ["UI_S3_NOTIF_1", "UI_S3_NOTIF_2", "UI_S3_NOTIF_3", "UI_S3_NOTIF_MEETING"]
	var k: String = keys[_notif_idx % keys.size()]
	_notif_idx += 1
	_push_notif(GameState.translate_key(k, k))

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
	lbl.add_theme_font_size_override("font_size", 7)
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

func _maybe_offer_coworker_coffee_boost(quest_target_id: String) -> void:
	if _coffee_shared_this_stage or not GameState.has_item("kopi_traktiran", 1):
		return
	var chosen: int = await _prompt_two_choice(
		"Punya Kopi Traktiran!",
		"[1] Bagikan Kopi ke Dimas & Rina (-1 Tugas Meja, +2 Bond)",
		"[2] Simpan untuk Nanti"
	)
	if chosen != 1:
		return
	if GameState.remove_item("kopi_traktiran", 1):
		_coffee_shared_this_stage = true
		GameState.add_coworker_bond(2)
		_mc_hits = mini(2, _mc_hits + 1)
		QuestManager.notify_object_interacted(quest_target_id)
		if dimas_actor != null:
			Director.show_actor_emote(dimas_actor, "!")
		if coworker_actor != null:
			Director.show_actor_emote(coworker_actor, "!")

func _prompt_two_choice(title_txt: String, opt1_txt: String, opt2_txt: String) -> int:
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
	pnl.offset_left = -165
	pnl.offset_top = -52
	pnl.offset_right = 165
	pnl.offset_bottom = 52
	pnl.add_theme_stylebox_override("panel", sb_card)
	layer_ui.add_child(pnl)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	pnl.add_child(vbox)

	var t_lbl: Label = Label.new()
	t_lbl.text = title_txt
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.add_theme_font_override("font", FONT_BOLD)
	t_lbl.add_theme_font_size_override("font_size", 9)
	t_lbl.add_theme_color_override("font_color", Color(0.35, 0.16, 0.06, 1.0))
	vbox.add_child(t_lbl)

	var picked: Array[int] = [0]
	for idx_pair: Array in [[1, opt1_txt], [2, opt2_txt]]:
		var choice_idx: int = int(idx_pair[0])
		var btn: Button = Button.new()
		btn.text = String(idx_pair[1])
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_override("font", FONT_REG)
		btn.add_theme_font_size_override("font_size", 7)
		btn.add_theme_color_override("font_color", Color(0.16, 0.11, 0.08, 1.0))
		btn.add_theme_stylebox_override("normal", sb_n)
		btn.add_theme_stylebox_override("hover", sb_a)
		btn.add_theme_stylebox_override("pressed", sb_a)
		btn.pressed.connect(func() -> void: picked[0] = choice_idx)
		vbox.add_child(btn)

	while picked[0] == 0 and is_inside_tree():
		if Input.is_action_just_pressed("choice_1"):
			picked[0] = 1
		elif Input.is_action_just_pressed("choice_2"):
			picked[0] = 2
		await get_tree().process_frame

	layer_ui.queue_free()
	GameState.menu_active = false
	return picked[0]
