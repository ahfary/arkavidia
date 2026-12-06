# Automated test suite for QuestManager, GameState, DialogueManager, Interactable, GroundItem, QuestNPC, and QuestHUD.
extends Node

var _failures: Array[String] = []
var _passed: int = 0

func _ready() -> void:
	await get_tree().process_frame
	print("=== RUNNING QUEST SYSTEM TESTS ===")

	_test_localization()
	_test_level_1_quest_success_and_perfect()
	_test_retroactive_collect_and_npc_interaction_guard()
	_test_object_zone_turnin_and_multi_collect()
	_test_timer_pause_and_timeout_outcomes()
	await _test_live_scene_integration()
	await _test_passing_npcs_and_slow_mo_skill()
	await _test_dash_instakill_and_cooldown()
	await _test_music_playlist_and_location_banner()
	_test_sfx_library_and_playback()
	await _test_interact_animation_on_e_press()
	await _test_prolog_storyline_assets_and_flow()
	await _test_stage1_copet_storyline_and_assets()
	await _test_stage2_laura_storyline_and_combat()
	await _test_outfit_consistency_and_stage3_office()
	await _test_stage3_park_bridge_and_stage4_cafe()
	await _test_stage5_biggest_storm_and_ending()
	_test_dev_tools_popup_stage_quest_and_skills()
	_test_dialogue_integrity_and_simple_choices()
	await _test_beta_economy_and_minigames()
	await _test_control_tutorial_quests()
	await _test_park_street_visual_polish()

	print("=== TEST SUMMARY: %d passed, %d failed ===" % [_passed, _failures.size()])
	for err: String in _failures:
		push_error("TEST FAILURE: " + err)
	if _failures.is_empty():
		print("ALL QUEST SYSTEM TESTS PASSED!")
	if DisplayServer.get_name() == "headless":
		get_tree().quit(0 if _failures.is_empty() else 1)

func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)
		print("FAIL: " + msg)

func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual == expected:
		_passed += 1
	else:
		var detail: String = "%s (expected=%s, actual=%s)" % [msg, str(expected), str(actual)]
		_failures.append(detail)
		print("FAIL: " + detail)

func _reset_all() -> void:
	DialogueManager.close_dialogue()
	GameState.reset_run_state(true)
	QuestManager.reset_all_quests()

func _test_localization() -> void:
	_reset_all()
	_assert_eq(tr("QUEST_L1_TITLE"), "Kunci yang Tertinggal", "Indonesian quest title translation loaded")
	_assert_eq(tr("NPC_IBU_KOS"), "Ibu Kos", "Indonesian NPC name translation loaded")
	_assert_eq(GameState.get_item_display_name("kunci_kost"), "Kunci Kost", "Item display name translates cleanly")

func _test_level_1_quest_success_and_perfect() -> void:
	_reset_all()
	var started: bool = QuestManager.start_quest_by_id("level_1_persiapan")
	_assert_true(started, "Level 1 quest starts from .tres catalog")

	# Prerequisite check: talking to Ibu Kos before collecting Kunci Kost must not complete objective.
	var early_talk: bool = QuestManager.notify_npc_talked("ibu_kos")
	_assert_true(not early_talk, "Talking to Ibu Kos before prerequisites does not complete objective")
	_assert_eq(
		QuestManager.get_npc_marker_state("ibu_kos", []),
		QuestManager.MarkerState.IN_PROGRESS,
		"Ibu Kos shows IN_PROGRESS while prerequisites are locked"
	)

	# Collect Kunci Kost -> unlocks temui_ibu_kos.
	GameState.add_item("kunci_kost", 1)
	var prog: QuestProgress = QuestManager.get_quest_progress("level_1_persiapan")
	_assert_true(prog.is_objective_completed("ambil_kunci"), "Kunci Kost objective completed")
	_assert_eq(
		QuestManager.get_npc_marker_state("ibu_kos", []),
		QuestManager.MarkerState.OBJECTIVE_TARGET,
		"Ibu Kos shows OBJECTIVE_TARGET once Kunci Kost is collected"
	)

	# Talk to Ibu Kos / exit door -> PERFECT.
	var completed_talk: bool = QuestManager.notify_npc_talked("ibu_kos")
	_assert_true(completed_talk, "Talking to Ibu Kos completes unlocked objective")
	_assert_true(QuestManager.is_quest_completed("level_1_persiapan"), "Level 1 quest completed")
	_assert_eq(prog.outcome, QuestProgress.Outcome.PERFECT, "Completing all Stage 1 objectives yields PERFECT")

func _test_retroactive_collect_and_npc_interaction_guard() -> void:
	_reset_all()

	var side_q: QuestData = QuestData.new()
	side_q.id = "test_retro_delivery"
	side_q.auto_complete = true
	side_q.reward_items = ["teh_hangat"]

	var obj_collect: QuestObjective = QuestObjective.new()
	obj_collect.id = "ambil_kopi"
	obj_collect.type = QuestObjective.ObjectiveType.COLLECT_ITEM
	obj_collect.target_id = "kopi_sachet"
	obj_collect.required_count = 1
	obj_collect.check_existing_inventory = true

	var obj_talk: QuestObjective = QuestObjective.new()
	obj_talk.id = "antar_kopi"
	obj_talk.type = QuestObjective.ObjectiveType.TALK_TO_NPC
	obj_talk.target_id = "pak_budi"
	obj_talk.required_item_id = "kopi_sachet"
	obj_talk.consume_required_item = true
	obj_talk.prerequisite_ids = ["ambil_kopi"]

	side_q.objectives = [obj_collect, obj_talk]

	_assert_eq(
		QuestManager.get_npc_marker_state("pak_budi", ["test_retro_delivery"]),
		QuestManager.MarkerState.QUEST_AVAILABLE,
		"Pak Budi offers synthetic quest initially"
	)

	# Player already picked up coffee before talking to Pak Budi.
	GameState.add_item("kopi_sachet", 1)

	# Simulate talking to Pak Budi and accepting quest during conversation.
	var ctx: Dictionary = QuestManager.begin_npc_interaction("pak_budi")
	QuestManager.start_quest(side_q)
	QuestManager.finish_npc_interaction("pak_budi", ctx)

	var side_prog: QuestProgress = QuestManager.get_quest_progress("test_retro_delivery")
	_assert_true(side_prog != null, "Synthetic delivery quest started")
	_assert_true(side_prog.is_objective_completed("ambil_kopi"), "Retroactive inventory item completes ambil_kopi")
	_assert_true(not side_prog.is_objective_completed("antar_kopi"), "Same conversation does not auto-complete antar_kopi")
	_assert_eq(
		QuestManager.get_npc_marker_state("pak_budi", ["test_retro_delivery"]),
		QuestManager.MarkerState.OBJECTIVE_TARGET,
		"Pak Budi marker switches to OBJECTIVE_TARGET when player holds coffee"
	)

	# Next interaction with Pak Budi delivers and consumes coffee, completing quest and granting reward.
	var ctx2: Dictionary = QuestManager.begin_npc_interaction("pak_budi")
	QuestManager.finish_npc_interaction("pak_budi", ctx2)
	_assert_true(QuestManager.is_quest_completed("test_retro_delivery"), "Synthetic quest completed on second talk")
	_assert_eq(GameState.get_item_count("kopi_sachet"), 0, "Coffee consumed on delivery")
	_assert_eq(GameState.get_item_count("teh_hangat"), 1, "Reward item granted on completion")

func _test_object_zone_turnin_and_multi_collect() -> void:
	_reset_all()

	var q: QuestData = QuestData.new()
	q.id = "test_multi"
	q.auto_complete = false
	q.turn_in_npc_id = "npc_penjaga"
	q.reward_skill_id = "hyper_focus"

	var o1: QuestObjective = QuestObjective.new()
	o1.id = "collect_3"
	o1.type = QuestObjective.ObjectiveType.COLLECT_ITEM
	o1.target_id = "koin"
	o1.required_count = 3
	o1.check_existing_inventory = false

	var o2: QuestObjective = QuestObjective.new()
	o2.id = "open_gate"
	o2.type = QuestObjective.ObjectiveType.INTERACT_OBJECT
	o2.target_id = "gerbang"
	o2.required_item_id = "kunci_gerbang"
	o2.consume_required_item = true

	var o3: QuestObjective = QuestObjective.new()
	o3.id = "enter_yard"
	o3.type = QuestObjective.ObjectiveType.REACH_LOCATION
	o3.target_id = "halaman"
	o3.prerequisite_ids = ["open_gate"]

	q.objectives = [o1, o2, o3]

	# Pre-existing koin shouldn't count because check_existing_inventory == false.
	GameState.add_item("koin", 2)
	QuestManager.start_quest(q)
	var prog: QuestProgress = QuestManager.get_quest_progress("test_multi")
	_assert_eq(prog.get_objective_count("collect_3"), 0, "check_existing_inventory=false ignores prior items")

	GameState.add_item("koin", 2)
	_assert_eq(prog.get_objective_count("collect_3"), 2, "New items increment count")
	GameState.add_item("koin", 1)
	_assert_true(prog.is_objective_completed("collect_3"), "Multi-count collect completes at 3")

	# Interact without key -> blocked; with key -> completes and consumes key.
	_assert_true(not QuestManager.notify_object_interacted("gerbang"), "Interact blocked without required item")
	GameState.add_item("kunci_gerbang", 1)
	_assert_true(QuestManager.notify_object_interacted("gerbang"), "Interact succeeds with key")
	_assert_eq(GameState.get_item_count("kunci_gerbang"), 0, "Object interact consumes required key")

	# Reach zone -> enters READY_TO_TURN_IN (auto_complete = false).
	_assert_true(QuestManager.notify_location_reached("halaman"), "Reach location objective completes")
	_assert_eq(prog.status, QuestProgress.Status.READY_TO_TURN_IN, "Quest waits for NPC turn-in")
	_assert_eq(
		QuestManager.get_npc_marker_state("npc_penjaga", []),
		QuestManager.MarkerState.TURN_IN_READY,
		"Turn-in NPC shows TURN_IN_READY marker"
	)

	var turned_in: Array[String] = QuestManager.try_turn_in_to_npc("npc_penjaga")
	_assert_eq(turned_in.size(), 1, "Turn-in completes quest")
	_assert_true(GameState.has_skill("hyper_focus"), "Skill reward unlocked on completion")

	# Verify consume_required_item on COLLECT_ITEM with auto_complete=false reverts if item is lost before turn-in.
	_reset_all()
	var q_deliv: QuestData = QuestData.new()
	q_deliv.id = "test_deliv_revert"
	q_deliv.auto_complete = false
	q_deliv.turn_in_npc_id = "npc_kurir"
	var od: QuestObjective = QuestObjective.new()
	od.id = "hold_paket"
	od.type = QuestObjective.ObjectiveType.COLLECT_ITEM
	od.target_id = "paket"
	od.consume_required_item = true
	q_deliv.objectives = [od]
	QuestManager.start_quest(q_deliv)
	var pd: QuestProgress = QuestManager.get_quest_progress("test_deliv_revert")
	GameState.add_item("paket", 1)
	_assert_eq(pd.status, QuestProgress.Status.READY_TO_TURN_IN, "Holding paket makes quest ready to turn in")
	GameState.remove_item("paket", 1)
	_assert_eq(pd.status, QuestProgress.Status.ACTIVE, "Losing paket reverts READY_TO_TURN_IN back to ACTIVE")
	GameState.add_item("paket", 1)
	_assert_eq(QuestManager.try_turn_in_to_npc("npc_kurir").size(), 1, "Re-acquiring paket allows turn-in")
	_assert_eq(GameState.get_item_count("paket"), 0, "Turn-in consumes paket")

func _test_timer_pause_and_timeout_outcomes() -> void:
	_reset_all()
	var q: QuestData = QuestData.new()
	q.id = "test_timer"
	q.time_limit_seconds = 5.0
	q.allow_partial_on_timeout = true

	var o1: QuestObjective = QuestObjective.new()
	o1.id = "obj_a"
	o1.type = QuestObjective.ObjectiveType.COLLECT_ITEM
	o1.target_id = "item_a"

	var o2: QuestObjective = QuestObjective.new()
	o2.id = "obj_b"
	o2.type = QuestObjective.ObjectiveType.COLLECT_ITEM
	o2.target_id = "item_b"

	q.objectives = [o1, o2]
	QuestManager.start_quest(q)

	var prog: QuestProgress = QuestManager.get_quest_progress("test_timer")
	GameState.dialogue_active = true
	QuestManager._process(3.0)
	_assert_eq(prog.time_remaining, 5.0, "Timer pauses while dialogue is active")

	GameState.dialogue_active = false
	GameState.add_item("item_a", 1)
	QuestManager._process(6.0)
	_assert_eq(prog.outcome, QuestProgress.Outcome.PARTIAL, "Timeout with partial progress yields PARTIAL")

	# Strict fail when allow_partial_on_timeout == false.
	_reset_all()
	q.allow_partial_on_timeout = false
	QuestManager.start_quest(q)
	var prog2: QuestProgress = QuestManager.get_quest_progress("test_timer")
	QuestManager._process(6.0)
	_assert_eq(prog2.status, QuestProgress.Status.FAILED, "Strict timeout transitions to FAILED")
	_assert_eq(prog2.outcome, QuestProgress.Outcome.FAIL, "Strict timeout outcome is FAIL")

func _test_live_scene_integration() -> void:
	_reset_all()
	var packed: PackedScene = load("res://node_2d.tscn") as PackedScene
	_assert_true(packed != null, "Main scene node_2d.tscn loads cleanly")
	if packed == null:
		return

	var scene_root: Node2D = packed.instantiate() as Node2D
	add_child(scene_root)
	await get_tree().process_frame
	await get_tree().process_frame

	var player: Node2D = scene_root.get_node_or_null("CharacterBody2D") as Node2D
	var interactor: PlayerInteractor = scene_root.get_node_or_null("CharacterBody2D/PlayerInteractor") as PlayerInteractor
	var berkas: GroundItem = scene_root.get_node_or_null("BerkasLamaran") as GroundItem
	var kunci: GroundItem = scene_root.get_node_or_null("KunciKost") as GroundItem
	var pintu: RoomExitDoor = scene_root.get_node_or_null("PintuKamar") as RoomExitDoor
	var hud: QuestHUD = scene_root.get_node_or_null("QuestHUD") as QuestHUD

	_assert_true(player != null and interactor != null, "Player and PlayerInteractor present in scene")
	_assert_true(berkas != null and kunci != null, "Kamar Kos GroundItems present in scene")
	_assert_true(pintu != null and hud != null, "PintuKamar and QuestHUD present in scene")

	# BerkasLamaran and TrashPiles must be non-interactable before post-cutscene unlock.
	_assert_true(not berkas.can_interact(player), "BerkasLamaran is locked before cutscene")
	var trash_nodes: Array[TrashPile] = []
	for child: Node in scene_root.get_children():
		if child is TrashPile:
			trash_nodes.append(child as TrashPile)
	_assert_eq(trash_nodes.size(), 3, "Stage 1 spawns 3 random TrashPiles on the floor")
	for t: TrashPile in trash_nodes:
		_assert_true(not t.can_interact(player), "TrashPile is locked before cutscene")
		_assert_true(
			t.position.x >= 118.0 and t.position.x <= 558.0 and t.position.y >= 260.0 and t.position.y <= 290.0,
			"TrashPile spawned within floor bounds"
		)

	# Verify PlayerInteractor selects KunciKost when moving near it.
	player.global_position = kunci.global_position + Vector2(0.0, 12.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	_assert_eq(interactor.get_current_target(), kunci, "PlayerInteractor selects KunciKost")
	_assert_true(kunci.is_highlighted(), "KunciKost is highlighted")

	# Move near PintuKamar -> door becomes nearest target while locked.
	player.global_position = pintu.global_position + Vector2(0.0, 24.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	_assert_eq(interactor.get_current_target(), pintu, "PlayerInteractor switches target to PintuKamar")
	_assert_true(not kunci.is_highlighted(), "Previous GroundItem unhighlights when player moves away")
	_assert_true(not pintu.is_ready_to_exit(), "PintuKamar stays locked before KunciKost is collected")

	# Verify wardrobe formal outfit quest starts first and PintuKamar stays locked until formal outfit + key.
	var lemari: Interactable = scene_root.get_node_or_null("Lemari") as Interactable
	_assert_true(lemari != null, "Lemari wardrobe interactable present in bedroom")
	_assert_eq(GameState.get_outfit(), "casual", "Player starts in casual outfit")
	_assert_true(QuestManager.is_quest_active("prolog_0_ganti_baju"), "Formal outfit quest starts at game start")
	_assert_true(not pintu.is_ready_to_exit(), "PintuKamar stays locked while formal outfit quest is active")

	# Change into formal outfit at Lemari, toggle back to casual, and back to formal.
	lemari.interact(player)
	_assert_eq(GameState.get_outfit(), "formal", "Interacting with Lemari switches to formal outfit")
	_assert_true(QuestManager.is_quest_completed("prolog_0_ganti_baju"), "Changing to formal outfit completes prolog_0_ganti_baju")
	_assert_true(QuestManager.is_quest_active("level_1_persiapan"), "level_1_persiapan starts right after formal outfit quest")
	var player_anim: AnimatedSprite2D = player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	_assert_true(player_anim != null and player_anim.sprite_frames.resource_path.ends_with("protagonist_interview_frames.tres"), "Formal outfit updates player SpriteFrames")
	lemari.interact(player)
	_assert_eq(GameState.get_outfit(), "casual", "Interacting with Lemari again switches back to casual outfit")
	_assert_true(player_anim != null and player_anim.sprite_frames.resource_path.ends_with("player_sprite_frames.tres"), "Casual outfit restores casual SpriteFrames")
	lemari.interact(player)
	_assert_eq(GameState.get_outfit(), "formal", "Wardrobe toggles cleanly back to formal outfit")

	# Pick up KunciKost -> unlocks PintuKamar immediately.
	kunci.interact(player)
	await get_tree().create_timer(0.25).timeout
	_assert_eq(GameState.get_item_count("kunci_kost"), 1, "GroundItem kunci_kost added to inventory")
	_assert_true(not is_instance_valid(kunci), "Collected KunciKost frees itself")
	_assert_true(pintu.is_ready_to_exit(), "PintuKamar unlocks once KunciKost is collected in formal outfit")

	# Exit through PintuKamar -> completes Level 1 quest immediately without Ibu Kos dialogue.
	_assert_eq(pintu.next_scene_path, "res://levels/stage_1/street_scene.tscn", "PintuKamar links to street_scene.tscn")
	_assert_true(pintu.complete_dialogue_id.is_empty(), "PintuKamar skips Ibu Kos exit dialogue")
	pintu.next_scene_path = ""
	pintu.interact(player)
	await get_tree().process_frame
	_assert_true(not DialogueManager.is_dialogue_open(), "Exiting room does not open Ibu Kos dialogue")
	_assert_true(QuestManager.is_quest_completed("level_1_persiapan"), "Live scene PintuKamar interaction completes Level 1 quest")

	# Verify QuestHUD Tab minimize toggle.
	_assert_true(not hud.is_quests_minimized(), "QuestHUD starts expanded")
	hud.set_quests_minimized(true)
	_assert_true(hud.is_quests_minimized(), "QuestHUD minimizes cleanly")
	hud.set_quests_minimized(false)
	_assert_true(not hud.is_quests_minimized(), "QuestHUD expands cleanly")

	var street_packed: PackedScene = load("res://levels/stage_1/street_scene.tscn") as PackedScene
	_assert_true(street_packed != null, "street_scene.tscn loads cleanly")
	var park_packed: PackedScene = load("res://levels/stage_1/park_scene.tscn") as PackedScene
	_assert_true(park_packed != null, "park_scene.tscn loads cleanly")

	# Verify bedroom uses cleaned bg_kamar_kos.png and supports re-entry spawn + re-exit after completion.
	var bedroom_bg: Sprite2D = scene_root.get_node_or_null("Background") as Sprite2D
	_assert_true(
		bedroom_bg != null and bedroom_bg.texture != null and bedroom_bg.texture.resource_path.ends_with("bg_kamar_kos.png"),
		"Bedroom uses cleaned bg_kamar_kos.png background"
	)
	_assert_true(scene_root.get_node_or_null("SpawnFromStreet") != null, "Bedroom has SpawnFromStreet marker")
	_assert_eq(pintu.next_spawn_name, "SpawnFromBedroom", "PintuKamar targets SpawnFromBedroom")

	# Verify StreetScene background, re-enter bedroom door, and right-edge park portal.
	if street_packed != null:
		var street_root: Node2D = street_packed.instantiate() as Node2D
		add_child(street_root)
		await get_tree().process_frame
		var street_bg: Sprite2D = street_root.get_node_or_null("Background") as Sprite2D
		_assert_true(
			street_bg != null and street_bg.texture != null and street_bg.texture.resource_path.ends_with("assets/backgrounds/bg_street_wide.png"),
			"StreetScene uses assets/backgrounds/bg_street_wide.png background"
		)
		var enter_door: RoomExitDoor = street_root.get_node_or_null("PintuMasukKos") as RoomExitDoor
		_assert_true(enter_door != null, "StreetScene has PintuMasukKos re-entry door")
		if enter_door != null:
			_assert_eq(enter_door.next_scene_path, "res://node_2d.tscn", "PintuMasukKos returns to bedroom scene")
			_assert_eq(enter_door.next_spawn_name, "SpawnFromStreet", "PintuMasukKos spawns at SpawnFromStreet")
		var park_portal: EdgePortal = street_root.get_node_or_null("ParkPortal") as EdgePortal
		_assert_true(park_portal != null, "StreetScene has right-edge ParkPortal")
		if park_portal != null:
			_assert_eq(park_portal.target_scene_path, "res://levels/stage_1/park_scene.tscn", "ParkPortal targets park_scene.tscn")
			_assert_eq(park_portal.target_spawn_name, "SpawnFromStreet", "ParkPortal targets SpawnFromStreet")
			_assert_true(park_portal.position.x > 1850.0, "ParkPortal sits at right side of street")
		var spawn_from_park: Marker2D = street_root.get_node_or_null("SpawnFromPark") as Marker2D
		_assert_true(spawn_from_park != null and spawn_from_park.position.x < 1860.0, "SpawnFromPark is safely left of ParkPortal")
		var street_passers: Node = street_root.get_node_or_null("PassingNPCs")
		_assert_true(street_passers != null and street_passers.get_child_count() >= 2, "StreetScene has passing NPCs")
		street_root.queue_free()
		await get_tree().process_frame

	# Verify ParkScene background and left-edge return portal to StreetScene.
	if park_packed != null:
		var park_root: Node2D = park_packed.instantiate() as Node2D
		add_child(park_root)
		await get_tree().process_frame
		var park_bg: Sprite2D = park_root.get_node_or_null("Background") as Sprite2D
		_assert_true(
			park_bg != null and park_bg.texture != null and park_bg.texture.resource_path.ends_with("assets/backgrounds/bg_park_bench.png"),
			"ParkScene uses assets/backgrounds/bg_park_bench.png background"
		)
		var street_portal: EdgePortal = park_root.get_node_or_null("StreetPortal") as EdgePortal
		_assert_true(street_portal != null, "ParkScene has left-edge StreetPortal")
		if street_portal != null:
			_assert_eq(street_portal.target_scene_path, "res://levels/stage_1/street_scene.tscn", "StreetPortal returns to street_scene.tscn")
			_assert_eq(street_portal.target_spawn_name, "SpawnFromPark", "StreetPortal targets SpawnFromPark")
			_assert_true(street_portal.position.x < 40.0, "StreetPortal sits at left side of park")
		var spawn_from_street: Marker2D = park_root.get_node_or_null("SpawnFromStreet") as Marker2D
		_assert_true(spawn_from_street != null and spawn_from_street.position.x > 40.0, "SpawnFromStreet is safely right of StreetPortal")
		var park_passers: Node = park_root.get_node_or_null("PassingNPCs")
		_assert_true(park_passers != null and park_passers.get_child_count() >= 2, "ParkScene has passing NPCs")
		park_root.queue_free()
		await get_tree().process_frame

	# Verify AudioManager plays bgm_daily_01.wav with adjusted volume.
	_assert_eq(AudioManager.get_current_bgm_path(), "res://assets/audio/bgm_daily_01.wav", "AudioManager loads bgm_daily_01.wav")
	_assert_true(AudioManager.is_bgm_playing(), "AudioManager plays bgm_daily_01.wav automatically")
	_assert_true(AudioManager.get_bgm_volume_db() < 0.0, "AudioManager lowers bgm_daily_01 volume below 0 dB")
	var prev_db: float = AudioManager.get_bgm_volume_db()
	AudioManager.set_bgm_volume_db(-18.0)
	_assert_eq(AudioManager.get_bgm_volume_db(), -18.0, "AudioManager adjusts BGM volume cleanly")
	AudioManager.set_bgm_volume_db(prev_db)

	# Verify Y-sorting and post-cutscene unlock for BerkasLamaran and TrashPiles.
	_assert_true(scene_root.y_sort_enabled, "Stage1KamarKos enables Y-sorting for sprite/trash depth")
	scene_root.call("unlock_post_cutscene_room_tasks")
	_assert_true(berkas.can_interact(player), "BerkasLamaran unlocks after cutscene")
	for t: TrashPile in trash_nodes:
		_assert_true(t.can_interact(player), "TrashPile unlocks after cutscene")
		t.interact(player)
	await get_tree().create_timer(0.22).timeout
	_assert_true(QuestManager.is_quest_completed("side_bersihin_sampah"), "Cleaning all 3 TrashPiles completes side_bersihin_sampah quest")

	scene_root.queue_free()
	await get_tree().process_frame

func _test_passing_npcs_and_slow_mo_skill() -> void:
	_reset_all()
	Director.busy = false

	var hyper_focus: SkillData = SkillManager.get_skill_data("hyper_focus")
	_assert_true(hyper_focus != null, "SkillManager loads hyper_focus.tres")
	_assert_eq(hyper_focus.input_action, "skill_2", "Hyper-Focus binds to skill_2 (Q)")
	_assert_true(not GameState.can_run(), "Run is locked at the beginning of the game")
	_assert_true(not SkillManager.can_activate_skill("hyper_focus"), "Hyper-Focus is locked at the beginning of the game")

	# Verify KEY_P maps to toggle_dev_mode (opening DevTools) and dev mode unlocks skills.
	var p_key: InputEventKey = InputEventKey.new()
	p_key.physical_keycode = KEY_P
	_assert_true(InputMap.event_is_action(p_key, &"toggle_dev_mode"), "Key P maps to toggle_dev_mode")
	GameState.set_dev_mode(true)
	_assert_true(GameState.is_dev_mode(), "set_dev_mode(true) enables dev mode")
	_assert_true(GameState.can_run(), "Dev mode unlocks running")
	_assert_true(SkillManager.can_activate_skill("hyper_focus"), "Dev mode unlocks Hyper-Focus")

	var pnpc_packed: PackedScene = load("res://core/npc/passing_npc.tscn") as PackedScene
	_assert_true(pnpc_packed != null, "passing_npc.tscn loads cleanly")
	var passer: PassingNPC = pnpc_packed.instantiate() as PassingNPC
	passer.position = Vector2.ZERO
	passer.walk_speed = 100.0
	passer.patrol_offset = Vector2(500.0, 0.0)
	add_child(passer)
	await get_tree().process_frame

	var x_before_normal: float = passer.position.x
	passer._process(0.1)
	var normal_step: float = passer.position.x - x_before_normal
	_assert_true(is_equal_approx(normal_step, 10.0), "PassingNPC moves at full speed normally (10 px in 0.1s)")
	_assert_true(is_equal_approx(passer.anim.speed_scale, 1.0), "PassingNPC animates at 1.0x normally")

	# PassingNPC must keep walking during cutscenes/dialogue, pausing only for menu_active.
	Director.busy = true
	var x_before_cutscene: float = passer.position.x
	passer._process(0.1)
	_assert_true(is_equal_approx(passer.position.x - x_before_cutscene, 10.0), "PassingNPC keeps moving during cutscenes when Director.busy is true")
	Director.busy = false
	GameState.menu_active = true
	var x_before_menu: float = passer.position.x
	passer._process(0.1)
	_assert_true(is_equal_approx(passer.position.x, x_before_menu), "PassingNPC pauses only when menu_active is true")
	GameState.menu_active = false

	# Trigger Slow-Mo via SkillManager (simulating Q press).
	var activated: bool = SkillManager.activate_skill("hyper_focus")
	_assert_true(activated, "Hyper-Focus skill activates cleanly")
	_assert_true(TimeManager.is_slow_mo_active(), "TimeManager reports Slow-Mo active")
	_assert_eq(TimeManager.world_time_scale, hyper_focus.world_time_scale, "World time scale drops to 0.25")
	_assert_true(TimeManager.get_tint_rect() != null and TimeManager.get_tint_rect().visible, "Dark blue tint overlay becomes visible")

	var x_before_slow: float = passer.position.x
	passer._process(0.1)
	var slow_step: float = passer.position.x - x_before_slow
	_assert_true(is_equal_approx(slow_step, 2.5), "PassingNPC slows down to 0.25x during Slow-Mo (2.5 px in 0.1s)")
	_assert_true(is_equal_approx(passer.anim.speed_scale, 0.25), "PassingNPC animation slows to 0.25x")

	# Quest countdown timer also slows down with TimeManager.
	var q_timed: QuestData = QuestData.new()
	q_timed.id = "test_slow_timer"
	q_timed.time_limit_seconds = 10.0
	var obj: QuestObjective = QuestObjective.new()
	obj.id = "wait_obj"
	obj.type = QuestObjective.ObjectiveType.COLLECT_ITEM
	obj.target_id = "never_item"
	q_timed.objectives = [obj]
	QuestManager.start_quest(q_timed)
	var p_timed: QuestProgress = QuestManager.get_quest_progress("test_slow_timer")
	QuestManager._process(1.0)
	_assert_true(is_equal_approx(p_timed.time_remaining, 9.75), "Quest timer drains at 0.25x during Slow-Mo")

	# Wait for tint tween and verify tint color is dark blue (blue > red and blue > green).
	await get_tree().create_timer(0.25).timeout
	var tint_col: Color = TimeManager.get_tint_rect().color
	_assert_true(tint_col.b > tint_col.r and tint_col.b > tint_col.g and tint_col.a > 0.2, "Screen tint is visibly dark blue")

	# Verify Engine.time_scale remains 1.0 so MC, UI, and input are NOT slowed down.
	_assert_true(is_equal_approx(Engine.time_scale, 1.0), "Engine.time_scale stays 1.0 so MC and UI stay normal speed")

	# Let SkillManager expire Slow-Mo cleanly.
	SkillManager._process(hyper_focus.duration + 0.1)
	_assert_true(not TimeManager.is_slow_mo_active(), "Slow-Mo ends after skill duration")
	_assert_true(is_equal_approx(TimeManager.world_time_scale, 1.0), "World time scale restores to 1.0")
	_assert_true(not SkillManager.can_activate_skill("hyper_focus"), "Hyper-Focus enters cooldown after ending")
	_assert_true(SkillManager.get_cooldown_remaining("hyper_focus") > 0.0, "Cooldown timer is positive")

	passer.queue_free()
	await get_tree().process_frame

func _test_dash_instakill_and_cooldown() -> void:
	_reset_all()
	Director.busy = false

	# Verify InputMap maps R to skill_1 (Dash) and not plain restart.
	var r_event: InputEventKey = InputEventKey.new()
	r_event.physical_keycode = KEY_R
	_assert_true(InputMap.event_is_action(r_event, &"skill_1"), "Pressing R triggers skill_1 (Dash)")
	_assert_true(not InputMap.event_is_action(r_event, &"restart"), "Pressing plain R no longer triggers restart")

	var dash_skill: SkillData = SkillManager.get_skill_data("dash")
	_assert_true(dash_skill != null, "SkillManager loads dash.tres")
	_assert_eq(dash_skill.input_action, "skill_1", "Dash binds to skill_1")
	_assert_true(dash_skill.cooldown >= 1.5, "Dash skill has cooldown configured")

	var arena: Node2D = Node2D.new()
	add_child(arena)

	var player_script: Script = load("res://character_body_2d.gd") as Script
	var player: CharacterBody2D = CharacterBody2D.new()
	player.add_to_group("player")
	player.position = Vector2.ZERO
	player.set_script(player_script)
	var p_col: CollisionShape2D = CollisionShape2D.new()
	var p_rect: RectangleShape2D = RectangleShape2D.new()
	p_rect.size = Vector2(14.0, 14.0)
	p_col.shape = p_rect
	player.add_child(p_col)
	arena.add_child(player)

	var thug_scene: PackedScene = load("res://core/enemies/enemy_thug.tscn") as PackedScene
	var thug: EnemyThug = thug_scene.instantiate() as EnemyThug
	thug.position = Vector2(36.0, 0.0)
	thug.initial_facing = Vector2.LEFT
	arena.add_child(thug)

	await get_tree().physics_frame
	_assert_true(not bool(player.call("can_dash")), "Dash is locked at the beginning of the game")
	_assert_true(not bool(player.call("can_attack")), "Attack (Space) is locked outside thug combat")
	GameState.set_dev_mode(true)
	_assert_true(bool(player.call("can_dash")), "Player can dash when dev mode (P) is enabled")
	_assert_true(not bool(player.call("can_attack")), "Attack (Space) remains locked even in dev mode unless combat_enabled is true")
	GameState.set_flag("combat_enabled", true)
	_assert_true(bool(player.call("can_attack")), "Attack (Space) unlocks only when combat_enabled is true")
	GameState.set_flag("combat_enabled", false)

	_assert_true(dash_skill.duration >= 0.35, "Dash duration is extended for longer range")
	_assert_true(float(player.get("dash_speed")) < 420.0, "Dash speed is slower and smoother")
	_assert_true(float(player.get("dash_speed")) * dash_skill.duration > 120.0, "Dash covers over 120px distance")

	var dashed: bool = bool(player.call("start_dash", Vector2.RIGHT))
	_assert_true(dashed, "Player starts dash cleanly")
	_assert_true(SkillManager.is_skill_active("dash"), "SkillManager marks dash active during dash")
	_assert_true(not bool(player.call("can_dash")), "Player cannot dash again while dashing")

	await get_tree().create_timer(dash_skill.duration + 0.08).timeout
	_assert_true(thug.is_defeated(), "Dash deals instakill damage to EnemyThug along path")
	_assert_eq(thug.get_hp(), 0, "EnemyThug drops to 0 HP on dash hit")
	_assert_true(not bool(player.call("is_dashing")), "Dash finishes after duration")
	_assert_true(SkillManager.get_cooldown_remaining("dash") > 1.0, "SkillManager starts Dash cooldown after dash ends")
	_assert_true(float(player.call("get_dash_cooldown_remaining")) > 1.0, "Player reports positive Dash cooldown")
	_assert_true(not bool(player.call("can_dash")), "Player cannot dash while on cooldown")

	SkillManager._process(dash_skill.cooldown + 0.1)
	_assert_eq(SkillManager.get_cooldown_remaining("dash"), 0.0, "Dash cooldown expires cleanly")
	_assert_true(bool(player.call("can_dash")), "Player can dash again once cooldown ends")

	# Verify scaled player produces 1:1 global_scale sprite ghosts with distinct linked colors.
	var ghost_arena: Node2D = Node2D.new()
	add_child(ghost_arena)
	var scaled_player: CharacterBody2D = CharacterBody2D.new()
	scaled_player.scale = Vector2(1.5, 1.5)
	scaled_player.set_script(player_script)
	var scaled_anim: AnimatedSprite2D = AnimatedSprite2D.new()
	scaled_anim.name = "AnimatedSprite2D"
	scaled_anim.scale = Vector2(1.4, 1.4)
	scaled_anim.sprite_frames = load("res://core/player/player_sprite_frames.tres") as SpriteFrames
	scaled_anim.animation = &"run"
	scaled_player.add_child(scaled_anim)
	ghost_arena.add_child(scaled_player)
	await get_tree().process_frame
	scaled_player.call("_spawn_dash_trail_ghost")
	scaled_player.call("_spawn_dash_trail_ghost")
	var ghosts: Array[Sprite2D] = []
	for child: Node in ghost_arena.get_children():
		if child is Sprite2D:
			ghosts.append(child as Sprite2D)
	_assert_eq(ghosts.size(), 2, "Dash trail spawns Sprite2D ghosts in parent")
	if ghosts.size() >= 2:
		_assert_true(ghosts[0].global_scale.is_equal_approx(scaled_anim.global_scale), "Dash afterimage matches 1:1 player global_scale (%s vs %s)" % [str(ghosts[0].global_scale), str(scaled_anim.global_scale)])
		_assert_true(not ghosts[0].modulate.is_equal_approx(ghosts[1].modulate), "Consecutive dash afterimages cycle linked neon colors")
	ghost_arena.queue_free()

	arena.queue_free()
	await get_tree().process_frame

	# Verify all playable scenes share the full 8-frame looping player animations.
	for scene_path: String in [
		"res://node_2d.tscn",
		"res://levels/stage_1/street_scene.tscn",
		"res://levels/stage_1/park_scene.tscn",
		"res://levels/stage_2/stage2_alley_scene.tscn",
		"res://levels/stage_3/stage3_office_scene.tscn",
		"res://levels/stage_4/stage4_cafe_scene.tscn",
		"res://levels/stage_5/stage5_storm_scene.tscn",
	]:
		var packed_sc: PackedScene = load(scene_path) as PackedScene
		_assert_true(packed_sc != null, "%s loads for animation check" % scene_path)
		if packed_sc != null:
			var inst: Node = packed_sc.instantiate()
			var anim_sprite: AnimatedSprite2D = inst.get_node_or_null("CharacterBody2D/AnimatedSprite2D") as AnimatedSprite2D
			_assert_true(anim_sprite != null and anim_sprite.sprite_frames != null, "%s has player SpriteFrames" % scene_path)
			if anim_sprite != null and anim_sprite.sprite_frames != null:
				var sf: SpriteFrames = anim_sprite.sprite_frames
				var expected_counts: Dictionary = {&"idle": 6, &"walk": 8, &"run": 8}
				for anim_name: StringName in expected_counts.keys():
					var expected_cnt: int = int(expected_counts[anim_name])
					_assert_eq(sf.get_frame_count(anim_name), expected_cnt, "%s %s animation has all %d frames" % [scene_path, String(anim_name), expected_cnt])
					_assert_true(sf.get_animation_loop(anim_name), "%s %s animation loops cleanly" % [scene_path, String(anim_name)])
			inst.queue_free()
	# Verify defeated player (_hp <= 0) stays in &'fall' instead of reverting to idle in _physics_process.
	var fall_arena: Node2D = Node2D.new()
	add_child(fall_arena)
	var fall_player: CharacterBody2D = CharacterBody2D.new()
	fall_player.set_script(load("res://character_body_2d.gd") as Script)
	var fall_anim: AnimatedSprite2D = AnimatedSprite2D.new()
	fall_anim.name = "AnimatedSprite2D"
	fall_anim.sprite_frames = load("res://core/player/player_sprite_frames.tres") as SpriteFrames
	fall_player.add_child(fall_anim)
	fall_arena.add_child(fall_player)
	await get_tree().physics_frame
	fall_player.call("take_damage", 1)
	await get_tree().physics_frame
	_assert_eq(fall_anim.animation, &"fall", "Defeated player holds &'fall' animation across physics frames")
	fall_arena.queue_free()
	await get_tree().process_frame

func _test_music_playlist_and_location_banner() -> void:
	_reset_all()
	Director.busy = false

	# Verify playlist contains both bgm_daily_01 and bgm_daily_02 and loops 1 -> 2 -> 1.
	var playlist: Array[String] = AudioManager.get_playlist()
	_assert_eq(playlist.size(), 2, "AudioManager playlist has 2 tracks")
	_assert_eq(playlist[0], "res://assets/audio/bgm_daily_01.wav", "Playlist track 1 is bgm_daily_01.wav")
	_assert_eq(playlist[1], "res://assets/audio/bgm_daily_02.wav", "Playlist track 2 is bgm_daily_02.wav")

	AudioManager.start_playlist(0)
	_assert_eq(AudioManager.get_current_bgm_path(), "res://assets/audio/bgm_daily_01.wav", "Playlist starts on bgm_daily_01.wav")
	_assert_true(AudioManager.is_bgm_playing(), "bgm_daily_01 plays")

	AudioManager._on_bgm_finished()
	_assert_eq(AudioManager.get_current_bgm_path(), "res://assets/audio/bgm_daily_02.wav", "Finishing track 1 advances to bgm_daily_02.wav")
	_assert_true(AudioManager.is_bgm_playing(), "bgm_daily_02 plays")

	AudioManager._on_bgm_finished()
	_assert_eq(AudioManager.get_current_bgm_path(), "res://assets/audio/bgm_daily_01.wav", "Finishing track 2 loops back to bgm_daily_01.wav")

	# Verify place name translations and scene exports.
	_assert_eq(tr("LOC_KOST"), "Kos", "LOC_KOST translates to Kos")
	_assert_eq(tr("LOC_STREET"), "Jalanan", "LOC_STREET translates to Jalanan")
	_assert_eq(tr("LOC_PARK"), "Taman", "LOC_PARK translates to Taman")

	for pair: Array in [
		["res://node_2d.tscn", "LOC_KOST"],
		["res://levels/stage_1/street_scene.tscn", "LOC_STREET"],
		["res://levels/stage_1/park_scene.tscn", "LOC_PARK"],
	]:
		var sc: PackedScene = load(String(pair[0])) as PackedScene
		var inst: Node = sc.instantiate()
		_assert_eq(String(inst.get("location_name_key")), String(pair[1]), "%s sets location_name_key=%s" % [pair[0], pair[1]])
		inst.queue_free()

	# Verify Director location banner fades in smoothly without blocking input.
	Director.hide_location_banner()
	Director.show_location_banner("LOC_PARK")
	var banner: PanelContainer = Director.get_location_banner()
	var lbl: Label = Director.get_location_label()
	_assert_true(banner != null and banner.visible, "LocationBanner becomes visible when entering a place")
	_assert_eq(lbl.text, "Taman", "LocationBanner displays localized place name")
	_assert_true(not Director.busy, "LocationBanner does not block player movement")
	await get_tree().create_timer(0.3).timeout
	_assert_true(banner.modulate.a > 0.3, "LocationBanner fades in alpha")
	Director.hide_location_banner()
	_assert_true(not banner.visible, "hide_location_banner resets banner cleanly")

func _test_interact_animation_on_e_press() -> void:
	_reset_all()
	Director.busy = false

	var frames: SpriteFrames = load("res://core/player/player_sprite_frames.tres") as SpriteFrames
	_assert_true(frames != null and frames.has_animation(&"interact"), "player_sprite_frames.tres includes interact animation")
	if frames != null and frames.has_animation(&"interact"):
		_assert_eq(frames.get_frame_count(&"interact"), 6, "interact animation has all 6 frames")
		_assert_true(not frames.get_animation_loop(&"interact"), "interact animation plays once without looping")
		var tex0: Texture2D = frames.get_frame_texture(&"interact", 0)
		_assert_true(
			tex0 is AtlasTexture and (tex0 as AtlasTexture).atlas.resource_path.ends_with("assets/sprites/characters/protagonist_casual_spritesheet.png"),
			"interact frames use assets/sprites/characters/protagonist_casual_spritesheet.png"
		)
	if frames != null and frames.has_animation(&"attack"):
		var atk0: Texture2D = frames.get_frame_texture(&"attack", 0)
		_assert_true(
			atk0 is AtlasTexture and (atk0 as AtlasTexture).atlas.resource_path.ends_with("assets/sprites/characters/protagonist_casual_spritesheet.png"),
			"casual attack frames use unified assets/sprites/characters/protagonist_casual_spritesheet.png"
		)
	_assert_true(frames != null and frames.has_animation(&"attack_2") and frames.get_frame_count(&"attack_2") == 6, "player_sprite_frames.tres includes 6-frame attack_2 animation")
	_assert_true(frames != null and frames.has_animation(&"fall") and frames.get_frame_count(&"fall") == 6, "player_sprite_frames.tres includes 6-frame fall animation")

	for sf_path: String in [
		"res://core/player/player_sprite_frames.tres",
		"res://core/player/protagonist_interview_frames.tres",
		"res://core/player/protagonist_extra_frames.tres",
		"res://core/player/protagonist_casual_extra_frames.tres",
		"res://core/player/protagonist_casual_messy_frames.tres",
		"res://core/player/protagonist_formal_messy_frames.tres",
		"res://core/player/protagonist_casual_messy_extra_frames.tres",
		"res://core/player/protagonist_formal_messy_extra_frames.tres",
		"res://core/player/protagonist_casual_topeng_frames.tres",
		"res://core/player/protagonist_formal_topeng_frames.tres",
		"res://core/player/protagonist_casual_topeng_extra_frames.tres",
		"res://core/player/protagonist_formal_topeng_extra_frames.tres",
		"res://core/npc/hrd_sprite_frames.tres",
		"res://core/npc/office_npc_frames.tres",
		"res://core/npc/copet_sprite_frames.tres",
	]:
		var sf: SpriteFrames = load(sf_path) as SpriteFrames
		_assert_true(sf != null, "%s loads for atlas bounds check" % sf_path)
		if sf != null:
			for anim_name: StringName in sf.get_animation_names():
				for i: int in range(sf.get_frame_count(anim_name)):
					var at: AtlasTexture = sf.get_frame_texture(anim_name, i) as AtlasTexture
					_assert_true(at != null and at.atlas != null, "%s %s[%d] has valid AtlasTexture" % [sf_path, String(anim_name), i])
					if at != null and at.atlas != null:
						var sz: Vector2 = at.atlas.get_size()
						var r: Rect2 = at.region
						_assert_true(
							r.position.x >= 0.0 and r.position.y >= 0.0 and (r.position.x + r.size.x) <= sz.x and (r.position.y + r.size.y) <= sz.y,
							"%s %s[%d] region %s fits inside %s" % [sf_path, String(anim_name), i, str(r), str(sz)]
						)

	var pnpc_sc: Node2D = (load("res://core/npc/passing_npc.tscn") as PackedScene).instantiate() as Node2D
	var pnpc_anim: AnimatedSprite2D = pnpc_sc.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	_assert_true(pnpc_anim != null and pnpc_anim.sprite_frames != null, "passing_npc.tscn has SpriteFrames")
	if pnpc_anim != null and pnpc_anim.sprite_frames != null:
		var psf: SpriteFrames = pnpc_anim.sprite_frames
		for anim_name: StringName in psf.get_animation_names():
			for i: int in range(psf.get_frame_count(anim_name)):
				var at: AtlasTexture = psf.get_frame_texture(anim_name, i) as AtlasTexture
				if at != null and at.atlas != null:
					var sz: Vector2 = at.atlas.get_size()
					var r: Rect2 = at.region
					_assert_true(
						r.position.x >= 0.0 and r.position.y >= 0.0 and (r.position.x + r.size.x) <= sz.x and (r.position.y + r.size.y) <= sz.y,
						"passing_npc.tscn %s[%d] region %s fits inside %s" % [String(anim_name), i, str(r), str(sz)]
					)
	pnpc_sc.queue_free()

	var packed: PackedScene = load("res://node_2d.tscn") as PackedScene
	var scene_root: Node2D = packed.instantiate() as Node2D
	add_child(scene_root)
	await get_tree().process_frame
	await get_tree().process_frame
	Director.busy = false

	var player: CharacterBody2D = scene_root.get_node_or_null("CharacterBody2D") as CharacterBody2D
	var anim: AnimatedSprite2D = scene_root.get_node_or_null("CharacterBody2D/AnimatedSprite2D") as AnimatedSprite2D
	var interactor: PlayerInteractor = scene_root.get_node_or_null("CharacterBody2D/PlayerInteractor") as PlayerInteractor
	var kunci: GroundItem = scene_root.get_node_or_null("KunciKost") as GroundItem

	# Move player slightly to the right of KunciKost and simulate pressing E.
	player.global_position = kunci.global_position + Vector2(14.0, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	_assert_eq(interactor.get_current_target(), kunci, "PlayerInteractor targets KunciKost before E press")

	var e_press: InputEventAction = InputEventAction.new()
	e_press.action = &"interact"
	e_press.pressed = true
	interactor._unhandled_input(e_press)

	_assert_true(bool(player.call("is_interacting")), "Pressing E starts interact animation")
	_assert_eq(anim.animation, &"interact", "AnimatedSprite2D switches to interact animation")
	_assert_true(anim.flip_h, "Player faces left toward KunciKost when interacting")
	_assert_eq(GameState.get_item_count("kunci_kost"), 1, "E press triggers KunciKost collection")

	# Wait for 8-frame interact clip (8 / 20 = 0.40s) to finish cleanly.
	await get_tree().create_timer(0.48).timeout
	_assert_true(not bool(player.call("is_interacting")), "Interact state clears after animation completes")
	_assert_eq(anim.animation, &"idle", "Player returns to idle animation after interact finishes")

	scene_root.queue_free()
	await get_tree().process_frame

func _test_prolog_storyline_assets_and_flow() -> void:
	_reset_all()
	Director.busy = false

	# 1. Verify Prolog translations and CV naming.
	_assert_eq(tr("ITEM_BERKAS_LAMARAN"), "CV", "CV item display name translates to CV")
	_assert_eq(tr("QUEST_P2_TITLE"), "Dokumen Ketinggalan", "Prolog step 2 quest title loaded")
	_assert_eq(tr("QUEST_P3_TITLE"), "Ambil Dokumen", "Prolog step 3 quest title loaded")
	_assert_eq(tr("QUEST_P8_TITLE"), "Pagi yang Sama (Masa Lalu)", "Prolog step 8 quest title loaded")
	_assert_eq(tr("LOC_OFFICE"), "Kantor Bos", "Boss office location name loaded")
	_assert_eq(tr("LOC_OFFICE_WORK"), "Ruang Kerja", "Workspace location name loaded")

	# 2. Verify CV uses bottom-right small paper in prop_room_objects_sheet.png and Trash uses it.
	var cv_tex: AtlasTexture = load("res://assets/sprites/props/prop_cv_paper.tres") as AtlasTexture
	_assert_true(cv_tex != null and cv_tex.atlas.resource_path.ends_with("assets/sprites/props/prop_room_objects_sheet.png"), "CV uses assets/sprites/props/prop_room_objects_sheet.png")
	if cv_tex != null:
		_assert_eq(cv_tex.region, Rect2(38, 86, 20, 20), "CV crops paper icon from prop_room_objects_sheet.png")

	var trash_packed: PackedScene = load("res://core/interaction/trash_pile.tscn") as PackedScene
	var trash_inst: TrashPile = trash_packed.instantiate() as TrashPile
	var trash_sprite: Sprite2D = trash_inst.get_node_or_null("Sprite2D") as Sprite2D
	_assert_true(trash_sprite != null and trash_sprite.texture.resource_path.ends_with("assets/sprites/props/prop_room_objects_sheet.png"), "TrashPile uses assets/sprites/props/prop_room_objects_sheet.png")
	trash_inst.queue_free()

	# 3. Verify CV unlocks after street cutscene while Trash remains locked until park cutscene.
	var kos_packed: PackedScene = load("res://node_2d.tscn") as PackedScene
	var kos: Node2D = kos_packed.instantiate() as Node2D
	add_child(kos)
	await get_tree().process_frame
	await get_tree().process_frame
	Director.busy = false

	var player: Node2D = kos.get_node_or_null("CharacterBody2D") as Node2D
	var berkas: GroundItem = kos.get_node_or_null("BerkasLamaran") as GroundItem
	var kasur: Interactable = kos.get_node_or_null("Kasur") as Interactable
	var pintu: RoomExitDoor = kos.get_node_or_null("PintuKamar") as RoomExitDoor
	var trashes: Array[TrashPile] = []
	for c: Node in kos.get_children():
		if c is TrashPile:
			trashes.append(c as TrashPile)

	_assert_true(not berkas.can_interact(player), "CV locked before street cutscene")
	_assert_true(not trashes[0].can_interact(player), "Trash locked before street & park cutscenes")
	_assert_true(not kasur.can_interact(player), "Bed sleep locked before room cleaning")

	# Simulate Step 2 street cutscene done -> CV unlocks, Trash still locked!
	GameState.set_flag("street_cutscene_done", true)
	_assert_true(berkas.can_interact(player), "CV unlocks after street cutscene")
	_assert_true(not trashes[0].can_interact(player), "Trash still locked after street cutscene before park cutscene")

	# Verify player can stand right in front of the desk and target CV via PlayerInteractor.
	var interactor: PlayerInteractor = kos.get_node_or_null("CharacterBody2D/PlayerInteractor") as PlayerInteractor
	player.global_position = Vector2(138.0, 294.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	_assert_eq(interactor.get_current_target(), berkas, "Player standing in front of desk targets CV via PlayerInteractor")

	# Step 3: Collect CV -> unlocks PintuKamar for prolog_3_ambil_dokumen (requires formal outfit + CV).
	GameState.set_outfit("formal")
	QuestManager.complete_quest("prolog_0_ganti_baju")
	QuestManager.complete_quest("level_1_persiapan")
	QuestManager.start_quest_by_id("prolog_3_ambil_dokumen")
	var gate_before_cv: Dictionary = pintu.custom_gate.call()
	_assert_true(not bool(gate_before_cv.get("allowed", true)), "PintuKamar blocks exit in Step 3 before CV collected")
	berkas.interact(player)
	await get_tree().create_timer(0.22).timeout
	var gate_after_cv: Dictionary = pintu.custom_gate.call()
	_assert_true(bool(gate_after_cv.get("allowed", false)), "PintuKamar allows exit in Step 3 after CV collected in formal outfit")

	# Simulate Step 5 park cutscene done -> Trash unlocks, Step 6 cleaning -> Bed unlocks!
	GameState.set_flag("park_cutscene_done", true)
	QuestManager.complete_quest("prolog_3_ambil_dokumen")
	QuestManager.start_quest_by_id("side_bersihin_sampah")
	_assert_true(trashes[0].can_interact(player), "Trash unlocks after park cutscene")
	for t: TrashPile in trashes:
		t.interact(player)
	await get_tree().create_timer(0.22).timeout
	_assert_true(QuestManager.is_quest_completed("side_bersihin_sampah"), "All 3 trashes cleaned in Step 6")
	_assert_true(bool(GameState.get_flag("room_cleaned_done", false)), "room_cleaned_done flag set after cleaning")
	_assert_true(QuestManager.is_quest_active("prolog_7_tidur"), "prolog_7_tidur quest starts after cleaning")
	_assert_true(kasur.can_interact(player), "Kasur sleep interactable unlocks after cleaning")

	kos.queue_free()
	await get_tree().process_frame

	# 4. Verify Step 8 past state restores messy trash, key, and CV on room reload.
	GameState.set_flag("in_past", true)
	GameState.set_flag("past_wakeup_done", true)
	GameState.set_flag("collected_kunci_kost", false)
	GameState.set_flag("collected_berkas_lamaran", false)
	GameState.remove_item("kunci_kost", GameState.get_item_count("kunci_kost"))
	GameState.remove_item("berkas_lamaran", GameState.get_item_count("berkas_lamaran"))

	var kos_past: Node2D = kos_packed.instantiate() as Node2D
	add_child(kos_past)
	await get_tree().process_frame
	await get_tree().process_frame
	Director.busy = false

	var past_trashes: int = 0
	for c: Node in kos_past.get_children():
		if c is TrashPile:
			past_trashes += 1
			_assert_true(not (c as TrashPile).can_interact(null), "Past morning trash is scenery-only while rushing to interview")
	_assert_eq(past_trashes, 3, "Past morning restores 3 visible trash piles in the messy room")
	_assert_true(kos_past.get_node_or_null("KunciKost") != null, "Past morning restores KunciKost on the floor")
	var past_cv: GroundItem = kos_past.get_node_or_null("BerkasLamaran") as GroundItem
	_assert_true(past_cv != null and past_cv.can_interact(null), "Past morning restores CV and allows immediate collection")

	kos_past.queue_free()
	await get_tree().process_frame

	# 5. Verify shader warp + blue-ish effect + screen flash transition for going to past and going back to future.
	await Director.play_time_travel_surge(true)
	var warp_rect: ColorRect = Director.get_time_warp_rect()
	var blue_rect: ColorRect = Director.get_time_blue_rect()
	var flash_rect: ColorRect = Director.get_time_flash_rect()
	_assert_true(warp_rect != null and warp_rect.material is ShaderMaterial and warp_rect.visible, "Past transition activates TimeWarpShader material")
	_assert_true(blue_rect != null and blue_rect.visible and blue_rect.color.b > blue_rect.color.r, "Past transition displays blue-ish overlay")
	_assert_true(flash_rect != null and flash_rect.visible and flash_rect.modulate.a >= 0.95, "Past transition triggers full screen flash")
	await Director.fade_in()
	_assert_true(not warp_rect.visible and not blue_rect.visible and not flash_rect.visible, "Time travel overlay clears cleanly after fade_in")

	await Director.play_time_travel_surge(false)
	_assert_true(warp_rect.visible, "Future transition activates TimeWarpShader material")
	_assert_true(blue_rect.visible and blue_rect.color.b > blue_rect.color.r, "Future transition displays blue-ish overlay")
	_assert_true(flash_rect.visible and flash_rect.modulate.a >= 0.95, "Future transition triggers full screen flash")
	await Director.fade_in()
	Director.busy = false

	# 6. Verify Street, Park Butterfly, Boss Office, and Workspace Epilogue scene assets.
	var street_sc: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	_assert_true(street_sc.get_node_or_null("PintuKantor") != null, "StreetScene has PintuKantor office entrance")
	_assert_true(street_sc.get_node_or_null("SpawnFromOffice") != null, "StreetScene has SpawnFromOffice marker")
	var street_back_wall: CollisionShape2D = street_sc.get_node_or_null("StreetWalls/BackWall") as CollisionShape2D
	_assert_true(street_back_wall != null and (street_back_wall.position.y + (street_back_wall.shape as RectangleShape2D).size.y * 0.5) >= 254.0, "StreetScene BackWall keeps player on sidewalk/road away from building fronts")
	street_sc.queue_free()

	var park_sc: Node2D = (load("res://levels/stage_1/park_scene.tscn") as PackedScene).instantiate() as Node2D
	var bfly: AnimatedSprite2D = park_sc.get_node_or_null("AngelButterfly") as AnimatedSprite2D
	_assert_true(bfly != null and bfly.sprite_frames != null and bfly.sprite_frames.get_frame_count(&"fly") == 8, "ParkScene has 8-frame AngelButterfly")
	if bfly != null and bfly.sprite_frames != null:
		var b_tex: AtlasTexture = bfly.sprite_frames.get_frame_texture(&"fly", 0) as AtlasTexture
		_assert_true(b_tex != null and b_tex.atlas.resource_path.ends_with("entity_angel_butterfly_spritesheet.png"), "AngelButterfly uses entity_angel_butterfly_spritesheet.png")
	var bench_spot: Marker2D = park_sc.get_node_or_null("BenchSpot") as Marker2D
	_assert_true(bench_spot != null and is_equal_approx(bench_spot.position.y, 287.0), "Park BenchSpot aligns sitting character with bench seat and sidewalk")
	for bench_name: String in ["ParkBench1", "ParkBench2", "ParkBench3"]:
		var bench_node: Sprite2D = park_sc.get_node_or_null("SceneObjects/" + bench_name) as Sprite2D
		_assert_true(bench_node != null and is_equal_approx(bench_node.position.y, 277.0), "ParkScene has SceneObjects/%s at y=277" % bench_name)
	var copet_park: Node2D = park_sc.get_node_or_null("CopetActor") as Node2D
	var passer1_park: Node2D = park_sc.get_node_or_null("PassingNPCs/PejalanTaman1") as Node2D
	_assert_true(copet_park != null and copet_park.z_index == 0, "Park CopetActor shares z_index 0 for Y-sorting behind benches")
	_assert_true(passer1_park != null and passer1_park.position.y < 277.0, "Park PejalanTaman1 walks behind benches (y < 277)")
	park_sc.queue_free()

	# Verify bedroom edge boundaries keep player sprites within floor bounds.
	var bounds_kos: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	var left_wall: CollisionShape2D = bounds_kos.get_node_or_null("RoomWalls/LeftWall") as CollisionShape2D
	var right_wall: CollisionShape2D = bounds_kos.get_node_or_null("RoomWalls/RightWall") as CollisionShape2D
	var front_wall: CollisionShape2D = bounds_kos.get_node_or_null("RoomWalls/FrontWall") as CollisionShape2D
	_assert_true(left_wall != null and (left_wall.position.x + (left_wall.shape as RectangleShape2D).size.x * 0.5) >= 108.0, "Bedroom LeftWall keeps player sprite inside left border")
	_assert_true(right_wall != null and (right_wall.position.x - (right_wall.shape as RectangleShape2D).size.x * 0.5) <= 528.0, "Bedroom RightWall keeps player sprite inside right border")
	_assert_true(front_wall != null and (front_wall.position.y - (front_wall.shape as RectangleShape2D).size.y * 0.5) <= 304.0, "Bedroom FrontWall keeps player boots inside floor border")
	bounds_kos.queue_free()

	var boss_sc: Node2D = (load("res://levels/stage_1/office_boss_scene.tscn") as PackedScene).instantiate() as Node2D
	var boss_bg: Sprite2D = boss_sc.get_node_or_null("Background") as Sprite2D
	var boss_anim: AnimatedSprite2D = boss_sc.get_node_or_null("BossSprite") as AnimatedSprite2D
	var boss_cam: Camera2D = boss_sc.get_node_or_null("Camera2D") as Camera2D
	_assert_true(boss_bg != null and boss_bg.texture.resource_path.ends_with("bg_office_boss.png"), "OfficeBossScene uses bg_office_boss.png")
	_assert_true(boss_cam != null, "OfficeBossScene has Camera2D for cinematic zoom cutscenes")
	_assert_true(boss_anim != null and boss_anim.sprite_frames != null and boss_anim.sprite_frames.has_animation(&"idle_sit"), "BossSprite has idle_sit animation")
	if boss_anim != null and boss_anim.sprite_frames != null:
		var boss_tex: AtlasTexture = boss_anim.sprite_frames.get_frame_texture(&"idle_sit", 0) as AtlasTexture
		_assert_true(boss_tex != null and boss_tex.atlas.resource_path.ends_with("assets/sprites/characters/npc_hrd.png"), "BossSprite uses npc_hrd.png")
	boss_sc.queue_free()

	var ws_sc: Node2D = (load("res://levels/stage_1/office_workspace_scene.tscn") as PackedScene).instantiate() as Node2D
	var ws_bg: Sprite2D = ws_sc.get_node_or_null("Background") as Sprite2D
	var ws_cam: Camera2D = ws_sc.get_node_or_null("Camera2D") as Camera2D
	_assert_true(ws_bg != null and ws_bg.texture.resource_path.ends_with("bg_office_workspace_morning.png"), "OfficeWorkspaceScene uses bg_office_workspace_morning.png")
	_assert_true(ws_cam != null, "OfficeWorkspaceScene has Camera2D for epilogue zoom")
	for desk_name: String in ["OfficeDesk1", "OfficeDesk2", "OfficeDesk3"]:
		var ws_desk: Sprite2D = ws_sc.get_node_or_null("SceneObjects/" + desk_name) as Sprite2D
		_assert_true(ws_desk != null and is_equal_approx(ws_desk.position.y, 283.0), "OfficeWorkspaceScene has SceneObjects/%s at y=283" % desk_name)
	ws_sc.queue_free()

	# Verify Director cinematic camera zoom/clamp/reset helpers.
	var cam_host: Node2D = Node2D.new()
	cam_host.position = Vector2(220.0, 290.0)
	add_child(cam_host)
	var test_cam: Camera2D = Camera2D.new()
	test_cam.limit_left = 0
	test_cam.limit_top = 0
	test_cam.limit_right = 640
	test_cam.limit_bottom = 320
	cam_host.add_child(test_cam)
	await get_tree().process_frame
	Director.snap_camera_focus(test_cam, Vector2(268.0, 280.0), Vector2(2.0, 2.0))
	_assert_true(test_cam.top_level, "snap_camera_focus detaches camera cleanly")
	_assert_eq(test_cam.zoom, Vector2(2.0, 2.0), "snap_camera_focus applies zoom cleanly")
	_assert_true(test_cam.global_position.y <= 240.0 + 0.01, "snap_camera_focus clamps position within bottom limit")
	await Director.focus_camera(test_cam, Vector2(320.0, 200.0), Vector2(1.5, 1.5), 0.12)
	_assert_true(is_equal_approx(test_cam.zoom.x, 1.5), "focus_camera tweens zoom smoothly")
	await Director.reset_camera(test_cam, cam_host, 0.12)
	_assert_true(not test_cam.top_level, "reset_camera reattaches camera to parent")
	_assert_eq(test_cam.zoom, Vector2.ONE, "reset_camera restores 1.0 zoom")
	_assert_eq(test_cam.position, Vector2.ZERO, "reset_camera restores local offset")
	cam_host.queue_free()
	await get_tree().process_frame

	# 7. Verify DialogueBox loads boss, mc, and butterfly portraits.
	_reset_all()
	_assert_true(DialogueManager.start_dialogue("prolog_park_butterfly"), "Butterfly dialogue starts cleanly")
	var dlg_box: DialogueBox = DialogueManager._box
	_assert_true(dlg_box != null and dlg_box.portrait_frame.visible and dlg_box.portrait_rect.texture != null, "DialogueBox displays butterfly portrait")
	DialogueManager.close_dialogue()
	_assert_true(DialogueManager.start_dialogue("prolog_office_accepted"), "Accepted interview dialogue starts cleanly")
	_assert_true(dlg_box != null and dlg_box.portrait_frame.visible and dlg_box.portrait_rect.texture != null, "DialogueBox displays boss portrait")
	DialogueManager.close_dialogue()

	# 8. Verify cutscene run animation override does not get reset to idle while input is locked.
	var kos_anim_test: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_anim_test)
	await get_tree().process_frame
	Director.busy = true
	var cut_player: CharacterBody2D = kos_anim_test.get_node_or_null("CharacterBody2D") as CharacterBody2D
	var cut_anim: AnimatedSprite2D = kos_anim_test.get_node_or_null("CharacterBody2D/AnimatedSprite2D") as AnimatedSprite2D
	cut_player.call("set_cutscene_animation", &"run", false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_assert_eq(cut_anim.animation, &"run", "Cutscene run animation stays active across physics frames without sliding in idle")
	cut_player.call("clear_cutscene_animation")
	await get_tree().physics_frame
	_assert_eq(cut_anim.animation, &"idle", "Clearing cutscene animation restores idle")
	Director.busy = false
	kos_anim_test.queue_free()
	await get_tree().process_frame

func _test_stage1_copet_storyline_and_assets() -> void:
	_reset_all()
	Director.busy = false

	# 1. Verify translations, quests, and dialogues for Stage 1 - Copet.
	_assert_eq(tr("TIMESKIP_2_WEEKS"), "2 Minggu Kemudian...", "Stage 1 timeskip banner translates cleanly")
	_assert_eq(tr("QUEST_S1_1_TITLE"), "Pulang ke Kos", "Stage 1-1 quest title loaded")
	_assert_eq(tr("QUEST_S1_2_TITLE"), "Uang Bulanan Hilang", "Stage 1-2 quest title loaded")
	_assert_eq(tr("QUEST_S1_3_TITLE"), "Tangkap si Copet", "Stage 1-3 quest title loaded")
	_assert_eq(tr("QUEST_S1_4_TITLE"), "Kembali Lagi ke Taman", "Stage 1-4 quest title loaded")
	_assert_eq(tr("QUEST_S1_5_TITLE"), "Kejar & Tangkap Copet!", "Stage 1-5 quest title loaded")
	_assert_eq(tr("QUEST_S1_6_TITLE"), "Makan Malam di Minimarket", "Stage 1-6 quest title loaded")
	_assert_eq(GameState.get_item_display_name("uang_gaji"), "Amplop Gaji", "Salary item name translates cleanly")
	_assert_eq(GameState.get_item_display_name("uang_upah"), "Uang Upah", "Reward item name translates cleanly")
	_assert_eq(GameState.get_item_display_name("makanan_hangat"), "Roti Hangat", "Warm food item name translates cleanly")

	for qid: String in [
		"stage1_1_pulang_kos",
		"stage1_2_uang_ilang",
		"stage1_3_kejar_copet_1",
		"stage1_4_rewind_lagi",
		"stage1_5_kejar_copet_2",
		"stage1_6_beli_makan",
	]:
		_assert_true(QuestManager.get_quest_data(qid) != null, "QuestManager loads %s.tres" % qid)

	for dlg_id: String in [
		"prolog_ending_chat_notif",
		"stage1_park_payday",
		"stage1_kos_ibu_nagih",
		"stage1_park_disguise_intro",
		"stage1_park_unlock_run",
		"stage1_park_caught",
		"stage1_minimarket_ending",
	]:
		_assert_true(DialogueManager.has_dialogue(dlg_id), "DialogueManager loads %s" % dlg_id)

	# 2. Verify Stage 1 SpriteFrames and DialogueBox portraits (ibu_kos, copet, korban).
	var ibu_sf: SpriteFrames = load("res://core/npc/ibu_kos_sprite_frames.tres") as SpriteFrames
	var copet_sf: SpriteFrames = load("res://core/npc/copet_sprite_frames.tres") as SpriteFrames
	var korban_sf: SpriteFrames = load("res://core/npc/korban_sprite_frames.tres") as SpriteFrames
	_assert_true(ibu_sf != null and ibu_sf.get_frame_count(&"idle") == 6, "Ibu Kos SpriteFrames has 6 idle frames")
	_assert_true(copet_sf != null and copet_sf.get_frame_count(&"run") == 6, "Copet SpriteFrames has 6 run frames")
	_assert_true(korban_sf != null and korban_sf.get_frame_count(&"walk") == 6, "Korban SpriteFrames has 6 walk frames")

	_assert_true(DialogueManager.start_dialogue("stage1_kos_ibu_nagih"), "Ibu Kos dialogue opens cleanly")
	var dlg_box: DialogueBox = DialogueManager._box
	_assert_true(dlg_box != null and dlg_box.portrait_frame.visible and dlg_box.portrait_rect.texture != null, "DialogueBox displays Ibu Kos portrait")
	DialogueManager.close_dialogue()
	_assert_true(DialogueManager.start_dialogue("stage1_park_caught"), "Copet dialogue opens cleanly")
	_assert_true(dlg_box != null and dlg_box.portrait_frame.visible and dlg_box.portrait_rect.texture != null, "DialogueBox displays Copet portrait")
	DialogueManager.close_dialogue()
	_assert_true(DialogueManager.start_dialogue("stage1_park_reward"), "Korban dialogue opens cleanly")
	_assert_true(dlg_box != null and dlg_box.portrait_frame.visible and dlg_box.portrait_rect.texture != null, "DialogueBox displays Korban portrait")
	DialogueManager.close_dialogue()

	# 3. Verify OfficeWorkspaceScene has Stage 1 continuation button & Director has TimeskipLabel.
	_assert_true(Director.get_node_or_null("TimeskipLabel") != null, "Director has TimeskipLabel for 2-week timeskip")
	var ws_sc: Node2D = (load("res://levels/stage_1/office_workspace_scene.tscn") as PackedScene).instantiate() as Node2D
	_assert_true(ws_sc.get_node_or_null("EndOverlay/EndPanel/Margin/VBox/BtnNextStage") != null, "OfficeWorkspaceScene has BtnNextStage button")
	ws_sc.queue_free()

	# 4. Verify ParkScene Stage 1 actors (CopetActor, KorbanActor, NewspaperProp) & Stage 1-1 keeps MC on BenchSpot.
	var park_sc: Node2D = (load("res://levels/stage_1/park_scene.tscn") as PackedScene).instantiate() as Node2D
	_assert_true(park_sc.get_node_or_null("CopetActor/CatchArea") != null, "ParkScene has CopetActor and CatchArea")
	_assert_true(park_sc.get_node_or_null("KorbanActor") != null, "ParkScene has KorbanActor")
	_assert_true(park_sc.get_node_or_null("CharacterBody2D/SitSprite/NewspaperProp") != null, "ParkScene has NewspaperProp disguise on SitSprite")
	park_sc.queue_free()

	GameState.start_stage_1(1)
	Director.next_spawn = "SpawnFromStreet"
	var park_s1_1: Node2D = (load("res://levels/stage_1/park_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(park_s1_1)
	await get_tree().process_frame
	var s1_1_player: Node2D = park_s1_1.get_node_or_null("CharacterBody2D") as Node2D
	var s1_1_bench: Marker2D = park_s1_1.get_node_or_null("BenchSpot") as Marker2D
	_assert_true(s1_1_player != null and s1_1_bench != null and s1_1_player.global_position.distance_to(s1_1_bench.global_position) < 4.0, "Stage 1-1 ParkScene keeps MC on BenchSpot instead of SpawnFromStreet")
	DialogueManager.close_dialogue()
	Director.busy = false
	Director.next_spawn = ""
	park_s1_1.queue_free()
	await get_tree().process_frame

	# 5. Verify Stage 1 Bedroom Phase 2 & Phase 6 configuration + Run skill unlock.
	GameState.start_stage_1(2)
	_assert_true(GameState.is_stage_1_active(), "start_stage_1 activates Stage 1 mode")
	_assert_eq(GameState.get_stage_1_phase(), 2, "Stage 1 starts at requested phase")
	_assert_true(not GameState.can_run(), "Run remains locked before Stage 1 Step 5")

	var kos_s1: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_s1)
	await get_tree().process_frame
	_assert_true(kos_s1.get_node_or_null("IbuKosActor") != null, "Bedroom has IbuKosActor for Stage 1")
	var s1_trash_count: int = 0
	for child: Node in kos_s1.get_children():
		if child is TrashPile:
			s1_trash_count += 1
	_assert_eq(s1_trash_count, 0, "Stage 1 bedroom stays clean with 0 trash piles")
	var s1_kasur: Interactable = kos_s1.get_node_or_null("Kasur") as Interactable
	_assert_eq(s1_kasur.required_flag, "stage1_kos_knock_done", "Stage 1 Phase 2 gates bed behind Ibu Kos knock scene")
	kos_s1.queue_free()
	await get_tree().process_frame

	# Phase 6: Run unlocked, Street night minimarket highlighted and interactive.
	GameState.start_stage_1(6)
	_assert_true(GameState.can_run(), "Stage 1 Phase 6 has Run skill unlocked")
	_assert_true(GameState.has_item("uang_gaji", 1) and GameState.has_item("uang_upah", 1), "Stage 1 Phase 6 holds salary and reward money")
	QuestManager.start_quest_by_id("stage1_6_beli_makan")
	QuestManager.notify_object_interacted("pintu_keluar_minimarket")

	var street_s1: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(street_s1)
	await get_tree().process_frame
	var night_mod: CanvasModulate = street_s1.get_node_or_null("NightModulate") as CanvasModulate
	var minimarket: RoomExitDoor = street_s1.get_node_or_null("PintuMinimarket") as RoomExitDoor
	var kantor_door: RoomExitDoor = street_s1.get_node_or_null("PintuKantor") as RoomExitDoor
	_assert_true(night_mod != null and night_mod.color.b > night_mod.color.r, "Stage 1 Phase 6 applies night blue lighting to StreetScene")
	_assert_true(minimarket != null and minimarket.custom_marker_check.call(), "PintuMinimarket shows objective marker when heading to buy dinner")
	_assert_true(kantor_door != null and not bool(kantor_door.custom_gate.call().get("allowed", true)), "PintuKantor blocks entry during Stage 1 night")
	_assert_true(street_s1.get_node_or_null("CopetActor/CatchArea") != null, "StreetScene has CopetActor and CatchArea for street pursuit")
	_assert_true(street_s1.get_node_or_null("KorbanActor") != null, "StreetScene has KorbanActor for catch-up scene")
	street_s1.queue_free()
	await get_tree().process_frame

func _test_dialogue_integrity_and_simple_choices() -> void:
	_reset_all()
	Director.busy = false

	# 1. All dialogue blocks must resolve every translation key and next_id reference cleanly.
	var issues: Array[String] = DialogueManager.validate_all_dialogues()
	_assert_true(issues.is_empty(), "All dialogue keys and next_id references are valid (%s)" % str(issues))

	# 2. Every choice must be a single simple word and expand into a complete MC line in next_id.
	var choice_count: int = 0
	for block_id: String in DialogueManager.get_all_dialogue_ids():
		var block: Dictionary = DialogueManager.get_dialogue_block(block_id)
		var lines: Array = block.get("lines", []) as Array if block.get("lines", []) is Array else []
		for line_var: Variant in lines:
			if not (line_var is Dictionary):
				continue
			var line: Dictionary = line_var as Dictionary
			var choices: Array = line.get("choices", []) as Array if line.get("choices", []) is Array else []
			for ch_var: Variant in choices:
				if not (ch_var is Dictionary):
					continue
				choice_count += 1
				var ch: Dictionary = ch_var as Dictionary
				var ch_key: String = String(ch.get("text", ""))
				var ch_text: String = GameState.translate_key(ch_key).strip_edges()
				_assert_true(not ch_text.is_empty() and not ch_text.contains(" "), "Choice '%s' (%s) is a single simple word" % [ch_text, ch_key])
				var next_id: String = String(ch.get("next_id", ""))
				_assert_true(DialogueManager.has_dialogue(next_id), "Choice '%s' points to existing block '%s'" % [ch_key, next_id])
				if DialogueManager.has_dialogue(next_id):
					var next_lines: Array = DialogueManager.get_dialogue_block(next_id).get("lines", []) as Array
					_assert_true(not next_lines.is_empty(), "Choice target '%s' has response lines" % next_id)
					if not next_lines.is_empty() and next_lines[0] is Dictionary:
						var first_line: Dictionary = next_lines[0] as Dictionary
						_assert_eq(String(first_line.get("speaker", "")), "SPEAKER_MC", "Choice target '%s' starts with MC speaking complete line" % next_id)
						var full_line: String = GameState.translate_key(String(first_line.get("text", "")))
						_assert_true(full_line.length() > ch_text.length(), "Choice target '%s' expands simple word into complete sentence" % next_id)
	_assert_true(choice_count >= 4, "Verified all dialogue choices (%d found)" % choice_count)

	# 3. Verify DialogueBox pre_delay displays thinking dots ('.' -> '..' -> '...') before revealing text.
	var box: DialogueBox = DialogueManager._box
	_assert_true(box != null, "DialogueBox instance exists")
	if box != null:
		box.show_line("Raka", "Sebentar, ya.", "mc", [], 1.0)
		_assert_eq(box.body_label.text, ".", "DialogueBox starts pre_delay with single thinking dot")
		box._process(0.45)
		_assert_eq(box.body_label.text, "..", "DialogueBox advances thinking dots to '..'")
		box._process(0.30)
		_assert_eq(box.body_label.text, "...", "DialogueBox advances thinking dots to '...'")
		box._process(0.25)
		_assert_eq(box.body_label.text, "Sebentar, ya.", "DialogueBox switches to actual line when pre_delay finishes")
		box._process(0.10)
		_assert_true(box.body_label.visible_characters > 0, "DialogueBox starts revealing text after pre_delay elapses")
		box._finish_typing()
		_assert_eq(box.body_label.visible_characters, -1, "DialogueBox finishes typing cleanly")
		box.hide_box()

	# 4. Verify Director emote and camera shake helpers run cleanly without errors.
	var fx_host: Node2D = Node2D.new()
	var fx_actor: Node2D = Node2D.new()
	var fx_cam: Camera2D = Camera2D.new()
	fx_host.add_child(fx_actor)
	fx_host.add_child(fx_cam)
	add_child(fx_host)
	Director.show_actor_emote(fx_actor, "?", 0.2)
	Director.shake_camera(fx_cam, 3.0, 0.12)
	_assert_true(fx_host.get_child_count() >= 3, "Director.show_actor_emote attaches emote label cleanly")
	_assert_true(fx_cam.has_meta("_shake_tween"), "Director.shake_camera starts camera shake tween")
	fx_host.queue_free()

func _test_stage2_laura_storyline_and_combat() -> void:
	_reset_all()
	Director.busy = false

	# 1. Verify Stage 2 quests, dialogues, and translations.
	for qid: String in [
		"stage2_1_periksa_suara",
		"stage2_2_hadapi_preman",
		"stage2_3_persiapan",
		"stage2_4_selamatkan_laura",
		"stage2_5_istirahat",
	]:
		_assert_true(QuestManager.get_quest_data(qid) != null, "QuestManager loads %s.tres" % qid)

	for dlg_id: String in [
		"stage2_minimarket_scream_1",
		"stage2_minimarket_scream_2",
		"stage2_alley_fail_intro",
		"stage2_alley_fail_defeated",
		"stage2_alley_fail_after",
		"stage2_kos_prep_intro",
		"stage2_kos_got_paperbag_first",
		"stage2_kos_got_bat_first",
		"stage2_kos_got_paperbag_last",
		"stage2_kos_got_bat_last",
		"stage2_kos_ready_rewind",
		"stage2_alley_fight_intro",
		"stage2_alley_boss_cue",
		"stage2_laura_after_1",
		"stage2_laura_after_2",
		"stage2_kos_sleep_outro",
	]:
		_assert_true(DialogueManager.has_dialogue(dlg_id), "DialogueManager loads %s" % dlg_id)

	_assert_eq(GameState.get_item_display_name("paper_bag"), "Paper Bag", "Paper bag translates cleanly")
	_assert_eq(GameState.get_item_display_name("baseball_bat"), "Tongkat Baseball", "Baseball bat translates cleanly")
	_assert_eq(tr("QUEST_S2_4_TITLE"), "Selamatkan Laura", "Stage 2-4 quest title loaded")

	# 1b. Verify Stage 2 Phase 1 interrupts before food purchase (no makanan_hangat added).
	GameState.start_stage_2(1)
	_assert_true(not GameState.has_item("makanan_hangat", 1), "Stage 2 Phase 1 starts before MC buys food")

	# 2. Verify SpriteFrames and DialogueBox portraits for Stage 2.
	var p_sf: SpriteFrames = load("res://core/player/player_sprite_frames.tres") as SpriteFrames
	_assert_true(p_sf != null and p_sf.has_animation(&"attack"), "Player SpriteFrames includes attack animation")
	if p_sf != null and p_sf.has_animation(&"attack"):
		_assert_eq(p_sf.get_frame_count(&"attack"), 6, "Player attack animation has 6 frames")
		_assert_true(not p_sf.get_animation_loop(&"attack"), "Player attack animation does not loop")

	for sf_path: String in [
		"res://core/npc/thug_1_sprite_frames.tres",
		"res://core/npc/thug_2_sprite_frames.tres",
		"res://core/npc/thug_3_sprite_frames.tres",
		"res://core/npc/boss_preman_sprite_frames.tres",
	]:
		var thug_sf: SpriteFrames = load(sf_path) as SpriteFrames
		_assert_true(thug_sf != null and thug_sf.has_animation(&"idle") and thug_sf.has_animation(&"walk") and thug_sf.has_animation(&"attack"), "%s has idle/walk/attack animations" % sf_path)

	var laura_sf: SpriteFrames = load("res://core/npc/laura_sprite_frames.tres") as SpriteFrames
	_assert_true(laura_sf != null and laura_sf.has_animation(&"idle") and laura_sf.has_animation(&"talk"), "Laura SpriteFrames loads cleanly")

	var dlg_box: DialogueBox = DialogueManager._box
	for dlg_id: String in ["stage2_laura_after_1", "stage2_alley_fail_intro", "stage2_alley_fight_intro"]:
		_assert_true(DialogueManager.start_dialogue(dlg_id), "%s starts cleanly" % dlg_id)
		_assert_true(dlg_box != null and dlg_box.portrait_frame.visible and dlg_box.portrait_rect.texture != null, "DialogueBox renders portrait for %s" % dlg_id)
		DialogueManager.close_dialogue()

	# 3. Verify arena EnemyThug telegraphs before hitting (never instant-hit) and Boss supports 3 HP.
	var arena: Node2D = Node2D.new()
	add_child(arena)
	var player_script: Script = load("res://character_body_2d.gd") as Script
	var player: CharacterBody2D = CharacterBody2D.new()
	player.add_to_group("player")
	player.position = Vector2(500.0, 0.0)
	player.set_script(player_script)
	var p_col: CollisionShape2D = CollisionShape2D.new()
	var p_rect: RectangleShape2D = RectangleShape2D.new()
	p_rect.size = Vector2(14.0, 14.0)
	p_col.shape = p_rect
	player.add_child(p_col)
	arena.add_child(player)

	var thug_scene: PackedScene = load("res://core/enemies/enemy_thug.tscn") as PackedScene
	var boss: EnemyThug = thug_scene.instantiate() as EnemyThug
	boss.position = Vector2.ZERO
	boss.combat_arena_mode = true
	boss.max_hp = 3
	boss.charge_duration = 0.35
	boss.hurt_invuln_duration = 0.01
	boss.attack_range = 40.0
	boss.attack_hit_radius = 45.0
	arena.add_child(boss)
	await get_tree().physics_frame
	await get_tree().physics_frame

	player.position = Vector2(16.0, 0.0)
	_assert_true(boss._handle_body_contact(player), "Arena thug detects contact cleanly")
	_assert_eq(boss.get_state(), EnemyThug.State.CHARGING, "Arena thug enters CHARGING telegraph instead of instant hit")
	_assert_eq(int(player.call("get_hp")), 1, "Player takes 0 instant damage on contact while enemy charges")
	_assert_true(boss.charge_telegraph != null and boss.charge_telegraph.visible, "ChargeTelegraph is visible during boss wind-up")

	_assert_true(boss.take_dash_hit(player, Vector2.RIGHT), "First hit damages 3-HP boss")
	_assert_eq(boss.get_hp(), 2, "Boss HP drops 3 -> 2")
	_assert_true(not boss.is_defeated(), "Boss stays alive at 2 HP")
	await get_tree().create_timer(0.03).timeout
	boss.take_dash_hit(player, Vector2.RIGHT)
	_assert_eq(boss.get_hp(), 1, "Boss HP drops 2 -> 1")
	await get_tree().create_timer(0.03).timeout
	boss.take_dash_hit(player, Vector2.RIGHT)
	_assert_eq(boss.get_hp(), 0, "Boss HP drops 1 -> 0")
	_assert_true(boss.is_defeated(), "Boss is defeated at 0 HP")

	arena.queue_free()
	await get_tree().process_frame

	# 4. Verify Stage 2 Alley Scene (Phase 4) loads with wide street placeholder, 5 spaced thugs, 3-HP Boss, and Laura.
	GameState.start_stage_2(4)
	var alley_packed: PackedScene = load("res://levels/stage_2/stage2_alley_scene.tscn") as PackedScene
	_assert_true(alley_packed != null, "stage2_alley_scene.tscn loads cleanly")
	var alley: Node2D = alley_packed.instantiate() as Node2D
	add_child(alley)
	await get_tree().process_frame
	var alley_bg: Sprite2D = alley.get_node_or_null("Background") as Sprite2D
	var alley_clouds: Node2D = alley.get_node_or_null("SkyClouds") as Node2D
	_assert_true(alley_clouds != null and alley_clouds.get_child_count() >= 6, "Stage 2 Alley displays SkyClouds sky decoration")
	_assert_true(alley_bg != null and alley_bg.texture.resource_path.ends_with("bg_stage2_dark_alley.png"), "Stage 2 alley uses bg_stage2_dark_alley.png")
	_assert_true(alley.get_node_or_null("LauraActor") != null, "Stage 2 alley has LauraActor")
	var alley_boss: EnemyThug = alley.get_node_or_null("Enemies/BossPreman") as EnemyThug
	_assert_true(alley_boss != null and alley_boss.max_hp == 3, "Stage 2 alley has 3-HP BossPreman")
	var thug_xs: Array[float] = []
	for t_name: String in ["Thug1", "Thug2", "Thug3", "Thug4", "Thug5"]:
		var t_node: EnemyThug = alley.get_node_or_null("Enemies/" + t_name) as EnemyThug
		_assert_true(t_node != null, "Stage 2 alley has " + t_name)
		if t_node != null:
			thug_xs.append(t_node.position.x)
	var min_spacing: float = 9999.0
	for i: int in range(thug_xs.size() - 1):
		min_spacing = minf(min_spacing, absf(thug_xs[i + 1] - thug_xs[i]))
	_assert_true(min_spacing >= 150.0, "Stage 2 thugs are well-spaced (min spacing = %.0f px)" % min_spacing)
	DialogueManager.close_dialogue()
	Director.busy = false
	alley.queue_free()
	await get_tree().process_frame

	# 5. Verify Kos Phase 3 prep items gate Bed rewind until both collected.
	GameState.start_stage_2(3)
	var kos_s2: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_s2)
	await get_tree().process_frame
	Director.busy = false
	var bag_item: GroundItem = kos_s2.get_node_or_null("PaperBagItem") as GroundItem
	var bat_item: GroundItem = kos_s2.get_node_or_null("BaseballBatItem") as GroundItem
	var s2_kasur: Interactable = kos_s2.get_node_or_null("Kasur") as Interactable
	_assert_true(bag_item != null and bag_item.visible and bag_item.can_interact(null), "Stage 2 Phase 3 enables PaperBagItem")
	_assert_true(bat_item != null and bat_item.visible and bat_item.can_interact(null), "Stage 2 Phase 3 enables BaseballBatItem")
	_assert_true(s2_kasur != null and not s2_kasur.can_interact(null), "Bed rewind stays locked until both prep items collected")

	# Verify order-aware pickup dialogues for both bat-first and bag-first orders.
	GameState.remove_item("paper_bag", GameState.get_item_count("paper_bag"))
	GameState.remove_item("baseball_bat", GameState.get_item_count("baseball_bat"))
	GameState.add_item("baseball_bat", 1)
	_assert_eq(kos_s2.call("get_stage2_prep_pickup_dialogue", "baseball_bat"), "stage2_kos_got_bat_first", "Collecting bat first points MC to paper bag")
	GameState.remove_item("baseball_bat", GameState.get_item_count("baseball_bat"))
	GameState.add_item("paper_bag", 1)
	_assert_eq(kos_s2.call("get_stage2_prep_pickup_dialogue", "paper_bag"), "stage2_kos_got_paperbag_first", "Collecting paper bag first points MC to baseball bat")
	GameState.add_item("baseball_bat", 1)
	_assert_eq(kos_s2.call("get_stage2_prep_pickup_dialogue", "baseball_bat"), "stage2_kos_got_bat_last", "Collecting bat second marks prep complete")
	_assert_eq(kos_s2.call("get_stage2_prep_pickup_dialogue", "paper_bag"), "stage2_kos_got_paperbag_last", "Collecting paper bag second marks prep complete")

	kos_s2.call("_on_stage2_prep_item_collected", "baseball_bat", 1)
	_assert_true(bool(GameState.get_flag("stage2_prep_items_ready", false)), "Collecting both items sets stage2_prep_items_ready")
	_assert_true(s2_kasur.can_interact(null), "Bed rewind unlocks once both prep items are collected")
	DialogueManager.close_dialogue()
	Director.busy = false
	kos_s2.queue_free()
	await get_tree().process_frame

	# 6. Verify Stage 2 Phase 2 (unwinnable) & Phase 5 (Kos sleep finale) load cleanly.
	GameState.start_stage_2(2)
	var alley_p2: Node2D = alley_packed.instantiate() as Node2D
	add_child(alley_p2)
	await get_tree().process_frame
	var thug1_p2: EnemyThug = alley_p2.get_node_or_null("Enemies/Thug1") as EnemyThug
	var boss_p2: EnemyThug = alley_p2.get_node_or_null("Enemies/BossPreman") as EnemyThug
	_assert_true(thug1_p2 != null and thug1_p2.is_unbeatable and thug1_p2.visible, "Phase 2 marks Thug1 unbeatable")
	_assert_true(boss_p2 != null and not boss_p2.visible, "Phase 2 hides BossPreman")
	DialogueManager.close_dialogue()
	Director.busy = false
	alley_p2.queue_free()
	await get_tree().process_frame

	GameState.start_stage_2(5)
	var kos_p5: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_p5)
	await get_tree().process_frame
	var p5_kasur: Interactable = kos_p5.get_node_or_null("Kasur") as Interactable
	_assert_true(p5_kasur != null and p5_kasur.interactable_id == "kasur_s2_end" and p5_kasur.can_interact(null), "Phase 5 configures bed for Stage 2 sleep finale")
	DialogueManager.close_dialogue()
	Director.busy = false
	kos_p5.queue_free()
	await get_tree().process_frame

func _test_outfit_consistency_and_stage3_office() -> void:
	# 1. Verify persistent OutfitState only changes via wardrobe / full Prolog reset.
	GameState.reset_run_state(true)
	QuestManager.reset_all_quests()
	_assert_eq(GameState.get_outfit_state(), GameState.OutfitState.CASUAL, "Full reset starts in OutfitState.CASUAL")
	_assert_eq(GameState.get_outfit(), "casual", "Full reset returns casual outfit string")

	GameState.set_outfit_from_wardrobe("formal")
	_assert_eq(GameState.get_outfit_state(), GameState.OutfitState.FORMAL, "Wardrobe changes OutfitState to FORMAL")
	_assert_eq(GameState.get_outfit(), "formal", "Outfit string reflects FORMAL")

	GameState.start_stage_1(1)
	_assert_eq(GameState.get_outfit_state(), GameState.OutfitState.FORMAL, "start_stage_1 preserves wardrobe OutfitState")
	GameState.start_stage_2(1)
	_assert_eq(GameState.get_outfit_state(), GameState.OutfitState.FORMAL, "start_stage_2 preserves wardrobe OutfitState")
	GameState.start_stage_3(1)
	_assert_eq(GameState.get_outfit_state(), GameState.OutfitState.FORMAL, "start_stage_3 preserves wardrobe OutfitState")
	GameState.reset_run_state(false)
	_assert_eq(GameState.get_outfit(), "formal", "Soft run reset preserves wardrobe outfit")

	GameState.set_outfit_from_wardrobe("casual")
	GameState.start_stage_3(1)
	_assert_eq(GameState.get_outfit(), "casual", "Stage transitions preserve CASUAL choice too")
	GameState.reset_run_state(true)
	_assert_eq(GameState.get_outfit_state(), GameState.OutfitState.CASUAL, "Full Prolog reset restores OutfitState.CASUAL")

	# 2. Verify casual extra SpriteFrames, formal attack frames, and Stage 3 portraits/assets.
	var casual_extra: SpriteFrames = load("res://core/player/protagonist_casual_extra_frames.tres") as SpriteFrames
	_assert_true(casual_extra != null, "protagonist_casual_extra_frames.tres loads")
	if casual_extra != null:
		for anim_name: StringName in [&"sit", &"hand_action", &"hand_glow"]:
			_assert_true(casual_extra.has_animation(anim_name), "Casual extra SpriteFrames has %s" % String(anim_name))

	var formal_frames: SpriteFrames = load("res://core/player/protagonist_interview_frames.tres") as SpriteFrames
	_assert_true(formal_frames != null and formal_frames.has_animation(&"attack"), "Formal outfit SpriteFrames has attack animation")
	if formal_frames != null and formal_frames.has_animation(&"attack"):
		_assert_eq(formal_frames.get_frame_count(&"attack"), 6, "Formal attack has 6 frames")
		_assert_true(not formal_frames.get_animation_loop(&"attack"), "Formal attack does not loop")

	var dlg_box_script: Script = load("res://ui/dialogue_box/dialogue_box.gd") as Script
	_assert_true(dlg_box_script != null, "dialogue_box.gd loads")
	if dlg_box_script != null:
		var atlases: Dictionary = dlg_box_script.get("PORTRAIT_ATLASES") as Dictionary
		for key: String in ["dimas", "rekan", "atasan"]:
			_assert_true(atlases.has(key), "Portrait atlas registered for " + key)

	for quest_path: String in [
		"res://data/quests/stage3_1_hari_kerja.tres",
		"res://data/quests/stage3_1b_ke_kantor.tres",
		"res://data/quests/stage3_2a_tugas_sendiri.tres",
		"res://data/quests/stage3_2_cari_dokumen.tres",
		"res://data/quests/stage3_4_multitasking.tres",
		"res://data/quests/stage3_4b_cukup.tres",
		"res://data/quests/stage3_5_ke_taman.tres"
	]:
		_assert_true(ResourceLoader.exists(quest_path), "Stage 3 quest exists: " + quest_path)

	# 3. Verify Stage 3 Phase 1 Kos keeps Lemari enabled and syncs ExtraActionSprite outfit.
	GameState.reset_run_state(true)
	GameState.set_outfit_from_wardrobe("formal")
	GameState.start_stage_3(1)
	var kos_s3_p1: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_s3_p1)
	await get_tree().process_frame
	var lemari_p1: Interactable = kos_s3_p1.get_node_or_null("Lemari") as Interactable
	var extra_p1: AnimatedSprite2D = kos_s3_p1.get_node_or_null("CharacterBody2D/ExtraActionSprite") as AnimatedSprite2D
	_assert_true(lemari_p1 != null and lemari_p1.enabled, "Stage 3 Phase 1 keeps Lemari enabled")
	_assert_true(extra_p1 != null and extra_p1.sprite_frames.resource_path.ends_with("protagonist_extra_frames.tres"), "Formal outfit syncs ExtraActionSprite")
	var gate_formal: Dictionary = kos_s3_p1.call("_evaluate_kos_door_gate") as Dictionary
	_assert_true(bool(gate_formal.get("allowed", false)), "Kos door allows Stage 3 exit when formal")
	_assert_eq(gate_formal.get("notify_id", ""), "pintu_keluar_s3", "Kos door notifies pintu_keluar_s3")

	GameState.set_outfit_from_wardrobe("casual")
	_assert_true(extra_p1 != null and extra_p1.sprite_frames.resource_path.ends_with("protagonist_casual_extra_frames.tres"), "Casual outfit syncs ExtraActionSprite")
	var gate_casual: Dictionary = kos_s3_p1.call("_evaluate_kos_door_gate") as Dictionary
	_assert_true(not bool(gate_casual.get("allowed", true)), "Kos door blocks Stage 3 exit when casual")
	_assert_eq(gate_casual.get("dialogue_id", ""), "stage3_kos_morning_casual", "Kos door prompts formal wear when casual")
	DialogueManager.close_dialogue()
	Director.busy = false
	kos_s3_p1.queue_free()
	await get_tree().process_frame

	# 4. Verify Street Stage 3 Phase 1 routes PintuKantor to stage3_office_scene.tscn.
	GameState.set_outfit_from_wardrobe("formal")
	GameState.start_stage_3(1)
	var street_s3: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(street_s3)
	await get_tree().process_frame
	var office_door: RoomExitDoor = street_s3.get_node_or_null("PintuKantor") as RoomExitDoor
	_assert_true(office_door != null and office_door.next_scene_path == "res://levels/stage_3/stage3_office_scene.tscn", "Stage 3 Street routes PintuKantor to Stage 3 Office")
	_assert_eq(office_door.next_spawn_name, "SpawnEntry", "Stage 3 Street sets SpawnEntry on PintuKantor")
	var street_gate: Dictionary = street_s3.call("_evaluate_office_door_gate") as Dictionary
	_assert_true(bool(street_gate.get("allowed", false)), "PintuKantor gate allows entry in Stage 3 Phase 1")
	_assert_eq(street_gate.get("notify_id", ""), "pintu_kantor_s3", "PintuKantor notifies pintu_kantor_s3")
	DialogueManager.close_dialogue()
	Director.busy = false
	street_s3.queue_free()
	await get_tree().process_frame

	# 5. Verify Stage 3 Office Scene uses morning office background initially and preloads evening/night art.
	var s3_script_src: String = FileAccess.get_file_as_string("res://levels/stage_3/stage3_office_scene.gd")
	_assert_true(
		s3_script_src.contains("bg_office_workspace_morning.png")
		and s3_script_src.contains("bg_office_workspace_evening.png")
		and s3_script_src.contains("bg_office_workspace_night.png"),
		"Stage 3 Office references morning, evening, and night workspace backgrounds"
	)

	GameState.start_stage_3(2)
	var office_packed: PackedScene = load("res://levels/stage_3/stage3_office_scene.tscn") as PackedScene
	_assert_true(office_packed != null, "stage3_office_scene.tscn loads")
	var office_p2: Node2D = office_packed.instantiate() as Node2D
	add_child(office_p2)
	await get_tree().process_frame
	var office_bg: Sprite2D = office_p2.get_node_or_null("Background") as Sprite2D
	_assert_true(office_bg != null and office_bg.texture.resource_path.ends_with("bg_office_workspace_morning.png"), "Stage 3 Office uses bg_office_workspace_morning.png")
	for node_path: String in [
		"TimeModulate",
		"DimasActor",
		"CoworkerActor",
		"BossActor",
		"BlueFolderProp",
		"MessyPapers",
		"Spots/SpotFilingLeft",
		"Spots/SpotDimasDesk",
		"Spots/SpotMCDesk",
		"Spots/SpotCoworkerDesk",
		"Spots/SpotCoolerCorner",
		"OfficeHUD/WorkStatusPanel",
		"OfficeHUD/NotifStack",
		"OfficeHUD/FrustrationVignette"
	]:
		_assert_true(office_p2.get_node_or_null(node_path) != null, "Stage 3 Office has " + node_path)
	for desk_name: String in ["OfficeDesk1", "OfficeDesk2", "OfficeDesk3"]:
		var s3_desk: Sprite2D = office_p2.get_node_or_null("SceneObjects/" + desk_name) as Sprite2D
		_assert_true(s3_desk != null and is_equal_approx(s3_desk.position.y, 283.0), "Stage 3 Office has SceneObjects/%s at y=283" % desk_name)
	var s3_boss: AnimatedSprite2D = office_p2.get_node_or_null("BossActor") as AnimatedSprite2D
	_assert_true(s3_boss != null and s3_boss.z_index == 0 and s3_boss.position.y > 283.0, "Stage 3 BossActor Y-sorts in front of desks (z=0, y > 283)")
	DialogueManager.close_dialogue()
	Director.busy = false
	office_p2.queue_free()
	await get_tree().process_frame

	GameState.start_stage_3(3)
	var office_p3: Node2D = office_packed.instantiate() as Node2D
	add_child(office_p3)
	await get_tree().process_frame
	_assert_true(office_p3 != null and GameState.get_stage_3_phase() == 3, "Stage 3 Office Phase 3 (Loop 2) loads cleanly")
	DialogueManager.close_dialogue()
	Director.busy = false
	office_p3.queue_free()
	await get_tree().process_frame

	GameState.start_stage_3(4)
	_assert_true(not GameState.has_skill("hyper_focus"), "start_stage_3(4) does not unlock Hyper-Focus before final task Attempt 1 timeout")
	var office_p4: Node2D = office_packed.instantiate() as Node2D
	add_child(office_p4)
	await get_tree().process_frame
	_assert_true(office_p4 != null and office_p4.get_node_or_null("OfficeHUD/WorkStatusPanel") != null, "Stage 3 Office Phase 4 (Loop 3) loads cleanly with HUD")
	_assert_true(office_p4.get_node_or_null("OfficeHUD/WorkMinigamePanel/Margin/VBox/BarTrack/GreenZone") != null, "Stage 3 Office has timing-bar GreenZone")
	_assert_true(office_p4.get_node_or_null("OfficeHUD/WorkMinigamePanel/Margin/VBox/BarTrack/Cursor") != null, "Stage 3 Office has timing-bar Cursor")

	# Unit-test the green-zone timing-bar minigame hit/miss and input lock behavior.
	var mg_hits_seen: Array[int] = [0]
	var mg_done_seen: Array[bool] = [false]
	office_p4.call(
		"open_work_minigame",
		"Test Task",
		2,
		1.0,
		0.25,
		func() -> void: mg_hits_seen[0] += 1,
		func() -> void: mg_done_seen[0] = true
	)
	_assert_true(bool(office_p4.call("is_minigame_active")), "Timing-bar minigame activates cleanly")
	_assert_true(GameState.minigame_active, "Timing-bar minigame sets GameState.minigame_active")

	var zone_start: float = float(office_p4.get("_mg_zone_start"))
	office_p4.set("_mg_cursor_t", 0.0 if zone_start > 0.1 else 0.99)
	_assert_true(not bool(office_p4.call("attempt_minigame_hit")), "Timing-bar hit outside green zone returns false")
	_assert_eq(mg_hits_seen[0], 0, "Miss does not advance work progress")

	office_p4.set("_mg_cursor_t", zone_start + 0.08)
	_assert_true(bool(office_p4.call("attempt_minigame_hit")), "Timing-bar hit inside green zone returns true")
	_assert_eq(mg_hits_seen[0], 1, "Green-zone hit increments work progress")

	zone_start = float(office_p4.get("_mg_zone_start"))
	office_p4.set("_mg_cursor_t", zone_start + 0.08)
	_assert_true(bool(office_p4.call("attempt_minigame_hit")), "Second green-zone hit completes minigame")
	_assert_eq(mg_hits_seen[0], 2, "Second hit increments progress to 2")
	_assert_true(mg_done_seen[0], "Completion callback fires on final green-zone hit")
	_assert_true(not bool(office_p4.call("is_minigame_active")) and not GameState.minigame_active, "Minigame closes and releases lock on completion")

	DialogueManager.close_dialogue()
	Director.busy = false
	office_p4.queue_free()
	await get_tree().process_frame

	GameState.start_stage_3(4, 4)
	_assert_true(not GameState.has_skill("hyper_focus"), "start_stage_3(4, 4) Loop 4A keeps Hyper-Focus locked before timeout")

	GameState.start_stage_3(4, 5)
	_assert_true(GameState.has_skill("hyper_focus"), "start_stage_3(4, 5) unlocks Hyper-Focus for Loop 4B")
	var office_4b: Node2D = office_packed.instantiate() as Node2D
	add_child(office_4b)
	await get_tree().process_frame
	office_4b.set("_loop", 5)
	office_4b.set("_resolving_sequence", false)
	office_4b.set("_dimas_folder_delivered", true)
	office_4b.set("_rina_helped", false)
	office_4b.set("_mc_hits", 0)
	office_4b.call("_check_l4b_all_done")
	_assert_true(not bool(office_4b.get("_resolving_sequence")), "Loop 4B does not end prematurely after Dimas folder alone")
	office_4b.set("_rina_helped", true)
	office_4b.set("_mc_hits", 2)
	office_4b.call("_check_l4b_all_done")
	_assert_true(not bool(office_4b.get("_resolving_sequence")), "Loop 4B requires all 3 MC desk hits before aftermath")
	office_4b.set("_mc_hits", 3)
	office_4b.call("_check_l4b_all_done")
	_assert_true(bool(office_4b.get("_resolving_sequence")), "Loop 4B triggers aftermath once Dimas, Rina, and MC desk are all done")
	DialogueManager.close_dialogue()
	Director.busy = false
	office_4b.queue_free()
	await get_tree().process_frame

	GameState.start_stage_3(4, 6)
	_assert_true(GameState.has_skill("hyper_focus"), "start_stage_3(4, 6) keeps Hyper-Focus unlocked for Loop 5 Enlightenment")
	var office_5: Node2D = office_packed.instantiate() as Node2D
	add_child(office_5)
	await get_tree().process_frame
	_assert_true(office_5 != null and int(GameState.get_flag("stage3_office_loop", 0)) == 6, "Stage 3 Office Enlightenment Cycle (loop 6) loads cleanly")
	var boss_s3: Node2D = office_5.get_node_or_null("BossActor") as Node2D
	_assert_true(boss_s3 != null and boss_s3.position.x >= 560.0, "Stage 3 BossActor spawns on right side facing left")
	_assert_true(s3_script_src.contains("boss_actor.position = Vector2(604.0, 272.0)"), "Stage 3 _enter_boss_npc enters from right x=604")
	DialogueManager.close_dialogue()
	Director.busy = false
	office_5.queue_free()
	await get_tree().process_frame

	# Verify secondary/cutscene sprite outfit sync across Park, OfficeBoss, and OfficeWorkspace scenes.
	GameState.reset_run_state(true)
	GameState.set_outfit_from_wardrobe("casual")
	GameState.start_stage_1(1)
	var park_casual: Node2D = (load("res://levels/stage_1/park_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(park_casual)
	await get_tree().process_frame
	var park_sit: AnimatedSprite2D = park_casual.get_node_or_null("CharacterBody2D/SitSprite") as AnimatedSprite2D
	_assert_true(park_sit != null and park_sit.sprite_frames.resource_path.ends_with("protagonist_casual_extra_frames.tres"), "ParkScene SitSprite syncs casual outfit")
	DialogueManager.close_dialogue()
	Director.busy = false
	park_casual.queue_free()
	await get_tree().process_frame

	GameState.reset_run_state(true)
	GameState.set_outfit_from_wardrobe("casual")
	var boss_casual: Node2D = (load("res://levels/stage_1/office_boss_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(boss_casual)
	await get_tree().process_frame
	var boss_walk: AnimatedSprite2D = boss_casual.get_node_or_null("MCActor/WalkSprite") as AnimatedSprite2D
	var boss_sit: AnimatedSprite2D = boss_casual.get_node_or_null("MCActor/SitSprite") as AnimatedSprite2D
	_assert_true(boss_walk != null and boss_walk.sprite_frames.resource_path.ends_with("player_sprite_frames.tres"), "OfficeBossScene WalkSprite syncs casual outfit")
	_assert_true(boss_sit != null and boss_sit.sprite_frames.resource_path.ends_with("protagonist_casual_extra_frames.tres"), "OfficeBossScene SitSprite syncs casual outfit")
	DialogueManager.close_dialogue()
	Director.busy = false
	boss_casual.queue_free()
	await get_tree().process_frame

	GameState.set_outfit_from_wardrobe("formal")
	var work_formal: Node2D = (load("res://levels/stage_1/office_workspace_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(work_formal)
	await get_tree().process_frame
	var work_sit: AnimatedSprite2D = work_formal.get_node_or_null("MCSit") as AnimatedSprite2D
	_assert_true(work_sit != null and work_sit.sprite_frames.resource_path.ends_with("protagonist_extra_frames.tres"), "OfficeWorkspaceScene MCSit syncs formal outfit")
	DialogueManager.close_dialogue()
	Director.busy = false
	work_formal.queue_free()
	await get_tree().process_frame

	# 6. Verify Stage 3 ending now routes to street -> park bridge instead of Kos burnout.
	_assert_true(s3_script_src.contains("stage3_l5_head_to_park") and s3_script_src.contains("\"res://levels/stage_1/street_scene.tscn\", \"SpawnFromOffice\""), "Stage 3 Office ending routes to street_scene.tscn SpawnFromOffice")

	GameState.start_stage_3(5)
	var street_s3_end: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(street_s3_end)
	await get_tree().process_frame
	var s3_portal: EdgePortal = street_s3_end.get_node_or_null("ParkPortal") as EdgePortal
	_assert_true(s3_portal != null and s3_portal.target_scene_path == "res://levels/stage_1/park_scene.tscn", "Stage 3 Phase 5 Street opens ParkPortal toward park_scene.tscn")
	_assert_true(not bool(street_s3_end.call("_should_block_park_portal", null)), "Stage 3 Phase 5 allows walking through ParkPortal")
	DialogueManager.close_dialogue()
	Director.busy = false
	street_s3_end.queue_free()
	await get_tree().process_frame

	GameState.reset_run_state(true)
	QuestManager.reset_all_quests()

func _test_stage3_park_bridge_and_stage4_cafe() -> void:
	_reset_all()
	Director.busy = false

	# 1. Verify Stage 3->Park quest and all Stage 4 quests & dialogues load cleanly.
	for qid: String in [
		"stage3_5_ke_taman",
		"stage4_1_temui_laura",
		"stage4_2_persiapan_kencan",
		"stage4_2_c2_dompet",
		"stage4_2_c3_kunci",
		"stage4_2_c4_buru",
		"stage4_2b_ke_kafe",
		"stage4_3_kencan_awal",
	]:
		_assert_true(QuestManager.get_quest_data(qid) != null, "QuestManager loads %s.tres" % qid)
	_assert_true(QuestManager.get_quest_data("stage4_1_temui_rina") == null, "Stale stage4_1_temui_rina quest is not loaded")
	_assert_true(QuestManager.get_quest_data("stage4_4_kencan_sempurna") == null, "Obsolete stage4_4_kencan_sempurna quest is not loaded")

	for dlg_id: String in [
		"stage3_l5_head_to_park",
		"stage3_street_to_park",
		"stage3_street_go_park",
		"stage4_park_mc_sit",
		"stage4_park_laura_meet",
		"stage4_park_laura_talk",
		"stage4_park_deal",
		"stage4_c1_kos_intro",
		"stage4_c1_kos_got_parfum",
		"stage4_c1_kos_need_parfum",
		"stage4_s2_c1_forgot_wallet",
		"stage4_c2_kos_intro",
		"stage4_c2_kos_got_dompet",
		"stage4_c2_kos_need_dompet",
		"stage4_s2_c2_forgot_perfume",
		"stage4_s2_c2_forgot_key",
		"stage4_c3_kos_intro",
		"stage4_c3_kos_got_kunci_first",
		"stage4_c3_kos_got_dompet_first",
		"stage4_c3_kos_got_both",
		"stage4_c3_kos_need_both",
		"stage4_s2_c3_fall_stain",
		"stage4_c4_kos_intro",
		"stage4_street_go_cafe",
		"stage4_cafe_arrive",
		"stage4_cafe_laura_joke",
		"stage4_cafe_almost_rewind",
		"stage4_cafe_laura_onesock",
		"stage4_cafe_onesock_after",
		"stage4_cafe_order",
		"stage4_cafe_serve_warm",
		"stage4_cafe_serve_fun",
		"stage4_cafe_happy_end",
		"stage4_cafe_honest_end",
	]:
		_assert_true(DialogueManager.has_dialogue(dlg_id), "DialogueManager loads %s" % dlg_id)

	# 2. Verify Laura SpriteFrames, portraits, Stage 4 dialogue speakers, and GameState.start_stage_4 outfit preservation.
	var laura_sf: SpriteFrames = load("res://core/npc/laura_sprite_frames.tres") as SpriteFrames
	_assert_true(laura_sf != null, "laura_sprite_frames.tres loads cleanly")
	if laura_sf != null:
		for anim_name: StringName in [&"idle", &"walk", &"talk", &"sit"]:
			_assert_true(laura_sf.has_animation(anim_name), "laura_sprite_frames.tres has %s animation" % String(anim_name))

	var dlg_box_script: Script = load("res://ui/dialogue_box/dialogue_box.gd") as Script
	if dlg_box_script != null:
		var atlases: Dictionary = dlg_box_script.get("PORTRAIT_ATLASES") as Dictionary
		for key: String in ["laura", "barista"]:
			_assert_true(atlases.has(key), "Portrait atlas registered for " + key)
		_assert_true(not atlases.has("rina"), "Stage-4-only rina portrait atlas removed while rekan stays intact")

	for all_id: String in DialogueManager.get_all_dialogue_ids():
		if all_id.begins_with("stage4_"):
			var blk: Dictionary = DialogueManager.get_dialogue_block(all_id)
			var lines: Array = blk.get("lines", []) as Array
			for line_var: Variant in lines:
				if line_var is Dictionary:
					var line_dict: Dictionary = line_var as Dictionary
					_assert_true(String(line_dict.get("speaker", "")) != "SPEAKER_RINA", "Stage 4 block %s has no SPEAKER_RINA" % all_id)
					_assert_true(String(line_dict.get("portrait", "")) != "rina", "Stage 4 block %s has no rina portrait" % all_id)

	for laura_dlg_id: String in [
		"stage4_park_laura_meet",
		"stage4_park_laura_talk",
		"stage4_cafe_laura_joke",
		"stage4_cafe_laura_onesock",
		"stage4_cafe_happy_end",
		"stage4_cafe_honest_end",
	]:
		var lblk: Dictionary = DialogueManager.get_dialogue_block(laura_dlg_id)
		var found_laura: bool = false
		for line_var: Variant in (lblk.get("lines", []) as Array):
			if line_var is Dictionary:
				var ld: Dictionary = line_var as Dictionary
				if String(ld.get("speaker", "")) == "SPEAKER_LAURA" and String(ld.get("portrait", "")) == "laura":
					found_laura = true
					break
		_assert_true(found_laura, "Stage 4 block %s uses SPEAKER_LAURA and laura portrait" % laura_dlg_id)

	GameState.set_outfit_from_wardrobe("formal")
	GameState.start_stage_4(1)
	_assert_true(GameState.is_stage_4_active() and GameState.get_stage_4_phase() == 1, "start_stage_4(1) activates Stage 4 Phase 1")
	_assert_eq(GameState.get_outfit(), "formal", "start_stage_4 preserves wardrobe OutfitState")
	_assert_true(GameState.can_run() and GameState.has_skill("dash") and GameState.has_skill("hyper_focus"), "start_stage_4 keeps run, dash, and hyper_focus unlocked")

	# 3. Verify Stage 3 Phase 5 Street -> ParkPortal triggers Stage 4 Phase 1 cleanly.
	GameState.start_stage_3(5)
	var street_bridge: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(street_bridge)
	await get_tree().process_frame
	var kafe_door_s3: RoomExitDoor = street_bridge.get_node_or_null("PintuKafe") as RoomExitDoor
	_assert_true(kafe_door_s3 != null and not kafe_door_s3.enabled, "PintuKafe stays disabled outside Stage 4")
	street_bridge.call("_on_park_portal_triggered", "res://levels/stage_1/park_scene.tscn", "SpawnFromStreet")
	_assert_true(GameState.is_stage_4_active() and GameState.get_stage_4_phase() == 1, "Crossing ParkPortal in Stage 3 Phase 5 switches directly into Stage 4 Phase 1")
	_assert_true(not GameState.is_stage_3_active(), "Stage 3 deactivates upon entering Stage 4")
	DialogueManager.close_dialogue()
	Director.busy = false
	street_bridge.queue_free()
	await get_tree().process_frame

	# 4. Verify ParkScene Stage 4 Phase 1 loads with TimeModulate & LauraActor and skips Prolog butterfly cutscene.
	GameState.start_stage_4(1)
	GameState.set_flag("office_rejected_done", true)
	GameState.set_flag("park_cutscene_done", false)
	var park_s4: Node2D = (load("res://levels/stage_1/park_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(park_s4)
	await get_tree().process_frame
	_assert_true(park_s4.get_node_or_null("TimeModulate") != null, "ParkScene has TimeModulate node")
	_assert_true(park_s4.get_node_or_null("LauraActor/AnimatedSprite2D") != null, "ParkScene has LauraActor")
	var bfly_node: Node2D = park_s4.get_node_or_null("AngelButterfly") as Node2D
	_assert_true(bfly_node != null and not bfly_node.visible, "Stage 4 Park does not trigger Prolog butterfly cutscene")
	DialogueManager.close_dialogue()
	Director.busy = false
	park_s4.queue_free()
	await get_tree().process_frame

	# 5. Verify Kos Stage 4 Phase 2 across all 4 rewind prep cycles + Prolog disable check.
	# Cycle 1: Perfume enabled, Wallet untouched decor, Key hidden.
	GameState.start_stage_4(2, 1)
	var kos_c1: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_c1)
	await get_tree().process_frame
	Director.busy = false
	var c1_parfum: GroundItem = kos_c1.get_node_or_null("ParfumItem") as GroundItem
	var c1_dompet: GroundItem = kos_c1.get_node_or_null("DompetItem") as GroundItem
	var c1_kunci: GroundItem = kos_c1.get_node_or_null("KunciKost") as GroundItem
	_assert_true(c1_parfum != null and c1_parfum.visible and c1_parfum.can_interact(null), "Cycle 1 enables ParfumItem")
	_assert_true(c1_dompet != null and c1_dompet.visible and not c1_dompet.can_interact(null), "Cycle 1 leaves DompetItem visible but non-interactable")
	_assert_true(c1_kunci != null and not c1_kunci.visible and not c1_kunci.can_interact(null), "Cycle 1 hides KunciKost")
	_assert_true(not bool((kos_c1.call("_evaluate_kos_door_gate") as Dictionary).get("allowed", true)), "Cycle 1 blocks exit before Parfum collected")
	GameState.add_item("parfum_raka", 1)
	_assert_eq(kos_c1.call("get_stage4_prep_pickup_dialogue", "parfum_raka"), "stage4_c1_kos_got_parfum", "Cycle 1 plays got-parfum dialogue")
	_assert_true(bool((kos_c1.call("_evaluate_kos_door_gate") as Dictionary).get("allowed", false)), "Cycle 1 allows exit after Parfum collected")
	DialogueManager.close_dialogue()
	Director.busy = false
	kos_c1.queue_free()
	await get_tree().process_frame

	# Cycle 2: Wallet enabled, Perfume & Key visible decor (left behind).
	GameState.start_stage_4(2, 2)
	var kos_c2: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_c2)
	await get_tree().process_frame
	Director.busy = false
	var c2_parfum: GroundItem = kos_c2.get_node_or_null("ParfumItem") as GroundItem
	var c2_dompet: GroundItem = kos_c2.get_node_or_null("DompetItem") as GroundItem
	var c2_kunci: GroundItem = kos_c2.get_node_or_null("KunciKost") as GroundItem
	_assert_true(c2_dompet != null and c2_dompet.visible and c2_dompet.can_interact(null), "Cycle 2 enables DompetItem")
	_assert_true(c2_parfum != null and c2_parfum.visible and not c2_parfum.can_interact(null), "Cycle 2 keeps ParfumItem untouched decor")
	_assert_true(c2_kunci != null and c2_kunci.visible and not c2_kunci.can_interact(null), "Cycle 2 leaves KunciKost non-interactable decor")
	_assert_true(not bool((kos_c2.call("_evaluate_kos_door_gate") as Dictionary).get("allowed", true)), "Cycle 2 blocks exit before Dompet collected")
	GameState.add_item("dompet_raka", 1)
	_assert_eq(kos_c2.call("get_stage4_prep_pickup_dialogue", "dompet_raka"), "stage4_c2_kos_got_dompet", "Cycle 2 plays got-dompet dialogue")
	_assert_true(bool((kos_c2.call("_evaluate_kos_door_gate") as Dictionary).get("allowed", false)), "Cycle 2 allows exit after Dompet collected")
	DialogueManager.close_dialogue()
	Director.busy = false
	kos_c2.queue_free()
	await get_tree().process_frame

	# Cycle 3: Both KunciKost & DompetItem enabled, Parfum untouched decor.
	GameState.start_stage_4(2, 3)
	var kos_c3: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_c3)
	await get_tree().process_frame
	Director.busy = false
	var c3_parfum: GroundItem = kos_c3.get_node_or_null("ParfumItem") as GroundItem
	var c3_dompet: GroundItem = kos_c3.get_node_or_null("DompetItem") as GroundItem
	var c3_kunci: GroundItem = kos_c3.get_node_or_null("KunciKost") as GroundItem
	_assert_true(c3_dompet != null and c3_dompet.visible and c3_dompet.can_interact(null), "Cycle 3 enables DompetItem")
	_assert_true(c3_kunci != null and c3_kunci.visible and c3_kunci.can_interact(null), "Cycle 3 enables KunciKost")
	_assert_true(c3_parfum != null and c3_parfum.visible and not c3_parfum.can_interact(null), "Cycle 3 leaves ParfumItem non-interactable")
	_assert_true(not bool((kos_c3.call("_evaluate_kos_door_gate") as Dictionary).get("allowed", true)), "Cycle 3 blocks exit before Kunci and Dompet collected")
	GameState.add_item("kunci_kost", 1)
	_assert_eq(kos_c3.call("get_stage4_prep_pickup_dialogue", "kunci_kost"), "stage4_c3_kos_got_kunci_first", "Cycle 3 prompts dompet after kunci")
	_assert_true(not bool((kos_c3.call("_evaluate_kos_door_gate") as Dictionary).get("allowed", true)), "Cycle 3 still blocks exit with only kunci")
	GameState.add_item("dompet_raka", 1)
	_assert_eq(kos_c3.call("get_stage4_prep_pickup_dialogue", "dompet_raka"), "stage4_c3_kos_got_both", "Cycle 3 marks both collected")
	var c3_gate: Dictionary = kos_c3.call("_evaluate_kos_door_gate") as Dictionary
	_assert_true(bool(c3_gate.get("allowed", false)) and c3_gate.get("notify_id", "") == "pintu_keluar_s4", "Cycle 3 allows exit once both collected")
	DialogueManager.close_dialogue()
	Director.busy = false
	kos_c3.queue_free()
	await get_tree().process_frame

	# Cycle 4: Wallet & Key already in pocket, no perfume, door immediately open.
	GameState.start_stage_4(2, 4)
	var kos_c4: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_c4)
	await get_tree().process_frame
	Director.busy = false
	_assert_true(GameState.has_item("dompet_raka", 1) and GameState.has_item("kunci_kost", 1) and not GameState.has_item("parfum_raka", 1), "Cycle 4 starts with wallet & key in pocket and no perfume")
	var c4_gate: Dictionary = kos_c4.call("_evaluate_kos_door_gate") as Dictionary
	_assert_true(bool(c4_gate.get("allowed", false)) and c4_gate.get("notify_id", "") == "pintu_keluar_s4", "Cycle 4 allows immediate Kos exit")
	DialogueManager.close_dialogue()
	Director.busy = false
	kos_c4.queue_free()
	await get_tree().process_frame

	# Verify Prolog disables Stage 4 DompetItem and ParfumItem cleanly.
	_reset_all()
	var kos_prolog: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_prolog)
	await get_tree().process_frame
	var dompet_prolog: GroundItem = kos_prolog.get_node_or_null("DompetItem") as GroundItem
	var parfum_prolog: GroundItem = kos_prolog.get_node_or_null("ParfumItem") as GroundItem
	_assert_true(dompet_prolog != null and not dompet_prolog.can_interact(null) and not dompet_prolog.visible, "DompetItem stays disabled and hidden in Prolog")
	_assert_true(parfum_prolog != null and not parfum_prolog.can_interact(null) and not parfum_prolog.visible, "ParfumItem stays disabled and hidden in Prolog")
	DialogueManager.close_dialogue()
	Director.busy = false
	kos_prolog.queue_free()
	await get_tree().process_frame

	# 6. Verify Street Stage 4 Phase 2 PuddleHazard, rewind props, and PintuKafe Cycle 4 gating.
	GameState.start_stage_4(2, 1)
	var street_c1: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(street_c1)
	await get_tree().process_frame
	for s_node: String in [
		"PuddleHazard",
		"CharacterBody2D/ExtraActionSprite",
		"CharacterBody2D/HandGlowLight",
		"CharacterBody2D/ShirtStainProp",
	]:
		_assert_true(street_c1.get_node_or_null(s_node) != null, "Street has " + s_node)
	var puddle_c1: Node2D = street_c1.get_node_or_null("PuddleHazard") as Node2D
	_assert_true(puddle_c1 != null and not puddle_c1.visible, "PuddleHazard stays hidden in Cycle 1")
	_assert_true(not bool((street_c1.call("_evaluate_cafe_door_gate") as Dictionary).get("allowed", true)), "PintuKafe blocks entry before Cycle 4")
	DialogueManager.close_dialogue()
	Director.busy = false
	street_c1.queue_free()
	await get_tree().process_frame

	GameState.start_stage_4(2, 4)
	var street_c4: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(street_c4)
	await get_tree().process_frame
	var puddle_c4: Node2D = street_c4.get_node_or_null("PuddleHazard") as Node2D
	_assert_true(puddle_c4 != null and puddle_c4.visible, "PuddleHazard is visible in Cycles 3-4")
	var kafe_door: RoomExitDoor = street_c4.get_node_or_null("PintuKafe") as RoomExitDoor
	_assert_true(kafe_door != null and kafe_door.enabled, "Stage 4 Phase 2 Street enables PintuKafe")
	if kafe_door != null:
		_assert_eq(kafe_door.next_scene_path, "res://levels/stage_4/stage4_cafe_scene.tscn", "PintuKafe routes to stage4_cafe_scene.tscn")
		_assert_eq(kafe_door.next_spawn_name, "SpawnDoor", "PintuKafe sets SpawnDoor spawn point")
	var kafe_gate: Dictionary = street_c4.call("_evaluate_cafe_door_gate") as Dictionary
	_assert_true(bool(kafe_gate.get("allowed", false)), "PintuKafe gate allows entry in Cycle 4")
	_assert_eq(kafe_gate.get("notify_id", ""), "pintu_kafe", "PintuKafe notifies pintu_kafe")
	DialogueManager.close_dialogue()
	Director.busy = false
	street_c4.queue_free()
	await get_tree().process_frame

	# 7. Verify Stage 4 Cafe Date scene loads with MessyHairProp, syncs outfits, and runs steady-tray minigame.
	var cafe_packed: PackedScene = load("res://levels/stage_4/stage4_cafe_scene.tscn") as PackedScene
	_assert_true(cafe_packed != null, "stage4_cafe_scene.tscn loads cleanly")
	GameState.set_outfit_from_wardrobe("casual")
	GameState.start_stage_4(3)
	var cafe_s4: Node2D = cafe_packed.instantiate() as Node2D
	add_child(cafe_s4)
	await get_tree().process_frame
	var cafe_bg: Sprite2D = cafe_s4.get_node_or_null("Background") as Sprite2D
	_assert_true(cafe_bg != null and cafe_bg.texture != null and cafe_bg.texture.resource_path.ends_with("bg_cafe.png"), "Stage 4 Cafe uses bg_cafe.png background")
	var cafe_reg: Sprite2D = cafe_s4.get_node_or_null("SceneObjects/CafeRegister") as Sprite2D
	_assert_true(cafe_reg != null and is_equal_approx(cafe_reg.position.y, 277.0), "Stage 4 Cafe has SceneObjects/CafeRegister at y=277")
	var barista_node: AnimatedSprite2D = cafe_s4.get_node_or_null("BaristaActor") as AnimatedSprite2D
	_assert_true(barista_node != null and barista_node.z_index == 0 and barista_node.position.y < 277.0, "BaristaActor Y-sorts behind CafeRegister (z=0, y < 277)")
	for node_path: String in [
		"TimeModulate",
		"LauraActor/AnimatedSprite2D",
		"BaristaActor",
		"TableOrderProps",
		"CharacterBody2D/MessyHairProp",
		"CharacterBody2D/SitSprite",
		"CharacterBody2D/ExtraActionSprite",
		"CharacterBody2D/TrayProp",
		"Spots/SpotLauraTable",
		"Spots/SpotCounter",
		"CafeHUD/StatusPanel",
		"CafeHUD/TrayMinigamePanel/Margin/VBox/BarTrack/GreenZone",
		"CafeHUD/TrayMinigamePanel/Margin/VBox/BarTrack/Cursor",
	]:
		_assert_true(cafe_s4.get_node_or_null(node_path) != null, "Stage 4 Cafe has " + node_path)
	var messy_hair: Node2D = cafe_s4.get_node_or_null("CharacterBody2D/MessyHairProp") as Node2D
	_assert_true(messy_hair != null and messy_hair.visible, "MessyHairProp is visible on arrival at cafe")
	_assert_true(cafe_s4.get_node_or_null("SpillMark") == null, "Legacy SpillMark removed from cafe scene")
	_assert_true(cafe_s4.get_node_or_null("CafeDecor/VasePot") == null, "Yellow table vase plant removed from Stage 4 Cafe")

	var cafe_sit_casual: AnimatedSprite2D = cafe_s4.get_node_or_null("CharacterBody2D/SitSprite") as AnimatedSprite2D
	_assert_true(cafe_sit_casual != null and cafe_sit_casual.sprite_frames.resource_path.ends_with("protagonist_casual_messy_extra_frames.tres"), "Cafe SitSprite syncs casual messy outfit on hurried arrival")
	GameState.set_outfit_from_wardrobe("formal")
	_assert_true(cafe_sit_casual != null and cafe_sit_casual.sprite_frames.resource_path.ends_with("protagonist_formal_messy_extra_frames.tres"), "Cafe SitSprite updates dynamically to formal messy outfit")
	GameState.set_flag("s4_arrived_clean", true)
	cafe_s4.call("_apply_messy_appearance", false)
	_assert_true(cafe_sit_casual != null and cafe_sit_casual.sprite_frames.resource_path.ends_with("protagonist_extra_frames.tres"), "Cafe SitSprite uses clean formal extra frames when neat")
	GameState.set_outfit_from_wardrobe("casual")
	_assert_true(cafe_sit_casual != null and cafe_sit_casual.sprite_frames.resource_path.ends_with("protagonist_casual_extra_frames.tres"), "Cafe SitSprite uses clean casual extra frames when neat")
	GameState.set_flag("s4_arrived_clean", false)
	cafe_s4.call("_apply_messy_appearance", true)

	var tray_hits: Array[int] = [0]
	var tray_done: Array[bool] = [false]
	cafe_s4.call(
		"open_tray_minigame",
		"Test Tray",
		2,
		1.0,
		0.25,
		func() -> void: tray_hits[0] += 1,
		func() -> void: tray_done[0] = true
	)
	_assert_true(bool(cafe_s4.call("is_minigame_active")) and GameState.minigame_active, "Tray minigame activates and locks world interaction")
	var t_zone: float = float(cafe_s4.get("_mg_zone_start"))
	cafe_s4.set("_mg_cursor_t", 0.0 if t_zone > 0.1 else 0.99)
	_assert_true(not bool(cafe_s4.call("attempt_tray_hit")), "Tray hit outside green zone returns false")
	_assert_eq(tray_hits[0], 0, "Miss does not advance tray hits")
	cafe_s4.set("_mg_cursor_t", t_zone + 0.08)
	_assert_true(bool(cafe_s4.call("attempt_tray_hit")), "Tray hit inside green zone returns true")
	_assert_eq(tray_hits[0], 1, "First tray hit increments progress")
	t_zone = float(cafe_s4.get("_mg_zone_start"))
	cafe_s4.set("_mg_cursor_t", t_zone + 0.08)
	_assert_true(bool(cafe_s4.call("attempt_tray_hit")), "Second tray hit completes tray minigame")
	_assert_true(tray_done[0], "Tray completion callback fires")
	_assert_true(not bool(cafe_s4.call("is_minigame_active")) and not GameState.minigame_active, "Tray minigame closes and releases lock")
	DialogueManager.close_dialogue()
	Director.busy = false
	cafe_s4.queue_free()
	await get_tree().process_frame

	GameState.reset_run_state(true)
	QuestManager.reset_all_quests()

func _test_stage5_biggest_storm_and_ending() -> void:
	_reset_all()
	Director.busy = false

	# 1. Verify Stage 5 quests, dialogues, portrait atlas, and state helpers.
	for qid: String in [
		"stage5_1_badai_kantor",
		"stage5_1b_pilah_tugas",
		"stage5_2_istirahat_kos",
		"stage5_2b_ke_kafe",
		"stage5_3_datang_apa_adanya",
	]:
		_assert_true(QuestManager.get_quest_data(qid) != null, "QuestManager loads %s.tres" % qid)

	for dlg_id: String in [
		"stage5_bs1_intro",
		"stage5_bs2_escalation_1",
		"stage5_bs3_exhausted",
		"stage5_bs3_laura_memory",
		"stage5_bs3_realize",
		"stage5_bs4_calm_start",
		"stage5_bs4_admin_done",
		"stage5_bs4_boundary",
		"stage5_bs5_boss_check",
		"stage5_bs5_head_home",
		"stage5_home_tired",
		"stage5_kos_rest_first",
		"stage5_e1_laura_msg",
		"stage5_street_go_cafe",
		"stage5_e2_messy_check",
		"stage5_e2_cancel_rewind",
		"stage5_e2_walk_back_tempt",
		"stage5_e2_cancel_manual",
		"stage5_e2_ya_udahlah",
		"stage5_e3_meet_laura",
		"stage5_e3_casual_talk",
	]:
		_assert_true(DialogueManager.has_dialogue(dlg_id), "DialogueManager loads %s" % dlg_id)

	var dlg_box_script: Script = load("res://ui/dialogue_box/dialogue_box.gd") as Script
	if dlg_box_script != null:
		var atlases: Dictionary = dlg_box_script.get("PORTRAIT_ATLASES") as Dictionary
		_assert_true(atlases.has("rekan_b"), "Portrait atlas registered for rekan_b")

	GameState.set_outfit_from_wardrobe("formal")
	GameState.start_stage_5(1, 2)
	_assert_true(GameState.is_stage_5_active() and GameState.get_stage_5_phase() == 1, "start_stage_5 activates Stage 5 Phase 1")
	_assert_eq(int(GameState.get_flag("stage5_storm_phase", 0)), 2, "start_stage_5 sets storm phase")
	_assert_eq(GameState.get_outfit(), "formal", "start_stage_5 preserves wardrobe OutfitState")
	_assert_true(GameState.can_run() and GameState.has_skill("dash") and GameState.has_skill("hyper_focus"), "start_stage_5 keeps run, dash, and hyper_focus unlocked")

	# 2. Verify Stage 5 Biggest Storm scene nodes, right-side Boss, outfit sync, timing bar & triage UI.
	var storm_packed: PackedScene = load("res://levels/stage_5/stage5_storm_scene.tscn") as PackedScene
	_assert_true(storm_packed != null, "stage5_storm_scene.tscn loads cleanly")
	GameState.set_outfit_from_wardrobe("casual")
	GameState.start_stage_5(1, 1)
	var storm_s5: Node2D = storm_packed.instantiate() as Node2D
	add_child(storm_s5)
	await get_tree().process_frame
	for node_path: String in [
		"TimeModulate",
		"DimasActor",
		"CoworkerActor",
		"BossActor",
		"LauraSoulEntity",
		"Spots/SpotAdminDesk",
		"Spots/SpotDimasDesk",
		"Spots/SpotMCDesk",
		"Spots/SpotRinaDesk",
		"Spots/SpotRekanBDesk",
		"StormHUD/StressTintRect",
		"StormHUD/WorkStatusPanel",
		"StormHUD/TaskListPanel",
		"StormHUD/WorkMinigamePanel",
		"StormHUD/TriageOverlay",
	]:
		_assert_true(storm_s5.get_node_or_null(node_path) != null, "Stage 5 Storm has " + node_path)
	_assert_true(storm_s5.get_node_or_null("RekanBActor") == null, "Stage 5 Storm removes stray RekanBActor")

	var boss_s5: Node2D = storm_s5.get_node_or_null("BossActor") as Node2D
	_assert_true(boss_s5 != null and boss_s5.position.x >= 560.0, "Stage 5 BossActor spawns on right side facing left")
	_assert_true(boss_s5 != null and boss_s5.z_index == 0 and boss_s5.position.y > 283.0, "Stage 5 BossActor Y-sorts in front of desks (z=0, y > 283)")
	for desk_name: String in ["OfficeDesk1", "OfficeDesk2", "OfficeDesk3"]:
		var s5_desk: Sprite2D = storm_s5.get_node_or_null("SceneObjects/" + desk_name) as Sprite2D
		_assert_true(s5_desk != null and is_equal_approx(s5_desk.position.y, 283.0), "Stage 5 Storm has SceneObjects/%s at y=283" % desk_name)

	var extra_s5: AnimatedSprite2D = storm_s5.get_node_or_null("CharacterBody2D/ExtraActionSprite") as AnimatedSprite2D
	_assert_true(extra_s5 != null and extra_s5.sprite_frames.resource_path.ends_with("protagonist_casual_extra_frames.tres"), "Stage 5 Storm ExtraActionSprite syncs casual outfit")
	GameState.set_outfit_from_wardrobe("formal")
	_assert_true(extra_s5 != null and extra_s5.sprite_frames.resource_path.ends_with("protagonist_extra_frames.tres"), "Stage 5 Storm ExtraActionSprite syncs formal outfit")

	var mg_hits: Array[int] = [0]
	var mg_done: Array[bool] = [false]
	storm_s5.call(
		"open_work_minigame",
		"Test Core",
		1,
		1.0,
		0.25,
		func() -> void: mg_hits[0] += 1,
		func() -> void: mg_done[0] = true
	)
	_assert_true(bool(storm_s5.call("is_minigame_active")) and GameState.minigame_active, "Stage 5 work minigame activates cleanly")
	var mg_z: float = float(storm_s5.get("_mg_zone_start"))
	storm_s5.set("_mg_cursor_t", 0.0 if mg_z > 0.1 else 0.99)
	_assert_true(not bool(storm_s5.call("attempt_minigame_hit")), "Stage 5 work minigame miss returns false")
	storm_s5.set("_mg_cursor_t", mg_z + 0.08)
	_assert_true(bool(storm_s5.call("attempt_minigame_hit")) and mg_done[0], "Stage 5 work minigame hit completes")

	storm_s5.call("open_triage_ui")
	_assert_true(bool(storm_s5.call("is_triage_active")) and GameState.menu_active, "TriageOverlay opens cleanly and locks movement")
	_assert_true(not bool(storm_s5.call("toggle_triage_item", 0)), "Triage UI blocks crossing off MC core task")
	_assert_true(not bool(storm_s5.call("is_triage_ready")), "Triage not ready before all 3 extra requests crossed off")
	_assert_true(bool(storm_s5.call("toggle_triage_item", 3)), "Triage allows crossing off extra request 1")
	_assert_true(bool(storm_s5.call("toggle_triage_item", 4)), "Triage allows crossing off extra request 2")
	_assert_true(bool(storm_s5.call("toggle_triage_item", 5)), "Triage allows crossing off extra request 3")
	_assert_true(bool(storm_s5.call("is_triage_ready")), "Triage ready once all 3 extra requests crossed off")
	_assert_true(bool(storm_s5.call("confirm_triage")), "Confirm triage succeeds when ready")
	_assert_true(not bool(storm_s5.call("is_triage_active")) and not GameState.menu_active, "Confirm triage closes overlay and unlocks movement")

	var init_tasks: Array = storm_s5.get("_storm_tasks") as Array
	_assert_eq(init_tasks.size(), 1, "Stage 5 Biggest Storm starts simple with 1 task")
	storm_s5.call("complete_storm_task_and_multiply")
	_assert_eq((storm_s5.get("_storm_tasks") as Array).size(), 2, "Completing 1 task adds 2 tasks (active = 2)")
	storm_s5.call("complete_storm_task_and_multiply")
	_assert_eq((storm_s5.get("_storm_tasks") as Array).size(), 3, "Second completion brings active tasks to 3")
	storm_s5.call("complete_storm_task_and_multiply")
	_assert_eq((storm_s5.get("_storm_tasks") as Array).size(), 4, "Third completion brings active tasks to 4")
	_assert_true(float(storm_s5.get("_ambient_shake")) > 0.0, "Absurd task pile activates gentle screen shake")
	storm_s5.call("run_laura_auto_triage", true)
	_assert_true(bool(storm_s5.call("is_triage_ready")), "Laura auto-triage crosses out all non-core tasks")

	DialogueManager.close_dialogue()
	Director.busy = false
	storm_s5.queue_free()
	await get_tree().process_frame

	GameState.start_stage_5(1, 3)
	var storm_p3: Node2D = storm_packed.instantiate() as Node2D
	add_child(storm_p3)
	await get_tree().process_frame
	_assert_eq(int(storm_p3.get("_storm_phase")), 3, "Stage 5 Storm phase 3 starts directly in calm mode")
	DialogueManager.close_dialogue()
	Director.busy = false
	storm_p3.queue_free()
	await get_tree().process_frame

	# 3. Verify Stage 5 Phase 2 Home rest & interrupted by Laura text -> Phase 3.
	GameState.start_stage_5(2)
	var kos_s5: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_s5)
	await get_tree().process_frame
	var kasur_s5: Interactable = kos_s5.get_node_or_null("Kasur") as Interactable
	_assert_true(kasur_s5 != null and kasur_s5.enabled, "Stage 5 Phase 2 enables bed for resting")
	var kos_gate_p2: Dictionary = kos_s5.call("_evaluate_kos_door_gate") as Dictionary
	_assert_true(not bool(kos_gate_p2.get("allowed", true)) and String(kos_gate_p2.get("dialogue_id", "")) == "stage5_kos_rest_first", "Stage 5 Phase 2 locks kos door until resting")
	GameState.set_flag("stage5_phase", 3)
	var kos_gate_p3: Dictionary = kos_s5.call("_evaluate_kos_door_gate") as Dictionary
	_assert_true(bool(kos_gate_p3.get("allowed", false)), "Stage 5 Phase 3 unlocks kos door after Laura text")
	DialogueManager.close_dialogue()
	Director.busy = false
	kos_s5.queue_free()
	await get_tree().process_frame

	# 4. Verify Stage 5 Phase 3 Street rush -> PintuKafe hesitation gate -> Phase 4.
	GameState.start_stage_5(3)
	var street_s5: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(street_s5)
	await get_tree().process_frame
	var cafe_door_s5: RoomExitDoor = street_s5.get_node_or_null("PintuKafe") as RoomExitDoor
	_assert_true(cafe_door_s5 != null and cafe_door_s5.enabled, "Stage 5 Phase 3 enables PintuKafe")
	_assert_true(bool(street_s5.call("_should_block_park_portal", null)), "Stage 5 Phase 3 blocks ParkPortal and points to Cafe")
	DialogueManager.close_dialogue()
	var cafe_gate_pre: Dictionary = street_s5.call("_evaluate_cafe_door_gate") as Dictionary
	_assert_true(not bool(cafe_gate_pre.get("allowed", true)), "Stage 5 Phase 3 holds PintuKafe entry until hesitation finishes")
	GameState.set_flag("stage5_e2_done", true)
	var cafe_gate_post: Dictionary = street_s5.call("_evaluate_cafe_door_gate") as Dictionary
	_assert_true(bool(cafe_gate_post.get("allowed", false)) and String(cafe_gate_post.get("notify_id", "")) == "pintu_kafe_s5", "Stage 5 Phase 3 allows entering PintuKafe after hesitation")
	DialogueManager.close_dialogue()
	Director.busy = false
	street_s5.queue_free()
	await get_tree().process_frame

	# 5. Verify Stage 5 Phase 4 Cafe Ending (E3/E4): keeps Stage 5 active, has butterfly & blackout overlay.
	GameState.start_stage_5(4)
	var cafe_s5: Node2D = (load("res://levels/stage_4/stage4_cafe_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(cafe_s5)
	await get_tree().process_frame
	_assert_true(GameState.is_stage_5_active() and not GameState.is_stage_4_active(), "Stage 5 Phase 4 stays in Stage 5 mode inside cafe")
	_assert_true(cafe_s5.get_node_or_null("AngelButterfly") != null, "CafeScene has AngelButterfly for Stage 5 ending")
	_assert_true(cafe_s5.get_node_or_null("Stage5EndOverlay/EndPanel") != null, "CafeScene has Stage5EndOverlay/EndPanel")
	var blackout_s5: ColorRect = cafe_s5.get_node_or_null("Stage5EndOverlay/BlackoutRect") as ColorRect
	_assert_true(blackout_s5 != null and not blackout_s5.visible, "CafeScene has hidden Stage5EndOverlay/BlackoutRect")
	DialogueManager.close_dialogue()
	Director.busy = false
	cafe_s5.queue_free()
	await get_tree().process_frame

	GameState.reset_run_state(true)
	QuestManager.reset_all_quests()

func _test_dev_tools_popup_stage_quest_and_skills() -> void:
	_reset_all()
	Director.busy = false
	DevTools.close_menu()

	_assert_true(DevTools != null, "DevTools autoload is registered")
	_assert_true(not DevTools.is_menu_open(), "DevTools popup starts closed")
	var panel: PanelContainer = DevTools.get_node_or_null("DevToolsRoot/DevPanel") as PanelContainer
	_assert_true(panel != null, "DevTools builds DevPanel UI")
	if panel != null:
		var panel_size: Vector2 = Vector2(panel.offset_right - panel.offset_left, panel.offset_bottom - panel.offset_top)
		_assert_true(panel_size.x <= 520.0 and panel_size.y <= 270.0, "DevPanel fits cleanly in 640x320 viewport")

	# Pressing P opens DevTools and sets menu_active; pressing P again closes it.
	var p_action: InputEventAction = InputEventAction.new()
	p_action.action = &"toggle_dev_mode"
	p_action.pressed = true
	DevTools._input(p_action)
	_assert_true(DevTools.is_menu_open(), "Pressing P opens DevTools popup")
	_assert_true(GameState.menu_active, "Opening DevTools sets GameState.menu_active")

	DevTools._input(p_action)
	_assert_true(not DevTools.is_menu_open(), "Pressing P again closes DevTools popup")
	_assert_true(not GameState.menu_active, "Closing DevTools restores GameState.menu_active")

	# Pressing Esc (pause) while open also closes DevTools.
	DevTools.open_menu()
	_assert_true(DevTools.is_menu_open(), "DevTools open_menu opens popup")
	var esc_action: InputEventAction = InputEventAction.new()
	esc_action.action = &"pause"
	esc_action.pressed = true
	DevTools._input(esc_action)
	_assert_true(not DevTools.is_menu_open(), "Pressing Esc closes DevTools popup")

	# Stage Selector presets exist with valid scenes across Prolog and Stages 1-3.
	var presets: Array[Dictionary] = DevTools.get_stage_presets()
	_assert_true(presets.size() >= 12, "DevTools defines full stage selector presets")
	var found_stages: Dictionary = {}
	for preset: Dictionary in presets:
		var spath: String = String(preset.get("scene", ""))
		_assert_true(ResourceLoader.exists(spath), "Stage preset scene exists: " + spath)
		var pid: String = String(preset.get("id", ""))
		if pid.begins_with("prolog"):
			found_stages["prolog"] = true
		elif pid.begins_with("stage1"):
			found_stages["stage1"] = true
		elif pid.begins_with("stage2"):
			found_stages["stage2"] = true
		elif pid.begins_with("stage3"):
			found_stages["stage3"] = true
		elif pid.begins_with("stage4"):
			found_stages["stage4"] = true
		elif pid.begins_with("stage5"):
			found_stages["stage5"] = true
	for chapter: String in ["prolog", "stage1", "stage2", "stage3", "stage4", "stage5"]:
		_assert_true(found_stages.has(chapter), "Stage selector includes " + chapter)

	var s3_5_preset: Dictionary = DevTools.call("_find_preset", "stage3_5") as Dictionary
	_assert_eq(s3_5_preset.get("scene", ""), "res://levels/stage_1/street_scene.tscn", "DevTools stage3_5 preset points to Street -> Park bridge")

	DevTools.call("_apply_stage_preset", DevTools.call("_find_preset", "stage3_2"))
	_assert_true(GameState.is_stage_3_active() and GameState.get_stage_3_phase() == 2, "Stage preset stage3_2 activates Stage 3 Phase 2")
	DevTools.call("_apply_stage_preset", DevTools.call("_find_preset", "stage5_1b"))
	_assert_true(GameState.is_stage_5_active() and int(GameState.get_flag("stage5_storm_phase", 0)) == 3, "Stage preset stage5_1b activates Stage 5 storm calm phase")
	_reset_all()

	# Quest Selector lists all quests and force-starts / restarts them.
	DevTools.open_menu()
	var catalog_ids: Array[String] = QuestManager.get_catalog_ids()
	_assert_true(catalog_ids.size() >= 20, "QuestManager catalog lists all game quests")
	var dropdown: OptionButton = DevTools.get_node_or_null("DevToolsRoot/DevPanel").find_child("QuestDropdown", true, false) as OptionButton
	_assert_true(dropdown != null and dropdown.item_count == catalog_ids.size(), "QuestDropdown lists every catalog quest")

	_assert_true(DevTools.select_quest("stage3_2_cari_dokumen", true), "DevTools select_quest starts stage3_2_cari_dokumen")
	_assert_true(QuestManager.is_quest_active("stage3_2_cari_dokumen"), "stage3_2_cari_dokumen is active")
	_assert_true(DevTools.select_quest("stage1_3_kejar_copet_1", false), "DevTools select_quest starts second quest without clearing")
	_assert_true(QuestManager.is_quest_active("stage3_2_cari_dokumen") and QuestManager.is_quest_active("stage1_3_kejar_copet_1"), "Both selected quests remain active")
	QuestManager.notify_object_interacted("copet_stage1")
	_assert_true(QuestManager.is_quest_completed("stage1_3_kejar_copet_1"), "Test setup completed stage1_3_kejar_copet_1")
	_assert_true(DevTools.select_quest("stage1_3_kejar_copet_1", false), "DevTools force-restarts previously completed quest")
	_assert_true(QuestManager.is_quest_active("stage1_3_kejar_copet_1"), "Restarted quest is active again")

	# Skill unlock / lock toggles work individually and in bulk.
	_reset_all()
	_assert_true(not GameState.can_run(), "Run starts locked")
	_assert_true(not SkillManager.is_skill_unlocked("dash"), "Dash starts locked")
	_assert_true(not SkillManager.is_skill_unlocked("hyper_focus"), "Hyper-Focus starts locked")

	DevTools.set_skill_unlocked("run", true)
	_assert_true(GameState.can_run() and GameState.has_skill("run"), "DevTools unlocks run")
	DevTools.set_skill_unlocked("run", false)
	_assert_true(not GameState.can_run() and not GameState.has_skill("run"), "DevTools locks run")

	DevTools.set_skill_unlocked("dash", true)
	_assert_true(SkillManager.is_skill_unlocked("dash") and GameState.has_skill("dash"), "DevTools unlocks dash")
	DevTools.set_skill_unlocked("dash", false)
	_assert_true(not SkillManager.is_skill_unlocked("dash") and not GameState.has_skill("dash"), "DevTools locks dash")

	DevTools.set_skill_unlocked("hyper_focus", true)
	_assert_true(SkillManager.is_skill_unlocked("hyper_focus") and GameState.has_skill("hyper_focus"), "DevTools unlocks hyper_focus")
	DevTools.set_skill_unlocked("hyper_focus", false)
	_assert_true(not SkillManager.is_skill_unlocked("hyper_focus") and not GameState.has_skill("hyper_focus"), "DevTools locks hyper_focus")

	DevTools.unlock_all_skills()
	_assert_true(GameState.can_run() and GameState.has_skill("dash") and GameState.has_skill("hyper_focus"), "unlock_all_skills unlocks all skills")
	DevTools.lock_all_skills()
	_assert_true(not GameState.can_run() and not GameState.has_skill("dash") and not GameState.has_skill("hyper_focus"), "lock_all_skills locks all skills")

	DevTools.close_menu()
	_reset_all()

func _test_beta_economy_and_minigames() -> void:
	_reset_all()
	Director.busy = false

	# 1. Wallet math, ShopCatalog purchases, persistence across chapter resets, and hard reset.
	_assert_eq(GameState.get_money(), 35000, "Starting wallet defaults to Rp 35.000")
	_assert_eq(GameState.format_rupiah(150000), "Rp 150.000", "Rupiah formatter uses dot thousands separator")
	_assert_true(not GameState.spend_money(50000), "spend_money rejects amounts exceeding wallet")
	GameState.add_money(200000, "test_pay")
	_assert_eq(GameState.get_money(), 235000, "add_money increases wallet balance")
	_assert_true(GameState.spend_money(35000) and GameState.get_money() == 200000, "spend_money deducts exact cost")

	var buy_coffee: Dictionary = GameState.buy_shop_item("kopi_instan")
	var buy_gift: Dictionary = GameState.buy_shop_item("hadiah_laura")
	var buy_lamp: Dictionary = GameState.buy_shop_item("lampu_belajar")
	_assert_true(bool(buy_coffee.get("ok", false)) and GameState.has_item("kopi_instan", 1), "Purchased Kopi Instan added to inventory")
	_assert_true(bool(buy_gift.get("ok", false)) and GameState.has_item("hadiah_laura", 1), "Purchased story gift added to inventory")
	_assert_true(bool(buy_lamp.get("ok", false)) and GameState.has_room_upgrade("lampu_belajar"), "Purchased upgrade registered on GameState")
	_assert_true(not bool(GameState.buy_shop_item("hadiah_laura").get("ok", true)), "Duplicate story item purchase blocked")
	_assert_true(not bool(GameState.buy_shop_item("lampu_belajar").get("ok", true)), "Duplicate room upgrade purchase blocked")
	_assert_true(GameState.use_kopi_instan() and GameState.has_buff("kopi_instan"), "use_kopi_instan consumes bottle and activates buff")

	GameState.add_item("berkas_lamaran", 1)
	GameState.set_flag("s4_gave_laura_gift", true)
	GameState.reset_run_state(false)
	_assert_eq(GameState.get_money(), 85000, "Chapter reset preserves wallet balance")
	_assert_true(GameState.has_room_upgrade("lampu_belajar"), "Chapter reset preserves Kos upgrades")
	_assert_true(GameState.has_item("hadiah_laura", 1) and not GameState.has_item("berkas_lamaran", 1), "Chapter reset keeps persistent shop items while clearing chapter quest items")
	_assert_true(bool(GameState.get_flag("s4_gave_laura_gift", false)), "Chapter reset preserves persistent story choice flags")

	_reset_all()
	_assert_eq(GameState.get_money(), 35000, "Full reset restores starting wallet")
	_assert_true(not GameState.has_room_upgrade("lampu_belajar") and not GameState.has_item("hadiah_laura", 1), "Full reset clears upgrades and shop inventory")

	# 2. MinimarketOverlay + Kasir Shift Malam minigame.
	var mm_res: GDScript = load("res://ui/shop/minimarket_overlay.gd") as GDScript
	var mm: MinimarketOverlay = mm_res.new() as MinimarketOverlay
	add_child(mm)
	await get_tree().process_frame
	mm.open_minimarket({"story_dinner_mode": false, "initial_tab": "cashier"})
	_assert_true(mm.is_open() and GameState.menu_active, "MinimarketOverlay opens and locks world menu input")
	mm.start_cashier_shift()
	var c_state: Dictionary = mm.get_cashier_state()
	_assert_true(bool(c_state.get("active", false)) and GameState.minigame_active, "Cashier shift activates and locks world movement")
	_assert_true(not mm.submit_change(), "Cashier rejects zero/wrong change")
	var money_before_cashier: int = GameState.get_money()
	var exp_change: int = int(c_state.get("expected_change", 0))
	mm.add_change_bill(exp_change)
	_assert_true(mm.submit_change(), "Cashier accepts exact change and advances order")
	_assert_true(GameState.get_money() >= money_before_cashier + 7000, "Cashier pays Rupiah reward on exact match")
	mm.close_minimarket()
	_assert_true(not mm.is_open() and not GameState.menu_active and not GameState.minigame_active, "Closing Minimarket restores input state")
	mm.queue_free()
	await get_tree().process_frame

	# 3. OfficeSortMinigame routing, combo, and completion payout.
	var os_res: GDScript = load("res://ui/minigames/office_sort_minigame.gd") as GDScript
	var os: OfficeSortMinigame = os_res.new() as OfficeSortMinigame
	add_child(os)
	await get_tree().process_frame
	var sort_done: Array[bool] = [false]
	var money_before_sort: int = GameState.get_money()
	os.open_sort_minigame({
		"title": "Test Sort",
		"target_cards": 2,
		"card_time": 6.0,
		"bonus_per_card": 5000,
		"on_complete": func() -> void: sort_done[0] = true,
	})
	_assert_true(os.is_active() and GameState.minigame_active, "OfficeSortMinigame activates and locks movement")
	var bin1: String = String(os.get_current_card().get("bin", "boss"))
	_assert_eq(os.get_active_card_bg_color(), os.get_bin_button_bg_color(bin1), "Sorting task card shares identical background color with matching bin button")
	_assert_true(not os.submit_bin("invalid_bin"), "OfficeSortMinigame rejects mismatched bin")
	_assert_true(os.submit_bin(bin1) and os.is_active(), "First sorted card succeeds and deals second card")
	var bin2: String = String(os.get_current_card().get("bin", "boss"))
	_assert_eq(os.get_active_card_bg_color(), os.get_bin_button_bg_color(bin2), "Second dealt card updates background color to match target bin")
	_assert_true(os.submit_bin(bin2) and sort_done[0] and not os.is_active(), "Second sorted card completes OfficeSortMinigame")
	_assert_true(GameState.get_money() >= money_before_sort + 10000, "OfficeSortMinigame awards completion Rupiah payout")
	os.queue_free()
	await get_tree().process_frame

	# 4. CafeBaristaMinigame order matching & payout.
	var cb_res: GDScript = load("res://ui/minigames/cafe_barista_minigame.gd") as GDScript
	var cb: CafeBaristaMinigame = cb_res.new() as CafeBaristaMinigame
	add_child(cb)
	await get_tree().process_frame
	cb.start_barista_shift()
	var b_state: Dictionary = cb.get_barista_state()
	_assert_true(bool(b_state.get("active", false)), "Barista shift starts cleanly")
	_assert_true(not cb.serve_order(), "Barista rejects empty tray")
	var money_before_barista: int = GameState.get_money()
	for iid: Variant in (b_state.get("target_order", []) as Array):
		cb.add_tray_item(String(iid))
	_assert_true(cb.serve_order(), "Barista accepts matching tray items")
	_assert_true(GameState.get_money() >= money_before_barista + 8000, "Barista shift pays Rupiah reward")
	cb.close_minigame()
	cb.queue_free()
	await get_tree().process_frame

	# 5. Stage 2 tactical items: Perban & Sarung (2 HP) and Koin Pancingan distraction.
	_reset_all()
	GameState.start_stage_2(4, false)
	GameState.add_item("perban_tangan", 1)
	GameState.add_item("koin_pancing", 1)
	var alley: Node2D = (load("res://levels/stage_2/stage2_alley_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(alley)
	await get_tree().process_frame
	var alley_player: CharacterBody2D = alley.get_node_or_null("CharacterBody2D") as CharacterBody2D
	_assert_true(alley_player != null and alley_player.max_hp == 2 and int(alley_player.call("get_hp")) == 2, "Perban & Sarung grants 2 HP in Stage 2 Alley")
	var first_thug: EnemyThug = alley.get_node_or_null("Enemies/Thug1") as EnemyThug
	if alley_player != null and first_thug != null:
		alley_player.global_position = Vector2(first_thug.global_position.x - 90.0, first_thug.global_position.y)
		_assert_true(bool(alley.call("toss_distraction_coin")), "toss_distraction_coin consumes koin_pancing and tosses decoy")
		_assert_eq(GameState.get_item_count("koin_pancing"), 0, "koin_pancing count decrements after toss")
		_assert_eq(first_thug.get_state(), EnemyThug.State.SEARCH, "Nearby EnemyThug switches to SEARCH when distracted by coin")
	DialogueManager.close_dialogue()
	Director.busy = false
	alley.queue_free()
	await get_tree().process_frame

	# 6. Park Patrol pickpocket spotter behind benches.
	_reset_all()
	GameState.set_flag("beta_free_roam", true)
	var park_patrol: Node2D = (load("res://levels/stage_1/park_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(park_patrol)
	await get_tree().process_frame
	var money_before_patrol: int = GameState.get_money()
	park_patrol.call("start_park_patrol")
	_assert_true(bool(park_patrol.call("is_patrol_active")), "Park Patrol activates cleanly")
	_assert_true(bool(park_patrol.call("attempt_catch_patrol_suspect")), "Catching patrol suspect resolves patrol")
	_assert_eq(GameState.get_money(), money_before_patrol + 35000, "Park Patrol awards +Rp 35.000 reward")
	DialogueManager.close_dialogue()
	Director.busy = false
	park_patrol.queue_free()
	await get_tree().process_frame

	# 7. Kos Bedroom visible RoomUpgrades when purchased.
	_reset_all()
	GameState.add_money(200000)
	GameState.buy_shop_item("lampu_belajar")
	GameState.buy_shop_item("jam_weker")
	GameState.buy_shop_item("cermin_rapi")
	var kos_upg: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_upg)
	await get_tree().process_frame
	var lamp_node: Node2D = kos_upg.get_node_or_null("RoomUpgrades/LampuBelajar") as Node2D
	var weker_node: Node2D = kos_upg.get_node_or_null("RoomUpgrades/JamWeker") as Node2D
	var cermin_node: Node2D = kos_upg.get_node_or_null("RoomUpgrades/CerminRapi") as Node2D
	_assert_true(lamp_node != null and lamp_node.visible, "Kos displays LampuBelajar when upgraded")
	_assert_true(weker_node != null and weker_node.visible, "Kos displays JamWeker when upgraded")
	_assert_true(cermin_node != null and cermin_node.visible, "Kos displays CerminRapi when upgraded")
	DialogueManager.close_dialogue()
	Director.busy = false
	kos_upg.queue_free()
	await get_tree().process_frame

	# 8. Dynamic Stage 5 epilogue reflects player bonds and choices.
	_reset_all()
	GameState.add_laura_bond(4)
	GameState.add_coworker_bond(2)
	GameState.set_flag("ibu_kos_paid_early", true)
	GameState.start_stage_5(4)
	var cafe_ep: Node2D = (load("res://levels/stage_4/stage4_cafe_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(cafe_ep)
	await get_tree().process_frame
	var end_title: Label = cafe_ep.get_node_or_null("Stage5EndOverlay/EndPanel/Margin/VBox/TitleLabel") as Label
	var end_desc: Label = cafe_ep.get_node_or_null("Stage5EndOverlay/EndPanel/Margin/VBox/DescLabel") as Label
	_assert_true(end_title != null and end_title.text == "Tamat — Hidup Seimbang & Hangat", "Dynamic Stage 5 epilogue reflects high bonds and low stress")
	_assert_true(end_desc != null and end_desc.text.contains("Sewa Kos Lunas"), "Dynamic Stage 5 epilogue lists player journey badges")
	DialogueManager.close_dialogue()
	Director.busy = false
	cafe_ep.queue_free()
	await get_tree().process_frame

	# 9. UX Polish: Stage 4 Left-Table seating & Rhythm QTE Coffee Carry + Minimarket Mission Highlight & Save-Up Dialogue.
	_reset_all()
	GameState.start_stage_4(3)
	var cafe_qte_sc: Node2D = (load("res://levels/stage_4/stage4_cafe_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(cafe_qte_sc)
	await get_tree().process_frame
	var chair_marker: Marker2D = cafe_qte_sc.get_node_or_null("ChairSpot") as Marker2D
	var laura_marker: Node2D = cafe_qte_sc.get_node_or_null("LauraActor") as Node2D
	_assert_true(chair_marker != null and chair_marker.position.x < 210.0, "Stage 4 Cafe places MC seat at the left table (x < 210)")
	_assert_true(laura_marker != null and laura_marker.position.x < 310.0, "Stage 4 Cafe places Laura at the left table (x < 310)")
	cafe_qte_sc.call("start_cafe_carry_qte")
	var qte_init: Dictionary = cafe_qte_sc.call("get_qte_state") as Dictionary
	_assert_true(bool(qte_init.get("active", false)) and GameState.minigame_active, "Cafe Carry Rhythm QTE activates cleanly")
	_assert_true(float(qte_init.get("next_gap", 0.0)) >= 1.0 and float(qte_init.get("next_gap", 0.0)) <= 1.5, "Cafe Carry QTE schedules random 1.0-1.5s gaps")
	var choices_list: Array = qte_init.get("choices", []) as Array
	for k: String in ["W", "A", "S", "D", "E", "Q", "R", "SPACE"]:
		_assert_true(choices_list.has(k), "Cafe Carry QTE includes key choice " + k)
	var qte_x_before: float = (cafe_qte_sc.get_node("CharacterBody2D") as Node2D).global_position.x
	for _f: int in range(30):
		await get_tree().process_frame
	_assert_true((cafe_qte_sc.call("get_qte_state") as Dictionary).get("active", false), "Cafe Carry QTE stays active while process frames run")
	cafe_qte_sc.call("trigger_next_qte_prompt", "R")
	_assert_true(not bool(cafe_qte_sc.call("submit_qte_key", "A")), "Cafe Carry QTE rejects wrong key press")
	cafe_qte_sc.call("trigger_next_qte_prompt", "SPACE")
	_assert_true(bool(cafe_qte_sc.call("submit_qte_key", "SPACE")), "Cafe Carry QTE accepts matching key press")
	var qte_after: Dictionary = cafe_qte_sc.call("get_qte_state") as Dictionary
	_assert_eq(int(qte_after.get("hits", 0)), 1, "Cafe Carry QTE increments hits on matching input")
	_assert_eq(int(qte_after.get("misses", 0)), 1, "Cafe Carry QTE increments misses on wrong input")
	cafe_qte_sc.call("_stop_cafe_carry_qte")
	DialogueManager.close_dialogue()
	Director.busy = false
	cafe_qte_sc.queue_free()
	await get_tree().process_frame

	_reset_all()
	GameState.start_stage_1(6)
	GameState.set_money(20000)
	var mm_ux: MinimarketOverlay = mm_res.new() as MinimarketOverlay
	add_child(mm_ux)
	await get_tree().process_frame
	var dinner_sig_count: Array[int] = [0]
	mm_ux.story_dinner_selected.connect(func() -> void: dinner_sig_count[0] += 1)
	mm_ux.open_minimarket({"story_dinner_mode": true, "initial_tab": "shop"})
	await get_tree().process_frame
	var hl_row: Node = mm_ux.find_child("MissionHighlightRow", true, false)
	var kopi_btn: Button = mm_ux.find_child("BuyBtn_kopi_instan", true, false) as Button
	_assert_true(mm_ux.get("_dinner_btn") == null, "Dedicated header dinner button removed from MinimarketOverlay")
	_assert_true(hl_row != null and String(hl_row.get_meta("mission_item_id", "")) == "makan_malam", "Mission item makan_malam is highlighted inside the normal shop list")
	_assert_true(kopi_btn != null and not kopi_btn.disabled, "Non-mission items remain clickable so attempting purchase triggers MC save-up dialogue")
	var blk_res: Dictionary = mm_ux.attempt_buy_item("kopi_instan")
	_assert_true(not bool(blk_res.get("ok", true)) and bool(blk_res.get("blocked_by_reserve", false)), "Reserve check blocks buying Kopi Instan when wallet would fall below Paket Makan Malam cost")
	_assert_eq(GameState.get_money(), 20000, "Reserve-blocked attempt does not deduct player money")
	_assert_true(DialogueManager.is_dialogue_open(), "Reserve-blocked purchase triggers MC save-up dialogue")
	DialogueManager.close_dialogue()
	await get_tree().process_frame
	var mission_buy: Dictionary = mm_ux.attempt_buy_item("makan_malam")
	_assert_true(bool(mission_buy.get("ok", false)) and dinner_sig_count[0] == 1, "Buying highlighted Paket Makan Malam completes mission and emits story_dinner_selected")
	_assert_eq(GameState.get_money(), 5000, "Paket Makan Malam deducts exact Rp 15.000 price")
	_assert_true(DialogueManager.validate_all_dialogues().is_empty(), "Dynamic dialogue lines do not pollute DialogueManager static dialogue validation")
	mm_ux.queue_free()
	await get_tree().process_frame

	# 10. Cafe Carry QTE 3-miss failure condition & Laura Butterfly Keychain gift prop/dialogue
	_reset_all()
	Director.busy = false
	GameState.start_stage_4(3)
	var cafe_packed: PackedScene = load("res://levels/stage_4/stage4_cafe_scene.tscn") as PackedScene
	_assert_true(cafe_packed != null, "stage4_cafe_scene.tscn loads cleanly")
	if cafe_packed != null:
		var cafe: Node = cafe_packed.instantiate()
		add_child(cafe)
		await get_tree().process_frame
		cafe.call("start_cafe_carry_qte")
		var q0: Dictionary = cafe.call("get_qte_state")
		_assert_true(bool(q0.get("active", false)) and int(q0.get("max_misses", 0)) == 3, "Cafe QTE starts active with 3 max misses")
		for pair: Array in [["R", "A"], ["W", "S"], ["E", "Q"]]:
			cafe.call("trigger_next_qte_prompt", String(pair[0]))
			var ok_hit: bool = bool(cafe.call("submit_qte_key", String(pair[1])))
			_assert_true(not ok_hit, "Submitting wrong QTE key '%s' against '%s' fails" % [String(pair[1]), String(pair[0])])
		var q_end: Dictionary = cafe.call("get_qte_state")
		_assert_true(bool(q_end.get("failed", false)), "Three QTE misses trigger failed spill state")
		_assert_true(not bool(q_end.get("active", true)), "Failed QTE stops active QTE loop")
		_assert_eq(int(q_end.get("stability_left", -1)), 0, "Failed QTE resets stability_left to 0")
		_assert_eq(int(q_end.get("misses", 0)), 3, "Failed QTE records 3 misses")
		_assert_true(cafe.get_node_or_null("ButterflyGiftProp") != null, "Cafe table spawns ButterflyGiftProp node")
		cafe.queue_free()
		await get_tree().process_frame

	_reset_all()
	Director.busy = false
	GameState.start_stage_5(4)
	GameState.set_flag("s4_gave_laura_gift", true)
	if cafe_packed != null:
		var cafe5: Node = cafe_packed.instantiate()
		add_child(cafe5)
		await get_tree().process_frame
		var gift_prop: Node2D = cafe5.get_node_or_null("ButterflyGiftProp") as Node2D
		_assert_true(gift_prop != null and gift_prop.visible, "ButterflyGiftProp becomes visible in Stage 5-4 when s4_gave_laura_gift is true")
		DialogueManager.close_dialogue()
		Director.busy = false
		cafe5.queue_free()
		await get_tree().process_frame

	for dlg_id: String in ["stage4_cafe_gift_reaction", "stage5_e3_gift_callback", "freeroam_ibukos_tier1", "freeroam_laura_tier1"]:
		DialogueManager.start_dialogue(dlg_id)
		_assert_true(DialogueManager.is_dialogue_open(), "Dialogue block '%s' opens cleanly" % dlg_id)
		DialogueManager.close_dialogue()
	await get_tree().process_frame

	# 11. Free-roam Street & Park NPCs, notice board, cat, and Kos room upgrades/rent discount
	_reset_all()
	Director.busy = false
	GameState.start_stage_1(6)
	GameState.set_flag("beta_free_roam", true)
	var street_fr_packed: PackedScene = load("res://levels/stage_1/street_scene.tscn") as PackedScene
	if street_fr_packed != null:
		var street_fr: Node = street_fr_packed.instantiate()
		add_child(street_fr)
		await get_tree().process_frame
		for nname: String in ["FreeRoamIbuKos", "FreeRoamDimas", "StreetNoticeBoard"]:
			var nd: Node2D = street_fr.get_node_or_null(nname) as Node2D
			_assert_true(nd != null and nd.visible, "Free-roam Street exposes visible %s" % nname)
		DialogueManager.close_dialogue()
		Director.busy = false
		street_fr.queue_free()
		await get_tree().process_frame

	var park_fr_packed: PackedScene = load("res://levels/stage_1/park_scene.tscn") as PackedScene
	if park_fr_packed != null:
		var park_fr: Node = park_fr_packed.instantiate()
		add_child(park_fr)
		await get_tree().process_frame
		for nname: String in ["FreeRoamLaura", "FreeRoamRina", "ParkCat"]:
			var nd: Node2D = park_fr.get_node_or_null(nname) as Node2D
			_assert_true(nd != null and nd.visible, "Free-roam Park exposes visible %s" % nname)
		DialogueManager.close_dialogue()
		Director.busy = false
		park_fr.queue_free()
		await get_tree().process_frame

	_reset_all()
	Director.busy = false
	GameState.start_stage_1(6)
	GameState.set_money(500000)
	GameState.buy_shop_item("lampu_belajar")
	GameState.buy_shop_item("jam_weker")
	GameState.buy_shop_item("cermin_rapi")
	GameState.add_ibu_kos_bond(2)
	_assert_eq(GameState.get_kos_rent_cost(), 80000, "Ibu Kos bond >= 2 discounts Kos rent cost to Rp 80.000")
	var kos_fr_packed: PackedScene = load("res://node_2d.tscn") as PackedScene
	if kos_fr_packed != null:
		var kos_fr: Node = kos_fr_packed.instantiate()
		add_child(kos_fr)
		await get_tree().process_frame
		for upg_path: String in ["RoomUpgrades/LampuBelajar/LampuInteract", "RoomUpgrades/JamWeker/WekerInteract", "RoomUpgrades/CerminRapi/CerminInteract"]:
			var upg_node: Node = kos_fr.get_node_or_null(upg_path)
			_assert_true(upg_node != null, "Kos room spawns interactive upgrade node %s" % upg_path)
		var catatan: Interactable = kos_fr.get_node_or_null("CatatanKos") as Interactable
		_assert_true(catatan != null and catatan.prompt_action_key == "Bayar Rp 80k", "CatatanKos prompt shows discounted Rp 80k rent when ibu_kos_bond >= 2")
		DialogueManager.close_dialogue()
		Director.busy = false
		kos_fr.queue_free()
		await get_tree().process_frame

	# 12. Stage 5 Biggest Storm per-request wave dialogues (Waves 1-6).
	_reset_all()
	Director.busy = false
	GameState.start_stage_5(1)
	var storm_w_packed: PackedScene = load("res://levels/stage_5/stage5_storm_scene.tscn") as PackedScene
	if storm_w_packed != null:
		var storm_w: Node = storm_w_packed.instantiate()
		add_child(storm_w)
		await get_tree().process_frame
		var seen_wave_dlgs: Dictionary = {}
		for wave_num: int in range(1, 7):
			var wid: String = String(storm_w.call("get_storm_wave_dialogue_id", wave_num))
			_assert_true(not wid.is_empty() and DialogueManager.has_dialogue(wid), "Stage 5 wave %d maps to existing dialogue '%s'" % [wave_num, wid])
			seen_wave_dlgs[wid] = true
		_assert_eq(seen_wave_dlgs.size(), 6, "Stage 5 waves 1-6 each have distinct request dialogues")
		DialogueManager.close_dialogue()
		Director.busy = false
		storm_w.queue_free()
		await get_tree().process_frame

	# 13. Office minigame variations: OfficeTypingMinigame & OfficeFocusMinigame + mistake shield.
	_reset_all()
	Director.busy = false
	GameState.set_money(100000)
	GameState.activate_buff("fokus_tajam")
	var typing_res: GDScript = load("res://ui/minigames/office_typing_minigame.gd") as GDScript
	var typing_mg: OfficeTypingMinigame = typing_res.new() as OfficeTypingMinigame
	add_child(typing_mg)
	await get_tree().process_frame
	typing_mg.open_typing_minigame({"rounds_target": 1, "payout_per_round": 7500, "mode": "office"})
	_assert_true(typing_mg.is_active() and GameState.minigame_active, "OfficeTypingMinigame activates cleanly")
	_assert_true(typing_mg.submit_key("Z"), "Fokus Tajam mistake shield absorbs wrong key on first miss")
	_assert_true(not GameState.has_buff("fokus_tajam"), "Consumed mistake shield clears fokus_tajam buff")
	var seq_arr: Array = (typing_mg.get_state().get("sequence", []) as Array).duplicate()
	var money_before_type: int = GameState.get_money()
	for k_var: Variant in seq_arr:
		_assert_true(typing_mg.submit_key(String(k_var)), "OfficeTypingMinigame accepts matching key '%s'" % String(k_var))
	_assert_true(not typing_mg.is_active() and GameState.get_money() > money_before_type, "Completing OfficeTypingMinigame pays out Rupiah")
	typing_mg.queue_free()
	await get_tree().process_frame

	var focus_res: GDScript = load("res://ui/minigames/office_focus_minigame.gd") as GDScript
	var focus_mg: OfficeFocusMinigame = focus_res.new() as OfficeFocusMinigame
	add_child(focus_mg)
	await get_tree().process_frame
	focus_mg.open_focus_minigame({"target_hits": 1, "payout_per_hit": 7000, "mode": "office"})
	_assert_true(focus_mg.is_active(), "OfficeFocusMinigame activates cleanly")
	var f_state: Dictionary = focus_mg.get_state()
	var gold_center: float = float(f_state.get("gold_start", 0.45)) + float(f_state.get("gold_width", 0.08)) * 0.5
	focus_mg.set("_cursor_t", gold_center)
	var money_before_focus: int = GameState.get_money()
	_assert_true(focus_mg.attempt_lock(), "OfficeFocusMinigame locks cleanly inside Gold Core")
	_assert_true(not focus_mg.is_active() and GameState.get_money() > money_before_focus, "Completing OfficeFocusMinigame awards bonus Rupiah")
	focus_mg.queue_free()
	await get_tree().process_frame

	# 14. Rewind Karma & 5 Subtle Ending Variants + Ending Dialogue Blocks.
	_reset_all()
	Director.busy = false
	GameState.record_rewind_choice(true, "s4_puddle_rewound")
	GameState.record_rewind_choice(true, "s5_final_rewound")
	_assert_eq(GameState.get_rewind_tendency(), "perfectionist", "Repeated rewinds set perfectionist tendency")
	_assert_eq(String(GameState.get_journey_summary().get("title", "")), "Tamat — Sempurna Tapi Lelah", "Perfectionist / S5 rewind triggers Sempurna Tapi Lelah ending")

	_reset_all()
	GameState.record_rewind_choice(false, "s4_arrived_stained")
	GameState.record_rewind_choice(false, "s3_chose_accept")
	_assert_eq(GameState.get_rewind_tendency(), "honest_present", "Accepting mistakes without rewinds sets honest_present tendency")
	_assert_eq(String(GameState.get_journey_summary().get("title", "")), "Tamat — Jujur di Masa Kini", "Honest present choices trigger Jujur di Masa Kini ending")
	for end_dlg_id: String in [
		"stage5_e3_meet_laura_rewound",
		"stage5_e3_time_reflection",
		"stage5_e3_tendency_perfectionist",
		"stage5_e3_tendency_honest",
		"stage5_e3_closing_choice",
		"street_time_echo_event",
		"freeroam_laura_favor_start",
		"freeroam_rina_favor_complete",
	]:
		_assert_true(DialogueManager.has_dialogue(end_dlg_id), "New narrative/favor block '%s' is registered" % end_dlg_id)

	# 15. New Economy items, Energy/Day-Cycle, Chapter carry-over, Kos Stations & TimeEchoSpot.
	_reset_all()
	Director.busy = false
	GameState.set_money(300000)
	_assert_true(bool(GameState.buy_shop_item("roti_hangat").get("ok", false)), "Can buy Roti & Susu Hangat")
	_assert_true(bool(GameState.buy_shop_item("energi_mint").get("ok", false)), "Can buy Permen Mint Fokus")
	_assert_true(bool(GameState.buy_shop_item("buku_sketsa").get("ok", false)), "Can buy Set Spidol & Sketsa")
	_assert_true(bool(GameState.buy_shop_item("rak_buku_kopi").get("ok", false)), "Can buy Sudut Kopi & Rak Buku upgrade")
	_assert_true(bool(GameState.buy_shop_item("jam_weker").get("ok", false)), "Can buy Jam Weker Retro upgrade")
	_assert_eq(GameState.get_max_energy(), 130, "Jam Weker boosts max energy to 130")
	GameState.advance_day()
	_assert_eq(GameState.day_number, 2, "advance_day increments day_number")
	_assert_eq(GameState.get_energy(), 130, "advance_day restores full max energy")
	_assert_true(GameState.has_buff("bangun_segar"), "Jam Weker grants Bangun Segar buff on new day")
	_assert_true(GameState.spend_energy(40) and GameState.get_energy() == 90, "spend_energy deducts exact energy")
	_assert_true(GameState.use_roti_hangat() and GameState.get_energy() == 130, "use_roti_hangat restores +45 energy capped at max")
	_assert_true(GameState.use_energi_mint() and GameState.has_buff("fokus_tajam"), "use_energi_mint activates fokus_tajam buff")

	GameState.set_flag("beta_free_roam", true)
	var kos_hub_packed: PackedScene = load("res://node_2d.tscn") as PackedScene
	if kos_hub_packed != null:
		var kos_hub: Node = kos_hub_packed.instantiate()
		add_child(kos_hub)
		await get_tree().process_frame
		for st_path: String in ["KosDeskStation", "KosHubBoard", "RoomUpgrades/RakBukuKopi/KopiCornerInteract", "KosMess_1", "KosMess_2", "KosMess_3"]:
			var st_nd: CanvasItem = kos_hub.get_node_or_null(st_path) as CanvasItem
			_assert_true(st_nd != null and st_nd.visible, "Free-roam Kos shows interactive %s" % st_path)
		DialogueManager.close_dialogue()
		Director.busy = false
		kos_hub.queue_free()
		await get_tree().process_frame

	var street_echo_packed: PackedScene = load("res://levels/stage_1/street_scene.tscn") as PackedScene
	if street_echo_packed != null:
		var street_echo: Node = street_echo_packed.instantiate()
		add_child(street_echo)
		await get_tree().process_frame
		var echo_nd: CanvasItem = street_echo.get_node_or_null("TimeEchoSpot") as CanvasItem
		_assert_true(echo_nd != null and echo_nd.visible, "Free-roam Street spawns visible TimeEchoSpot")
		DialogueManager.close_dialogue()
		Director.busy = false
		street_echo.queue_free()
		await get_tree().process_frame

	GameState.set_favor_stage("dimas", 2)
	var money_before_carry: int = GameState.get_money()
	var carry_scene: String = GameState.launch_story_chapter_preserving_progress(3)
	_assert_eq(carry_scene, "res://levels/stage_3/stage3_office_scene.tscn", "launch_story_chapter_preserving_progress(3) targets Stage 3 office scene")
	_assert_true(GameState.is_stage_3_active() and not bool(GameState.get_flag("beta_free_roam", false)), "Chapter launch switches into Stage 3 cleanly")
	_assert_eq(GameState.get_money(), money_before_carry, "Chapter launch preserves player wallet")
	_assert_true(GameState.has_room_upgrade("rak_buku_kopi") and GameState.get_favor_stage("dimas") == 2, "Chapter launch preserves upgrades & completed favors")

	# 16. Robbery Kos lockout, Stage 2 PaperBagItem clearance, main-quest locks & night NPCs.
	for s1_p: int in [3, 5]:
		_reset_all()
		Director.busy = false
		GameState.start_stage_1(s1_p)
		var street_chase: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
		add_child(street_chase)
		await get_tree().process_frame
		_assert_true(bool(street_chase.call("_is_chase_locked")), "Street Stage 1 Phase %d locks chase interactions" % s1_p)
		for d_name: String in ["PintuMasukKos", "PintuKantor", "PintuMinimarket", "PintuKafe"]:
			var dr: RoomExitDoor = street_chase.get_node_or_null(d_name) as RoomExitDoor
			_assert_true(dr != null and not dr.enabled, "Stage 1 Phase %d chase disables %s" % [s1_p, d_name])
		var chase_portal: EdgePortal = street_chase.get_node_or_null("ParkPortal") as EdgePortal
		_assert_true(chase_portal != null and not chase_portal.monitoring, "Stage 1 Phase %d chase disables ParkPortal monitoring" % s1_p)
		var kos_chase_gate: Dictionary = street_chase.call("_evaluate_kos_entrance_gate") as Dictionary
		_assert_true(not bool(kos_chase_gate.get("allowed", true)), "Stage 1 Phase %d chase denies PintuMasukKos entrance gate" % s1_p)
		var c_player: Node2D = street_chase.get_node_or_null("CharacterBody2D") as Node2D
		if c_player != null:
			c_player.global_position.x = 70.0
		await get_tree().physics_frame
		await get_tree().physics_frame
		_assert_true(c_player != null and c_player.global_position.x >= 140.0, "Stage 1 Phase %d chase clamps player away from PintuMasukKos" % s1_p)
		DialogueManager.close_dialogue()
		Director.busy = false
		street_chase.queue_free()
		await get_tree().process_frame

	_reset_all()
	Director.busy = false
	GameState.set_money(500000)
	GameState.buy_shop_item("lampu_belajar")
	GameState.buy_shop_item("jam_weker")
	GameState.buy_shop_item("cermin_rapi")
	GameState.buy_shop_item("rak_buku_kopi")
	GameState.start_stage_2(3, true)
	var kos_s2_prep: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_s2_prep)
	await get_tree().process_frame
	var desk_s2: Interactable = kos_s2_prep.get_node_or_null("KosDeskStation") as Interactable
	var hub_s2: Interactable = kos_s2_prep.get_node_or_null("KosHubBoard") as Interactable
	var mess_s2: Interactable = kos_s2_prep.get_node_or_null("KosMess_1") as Interactable
	var cat_s2: Interactable = kos_s2_prep.get_node_or_null("CatatanKos") as Interactable
	var lamp_i_s2: Interactable = kos_s2_prep.get_node_or_null("RoomUpgrades/LampuBelajar/LampuInteract") as Interactable
	var bag_s2: GroundItem = kos_s2_prep.get_node_or_null("PaperBagItem") as GroundItem
	var bat_s2: GroundItem = kos_s2_prep.get_node_or_null("BaseballBatItem") as GroundItem
	_assert_true(desk_s2 != null and not desk_s2.visible and not desk_s2.enabled, "Stage 2 Phase 3 hides and disables KosDeskStation so PaperBagItem is unobstructed")
	_assert_true(hub_s2 != null and not hub_s2.enabled, "Stage 2 Phase 3 locks KosHubBoard")
	_assert_true(mess_s2 != null and not mess_s2.enabled, "Stage 2 Phase 3 locks KosMess_1")
	_assert_true(cat_s2 != null and not cat_s2.enabled, "Stage 2 Phase 3 locks CatatanKos")
	_assert_true(lamp_i_s2 != null and not lamp_i_s2.enabled, "Stage 2 Phase 3 disables LampuInteract")
	_assert_true(bag_s2 != null and bag_s2.visible and bag_s2.enabled and bag_s2.can_interact(null), "Stage 2 Phase 3 keeps PaperBagItem visible and interactable")
	_assert_true(bat_s2 != null and bat_s2.visible and bat_s2.enabled and bat_s2.can_interact(null), "Stage 2 Phase 3 keeps BaseballBatItem visible and interactable")
	DialogueManager.close_dialogue()
	Director.busy = false
	kos_s2_prep.queue_free()
	await get_tree().process_frame

	_reset_all()
	Director.busy = false
	GameState.start_stage_3(1)
	var street_mq: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(street_mq)
	await get_tree().process_frame
	for opt_s_path: String in ["FreeRoamIbuKos", "FreeRoamDimas", "StreetNoticeBoard", "TimeEchoSpot"]:
		var opt_s: CanvasItem = street_mq.get_node_or_null(opt_s_path) as CanvasItem
		_assert_true(opt_s != null and not opt_s.visible, "Main quest Stage 3 Phase 1 hides Street optional %s" % opt_s_path)
	var dim_inter_mq: Interactable = street_mq.get_node_or_null("FreeRoamDimas/DimasInteract") as Interactable
	_assert_true(dim_inter_mq != null and not dim_inter_mq.enabled, "Main quest Stage 3 Phase 1 disables DimasInteract")
	_assert_true(bool(street_mq.call("_should_block_park_portal", null)), "Main quest Stage 3 Phase 1 blocks ParkPortal detour")
	DialogueManager.close_dialogue()
	Director.busy = false
	street_mq.queue_free()
	await get_tree().process_frame

	var park_mq: Node2D = (load("res://levels/stage_1/park_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(park_mq)
	await get_tree().process_frame
	for opt_p_path: String in ["PatrolBoard", "FreeRoamLaura", "FreeRoamRina", "ParkCat"]:
		var opt_p: CanvasItem = park_mq.get_node_or_null(opt_p_path) as CanvasItem
		_assert_true(opt_p != null and not opt_p.visible, "Main quest Stage 3 Phase 1 hides Park optional %s" % opt_p_path)
	var pb_mq: Interactable = park_mq.get_node_or_null("PatrolBoard") as Interactable
	var pc_mq: Interactable = park_mq.get_node_or_null("ParkCat") as Interactable
	_assert_true(pb_mq != null and not pb_mq.enabled, "Main quest Stage 3 Phase 1 disables PatrolBoard")
	_assert_true(pc_mq != null and not pc_mq.enabled, "Main quest Stage 3 Phase 1 disables ParkCat")
	DialogueManager.close_dialogue()
	Director.busy = false
	park_mq.queue_free()
	await get_tree().process_frame

	_reset_all()
	GameState.start_stage_1(6)
	var mm_story: MinimarketOverlay = mm_res.new() as MinimarketOverlay
	add_child(mm_story)
	await get_tree().process_frame
	mm_story.open_minimarket({"story_dinner_mode": true, "initial_tab": "cashier"})
	var tab_map: Dictionary = mm_story.get("_tab_buttons") as Dictionary
	var upg_tab_btn: Button = tab_map.get("upgrades", null) as Button
	var cash_tab_btn: Button = tab_map.get("cashier", null) as Button
	_assert_true(upg_tab_btn != null and not upg_tab_btn.visible and upg_tab_btn.disabled, "Story dinner mode hides and disables Upgrades tab")
	_assert_true(cash_tab_btn != null and not cash_tab_btn.visible and cash_tab_btn.disabled, "Story dinner mode hides and disables Cashier tab")
	mm_story.start_cashier_shift()
	_assert_true(not bool(mm_story.get_cashier_state().get("active", true)), "Story dinner mode blocks start_cashier_shift")
	mm_story.close_minimarket()
	mm_story.queue_free()
	await get_tree().process_frame

	_reset_all()
	Director.busy = false
	GameState.set_flag("beta_free_roam", true)
	GameState.free_roam_time_of_day = "evening"
	var street_night: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(street_night)
	await get_tree().process_frame
	var sn_passers: Node2D = street_night.get_node_or_null("PassingNPCs") as Node2D
	var sn_ibu: Node2D = street_night.get_node_or_null("FreeRoamIbuKos") as Node2D
	var sn_dimas: Node2D = street_night.get_node_or_null("FreeRoamDimas") as Node2D
	_assert_true(sn_passers != null and not sn_passers.visible and sn_passers.process_mode == Node.PROCESS_MODE_DISABLED, "Free Roam evening hides and disables Street PassingNPCs")
	_assert_true(sn_ibu != null and not sn_ibu.visible, "Free Roam evening hides Street FreeRoamIbuKos")
	_assert_true(sn_dimas != null and not sn_dimas.visible, "Free Roam evening hides Street FreeRoamDimas")
	GameState.free_roam_time_of_day = "morning"
	GameState.flag_changed.emit("free_roam_time_of_day", "morning")
	_assert_true(sn_passers != null and sn_passers.visible and sn_passers.process_mode == Node.PROCESS_MODE_INHERIT, "Free Roam morning restores Street PassingNPCs")
	_assert_true(sn_ibu != null and sn_ibu.visible and sn_dimas != null and sn_dimas.visible, "Free Roam morning restores Street Ibu Kos and Dimas")
	DialogueManager.close_dialogue()
	Director.busy = false
	street_night.queue_free()
	await get_tree().process_frame

	GameState.free_roam_time_of_day = "evening"
	var park_night: Node2D = (load("res://levels/stage_1/park_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(park_night)
	await get_tree().process_frame
	var pn_passers: Node2D = park_night.get_node_or_null("PassingNPCs") as Node2D
	var pn_laura: Node2D = park_night.get_node_or_null("FreeRoamLaura") as Node2D
	var pn_rina: Node2D = park_night.get_node_or_null("FreeRoamRina") as Node2D
	_assert_true(pn_passers != null and not pn_passers.visible and pn_passers.process_mode == Node.PROCESS_MODE_DISABLED, "Free Roam evening hides and disables Park PassingNPCs")
	_assert_true(pn_laura != null and not pn_laura.visible and pn_rina != null and not pn_rina.visible, "Free Roam evening hides Park Laura and Rina")
	GameState.free_roam_time_of_day = "morning"
	GameState.flag_changed.emit("free_roam_time_of_day", "morning")
	_assert_true(pn_passers != null and pn_passers.visible and pn_passers.process_mode == Node.PROCESS_MODE_INHERIT, "Free Roam morning restores Park PassingNPCs")
	_assert_true(pn_laura != null and pn_laura.visible and pn_rina != null and pn_rina.visible, "Free Roam morning restores Park Laura and Rina")
	DialogueManager.close_dialogue()
	Director.busy = false
	park_night.queue_free()
	await get_tree().process_frame

	_reset_all()
	Director.busy = false
	GameState.start_stage_1(6)
	var street_s1_n: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(street_s1_n)
	await get_tree().process_frame
	var s1n_passers: Node2D = street_s1_n.get_node_or_null("PassingNPCs") as Node2D
	var s1n_ibu: Node2D = street_s1_n.get_node_or_null("FreeRoamIbuKos") as Node2D
	var s1n_dimas: Node2D = street_s1_n.get_node_or_null("FreeRoamDimas") as Node2D
	_assert_true(s1n_passers != null and not s1n_passers.visible and s1n_passers.process_mode == Node.PROCESS_MODE_DISABLED, "Story night Stage 1 Phase 6 hides and disables PassingNPCs")
	_assert_true(s1n_ibu != null and not s1n_ibu.visible and s1n_dimas != null and not s1n_dimas.visible, "Story night Stage 1 Phase 6 hides FreeRoamIbuKos and FreeRoamDimas")
	DialogueManager.close_dialogue()
	Director.busy = false
	street_s1_n.queue_free()
	await get_tree().process_frame

	# 17. Stage 3 accept skips frustration, Stage 4 stained/clean & Laura reaction, Stage 5 wardrobe rewind, manual walks, secret ending.
	_reset_all()
	Director.busy = false
	for new_qid: String in [
		"stage1_0_ke_taman",
		"stage2_2b_pulang_kos",
		"stage4_1b_pulang_tidur",
		"stage5_0_ke_kantor",
		"stage5_1c_pulang_kos",
		"stage5_2c_ganti_baju",
	]:
		_assert_true(QuestManager.get_quest_data(new_qid) != null, "QuestManager loads new manual-walk quest '%s'" % new_qid)

	GameState.start_stage_3(4, 3)
	var office_s3_ch: Node2D = (load("res://levels/stage_3/stage3_office_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(office_s3_ch)
	await get_tree().process_frame
	_assert_eq(int(office_s3_ch.call("resolve_l3_choice_target_loop", true)), 0, "Stage 3 Office accept choice finishes Stage 3 immediately without rewind")
	_assert_eq(int(office_s3_ch.call("resolve_l3_choice_target_loop", false)), 4, "Stage 3 Office rewind choice proceeds into Loop 4")
	DialogueManager.close_dialogue()
	Director.busy = false
	office_s3_ch.queue_free()
	await get_tree().process_frame

	_reset_all()
	Director.busy = false
	GameState.start_stage_4(3)
	GameState.set_flag("s4_arrived_stained", true)
	var cafe_pack17: PackedScene = load("res://levels/stage_4/stage4_cafe_scene.tscn") as PackedScene
	var cafe_stain: Node2D = cafe_pack17.instantiate() as Node2D
	add_child(cafe_stain)
	await get_tree().process_frame
	_assert_eq(String(cafe_stain.call("get_stage4_arrive_dialogue_id")), "stage4_cafe_arrive_stained", "Stained shirt route selects arrive_stained dialogue")
	_assert_eq(String(cafe_stain.call("get_stage4_meet_dialogue_id")), "stage4_cafe_meet_stained", "Stained shirt route selects Laura mud-stain reaction dialogue")
	_assert_eq(String(cafe_stain.call("get_stage4_almost_rewind_dialogue_id")), "stage4_cafe_almost_rewind_stained", "Stained shirt route selects almost_rewind_stained dialogue")
	_assert_eq(String(cafe_stain.call("get_stage4_happy_end_dialogue_id")), "stage4_cafe_happy_end_stained", "Stained shirt route selects happy_end_stained dialogue")
	var stain_prop17: Node2D = cafe_stain.get_node_or_null("CharacterBody2D/ShirtStainProp") as Node2D
	var hair_prop17: Node2D = cafe_stain.get_node_or_null("CharacterBody2D/MessyHairProp") as Node2D
	_assert_true(stain_prop17 != null and stain_prop17.visible, "Stained Stage 4 Cafe shows ShirtStainProp on player")
	_assert_true(hair_prop17 != null and not hair_prop17.visible, "Stained Stage 4 Cafe hides unrelated MessyHairProp")
	DialogueManager.close_dialogue()
	Director.busy = false
	cafe_stain.queue_free()
	await get_tree().process_frame

	_reset_all()
	Director.busy = false
	GameState.start_stage_4(3)
	GameState.set_flag("s4_arrived_clean", true)
	var cafe_clean: Node2D = cafe_pack17.instantiate() as Node2D
	add_child(cafe_clean)
	await get_tree().process_frame
	_assert_eq(String(cafe_clean.call("get_stage4_arrive_dialogue_id")), "stage4_cafe_arrive_clean", "Clean umbrella route selects arrive_clean dialogue")
	_assert_eq(String(cafe_clean.call("get_stage4_meet_dialogue_id")), "stage4_cafe_meet_clean", "Clean umbrella route selects meet_clean dialogue")
	_assert_eq(String(cafe_clean.call("get_stage4_almost_rewind_dialogue_id")), "stage4_cafe_almost_rewind_clean", "Clean umbrella route selects almost_rewind_clean dialogue")
	_assert_eq(String(cafe_clean.call("get_stage4_happy_end_dialogue_id")), "stage4_cafe_happy_end_clean", "Clean umbrella route selects happy_end_clean dialogue")
	var stain_clean17: Node2D = cafe_clean.get_node_or_null("CharacterBody2D/ShirtStainProp") as Node2D
	_assert_true(stain_clean17 != null and not stain_clean17.visible, "Clean Stage 4 Cafe keeps ShirtStainProp hidden")
	DialogueManager.close_dialogue()
	Director.busy = false
	cafe_clean.queue_free()
	await get_tree().process_frame

	_assert_true(DialogueManager.has_dialogue("stage4_cafe_laura_what_doing"), "Laura confused reaction block stage4_cafe_laura_what_doing is registered")
	_assert_true(DialogueManager.start_dialogue("stage4_cafe_laura_what_doing"), "stage4_cafe_laura_what_doing opens cleanly")
	DialogueManager.close_dialogue()

	_reset_all()
	Director.busy = false
	GameState.set_outfit_from_wardrobe("formal")
	GameState.start_stage_5(3)
	GameState.set_flag("s5_final_rewound", true)
	GameState.set_flag("stage5_rewind_need_wardrobe", true)
	GameState.set_flag("stage5_rewind_changed_outfit", false)
	var kos_s5_rew: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_s5_rew)
	await get_tree().process_frame
	var lemari_s5: Interactable = kos_s5_rew.get_node_or_null("Lemari") as Interactable
	_assert_true(lemari_s5 != null and lemari_s5.enabled, "Stage 5 rewind enables Wardrobe Lemari in bedroom")
	var gate_pre_w: Dictionary = kos_s5_rew.call("_evaluate_kos_door_gate") as Dictionary
	_assert_true(not bool(gate_pre_w.get("allowed", true)) and String(gate_pre_w.get("dialogue_id", "")) == "stage5_kos_need_wardrobe", "Kos door locks until MC changes outfit after Stage 5 rewind")
	GameState.set_outfit_from_wardrobe("casual")
	await get_tree().process_frame
	_assert_true(not bool(GameState.get_flag("stage5_rewind_need_wardrobe", true)) and bool(GameState.get_flag("stage5_rewind_changed_outfit", false)), "Changing outfit updates Stage 5 rewind wardrobe flags")
	var gate_post_w: Dictionary = kos_s5_rew.call("_evaluate_kos_door_gate") as Dictionary
	_assert_true(bool(gate_post_w.get("allowed", false)) and String(gate_post_w.get("notify_id", "")) == "pintu_keluar_s5_rewind", "Kos door unlocks for Kopi & Chill after changing outfit")
	DialogueManager.close_dialogue()
	Director.busy = false
	kos_s5_rew.queue_free()
	await get_tree().process_frame

	GameState.start_stage_5(4)
	GameState.set_flag("s5_final_rewound", true)
	var cafe_s5_rew: Node2D = cafe_pack17.instantiate() as Node2D
	add_child(cafe_s5_rew)
	await get_tree().process_frame
	var hair_s5_rew: Node2D = cafe_s5_rew.get_node_or_null("CharacterBody2D/MessyHairProp") as Node2D
	_assert_true(hair_s5_rew != null and not hair_s5_rew.visible, "Stage 5 Cafe hides MessyHairProp when MC rewound & changed clothes")
	DialogueManager.close_dialogue()
	Director.busy = false
	cafe_s5_rew.queue_free()
	await get_tree().process_frame

	_reset_all()
	Director.busy = false
	GameState.start_stage_1(0)
	_assert_true(GameState.is_story_explore_window(), "Stage 1 Phase 0 opens story exploration window")
	var st_s1_0: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(st_s1_0)
	await get_tree().process_frame
	_assert_true(not bool(st_s1_0.call("_should_block_park_portal", null)), "Stage 1 Phase 0 allows walking manually to Park")
	_assert_true(bool(st_s1_0.call("_evaluate_kos_entrance_gate").get("allowed", false)), "Stage 1 Phase 0 allows entering Kos while exploring")
	DialogueManager.close_dialogue()
	Director.busy = false
	st_s1_0.queue_free()
	await get_tree().process_frame

	_reset_all()
	Director.busy = false
	GameState.start_stage_4(0)
	_assert_true(GameState.is_story_explore_window(), "Stage 4 Phase 0 opens story exploration window after Park meet")
	var kos_s4_0: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	add_child(kos_s4_0)
	await get_tree().process_frame
	var bed_s4_0: Interactable = kos_s4_0.get_node_or_null("Kasur") as Interactable
	_assert_true(bed_s4_0 != null and bed_s4_0.enabled and bed_s4_0.interactable_id == "kasur_s4_sleep", "Stage 4 Phase 0 enables Kasur to sleep to next afternoon")
	_assert_true(bool(kos_s4_0.call("_evaluate_kos_door_gate").get("allowed", false)), "Stage 4 Phase 0 lets player walk back out to street before sleeping")
	DialogueManager.close_dialogue()
	Director.busy = false
	kos_s4_0.queue_free()
	await get_tree().process_frame
	var park_s4_0: Node2D = (load("res://levels/stage_1/park_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(park_s4_0)
	await get_tree().process_frame
	var s4_0_passers: Node2D = park_s4_0.get_node_or_null("PassingNPCs") as Node2D
	var s4_0_rina: Node2D = park_s4_0.get_node_or_null("FreeRoamRina") as Node2D
	_assert_true(s4_0_passers != null and not s4_0_passers.visible, "Stage 4 Phase 0 keeps park PassingNPCs hidden after Laura leaves")
	_assert_true(s4_0_rina != null and not s4_0_rina.visible, "Stage 4 Phase 0 keeps park FreeRoamRina hidden after Laura leaves")
	park_s4_0.queue_free()
	await get_tree().process_frame

	_reset_all()
	Director.busy = false
	GameState.start_stage_5(0)
	_assert_true(GameState.is_story_explore_window(), "Stage 5 Phase 0 opens morning exploration window before Storm")
	var st_s5_0: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(st_s5_0)
	await get_tree().process_frame
	var office_s5_0: RoomExitDoor = st_s5_0.get_node_or_null("PintuKantor") as RoomExitDoor
	_assert_true(office_s5_0 != null and office_s5_0.next_scene_path == "res://levels/stage_5/stage5_storm_scene.tscn", "Stage 5 Phase 0 PintuKantor routes to Stage 5 Storm")
	GameState.set_outfit_from_wardrobe("casual")
	var s5_casual_gate: Dictionary = st_s5_0.call("_evaluate_office_door_gate") as Dictionary
	_assert_true(not bool(s5_casual_gate.get("allowed", true)), "Stage 5 Phase 0 blocks PintuKantor when wearing casual outfit")
	_assert_eq(String(s5_casual_gate.get("dialogue_id", "")), "office_need_formal_block", "Stage 5 Phase 0 casual block uses office_need_formal_block")
	GameState.set_outfit_from_wardrobe("formal")
	_assert_true(bool(st_s5_0.call("_evaluate_office_door_gate").get("allowed", false)), "Stage 5 Phase 0 allows entering Office Door manually in formal outfit")
	DialogueManager.close_dialogue()
	Director.busy = false
	st_s5_0.queue_free()
	await get_tree().process_frame

	_reset_all()
	Director.busy = false
	GameState.start_stage_2(3, true)
	var st_s2_3: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(st_s2_3)
	await get_tree().process_frame
	var g_s2_3: Dictionary = st_s2_3.call("_evaluate_kos_entrance_gate") as Dictionary
	_assert_true(bool(g_s2_3.get("allowed", false)) and String(g_s2_3.get("notify_id", "")) == "masuk_kos_s2", "Stage 2 Phase 3 Street lets player walk manually into Kos")
	_assert_true(bool(st_s2_3.call("_should_block_park_portal", null)), "Stage 2 Phase 3 Street blocks re-entering Alley without prep")
	DialogueManager.close_dialogue()
	Director.busy = false
	st_s2_3.queue_free()
	await get_tree().process_frame

	_reset_all()
	Director.busy = false
	GameState.start_stage_5(2)
	var st_s5_2: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(st_s5_2)
	await get_tree().process_frame
	var g_s5_2: Dictionary = st_s5_2.call("_evaluate_kos_entrance_gate") as Dictionary
	_assert_true(bool(g_s5_2.get("allowed", false)) and String(g_s5_2.get("notify_id", "")) == "masuk_kos_s5", "Stage 5 Phase 2 Street lets player walk manually home to Kos")
	DialogueManager.close_dialogue()
	Director.busy = false
	st_s5_2.queue_free()
	await get_tree().process_frame

	_reset_all()
	Director.busy = false
	GameState.record_rewind_choice(false, "s3_chose_accept")
	GameState.record_rewind_choice(false, "s4_arrived_clean")
	GameState.record_rewind_choice(false, "s5_chose_accept")
	_assert_true(GameState.is_secret_no_rewind_ending(), "3 accepted non-rewind choices with 0 rewinds unlock secret ending")
	var sec_sum: Dictionary = GameState.get_journey_summary()
	_assert_true(bool(sec_sum.get("is_secret", false)), "Secret ending summary sets is_secret = true")
	_assert_eq(String(sec_sum.get("title", "")), "Tamat Rahasia — Detik yang Tak Pernah Diulang", "Secret ending produces expected title")
	_assert_true(DialogueManager.has_dialogue("stage5_e3_secret_no_power"), "Secret ending dialogue stage5_e3_secret_no_power is registered")
	var cafe_src_end: String = FileAccess.open("res://levels/stage_4/stage4_cafe_scene.gd", FileAccess.READ).get_as_text()
	_assert_true(cafe_src_end.contains("SaveManager.open_credits()"), "Stage 5 ending transitions immediately into CreditsScreen")

	_assert_true(DialogueManager.validate_all_dialogues().is_empty(), "All merged + free-roam dialogues pass full localization validation")
	_reset_all()

func _test_sfx_library_and_playback() -> void:
	_reset_all()
	_assert_true(AudioManager != null, "AudioManager autoload is present for SFX check")
	if AudioManager == null:
		return

	var lib: Dictionary = AudioManager.get("SFX_LIBRARY") as Dictionary
	_assert_true(not lib.is_empty(), "AudioManager defines SFX_LIBRARY")
	for sfx_id: String in lib.keys():
		var paths: Array = lib[sfx_id] as Array
		_assert_true(not paths.is_empty(), "SFX category '%s' has at least one clip" % sfx_id)
		for p: Variant in paths:
			var spath: String = String(p)
			_assert_true(ResourceLoader.exists(spath), "SFX resource exists: %s" % spath)

	var walk_path: String = String(AudioManager.get("WALK_SFX_PATH"))
	_assert_true(ResourceLoader.exists(walk_path), "Walk loop SFX resource exists: %s" % walk_path)
	var typing_paths: Dictionary = AudioManager.get("TYPING_LOOP_PATHS") as Dictionary
	for k: String in typing_paths.keys():
		var tpath: String = String(typing_paths[k])
		_assert_true(ResourceLoader.exists(tpath), "Typing SFX resource exists (%s): %s" % [k, tpath])

	_assert_true(AudioManager.play_sfx_id("attack_swing"), "play_sfx_id('attack_swing') succeeds")
	_assert_true(AudioManager.play_sfx_id("puzzle_ok"), "play_sfx_id('puzzle_ok') succeeds")
	_assert_true(AudioManager.play_sfx_id("ui_click"), "play_sfx_id('ui_click') succeeds")
	_assert_true(not AudioManager.play_sfx_id("nonexistent_sfx_id"), "play_sfx_id rejects unknown ID cleanly")

	AudioManager.set_footsteps_active(true, false)
	AudioManager.set_footsteps_active(true, true)
	AudioManager.set_footsteps_active(false)
	AudioManager.set_typing_loop_active(true, "typewriter")
	AudioManager.play_typing_key_burst()
	AudioManager.stop_looping_sfx()

func _test_control_tutorial_quests() -> void:
	_reset_all()
	Director.busy = false

	# Verify all 6 control-teaching quests are registered in QuestManager's catalog.
	for tid: String in [
		"tut_basic_controls",
		"tut_phone_bag",
		"tut_skill_run",
		"tut_skill_combat",
		"tut_decoy_coin",
		"tut_skill_focus",
	]:
		_assert_true(QuestManager.get_quest_data(tid) != null, "Tutorial quest exists in catalog: " + tid)

	# Verify starting Prolog spawns tut_basic_controls alongside prolog_0_ganti_baju without stealing focus,
	# and verify QuestHUD no longer contains the bottom ControlsHint bar.
	var kos_pack: PackedScene = load("res://node_2d.tscn") as PackedScene
	var kos_inst: Node2D = kos_pack.instantiate() as Node2D
	add_child(kos_inst)
	for _i: int in range(45):
		await get_tree().process_frame
		if QuestManager.is_quest_active("tut_basic_controls"):
			break
	var hud: QuestHUD = kos_inst.get_node_or_null("QuestHUD") as QuestHUD
	_assert_true(hud != null and hud.get_node_or_null("Root/ControlsHint") == null, "QuestHUD removes bottom ControlsHint bar")
	_assert_true(QuestManager.is_quest_active("prolog_0_ganti_baju"), "Prolog starts main outfit quest")
	_assert_true(QuestManager.is_quest_active("tut_basic_controls"), "Prolog starts tut_basic_controls quest")
	var focused_q: QuestProgress = QuestManager.get_focused_quest()
	_assert_true(focused_q != null and focused_q.quest.id == "prolog_0_ganti_baju", "Tutorial quest does not steal focus from main story quest")

	# Verify Prolog attaches pulsing TutorialAreaHighlight to destination interactables and triggers destination camera flags.
	var kos_lemari: Interactable = kos_inst.get_node_or_null("Lemari") as Interactable
	var kos_kunci: Interactable = kos_inst.get_node_or_null("KunciKost") as Interactable
	var kos_pintu: RoomExitDoor = kos_inst.get_node_or_null("PintuKamar") as RoomExitDoor
	var kos_player: Node2D = kos_inst.get_node_or_null("CharacterBody2D") as Node2D
	var kos_cam: Camera2D = kos_inst.get_node_or_null("CharacterBody2D/Camera2D") as Camera2D
	_assert_true(Director.has_tutorial_highlight(kos_lemari), "Prolog start highlights Lemari interaction zone")
	_assert_true(bool(GameState.get_flag("tut_cam_lemari_done", false)), "Prolog start triggers camera shift toward Lemari")
	if kos_lemari != null and kos_player != null:
		kos_lemari.interact(kos_player)
	_assert_true(not Director.has_tutorial_highlight(kos_lemari), "Interacting with Lemari clears Lemari tutorial highlight")
	_assert_true(Director.has_tutorial_highlight(kos_kunci), "Outfit change highlights KunciKost interaction zone")
	_assert_true(bool(GameState.get_flag("tut_cam_kunci_done", false)), "Outfit change shifts camera toward KunciKost")
	if kos_kunci != null and kos_player != null:
		kos_kunci.interact(kos_player)
	await get_tree().process_frame
	_assert_true(Director.has_tutorial_highlight(kos_pintu), "Collecting KunciKost highlights PintuKamar destination")
	_assert_true(bool(GameState.get_flag("tut_cam_pintu_done", false)), "Collecting KunciKost shifts camera toward PintuKamar")

	Director.cancel_tutorial_camera_pan(kos_cam)
	kos_inst.queue_free()
	await get_tree().process_frame

	# Verify Director.pan_camera_to_destination shifts Camera2D to destination then returns to player.
	var cam_host: Node2D = Node2D.new()
	cam_host.position = Vector2(220.0, 210.0)
	add_child(cam_host)
	var pan_cam: Camera2D = Camera2D.new()
	pan_cam.limit_left = 0
	pan_cam.limit_top = 0
	pan_cam.limit_right = 1280
	pan_cam.limit_bottom = 640
	cam_host.add_child(pan_cam)
	await get_tree().process_frame
	var dest_target: Vector2 = Vector2(520.0, 260.0)
	var expected_dest: Vector2 = Director.get_clamped_camera_pos(pan_cam, dest_target, Vector2(1.5, 1.5))
	Director.pan_camera_to_destination(pan_cam, dest_target, cam_host, Vector2(1.5, 1.5), 0.05, 0.35, 0.05, false)
	await get_tree().create_timer(0.18).timeout
	_assert_true(
		pan_cam.top_level and pan_cam.global_position.distance_to(expected_dest) < 2.0 and pan_cam.global_position.distance_to(cam_host.global_position) > 100.0,
		"pan_camera_to_destination shifts camera onto destination (top_level=%s, pos=%s, expected=%s, zoom=%s)" % [str(pan_cam.top_level), str(pan_cam.global_position), str(expected_dest), str(pan_cam.zoom)]
	)
	await get_tree().create_timer(0.42).timeout
	_assert_true(
		not pan_cam.top_level and pan_cam.zoom == Vector2.ONE,
		"pan_camera_to_destination restores camera follow after hold (top_level=%s, zoom=%s)" % [str(pan_cam.top_level), str(pan_cam.zoom)]
	)
	cam_host.queue_free()
	await get_tree().process_frame

	# Completing basic move + interact completes tut_basic_controls, sets flag, and chains to tut_phone_bag.
	_assert_true(QuestManager.notify_control_used("ctrl_move"), "ctrl_move progresses tut_basic_controls")
	_assert_true(QuestManager.notify_control_used("ctrl_interact"), "ctrl_interact completes tut_basic_controls")
	_assert_true(QuestManager.is_quest_completed("tut_basic_controls"), "tut_basic_controls marks completed")
	_assert_true(QuestManager.is_tutorial_done("tut_basic_controls"), "tut_done_tut_basic_controls flag is recorded")
	_assert_true(not QuestManager.start_tutorial_quest("tut_basic_controls"), "Completed tutorial quest does not restart")
	_assert_true(QuestManager.is_quest_active("tut_phone_bag"), "tut_basic_controls chains into tut_phone_bag")

	# Opening PhoneMenu completes tut_phone_bag.
	if PhoneMenu != null:
		var prev_scene: Node = get_tree().current_scene
		PhoneMenu.open_phone("bonds")
		PhoneMenu.close_phone()
		if prev_scene == null:
			GameState.menu_active = false
	_assert_true(QuestManager.is_quest_completed("tut_phone_bag"), "Opening PhoneMenu completes tut_phone_bag")
	_assert_true(QuestManager.is_tutorial_done("tut_phone_bag"), "tut_done_tut_phone_bag flag is recorded")

	# Unlocking run -> tut_skill_run -> ctrl_run completes it.
	_assert_true(QuestManager.start_tutorial_quest("tut_skill_run"), "tut_skill_run starts cleanly")
	_assert_true(QuestManager.notify_control_used("ctrl_run"), "ctrl_run completes tut_skill_run")
	_assert_true(QuestManager.is_quest_completed("tut_skill_run"), "tut_skill_run marks completed")

	# Combat unlock -> tut_skill_combat -> ctrl_attack + ctrl_dash completes it.
	_assert_true(QuestManager.start_tutorial_quest("tut_skill_combat"), "tut_skill_combat starts cleanly")
	_assert_true(QuestManager.notify_control_used("ctrl_attack"), "ctrl_attack progresses tut_skill_combat")
	_assert_true(QuestManager.is_quest_active("tut_skill_combat"), "tut_skill_combat stays active until dash is also tried")
	_assert_true(QuestManager.notify_control_used("ctrl_dash"), "ctrl_dash completes tut_skill_combat")
	_assert_true(QuestManager.is_quest_completed("tut_skill_combat"), "tut_skill_combat marks completed")

	# Receiving koin_pancing auto-starts tut_decoy_coin -> ctrl_coin completes it.
	GameState.add_item("koin_pancing", 1)
	_assert_true(QuestManager.is_quest_active("tut_decoy_coin"), "Adding koin_pancing starts tut_decoy_coin")
	_assert_true(QuestManager.notify_control_used("ctrl_coin"), "ctrl_coin completes tut_decoy_coin")
	_assert_true(QuestManager.is_quest_completed("tut_decoy_coin"), "tut_decoy_coin marks completed")

	# Unlocking hyper_focus -> tut_skill_focus -> activating skill completes it.
	GameState.unlock_skill("hyper_focus")
	_assert_true(QuestManager.start_tutorial_quest("tut_skill_focus"), "tut_skill_focus starts cleanly")
	_assert_true(SkillManager.activate_skill("hyper_focus"), "Hyper-Focus skill activates cleanly")
	_assert_true(QuestManager.is_quest_completed("tut_skill_focus"), "Activating hyper_focus completes tut_skill_focus")

	_reset_all()

func _test_park_street_visual_polish() -> void:
	_reset_all()
	Director.busy = false

	# 1. Verify PassingNPC variants 0..6 produce valid in-bounds SpriteFrames.
	for v: int in range(7):
		var vsf: SpriteFrames = PassingNPC.get_variant_frames(v)
		_assert_true(vsf != null and vsf.has_animation(&"idle") and vsf.has_animation(&"walk"), "PassingNPC variant %d builds idle and walk animations" % v)
		if vsf != null:
			for aname: StringName in [&"idle", &"walk"]:
				for i: int in range(vsf.get_frame_count(aname)):
					var at: AtlasTexture = vsf.get_frame_texture(aname, i) as AtlasTexture
					_assert_true(at != null and at.atlas != null, "PassingNPC variant %d %s[%d] has AtlasTexture" % [v, String(aname), i])
					if at != null and at.atlas != null:
						var sz: Vector2 = at.atlas.get_size()
						var r: Rect2 = at.region
						_assert_true(
							r.position.x >= 0.0 and r.position.y >= 0.0 and (r.position.x + r.size.x) <= sz.x and (r.position.y + r.size.y) <= sz.y,
							"PassingNPC variant %d %s[%d] region fits inside atlas" % [v, String(aname), i]
						)

	# 2. Verify Park bench sit alignment, reduced NewspaperProp proportion, and diverse park walkers.
	GameState.set_flag("beta_free_roam", true)
	var park_sc: Node2D = (load("res://levels/stage_1/park_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(park_sc)
	await get_tree().process_frame
	Director.busy = false

	var sit_spr: AnimatedSprite2D = park_sc.get_node_or_null("CharacterBody2D/SitSprite") as AnimatedSprite2D
	var paper_prop: Sprite2D = park_sc.get_node_or_null("CharacterBody2D/SitSprite/NewspaperProp") as Sprite2D
	_assert_true(sit_spr != null and is_equal_approx(sit_spr.position.y, -39.0), "Park SitSprite aligned to rest cleanly on bench seat")
	_assert_true(paper_prop != null and paper_prop.scale.x >= 1.2 and paper_prop.scale.y >= 1.2, "Park NewspaperProp enlarged for pickpocket readability")

	var fr_laura: Node2D = park_sc.get_node_or_null("FreeRoamLaura") as Node2D
	var fr_rina: Node2D = park_sc.get_node_or_null("FreeRoamRina") as Node2D
	_assert_true(fr_laura != null and fr_laura.position.x >= 500.0, "FreeRoamLaura aligned over ParkBench3")
	_assert_true(fr_rina != null and fr_rina.position.x <= 140.0, "FreeRoamRina aligned over ParkBench1")
	if fr_laura != null:
		var l_spr: AnimatedSprite2D = fr_laura.get_child(0) as AnimatedSprite2D
		_assert_true(l_spr != null and is_equal_approx(l_spr.position.y, -58.5), "FreeRoamLaura sit sprite aligned onto bench seat")
	if fr_rina != null:
		var r_spr: AnimatedSprite2D = fr_rina.get_child(0) as AnimatedSprite2D
		_assert_true(r_spr != null and is_equal_approx(r_spr.position.y, -58.5), "FreeRoamRina sit sprite aligned onto bench seat")

	var park_appearances: Dictionary = {}
	var park_passers: Node = park_sc.get_node_or_null("PassingNPCs")
	if park_passers != null:
		for child: Node in park_passers.get_children():
			var pnpc: PassingNPC = child as PassingNPC
			if pnpc != null and pnpc.anim != null and pnpc.anim.sprite_frames != null:
				var at: AtlasTexture = pnpc.anim.sprite_frames.get_frame_texture(&"idle", 0) as AtlasTexture
				if at != null and at.atlas != null:
					park_appearances[at.atlas.resource_path + "|" + str(at.region)] = true
	_assert_true(park_appearances.size() >= 3, "ParkScene PassingNPCs display at least 3 distinct NPC appearances")
	park_sc.queue_free()
	await get_tree().process_frame

	# 3. Verify Street FreeRoamDimas uses standing idle_male sprite and Street PassingNPCs use all 3 civilian rows + extras.
	var street_sc: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	add_child(street_sc)
	await get_tree().process_frame
	Director.busy = false

	var fr_dimas: Node2D = street_sc.get_node_or_null("FreeRoamDimas") as Node2D
	_assert_true(fr_dimas != null, "StreetScene creates FreeRoamDimas in free roam")
	if fr_dimas != null:
		var has_bench_poly: bool = false
		var dimas_anim: AnimatedSprite2D = null
		for ch: Node in fr_dimas.get_children():
			if ch is Polygon2D:
				has_bench_poly = true
			elif ch is AnimatedSprite2D:
				dimas_anim = ch as AnimatedSprite2D
		_assert_true(not has_bench_poly, "FreeRoamDimas removes placeholder sitting bench polygon")
		_assert_true(dimas_anim != null and dimas_anim.animation == &"idle_male", "FreeRoamDimas uses standing idle_male sprite")

	var street_appearances: Dictionary = {}
	var civ_rows: Dictionary = {}
	var street_passers: Node = street_sc.get_node_or_null("PassingNPCs")
	if street_passers != null:
		for child: Node in street_passers.get_children():
			var pnpc: PassingNPC = child as PassingNPC
			if pnpc != null and pnpc.anim != null and pnpc.anim.sprite_frames != null:
				var at: AtlasTexture = pnpc.anim.sprite_frames.get_frame_texture(&"idle", 0) as AtlasTexture
				if at != null and at.atlas != null:
					street_appearances[at.atlas.resource_path + "|" + str(at.region)] = true
					if at.atlas.resource_path.ends_with("npc_street_pedestrians.png"):
						civ_rows[int(at.region.position.y)] = true
	_assert_true(street_sc.get_node_or_null("PassingNPCs/WargaKantor") == null, "StreetScene removes HRD WargaKantor from office front")
	_assert_true(civ_rows.size() == 3, "StreetScene PassingNPCs use all 3 rows of npc_street_pedestrians.png")
	_assert_true(street_appearances.size() >= 4, "StreetScene PassingNPCs populate town with civilian + cafe NPC sprites")
	var alley_door: RoomExitDoor = street_sc.get_node_or_null("PintuGang") as RoomExitDoor
	var alley_spawn: Marker2D = street_sc.get_node_or_null("SpawnFromAlley") as Marker2D
	var park_sign: Node2D = street_sc.get_node_or_null("ParkDirectionSign") as Node2D
	_assert_true(alley_door != null and is_equal_approx(alley_door.position.x, 1330.0), "StreetScene places PintuGang at bus shelter alley gap (x=1330)")
	_assert_true(alley_door != null and alley_door.next_scene_path == "res://levels/stage_2/stage2_alley_scene.tscn", "PintuGang routes to stage2_alley_scene.tscn")
	_assert_true(alley_spawn != null and is_equal_approx(alley_spawn.position.x, 1330.0), "StreetScene defines SpawnFromAlley at x=1330")
	_assert_true(park_sign != null, "StreetScene displays ParkDirectionSign guiding player right toward Park")
	var street_clouds: Node2D = street_sc.get_node_or_null("SkyClouds") as Node2D
	_assert_true(street_clouds != null and street_clouds.get_child_count() >= 6, "StreetScene displays SkyClouds sky decoration")
	street_sc.queue_free()
	await get_tree().process_frame

	GameState.set_outfit_from_wardrobe("formal")
	var kos_rewind: Node2D = (load("res://node_2d.tscn") as PackedScene).instantiate() as Node2D
	kos_rewind.call("_prepare_past_timeline_state")
	_assert_eq(GameState.get_outfit(), "casual", "First Prolog finger-snap rewind resets MC outfit to casual")
	kos_rewind.queue_free()

	_reset_all()
