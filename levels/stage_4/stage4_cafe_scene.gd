# Stage 4 Cafe Scene: MC arrives hurried with messy hair & no perfume; Laura jokes about his look,
# reveals she forgot one sock too, and both enjoy an imperfect yet happy cafe date.
extends StageArea

const FORMAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_extra_frames.tres")
const CASUAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_casual_extra_frames.tres")

const LIGHT_AFTERNOON_CAFE: Color = Color(1.0, 0.92, 0.82, 1.0)
const LIGHT_GOLDEN_FINALE: Color = Color(1.0, 0.84, 0.68, 1.0)
const LIGHT_STAGE5_DUSK_CAFE: Color = Color(0.96, 0.78, 0.64, 1.0)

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
	if messy_hair_prop != null:
		messy_hair_prop.position = Vector2(0.0, -56.0)
		messy_hair_prop.show()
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
	if GameState != null:
		GameState.minigame_active = false

func _process(delta: float) -> void:
	_update_ambient_motes(delta)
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
		step_in.tween_property(player, "global_position", Vector2(162.0, 282.0), 0.65).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(360.0, 224.0), Vector2(1.24, 1.24), 0.85)
		await step_in.finished
		player.call("clear_cutscene_animation")
		Director.show_actor_emote(player, "!")

	await DialogueManager.play_and_wait("stage4_cafe_arrive")
	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.55)

	_set_hud_visible(true)
	QuestManager.force_start_quest("stage4_3_kencan_awal", true)
	_configure_spots()
	_show_status(GameState.translate_key("UI_S4_L1_STATUS_MEET", "Hampiri Laura di meja dekat jendela."))
	Director.busy = false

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
		await DialogueManager.play_and_wait("stage4_cafe_order")
		_ordered = true
		if tray_prop != null:
			tray_prop.show()
		QuestManager.notify_object_interacted("kasir_kafe_l1")
		_configure_spots()
		_show_status(GameState.translate_key("UI_S4_L1_STATUS_SERVE", "Bawa nampan kopi ke meja Laura."))
		Director.busy = false
		return

	if spot == spot_laura_table and _ordered and not _served:
		open_tray_minigame(
			GameState.translate_key("UI_S4_TRAY_TITLE", "Bawa Nampan Kopi"),
			2,
			1.0,
			0.26,
			Callable(),
			func() -> void:
				await _play_imperfect_happy_finale()
		)

func _play_meet_and_onesock_scene() -> void:
	_resolving_sequence = true
	Director.busy = true
	_disable_all_spots()
	if status_panel != null:
		status_panel.hide()
	_set_hud_visible(false)

	await _sit_mc_at_table()
	if camera != null:
		await Director.focus_camera(camera, Vector2(355.0, 224.0), Vector2(1.42, 1.42), 0.5)

	if laura_anim != null:
		laura_anim.play(&"talk")
	await DialogueManager.play_and_wait("stage4_cafe_laura_joke")
	if laura_anim != null:
		laura_anim.play(&"sit")

	# MC raises glowing hand considering another rewind to fix his messy hair, then stops.
	if camera != null:
		await Director.focus_camera(camera, Vector2(248.0, 224.0), Vector2(1.75, 1.75), 0.55)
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

	await DialogueManager.play_and_wait("stage4_cafe_almost_rewind")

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
		await Director.focus_camera(camera, Vector2(355.0, 224.0), Vector2(1.44, 1.44), 0.6)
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

func _play_imperfect_happy_finale() -> void:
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
		table_order_props.show()
	QuestManager.notify_object_interacted("sajikan_l1")

	await _sit_mc_at_table()
	if time_modulate != null:
		var warm_tw: Tween = time_modulate.create_tween()
		warm_tw.tween_property(time_modulate, "color", LIGHT_GOLDEN_FINALE, 1.2).set_trans(Tween.TRANS_SINE)
	if camera != null:
		await Director.focus_camera(camera, Vector2(355.0, 224.0), Vector2(1.44, 1.44), 0.55)

	if laura_anim != null:
		laura_anim.play(&"talk")
	var order_choice: String = String(GameState.get_flag("s4_order_choice", "hangat"))
	if order_choice == "hangat":
		await DialogueManager.play_and_wait("stage4_cafe_serve_warm")
	else:
		await DialogueManager.play_and_wait("stage4_cafe_serve_fun")

	await DialogueManager.play_and_wait("stage4_cafe_happy_end")
	if laura_anim != null:
		laura_anim.play(&"sit")

	if camera != null:
		await Director.focus_camera(camera, Vector2(320.0, 160.0), Vector2.ONE, 1.35)
	await get_tree().create_timer(0.95).timeout

	GameState.set_flag("stage4_date_done", true)
	Director.busy = false
	await Director.play_timeskip_and_change_room(
		"TIMESKIP_NEXT_MORNING",
		"res://levels/stage_5/stage5_storm_scene.tscn",
		"SpawnEntry",
		func() -> void:
			GameState.start_stage_5(1)
	)

# ---------------------------------------------------------------------------
# Helpers, State Reset & End Overlay
# ---------------------------------------------------------------------------
func _reset_date_state() -> void:
	close_tray_minigame()
	_resolving_sequence = false
	_met_laura = false
	_ordered = false
	_served = false

	if TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	var nampan_cnt: int = GameState.get_item_count("nampan_kopi")
	if nampan_cnt > 0:
		GameState.remove_item("nampan_kopi", nampan_cnt)
	if tray_prop != null:
		tray_prop.hide()
	if table_order_props != null:
		table_order_props.hide()
	if sit_sprite != null:
		sit_sprite.hide()
	if extra_anim != null:
		extra_anim.hide()
	if hand_glow_light != null:
		hand_glow_light.hide()
	if messy_hair_prop != null:
		messy_hair_prop.position = Vector2(0.0, -56.0)
		messy_hair_prop.show()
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
	var target: Vector2 = chair_spot.global_position if chair_spot != null else Vector2(242.0, 278.0)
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
		var stand_x: float = chair_spot.global_position.x if chair_spot != null else 242.0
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

func _on_outfit_changed(_outfit_id: String) -> void:
	_sync_outfit_sprites()

func _sync_outfit_sprites() -> void:
	var target: SpriteFrames = FORMAL_EXTRA_FRAMES if GameState.get_outfit() == "formal" else CASUAL_EXTRA_FRAMES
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

	var door_pos: Vector2 = spawn_door.global_position if spawn_door != null else Vector2(88.0, 282.0)
	var chair_pos: Vector2 = chair_spot.global_position if chair_spot != null else Vector2(242.0, 278.0)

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
			walk_tw.tween_property(camera, "global_position", Vector2(356.0, 224.0), 1.6).set_trans(Tween.TRANS_SINE)
			walk_tw.tween_property(camera, "zoom", Vector2(1.44, 1.44), 1.6).set_trans(Tween.TRANS_SINE)
		await walk_tw.finished
		player.call("clear_cutscene_animation")
		player.global_position = chair_pos
		if player_anim != null:
			player_anim.flip_h = false

	# 2. Laura jokes about how Raka looks and invites him to sit ("Duduk, sini.").
	if laura_anim != null:
		laura_anim.play(&"talk")
	await DialogueManager.play_and_wait("stage5_e3_meet_laura")
	if laura_anim != null:
		laura_anim.play(&"sit")

	# 3. Raka sits across from Laura; short casual ending conversation.
	await _sit_mc_at_table()
	QuestManager.notify_object_interacted("laura_ending")
	GameState.set_flag("stage5_ending_done", true)

	if camera != null:
		await Director.focus_camera(camera, Vector2(356.0, 220.0), Vector2(1.56, 1.56), 0.85)
	if laura_anim != null:
		laura_anim.play(&"talk")
	await DialogueManager.play_and_wait("stage5_e3_casual_talk")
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

	await get_tree().create_timer(1.1).timeout

	Director.busy = false
	SaveManager.open_credits()

func _configure_stage5_end_panel() -> void:
	if s5_title_label != null:
		s5_title_label.text = GameState.translate_key("UI_STAGE5_COMPLETE_TITLE", "Tamat — Datang Apa Adanya")
	if s5_desc_label != null:
		s5_desc_label.text = GameState.translate_key("UI_STAGE5_COMPLETE_DESC", "Raka memilih berhenti mengulang waktu demi kesempurnaan. Hari ini tetap berantakan, tetapi ia tetap datang menemui Laura apa adanya.")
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
