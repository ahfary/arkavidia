# Stage 4 Cafe Scene: MC arrives hurried with messy hair & no perfume; Laura jokes about his look,
# reveals she forgot one sock too, and both enjoy an imperfect yet happy cafe date.
extends StageArea

const FORMAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_extra_frames.tres")
const CASUAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_casual_extra_frames.tres")
const FORMAL_MESSY_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_formal_messy_extra_frames.tres")
const CASUAL_MESSY_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_casual_messy_extra_frames.tres")

const LIGHT_AFTERNOON_CAFE: Color = Color(1.0, 0.92, 0.82, 1.0)
const LIGHT_GOLDEN_FINALE: Color = Color(1.0, 0.84, 0.68, 1.0)
const LIGHT_STAGE5_DUSK_CAFE: Color = Color(0.96, 0.78, 0.64, 1.0)
const PANEL_TEX: Texture2D = preload("res://assets/ui/dialogue_panel_9patch.png")
const BTN_NORMAL_TEX: Texture2D = preload("res://assets/ui/choice_button_normal_9patch.png")
const BTN_ACTIVE_TEX: Texture2D = preload("res://assets/ui/choice_button_active_9patch.png")
const FONT_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const FONT_REG: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")
const BUTTERFLY_SHEET: Texture2D = preload("res://assets/sprites/characters/entity_angel_butterfly_spritesheet.png")
const QTE_KEYS: Array[String] = ["W", "A", "S", "D", "E", "Q", "R", "SPACE"]
const QTE_MAX_MISSES: int = 3
const QTE_MIN_CHECKS: int = 4

@onready var time_modulate: CanvasModulate = get_node_or_null("TimeModulate") as CanvasModulate
@onready var player: CharacterBody2D = $CharacterBody2D
@onready var player_anim: AnimatedSprite2D = $CharacterBody2D/AnimatedSprite2D
@onready var sit_sprite: AnimatedSprite2D = get_node_or_null("CharacterBody2D/SitSprite") as AnimatedSprite2D
@onready var extra_anim: AnimatedSprite2D = get_node_or_null("CharacterBody2D/ExtraActionSprite") as AnimatedSprite2D
@onready var hand_glow_light: Polygon2D = get_node_or_null("CharacterBody2D/HandGlowLight") as Polygon2D
@onready var messy_hair_prop: Polygon2D = get_node_or_null("CharacterBody2D/MessyHairProp") as Polygon2D
@onready var tray_prop: Node2D = get_node_or_null("CharacterBody2D/TrayProp") as Node2D
@onready var camera: Camera2D = get_node_or_null("CharacterBody2D/Camera2D") as Camera2D
@onready var laura_actor: Node2D = get_node_or_null("LauraActor") as Node2D
@onready var laura_anim: AnimatedSprite2D = get_node_or_null("LauraActor/AnimatedSprite2D") as AnimatedSprite2D
@onready var barista_actor: AnimatedSprite2D = get_node_or_null("BaristaActor") as AnimatedSprite2D
@onready var table_order_props: Node2D = get_node_or_null("TableOrderProps") as Node2D
@onready var ambient_motes: Node2D = get_node_or_null("AmbientMotes") as Node2D
@onready var butterfly: AnimatedSprite2D = get_node_or_null("AngelButterfly") as AnimatedSprite2D
@onready var spawn_door: Marker2D = get_node_or_null("SpawnDoor") as Marker2D
@onready var chair_spot: Marker2D = get_node_or_null("ChairSpot") as Marker2D

@onready var spot_laura_table: Interactable = $Spots/SpotLauraTable
@onready var spot_counter: Interactable = $Spots/SpotCounter

@onready var status_panel: PanelContainer = get_node_or_null("CafeHUD/StatusPanel") as PanelContainer
@onready var status_label: Label = get_node_or_null("CafeHUD/StatusPanel/Margin/StatusLabel") as Label
@onready var mg_panel: PanelContainer = get_node_or_null("CafeHUD/TrayMinigamePanel") as PanelContainer
@onready var mg_title_label: Label = get_node_or_null("CafeHUD/TrayMinigamePanel/Margin/VBox/HeaderRow/MinigameTitle") as Label
@onready var mg_hint_label: Label = get_node_or_null("CafeHUD/TrayMinigamePanel/Margin/VBox/HeaderRow/MinigameHint") as Label
@onready var mg_bar_track: ColorRect = get_node_or_null("CafeHUD/TrayMinigamePanel/Margin/VBox/BarTrack") as ColorRect
@onready var mg_green_zone: ColorRect = get_node_or_null("CafeHUD/TrayMinigamePanel/Margin/VBox/BarTrack/GreenZone") as ColorRect
@onready var mg_cursor: ColorRect = get_node_or_null("CafeHUD/TrayMinigamePanel/Margin/VBox/BarTrack/Cursor") as ColorRect
@onready var mg_feedback_label: Label = get_node_or_null("CafeHUD/TrayMinigamePanel/Margin/VBox/FeedbackLabel") as Label

@onready var s5_blackout: ColorRect = get_node_or_null("Stage5EndOverlay/BlackoutRect") as ColorRect
@onready var s5_end_panel: PanelContainer = get_node_or_null("Stage5EndOverlay/EndPanel") as PanelContainer
@onready var s5_title_label: Label = get_node_or_null("Stage5EndOverlay/EndPanel/Margin/VBox/TitleLabel") as Label
@onready var s5_desc_label: Label = get_node_or_null("Stage5EndOverlay/EndPanel/Margin/VBox/DescLabel") as Label
@onready var s5_replay_s5_btn: Button = get_node_or_null("Stage5EndOverlay/EndPanel/Margin/VBox/BtnReplayStage5") as Button
@onready var s5_replay_s4_btn: Button = get_node_or_null("Stage5EndOverlay/EndPanel/Margin/VBox/BtnReplayStage4") as Button
@onready var s5_back_prolog_btn: Button = get_node_or_null("Stage5EndOverlay/EndPanel/Margin/VBox/BtnBackProlog") as Button
@onready var quest_hud: CanvasLayer = get_node_or_null("QuestHUD") as CanvasLayer

var _met_laura: bool = false
var _ordered: bool = false
var _served: bool = false
var _resolving_sequence: bool = false
var _stage5_end_ready: bool = false
var _stage5_transitioning: bool = false
var _mote_time: float = 0.0
var _mote_base_ys: Array[float] = []
var _is_messy_look: bool = false
var _bfly_prev_pos: Vector2 = Vector2(548.0, 74.0)
var _bfly_last_shimmer_t: float = -1.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Steady-hands tray timing-bar minigame state.
var _minigame_active: bool = false
var _mg_title: String = ""
var _mg_hits_done: int = 0
var _mg_hits_needed: int = 2
var _mg_cursor_t: float = 0.0
var _mg_dir: float = 1.0
var _mg_speed: float = 1.0
var _mg_zone_start: float = 0.38
var _mg_zone_width: float = 0.26
var _mg_guard: float = 0.0
var _mg_on_hit: Callable = Callable()
var _mg_on_complete: Callable = Callable()

# Interactive slow coffee-carry walk + rhythm skillcheck QTE state.
var _carry_qte_active: bool = false
var _carry_walk_t: float = 0.0
var _qte_gap_rem: float = 0.0
var _qte_active_key: String = ""
var _qte_window_max: float = 1.65
var _qte_window_rem: float = 0.0
var _qte_hits: int = 0
var _qte_misses: int = 0
var _qte_checks_shown: int = 0
var _qte_failed: bool = false
var _qte_stumble_rem: float = 0.0
var _butterfly_gift_prop: Sprite2D = null
var _shirt_stain_prop: Polygon2D = null
var _qte_panel: PanelContainer = null
var _qte_header_label: Label = null
var _qte_key_button: Button = null
var _qte_timer_bar: ProgressBar = null
var _qte_feedback_label: Label = null
var _qte_btn_style_wait: StyleBoxFlat = null
var _qte_btn_style_hit: StyleBoxFlat = null
var _qte_btn_style_miss: StyleBoxFlat = null

func _ready() -> void:
	_rng.randomize()
	var is_stage5: bool = GameState.is_stage_5_active()
	if not is_stage5 and not GameState.is_stage_4_active():
		GameState.start_stage_4(3)
	if is_stage5:
		GameState.set_flag("stage5_phase", 4)
	else:
		GameState.set_flag("stage4_phase", 3)
		GameState.set_flag("stage4_cafe_loop", 1)

	if time_modulate != null:
		time_modulate.color = LIGHT_STAGE5_DUSK_CAFE if is_stage5 else LIGHT_AFTERNOON_CAFE
	if laura_anim != null:
		laura_anim.flip_h = true
		laura_anim.play(&"sit")
	if barista_actor != null:
		barista_actor.flip_h = true
		barista_actor.play(&"idle")
	if table_order_props != null:
		table_order_props.visible = is_stage5
	if tray_prop != null:
		tray_prop.hide()
	var show_messy: bool = _compute_show_messy(is_stage5)
	_apply_messy_appearance(show_messy)
	_ensure_shirt_stain_prop()
	if _shirt_stain_prop != null:
		_shirt_stain_prop.visible = (not is_stage5) and bool(GameState.get_flag("s4_arrived_stained", false))
	if butterfly != null:
		butterfly.hide()
	if status_panel != null:
		status_panel.hide()
	if mg_panel != null:
		mg_panel.hide()
	if s5_blackout != null:
		s5_blackout.hide()
		s5_blackout.color = Color(0.0, 0.0, 0.0, 0.0)
	if s5_end_panel != null:
		s5_end_panel.modulate.a = 1.0
		s5_end_panel.hide()
	_configure_stage5_end_panel()
	_cache_ambient_motes()
	_ensure_butterfly_gift_prop()
	if _butterfly_gift_prop != null:
		_butterfly_gift_prop.visible = is_stage5 and bool(GameState.get_flag("s4_gave_laura_gift", false))
	_ensure_qte_hud()

	if not GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.connect(_on_outfit_changed)
	_sync_outfit_sprites()
	_connect_spots()
	_disable_all_spots()

	await super._ready()
	if is_stage5:
		await _play_stage5_cafe_ending()
	else:
		await _start_cafe_date()

func _exit_tree() -> void:
	_stop_cafe_carry_qte()
	if GameState != null:
		GameState.minigame_active = false

func _process(delta: float) -> void:
	_update_ambient_motes(delta)
	if _carry_qte_active and not _resolving_sequence and not GameState.is_input_locked():
		_update_cafe_carry_qte(delta)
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
			mg_hint_label.text = GameState.translate_key("UI_S4_TRAY_SLOWMO", "[Q] Fokus Aktif!") if TimeManager.is_slow_mo_active() else "[Space / E]"

func _input(event: InputEvent) -> void:
	if not _carry_qte_active or _resolving_sequence:
		return
	if GameState != null and GameState.is_input_locked():
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo:
			var pressed_id: String = _keycode_to_qte_id(kev.keycode)
			if not pressed_id.is_empty():
				get_viewport().set_input_as_handled()
				if not _qte_active_key.is_empty():
					submit_qte_key(pressed_id)

func _unhandled_input(event: InputEvent) -> void:
	if _stage5_end_ready and not _stage5_transitioning:
		if event.is_action_pressed("choice_1"):
			get_viewport().set_input_as_handled()
			_replay_stage_5()
			return
		if event.is_action_pressed("choice_2"):
			get_viewport().set_input_as_handled()
			_replay_stage_4_from_s5()
			return
		if event.is_action_pressed("choice_3"):
			get_viewport().set_input_as_handled()
			_replay_prolog()
			return
	if _restarting or GameState.is_input_locked():
		return
	if event.is_action_pressed("restart"):
		_restarting = true
		close_tray_minigame()
		get_viewport().set_input_as_handled()
		if GameState.is_stage_5_active():
			GameState.start_stage_5(1)
			Director.change_room("res://levels/stage_5/stage5_storm_scene.tscn", "SpawnEntry")
		else:
			GameState.start_stage_4(1)
			Director.change_room("res://levels/stage_1/park_scene.tscn", "SpawnFromStreet")
		return
	if _minigame_active and not _resolving_sequence:
		if _mg_guard <= 0.0 and (event.is_action_pressed("attack") or event.is_action_pressed("skip_dialogue") or event.is_action_pressed("interact")) and not event.is_echo():
			get_viewport().set_input_as_handled()
			attempt_tray_hit()
			return
		if event.is_action_pressed("pause") and not event.is_echo():
			get_viewport().set_input_as_handled()
			close_tray_minigame()
			return
	super._unhandled_input(event)

# ---------------------------------------------------------------------------
# Steady-Hands Tray Timing-Bar Minigame
# ---------------------------------------------------------------------------
func is_minigame_active() -> bool:
	return _minigame_active

func open_tray_minigame(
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
	_mg_update_labels(GameState.translate_key("UI_S4_TRAY_HINT", "Tekan [Space] / [E] di area hijau biar nggak tumpah!"), Color(0.92, 0.95, 1.0, 1.0))
	_mg_layout_bar()
	if mg_panel != null:
		mg_panel.show()

func close_tray_minigame() -> void:
	_minigame_active = false
	_mg_on_hit = Callable()
	_mg_on_complete = Callable()
	if GameState != null:
		GameState.minigame_active = false
	if mg_panel != null:
		mg_panel.hide()

func attempt_tray_hit() -> bool:
	if not _minigame_active:
		return false
	var hit: bool = _mg_cursor_t >= (_mg_zone_start - 0.025) and _mg_cursor_t <= (_mg_zone_start + _mg_zone_width + 0.025)
	if hit:
		_mg_hits_done += 1
		var hit_cb: Callable = _mg_on_hit
		var done_cb: Callable = _mg_on_complete
		var finished: bool = _mg_hits_done >= _mg_hits_needed
		if finished:
			close_tray_minigame()
		else:
			_mg_guard = 0.10
			_mg_randomize_zone()
			var fmt_hit: String = GameState.translate_key("UI_S4_TRAY_HIT", "Stabil! (%d/%d)")
			_mg_update_labels(fmt_hit % [_mg_hits_done, _mg_hits_needed], Color(0.55, 1.0, 0.65, 1.0))
			_mg_layout_bar()
		if hit_cb.is_valid():
			hit_cb.call()
		if finished and done_cb.is_valid():
			done_cb.call()
		return true

	_mg_guard = 0.22
	_mg_update_labels(GameState.translate_key("UI_S4_TRAY_MISS", "Goyang dikit! Coba lagi!"), Color(1.0, 0.58, 0.55, 1.0))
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
# Stage 4-3: Hurried Arrival -> Laura's Joke & One-Sock Reveal -> Happy Date
# ---------------------------------------------------------------------------
func _start_cafe_date() -> void:
	_reset_date_state()
	Director.busy = true
	_set_hud_visible(false)

	if player != null:
		player.call("set_cutscene_animation", &"run", false)
		var step_in: Tween = create_tween()
		step_in.tween_property(player, "global_position", Vector2(140.0, 282.0), 0.65).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(238.0, 224.0), Vector2(1.24, 1.24), 0.85)
		await step_in.finished
		player.call("clear_cutscene_animation")
		Director.show_actor_emote(player, "!")

	await DialogueManager.play_and_wait(get_stage4_arrive_dialogue_id())
	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.55)

	_set_hud_visible(true)
	QuestManager.force_start_quest("stage4_3_kencan_awal", true)
	_configure_spots()
	if bool(GameState.get_flag("s4_arrived_stained", false)):
		_show_status("Datang apa adanya meski baju kena lumpur! Hampiri Laura di meja.")
	elif bool(GameState.get_flag("s4_arrived_clean", false)):
		_show_status("Tiba rapi tanpa rewind! Hampiri Laura di meja.")
	else:
		_show_status(GameState.translate_key("UI_S4_L1_STATUS_MEET", "Hampiri Laura di meja dekat jendela."))
	Director.busy = false

func get_stage4_arrive_dialogue_id() -> String:
	if GameState != null and bool(GameState.get_flag("s4_arrived_stained", false)):
		return "stage4_cafe_arrive_stained"
	if GameState != null and bool(GameState.get_flag("s4_arrived_clean", false)):
		return "stage4_cafe_arrive_clean"
	return "stage4_cafe_arrive"

func get_stage4_meet_dialogue_id() -> String:
	if GameState != null and bool(GameState.get_flag("s4_arrived_stained", false)):
		return "stage4_cafe_meet_stained"
	if GameState != null and bool(GameState.get_flag("s4_arrived_clean", false)):
		return "stage4_cafe_meet_clean"
	return "stage4_cafe_laura_joke"

func get_stage4_almost_rewind_dialogue_id() -> String:
	if GameState != null and bool(GameState.get_flag("s4_arrived_stained", false)):
		return "stage4_cafe_almost_rewind_stained"
	if GameState != null and bool(GameState.get_flag("s4_arrived_clean", false)):
		return "stage4_cafe_almost_rewind_clean"
	return "stage4_cafe_almost_rewind"

func get_stage4_happy_end_dialogue_id() -> String:
	if GameState != null and bool(GameState.get_flag("s4_arrived_stained", false)):
		return "stage4_cafe_happy_end_stained"
	if GameState != null and bool(GameState.get_flag("s4_arrived_clean", false)):
		return "stage4_cafe_happy_end_clean"
	return "stage4_cafe_happy_end"

func _ensure_shirt_stain_prop() -> void:
	if _shirt_stain_prop != null or player == null:
		return
	_shirt_stain_prop = Polygon2D.new()
	_shirt_stain_prop.name = "ShirtStainProp"
	_shirt_stain_prop.z_index = 2
	_shirt_stain_prop.position = Vector2(1.0, -24.0)
	_shirt_stain_prop.color = Color(0.32, 0.21, 0.12, 0.92)
	_shirt_stain_prop.polygon = PackedVector2Array([-4, -3, 2, -5, 6, -1, 3, 5, -3, 4, -6, 0])
	_shirt_stain_prop.hide()
	player.add_child(_shirt_stain_prop)

func _configure_spots() -> void:
	_disable_all_spots()
	if not _met_laura:
		_enable_spot(spot_laura_table, "PROMPT_TALK")
	elif not _ordered:
		_enable_spot(spot_counter, "PROMPT_ORDER")
	elif not _served:
		_enable_spot(spot_laura_table, "PROMPT_SERVE")

func _on_spot_interacted(_actor: Node2D, spot: Interactable) -> void:
	if _resolving_sequence or GameState.is_input_locked() or _minigame_active or spot == null:
		return
	await _handle_spot(spot)

func _handle_spot(spot: Interactable) -> void:
	if spot == spot_laura_table and not _met_laura:
		await _play_meet_and_onesock_scene()
		return

	if spot == spot_counter and _met_laura and not _ordered:
		Director.busy = true
		await _open_cafe_order_choice()
		await DialogueManager.play_and_wait("stage4_cafe_order")
		_ordered = true
		if tray_prop != null:
			tray_prop.show()
		QuestManager.notify_object_interacted("kasir_kafe_l1")
		_configure_spots()
		start_cafe_carry_qte()
		_show_status("Raka membawa kopi pelan-pelan ke meja kiri — ikuti rhythm skillcheck!")
		Director.busy = false
		return

	if spot == spot_laura_table and _ordered and not _served:
		await _complete_carry_walk_and_serve()

func _complete_carry_walk_and_serve(was_spilled: bool = false) -> void:
	if _served or _resolving_sequence:
		return
	_served = true
	var had_qte: bool = _carry_qte_active or _qte_checks_shown > 0
	var qte_misses: int = _qte_misses
	var qte_hits: int = _qte_hits
	_stop_cafe_carry_qte()
	if not was_spilled and had_qte and qte_hits > 0 and qte_misses == 0:
		GameState.set_flag("s4_tray_perfect", true)
		GameState.add_money(20000, "s4_tray_perfect")
		GameState.add_laura_bond(1)
	await _play_imperfect_happy_finale(was_spilled)

func _play_meet_and_onesock_scene() -> void:
	_resolving_sequence = true
	Director.busy = true
	_disable_all_spots()
	if status_panel != null:
		status_panel.hide()
	_set_hud_visible(false)

	await _sit_mc_at_table()
	if camera != null:
		await Director.focus_camera(camera, Vector2(238.0, 224.0), Vector2(1.42, 1.42), 0.5)

	if laura_anim != null:
		laura_anim.play(&"talk")
	await DialogueManager.play_and_wait(get_stage4_meet_dialogue_id())
	if GameState != null and GameState.laura_bond >= 2:
		await DialogueManager.play_and_wait("stage4_cafe_bond_warm_greet")
	if laura_anim != null:
		laura_anim.play(&"sit")

	# MC raises glowing hand considering another rewind, then Laura catches his odd gesture!
	if camera != null:
		await Director.focus_camera(camera, Vector2(186.0, 224.0), Vector2(1.75, 1.75), 0.55)
	if sit_sprite != null:
		sit_sprite.hide()
	if extra_anim != null:
		extra_anim.flip_h = false
		extra_anim.show()
		extra_anim.speed_scale = 0.75
		extra_anim.play(&"hand_action")
	await get_tree().create_timer(0.38).timeout
	if extra_anim != null:
		extra_anim.speed_scale = 1.0
		extra_anim.play(&"hand_glow")
	if hand_glow_light != null:
		hand_glow_light.modulate.a = 0.0
		hand_glow_light.scale = Vector2(0.55, 0.55)
		hand_glow_light.show()
		var glow_in: Tween = hand_glow_light.create_tween().set_parallel()
		glow_in.tween_property(hand_glow_light, "modulate:a", 0.55, 0.35)
		glow_in.tween_property(hand_glow_light, "scale", Vector2(1.05, 1.05), 0.35)
		await glow_in.finished

	await DialogueManager.play_and_wait(get_stage4_almost_rewind_dialogue_id())

	if camera != null:
		await Director.focus_camera(camera, Vector2(238.0, 224.0), Vector2(1.48, 1.48), 0.40)
	if laura_actor != null:
		Director.show_actor_emote(laura_actor, "?")
	if laura_anim != null:
		laura_anim.play(&"talk")
	await DialogueManager.play_and_wait("stage4_cafe_laura_what_doing")
	if laura_anim != null:
		laura_anim.play(&"sit")

	if hand_glow_light != null:
		var glow_out: Tween = hand_glow_light.create_tween().set_parallel()
		glow_out.tween_property(hand_glow_light, "modulate:a", 0.0, 0.4)
		glow_out.tween_property(hand_glow_light, "scale", Vector2(0.5, 0.5), 0.4)
		await glow_out.finished
		hand_glow_light.hide()
	if extra_anim != null:
		extra_anim.hide()
	if sit_sprite != null:
		sit_sprite.flip_h = false
		sit_sprite.show()
		sit_sprite.play(&"sit")

	if camera != null:
		await Director.focus_camera(camera, Vector2(238.0, 224.0), Vector2(1.44, 1.44), 0.45)
	if laura_anim != null:
		laura_anim.play(&"talk")
	await DialogueManager.play_and_wait("stage4_cafe_laura_onesock")
	if laura_anim != null:
		laura_anim.play(&"sit")

	await _stand_mc_from_table()
	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.45)

	_met_laura = true
	_resolving_sequence = false
	QuestManager.notify_object_interacted("meja_laura_l1")
	_set_hud_visible(true)
	_configure_spots()
	_show_status(GameState.translate_key("UI_S4_L1_STATUS_ORDER", "Pesan kopi & roti panggang di kasir."))
	Director.busy = false

func _play_imperfect_happy_finale(was_spilled: bool = false) -> void:
	if _resolving_sequence:
		return
	_resolving_sequence = true
	_served = true
	close_tray_minigame()
	Director.busy = true
	_disable_all_spots()
	if status_panel != null:
		status_panel.hide()
	_set_hud_visible(false)
	if TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()

	var nampan_cnt: int = GameState.get_item_count("nampan_kopi")
	if nampan_cnt > 0:
		GameState.remove_item("nampan_kopi", nampan_cnt)
	if tray_prop != null:
		tray_prop.hide()
	if table_order_props != null:
		table_order_props.rotation = 0.14 if was_spilled else 0.0
		table_order_props.show()
	QuestManager.notify_object_interacted("sajikan_l1")

	await _sit_mc_at_table()
	if time_modulate != null:
		var warm_tw: Tween = time_modulate.create_tween()
		warm_tw.tween_property(time_modulate, "color", LIGHT_GOLDEN_FINALE, 1.2).set_trans(Tween.TRANS_SINE)
	if camera != null:
		await Director.focus_camera(camera, Vector2(238.0, 224.0), Vector2(1.44, 1.44), 0.55)

	if laura_anim != null:
		laura_anim.play(&"talk")
	if was_spilled:
		await DialogueManager.play_and_wait("stage4_cafe_tray_spilled")
	else:
		var order_choice: String = String(GameState.get_flag("s4_order_choice", "hangat"))
		if order_choice == "hangat":
			await DialogueManager.play_and_wait("stage4_cafe_serve_warm")
		else:
			await DialogueManager.play_and_wait("stage4_cafe_serve_fun")
		if String(GameState.get_flag("s4_cafe_paid_tier", "")) == "spesial":
			await DialogueManager.play_and_wait("stage4_cafe_spesial_comment")

	await _maybe_offer_laura_gift()

	if laura_anim != null:
		laura_anim.play(&"talk")
	await DialogueManager.play_and_wait(get_stage4_happy_end_dialogue_id())
	if GameState != null and GameState.laura_bond >= 4:
		await DialogueManager.play_and_wait("stage4_cafe_high_bond_end")
	if laura_anim != null:
		laura_anim.play(&"sit")

	if camera != null:
		await Director.focus_camera(camera, Vector2(320.0, 160.0), Vector2.ONE, 1.35)
	await get_tree().create_timer(0.95).timeout

	GameState.set_flag("stage4_date_done", true)
	Director.busy = false
	await Director.play_timeskip_and_change_room(
		"TIMESKIP_NEXT_MORNING",
		"res://node_2d.tscn",
		"BedWakeSpawn",
		func() -> void:
			GameState.start_stage_5(0)
	)

# ---------------------------------------------------------------------------
# Helpers, State Reset & End Overlay
# ---------------------------------------------------------------------------
func _reset_date_state() -> void:
	close_tray_minigame()
	_stop_cafe_carry_qte()
	_resolving_sequence = false
	_met_laura = false
	_ordered = false
	_served = false
	_qte_failed = false
	_qte_stumble_rem = 0.0

	if TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	var nampan_cnt: int = GameState.get_item_count("nampan_kopi")
	if nampan_cnt > 0:
		GameState.remove_item("nampan_kopi", nampan_cnt)
	if tray_prop != null:
		tray_prop.hide()
	if table_order_props != null:
		table_order_props.rotation = 0.0
		table_order_props.hide()
	if _butterfly_gift_prop != null:
		_butterfly_gift_prop.hide()
	if sit_sprite != null:
		sit_sprite.hide()
	if extra_anim != null:
		extra_anim.hide()
	if hand_glow_light != null:
		hand_glow_light.hide()
	var is_s5_flag: bool = GameState != null and GameState.is_stage_5_active()
	_apply_messy_appearance(_compute_show_messy(is_s5_flag))
	_ensure_shirt_stain_prop()
	if _shirt_stain_prop != null:
		var is_s5_stain: bool = GameState != null and GameState.is_stage_5_active()
		_shirt_stain_prop.visible = (not is_s5_stain) and bool(GameState.get_flag("s4_arrived_stained", false))
	if player_anim != null:
		player_anim.show()
		player_anim.flip_h = false
		player_anim.play(&"idle")
	if time_modulate != null:
		time_modulate.color = LIGHT_AFTERNOON_CAFE
	if player != null and spawn_door != null:
		player.global_position = spawn_door.global_position
	if camera != null and player != null:
		Director.snap_camera_focus(camera, player.global_position, Vector2.ONE)

func _sit_mc_at_table() -> void:
	if player == null:
		return
	var target: Vector2 = chair_spot.global_position if chair_spot != null else Vector2(186.0, 278.0)
	if player.global_position.distance_to(target) > 4.0:
		player.call("set_cutscene_animation", &"walk", target.x < player.global_position.x)
		var tw: Tween = create_tween()
		tw.tween_property(player, "global_position", target, 0.55).set_trans(Tween.TRANS_SINE)
		await tw.finished
		player.call("clear_cutscene_animation")
	player.global_position = target
	if player_anim != null:
		player_anim.hide()
	if sit_sprite != null:
		sit_sprite.flip_h = false
		sit_sprite.show()
		sit_sprite.play(&"sit")
	if messy_hair_prop != null:
		messy_hair_prop.position = Vector2(0.0, -51.0)

func _stand_mc_from_table() -> void:
	if sit_sprite != null:
		sit_sprite.hide()
	if extra_anim != null:
		extra_anim.hide()
	if messy_hair_prop != null:
		messy_hair_prop.position = Vector2(0.0, -56.0)
	if player != null:
		var stand_x: float = chair_spot.global_position.x if chair_spot != null else 186.0
		player.global_position = Vector2(stand_x, 282.0)
	if player_anim != null:
		player_anim.flip_h = false
		player_anim.show()
		player_anim.play(&"idle")

func _connect_spots() -> void:
	for sp: Interactable in [spot_laura_table, spot_counter]:
		if sp != null and not sp.interacted.is_connected(_on_spot_interacted):
			sp.interacted.connect(_on_spot_interacted.bind(sp))

func _disable_all_spots() -> void:
	for sp: Interactable in [spot_laura_table, spot_counter]:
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

func _show_status(text_str: String) -> void:
	if status_panel != null:
		status_panel.show()
	if status_label != null:
		status_label.text = text_str

func _set_hud_visible(hud_visible: bool) -> void:
	if quest_hud != null:
		quest_hud.visible = hud_visible

func _cache_ambient_motes() -> void:
	_mote_base_ys.clear()
	if ambient_motes == null:
		return
	for child: Node in ambient_motes.get_children():
		if child is Node2D:
			_mote_base_ys.append((child as Node2D).position.y)

func _update_ambient_motes(delta: float) -> void:
	if ambient_motes == null or _mote_base_ys.is_empty():
		return
	_mote_time += TimeManager.get_world_delta(delta)
	var idx: int = 0
	for child: Node in ambient_motes.get_children():
		if child is Node2D and idx < _mote_base_ys.size():
			var m: Node2D = child as Node2D
			m.position.y = _mote_base_ys[idx] + sin(_mote_time * 1.1 + float(idx) * 1.4) * 4.0
		idx += 1

func _compute_show_messy(is_stage5: bool) -> bool:
	if GameState == null:
		return false
	if is_stage5:
		return not bool(GameState.get_flag("s5_final_rewound", false))
	return not bool(GameState.get_flag("s4_arrived_clean", false)) and not bool(GameState.get_flag("s4_arrived_stained", false))

func _apply_messy_appearance(show_messy: bool) -> void:
	_is_messy_look = show_messy
	if messy_hair_prop != null:
		messy_hair_prop.position = Vector2(0.0, -56.0)
		messy_hair_prop.visible = show_messy
		messy_hair_prop.modulate.a = 0.0
	if player != null and player.has_method("set_visual_variant"):
		player.call("set_visual_variant", "messy" if show_messy else "")
	_sync_outfit_sprites()

func _on_outfit_changed(_outfit_id: String) -> void:
	_sync_outfit_sprites()

func _sync_outfit_sprites() -> void:
	var is_formal: bool = GameState != null and GameState.get_outfit() == "formal"
	var target: SpriteFrames = null
	if _is_messy_look:
		target = FORMAL_MESSY_EXTRA_FRAMES if is_formal else CASUAL_MESSY_EXTRA_FRAMES
	else:
		target = FORMAL_EXTRA_FRAMES if is_formal else CASUAL_EXTRA_FRAMES
	if sit_sprite != null and sit_sprite.sprite_frames != target:
		sit_sprite.sprite_frames = target
	if extra_anim != null and extra_anim.sprite_frames != target:
		extra_anim.sprite_frames = target

func _replay_prolog() -> void:
	if _stage5_transitioning:
		return
	_stage5_transitioning = true
	if s5_end_panel != null:
		s5_end_panel.hide()
	if s5_blackout != null:
		s5_blackout.hide()
	GameState.reset_run_state(true)
	QuestManager.reset_all_quests()
	Director.change_room("res://node_2d.tscn", "")

# ---------------------------------------------------------------------------
# Stage 5-4 Final Ending in Cafe (As-Is Greeting -> Casual Talk -> Sky Lift -> Butterfly -> Blackout)
# ---------------------------------------------------------------------------
func _play_stage5_cafe_ending() -> void:
	_resolving_sequence = true
	Director.busy = true
	_disable_all_spots()
	if status_panel != null:
		status_panel.hide()
	_set_hud_visible(false)
	QuestManager.force_start_quest("stage5_3_datang_apa_adanya", true)

	var door_pos: Vector2 = spawn_door.global_position if spawn_door != null else Vector2(100.0, 282.0)
	var chair_pos: Vector2 = chair_spot.global_position if chair_spot != null else Vector2(186.0, 278.0)

	if player != null:
		player.global_position = door_pos
	if camera != null and player != null:
		camera.top_level = true
		camera.global_position = player.global_position

	# 1. Raka walks in from the cafe door to Laura's table while camera frames both.
	if player != null and player_anim != null:
		player.call("set_cutscene_animation", &"walk", false)
		var walk_tw: Tween = create_tween().set_parallel()
		walk_tw.tween_property(player, "global_position", chair_pos, 1.6).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			walk_tw.tween_property(camera, "global_position", Vector2(238.0, 224.0), 1.6).set_trans(Tween.TRANS_SINE)
			walk_tw.tween_property(camera, "zoom", Vector2(1.44, 1.44), 1.6).set_trans(Tween.TRANS_SINE)
		await walk_tw.finished
		player.call("clear_cutscene_animation")
		player.global_position = chair_pos
		if player_anim != null:
			player_anim.flip_h = false

	# 2. Laura greets Raka (reflects if Raka rewound right before entering vs arrived as-is) and invites him to sit.
	if laura_anim != null:
		laura_anim.play(&"talk")
	if bool(GameState.get_flag("s5_final_rewound", false)):
		await DialogueManager.play_and_wait("stage5_e3_meet_laura_rewound")
	else:
		await DialogueManager.play_and_wait("stage5_e3_meet_laura")
	if laura_anim != null:
		laura_anim.play(&"sit")

	# 3. Raka sits across from Laura; multi-act ending conversation reflecting player choices, bonds & favors.
	await _sit_mc_at_table()
	QuestManager.notify_object_interacted("laura_ending")
	GameState.set_flag("stage5_ending_done", true)

	if camera != null:
		await Director.focus_camera(camera, Vector2(238.0, 220.0), Vector2(1.56, 1.56), 0.85)
	if _butterfly_gift_prop != null and bool(GameState.get_flag("s4_gave_laura_gift", false)):
		_butterfly_gift_prop.show()
	if laura_anim != null:
		laura_anim.play(&"talk")
	await DialogueManager.play_and_wait("stage5_e3_casual_talk")
	await DialogueManager.play_and_wait("stage5_e3_time_reflection")

	var tendency: String = GameState.get_rewind_tendency() if GameState != null else "balanced"
	if tendency == "perfectionist" or bool(GameState.get_flag("s5_final_rewound", false)):
		await DialogueManager.play_and_wait("stage5_e3_tendency_perfectionist")
	elif tendency == "honest_present" or bool(GameState.get_flag("s4_arrived_stained", false)):
		await DialogueManager.play_and_wait("stage5_e3_tendency_honest")
	else:
		await DialogueManager.play_and_wait("stage5_e3_tendency_balanced")

	if bool(GameState.get_flag("s4_gave_laura_gift", false)):
		await DialogueManager.play_and_wait("stage5_e3_gift_callback")
	if GameState != null and (GameState.coworker_bond >= 2 or bool(GameState.get_flag("dimas_favor_done", false)) or bool(GameState.get_flag("rina_favor_done", false))):
		await DialogueManager.play_and_wait("stage5_e3_coworker_callback")
	if GameState != null and (GameState.ibu_kos_bond >= 2 or GameState.room_upgrades.size() >= 2):
		await DialogueManager.play_and_wait("stage5_e3_kos_callback")
	if GameState != null and (GameState.laura_bond >= 3 or bool(GameState.get_flag("laura_favor_done", false))):
		await DialogueManager.play_and_wait("stage5_e3_high_bond_talk")
	if GameState != null and GameState.is_secret_no_rewind_ending():
		await DialogueManager.play_and_wait("stage5_e3_secret_no_power")

	await DialogueManager.play_and_wait("stage5_e3_closing_choice")
	if laura_anim != null:
		laura_anim.play(&"sit")

	await get_tree().create_timer(1.1).timeout

	# 4. Sloooow upward camera lift keeping zoom 1.60.
	if camera != null:
		camera.limit_top = -20
		var sky_tw: Tween = create_tween().set_parallel()
		sky_tw.tween_property(camera, "global_position", Vector2(320.0, 82.0), 5.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		sky_tw.tween_property(camera, "zoom", Vector2(1.60, 1.60), 5.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await sky_tw.finished

	await get_tree().create_timer(0.6).timeout

	# 5. White butterfly glides in a continuous curve, turns smoothly, and swoops toward the screen.
	if butterfly != null:
		await _animate_ending_butterfly(butterfly)

	# 6. Full-screen blackout, then fade in the final ending panel.
	if s5_blackout != null:
		s5_blackout.color = Color(0.0, 0.0, 0.0, 0.0)
		s5_blackout.show()
		var blk_tw: Tween = create_tween()
		blk_tw.tween_property(s5_blackout, "color:a", 1.0, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		await blk_tw.finished
	if butterfly != null:
		var bfly_aura_reset: Polygon2D = butterfly.get_node_or_null("AuraGlow") as Polygon2D
		butterfly.hide()
		butterfly.scale = Vector2(1.5, 1.5)
		butterfly.rotation = 0.0
		butterfly.flip_h = false
		butterfly.z_index = 6
		butterfly.speed_scale = 1.0
		if bfly_aura_reset != null:
			bfly_aura_reset.color = Color(0.65, 0.92, 1.0, 0.28)

	await get_tree().create_timer(0.8).timeout

	_stage5_end_ready = true
	_configure_stage5_end_panel()
	if GameState != null:
		GameState.set_flag("credits_from_ending", true)
	Director.busy = false
	if SaveManager != null:
		SaveManager.open_credits()

func _attach_stage5_credits_button() -> void:
	if s5_end_panel == null:
		return
	var vbox: VBoxContainer = s5_end_panel.get_node_or_null("Margin/VBox") as VBoxContainer
	if vbox == null or vbox.get_node_or_null("BtnViewCredits") != null:
		return
	var btn_credits: Button = Button.new()
	btn_credits.name = "BtnViewCredits"
	btn_credits.text = "Lihat Layar Credits & Penutup"
	btn_credits.focus_mode = Control.FOCUS_NONE
	MenuStyles.style_menu_button(btn_credits, 7)
	btn_credits.pressed.connect(func() -> void:
		if _stage5_transitioning:
			return
		_stage5_transitioning = true
		SaveManager.open_credits()
	)
	vbox.add_child(btn_credits)
	if s5_replay_s5_btn != null:
		vbox.move_child(btn_credits, s5_replay_s5_btn.get_index())

func _configure_stage5_end_panel() -> void:
	var summary: Dictionary = GameState.get_journey_summary() if GameState != null else {}
	if s5_end_panel != null:
		s5_end_panel.offset_left = -205.0
		s5_end_panel.offset_right = 205.0
		s5_end_panel.offset_top = -118.0
		s5_end_panel.offset_bottom = 118.0
	if s5_title_label != null:
		s5_title_label.text = String(summary.get("title", GameState.translate_key("UI_STAGE5_COMPLETE_TITLE", "Tamat — Datang Apa Adanya")))
	if s5_desc_label != null:
		s5_desc_label.custom_minimum_size = Vector2(340.0, 0.0)
		s5_desc_label.text = String(summary.get("desc", GameState.translate_key("UI_STAGE5_COMPLETE_DESC", "Raka memilih berhenti mengulang waktu demi kesempurnaan. Hari ini tetap berantakan, tetapi ia tetap datang menemui Laura apa adanya.")))
	if s5_replay_s5_btn != null:
		s5_replay_s5_btn.text = GameState.translate_key("UI_BTN_REPLAY_STAGE5", "[1] Mainkan Ulang Stage 5")
		if not s5_replay_s5_btn.pressed.is_connected(_replay_stage_5):
			s5_replay_s5_btn.pressed.connect(_replay_stage_5)
	if s5_replay_s4_btn != null:
		s5_replay_s4_btn.text = GameState.translate_key("UI_BTN_REPLAY_S4_FROM_S5", "[2] Mainkan Ulang Stage 4")
		if not s5_replay_s4_btn.pressed.is_connected(_replay_stage_4_from_s5):
			s5_replay_s4_btn.pressed.connect(_replay_stage_4_from_s5)
	if s5_back_prolog_btn != null:
		s5_back_prolog_btn.text = GameState.translate_key("UI_BTN_BACK_PROLOG_S5", "[3] Mainkan Ulang dari Prolog")
		if not s5_back_prolog_btn.pressed.is_connected(_replay_prolog):
			s5_back_prolog_btn.pressed.connect(_replay_prolog)

func _replay_stage_5() -> void:
	if _stage5_transitioning:
		return
	_stage5_transitioning = true
	if s5_end_panel != null:
		s5_end_panel.hide()
	if s5_blackout != null:
		s5_blackout.hide()
	GameState.start_stage_5(1)
	Director.change_room("res://levels/stage_5/stage5_storm_scene.tscn", "SpawnEntry")

func _replay_stage_4_from_s5() -> void:
	if _stage5_transitioning:
		return
	_stage5_transitioning = true
	if s5_end_panel != null:
		s5_end_panel.hide()
	if s5_blackout != null:
		s5_blackout.hide()
	GameState.start_stage_4(1)
	Director.change_room("res://levels/stage_1/park_scene.tscn", "SpawnFromStreet")

# ---------------------------------------------------------------------------
# Beta Interactive Order Choice, Slow Coffee Carry Rhythm QTE & Gift Choice
# ---------------------------------------------------------------------------
func _keycode_to_qte_id(code: int) -> String:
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
		KEY_Q:
			return "Q"
		KEY_R:
			return "R"
		KEY_SPACE:
			return "SPACE"
		_:
			return ""

func _ensure_qte_hud() -> void:
	if _qte_panel != null:
		return
	var cafe_hud: Node = get_node_or_null("CafeHUD")
	if cafe_hud == null:
		return

	_qte_btn_style_wait = StyleBoxFlat.new()
	_qte_btn_style_wait.bg_color = Color(0.98, 0.82, 0.34, 1.0)
	_qte_btn_style_wait.border_color = Color(0.45, 0.24, 0.04, 1.0)
	_qte_btn_style_wait.set_border_width_all(2)
	_qte_btn_style_wait.set_corner_radius_all(4)
	_qte_btn_style_wait.content_margin_left = 12
	_qte_btn_style_wait.content_margin_right = 12
	_qte_btn_style_wait.content_margin_top = 4
	_qte_btn_style_wait.content_margin_bottom = 4

	_qte_btn_style_hit = _qte_btn_style_wait.duplicate() as StyleBoxFlat
	_qte_btn_style_hit.bg_color = Color(0.42, 0.88, 0.50, 1.0)
	_qte_btn_style_hit.border_color = Color(0.10, 0.45, 0.16, 1.0)

	_qte_btn_style_miss = _qte_btn_style_wait.duplicate() as StyleBoxFlat
	_qte_btn_style_miss.bg_color = Color(0.94, 0.42, 0.42, 1.0)
	_qte_btn_style_miss.border_color = Color(0.48, 0.10, 0.10, 1.0)

	_qte_panel = PanelContainer.new()
	_qte_panel.visible = false
	_qte_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_qte_panel.offset_left = -155.0
	_qte_panel.offset_top = -104.0
	_qte_panel.offset_right = 155.0
	_qte_panel.offset_bottom = -20.0
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.08, 0.09, 0.92)
	sb.border_color = Color(0.95, 0.78, 0.45, 0.92)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	_qte_panel.add_theme_stylebox_override("panel", sb)
	cafe_hud.add_child(_qte_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	_qte_panel.add_child(vbox)

	_qte_header_label = Label.new()
	_qte_header_label.text = "Bawa Kopi ke Meja Kiri..."
	_qte_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qte_header_label.add_theme_font_override("font", FONT_BOLD)
	_qte_header_label.add_theme_font_size_override("font_size", 7)
	_qte_header_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.74, 1.0))
	vbox.add_child(_qte_header_label)

	var center_row: HBoxContainer = HBoxContainer.new()
	center_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(center_row)

	_qte_key_button = Button.new()
	_qte_key_button.visible = false
	_qte_key_button.focus_mode = Control.FOCUS_NONE
	_qte_key_button.custom_minimum_size = Vector2(92, 24)
	_qte_key_button.add_theme_font_override("font", FONT_BOLD)
	_qte_key_button.add_theme_font_size_override("font_size", 10)
	_qte_key_button.add_theme_color_override("font_color", Color(0.14, 0.08, 0.02, 1.0))
	_qte_key_button.add_theme_color_override("font_hover_color", Color(0.14, 0.08, 0.02, 1.0))
	_qte_key_button.add_theme_color_override("font_pressed_color", Color(0.14, 0.08, 0.02, 1.0))
	_qte_key_button.add_theme_stylebox_override("normal", _qte_btn_style_wait)
	_qte_key_button.add_theme_stylebox_override("hover", _qte_btn_style_hit)
	_qte_key_button.add_theme_stylebox_override("pressed", _qte_btn_style_hit)
	_qte_key_button.pressed.connect(_on_qte_button_clicked)
	center_row.add_child(_qte_key_button)

	_qte_timer_bar = ProgressBar.new()
	_qte_timer_bar.max_value = 1.0
	_qte_timer_bar.value = 0.0
	_qte_timer_bar.show_percentage = false
	_qte_timer_bar.custom_minimum_size = Vector2(260, 8)
	vbox.add_child(_qte_timer_bar)

	_qte_feedback_label = Label.new()
	_qte_feedback_label.text = "Jalan pelan-pelan... bersiap klik/tekan tombol!"
	_qte_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qte_feedback_label.add_theme_font_override("font", FONT_REG)
	_qte_feedback_label.add_theme_font_size_override("font_size", 7)
	_qte_feedback_label.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0, 1.0))
	vbox.add_child(_qte_feedback_label)

func _on_qte_button_clicked() -> void:
	if not _carry_qte_active or _qte_active_key.is_empty():
		return
	submit_qte_key(_qte_active_key)

func start_cafe_carry_qte() -> void:
	_ensure_qte_hud()
	_carry_qte_active = true
	_carry_walk_t = 0.0
	_qte_active_key = ""
	_qte_window_rem = 0.0
	_qte_hits = 0
	_qte_misses = 0
	_qte_checks_shown = 0
	_qte_failed = false
	_qte_stumble_rem = 0.0
	_qte_gap_rem = _rng.randf_range(1.0, 1.5)
	if tray_prop != null:
		tray_prop.rotation = 0.0
		tray_prop.modulate.a = 1.0
	if GameState != null:
		GameState.minigame_active = true
	if _qte_key_button != null:
		_qte_key_button.hide()
	if _qte_timer_bar != null:
		_qte_timer_bar.value = 0.0
	if _qte_panel != null:
		_qte_panel.show()
	_refresh_qte_hud("Jalan pelan-pelan membawa kopi...", Color(0.88, 0.92, 1.0, 1.0))

func _stop_cafe_carry_qte() -> void:
	_carry_qte_active = false
	_qte_active_key = ""
	_qte_window_rem = 0.0
	if GameState != null and not _minigame_active:
		GameState.minigame_active = false
	if _qte_panel != null:
		_qte_panel.hide()
	if tray_prop != null:
		tray_prop.rotation = 0.0
	if player != null and player.has_method("clear_cutscene_animation"):
		player.call("clear_cutscene_animation")

func trigger_next_qte_prompt(force_key: String = "") -> String:
	if not _carry_qte_active:
		return ""
	var chosen: String = force_key.to_upper()
	if not QTE_KEYS.has(chosen):
		chosen = QTE_KEYS[_rng.randi_range(0, QTE_KEYS.size() - 1)]
	_qte_active_key = chosen
	_qte_checks_shown += 1
	var win_sec: float = 1.30
	if GameState != null:
		if GameState.has_room_upgrade("lampu_belajar"):
			win_sec *= 1.12
		if GameState.has_buff("kopi_instan"):
			win_sec *= 1.15
		if GameState.laura_bond >= 2:
			win_sec *= 1.12
		if GameState.has_buff("fokus_tajam"):
			win_sec *= 1.20
	_qte_window_max = win_sec
	_qte_window_rem = win_sec
	if _qte_key_button != null:
		_qte_key_button.text = "[ %s ]" % _qte_active_key
		_qte_key_button.add_theme_stylebox_override("normal", _qte_btn_style_wait)
		_qte_key_button.show()
	if _qte_timer_bar != null:
		_qte_timer_bar.value = 1.0
	_refresh_qte_hud("Klik atau tekan [%s]!" % _qte_active_key, Color(1.0, 0.88, 0.42, 1.0))
	return _qte_active_key

func submit_qte_key(key_id: String) -> bool:
	if not _carry_qte_active or _qte_active_key.is_empty():
		return false
	var matched: bool = key_id.to_upper() == _qte_active_key
	if matched:
		_qte_hits += 1
		if _qte_key_button != null:
			_qte_key_button.add_theme_stylebox_override("normal", _qte_btn_style_hit)
		_refresh_qte_hud("Mantap! Nampan stabil (+1)", Color(0.50, 1.0, 0.62, 1.0))
		_qte_active_key = ""
		_qte_window_rem = 0.0
		_qte_gap_rem = _rng.randf_range(0.55, 0.85)
		if _qte_key_button != null:
			_qte_key_button.hide()
		if _qte_timer_bar != null:
			_qte_timer_bar.value = 0.0
	else:
		if _qte_key_button != null:
			_qte_key_button.add_theme_stylebox_override("normal", _qte_btn_style_miss)
		_register_qte_miss("Aduh salah tombol! Kopi goyang")
	return matched

func _register_qte_miss(feedback_txt: String) -> void:
	if GameState != null:
		var shield_used: String = GameState.consume_mistake_shield()
		if not shield_used.is_empty():
			_qte_active_key = ""
			_qte_window_rem = 0.0
			if _qte_key_button != null:
				_qte_key_button.hide()
			if _qte_timer_bar != null:
				_qte_timer_bar.value = 0.0
			_qte_gap_rem = _rng.randf_range(0.55, 0.85)
			_refresh_qte_hud("Perisai Fokus menahan goyangan nampan!", Color(0.28, 0.72, 1.0, 1.0))
			return
	_qte_misses += 1
	_qte_stumble_rem = 0.60
	_qte_active_key = ""
	_qte_window_rem = 0.0
	if player != null:
		player.global_position.x = minf(player.global_position.x + 12.0, 536.0)
	if _qte_key_button != null:
		_qte_key_button.hide()
	if _qte_timer_bar != null:
		_qte_timer_bar.value = 0.0
	if tray_prop != null:
		tray_prop.rotation = 0.22
	if camera != null:
		Director.shake_camera(camera, 2.2, 0.16)
	if _qte_misses >= QTE_MAX_MISSES:
		_qte_failed = true
		_carry_qte_active = false
		if GameState != null and not _minigame_active:
			GameState.minigame_active = false
		if _qte_panel != null:
			_qte_panel.hide()
		if player != null and player.has_method("clear_cutscene_animation"):
			player.call("clear_cutscene_animation")
		if _ordered and not _served and not _resolving_sequence:
			call_deferred("_handle_qte_spill_loss")
		return
	_qte_gap_rem = _rng.randf_range(0.55, 0.85)
	_refresh_qte_hud(feedback_txt, Color(1.0, 0.52, 0.50, 1.0))

func get_qte_state() -> Dictionary:
	return {
		"active": _carry_qte_active,
		"prompt_open": not _qte_active_key.is_empty(),
		"active_key": _qte_active_key,
		"hits": _qte_hits,
		"misses": _qte_misses,
		"max_misses": QTE_MAX_MISSES,
		"stability_left": maxi(0, QTE_MAX_MISSES - _qte_misses),
		"failed": _qte_failed,
		"checks_shown": _qte_checks_shown,
		"next_gap": _qte_gap_rem,
		"choices": QTE_KEYS.duplicate(),
	}

func _refresh_qte_hud(feedback_txt: String, col: Color) -> void:
	var rem: int = maxi(0, QTE_MAX_MISSES - _qte_misses)
	var pips: String = ""
	for i: int in range(QTE_MAX_MISSES):
		pips += "●" if i < rem else "○"
	if _qte_header_label != null:
		_qte_header_label.text = "Keseimbangan: %s  |  Tepat: %d" % [pips, _qte_hits]
		_qte_header_label.add_theme_color_override(
			"font_color",
			Color(1.0, 0.52, 0.48, 1.0) if rem <= 1 else Color(1.0, 0.94, 0.74, 1.0)
		)
	if _qte_feedback_label != null:
		_qte_feedback_label.text = feedback_txt
		_qte_feedback_label.add_theme_color_override("font_color", col)

func _update_cafe_carry_qte(delta: float) -> void:
	_carry_walk_t += delta
	var slow_mult: float = 0.45 if (TimeManager != null and TimeManager.is_slow_mo_active()) else 1.0
	var target_x: float = chair_spot.global_position.x if chair_spot != null else 186.0
	var target_y: float = 282.0

	if _qte_stumble_rem > 0.0:
		_qte_stumble_rem = maxf(0.0, _qte_stumble_rem - delta)

	if player != null:
		var dest: Vector2 = Vector2(target_x, target_y)
		var dir_vec: Vector2 = dest - player.global_position
		var dist: float = dir_vec.length()
		var walk_spd: float = 0.0 if _qte_stumble_rem > 0.0 else (5.5 if not _qte_active_key.is_empty() else 19.0)
		var min_stop_dist: float = 20.0 if (_ordered and _qte_checks_shown < QTE_MIN_CHECKS and not _qte_failed) else 6.0
		if player.has_method("set_cutscene_animation"):
			player.call("set_cutscene_animation", &"idle" if walk_spd <= 0.0 else &"walk", dir_vec.x < 0.0)
		if dist > min_stop_dist and walk_spd > 0.0:
			var step: float = minf(dist - min_stop_dist if min_stop_dist > 6.0 else dist, walk_spd * delta)
			if step > 0.0:
				player.global_position += dir_vec.normalized() * step
		if tray_prop != null:
			tray_prop.rotation = sin(_carry_walk_t * 3.2) * 0.045
		if dist <= 6.0 and (not _ordered or _qte_checks_shown >= QTE_MIN_CHECKS or _qte_failed):
			player.global_position = dest
			if _ordered and not _served and not _resolving_sequence:
				_complete_carry_walk_and_serve()
			return
		elif _ordered and dist <= 22.0 and _qte_checks_shown < QTE_MIN_CHECKS and _qte_active_key.is_empty():
			trigger_next_qte_prompt()

	if not _qte_active_key.is_empty():
		_qte_window_rem = maxf(0.0, _qte_window_rem - delta * slow_mult)
		if _qte_timer_bar != null and _qte_window_max > 0.0:
			_qte_timer_bar.value = _qte_window_rem / _qte_window_max
		if _qte_window_rem <= 0.0:
			_register_qte_miss("Terlambat! Kopi hampir tumpah!")
	else:
		_qte_gap_rem = maxf(0.0, _qte_gap_rem - delta)
		if _qte_gap_rem <= 0.0:
			if player == null or player.global_position.x > target_x + 22.0 or (_ordered and _qte_checks_shown < QTE_MIN_CHECKS):
				trigger_next_qte_prompt()
			else:
				_qte_gap_rem = 0.65

func _open_cafe_order_choice() -> void:
	var options: Array[Array] = [
		[1, "[1] Kopi & Roti Hangat — Rp 25.000", GameState.can_afford(25000)],
		[2, "[2] Paket Spesial Kopi & Chill — Rp 45.000 (+1 Bond)", GameState.can_afford(45000)],
		[3, "[3] Patungan Jujur — %s" % GameState.format_rupiah(mini(10000, GameState.get_money())), true],
	]
	var choice: int = await _prompt_choice_modal("Pilih Pesanan untuk Laura", options)
	if choice <= 0:
		return
	match choice:
		1:
			GameState.spend_money(25000)
			GameState.set_flag("s4_cafe_paid_tier", "hangat")
		2:
			GameState.spend_money(45000)
			GameState.set_flag("s4_cafe_paid_tier", "spesial")
			GameState.add_laura_bond(1)
		_:
			GameState.spend_money(mini(10000, GameState.get_money()))
			GameState.set_flag("s4_cafe_paid_tier", "patungan")

func _handle_qte_spill_loss() -> void:
	if _served or _resolving_sequence:
		return
	_resolving_sequence = true
	Director.busy = true
	if player != null:
		Director.show_actor_emote(player, "!")
	if laura_actor != null:
		Director.show_actor_emote(laura_actor, "!")
	if camera != null:
		Director.shake_camera(camera, 4.0, 0.30)
	if tray_prop != null:
		tray_prop.rotation = 0.42
		tray_prop.modulate.a = 0.65

	var choice: int = await _prompt_choice_modal(
		"Kopi Tumpah! Apa yang Raka lakukan?",
		[
			[1, "[1] Ulang Momen Ini (Rewind — +1 Stres)", true],
			[2, "[2] Minta Maaf & Terima Apa Adanya (-1 Stres)", true],
		]
	)
	if choice == 1:
		if GameState != null:
			GameState.record_rewind_choice(true, "s4_qte_rewound")
		if time_modulate != null:
			var orig_col: Color = time_modulate.color
			var flash_tw: Tween = time_modulate.create_tween()
			flash_tw.tween_property(time_modulate, "color", Color(0.55, 0.78, 1.0, 1.0), 0.16)
			flash_tw.tween_property(time_modulate, "color", orig_col, 0.28)
			await flash_tw.finished
		if player != null:
			player.global_position = Vector2(536.0, 282.0)
		if tray_prop != null:
			tray_prop.rotation = 0.0
			tray_prop.modulate.a = 1.0
		_resolving_sequence = false
		Director.busy = false
		start_cafe_carry_qte()
		_show_status("Waktu terulang! Bawa kopi ke meja kiri dengan hati-hati.")
	else:
		if GameState != null:
			GameState.record_rewind_choice(false, "s4_tray_spilled")
		_resolving_sequence = false
		Director.busy = false
		await _complete_carry_walk_and_serve(true)

func _ensure_butterfly_gift_prop() -> void:
	if _butterfly_gift_prop != null:
		return
	var gift_tex: AtlasTexture = AtlasTexture.new()
	gift_tex.atlas = BUTTERFLY_SHEET
	gift_tex.region = Rect2(0, 0, 32, 32)
	_butterfly_gift_prop = Sprite2D.new()
	_butterfly_gift_prop.name = "ButterflyGiftProp"
	_butterfly_gift_prop.texture = gift_tex
	_butterfly_gift_prop.position = Vector2(256.0, 226.0)
	_butterfly_gift_prop.scale = Vector2(0.36, 0.36)
	_butterfly_gift_prop.z_index = 3
	_butterfly_gift_prop.hide()
	add_child(_butterfly_gift_prop)

func _maybe_offer_laura_gift() -> void:
	if not GameState.has_item("hadiah_laura", 1):
		return
	var choice: int = await _prompt_choice_modal(
		"Berikan Hadiah ke Laura?",
		[
			[1, "[1] Berikan Gantungan Kupu-Kupu (+2 Bond)", true],
			[2, "[2] Simpan untuk Nanti", true],
		]
	)
	if choice == 1 and GameState.remove_item("hadiah_laura", 1):
		GameState.set_flag("s4_gave_laura_gift", true)
		GameState.add_laura_bond(2)
		_ensure_butterfly_gift_prop()
		if _butterfly_gift_prop != null:
			_butterfly_gift_prop.scale = Vector2(0.1, 0.1)
			_butterfly_gift_prop.show()
			var pop_tw: Tween = _butterfly_gift_prop.create_tween()
			pop_tw.tween_property(_butterfly_gift_prop, "scale", Vector2(0.36, 0.36), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			await pop_tw.finished
			_spawn_butterfly_shimmer(_butterfly_gift_prop.position)
		if laura_actor != null:
			Director.show_actor_emote(laura_actor, "!")
		if laura_anim != null:
			laura_anim.play(&"talk")
		await DialogueManager.play_and_wait("stage4_cafe_gift_reaction")
		if GameState != null and GameState.laura_bond >= 4:
			await DialogueManager.play_and_wait("stage4_cafe_gift_reaction_high")

func _prompt_choice_modal(title_txt: String, choices: Array[Array]) -> int:
	GameState.menu_active = true
	var ui_layer: CanvasLayer = CanvasLayer.new()
	ui_layer.layer = 26
	add_child(ui_layer)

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
	pnl.offset_top = -62
	pnl.offset_right = 175
	pnl.offset_bottom = 62
	pnl.add_theme_stylebox_override("panel", sb_card)
	ui_layer.add_child(pnl)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	pnl.add_child(vbox)

	var t_lbl: Label = Label.new()
	t_lbl.text = "%s (%s)" % [title_txt, GameState.format_rupiah(GameState.get_money())]
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.add_theme_font_override("font", FONT_BOLD)
	t_lbl.add_theme_font_size_override("font_size", 8)
	t_lbl.add_theme_color_override("font_color", Color(0.35, 0.16, 0.06, 1.0))
	vbox.add_child(t_lbl)

	var picked: Array[int] = [0]
	var enabled_map: Dictionary = {}
	for entry: Array in choices:
		var cid: int = int(entry[0])
		var ctxt: String = String(entry[1])
		var can_pick: bool = bool(entry[2])
		enabled_map[cid] = can_pick
		var btn: Button = Button.new()
		btn.text = ctxt
		btn.disabled = not can_pick
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_override("font", FONT_REG)
		btn.add_theme_font_size_override("font_size", 7)
		btn.add_theme_color_override("font_color", Color(0.16, 0.11, 0.08, 1.0))
		btn.add_theme_stylebox_override("normal", sb_n)
		btn.add_theme_stylebox_override("hover", sb_a)
		btn.add_theme_stylebox_override("pressed", sb_a)
		btn.add_theme_stylebox_override("disabled", sb_n)
		btn.pressed.connect(func() -> void: picked[0] = cid)
		vbox.add_child(btn)

	while picked[0] == 0 and is_inside_tree():
		if Input.is_action_just_pressed("choice_1") and bool(enabled_map.get(1, false)):
			picked[0] = 1
		elif Input.is_action_just_pressed("choice_2") and bool(enabled_map.get(2, false)):
			picked[0] = 2
		elif Input.is_action_just_pressed("choice_3") and bool(enabled_map.get(3, false)):
			picked[0] = 3
		await get_tree().process_frame

	if is_instance_valid(ui_layer):
		ui_layer.queue_free()
	GameState.menu_active = false
	return picked[0]

func _animate_ending_butterfly(bfly: AnimatedSprite2D) -> void:
	var bfly_aura: Polygon2D = bfly.get_node_or_null("AuraGlow") as Polygon2D
	bfly.z_index = 40
	bfly.scale = Vector2(1.05, 1.05)
	bfly.rotation = 0.0
	bfly.flip_h = true
	bfly.speed_scale = 1.0
	bfly.position = Vector2(548.0, 74.0)
	bfly.modulate = Color(1.0, 1.0, 1.0, 0.0)
	if bfly_aura != null:
		bfly_aura.color = Color(0.65, 0.92, 1.0, 0.28)
	bfly.show()
	bfly.play(&"fly")

	_bfly_prev_pos = bfly.position
	_bfly_last_shimmer_t = -0.2

	var flight_tw: Tween = create_tween()
	flight_tw.tween_method(_step_ending_butterfly.bind(bfly, bfly_aura), 0.0, 1.0, 5.4)
	await flight_tw.finished
	await get_tree().create_timer(0.14).timeout

func _step_ending_butterfly(t: float, bfly: AnimatedSprite2D, bfly_aura: Polygon2D) -> void:
	var pos: Vector2
	var target_scale: float = 1.05
	var target_speed_scale: float = 1.0
	var bob_weight: float = 1.0

	if t <= 0.56:
		var u: float = t / 0.56
		pos = _cubic_bezier(
			Vector2(548.0, 74.0),
			Vector2(445.0, 42.0),
			Vector2(315.0, 96.0),
			Vector2(224.0, 72.0),
			u
		)
		target_scale = lerpf(1.05, 1.25, u)
		bfly.modulate.a = clampf(t / 0.14, 0.0, 1.0)
	elif t <= 0.78:
		var u: float = (t - 0.56) / 0.22
		var eased_u: float = 0.5 - 0.5 * cos(u * PI)
		pos = _cubic_bezier(
			Vector2(224.0, 72.0),
			Vector2(178.0, 58.0),
			Vector2(244.0, 98.0),
			Vector2(320.0, 82.0),
			eased_u
		)
		target_scale = lerpf(1.25, 1.95, eased_u)
		bob_weight = lerpf(1.0, 0.35, eased_u)
		bfly.modulate.a = 1.0
	else:
		var u: float = (t - 0.78) / 0.22
		pos = Vector2(320.0, 82.0)
		target_scale = lerpf(1.95, 44.0, pow(u, 3.0))
		target_speed_scale = lerpf(1.0, 1.55, u)
		bob_weight = 0.0
		bfly.modulate.a = 1.0
		if bfly_aura != null and u >= 0.55:
			var glow_u: float = (u - 0.55) / 0.45
			bfly_aura.color = Color(0.65, 0.92, 1.0, 0.28).lerp(Color(0.95, 0.98, 1.0, 1.0), glow_u)

	var flutter_y: float = sin(t * TAU * 4.5) * 4.5 * bob_weight
	var final_pos: Vector2 = pos + Vector2(0.0, flutter_y)
	var vel: Vector2 = final_pos - _bfly_prev_pos
	_bfly_prev_pos = final_pos

	bfly.position = final_pos
	bfly.scale = Vector2(target_scale, target_scale)
	bfly.speed_scale = target_speed_scale

	if t <= 0.78:
		if absf(vel.x) > 0.08:
			bfly.flip_h = vel.x < 0.0
		var bank_target: float = clampf(vel.y * 0.08, -0.28, 0.28)
		bfly.rotation = lerp_angle(bfly.rotation, bank_target, 0.16)
	else:
		bfly.flip_h = false
		bfly.rotation = lerp_angle(bfly.rotation, 0.0, 0.24)

	if t < 0.85 and t - _bfly_last_shimmer_t >= 0.024:
		_bfly_last_shimmer_t = t
		_spawn_butterfly_shimmer(final_pos)

func _cubic_bezier(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, u: float) -> Vector2:
	var inv: float = 1.0 - u
	return (inv * inv * inv) * p0 + (3.0 * inv * inv * u) * p1 + (3.0 * inv * u * u) * p2 + (u * u * u) * p3

func _spawn_butterfly_shimmer(world_pos: Vector2) -> void:
	var mote: Polygon2D = Polygon2D.new()
	mote.polygon = PackedVector2Array([
		Vector2(-1.5, -1.5),
		Vector2(1.5, -1.5),
		Vector2(1.5, 1.5),
		Vector2(-1.5, 1.5),
	])
	mote.color = Color(0.84, 0.95, 1.0, 0.75)
	mote.position = world_pos + Vector2(_rng.randf_range(-5.0, 5.0), _rng.randf_range(-4.0, 4.0))
	mote.z_index = 39
	add_child(mote)
	var tw: Tween = mote.create_tween().set_parallel()
	tw.tween_property(mote, "position", mote.position + Vector2(_rng.randf_range(-4.0, 4.0), 8.0), 0.55)
	tw.tween_property(mote, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(mote.queue_free)
