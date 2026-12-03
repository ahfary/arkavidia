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
	await _test_interact_animation_on_e_press()
	await _test_prolog_storyline_assets_and_flow()
	await _test_stage1_copet_storyline_and_assets()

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
	_assert_eq(
		QuestManager.get_npc_marker_state("pak_budi", ["side_kopi_budi"]),
		QuestManager.MarkerState.QUEST_AVAILABLE,
		"Pak Budi offers side quest initially"
	)

	# Player already picked up coffee before talking to Pak Budi.
	GameState.add_item("kopi_sachet", 1)

	# Simulate talking to Pak Budi and accepting quest during conversation.
	var ctx: Dictionary = QuestManager.begin_npc_interaction("pak_budi")
	QuestManager.start_quest_by_id("side_kopi_budi")
	QuestManager.finish_npc_interaction("pak_budi", ctx)

	var side_prog: QuestProgress = QuestManager.get_quest_progress("side_kopi_budi")
	_assert_true(side_prog != null, "Side quest started")
	_assert_true(side_prog.is_objective_completed("ambil_kopi"), "Retroactive inventory item completes ambil_kopi")
	_assert_true(not side_prog.is_objective_completed("antar_kopi"), "Same conversation does not auto-complete antar_kopi")
	_assert_eq(
		QuestManager.get_npc_marker_state("pak_budi", ["side_kopi_budi"]),
		QuestManager.MarkerState.OBJECTIVE_TARGET,
		"Pak Budi marker switches to OBJECTIVE_TARGET when player holds coffee"
	)

	# Next interaction with Pak Budi delivers and consumes coffee, completing quest and granting reward.
	var ctx2: Dictionary = QuestManager.begin_npc_interaction("pak_budi")
	QuestManager.finish_npc_interaction("pak_budi", ctx2)
	_assert_true(QuestManager.is_quest_completed("side_kopi_budi"), "Side quest completed on second talk")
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
			street_bg != null and street_bg.texture != null and street_bg.texture.resource_path.ends_with("bg_street_wide (1).png"),
			"StreetScene uses bg_street_wide (1).png background"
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
			park_bg != null and park_bg.texture != null and park_bg.texture.resource_path.ends_with("bg_park_bench (1).png"),
			"ParkScene uses bg_park_bench (1).png background"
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

	# Verify AudioManager plays Backsound 1.wav with adjusted volume.
	_assert_eq(AudioManager.get_current_bgm_path(), "res://Music/Backsound 1.wav", "AudioManager loads Backsound 1.wav")
	_assert_true(AudioManager.is_bgm_playing(), "AudioManager plays Backsound 1.wav automatically")
	_assert_true(AudioManager.get_bgm_volume_db() < 0.0, "AudioManager lowers Backsound 1 volume below 0 dB")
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

	# Simulate pressing P to enable dev mode.
	var p_key: InputEventKey = InputEventKey.new()
	p_key.physical_keycode = KEY_P
	_assert_true(InputMap.event_is_action(p_key, &"toggle_dev_mode"), "Key P maps to toggle_dev_mode")
	var p_action: InputEventAction = InputEventAction.new()
	p_action.action = &"toggle_dev_mode"
	p_action.pressed = true
	GameState._unhandled_input(p_action)
	_assert_true(GameState.is_dev_mode(), "Pressing P enables dev mode")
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
	GameState.set_dev_mode(true)
	_assert_true(bool(player.call("can_dash")), "Player can dash when dev mode (P) is enabled")

	var dashed: bool = bool(player.call("start_dash", Vector2.RIGHT))
	_assert_true(dashed, "Player starts dash cleanly")
	_assert_true(SkillManager.is_skill_active("dash"), "SkillManager marks dash active during dash")
	_assert_true(not bool(player.call("can_dash")), "Player cannot dash again while dashing")

	await get_tree().create_timer(0.22).timeout
	_assert_true(thug.is_defeated(), "Dash deals instakill damage to EnemyThug along path")
	_assert_eq(thug.get_hp(), 0, "EnemyThug drops to 0 HP on dash hit")
	_assert_true(not bool(player.call("is_dashing")), "Dash finishes after duration")
	_assert_true(SkillManager.get_cooldown_remaining("dash") > 1.0, "SkillManager starts Dash cooldown after dash ends")
	_assert_true(float(player.call("get_dash_cooldown_remaining")) > 1.0, "Player reports positive Dash cooldown")
	_assert_true(not bool(player.call("can_dash")), "Player cannot dash while on cooldown")

	SkillManager._process(dash_skill.cooldown + 0.1)
	_assert_eq(SkillManager.get_cooldown_remaining("dash"), 0.0, "Dash cooldown expires cleanly")
	_assert_true(bool(player.call("can_dash")), "Player can dash again once cooldown ends")

	arena.queue_free()
	await get_tree().process_frame

	# Verify all playable scenes share the full 8-frame looping player animations.
	for scene_path: String in [
		"res://node_2d.tscn",
		"res://levels/stage_1/street_scene.tscn",
		"res://levels/stage_1/park_scene.tscn",
		"res://levels/stage_2/combat_sandbox.tscn",
	]:
		var packed_sc: PackedScene = load(scene_path) as PackedScene
		_assert_true(packed_sc != null, "%s loads for animation check" % scene_path)
		if packed_sc != null:
			var inst: Node = packed_sc.instantiate()
			var anim_sprite: AnimatedSprite2D = inst.get_node_or_null("CharacterBody2D/AnimatedSprite2D") as AnimatedSprite2D
			_assert_true(anim_sprite != null and anim_sprite.sprite_frames != null, "%s has player SpriteFrames" % scene_path)
			if anim_sprite != null and anim_sprite.sprite_frames != null:
				var sf: SpriteFrames = anim_sprite.sprite_frames
				for anim_name: StringName in [&"idle", &"walk", &"run"]:
					_assert_eq(sf.get_frame_count(anim_name), 8, "%s %s animation has all 8 frames" % [scene_path, String(anim_name)])
					_assert_true(sf.get_animation_loop(anim_name), "%s %s animation loops cleanly" % [scene_path, String(anim_name)])
			inst.queue_free()
	await get_tree().process_frame

func _test_music_playlist_and_location_banner() -> void:
	_reset_all()
	Director.busy = false

	# Verify playlist contains both Backsound 1 and Backsound 2 and loops 1 -> 2 -> 1.
	var playlist: Array[String] = AudioManager.get_playlist()
	_assert_eq(playlist.size(), 2, "AudioManager playlist has 2 tracks")
	_assert_eq(playlist[0], "res://Music/Backsound 1.wav", "Playlist track 1 is Backsound 1.wav")
	_assert_eq(playlist[1], "res://Music/Backsound 2.wav", "Playlist track 2 is Backsound 2.wav")

	AudioManager.start_playlist(0)
	_assert_eq(AudioManager.get_current_bgm_path(), "res://Music/Backsound 1.wav", "Playlist starts on Backsound 1.wav")
	_assert_true(AudioManager.is_bgm_playing(), "Backsound 1 plays")

	AudioManager._on_bgm_finished()
	_assert_eq(AudioManager.get_current_bgm_path(), "res://Music/Backsound 2.wav", "Finishing track 1 advances to Backsound 2.wav")
	_assert_true(AudioManager.is_bgm_playing(), "Backsound 2 plays")

	AudioManager._on_bgm_finished()
	_assert_eq(AudioManager.get_current_bgm_path(), "res://Music/Backsound 1.wav", "Finishing track 2 loops back to Backsound 1.wav")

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
		_assert_eq(frames.get_frame_count(&"interact"), 8, "interact animation has all 8 frames")
		_assert_true(not frames.get_animation_loop(&"interact"), "interact animation plays once without looping")
		var tex0: Texture2D = frames.get_frame_texture(&"interact", 0)
		_assert_true(
			tex0 is AtlasTexture and (tex0 as AtlasTexture).atlas.resource_path.ends_with("assets/sprites/interact_spritesheet.png"),
			"interact frames use assets/sprites/interact_spritesheet.png"
		)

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

	# 2. Verify CV uses bottom-right small paper in Objek.png and Trash uses Objek.png.
	var cv_tex: AtlasTexture = load("res://assets/sprites/cv_paper.tres") as AtlasTexture
	_assert_true(cv_tex != null and cv_tex.atlas.resource_path.ends_with("Asset Gamevidia/Objek/Objek.png"), "CV uses Asset Gamevidia/Objek/Objek.png")
	if cv_tex != null:
		_assert_eq(cv_tex.region, Rect2(144, 146, 15, 12), "CV crops bottom-right small paper from Objek.png")

	var trash_packed: PackedScene = load("res://core/interaction/trash_pile.tscn") as PackedScene
	var trash_inst: TrashPile = trash_packed.instantiate() as TrashPile
	var trash_sprite: Sprite2D = trash_inst.get_node_or_null("Sprite2D") as Sprite2D
	_assert_true(trash_sprite != null and trash_sprite.texture.resource_path.ends_with("Asset Gamevidia/Objek/Objek.png"), "TrashPile uses Asset Gamevidia/Objek/Objek.png")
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

	# 5. Verify blue-ish effect + screen flash transition for going to past and going back to future.
	await Director.play_time_travel_surge(true)
	var blue_rect: ColorRect = Director.get_time_blue_rect()
	var flash_rect: ColorRect = Director.get_time_flash_rect()
	_assert_true(blue_rect != null and blue_rect.visible and blue_rect.color.b > blue_rect.color.r, "Past transition displays blue-ish overlay")
	_assert_true(flash_rect != null and flash_rect.visible and flash_rect.modulate.a >= 0.95, "Past transition triggers full screen flash")
	await Director.fade_in()
	_assert_true(not blue_rect.visible and not flash_rect.visible, "Time travel overlay clears cleanly after fade_in")

	await Director.play_time_travel_surge(false)
	_assert_true(blue_rect.visible and blue_rect.color.b > blue_rect.color.r, "Future transition displays blue-ish overlay")
	_assert_true(flash_rect.visible and flash_rect.modulate.a >= 0.95, "Future transition triggers full screen flash")
	await Director.fade_in()
	Director.busy = false

	# 6. Verify Street, Park Butterfly, Boss Office, and Workspace Epilogue scene assets.
	var street_sc: Node2D = (load("res://levels/stage_1/street_scene.tscn") as PackedScene).instantiate() as Node2D
	_assert_true(street_sc.get_node_or_null("PintuKantor") != null, "StreetScene has PintuKantor office entrance")
	_assert_true(street_sc.get_node_or_null("SpawnFromOffice") != null, "StreetScene has SpawnFromOffice marker")
	street_sc.queue_free()

	var park_sc: Node2D = (load("res://levels/stage_1/park_scene.tscn") as PackedScene).instantiate() as Node2D
	var bfly: AnimatedSprite2D = park_sc.get_node_or_null("AngelButterfly") as AnimatedSprite2D
	_assert_true(bfly != null and bfly.sprite_frames != null and bfly.sprite_frames.get_frame_count(&"fly") == 8, "ParkScene has 8-frame AngelButterfly")
	if bfly != null and bfly.sprite_frames != null:
		var b_tex: AtlasTexture = bfly.sprite_frames.get_frame_texture(&"fly", 0) as AtlasTexture
		_assert_true(b_tex != null and b_tex.atlas.resource_path.ends_with("entity_angel_butterfly_spritesheet.png"), "AngelButterfly uses entity_angel_butterfly_spritesheet.png")
	var bench_spot: Marker2D = park_sc.get_node_or_null("BenchSpot") as Marker2D
	_assert_true(bench_spot != null and is_equal_approx(bench_spot.position.y, 287.0), "Park BenchSpot aligns sitting character with bench seat and sidewalk")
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
		_assert_true(boss_tex != null and boss_tex.atlas.resource_path.ends_with("npc_boss_idle_spritesheet.png"), "BossSprite uses npc_boss_idle_spritesheet.png")
	boss_sc.queue_free()

	var ws_sc: Node2D = (load("res://levels/stage_1/office_workspace_scene.tscn") as PackedScene).instantiate() as Node2D
	var ws_bg: Sprite2D = ws_sc.get_node_or_null("Background") as Sprite2D
	var ws_cam: Camera2D = ws_sc.get_node_or_null("Camera2D") as Camera2D
	_assert_true(ws_bg != null and ws_bg.texture.resource_path.ends_with("bg_office_workspace_morning.png"), "OfficeWorkspaceScene uses bg_office_workspace_morning.png")
	_assert_true(ws_cam != null, "OfficeWorkspaceScene has Camera2D for epilogue zoom")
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

	# 4. Verify ParkScene Stage 1 actors (CopetActor, KorbanActor, NewspaperProp).
	var park_sc: Node2D = (load("res://levels/stage_1/park_scene.tscn") as PackedScene).instantiate() as Node2D
	_assert_true(park_sc.get_node_or_null("CopetActor/CatchArea") != null, "ParkScene has CopetActor and CatchArea")
	_assert_true(park_sc.get_node_or_null("KorbanActor") != null, "ParkScene has KorbanActor")
	_assert_true(park_sc.get_node_or_null("CharacterBody2D/SitSprite/NewspaperProp") != null, "ParkScene has NewspaperProp disguise on SitSprite")
	park_sc.queue_free()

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
	_assert_true(street_s1.get_node_or_null("Stage1EndOverlay/EndPanel") != null, "StreetScene has Stage1EndOverlay completion panel")
	street_s1.queue_free()
	await get_tree().process_frame
