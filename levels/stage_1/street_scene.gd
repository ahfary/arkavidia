# StreetScene: Stage 1 street connecting Kos, Boss Office, and Park, hosting Step 2 forgotten-CV cutscene and door/portal gates.
extends StageArea

const FORMAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_extra_frames.tres")
const CASUAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_casual_extra_frames.tres")

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var player_anim: AnimatedSprite2D = $CharacterBody2D/AnimatedSprite2D
@onready var extra_anim: AnimatedSprite2D = get_node_or_null("CharacterBody2D/ExtraActionSprite") as AnimatedSprite2D
@onready var hand_glow_light: Polygon2D = get_node_or_null("CharacterBody2D/HandGlowLight") as Polygon2D
@onready var shirt_stain_prop: Polygon2D = get_node_or_null("CharacterBody2D/ShirtStainProp") as Polygon2D
@onready var puddle_hazard: Node2D = get_node_or_null("PuddleHazard") as Node2D
@onready var camera: Camera2D = get_node_or_null("CharacterBody2D/Camera2D") as Camera2D
@onready var quest_hud: CanvasLayer = get_node_or_null("QuestHUD") as CanvasLayer
@onready var night_modulate: CanvasModulate = get_node_or_null("NightModulate") as CanvasModulate
@onready var passing_npcs: Node2D = get_node_or_null("PassingNPCs") as Node2D
@onready var pintu_kos: RoomExitDoor = $PintuMasukKos
@onready var pintu_kantor: RoomExitDoor = get_node_or_null("PintuKantor") as RoomExitDoor
@onready var pintu_minimarket: RoomExitDoor = get_node_or_null("PintuMinimarket") as RoomExitDoor
@onready var pintu_kafe: RoomExitDoor = get_node_or_null("PintuKafe") as RoomExitDoor
@onready var park_portal: EdgePortal = $ParkPortal
@onready var park_portal_marker: Label = get_node_or_null("ParkPortal/MarkerLabel") as Label
@onready var korban_actor: Node2D = get_node_or_null("KorbanActor") as Node2D
@onready var korban_anim: AnimatedSprite2D = get_node_or_null("KorbanActor/AnimatedSprite2D") as AnimatedSprite2D
@onready var copet_actor: Node2D = get_node_or_null("CopetActor") as Node2D
@onready var copet_anim: AnimatedSprite2D = get_node_or_null("CopetActor/AnimatedSprite2D") as AnimatedSprite2D
@onready var catch_area: Area2D = get_node_or_null("CopetActor/CatchArea") as Area2D
@onready var copet_marker: Label = get_node_or_null("CopetActor/MarkerLabel") as Label
@onready var s1_end_panel: PanelContainer = get_node_or_null("Stage1EndOverlay/EndPanel") as PanelContainer
@onready var s1_title_label: Label = get_node_or_null("Stage1EndOverlay/EndPanel/Margin/VBox/TitleLabel") as Label
@onready var s1_desc_label: Label = get_node_or_null("Stage1EndOverlay/EndPanel/Margin/VBox/DescLabel") as Label
@onready var s1_replay_btn: Button = get_node_or_null("Stage1EndOverlay/EndPanel/Margin/VBox/BtnReplayStage1") as Button
@onready var s1_stage2_btn: Button = get_node_or_null("Stage1EndOverlay/EndPanel/Margin/VBox/BtnStage2Preview") as Button
@onready var s1_prolog_btn: Button = get_node_or_null("Stage1EndOverlay/EndPanel/Margin/VBox/BtnBackProlog") as Button

var _blocking_portal_dialogue: bool = false
var _stage1_ending_running: bool = false
var _stage1_end_ready: bool = false
var _transitioning: bool = false
var _chase_mode: int = 0
var _chase_elapsed: float = 0.0
var _copet_dir: float = -1.0
var _run_unlocked_prompt_shown: bool = false
var _chase_resolving: bool = false
var _s4_event_running: bool = false
var _s4_c2_perfume_noticed: bool = false
var _s5_event_running: bool = false

func _ready() -> void:
	if s1_end_panel != null:
		s1_end_panel.hide()
	if extra_anim != null:
		extra_anim.hide()
	if hand_glow_light != null:
		hand_glow_light.hide()
	if shirt_stain_prop != null:
		shirt_stain_prop.hide()
	if not GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.connect(_on_outfit_changed)
	_sync_extra_outfit()
	if korban_actor != null:
		korban_actor.hide()
	if copet_actor != null:
		copet_actor.hide()
	if copet_marker != null:
		copet_marker.hide()
	if catch_area != null and not catch_area.body_entered.is_connected(_on_catch_area_body_entered):
		catch_area.body_entered.connect(_on_catch_area_body_entered)

	_configure_stage1_end_panel()
	_configure_doors_and_portals()

	var is_stage1: bool = GameState.is_stage_1_active()
	var is_stage2: bool = GameState.is_stage_2_active()
	var is_stage3: bool = GameState.is_stage_3_active()
	var is_stage4: bool = GameState.is_stage_4_active()
	var is_stage5: bool = GameState.is_stage_5_active()
	var s1_phase: int = GameState.get_stage_1_phase() if is_stage1 else 0
	var s2_phase: int = GameState.get_stage_2_phase() if is_stage2 else 0
	var s3_phase: int = GameState.get_stage_3_phase() if is_stage3 else 0
	var s4_phase: int = GameState.get_stage_4_phase() if is_stage4 else 0
	var s5_phase: int = GameState.get_stage_5_phase() if is_stage5 else 0
	var s1_chase1: bool = is_stage1 and s1_phase == 3
	var s1_chase2: bool = is_stage1 and s1_phase == 5
	if (is_stage1 and (s1_phase == 6 or s1_chase1 or s1_chase2)) or (is_stage2 and s2_phase == 1):
		if ((is_stage1 and s1_phase == 6) or (is_stage2 and s2_phase == 1)) and night_modulate != null:
			night_modulate.color = Color(0.36, 0.42, 0.66, 1.0)
		if passing_npcs != null:
			passing_npcs.hide()
			passing_npcs.process_mode = Node.PROCESS_MODE_DISABLED
	elif is_stage3 and s3_phase == 5:
		if night_modulate != null:
			night_modulate.color = Color(0.96, 0.85, 0.74, 1.0)
		if park_portal != null:
			park_portal.target_scene_path = "res://levels/stage_1/park_scene.tscn"
			park_portal.target_spawn_name = "SpawnFromStreet"
		if park_portal_marker != null:
			park_portal_marker.add_theme_color_override("font_color", Color(0.45, 0.96, 0.55, 1.0))
			park_portal_marker.show()
	elif is_stage4 and s4_phase == 2:
		if night_modulate != null:
			night_modulate.color = Color(0.98, 0.90, 0.80, 1.0)
	elif is_stage5 and s5_phase == 2:
		if night_modulate != null:
			night_modulate.color = Color(0.95, 0.78, 0.66, 1.0)
		if passing_npcs != null:
			passing_npcs.hide()
			passing_npcs.process_mode = Node.PROCESS_MODE_DISABLED
		if park_portal != null:
			park_portal.target_scene_path = "res://levels/stage_1/park_scene.tscn"
			park_portal.target_spawn_name = "SpawnFromStreet"
		if park_portal_marker != null:
			park_portal_marker.add_theme_color_override("font_color", Color(0.45, 0.96, 0.55, 1.0))
			park_portal_marker.show()
	if puddle_hazard != null:
		puddle_hazard.visible = (is_stage4 and s4_phase == 2 and GameState.get_stage_4_prep_cycle() >= 3)

	_prepare_stage1_chase_before_fade(s1_chase1, s1_chase2)

	await super._ready()

	# Step 2 cutscene: plays on first exit to the street after grabbing the key in Prolog.
	if (
		not is_stage1
		and not is_stage2
		and not is_stage3
		and not is_stage4
		and not is_stage5
		and QuestManager.is_quest_completed("level_1_persiapan")
		and not bool(GameState.get_flag("street_cutscene_done", false))
	):
		await _play_street_forgot_cv_cutscene()
	elif s1_chase1:
		QuestManager.start_quest_if_not_started("stage1_3_kejar_copet_1")
		_chase_elapsed = 0.0
		_chase_resolving = false
		_chase_mode = 1
	elif s1_chase2:
		_chase_elapsed = 0.0
		_copet_dir = -1.0
		_run_unlocked_prompt_shown = false
		_chase_resolving = false
		_chase_mode = 2
	elif is_stage2 and s2_phase == 1:
		await _enter_stage2_phase1()
	elif is_stage3 and s3_phase == 1:
		QuestManager.start_quest_if_not_started("stage3_1b_ke_kantor")
	elif is_stage3 and s3_phase == 5:
		await _enter_stage3_phase5()
	elif is_stage4 and s4_phase == 2:
		QuestManager.force_start_quest("stage4_2b_ke_kafe", true)
	elif is_stage5 and s5_phase == 2:
		QuestManager.force_start_quest("stage5_2_ke_taman", true)

	_refresh_door_markers()

func _process(delta: float) -> void:
	if GameState.is_stage_5_active() and GameState.get_stage_5_phase() == 2 and not _s5_event_running and not bool(GameState.get_flag("stage5_e2_done", false)) and not GameState.is_input_locked() and player != null and player.global_position.x >= 1560.0:
		_play_stage5_e2_refuse_rewind()
		return

	if GameState.is_stage_4_active() and GameState.get_stage_4_phase() == 2 and not _s4_event_running and not GameState.is_input_locked() and player != null:
		var s4_cycle: int = GameState.get_stage_4_prep_cycle()
		if s4_cycle == 1 and player.global_position.x >= 440.0:
			_play_stage4_c1_forgot_wallet()
			return
		elif s4_cycle == 2 and not _s4_c2_perfume_noticed and player.global_position.x >= 420.0:
			_play_stage4_c2_forgot_perfume()
			return
		elif s4_cycle == 2 and _s4_c2_perfume_noticed and player.global_position.x >= 760.0:
			_play_stage4_c2_forgot_key()
			return
		elif s4_cycle == 3 and player.global_position.x >= 1000.0:
			_play_stage4_c3_fall_stain()
			return

	if _chase_mode == 0 or _chase_resolving or GameState.is_input_locked():
		return

	if player != null:
		player.global_position.x = clampf(player.global_position.x, 60.0, 1860.0)

	if _chase_mode == 1:
		_chase_elapsed += delta
		if copet_actor != null:
			copet_actor.position.x -= 158.0 * delta
			if copet_anim != null:
				copet_anim.flip_h = true
				if copet_anim.animation != &"run" or not copet_anim.is_playing():
					copet_anim.play("run")
			if copet_actor.position.x <= 60.0 or _chase_elapsed >= 9.0:
				_resolve_chase1_fail()
	elif _chase_mode == 2:
		_chase_elapsed += delta
		if not _run_unlocked_prompt_shown:
			if copet_actor != null:
				copet_actor.position.x -= 162.0 * delta
				if copet_anim != null:
					copet_anim.flip_h = true
					if copet_anim.animation != &"run" or not copet_anim.is_playing():
						copet_anim.play("run")
			if _chase_elapsed >= 2.2 or (copet_actor != null and copet_actor.position.x <= 1280.0):
				_trigger_run_unlock_beat()
			return

		if copet_actor != null:
			copet_actor.position.x += 146.0 * _copet_dir * delta
			if copet_actor.position.x <= 110.0:
				copet_actor.position.x = 110.0
				_copet_dir = 1.0
			elif copet_actor.position.x >= 1820.0:
				copet_actor.position.x = 1820.0
				_copet_dir = -1.0
			if copet_anim != null:
				copet_anim.flip_h = _copet_dir < 0.0
				if copet_anim.animation != &"run" or not copet_anim.is_playing():
					copet_anim.play("run")
			if player != null and player.global_position.distance_to(copet_actor.global_position) <= 32.0:
				_resolve_chase2_caught()

func _unhandled_input(event: InputEvent) -> void:
	if _stage1_end_ready and not _transitioning:
		if event.is_action_pressed("choice_1"):
			get_viewport().set_input_as_handled()
			_replay_stage_1()
			return
		if event.is_action_pressed("choice_2"):
			get_viewport().set_input_as_handled()
			_launch_stage_2_preview()
			return
		if event.is_action_pressed("choice_3"):
			get_viewport().set_input_as_handled()
			_replay_from_prolog()
			return
	super._unhandled_input(event)

func _configure_doors_and_portals() -> void:
	if pintu_kos != null:
		pintu_kos.custom_gate = _evaluate_kos_entrance_gate
		pintu_kos.custom_marker_check = _should_highlight_kos_entrance

	if pintu_kantor != null:
		pintu_kantor.custom_gate = _evaluate_office_door_gate
		pintu_kantor.custom_marker_check = _should_highlight_office_door
		if GameState.is_stage_3_active() and GameState.get_stage_3_phase() == 1:
			pintu_kantor.next_scene_path = "res://levels/stage_3/stage3_office_scene.tscn"
			pintu_kantor.next_spawn_name = "SpawnEntry"
			if not pintu_kantor.exit_completed.is_connected(_on_stage3_office_door_exited):
				pintu_kantor.exit_completed.connect(_on_stage3_office_door_exited)

	if pintu_minimarket != null:
		pintu_minimarket.custom_gate = _evaluate_minimarket_gate
		pintu_minimarket.custom_marker_check = _should_highlight_minimarket
		if not pintu_minimarket.interacted.is_connected(_on_minimarket_interacted):
			pintu_minimarket.interacted.connect(_on_minimarket_interacted)

	if pintu_kafe != null:
		pintu_kafe.enabled = GameState.is_stage_4_active() and GameState.get_stage_4_phase() == 2
		pintu_kafe.custom_gate = _evaluate_cafe_door_gate
		pintu_kafe.custom_marker_check = _should_highlight_cafe_door
		if not pintu_kafe.exit_completed.is_connected(_on_stage4_cafe_door_exited):
			pintu_kafe.exit_completed.connect(_on_stage4_cafe_door_exited)

	if park_portal != null:
		park_portal.block_handler = _should_block_park_portal
		if not park_portal.portal_triggered.is_connected(_on_park_portal_triggered):
			park_portal.portal_triggered.connect(_on_park_portal_triggered)

func _play_street_forgot_cv_cutscene() -> void:
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false
	if player != null:
		player.call("set_cutscene_animation", &"walk", false)
		var mid_pos: Vector2 = Vector2(maxf(player.global_position.x, 360.0), player.global_position.y)
		var walk_tw: Tween = create_tween()
		walk_tw.tween_property(player, "global_position", mid_pos, 2.15).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(mid_pos.x + 20.0, 224.0), Vector2(1.28, 1.28), 2.15)
		await walk_tw.finished

		player.call("set_cutscene_animation", &"run", false)
		var far_pos: Vector2 = Vector2(maxf(player.global_position.x, 780.0), player.global_position.y)
		var run_tw: Tween = create_tween()
		run_tw.tween_property(player, "global_position", far_pos, 2.05).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(far_pos.x + 24.0, 224.0), Vector2(1.48, 1.48), 2.05)
		await run_tw.finished

		player.call("clear_cutscene_animation")
		await get_tree().create_timer(0.15).timeout
		if camera != null:
			await Director.focus_camera(camera, Vector2(player.global_position.x, 232.0), Vector2(1.76, 1.76), 0.55)

	await DialogueManager.play_and_wait("prolog_street_forgot_cv")
	if player_anim != null:
		player_anim.flip_h = true
	if camera != null:
		await Director.reset_camera(camera, player, 0.7)
	if quest_hud != null:
		quest_hud.visible = true

	GameState.set_flag("street_cutscene_done", true)
	QuestManager.start_quest_if_not_started("prolog_2_kembali_kos")

	Director.busy = false
	_refresh_door_markers()

func _evaluate_kos_entrance_gate() -> Dictionary:
	if _is_chase_locked():
		return {"allowed": false, "dialogue_id": "", "notify_id": ""}
	if GameState.is_stage_5_active():
		return {"allowed": false, "dialogue_id": "stage5_street_go_park", "notify_id": ""}
	if GameState.is_stage_4_active():
		return {"allowed": false, "dialogue_id": "stage4_street_go_cafe", "notify_id": ""}
	if GameState.is_stage_3_active():
		var dlg_s3: String = "stage3_street_go_park" if GameState.get_stage_3_phase() == 5 else "stage3_street_go_office"
		return {"allowed": false, "dialogue_id": dlg_s3, "notify_id": ""}
	if GameState.is_stage_2_active():
		return {"allowed": false, "dialogue_id": "stage2_street_check_alley", "notify_id": ""}
	if GameState.is_stage_1_active():
		var phase: int = GameState.get_stage_1_phase()
		if phase == 1:
			return {"allowed": true, "dialogue_id": "", "notify_id": "kos_stage1"}
		if phase == 6:
			return {"allowed": false, "dialogue_id": "stage1_street_night_shop", "notify_id": ""}
		return {"allowed": true, "dialogue_id": "", "notify_id": "masuk_kos"}
	if QuestManager.is_quest_active("prolog_4_ke_kantor") or QuestManager.is_quest_active("prolog_9_kantor_past"):
		return {"allowed": false, "dialogue_id": "prolog_street_need_office_block", "notify_id": ""}
	if QuestManager.is_quest_active("prolog_5_ke_taman"):
		return {"allowed": false, "dialogue_id": "prolog_street_go_park", "notify_id": ""}
	return {"allowed": true, "dialogue_id": "", "notify_id": "masuk_kos"}

func _should_highlight_kos_entrance() -> bool:
	if GameState.is_stage_2_active() or GameState.is_stage_3_active() or GameState.is_stage_4_active() or GameState.is_stage_5_active():
		return false
	if GameState.is_stage_1_active():
		return QuestManager.is_quest_active("stage1_1_pulang_kos")
	return (
		QuestManager.is_quest_active("prolog_2_kembali_kos")
		or QuestManager.is_quest_active("prolog_6_pulang_kos")
	)

func _evaluate_office_door_gate() -> Dictionary:
	if _is_chase_locked():
		return {"allowed": false, "dialogue_id": "", "notify_id": ""}
	if GameState.is_stage_5_active():
		return {"allowed": false, "dialogue_id": "stage5_street_go_park", "notify_id": ""}
	if GameState.is_stage_4_active():
		return {"allowed": false, "dialogue_id": "stage4_street_go_cafe", "notify_id": ""}
	if GameState.is_stage_3_active():
		if GameState.get_stage_3_phase() == 5:
			return {"allowed": false, "dialogue_id": "stage3_street_go_park", "notify_id": ""}
		return {"allowed": true, "dialogue_id": "", "notify_id": "pintu_kantor_s3"}
	if GameState.is_stage_2_active():
		return {"allowed": false, "dialogue_id": "stage2_street_check_alley", "notify_id": ""}
	if GameState.is_stage_1_active():
		var dlg: String = "stage1_street_night_shop" if GameState.get_stage_1_phase() == 6 else "stage1_street_need_kos"
		return {"allowed": false, "dialogue_id": dlg, "notify_id": ""}
	if QuestManager.is_quest_active("prolog_4_ke_kantor") or QuestManager.is_quest_active("prolog_9_kantor_past"):
		return {"allowed": true, "dialogue_id": "", "notify_id": "pintu_kantor"}
	if bool(GameState.get_flag("office_rejected_done", false)) and not bool(GameState.get_flag("in_past", false)):
		return {"allowed": false, "dialogue_id": "prolog_street_go_park", "notify_id": ""}
	if not GameState.has_item("berkas_lamaran", 1):
		return {"allowed": false, "dialogue_id": "prolog_street_need_cv_block", "notify_id": ""}
	return {"allowed": true, "dialogue_id": "", "notify_id": "pintu_kantor"}

func _should_highlight_office_door() -> bool:
	if GameState.is_stage_3_active():
		return QuestManager.is_quest_active("stage3_1b_ke_kantor")
	if GameState.is_stage_1_active() or GameState.is_stage_2_active() or GameState.is_stage_4_active() or GameState.is_stage_5_active():
		return false
	return (
		QuestManager.is_quest_active("prolog_4_ke_kantor")
		or QuestManager.is_quest_active("prolog_9_kantor_past")
	)

func _evaluate_minimarket_gate() -> Dictionary:
	if _is_chase_locked():
		return {"allowed": false, "dialogue_id": "", "notify_id": ""}
	if GameState.is_stage_5_active():
		return {"allowed": false, "dialogue_id": "stage5_street_go_park", "notify_id": ""}
	if GameState.is_stage_4_active():
		return {"allowed": false, "dialogue_id": "stage4_street_go_cafe", "notify_id": ""}
	if GameState.is_stage_3_active():
		var dlg_s3: String = "stage3_street_go_park" if GameState.get_stage_3_phase() == 5 else "stage3_street_go_office"
		return {"allowed": false, "dialogue_id": dlg_s3, "notify_id": ""}
	if GameState.is_stage_2_active():
		return {"allowed": false, "dialogue_id": "stage2_street_check_alley", "notify_id": ""}
	if GameState.is_stage_1_active() and GameState.get_stage_1_phase() == 6:
		return {"allowed": false, "dialogue_id": "", "notify_id": ""}
	return {"allowed": false, "dialogue_id": "stage1_street_shop_later", "notify_id": ""}

func _evaluate_cafe_door_gate() -> Dictionary:
	if _is_chase_locked():
		return {"allowed": false, "dialogue_id": "", "notify_id": ""}
	if GameState.is_stage_5_active():
		return {"allowed": false, "dialogue_id": "stage5_street_go_park", "notify_id": ""}
	if GameState.is_stage_4_active() and GameState.get_stage_4_phase() == 2 and GameState.get_stage_4_prep_cycle() >= 4:
		return {"allowed": true, "dialogue_id": "", "notify_id": "pintu_kafe"}
	return {"allowed": false, "dialogue_id": "", "notify_id": ""}

func _should_highlight_cafe_door() -> bool:
	return (
		GameState.is_stage_4_active()
		and GameState.get_stage_4_phase() == 2
		and GameState.get_stage_4_prep_cycle() >= 4
		and QuestManager.is_quest_active("stage4_2b_ke_kafe")
	)

func _on_stage4_cafe_door_exited(_quest_id: String) -> void:
	if GameState.is_stage_4_active() and GameState.get_stage_4_phase() == 2:
		GameState.set_flag("stage4_phase", 3)
		GameState.set_flag("stage4_cafe_loop", 1)

func _on_outfit_changed(_outfit_id: String) -> void:
	_sync_extra_outfit()

func _sync_extra_outfit() -> void:
	if extra_anim == null:
		return
	var target: SpriteFrames = FORMAL_EXTRA_FRAMES if GameState.get_outfit() == "formal" else CASUAL_EXTRA_FRAMES
	if extra_anim.sprite_frames != target:
		extra_anim.sprite_frames = target

func _play_stage4_c1_forgot_wallet() -> void:
	if _s4_event_running:
		return
	_s4_event_running = true
	Director.busy = true
	if player != null:
		player.velocity = Vector2.ZERO
		Director.show_actor_emote(player, "!")
	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2(player.global_position.x, 224.0), Vector2(1.5, 1.5), 0.45)
	await DialogueManager.play_and_wait("stage4_s2_c1_forgot_wallet")
	await _play_stage4_hand_glow_rewind(2)

func _play_stage4_c2_forgot_perfume() -> void:
	if _s4_event_running:
		return
	_s4_event_running = true
	_s4_c2_perfume_noticed = true
	Director.busy = true
	if player != null:
		player.velocity = Vector2.ZERO
		Director.show_actor_emote(player, "?")
	await DialogueManager.play_and_wait("stage4_s2_c2_forgot_perfume")
	Director.busy = false
	_s4_event_running = false

func _play_stage4_c2_forgot_key() -> void:
	if _s4_event_running:
		return
	_s4_event_running = true
	Director.busy = true
	if player != null:
		player.velocity = Vector2.ZERO
		Director.show_actor_emote(player, "!")
	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2(player.global_position.x, 224.0), Vector2(1.52, 1.52), 0.45)
	await DialogueManager.play_and_wait("stage4_s2_c2_forgot_key")
	await _play_stage4_hand_glow_rewind(3)

func _play_stage4_c3_fall_stain() -> void:
	if _s4_event_running:
		return
	_s4_event_running = true
	Director.busy = true
	if player != null:
		player.velocity = Vector2.ZERO
	if camera != null:
		Director.shake_camera(camera, 4.2, 0.32)
	if player_anim != null:
		var base_y: float = player_anim.position.y
		var fall_tw: Tween = create_tween()
		fall_tw.set_parallel(true)
		fall_tw.tween_property(player_anim, "rotation_degrees", 26.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fall_tw.tween_property(player_anim, "position:y", base_y + 6.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await fall_tw.finished
		var rec_tw: Tween = create_tween()
		rec_tw.set_parallel(true)
		rec_tw.tween_property(player_anim, "rotation_degrees", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
		rec_tw.tween_property(player_anim, "position:y", base_y, 0.25).set_trans(Tween.TRANS_SINE)
		await rec_tw.finished
	if shirt_stain_prop != null:
		shirt_stain_prop.show()
	if player != null:
		Director.show_actor_emote(player, "!")
	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2(player.global_position.x, 226.0), Vector2(1.6, 1.6), 0.45)
	await DialogueManager.play_and_wait("stage4_s2_c3_fall_stain")
	await _play_stage4_hand_glow_rewind(4)

func _play_stage4_hand_glow_rewind(next_cycle: int) -> void:
	if quest_hud != null:
		quest_hud.visible = false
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
		var glow_tw: Tween = hand_glow_light.create_tween().set_parallel()
		glow_tw.tween_property(hand_glow_light, "modulate:a", 1.0, 0.35)
		glow_tw.tween_property(hand_glow_light, "scale", Vector2(1.3, 1.3), 0.35)
		await glow_tw.finished
	Director.busy = false
	await Director.change_room_time_travel(
		"res://node_2d.tscn",
		"BedWakeSpawn",
		true,
		_prepare_stage4_next_cycle.bind(next_cycle)
	)

func _prepare_stage4_next_cycle(next_cycle: int) -> void:
	GameState.set_flag("stage4_phase", 2)
	GameState.set_flag("stage4_prep_cycle", next_cycle)
	GameState.set_flag("stage4_kos_cycle_intro_done", false)
	GameState.set_flag("collected_parfum_raka", false)
	GameState.set_flag("collected_dompet_raka", false)
	GameState.set_flag("collected_kunci_kost", false)
	for item_id: String in ["parfum_raka", "dompet_raka", "kunci_kost"]:
		var cnt: int = GameState.get_item_count(item_id)
		if cnt > 0:
			GameState.remove_item(item_id, cnt)
	if next_cycle >= 4:
		GameState.set_flag("collected_dompet_raka", true)
		GameState.set_flag("collected_kunci_kost", true)
		GameState.add_item("dompet_raka", 1)
		GameState.add_item("kunci_kost", 1)

func _walk_stage5_cutscene_x(target_x: float, cam_x: float, duration: float, facing_left: bool) -> void:
	if player == null:
		return
	player.call("set_cutscene_animation", &"walk", facing_left)
	var walk_tw: Tween = create_tween().set_parallel()
	walk_tw.tween_property(player, "global_position:x", target_x, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if camera != null:
		walk_tw.tween_property(camera, "global_position:x", cam_x, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await walk_tw.finished
	player.call("clear_cutscene_animation")
	if player_anim != null:
		player_anim.flip_h = facing_left
		player_anim.play(&"idle")

func _play_stage5_e2_refuse_rewind() -> void:
	if _s5_event_running:
		return
	_s5_event_running = true
	Director.busy = true
	if player != null:
		player.velocity = Vector2.ZERO
	if player_anim != null:
		player_anim.flip_h = false
		player_anim.play(&"idle")
	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2(player.global_position.x, 226.0), Vector2(1.58, 1.58), 0.55)

	await DialogueManager.play_and_wait("stage5_e2_messy_check")

	# E2 Hesitation Beat 1: MC starts raising his hand to rewind, holds in silence, then cancels.
	await get_tree().create_timer(0.35).timeout
	if player_anim != null:
		player_anim.hide()
	if extra_anim != null:
		extra_anim.flip_h = false
		extra_anim.show()
		extra_anim.speed_scale = 0.72
		extra_anim.play(&"hand_action")
	await get_tree().create_timer(0.38).timeout
	if extra_anim != null:
		extra_anim.play(&"hand_glow")
	if hand_glow_light != null:
		hand_glow_light.modulate.a = 0.0
		hand_glow_light.scale = Vector2(0.55, 0.55)
		hand_glow_light.show()
		var glow_in: Tween = hand_glow_light.create_tween().set_parallel()
		glow_in.tween_property(hand_glow_light, "modulate:a", 0.75, 0.45)
		glow_in.tween_property(hand_glow_light, "scale", Vector2(1.18, 1.18), 0.45)
		await glow_in.finished

	await get_tree().create_timer(1.15).timeout

	if hand_glow_light != null:
		var glow_out: Tween = hand_glow_light.create_tween().set_parallel()
		glow_out.tween_property(hand_glow_light, "modulate:a", 0.0, 0.45)
		glow_out.tween_property(hand_glow_light, "scale", Vector2(0.55, 0.55), 0.45)
		await glow_out.finished
		hand_glow_light.hide()
	if extra_anim != null:
		extra_anim.speed_scale = 1.0
		extra_anim.hide()
	if player_anim != null:
		player_anim.flip_h = false
		player_anim.show()
		player_anim.play(&"idle")

	await get_tree().create_timer(0.35).timeout
	await DialogueManager.play_and_wait("stage5_e2_cancel_rewind")

	# E2 Hesitation Beat 2: MC turns back toward his bedroom manually, walks left a bit, then cancels.
	await get_tree().create_timer(0.35).timeout
	if player_anim != null:
		player_anim.flip_h = true
	await DialogueManager.play_and_wait("stage5_e2_walk_back_tempt")

	if player != null:
		var start_x: float = player.global_position.x
		var retreat_x: float = maxf(start_x - 72.0, 1280.0)
		await _walk_stage5_cutscene_x(retreat_x, retreat_x + 16.0, 1.35, true)

	await get_tree().create_timer(0.85).timeout
	await DialogueManager.play_and_wait("stage5_e2_cancel_manual")

	# Acceptance: MC turns back east toward Laura and takes a couple steady steps forward.
	await get_tree().create_timer(0.45).timeout
	if player_anim != null:
		player_anim.flip_h = false
	if player != null:
		var forward_x: float = player.global_position.x + 26.0
		await _walk_stage5_cutscene_x(forward_x, forward_x, 0.55, false)

	await DialogueManager.play_and_wait("stage5_e2_ya_udahlah")
	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.70)
	GameState.set_flag("stage5_e2_done", true)
	Director.busy = false
	_s5_event_running = false

func _enter_stage3_phase5() -> void:
	if not bool(GameState.get_flag("stage3_street_to_park_done", false)):
		GameState.set_flag("stage3_street_to_park_done", true)
		Director.busy = true
		if quest_hud != null:
			quest_hud.visible = false
		await DialogueManager.play_and_wait("stage3_street_to_park")
		if quest_hud != null:
			quest_hud.visible = true
		Director.busy = false
	QuestManager.start_quest_if_not_started("stage3_5_ke_taman")

func _on_stage3_office_door_exited(_quest_id: String) -> void:
	if GameState.is_stage_3_active() and GameState.get_stage_3_phase() == 1:
		GameState.set_flag("stage3_phase", 2)

func _should_highlight_minimarket() -> bool:
	return GameState.is_stage_1_active() and QuestManager.is_target_objective_active(
		QuestObjective.ObjectiveType.INTERACT_OBJECT,
		"minimarket"
	)

func _on_minimarket_interacted(_actor: Node2D) -> void:
	if _stage1_ending_running or _stage1_end_ready:
		return
	if GameState.is_stage_1_active() and GameState.get_stage_1_phase() == 6 and not bool(GameState.get_flag("stage1_minimarket_done", false)):
		_play_stage1_minimarket_ending()

func _play_stage1_minimarket_ending() -> void:
	_stage1_ending_running = true
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false
	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2(684.0, 224.0), Vector2(1.65, 1.65), 0.75)

	GameState.set_flag("stage1_minimarket_done", true)
	QuestManager.notify_object_interacted("minimarket")
	_refresh_door_markers()

	Director.busy = false
	_stage1_ending_running = false

	# Transition seamlessly into Stage 2 (S2-1: scream interrupts MC right as he is about to buy food).
	GameState.start_stage_2(1)
	if passing_npcs != null:
		passing_npcs.hide()
		passing_npcs.process_mode = Node.PROCESS_MODE_DISABLED
	if night_modulate != null:
		night_modulate.color = Color(0.36, 0.42, 0.66, 1.0)
	_refresh_door_markers()
	await _enter_stage2_phase1()

func _enter_stage2_phase1() -> void:
	if park_portal != null:
		park_portal.target_scene_path = "res://levels/stage_2/stage2_alley_scene.tscn"
		park_portal.target_spawn_name = "SpawnLeft"
	if park_portal_marker != null:
		park_portal_marker.show()
	if not bool(GameState.get_flag("stage2_scream_done", false)):
		await _play_stage2_minimarket_scream_beat()
	else:
		if quest_hud != null:
			quest_hud.visible = true
		QuestManager.start_quest_if_not_started("stage2_1_periksa_suara")

func _play_stage2_minimarket_scream_beat() -> void:
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false
	if player != null and camera != null:
		await Director.focus_camera(camera, Vector2(player.global_position.x, 224.0), Vector2(1.45, 1.45), 0.5)

	await DialogueManager.play_and_wait("stage2_minimarket_scream_1")
	if player_anim != null:
		player_anim.flip_h = false
	await get_tree().create_timer(0.35).timeout

	# Pan toward the dark right-side alley entrance without revealing Laura yet.
	if camera != null:
		await Director.focus_camera(camera, Vector2(1600.0, 220.0), Vector2(1.22, 1.22), 1.2)
	await DialogueManager.play_and_wait("stage2_minimarket_scream_2")

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.75)
	if quest_hud != null:
		quest_hud.visible = true

	GameState.set_flag("stage2_scream_done", true)
	QuestManager.start_quest_if_not_started("stage2_1_periksa_suara")
	Director.busy = false

func _on_park_portal_triggered(_target_scene_path: String, _target_spawn_name: String) -> void:
	if GameState.is_stage_2_active() and GameState.get_stage_2_phase() == 1:
		GameState.set_flag("stage2_phase", 2)
		GameState.set_flag("stage2_scream_done", true)
		QuestManager.notify_location_reached("gang_s2")
	elif GameState.is_stage_3_active() and GameState.get_stage_3_phase() == 5:
		QuestManager.notify_location_reached("taman_s3")
		GameState.start_stage_4(1)
	elif GameState.is_stage_5_active() and GameState.get_stage_5_phase() == 2:
		QuestManager.notify_location_reached("taman_s5")
		GameState.set_flag("stage5_phase", 3)

func _should_block_park_portal(body: Node2D) -> bool:
	if _is_chase_locked():
		return true
	if GameState.is_stage_5_active():
		return GameState.get_stage_5_phase() != 2
	if GameState.is_stage_4_active():
		if not _blocking_portal_dialogue:
			_blocking_portal_dialogue = true
			_show_block_and_nudge(body, "stage4_street_go_cafe")
		return true
	if GameState.is_stage_3_active():
		if GameState.get_stage_3_phase() == 5:
			return false
		if not _blocking_portal_dialogue:
			_blocking_portal_dialogue = true
			_show_block_and_nudge(body, "stage3_street_go_office")
		return true
	if GameState.is_stage_2_active():
		return false
	if GameState.is_stage_1_active():
		if not _blocking_portal_dialogue:
			_blocking_portal_dialogue = true
			var dlg_s1: String = "stage1_street_night_shop" if GameState.get_stage_1_phase() == 6 else "stage1_street_need_kos"
			_show_block_and_nudge(body, dlg_s1)
		return true

	var rejected: bool = bool(GameState.get_flag("office_rejected_done", false))
	var in_past: bool = bool(GameState.get_flag("in_past", false))
	if rejected and not in_past:
		return false

	if not _blocking_portal_dialogue:
		_blocking_portal_dialogue = true
		var dlg: String = "prolog_street_need_cv_block" if not GameState.has_item("berkas_lamaran", 1) else "prolog_street_need_office_block"
		_show_block_and_nudge(body, dlg)
	return true

func _show_block_and_nudge(body: Node2D, dialogue_id: String) -> void:
	await DialogueManager.play_and_wait(dialogue_id)
	if is_instance_valid(body):
		body.global_position.x = minf(body.global_position.x, 1848.0)
	_blocking_portal_dialogue = false

func _refresh_door_markers() -> void:
	if pintu_kos != null:
		pintu_kos.refresh_door_marker()
	if pintu_kantor != null:
		pintu_kantor.refresh_door_marker()
	if pintu_minimarket != null:
		pintu_minimarket.refresh_door_marker()
	if pintu_kafe != null:
		pintu_kafe.refresh_door_marker()

func _configure_stage1_end_panel() -> void:
	if s1_title_label != null:
		s1_title_label.text = GameState.translate_key("UI_STAGE1_COMPLETE_TITLE", "Stage 1 Selesai — Copet Tertangkap!")
	if s1_desc_label != null:
		s1_desc_label.text = GameState.translate_key("UI_STAGE1_COMPLETE_DESC", "Raka menyelamatkan uang gajinya sekaligus membantu korban copet, dan membuka skill Lari [Shift].")
	if s1_replay_btn != null:
		s1_replay_btn.text = GameState.translate_key("UI_BTN_REPLAY_STAGE1", "[1] Mainkan Ulang Stage 1")
		if not s1_replay_btn.pressed.is_connected(_replay_stage_1):
			s1_replay_btn.pressed.connect(_replay_stage_1)
	if s1_stage2_btn != null:
		s1_stage2_btn.text = GameState.translate_key("UI_BTN_STAGE2_PREVIEW", "[2] Preview Stage 2: Gang Sempit")
		if not s1_stage2_btn.pressed.is_connected(_launch_stage_2_preview):
			s1_stage2_btn.pressed.connect(_launch_stage_2_preview)
	if s1_prolog_btn != null:
		s1_prolog_btn.text = GameState.translate_key("UI_BTN_BACK_PROLOG", "[3] Mainkan Ulang dari Prolog")
		if not s1_prolog_btn.pressed.is_connected(_replay_from_prolog):
			s1_prolog_btn.pressed.connect(_replay_from_prolog)

func _replay_stage_1() -> void:
	if _transitioning:
		return
	_transitioning = true
	if s1_end_panel != null:
		s1_end_panel.hide()
	GameState.start_stage_1(1)
	Director.change_room("res://levels/stage_1/park_scene.tscn", "BenchSpot")

func _launch_stage_2_preview() -> void:
	if _transitioning:
		return
	_transitioning = true
	if s1_end_panel != null:
		s1_end_panel.hide()
	GameState.start_stage_2(2)
	Director.change_room("res://levels/stage_2/stage2_alley_scene.tscn", "SpawnLeft")

func _replay_from_prolog() -> void:
	if _transitioning:
		return
	_transitioning = true
	if s1_end_panel != null:
		s1_end_panel.hide()
	GameState.reset_run_state(true)
	QuestManager.reset_all_quests()
	Director.change_room("res://node_2d.tscn", "")

func _is_chase_locked() -> bool:
	return _chase_mode > 0 or _chase_resolving

func _prepare_stage1_chase_before_fade(chase1: bool, chase2: bool) -> void:
	if not (chase1 or chase2):
		return
	if player != null:
		player.global_position = Vector2(1816.0, 280.0)
	if player_anim != null:
		player_anim.flip_h = true
	if copet_actor != null:
		copet_actor.position = Vector2(1620.0 if chase1 else 1640.0, 276.0)
		copet_actor.modulate.a = 1.0
		copet_actor.show()
		if copet_anim != null:
			copet_anim.flip_h = true
			copet_anim.play("run")

func _resolve_chase1_fail() -> void:
	if _chase_resolving:
		return
	_chase_resolving = true
	_chase_mode = 0
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false
	if copet_actor != null:
		var flee_tw: Tween = create_tween().set_parallel()
		flee_tw.tween_property(copet_actor, "position:x", -30.0, 0.6).set_trans(Tween.TRANS_LINEAR)
		flee_tw.tween_property(copet_actor, "modulate:a", 0.0, 0.45)
		await flee_tw.finished
		copet_actor.hide()
	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2(player.global_position.x, 224.0), Vector2(1.68, 1.68), 0.5)

	await DialogueManager.play_and_wait("stage1_park_chase_1_fail")
	QuestManager.dismiss_quest("stage1_3_kejar_copet_1")

	Director.busy = false
	await Director.change_room_time_travel(
		"res://node_2d.tscn",
		"BedWakeSpawn",
		false,
		func() -> void:
			GameState.set_flag("stage1_phase", 4)
			GameState.set_flag("stage1_in_past", false)
			if not GameState.has_item("uang_gaji", 1):
				GameState.add_item("uang_gaji", 1)
	)

func _trigger_run_unlock_beat() -> void:
	if _run_unlocked_prompt_shown or _chase_resolving:
		return
	_run_unlocked_prompt_shown = true
	Director.busy = true
	if copet_anim != null:
		copet_anim.play("idle")
	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2(player.global_position.x, 226.0), Vector2(1.55, 1.55), 0.4)

	await DialogueManager.play_and_wait("stage1_park_unlock_run")
	GameState.unlock_skill("run")
	GameState.set_flag("run_unlocked", true)
	QuestManager.start_quest_if_not_started("stage1_5_kejar_copet_2")
	if copet_marker != null:
		copet_marker.show()

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.4)
	Director.busy = false

func _on_catch_area_body_entered(body: Node2D) -> void:
	if _chase_mode != 2 or not _run_unlocked_prompt_shown or _chase_resolving:
		return
	if body != null and body.is_in_group("player"):
		_resolve_chase2_caught()

func _resolve_chase2_caught() -> void:
	if _chase_resolving:
		return
	_chase_resolving = true
	_chase_mode = 0
	Director.busy = true
	if copet_marker != null:
		copet_marker.hide()
	if quest_hud != null:
		quest_hud.visible = false

	if camera != null:
		Director.shake_camera(camera, 3.5, 0.25)
	if player != null:
		Director.show_actor_emote(player, "!")

	QuestManager.notify_object_interacted("copet_stage1_2")
	GameState.set_flag("stage1_pickpocket_caught", true)

	if copet_anim != null:
		copet_anim.play("idle")
		if player != null:
			copet_anim.flip_h = player.global_position.x < copet_actor.global_position.x
	if player_anim != null and player != null and copet_actor != null:
		player_anim.flip_h = copet_actor.global_position.x < player.global_position.x

	if camera != null and player != null and copet_actor != null:
		var mid_x: float = (player.global_position.x + copet_actor.global_position.x) * 0.5
		await Director.focus_camera(camera, Vector2(mid_x, 222.0), Vector2(1.82, 1.82), 0.5)

	await DialogueManager.play_and_wait("stage1_park_caught")
	GameState.add_item("dompet_korban", 1)

	if copet_actor != null and copet_anim != null:
		var flee_dir: float = -1.0 if copet_actor.position.x < 960.0 else 1.0
		copet_anim.flip_h = flee_dir < 0.0
		copet_anim.play("run")
		var flee_tw: Tween = create_tween().set_parallel()
		flee_tw.tween_property(copet_actor, "position:x", copet_actor.position.x + flee_dir * 380.0, 1.3).set_trans(Tween.TRANS_LINEAR)
		flee_tw.tween_property(copet_actor, "modulate:a", 0.0, 0.45).set_delay(0.8)
		await flee_tw.finished
		copet_actor.hide()

	if korban_actor != null and player != null:
		var spawn_from_right: bool = player.global_position.x < 1500.0
		var start_x: float = player.global_position.x + (360.0 if spawn_from_right else -360.0)
		var meet_x: float = clampf(player.global_position.x + (42.0 if spawn_from_right else -42.0), 100.0, 1820.0)
		korban_actor.position = Vector2(start_x, 282.0)
		korban_actor.show()
		if korban_anim != null:
			korban_anim.flip_h = start_x > meet_x
			korban_anim.play("run")
		var k_tw: Tween = create_tween()
		k_tw.tween_property(korban_actor, "position:x", meet_x, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if camera != null:
			Director.start_camera_tween(camera, Vector2((player.global_position.x + meet_x) * 0.5, 224.0), Vector2(1.62, 1.62), 1.8)
		await k_tw.finished
		if korban_anim != null:
			korban_anim.flip_h = korban_actor.position.x > player.global_position.x
			korban_anim.play("idle")
		if player_anim != null:
			player_anim.flip_h = korban_actor.position.x < player.global_position.x
		await get_tree().create_timer(0.25).timeout

	await DialogueManager.play_and_wait("stage1_park_reward")
	var dompet_count: int = GameState.get_item_count("dompet_korban")
	if dompet_count > 0:
		GameState.remove_item("dompet_korban", dompet_count)
	if not GameState.has_item("uang_gaji", 1):
		GameState.add_item("uang_gaji", 1)
	if not GameState.has_item("uang_upah", 1):
		GameState.add_item("uang_upah", 1)

	if camera != null and player != null:
		Director.start_camera_tween(camera, Vector2(player.global_position.x, 222.0), Vector2(1.85, 1.85), 0.75, Tween.TRANS_SINE, Tween.EASE_IN)

	Director.busy = false
	await Director.change_room_time_travel(
		"res://node_2d.tscn",
		"BedWakeSpawn",
		false,
		func() -> void:
			GameState.set_flag("stage1_phase", 6)
			GameState.set_flag("stage1_in_past", false)
	)
