# ParkScene: Stage 1 park scene featuring an empty-park cinematic butterfly zoom cutscene and return portal to street.
extends StageArea

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var player_anim: AnimatedSprite2D = $CharacterBody2D/AnimatedSprite2D
@onready var sit_sprite: AnimatedSprite2D = get_node_or_null("CharacterBody2D/SitSprite") as AnimatedSprite2D
@onready var newspaper_prop: Sprite2D = get_node_or_null("CharacterBody2D/SitSprite/NewspaperProp") as Sprite2D
@onready var camera: Camera2D = get_node_or_null("CharacterBody2D/Camera2D") as Camera2D
@onready var bench_spot: Marker2D = get_node_or_null("BenchSpot") as Marker2D
@onready var butterfly: AnimatedSprite2D = get_node_or_null("AngelButterfly") as AnimatedSprite2D
@onready var korban_actor: Node2D = get_node_or_null("KorbanActor") as Node2D
@onready var korban_anim: AnimatedSprite2D = get_node_or_null("KorbanActor/AnimatedSprite2D") as AnimatedSprite2D
@onready var copet_actor: Node2D = get_node_or_null("CopetActor") as Node2D
@onready var copet_anim: AnimatedSprite2D = get_node_or_null("CopetActor/AnimatedSprite2D") as AnimatedSprite2D
@onready var catch_area: Area2D = get_node_or_null("CopetActor/CatchArea") as Area2D
@onready var copet_marker: Label = get_node_or_null("CopetActor/MarkerLabel") as Label
@onready var street_portal: EdgePortal = get_node_or_null("StreetPortal") as EdgePortal
@onready var passing_npcs: Node2D = get_node_or_null("PassingNPCs") as Node2D
@onready var quest_hud: CanvasLayer = get_node_or_null("QuestHUD") as CanvasLayer
@onready var portal_marker: Label = get_node_or_null("StreetPortal/MarkerLabel") as Label

var _bfly_bob_tween: Tween = null
var _chase_mode: int = 0
var _chase_elapsed: float = 0.0
var _copet_dir: float = 1.0
var _run_unlocked_prompt_shown: bool = false
var _chase_resolving: bool = false

func _ready() -> void:
	if butterfly != null:
		butterfly.hide()
	if sit_sprite != null:
		sit_sprite.hide()
	if newspaper_prop != null:
		newspaper_prop.hide()
	if korban_actor != null:
		korban_actor.hide()
	if copet_actor != null:
		copet_actor.hide()
	if copet_marker != null:
		copet_marker.hide()

	if catch_area != null and not catch_area.body_entered.is_connected(_on_catch_area_body_entered):
		catch_area.body_entered.connect(_on_catch_area_body_entered)
	if street_portal != null:
		street_portal.block_handler = _should_block_street_portal

	var is_stage1: bool = GameState.is_stage_1_active()
	var s1_phase: int = GameState.get_stage_1_phase() if is_stage1 else 0
	var s1_payday_scene: bool = is_stage1 and s1_phase == 1 and not bool(GameState.get_flag("stage1_park_intro_done", false))
	var s1_chase1_scene: bool = is_stage1 and s1_phase == 3
	var s1_chase2_scene: bool = is_stage1 and s1_phase == 5

	var should_play_butterfly_scene: bool = (
		not is_stage1
		and bool(GameState.get_flag("office_rejected_done", false))
		and not bool(GameState.get_flag("park_cutscene_done", false))
	)
	if (should_play_butterfly_scene or s1_payday_scene or s1_chase1_scene or s1_chase2_scene) and passing_npcs != null:
		passing_npcs.hide()
		passing_npcs.process_mode = Node.PROCESS_MODE_DISABLED

	_prepare_stage1_before_fade(s1_payday_scene, s1_chase1_scene, s1_chase2_scene)

	await super._ready()

	if not is_stage1 and QuestManager.is_quest_active("prolog_5_ke_taman"):
		QuestManager.notify_location_reached("taman")

	if s1_payday_scene:
		await _play_stage1_park_payday_cutscene()
	elif s1_chase1_scene:
		await _play_stage1_park_chase1_intro()
	elif s1_chase2_scene:
		await _play_stage1_park_chase2_intro()
	elif should_play_butterfly_scene:
		await _play_park_butterfly_cutscene()

	_refresh_portal_marker()

func _process(delta: float) -> void:
	if _chase_mode == 0 or _chase_resolving:
		return
	if GameState.is_input_locked():
		return

	if player != null:
		player.global_position.x = clampf(player.global_position.x, 38.0, 604.0)

	if _chase_mode == 1:
		_chase_elapsed += delta
		if copet_actor != null:
			copet_actor.position.x += 205.0 * delta
			if copet_anim != null:
				copet_anim.flip_h = false
				if copet_anim.animation != &"run" or not copet_anim.is_playing():
					copet_anim.play("run")
			if copet_actor.position.x >= 596.0 or _chase_elapsed >= 2.6:
				_resolve_chase1_fail()
	elif _chase_mode == 2:
		_chase_elapsed += delta
		if not _run_unlocked_prompt_shown:
			if copet_actor != null:
				copet_actor.position.x += 170.0 * delta
				if copet_actor.position.x >= 584.0:
					_copet_dir = -1.0
				if copet_anim != null:
					copet_anim.flip_h = _copet_dir < 0.0
					if copet_anim.animation != &"run" or not copet_anim.is_playing():
						copet_anim.play("run")
			if _chase_elapsed >= 0.9:
				_trigger_run_unlock_beat()
			return

		if copet_actor != null:
			copet_actor.position.x += 148.0 * _copet_dir * delta
			if copet_actor.position.x >= 586.0:
				copet_actor.position.x = 586.0
				_copet_dir = -1.0
			elif copet_actor.position.x <= 92.0:
				copet_actor.position.x = 92.0
				_copet_dir = 1.0
			if copet_anim != null:
				copet_anim.flip_h = _copet_dir < 0.0
				if copet_anim.animation != &"run" or not copet_anim.is_playing():
					copet_anim.play("run")
			if player != null and player.global_position.distance_to(copet_actor.global_position) <= 28.0:
				_resolve_chase2_caught()

func _play_park_butterfly_cutscene() -> void:
	Director.busy = true
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(314.0, 287.0)

	if camera != null and player != null:
		camera.top_level = true
		camera.global_position = player.global_position

	# Walk MC slowly over to the middle park bench with full walk animation.
	if player != null and player_anim != null:
		player.call("set_cutscene_animation", &"walk", false)
		var approach_pos: Vector2 = Vector2(bench_pos.x, bench_pos.y)
		var walk_tw: Tween = create_tween().set_parallel()
		walk_tw.tween_property(player, "global_position", approach_pos, 2.2).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			walk_tw.tween_property(camera, "global_position", Vector2(bench_pos.x + 12.0, 252.0), 2.2).set_trans(Tween.TRANS_SINE)
			walk_tw.tween_property(camera, "zoom", Vector2(1.35, 1.35), 2.2).set_trans(Tween.TRANS_SINE)
		await walk_tw.finished
		player.call("clear_cutscene_animation")

		player.global_position = bench_pos
		if sit_sprite != null:
			player_anim.hide()
			sit_sprite.flip_h = false
			sit_sprite.show()
			sit_sprite.play("sit")

	await _play_dialogue("prolog_park_monologue")

	# Hide HUD & keep dialogue closed while zooming in on the slow-descending white butterfly.
	if quest_hud != null:
		quest_hud.visible = false

	if butterfly != null:
		var bfly_start: Vector2 = Vector2(468.0, 112.0)
		var bfly_mid: Vector2 = Vector2(414.0, 156.0)
		var bfly_end: Vector2 = Vector2(364.0, 206.0)
		butterfly.position = bfly_start
		butterfly.modulate = Color(1.0, 1.0, 1.0, 0.0)
		butterfly.show()
		butterfly.play("fly")

		# Zoom camera directly onto the butterfly as it materializes.
		if camera != null:
			var cam_focus_tw: Tween = create_tween().set_parallel()
			cam_focus_tw.tween_property(camera, "global_position", bfly_start, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			cam_focus_tw.tween_property(camera, "zoom", Vector2(2.2, 2.2), 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			cam_focus_tw.tween_property(butterfly, "modulate:a", 1.0, 1.15).set_trans(Tween.TRANS_SINE)
			await cam_focus_tw.finished
		else:
			butterfly.modulate.a = 1.0

		# Butterfly glides slowly down toward MC while camera tracks it smoothly.
		var glide_1: Tween = create_tween().set_parallel()
		glide_1.tween_property(butterfly, "position", bfly_mid, 1.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if camera != null:
			glide_1.tween_property(camera, "global_position", bfly_mid, 1.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await glide_1.finished

		var glide_2: Tween = create_tween().set_parallel()
		glide_2.tween_property(butterfly, "position", bfly_end, 1.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if camera != null:
			# Offset camera slightly below MC + butterfly so both sit cleanly above the bottom dialogue box.
			glide_2.tween_property(camera, "global_position", Vector2(338.0, 240.0), 1.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			glide_2.tween_property(camera, "zoom", Vector2(1.8, 1.8), 1.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await glide_2.finished

		_bfly_bob_tween = butterfly.create_tween().set_loops()
		_bfly_bob_tween.tween_property(butterfly, "position:y", 200.0, 1.25).set_trans(Tween.TRANS_SINE)
		_bfly_bob_tween.tween_property(butterfly, "position:y", 210.0, 1.25).set_trans(Tween.TRANS_SINE)

	await _play_dialogue("prolog_park_butterfly")

	if _bfly_bob_tween != null and _bfly_bob_tween.is_valid():
		_bfly_bob_tween.kill()
	if butterfly != null:
		var exit_tw: Tween = create_tween().set_parallel()
		exit_tw.tween_property(butterfly, "position", Vector2(410.0, 104.0), 2.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		exit_tw.tween_property(butterfly, "modulate", Color(0.65, 0.92, 1.0, 0.0), 2.1)
		await exit_tw.finished
		butterfly.hide()

	# Stand back up from the bench and smoothly reset camera zoom.
	if player != null and player_anim != null:
		if sit_sprite != null:
			sit_sprite.hide()
		player.global_position = Vector2(bench_pos.x, 280.0)
		player_anim.show()
		player_anim.play("idle")

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.75)

	if quest_hud != null:
		quest_hud.visible = true

	GameState.set_flag("park_cutscene_done", true)
	if QuestManager.get_quest_status("prolog_6_pulang_kos") == QuestProgress.Status.NOT_STARTED:
		QuestManager.start_quest_by_id("prolog_6_pulang_kos")

	Director.busy = false
	_refresh_portal_marker()

func _refresh_portal_marker() -> void:
	if portal_marker == null:
		return
	portal_marker.visible = (
		QuestManager.is_quest_active("prolog_6_pulang_kos")
		or QuestManager.is_quest_active("stage1_1_pulang_kos")
	)

func _should_block_street_portal(_body: Node2D) -> bool:
	return _chase_mode > 0 or _chase_resolving

func _prepare_stage1_before_fade(payday_scene: bool, chase1_scene: bool, chase2_scene: bool) -> void:
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(314.0, 287.0)
	if payday_scene or chase1_scene:
		if quest_hud != null:
			quest_hud.visible = false
		if player != null:
			player.global_position = bench_pos
		if player_anim != null:
			player_anim.hide()
		if sit_sprite != null:
			sit_sprite.flip_h = false
			sit_sprite.show()
			sit_sprite.play("sit")
		if newspaper_prop != null:
			newspaper_prop.visible = chase1_scene
		if camera != null:
			var start_zoom: Vector2 = Vector2(1.72, 1.72) if chase1_scene else Vector2(1.45, 1.45)
			Director.snap_camera_focus(camera, Vector2(bench_pos.x, 224.0), start_zoom)
	elif chase2_scene:
		if quest_hud != null:
			quest_hud.visible = false
		if player != null:
			player.global_position = Vector2(bench_pos.x, 280.0)
		if player_anim != null:
			player_anim.flip_h = false
			player_anim.show()
			player_anim.play("idle")
		if korban_actor != null:
			korban_actor.position = Vector2(438.0, 282.0)
			korban_actor.show()
			if korban_anim != null:
				korban_anim.flip_h = true
				korban_anim.play("walk")
		if copet_actor != null:
			copet_actor.position = Vector2(472.0, 276.0)
			copet_actor.show()
			if copet_anim != null:
				copet_anim.flip_h = true
				copet_anim.play("walk")
		if camera != null:
			Director.snap_camera_focus(camera, Vector2(390.0, 220.0), Vector2(1.45, 1.45))

func _play_stage1_park_payday_cutscene() -> void:
	Director.busy = true
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(314.0, 287.0)

	await _play_dialogue("stage1_park_payday")

	DialogueManager.close_dialogue()
	if camera != null:
		await Director.focus_camera(camera, Vector2(336.0, 224.0), Vector2(1.68, 1.68), 0.65)

	if copet_actor != null:
		copet_actor.position = Vector2(548.0, 266.0)
		copet_actor.modulate.a = 1.0
		copet_actor.show()
		if copet_anim != null:
			copet_anim.flip_h = true
			copet_anim.play("walk")

		var sneak_in: Tween = create_tween()
		sneak_in.tween_property(copet_actor, "position:x", bench_pos.x + 12.0, 2.0).set_trans(Tween.TRANS_LINEAR)
		await sneak_in.finished

		if copet_anim != null:
			copet_anim.play("idle")
		await get_tree().create_timer(0.3).timeout

		# Pickpocket silently lifts the salary envelope as he brushes past behind the bench.
		var gaji_count: int = GameState.get_item_count("uang_gaji")
		if gaji_count > 0:
			GameState.remove_item("uang_gaji", gaji_count)

		if copet_anim != null:
			copet_anim.play("walk")
		var sneak_out: Tween = create_tween().set_parallel()
		sneak_out.tween_property(copet_actor, "position:x", 90.0, 1.85).set_trans(Tween.TRANS_LINEAR)
		sneak_out.tween_property(copet_actor, "modulate:a", 0.0, 0.45).set_delay(1.4)
		await sneak_out.finished
		copet_actor.hide()

	if camera != null:
		await Director.focus_camera(camera, Vector2(bench_pos.x, 228.0), Vector2(1.55, 1.55), 0.5)

	await _play_dialogue("stage1_park_weird_feeling")

	if sit_sprite != null:
		sit_sprite.hide()
	if player != null and player_anim != null:
		player.global_position = Vector2(bench_pos.x, 280.0)
		player_anim.show()
		player_anim.play("idle")

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.75)
	if quest_hud != null:
		quest_hud.visible = true

	GameState.set_flag("stage1_park_intro_done", true)
	if QuestManager.get_quest_status("stage1_1_pulang_kos") == QuestProgress.Status.NOT_STARTED:
		QuestManager.start_quest_by_id("stage1_1_pulang_kos")

	Director.busy = false

func _play_stage1_park_chase1_intro() -> void:
	Director.busy = true
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(314.0, 287.0)

	await _play_dialogue("stage1_park_disguise_intro")

	if camera != null:
		await Director.focus_camera(camera, Vector2(398.0, 220.0), Vector2(1.46, 1.46), 0.65)

	if korban_actor != null and copet_actor != null:
		korban_actor.position = Vector2(560.0, 282.0)
		korban_actor.show()
		if korban_anim != null:
			korban_anim.flip_h = true
			korban_anim.play("walk")

		copet_actor.position = Vector2(604.0, 274.0)
		copet_actor.modulate.a = 1.0
		copet_actor.show()
		if copet_anim != null:
			copet_anim.flip_h = true
			copet_anim.play("walk")

		var walk_tw: Tween = create_tween().set_parallel()
		walk_tw.tween_property(korban_actor, "position:x", 436.0, 1.45).set_trans(Tween.TRANS_LINEAR)
		walk_tw.tween_property(copet_actor, "position:x", 458.0, 1.55).set_trans(Tween.TRANS_LINEAR)
		await walk_tw.finished

		if korban_anim != null:
			korban_anim.play("idle")
		if copet_anim != null:
			copet_anim.play("idle")
		await get_tree().create_timer(0.22).timeout

		# Copet snatches the stranger's wallet and bolts right while victim turns in shock.
		if korban_anim != null:
			korban_anim.flip_h = false
		if copet_anim != null:
			copet_anim.flip_h = false
			copet_anim.play("run")
		var dart_tw: Tween = create_tween()
		dart_tw.tween_property(copet_actor, "position:x", 502.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await dart_tw.finished
		if copet_anim != null:
			copet_anim.play("idle")

	await _play_dialogue("stage1_park_copet_other")

	if newspaper_prop != null:
		newspaper_prop.hide()
	if sit_sprite != null:
		sit_sprite.hide()
	if player != null and player_anim != null:
		player.global_position = Vector2(bench_pos.x, 280.0)
		player_anim.flip_h = false
		player_anim.show()
		player_anim.play("idle")

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.55)
	if quest_hud != null:
		quest_hud.visible = true

	if QuestManager.get_quest_status("stage1_3_kejar_copet_1") == QuestProgress.Status.NOT_STARTED:
		QuestManager.start_quest_by_id("stage1_3_kejar_copet_1")

	_chase_elapsed = 0.0
	_chase_resolving = false
	_chase_mode = 1
	Director.busy = false

func _resolve_chase1_fail() -> void:
	if _chase_resolving:
		return
	_chase_resolving = true
	_chase_mode = 0
	Director.busy = true
	if copet_actor != null:
		copet_actor.hide()
	if quest_hud != null:
		quest_hud.visible = false
	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2(player.global_position.x, 224.0), Vector2(1.68, 1.68), 0.5)

	await _play_dialogue("stage1_park_chase_1_fail")
	QuestManager.dismiss_quest("stage1_3_kejar_copet_1")

	# Returning to the future happens automatically after the failed chase—no snap needed.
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

func _play_stage1_park_chase2_intro() -> void:
	Director.busy = true
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(314.0, 287.0)
	if player != null:
		player.global_position = Vector2(bench_pos.x, 280.0)
	if copet_actor != null and copet_anim != null:
		copet_anim.flip_h = false
		copet_anim.play("run")
		var dart_tw: Tween = create_tween()
		dart_tw.tween_property(copet_actor, "position:x", 506.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await dart_tw.finished
		copet_anim.play("idle")
	if korban_anim != null:
		korban_anim.flip_h = false
		korban_anim.play("idle")

	await _play_dialogue("stage1_park_chase_2_start")

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.45)
	if quest_hud != null:
		quest_hud.visible = true

	_chase_elapsed = 0.0
	_copet_dir = 1.0
	_run_unlocked_prompt_shown = false
	_chase_resolving = false
	_chase_mode = 2
	Director.busy = false

func _trigger_run_unlock_beat() -> void:
	if _run_unlocked_prompt_shown or _chase_resolving:
		return
	_run_unlocked_prompt_shown = true
	Director.busy = true
	if copet_anim != null:
		copet_anim.play("idle")
	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2(player.global_position.x, 226.0), Vector2(1.55, 1.55), 0.4)

	await _play_dialogue("stage1_park_unlock_run")
	GameState.unlock_skill("run")
	GameState.set_flag("run_unlocked", true)
	if QuestManager.get_quest_status("stage1_5_kejar_copet_2") == QuestProgress.Status.NOT_STARTED:
		QuestManager.start_quest_by_id("stage1_5_kejar_copet_2")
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

	await _play_dialogue("stage1_park_caught")
	GameState.add_item("dompet_korban", 1)

	if copet_actor != null and copet_anim != null:
		copet_anim.flip_h = false
		copet_anim.play("run")
		var flee_tw: Tween = create_tween().set_parallel()
		flee_tw.tween_property(copet_actor, "position:x", 660.0, 0.95).set_trans(Tween.TRANS_LINEAR)
		flee_tw.tween_property(copet_actor, "modulate:a", 0.0, 0.35).set_delay(0.6)
		await flee_tw.finished
		copet_actor.hide()

	if korban_actor != null and player != null:
		var meet_offset: float = -38.0 if player.global_position.x > 160.0 else 38.0
		var meet_x: float = clampf(player.global_position.x + meet_offset, 72.0, 568.0)
		korban_actor.position.x = clampf(meet_x - 160.0 if meet_offset < 0.0 else meet_x + 160.0, 48.0, 600.0)
		korban_actor.show()
		if korban_anim != null:
			korban_anim.flip_h = korban_actor.position.x > meet_x
			korban_anim.play("run")
		var k_tw: Tween = create_tween()
		k_tw.tween_property(korban_actor, "position:x", meet_x, 0.85).set_trans(Tween.TRANS_SINE)
		if camera != null:
			Director.start_camera_tween(camera, Vector2((player.global_position.x + meet_x) * 0.5, 224.0), Vector2(1.62, 1.62), 0.85)
		await k_tw.finished
		if korban_anim != null:
			korban_anim.flip_h = korban_actor.position.x > player.global_position.x
			korban_anim.play("idle")
		if player_anim != null:
			player_anim.flip_h = korban_actor.position.x < player.global_position.x

	await _play_dialogue("stage1_park_reward")
	var dompet_count: int = GameState.get_item_count("dompet_korban")
	if dompet_count > 0:
		GameState.remove_item("dompet_korban", dompet_count)
	if not GameState.has_item("uang_gaji", 1):
		GameState.add_item("uang_gaji", 1)
	if not GameState.has_item("uang_upah", 1):
		GameState.add_item("uang_upah", 1)

	# Returning to the future triggers automatically after catching the pickpocket—no snap needed.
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

func _play_dialogue(dialogue_id: String) -> void:
	if dialogue_id.is_empty() or not DialogueManager.has_dialogue(dialogue_id):
		return
	if DialogueManager.start_dialogue(dialogue_id):
		while DialogueManager.is_dialogue_open():
			await DialogueManager.dialogue_finished
