# ParkScene: Stage 1 park scene featuring an empty-park cinematic butterfly zoom cutscene and return portal to street.
extends StageArea

@onready var background: Sprite2D = $Background
@onready var time_modulate: CanvasModulate = get_node_or_null("TimeModulate") as CanvasModulate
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
@onready var copet_marker: Label = get_node_or_null("CopetActor/MarkerLabel") as Label
@onready var laura_actor: Node2D = get_node_or_null("LauraActor") as Node2D
@onready var laura_anim: AnimatedSprite2D = get_node_or_null("LauraActor/AnimatedSprite2D") as AnimatedSprite2D
@onready var street_portal: EdgePortal = get_node_or_null("StreetPortal") as EdgePortal
@onready var passing_npcs: Node2D = get_node_or_null("PassingNPCs") as Node2D
@onready var quest_hud: CanvasLayer = get_node_or_null("QuestHUD") as CanvasLayer
@onready var portal_marker: Label = get_node_or_null("StreetPortal/MarkerLabel") as Label

const FORMAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_extra_frames.tres")
const CASUAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_casual_extra_frames.tres")

var _bfly_bob_tween: Tween = null

func _ready() -> void:
	_sync_sit_outfit()
	if not GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.connect(_on_outfit_changed)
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
	if laura_actor != null:
		laura_actor.hide()

	var is_stage1: bool = GameState.is_stage_1_active()
	var is_stage2: bool = GameState.is_stage_2_active()
	var is_stage3: bool = GameState.is_stage_3_active()
	var is_stage4: bool = GameState.is_stage_4_active()
	var is_stage5: bool = GameState.is_stage_5_active()
	var s1_phase: int = GameState.get_stage_1_phase() if is_stage1 else 0
	var s4_phase: int = GameState.get_stage_4_phase() if is_stage4 else 0
	var s1_payday_scene: bool = is_stage1 and s1_phase == 1 and not bool(GameState.get_flag("stage1_park_intro_done", false))
	var s1_chase1_scene: bool = is_stage1 and s1_phase == 3
	var s1_chase2_scene: bool = is_stage1 and s1_phase == 5
	var s4_meet_laura: bool = is_stage4 and s4_phase == 1

	var should_play_butterfly_scene: bool = (
		not is_stage1
		and not is_stage2
		and not is_stage3
		and not is_stage4
		and not is_stage5
		and bool(GameState.get_flag("office_rejected_done", false))
		and not bool(GameState.get_flag("park_cutscene_done", false))
	)
	if (should_play_butterfly_scene or s1_payday_scene or s1_chase1_scene or s1_chase2_scene or s4_meet_laura) and passing_npcs != null:
		passing_npcs.hide()
		passing_npcs.process_mode = Node.PROCESS_MODE_DISABLED

	_prepare_stage1_before_fade(s1_payday_scene, s1_chase1_scene, s1_chase2_scene)
	if s4_meet_laura:
		_prepare_stage4_before_fade()

	await super._ready()

	if not is_stage1 and not is_stage2 and not is_stage3 and not is_stage4 and not is_stage5 and QuestManager.is_quest_active("prolog_5_ke_taman"):
		QuestManager.notify_location_reached("taman")

	if s4_meet_laura:
		await _play_stage4_park_laura_cutscene()
	elif s1_payday_scene:
		await _play_stage1_park_payday_cutscene()
	elif s1_chase1_scene:
		await _play_stage1_park_chase1_intro()
	elif s1_chase2_scene:
		await _play_stage1_park_chase2_intro()
	elif should_play_butterfly_scene:
		await _play_park_butterfly_cutscene()

	_refresh_portal_marker()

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

	await DialogueManager.play_and_wait("prolog_park_monologue")

	# Hide HUD & keep dialogue closed while zooming in on the slow-descending white butterfly.
	_set_cutscene_hud_visible(false)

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

	await DialogueManager.play_and_wait("prolog_park_butterfly")

	if _bfly_bob_tween != null and _bfly_bob_tween.is_valid():
		_bfly_bob_tween.kill()
	if butterfly != null:
		var exit_tw: Tween = create_tween().set_parallel()
		exit_tw.tween_property(butterfly, "position", Vector2(410.0, 104.0), 2.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		exit_tw.tween_property(butterfly, "modulate", Color(0.65, 0.92, 1.0, 0.0), 2.1)
		await exit_tw.finished
		butterfly.hide()

	await DialogueManager.play_and_wait("prolog_park_butterfly_after")

	# Stand back up from the bench and smoothly reset camera zoom.
	if player != null and player_anim != null:
		if sit_sprite != null:
			sit_sprite.hide()
		player.global_position = Vector2(bench_pos.x, 280.0)
		player_anim.show()
		player_anim.play("idle")

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.75)

	_set_cutscene_hud_visible(true)

	GameState.set_flag("park_cutscene_done", true)
	QuestManager.start_quest_if_not_started("prolog_6_pulang_kos")

	Director.busy = false
	_refresh_portal_marker()

func _refresh_portal_marker() -> void:
	if portal_marker == null:
		return
	portal_marker.visible = (
		QuestManager.is_quest_active("prolog_6_pulang_kos")
		or QuestManager.is_quest_active("stage1_1_pulang_kos")
	)

func _prepare_stage1_before_fade(payday_scene: bool, chase1_scene: bool, chase2_scene: bool) -> void:
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(314.0, 287.0)
	if payday_scene or chase1_scene:
		_set_cutscene_hud_visible(false)
		if player != null:
			player.global_position = bench_pos
		if player_anim != null:
			player_anim.hide()
		if sit_sprite != null:
			sit_sprite.show()
			_set_actor_state(sit_sprite, &"sit", false)
		if newspaper_prop != null:
			newspaper_prop.visible = chase1_scene
		if camera != null:
			var start_zoom: Vector2 = Vector2(1.72, 1.72) if chase1_scene else Vector2(1.45, 1.45)
			Director.snap_camera_focus(camera, Vector2(bench_pos.x, 224.0), start_zoom)
	elif chase2_scene:
		_set_cutscene_hud_visible(false)
		if player != null:
			player.global_position = Vector2(bench_pos.x, 280.0)
		if player_anim != null:
			player_anim.show()
			_set_actor_state(player_anim, &"idle", false)
		if camera != null:
			Director.snap_camera_focus(camera, Vector2(390.0, 220.0), Vector2(1.45, 1.45))

func _play_stage1_park_payday_cutscene() -> void:
	Director.busy = true
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(314.0, 287.0)

	await DialogueManager.play_and_wait("stage1_park_payday")

	DialogueManager.close_dialogue()
	if camera != null:
		await Director.focus_camera(camera, Vector2(336.0, 224.0), Vector2(1.68, 1.68), 0.65)

	if copet_actor != null:
		copet_actor.position = Vector2(548.0, 266.0)
		copet_actor.modulate.a = 1.0
		copet_actor.show()
		_set_actor_state(copet_anim, &"walk", true)

		var sneak_in: Tween = create_tween()
		sneak_in.tween_property(copet_actor, "position:x", bench_pos.x + 12.0, 2.0).set_trans(Tween.TRANS_LINEAR)
		await sneak_in.finished

		_set_actor_state(copet_anim, &"idle", true)
		await get_tree().create_timer(0.3).timeout

		# Pickpocket silently lifts the salary envelope as he brushes past behind the bench.
		var gaji_count: int = GameState.get_item_count("uang_gaji")
		if gaji_count > 0:
			GameState.remove_item("uang_gaji", gaji_count)

		_set_actor_state(copet_anim, &"walk", true)
		var sneak_out: Tween = create_tween().set_parallel()
		sneak_out.tween_property(copet_actor, "position:x", 90.0, 1.85).set_trans(Tween.TRANS_LINEAR)
		sneak_out.tween_property(copet_actor, "modulate:a", 0.0, 0.45).set_delay(1.4)
		await sneak_out.finished
		copet_actor.hide()

	if camera != null:
		await Director.focus_camera(camera, Vector2(bench_pos.x, 228.0), Vector2(1.55, 1.55), 0.5)

	await DialogueManager.play_and_wait("stage1_park_weird_feeling")

	if sit_sprite != null:
		sit_sprite.hide()
	if player != null and player_anim != null:
		player.global_position = Vector2(bench_pos.x, 280.0)
		player_anim.show()
		player_anim.play("idle")

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.75)
	_set_cutscene_hud_visible(true)

	GameState.set_flag("stage1_park_intro_done", true)
	QuestManager.start_quest_if_not_started("stage1_1_pulang_kos")

	Director.busy = false

func _play_stage1_park_chase1_intro() -> void:
	Director.busy = true
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(314.0, 287.0)

	await _play_park_robbery_beat(1.8, 2.2, 1.45, "stage1_park_disguise_intro")
	await DialogueManager.play_and_wait("stage1_park_copet_other")

	if newspaper_prop != null:
		newspaper_prop.hide()
	if sit_sprite != null:
		sit_sprite.hide()
	if player != null and player_anim != null:
		player.global_position = Vector2(bench_pos.x, 280.0)
		player_anim.show()
		_set_actor_state(player_anim, &"run", true)
		var chase_exit: Tween = create_tween()
		chase_exit.tween_property(player, "global_position:x", maxf(68.0, bench_pos.x - 100.0), 0.45).set_trans(Tween.TRANS_LINEAR)
		await chase_exit.finished

	Director.busy = false
	Director.change_room("res://levels/stage_1/street_scene.tscn", "SpawnFromPark")

func _play_stage1_park_chase2_intro() -> void:
	Director.busy = true
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(314.0, 287.0)
	if player != null:
		player.global_position = Vector2(bench_pos.x, 280.0)

	await _play_park_robbery_beat(1.4, 1.8, 1.35, "")
	await DialogueManager.play_and_wait("stage1_park_chase_2_start")

	if player != null:
		_set_actor_state(player_anim, &"run", true)
		var chase_exit: Tween = create_tween()
		chase_exit.tween_property(player, "global_position:x", maxf(68.0, bench_pos.x - 100.0), 0.4).set_trans(Tween.TRANS_LINEAR)
		await chase_exit.finished

	Director.busy = false
	Director.change_room("res://levels/stage_1/street_scene.tscn", "SpawnFromPark")

func _play_park_robbery_beat(victim_dur: float, approach_dur: float, bolt_dur: float, pre_snatch_dialogue: String) -> void:
	if camera != null:
		await Director.focus_camera(camera, Vector2(404.0, 220.0), Vector2(1.44, 1.44), 0.55)

	# 1. Robbed NPC arrives first and pauses calmly.
	if korban_actor != null:
		korban_actor.position = Vector2(610.0, 282.0)
		korban_actor.show()
		_set_actor_state(korban_anim, &"walk", true)
		var k_tw: Tween = create_tween()
		k_tw.tween_property(korban_actor, "position:x", 446.0, victim_dur).set_trans(Tween.TRANS_LINEAR)
		await k_tw.finished
		_set_actor_state(korban_anim, &"idle", true)
		await get_tree().create_timer(0.4).timeout

	# 2. Robber enters from behind and approaches slowly.
	if copet_actor != null:
		copet_actor.position = Vector2(620.0, 274.0)
		copet_actor.modulate.a = 1.0
		copet_actor.show()
		if copet_anim != null:
			copet_anim.speed_scale = 0.75
		_set_actor_state(copet_anim, &"walk", true)
		var c_tw: Tween = create_tween()
		c_tw.tween_property(copet_actor, "position:x", 472.0, approach_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		await c_tw.finished
		if copet_anim != null:
			copet_anim.speed_scale = 1.0
		_set_actor_state(copet_anim, &"idle", true)

	if not pre_snatch_dialogue.is_empty():
		await DialogueManager.play_and_wait(pre_snatch_dialogue)

	# 3. Brief tense pause, wallet snatch with victim shock, then robber bolts left toward the street.
	await get_tree().create_timer(0.28).timeout
	if korban_anim != null:
		korban_anim.flip_h = false
	if korban_actor != null:
		Director.show_actor_emote(korban_actor, "!")
	if camera != null:
		Director.shake_camera(camera, 2.8, 0.2)

	if copet_actor != null:
		_set_actor_state(copet_anim, &"run", true)
		var bolt_tw: Tween = create_tween()
		bolt_tw.tween_property(copet_actor, "position:x", -24.0, bolt_dur).set_trans(Tween.TRANS_LINEAR)
		await bolt_tw.finished
		copet_actor.hide()

func _set_cutscene_hud_visible(hud_visible: bool) -> void:
	if quest_hud != null:
		quest_hud.visible = hud_visible

func _set_actor_state(anim: AnimatedSprite2D, anim_name: StringName, flip_h: bool) -> void:
	if anim == null:
		return
	anim.flip_h = flip_h
	anim.play(anim_name)

func _on_outfit_changed(_outfit_id: String) -> void:
	_sync_sit_outfit()

func _prepare_stage4_before_fade() -> void:
	_set_cutscene_hud_visible(false)
	if time_modulate != null:
		time_modulate.color = Color(1.0, 0.87, 0.75, 1.0)
	if player != null:
		var spawn_street: Marker2D = get_node_or_null("SpawnFromStreet") as Marker2D
		player.global_position = spawn_street.global_position if spawn_street != null else Vector2(76.0, 282.0)
	if player_anim != null:
		player_anim.show()
		_set_actor_state(player_anim, &"idle", false)
	if sit_sprite != null:
		sit_sprite.hide()

func _play_stage4_park_laura_cutscene() -> void:
	Director.busy = true
	QuestManager.start_quest_if_not_started("stage4_1_temui_laura")
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(314.0, 287.0)
	var mc_seat_pos: Vector2 = Vector2(bench_pos.x - 16.0, bench_pos.y)
	var laura_seat_pos: Vector2 = Vector2(bench_pos.x + 26.0, bench_pos.y)

	if camera != null and player != null:
		camera.top_level = true
		camera.global_position = player.global_position

	# 1. Raka walks smoothly to the left side of the middle park bench and sits down.
	if player != null and player_anim != null:
		player.call("set_cutscene_animation", &"walk", false)
		var walk_tw: Tween = create_tween().set_parallel()
		walk_tw.tween_property(player, "global_position", mc_seat_pos, 1.85).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			walk_tw.tween_property(camera, "global_position", Vector2(bench_pos.x + 4.0, 232.0), 1.85).set_trans(Tween.TRANS_SINE)
			walk_tw.tween_property(camera, "zoom", Vector2(1.38, 1.38), 1.85).set_trans(Tween.TRANS_SINE)
		await walk_tw.finished
		player.call("clear_cutscene_animation")

		player.global_position = mc_seat_pos
		if sit_sprite != null:
			player_anim.hide()
			sit_sprite.flip_h = false
			sit_sprite.show()
			sit_sprite.play(&"sit")

	if camera != null:
		await Director.focus_camera(camera, Vector2(bench_pos.x, 234.0), Vector2(1.45, 1.45), 0.45)
	await DialogueManager.play_and_wait("stage4_park_mc_sit")

	# 2. Laura enters from the right and greets Raka before sitting beside him.
	if laura_actor != null:
		laura_actor.position = Vector2(588.0, 282.0)
		laura_actor.modulate.a = 0.0
		laura_actor.show()
		_set_actor_state(laura_anim, &"walk", true)
		var laura_in: Tween = create_tween().set_parallel()
		laura_in.tween_property(laura_actor, "position:x", 384.0, 2.05).set_trans(Tween.TRANS_LINEAR)
		laura_in.tween_property(laura_actor, "modulate:a", 1.0, 0.35)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(336.0, 232.0), Vector2(1.42, 1.42), 1.5)
		await laura_in.finished
		_set_actor_state(laura_anim, &"talk", true)

	await DialogueManager.play_and_wait("stage4_park_laura_meet")

	# 3. Laura sits beside Raka with comfortable bench spacing, then camera tightens into medium two-shot.
	if laura_actor != null:
		_set_actor_state(laura_anim, &"walk", true)
		var laura_sit_tw: Tween = create_tween()
		laura_sit_tw.tween_property(laura_actor, "position", laura_seat_pos, 0.68).set_trans(Tween.TRANS_SINE)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(320.0, 234.0), Vector2(1.56, 1.56), 0.72)
		await laura_sit_tw.finished
		_set_actor_state(laura_anim, &"sit", true)

	await DialogueManager.play_and_wait("stage4_park_laura_talk")

	await get_tree().create_timer(0.65).timeout
	GameState.set_flag("stage4_park_done", true)
	QuestManager.notify_object_interacted("laura_taman")

	Director.busy = false
	await Director.play_timeskip_and_change_room(
		"TIMESKIP_NEXT_AFTERNOON",
		"res://node_2d.tscn",
		"BedWakeSpawn",
		func() -> void:
			GameState.start_stage_4(2)
	)

func _sync_sit_outfit() -> void:
	if sit_sprite == null:
		return
	var target: SpriteFrames = FORMAL_EXTRA_FRAMES if GameState.get_outfit() == "formal" else CASUAL_EXTRA_FRAMES
	if sit_sprite.sprite_frames != target:
		sit_sprite.sprite_frames = target
