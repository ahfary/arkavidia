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

	# Pick up KunciKost -> unlocks PintuKamar immediately.
	kunci.interact(player)
	await get_tree().create_timer(0.25).timeout
	_assert_eq(GameState.get_item_count("kunci_kost"), 1, "GroundItem kunci_kost added to inventory")
	_assert_true(not is_instance_valid(kunci), "Collected KunciKost frees itself")
	_assert_true(pintu.is_ready_to_exit(), "PintuKamar unlocks once KunciKost is collected")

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
