# Stage2AlleyScene: hosts S2-2 (unwinnable encounter) and S2-4 (spaced sidescroll combat + slow-paced cinematic Laura ending).
extends StageArea

const CINEMATIC_BAR_HEIGHT: float = 30.0

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var player_anim: AnimatedSprite2D = $CharacterBody2D/AnimatedSprite2D
@onready var paper_bag_prop: Node2D = get_node_or_null("CharacterBody2D/PaperBagProp") as Node2D
@onready var bat_prop: Node2D = get_node_or_null("CharacterBody2D/BatProp") as Node2D
@onready var camera: Camera2D = get_node_or_null("CharacterBody2D/Camera2D") as Camera2D
@onready var night_modulate: CanvasModulate = get_node_or_null("NightModulate") as CanvasModulate
@onready var laura_lamp_pool: Polygon2D = get_node_or_null("StreetlightPools/LauraLampPool") as Polygon2D
@onready var warm_motes: Node2D = get_node_or_null("WarmMotes") as Node2D
@onready var laura_actor: Node2D = get_node_or_null("LauraActor") as Node2D
@onready var laura_anim: AnimatedSprite2D = get_node_or_null("LauraActor/AnimatedSprite2D") as AnimatedSprite2D
@onready var enemies_root: Node2D = get_node_or_null("Enemies") as Node2D
@onready var boss_preman: EnemyThug = get_node_or_null("Enemies/BossPreman") as EnemyThug
@onready var quest_hud: CanvasLayer = get_node_or_null("QuestHUD") as CanvasLayer
@onready var top_bar: ColorRect = get_node_or_null("CinematicLayer/TopBar") as ColorRect
@onready var bottom_bar: ColorRect = get_node_or_null("CinematicLayer/BottomBar") as ColorRect
@onready var vignette_overlay: ColorRect = get_node_or_null("CinematicLayer/VignetteOverlay") as ColorRect
@onready var status_panel: PanelContainer = get_node_or_null("CombatOverlay/StatusPanel") as PanelContainer
@onready var status_label: Label = get_node_or_null("CombatOverlay/StatusPanel/Margin/StatusLabel") as Label
@onready var retry_panel: PanelContainer = get_node_or_null("CombatOverlay/RetryPanel") as PanelContainer
@onready var retry_label: Label = get_node_or_null("CombatOverlay/RetryPanel/Margin/VBox/RetryLabel") as Label
@onready var retry_btn: Button = get_node_or_null("CombatOverlay/RetryPanel/Margin/VBox/BtnRetry") as Button

var _phase: int = 2
var _resolving_sequence: bool = false
var _boss_cue_played: bool = false
var _phase2_elapsed: float = 0.0
var _phase2_combat_live: bool = false
var _regular_thugs: Array[EnemyThug] = []
var _motes_active: bool = false

func _ready() -> void:
	if not GameState.is_stage_2_active():
		GameState.start_stage_2(4)
	_phase = GameState.get_stage_2_phase()
	if _phase != 2 and _phase != 4:
		_phase = 4

	if retry_panel != null:
		retry_panel.hide()
	if status_panel != null:
		status_panel.hide()
	if warm_motes != null:
		warm_motes.hide()
	if top_bar != null:
		top_bar.offset_bottom = 0.0
	if bottom_bar != null:
		bottom_bar.offset_top = 0.0
	if vignette_overlay != null:
		vignette_overlay.color = Color(0.08, 0.02, 0.04, 0.0)

	if retry_label != null:
		retry_label.text = GameState.translate_key("UI_STAGE2_RETRY", "Kena serangan preman! Tekan [F5] atau klik untuk ulang.")
	if retry_btn != null:
		retry_btn.text = GameState.translate_key("UI_BTN_RETRY_STAGE2", "[F5] Coba Lagi")
		if not retry_btn.pressed.is_connected(_retry_current_phase):
			retry_btn.pressed.connect(_retry_current_phase)
	if QuestManager != null and not QuestManager.quest_completed.is_connected(_on_quest_completed_tutorial_guides):
		QuestManager.quest_completed.connect(_on_quest_completed_tutorial_guides)

	_configure_phase_before_fade()

	await super._ready()

	if _phase == 2:
		await _run_phase2_intro()
	else:
		await _run_phase4_intro()

func _process(delta: float) -> void:
	if _motes_active:
		_animate_warm_motes(delta)

	if _resolving_sequence or GameState.is_input_locked():
		return

	if _phase == 2 and _phase2_combat_live:
		_phase2_elapsed += delta
		if _phase2_elapsed >= 7.5:
			_play_s2_fail_defeat_sequence()
	elif _phase == 4:
		_update_status_label()
		if not _boss_cue_played and boss_preman != null and not boss_preman.is_defeated() and player != null:
			if _count_alive_regular_thugs() == 0 or player.global_position.x >= 1490.0:
				_trigger_boss_cue()

func _unhandled_input(event: InputEvent) -> void:
	if _restarting:
		return
	if retry_panel != null and retry_panel.visible:
		if event.is_action_pressed("restart"):
			get_viewport().set_input_as_handled()
			_retry_current_phase()
		return
	if GameState.is_input_locked():
		return
	if _phase == 4 and not _resolving_sequence and event.is_action_pressed("use_item") and not event.is_echo():
		if toss_distraction_coin():
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		_retry_current_phase()
		return
	super._unhandled_input(event)

func _configure_phase_before_fade() -> void:
	_regular_thugs.clear()
	if player != null:
		player.set("dash_deals_damage", false)
		if player.has_signal("died") and not player.is_connected("died", _on_player_died):
			player.connect("died", _on_player_died)
		if player.has_signal("attack_started") and not player.is_connected("attack_started", _on_player_attack_started):
			player.connect("attack_started", _on_player_attack_started)

	if _phase == 2:
		if player != null and player.has_method("set_visual_variant"):
			player.call("set_visual_variant", "")
		if paper_bag_prop != null:
			paper_bag_prop.hide()
		if bat_prop != null:
			bat_prop.hide()
		GameState.set_flag("combat_enabled", false)
		if laura_actor != null:
			laura_actor.position = Vector2(1160.0, 278.0)
		if laura_anim != null:
			laura_anim.play(&"idle")
			laura_anim.flip_h = true

		var p2_positions: Array[Vector2] = [
			Vector2(760.0, 272.0),
			Vector2(895.0, 286.0),
			Vector2(1030.0, 270.0),
		]
		var idx: int = 0
		if enemies_root != null:
			for child: Node in enemies_root.get_children():
				var thug: EnemyThug = child as EnemyThug
				if thug == null:
					continue
				if idx < 3:
					thug.position = p2_positions[idx]
					thug.is_unbeatable = true
					thug.max_hp = 1
					thug.show_hp_bar = false
					thug.charge_duration = 0.85
					thug.chase_speed = 95.0
					thug.aggro_radius = 420.0
					thug.quest_defeat_objective_id = ""
					thug.show()
					thug.process_mode = Node.PROCESS_MODE_INHERIT
					if not thug.player_caught.is_connected(_on_enemy_caught_player):
						thug.player_caught.connect(_on_enemy_caught_player)
					_regular_thugs.append(thug)
				else:
					thug.hide()
					thug.process_mode = Node.PROCESS_MODE_DISABLED
				idx += 1
	else:
		if player != null and GameState.has_item("perban_tangan", 1):
			player.max_hp = 2
			player.reset_health()
		if player != null and player.has_method("set_visual_variant"):
			player.call("set_visual_variant", "topeng")
		if paper_bag_prop != null:
			paper_bag_prop.show()
			var bag_spr: CanvasItem = paper_bag_prop.get_node_or_null("BagSprite") as CanvasItem
			if bag_spr != null:
				bag_spr.modulate.a = 0.0
		if bat_prop != null:
			bat_prop.show()
			var bat_spr: CanvasItem = bat_prop.get_node_or_null("BatSprite") as CanvasItem
			if bat_spr != null:
				bat_spr.modulate.a = 1.0
		GameState.unlock_skill("dash")
		GameState.set_flag("combat_enabled", true)
		if QuestManager != null:
			QuestManager.start_tutorial_quest("tut_skill_combat")
			if GameState.has_item("koin_pancing", 1):
				QuestManager.start_tutorial_quest("tut_decoy_coin")
		if laura_actor != null:
			laura_actor.position = Vector2(1790.0, 278.0)
		if laura_anim != null:
			laura_anim.play(&"idle")
			laura_anim.flip_h = true
		if enemies_root != null:
			for child: Node in enemies_root.get_children():
				var thug: EnemyThug = child as EnemyThug
				if thug == null:
					continue
				thug.is_unbeatable = false
				thug.show()
				thug.process_mode = Node.PROCESS_MODE_INHERIT
				if not thug.player_caught.is_connected(_on_enemy_caught_player):
					thug.player_caught.connect(_on_enemy_caught_player)
				if not thug.defeated.is_connected(_on_enemy_defeated):
					thug.defeated.connect(_on_enemy_defeated)
				if thug != boss_preman:
					_regular_thugs.append(thug)

func _run_phase2_intro() -> void:
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false
	if player != null:
		player.call("set_cutscene_animation", &"walk", false)
		var walk_tw: Tween = create_tween()
		walk_tw.tween_property(player, "global_position", Vector2(560.0, 278.0), 2.1).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(900.0, 224.0), Vector2(1.25, 1.25), 2.1)
		await walk_tw.finished
		player.call("clear_cutscene_animation")

	if camera != null:
		await Director.focus_camera(camera, Vector2(1040.0, 224.0), Vector2(1.45, 1.45), 0.75)

	await DialogueManager.play_and_wait("stage2_alley_fail_intro")

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.7)
	if quest_hud != null:
		quest_hud.visible = true

	QuestManager.start_quest_if_not_started("stage2_2_hadapi_preman")
	_phase2_elapsed = 0.0
	_phase2_combat_live = true
	Director.busy = false

func _run_phase4_intro() -> void:
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false
	if player != null:
		player.call("set_cutscene_animation", &"walk", false)
		var walk_tw: Tween = create_tween()
		walk_tw.tween_property(player, "global_position", Vector2(260.0, 278.0), 1.35).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(520.0, 224.0), Vector2(1.25, 1.25), 1.35)
		await walk_tw.finished
		player.call("clear_cutscene_animation")

	if camera != null:
		await Director.focus_camera(camera, Vector2(460.0, 224.0), Vector2(1.38, 1.38), 0.55)

	await DialogueManager.play_and_wait("stage2_alley_fight_intro")

	var tut_target: Node2D = _refresh_combat_tutorial_highlight()
	if tut_target != null and camera != null:
		await Director.focus_camera(camera, Vector2(tut_target.global_position.x, 224.0), Vector2(1.48, 1.48), 0.55)
		await get_tree().create_timer(0.55).timeout

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.65)
	if quest_hud != null:
		quest_hud.visible = true
	if status_panel != null:
		status_panel.show()

	QuestManager.start_quest_if_not_started("stage2_4_selamatkan_laura")
	_update_status_label()
	Director.busy = false

func _trigger_boss_cue() -> void:
	if _boss_cue_played or _resolving_sequence or boss_preman == null or boss_preman.is_defeated():
		return
	_boss_cue_played = true
	Director.busy = true
	if camera != null:
		await Director.focus_camera(camera, Vector2(boss_preman.global_position.x - 40.0, 224.0), Vector2(1.48, 1.48), 0.65)
	await DialogueManager.play_and_wait("stage2_alley_boss_cue")
	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.55)
	Director.busy = false

func _on_player_attack_started(atk_dir: Vector2) -> void:
	if bat_prop == null or not bat_prop.visible:
		return
	var bat_spr: CanvasItem = bat_prop.get_node_or_null("BatSprite") as CanvasItem
	if bat_spr != null:
		# Hide the carried side-bat prop briefly because the attack animation draws the swung bat.
		bat_spr.modulate.a = 0.0
		var restore_tw: Tween = bat_spr.create_tween()
		restore_tw.tween_interval(0.28)
		restore_tw.tween_property(bat_spr, "modulate:a", 1.0, 0.02)
	var dir_sign: float = -1.0 if atk_dir.x < 0.0 else 1.0
	bat_prop.position.x = 9.0 * dir_sign
	bat_prop.rotation = -0.7 * dir_sign
	var tw: Tween = bat_prop.create_tween()
	tw.tween_property(bat_prop, "rotation", 1.35 * dir_sign, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(bat_prop, "rotation", 0.0, 0.14).set_trans(Tween.TRANS_SINE)

func _on_player_died() -> void:
	_on_enemy_caught_player(null)

func _on_enemy_caught_player(_enemy: EnemyThug) -> void:
	if _resolving_sequence or _restarting:
		return
	if _phase == 2:
		_play_s2_fail_defeat_sequence()
	else:
		_show_phase4_retry()

func _play_s2_fail_defeat_sequence() -> void:
	if _resolving_sequence:
		return
	_resolving_sequence = true
	_phase2_combat_live = false
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false
	if status_panel != null:
		status_panel.hide()

	if camera != null and player != null:
		Director.shake_camera(camera, 4.5, 0.30)
		Director.start_camera_tween(camera, Vector2(player.global_position.x + 18.0, 246.0), Vector2(1.55, 1.55), 0.55)

	_tween_cinematic_bars(CINEMATIC_BAR_HEIGHT, 0.6)
	if vignette_overlay != null:
		var vig_tw: Tween = vignette_overlay.create_tween()
		vig_tw.tween_property(vignette_overlay, "color", Color(0.14, 0.02, 0.04, 0.48), 0.45)

	# Knock MC back onto the ground.
	if player != null:
		var knock_tw: Tween = create_tween()
		knock_tw.tween_property(player, "global_position:x", maxf(90.0, player.global_position.x - 28.0), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if player_anim != null:
		var fall_tw: Tween = player_anim.create_tween().set_parallel()
		fall_tw.tween_property(player_anim, "rotation_degrees", -82.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fall_tw.tween_property(player_anim, "position:y", -12.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fall_tw.tween_property(player_anim, "modulate", Color(0.80, 0.66, 0.66, 1.0), 0.24)

	await get_tree().create_timer(0.55).timeout
	await DialogueManager.play_and_wait("stage2_alley_fail_defeated")

	# Thugs walk off left after threatening MC.
	for thug: EnemyThug in _regular_thugs:
		if thug != null:
			if thug.anim_sprite != null:
				thug.anim_sprite.flip_h = true
				thug.anim_sprite.play(&"walk")
			var flee_tw: Tween = create_tween().set_parallel()
			flee_tw.tween_property(thug, "position:x", thug.position.x - 260.0, 1.2).set_trans(Tween.TRANS_LINEAR)
			flee_tw.tween_property(thug, "modulate:a", 0.0, 0.95)
	if vignette_overlay != null:
		var vig_out: Tween = vignette_overlay.create_tween()
		vig_out.tween_property(vignette_overlay, "color", Color(0.08, 0.02, 0.04, 0.0), 0.8)
	await get_tree().create_timer(1.25).timeout

	# Heavy silence on the pavement before MC slowly pushes himself back up.
	await get_tree().create_timer(0.55).timeout
	if camera != null and player != null:
		Director.start_camera_tween(camera, Vector2(player.global_position.x, 234.0), Vector2(1.42, 1.42), 0.9)
	if player_anim != null:
		var rise_tw: Tween = player_anim.create_tween().set_parallel()
		rise_tw.tween_property(player_anim, "rotation_degrees", 0.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		rise_tw.tween_property(player_anim, "position:y", -30.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		rise_tw.tween_property(player_anim, "modulate", Color(0.92, 0.88, 0.88, 1.0), 1.1)
		await rise_tw.finished
	await get_tree().create_timer(0.45).timeout

	# MC slowly limps/walks back toward Kos without speaking to Laura.
	if player != null:
		if player_anim != null:
			player_anim.speed_scale = 0.6
		player.call("set_cutscene_animation", &"walk", true)
		var walk_back_x: float = maxf(64.0, player.global_position.x - 165.0)
		var limp_tw: Tween = create_tween()
		limp_tw.tween_property(player, "global_position:x", walk_back_x, 2.4).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(walk_back_x + 20.0, 224.0), Vector2(1.22, 1.22), 2.4)
		await limp_tw.finished
		player.call("clear_cutscene_animation")
		if player_anim != null:
			player_anim.speed_scale = 1.0
			player_anim.modulate = Color.WHITE

	QuestManager.notify_object_interacted("s2_fail_fight")
	GameState.set_flag("stage2_phase", 3)
	GameState.set_flag("stage2_fail_done", true)
	GameState.set_flag("stage2_returning_kos", true)
	GameState.set_flag("combat_enabled", false)

	Director.busy = false
	Director.change_room("res://levels/stage_1/street_scene.tscn", "SpawnFromPark")

func _show_phase4_retry() -> void:
	_resolving_sequence = true
	GameState.menu_active = true
	if status_panel != null:
		status_panel.hide()
	if retry_panel != null:
		retry_panel.show()

func _retry_current_phase() -> void:
	if _restarting:
		return
	_restarting = true
	GameState.menu_active = false
	Director.busy = false
	GameState.start_stage_2(_phase)
	Director.change_room(scene_file_path, "SpawnLeft")

func _on_quest_completed_tutorial_guides(_quest_id: String, _outcome: int) -> void:
	_refresh_combat_tutorial_highlight()

func _refresh_combat_tutorial_highlight() -> Node2D:
	for thug: EnemyThug in _regular_thugs:
		if thug != null and is_instance_valid(thug):
			Director.set_tutorial_highlight(thug, false)
	if boss_preman != null and is_instance_valid(boss_preman):
		Director.set_tutorial_highlight(boss_preman, false)
	if QuestManager == null or (not QuestManager.is_quest_active("tut_skill_combat") and not QuestManager.is_quest_active("tut_decoy_coin")):
		return null
	var target: Node2D = null
	for thug: EnemyThug in _regular_thugs:
		if thug != null and is_instance_valid(thug) and not thug.is_defeated():
			target = thug
			break
	if target == null and boss_preman != null and is_instance_valid(boss_preman) and not boss_preman.is_defeated():
		target = boss_preman
	if target != null:
		Director.set_tutorial_highlight(target, true, {
			"box_size": Vector2(42.0, 58.0),
			"box_offset": Vector2(0.0, -28.0),
			"zone_offset": Vector2(0.0, 4.0),
			"radius_x": 30.0,
			"radius_y": 11.0,
		})
	return target

func _on_enemy_defeated(_enemy: EnemyThug) -> void:
	if _phase != 4 or _resolving_sequence:
		return
	_refresh_combat_tutorial_highlight()
	_update_status_label()
	if _count_alive_regular_thugs() == 0 and (boss_preman == null or boss_preman.is_defeated()):
		_play_s2_victory_laura_cutscene()

func _play_s2_victory_laura_cutscene() -> void:
	if _resolving_sequence:
		return
	_resolving_sequence = true
	Director.busy = true
	GameState.set_flag("combat_enabled", false)

	if quest_hud != null:
		quest_hud.visible = false
	if status_panel != null:
		status_panel.hide()

	# Quiet aftermath beat right after the final strike.
	await get_tree().create_timer(1.1).timeout

	# Slow-paced cinematic framing + warm streetlamp shift + gentle golden light motes.
	_tween_cinematic_bars(CINEMATIC_BAR_HEIGHT, 0.95)
	if night_modulate != null:
		var warm_tw: Tween = night_modulate.create_tween()
		warm_tw.tween_property(night_modulate, "color", Color(0.48, 0.44, 0.60, 1.0), 1.6).set_trans(Tween.TRANS_SINE)
	if laura_lamp_pool != null:
		var lamp_tw: Tween = laura_lamp_pool.create_tween()
		lamp_tw.tween_property(laura_lamp_pool, "color", Color(1.0, 0.80, 0.45, 0.28), 1.6).set_trans(Tween.TRANS_SINE)
	_start_warm_motes()

	# MC lowers the bat and walks slowly toward Laura.
	if bat_prop != null:
		bat_prop.hide()
	var laura_pos: Vector2 = laura_actor.global_position if laura_actor != null else Vector2(1790.0, 278.0)
	var meet_pos: Vector2 = Vector2(laura_pos.x - 56.0, laura_pos.y)
	if player != null:
		var walk_dur: float = clampf(player.global_position.distance_to(meet_pos) / 72.0, 1.2, 2.4)
		player.call("set_cutscene_animation", &"walk", player.global_position.x > meet_pos.x)
		var approach_tw: Tween = create_tween()
		approach_tw.tween_property(player, "global_position", meet_pos, walk_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if camera != null:
			Director.start_camera_tween(camera, Vector2((meet_pos.x + laura_pos.x) * 0.5, 228.0), Vector2(1.68, 1.68), walk_dur)
		await approach_tw.finished
		player.call("clear_cutscene_animation")
		if player_anim != null:
			player_anim.flip_h = false

	# Hold quiet eye contact before speaking.
	await get_tree().create_timer(0.85).timeout

	if laura_anim != null:
		laura_anim.play(&"talk")
	if camera != null:
		Director.start_camera_tween(camera, Vector2(laura_pos.x - 20.0, 228.0), Vector2(1.78, 1.78), 1.4)
	await DialogueManager.play_and_wait("stage2_laura_after_1")

	if laura_anim != null:
		laura_anim.play(&"idle")
	if laura_actor != null:
		var step_tw: Tween = laura_actor.create_tween()
		step_tw.tween_property(laura_actor, "position:x", laura_pos.x - 10.0, 0.9).set_trans(Tween.TRANS_SINE)
	if camera != null:
		Director.start_camera_tween(camera, Vector2((meet_pos.x + laura_pos.x - 10.0) * 0.5, 228.0), Vector2(1.70, 1.70), 1.2)

	# Quiet breathing beat between the two dialogue parts.
	await get_tree().create_timer(1.25).timeout

	if laura_anim != null:
		laura_anim.play(&"talk")
	await DialogueManager.play_and_wait("stage2_laura_after_2")
	if laura_anim != null:
		laura_anim.play(&"idle")

	QuestManager.notify_object_interacted("laura_s2")
	GameState.set_flag("stage2_laura_saved", true)
	GameState.add_money(40000, "stage2_rescue")
	if GameState.has_item("perban_tangan", 1):
		GameState.remove_item("perban_tangan", 1)

	# Lingering romantic pull-back under the warm streetlamp before rewinding back to the present.
	if camera != null:
		await Director.focus_camera(camera, Vector2((meet_pos.x + laura_pos.x) * 0.5, 220.0), Vector2(1.42, 1.42), 1.8)
	await get_tree().create_timer(0.9).timeout

	_motes_active = false
	Director.busy = false
	await Director.change_room_time_travel(
		"res://node_2d.tscn",
		"BedWakeSpawn",
		false,
		func() -> void:
			GameState.set_flag("stage2_phase", 5)
			GameState.set_flag("stage2_in_past", false)
	)

func _tween_cinematic_bars(target_height: float, duration: float) -> void:
	if top_bar != null:
		var t_top: Tween = top_bar.create_tween()
		t_top.tween_property(top_bar, "offset_bottom", target_height, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if bottom_bar != null:
		var t_bot: Tween = bottom_bar.create_tween()
		t_bot.tween_property(bottom_bar, "offset_top", -target_height, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _start_warm_motes() -> void:
	if warm_motes == null:
		return
	warm_motes.modulate.a = 0.0
	warm_motes.show()
	_motes_active = true
	var tw: Tween = warm_motes.create_tween()
	tw.tween_property(warm_motes, "modulate:a", 1.0, 1.4).set_trans(Tween.TRANS_SINE)

func _animate_warm_motes(delta: float) -> void:
	if warm_motes == null:
		return
	for child: Node in warm_motes.get_children():
		var mote: Polygon2D = child as Polygon2D
		if mote == null:
			continue
		mote.position.y -= 9.0 * delta
		mote.position.x += sin(Time.get_ticks_msec() * 0.002 + mote.position.y * 0.08) * 5.0 * delta
		if mote.position.y < 176.0:
			mote.position.y = 286.0

func _count_alive_regular_thugs() -> int:
	var alive: int = 0
	for thug: EnemyThug in _regular_thugs:
		if thug != null and not thug.is_defeated():
			alive += 1
	return alive

func _update_status_label() -> void:
	if status_label == null:
		return
	var hint: String = GameState.translate_key("UI_STAGE2_COMBAT_HINT", "[Space] Serang | [R] Dash (Hindar)")
	var extras: Array[String] = []
	if player != null and player.max_hp > 1:
		extras.append("HP: %d/%d" % [int(player.call("get_hp")), player.max_hp])
	var coin_cnt: int = GameState.get_item_count("koin_pancing")
	if coin_cnt > 0:
		extras.append("[C] Koin x%d" % coin_cnt)
	if boss_preman != null and not boss_preman.is_defeated() and _boss_cue_played:
		var boss_fmt: String = GameState.translate_key("UI_BOSS_HP", "Ketua Preman: %d/%d")
		extras.append(boss_fmt % [boss_preman.get_hp(), boss_preman.max_hp])
	status_label.text = "%s  •  %s" % [hint, " | ".join(extras)] if not extras.is_empty() else hint

func toss_distraction_coin() -> bool:
	if _phase != 4 or _resolving_sequence or player == null or GameState == null:
		return false
	if not GameState.remove_item("koin_pancing", 1):
		return false
	if QuestManager != null:
		QuestManager.notify_control_used("ctrl_coin")
	var facing: Vector2 = Vector2.RIGHT
	if player.has_method("get_facing_direction"):
		facing = player.call("get_facing_direction")
	if absf(facing.x) < 0.1:
		facing = Vector2.RIGHT if (player_anim == null or not player_anim.flip_h) else Vector2.LEFT
	var target_x: float = clampf(player.global_position.x + signf(facing.x) * 110.0, 60.0, 1860.0)
	var target_y: float = clampf(player.global_position.y, 260.0, 294.0)
	var coin_pos: Vector2 = Vector2(target_x, target_y)

	_spawn_coin_visual(player.global_position + Vector2(0.0, -16.0), coin_pos)
	if enemies_root != null:
		for child: Node in enemies_root.get_children():
			var thug: EnemyThug = child as EnemyThug
			if thug != null and not thug.is_defeated() and thug.global_position.distance_to(coin_pos) <= 280.0:
				thug.distract_to(coin_pos, 4.5)
	_update_status_label()
	return true

func _spawn_coin_visual(from_pos: Vector2, to_pos: Vector2) -> void:
	var coin: Polygon2D = Polygon2D.new()
	coin.color = Color(1.0, 0.86, 0.22, 1.0)
	coin.polygon = PackedVector2Array([Vector2(-3, -3), Vector2(3, -3), Vector2(3, 3), Vector2(-3, 3)])
	coin.global_position = from_pos
	coin.z_index = 6
	add_child(coin)
	var tw: Tween = coin.create_tween()
	tw.tween_property(coin, "global_position", to_pos, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(coin, "modulate:a", 0.0, 0.45).set_delay(0.25)
	tw.tween_callback(coin.queue_free)
