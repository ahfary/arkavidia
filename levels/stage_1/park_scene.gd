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
const LAURA_FRAMES: SpriteFrames = preload("res://core/npc/laura_sprite_frames.tres")
const OFFICE_NPC_FRAMES: SpriteFrames = preload("res://core/npc/office_npc_frames.tres")
const FONT_REG: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")

var _bfly_bob_tween: Tween = null
var _patrol_board: Interactable = null
var _patrol_active: bool = false
var _patrol_timer: float = 0.0
var _patrol_dir: float = 1.0
var _patrol_banner: Label = null
var _free_roam_laura: Node2D = null
var _free_roam_rina: Node2D = null
var _park_cat: Interactable = null
var _cat_petted_visit: bool = false
var _is_locked_cutscene: bool = false

func _ready() -> void:
	_sync_sit_outfit()
	if not GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.connect(_on_outfit_changed)
	if not GameState.flag_changed.is_connected(_on_flag_changed):
		GameState.flag_changed.connect(_on_flag_changed)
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
	_ensure_patrol_board()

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
	_is_locked_cutscene = should_play_butterfly_scene or s1_payday_scene or s1_chase1_scene or s1_chase2_scene or s4_meet_laura

	_prepare_stage1_before_fade(s1_payday_scene, s1_chase1_scene, s1_chase2_scene)
	if s4_meet_laura:
		_prepare_stage4_before_fade()
	_ensure_free_roam_park_actors()
	_refresh_free_roam_park_actors(_is_locked_cutscene)
	_apply_free_roam_lighting()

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
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(326.0, 280.0)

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
		player.global_position = Vector2(bench_pos.x, 278.0)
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
		or QuestManager.is_quest_active("stage4_1b_pulang_tidur")
		or (GameState != null and GameState.is_stage_4_active() and GameState.get_stage_4_phase() == 0)
	)

func _prepare_stage1_before_fade(payday_scene: bool, chase1_scene: bool, chase2_scene: bool) -> void:
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(326.0, 280.0)
	if payday_scene or chase1_scene:
		Director.next_spawn = ""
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
		Director.next_spawn = ""
		_set_cutscene_hud_visible(false)
		if player != null:
			player.global_position = Vector2(bench_pos.x, 278.0)
		if player_anim != null:
			player_anim.show()
			_set_actor_state(player_anim, &"idle", false)
		if camera != null:
			Director.snap_camera_focus(camera, Vector2(390.0, 220.0), Vector2(1.45, 1.45))

func _play_stage1_park_payday_cutscene() -> void:
	Director.busy = true
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(326.0, 280.0)
	if player != null:
		player.global_position = bench_pos
	if player_anim != null:
		player_anim.hide()
	if sit_sprite != null:
		sit_sprite.flip_h = false
		sit_sprite.show()
		_set_actor_state(sit_sprite, &"sit", false)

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
		player.global_position = Vector2(bench_pos.x, 278.0)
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
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(326.0, 280.0)

	await _play_park_robbery_beat(1.8, 2.2, 1.45, "stage1_park_disguise_intro")
	await DialogueManager.play_and_wait("stage1_park_copet_other")

	if newspaper_prop != null:
		newspaper_prop.hide()
	if sit_sprite != null:
		sit_sprite.hide()
	if player != null and player_anim != null:
		player.global_position = Vector2(bench_pos.x, 278.0)
		player_anim.show()
		_set_actor_state(player_anim, &"run", true)
		var chase_exit: Tween = create_tween()
		chase_exit.tween_property(player, "global_position:x", maxf(68.0, bench_pos.x - 100.0), 0.45).set_trans(Tween.TRANS_LINEAR)
		await chase_exit.finished

	Director.busy = false
	Director.change_room("res://levels/stage_1/street_scene.tscn", "SpawnFromPark")

func _play_stage1_park_chase2_intro() -> void:
	Director.busy = true
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(326.0, 280.0)
	if player != null:
		player.global_position = Vector2(bench_pos.x, 278.0)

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
		korban_actor.position = Vector2(610.0, 279.0)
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
		player.global_position = spawn_street.global_position if spawn_street != null else Vector2(76.0, 279.0)
	if player_anim != null:
		player_anim.show()
		_set_actor_state(player_anim, &"idle", false)
	if sit_sprite != null:
		sit_sprite.hide()

func _play_stage4_park_laura_cutscene() -> void:
	Director.busy = true
	QuestManager.start_quest_if_not_started("stage4_1_temui_laura")
	var bench_pos: Vector2 = bench_spot.global_position if bench_spot != null else Vector2(326.0, 280.0)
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
		laura_actor.position = Vector2(588.0, 279.0)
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
	if GameState != null and GameState.laura_bond >= 1:
		await DialogueManager.play_and_wait("stage4_park_laura_bond_extra")

	# 3. Laura sits beside Raka with comfortable bench spacing, then camera tightens into medium two-shot.
	if laura_actor != null:
		_set_actor_state(laura_anim, &"walk", true)
		var laura_sit_tw: Tween = create_tween()
		laura_sit_tw.tween_property(laura_actor, "position", laura_seat_pos, 0.68).set_trans(Tween.TRANS_SINE)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(320.0, 234.0), Vector2(1.56, 1.56), 0.72)
		await laura_sit_tw.finished
		_set_actor_state(laura_anim, &"sit", true)
		if laura_anim != null:
			laura_anim.position.y = -58.5

	await DialogueManager.play_and_wait("stage4_park_laura_talk")

	# Laura stands and leaves for tomorrow's cafe date so the player can explore or walk home manually.
	if laura_actor != null:
		if laura_anim != null:
			laura_anim.position.y = -45.0
		_set_actor_state(laura_anim, &"walk", false)
		var laura_out: Tween = create_tween().set_parallel()
		laura_out.tween_property(laura_actor, "position:x", 620.0, 1.35).set_trans(Tween.TRANS_LINEAR)
		laura_out.tween_property(laura_actor, "modulate:a", 0.0, 0.45).set_delay(0.9)
		await laura_out.finished
		laura_actor.hide()
		laura_actor.modulate.a = 1.0

	if sit_sprite != null:
		sit_sprite.hide()
	if player != null and player_anim != null:
		player.global_position = Vector2(bench_pos.x, 278.0)
		player_anim.show()
		player_anim.play(&"idle")
	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.7)

	GameState.set_flag("stage4_park_done", true)
	GameState.set_flag("stage4_phase", 0)
	QuestManager.notify_object_interacted("laura_taman")
	QuestManager.start_quest_if_not_started("stage4_1b_pulang_tidur")

	_is_locked_cutscene = false
	_refresh_free_roam_park_actors(false)
	_refresh_portal_marker()
	_set_cutscene_hud_visible(true)
	Director.busy = false

func _sync_sit_outfit() -> void:
	if sit_sprite == null:
		return
	var target: SpriteFrames = FORMAL_EXTRA_FRAMES if GameState.get_outfit() == "formal" else CASUAL_EXTRA_FRAMES
	if sit_sprite.sprite_frames != target:
		sit_sprite.sprite_frames = target

func _process(delta: float) -> void:
	if not _patrol_active or GameState.is_input_locked():
		return
	var w_delta: float = TimeManager.get_world_delta(delta) if TimeManager != null else delta
	_patrol_timer = maxf(0.0, _patrol_timer - w_delta)
	if copet_actor != null:
		var spd: float = 86.0
		if player != null and player.global_position.distance_to(copet_actor.global_position) <= 85.0:
			spd = 120.0
			if copet_marker != null:
				copet_marker.text = "!"
		copet_actor.position.x += spd * _patrol_dir * w_delta
		if copet_actor.position.x <= 92.0:
			copet_actor.position.x = 92.0
			_patrol_dir = 1.0
		elif copet_actor.position.x >= 540.0:
			copet_actor.position.x = 540.0
			_patrol_dir = -1.0
		if copet_anim != null:
			copet_anim.flip_h = _patrol_dir < 0.0
			if copet_anim.animation != &"run" or not copet_anim.is_playing():
				copet_anim.play(&"run")
	if _patrol_banner != null:
		_patrol_banner.text = "Patroli Taman (%.1fs): Tangkap pencopet di belakang bangku!" % _patrol_timer
	if player != null and copet_actor != null and player.global_position.distance_to(copet_actor.global_position) <= 34.0:
		attempt_catch_patrol_suspect()
		return
	if _patrol_timer <= 0.0:
		_end_park_patrol("Pencopet kabur! Coba patroli lagi.")

func _ensure_patrol_board() -> void:
	if _patrol_board != null:
		return
	_patrol_board = Interactable.new()
	_patrol_board.name = "PatrolBoard"
	_patrol_board.position = Vector2(112.0, 276.0)
	_patrol_board.interactable_id = "patroli_taman"
	_patrol_board.display_name_key = "Papan Patroli Taman"
	_patrol_board.prompt_action_key = "Cari Copet (+Rp 35k)"
	_patrol_board.prompt_offset = Vector2(0.0, -48.0)

	var col: CollisionShape2D = CollisionShape2D.new()
	var cs: CircleShape2D = CircleShape2D.new()
	cs.radius = 28.0
	col.shape = cs
	_patrol_board.add_child(col)

	var post: Polygon2D = Polygon2D.new()
	post.color = Color(0.45, 0.28, 0.14, 1.0)
	post.polygon = PackedVector2Array([-2, 0, 2, 0, 2, -20, -2, -20])
	_patrol_board.add_child(post)
	var board: Polygon2D = Polygon2D.new()
	board.color = Color(0.88, 0.78, 0.56, 1.0)
	board.position = Vector2(0.0, -24.0)
	board.polygon = PackedVector2Array([-9, -6, 9, -6, 9, 6, -9, 6])
	_patrol_board.add_child(board)

	add_child(_patrol_board)
	_patrol_board.interacted.connect(_on_patrol_board_interacted)

func _on_patrol_board_interacted(_actor: Node2D) -> void:
	if not _patrol_active:
		start_park_patrol()

func is_patrol_active() -> bool:
	return _patrol_active

func start_park_patrol() -> void:
	_patrol_active = true
	_patrol_timer = 25.0
	_patrol_dir = 1.0
	if copet_actor != null:
		copet_actor.position = Vector2(210.0, 266.0)
		copet_actor.modulate = Color(0.85, 0.90, 1.0, 1.0)
		copet_actor.show()
		if copet_anim != null:
			copet_anim.play(&"run")
	if copet_marker != null:
		copet_marker.text = "?"
		copet_marker.show()
	if _patrol_banner == null:
		_patrol_banner = Label.new()
		_patrol_banner.add_theme_font_override("font", FONT_REG)
		_patrol_banner.add_theme_font_size_override("font_size", 8)
		_patrol_banner.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55, 1.0))
		_patrol_banner.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
		_patrol_banner.add_theme_constant_override("shadow_offset_x", 1)
		_patrol_banner.add_theme_constant_override("shadow_offset_y", 1)
		_patrol_banner.position = Vector2(120.0, 14.0)
		if quest_hud != null:
			quest_hud.add_child(_patrol_banner)
		else:
			add_child(_patrol_banner)
	_patrol_banner.text = "Patroli Taman (25.0s): Tangkap pencopet di belakang bangku!"
	_patrol_banner.show()

func attempt_catch_patrol_suspect() -> bool:
	if not _patrol_active:
		return false
	if GameState != null:
		GameState.add_money(35000, "park_patrol")
		GameState.record_part_time_shift()
	_end_park_patrol("Tertangkap! Upah Patroli +Rp 35.000")
	return true

func _end_park_patrol(banner_msg: String) -> void:
	_patrol_active = false
	if copet_actor != null:
		copet_actor.hide()
	if copet_marker != null:
		copet_marker.hide()
	if _patrol_banner != null:
		_patrol_banner.text = banner_msg
		var hide_tw: Tween = _patrol_banner.create_tween()
		hide_tw.tween_interval(2.0)
		hide_tw.tween_callback(func() -> void:
			if _patrol_banner != null and not _patrol_active:
				_patrol_banner.hide()
		)

# ---------------------------------------------------------------------------
# Free-Roam Park NPCs (Laura, Rina) & Interactive Park Cat
# ---------------------------------------------------------------------------
func _apply_free_roam_lighting() -> void:
	if GameState == null or not bool(GameState.get_flag("beta_free_roam", false)) or time_modulate == null:
		return
	match GameState.free_roam_time_of_day:
		"morning":
			time_modulate.color = Color(1.0, 1.0, 1.0, 1.0)
		"evening":
			time_modulate.color = Color(0.58, 0.62, 0.84, 1.0)
		_:
			time_modulate.color = Color(0.98, 0.92, 0.84, 1.0)

func _ensure_free_roam_park_actors() -> void:
	if _free_roam_laura == null:
		_free_roam_laura = Node2D.new()
		_free_roam_laura.name = "FreeRoamLaura"
		_free_roam_laura.position = Vector2(536.0, 280.0)
		add_child(_free_roam_laura)

		var l_spr: AnimatedSprite2D = AnimatedSprite2D.new()
		l_spr.sprite_frames = LAURA_FRAMES
		l_spr.animation = &"sit"
		l_spr.scale = Vector2(2.1, 2.1)
		l_spr.position = Vector2(0.0, -58.5)
		l_spr.flip_h = true
		l_spr.play(&"sit")
		_free_roam_laura.add_child(l_spr)

		var l_inter: Interactable = Interactable.new()
		l_inter.name = "LauraInteract"
		l_inter.interactable_id = "freeroam_laura"
		l_inter.display_name_key = "Laura"
		l_inter.prompt_action_key = "Ngobrol"
		l_inter.prompt_offset = Vector2(0.0, -64.0)
		var l_cs: CollisionShape2D = CollisionShape2D.new()
		var l_circle: CircleShape2D = CircleShape2D.new()
		l_circle.radius = 30.0
		l_cs.shape = l_circle
		l_inter.add_child(l_cs)
		_free_roam_laura.add_child(l_inter)
		l_inter.interacted.connect(_on_free_roam_laura_interacted)

	if _free_roam_rina == null:
		_free_roam_rina = Node2D.new()
		_free_roam_rina.name = "FreeRoamRina"
		_free_roam_rina.position = Vector2(104.0, 280.0)
		add_child(_free_roam_rina)

		var r_spr: AnimatedSprite2D = AnimatedSprite2D.new()
		r_spr.sprite_frames = OFFICE_NPC_FRAMES
		r_spr.animation = &"sit_female"
		r_spr.scale = Vector2(2.1, 2.1)
		r_spr.position = Vector2(0.0, -58.5)
		r_spr.play(&"sit_female")
		_free_roam_rina.add_child(r_spr)

		var r_inter: Interactable = Interactable.new()
		r_inter.name = "RinaInteract"
		r_inter.interactable_id = "freeroam_rina"
		r_inter.display_name_key = "Rina"
		r_inter.prompt_action_key = "Ngobrol"
		r_inter.prompt_offset = Vector2(0.0, -64.0)
		var r_cs: CollisionShape2D = CollisionShape2D.new()
		var r_circle: CircleShape2D = CircleShape2D.new()
		r_circle.radius = 30.0
		r_cs.shape = r_circle
		r_inter.add_child(r_cs)
		_free_roam_rina.add_child(r_inter)
		r_inter.interacted.connect(_on_free_roam_rina_interacted)

	if _park_cat == null:
		_park_cat = Interactable.new()
		_park_cat.name = "ParkCat"
		_park_cat.position = Vector2(340.0, 290.0)
		_park_cat.interactable_id = "kucing_taman"
		_park_cat.display_name_key = "Kucing Taman"
		_park_cat.prompt_action_key = "Elus / Beri Makan"
		_park_cat.prompt_offset = Vector2(0.0, -34.0)
		var cat_cs: CollisionShape2D = CollisionShape2D.new()
		var cat_circle: CircleShape2D = CircleShape2D.new()
		cat_circle.radius = 26.0
		cat_cs.shape = cat_circle
		_park_cat.add_child(cat_cs)

		var cat_body: Polygon2D = Polygon2D.new()
		cat_body.color = Color(0.92, 0.56, 0.22, 1.0)
		cat_body.polygon = PackedVector2Array([-7, -7, 6, -7, 7, 0, -7, 0])
		_park_cat.add_child(cat_body)
		var cat_head: Polygon2D = Polygon2D.new()
		cat_head.color = Color(0.96, 0.64, 0.28, 1.0)
		cat_head.polygon = PackedVector2Array([3, -13, 10, -13, 10, -6, 3, -6])
		_park_cat.add_child(cat_head)
		var cat_ear_l: Polygon2D = Polygon2D.new()
		cat_ear_l.color = Color(0.96, 0.64, 0.28, 1.0)
		cat_ear_l.polygon = PackedVector2Array([3, -13, 5, -16, 6, -13])
		_park_cat.add_child(cat_ear_l)
		var cat_ear_r: Polygon2D = Polygon2D.new()
		cat_ear_r.color = Color(0.96, 0.64, 0.28, 1.0)
		cat_ear_r.polygon = PackedVector2Array([8, -13, 10, -16, 10, -13])
		_park_cat.add_child(cat_ear_r)
		var cat_belly: Polygon2D = Polygon2D.new()
		cat_belly.color = Color(0.98, 0.94, 0.88, 1.0)
		cat_belly.polygon = PackedVector2Array([-3, -4, 3, -4, 3, 0, -3, 0])
		_park_cat.add_child(cat_belly)

		add_child(_park_cat)
		_park_cat.interacted.connect(_on_park_cat_interacted)

func _is_night_time() -> bool:
	if GameState == null:
		return false
	if bool(GameState.get_flag("beta_free_roam", false)):
		return GameState.free_roam_time_of_day == "evening"
	if GameState.is_stage_1_active() and GameState.get_stage_1_phase() == 6:
		return true
	if GameState.is_stage_2_active():
		return true
	return false

func _on_flag_changed(flag_name: String, _value: Variant) -> void:
	if flag_name == "free_roam_time_of_day" or flag_name == "beta_free_roam":
		_apply_free_roam_lighting()
		_refresh_free_roam_park_actors(_is_locked_cutscene)

func _refresh_free_roam_park_actors(is_locked_cutscene: bool) -> void:
	var free_roam: bool = GameState != null and bool(GameState.get_flag("beta_free_roam", false))
	var explore_win: bool = GameState != null and GameState.is_story_explore_window()
	var can_explore: bool = free_roam or explore_win
	var is_night: bool = _is_night_time()
	var is_stage4_post_park: bool = GameState != null and GameState.is_stage_4_active() and GameState.get_stage_4_phase() == 0
	var show_optional: bool = can_explore and not is_locked_cutscene and not is_stage4_post_park
	var hide_laura_story: bool = GameState != null and (
		(GameState.is_stage_1_active() and GameState.get_stage_1_phase() == 0)
		or is_stage4_post_park
	)
	var show_npcs: bool = show_optional and not is_night
	var show_laura: bool = show_npcs and not hide_laura_story
	if _patrol_board != null:
		_patrol_board.visible = show_optional
		_patrol_board.enabled = show_optional
	if _free_roam_laura != null:
		_free_roam_laura.visible = show_laura
		var l_inter: Interactable = _free_roam_laura.get_node_or_null("LauraInteract") as Interactable
		if l_inter != null:
			l_inter.enabled = show_laura
	if _free_roam_rina != null:
		_free_roam_rina.visible = show_npcs
		var r_inter: Interactable = _free_roam_rina.get_node_or_null("RinaInteract") as Interactable
		if r_inter != null:
			r_inter.enabled = show_npcs
	if _park_cat != null:
		_park_cat.visible = show_optional
		_park_cat.enabled = show_optional
	if passing_npcs != null:
		var show_passers: bool = not is_locked_cutscene and not is_night and not is_stage4_post_park
		passing_npcs.visible = show_passers
		passing_npcs.process_mode = Node.PROCESS_MODE_INHERIT if show_passers else Node.PROCESS_MODE_DISABLED

func _on_free_roam_laura_interacted(_actor: Node2D) -> void:
	if GameState.is_input_locked() or GameState.minigame_active:
		return
	Director.busy = true
	var fav: int = GameState.get_favor_stage("laura")
	var free_roam: bool = bool(GameState.get_flag("beta_free_roam", false))
	if fav == 1 and bool(GameState.get_flag("fed_park_cat", false)) and GameState.has_social_talk("laura_bench_coffee"):
		await DialogueManager.play_and_wait("freeroam_laura_favor_complete")
	elif (bool(GameState.get_flag("s4_gave_laura_gift", false)) or GameState.has_item("hadiah_laura", 1)) and not GameState.has_social_talk("laura_gift_reminisce"):
		await DialogueManager.play_and_wait("freeroam_laura_gift_reminisce")
	elif GameState.accepted_mistakes > 0 and not GameState.has_social_talk("laura_honest_remark"):
		await DialogueManager.play_and_wait("freeroam_laura_honest_remark")
	elif GameState.rewind_count > 0 and not GameState.has_social_talk("laura_rewind_notice"):
		await DialogueManager.play_and_wait("freeroam_laura_rewind_notice")
	elif GameState.get_outfit() == "formal" and not GameState.has_social_talk("laura_formal_remark"):
		await DialogueManager.play_and_wait("freeroam_laura_formal_remark")
	elif GameState.has_item("kopi_instan", 1) and GameState.get_bond_level("laura") >= 1 and not GameState.has_social_talk("laura_bench_coffee"):
		await DialogueManager.play_and_wait("freeroam_laura_share_coffee")
	elif fav == 0 and GameState.get_bond_level("laura") >= 1 and free_roam:
		await DialogueManager.play_and_wait("freeroam_laura_favor_start")
	else:
		var lvl: int = GameState.get_bond_level("laura")
		if lvl >= 2:
			await DialogueManager.play_and_wait("freeroam_laura_tier2")
		elif lvl == 1:
			await DialogueManager.play_and_wait("freeroam_laura_tier1")
		else:
			await DialogueManager.play_and_wait("freeroam_laura_tier0")
	Director.busy = false

func _on_free_roam_rina_interacted(_actor: Node2D) -> void:
	if GameState.is_input_locked() or GameState.minigame_active:
		return
	Director.busy = true
	var fav: int = GameState.get_favor_stage("rina")
	var free_roam: bool = bool(GameState.get_flag("beta_free_roam", false))
	if fav == 1 and GameState.has_item("buku_sketsa", 1):
		await DialogueManager.play_and_wait("freeroam_rina_favor_complete")
	elif fav == 0 and GameState.get_bond_level("coworker") >= 1 and free_roam:
		await DialogueManager.play_and_wait("freeroam_rina_favor_start")
	else:
		var lvl: int = GameState.get_bond_level("coworker")
		if lvl >= 2:
			await DialogueManager.play_and_wait("freeroam_rina_tier2")
		elif lvl == 1:
			if not bool(GameState.get_flag("rina_tip_given", false)):
				await DialogueManager.play_and_wait("freeroam_rina_tier1_tip")
			else:
				await DialogueManager.play_and_wait("freeroam_rina_tier1")
		else:
			await DialogueManager.play_and_wait("freeroam_rina_tier0")
	Director.busy = false

func _on_park_cat_interacted(_actor: Node2D) -> void:
	if GameState.is_input_locked() or GameState.minigame_active:
		return
	if GameState.has_item("snack_kucing", 1) and GameState.remove_item("snack_kucing", 1):
		GameState.set_flag("fed_park_cat", true)
		GameState.reduce_work_stress(2)
		var coin_bonus_txt: String = ""
		if not bool(GameState.get_flag("park_cat_gift_today", false)):
			GameState.set_flag("park_cat_gift_today", true)
			GameState.add_money(20000, "park_cat_lucky_coin")
			coin_bonus_txt = " Kucingnya mengantar uang jajan Rp 20.000 yang terselip di semak!"
		if _free_roam_laura != null and _free_roam_laura.visible:
			GameState.apply_social_bond_bonus("laura", 1)
			Director.show_actor_emote(_free_roam_laura, "!")
			DialogueManager.play_dynamic_line("Laura", "laura", "Ih lucu banget kamu bawa Biskuit Ikan buat kucing taman! Kucingnya langsung manja gitu (-2 Stres)." + coin_bonus_txt)
		else:
			DialogueManager.play_dynamic_line("Raka", "mc", "Kucing taman lahap banget makan Biskuit Ikannya (-2 Stres)." + coin_bonus_txt)
		return
	if not _cat_petted_visit:
		_cat_petted_visit = true
		GameState.reduce_work_stress(1)
		DialogueManager.play_dynamic_line("Raka", "mc", "Meong~ Bulunya hangat banget. Stres kerja berkurang sedikit!")
	else:
		DialogueManager.play_dynamic_line("Raka", "mc", "Kucingnya lagi santai mendengkur di bawah sinar matahari.")
