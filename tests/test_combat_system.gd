# Automated test suite for VisionCone, EnemyThug AI (patrol/notice/chase/instant-fail), Player Dash, and CombatSandbox scene.
extends Node

const THUG_SCENE: PackedScene = preload("res://core/enemies/enemy_thug.tscn")
const PLAYER_SCRIPT: Script = preload("res://character_body_2d.gd")

var _failures: Array[String] = []
var _passed: int = 0

func _ready() -> void:
	await get_tree().process_frame
	print("=== RUNNING COMBAT SYSTEM TESTS ===")

	await _test_vision_cone_and_cover()
	await _test_instant_fail_detection()
	await _test_chase_and_lose_sight()
	await _test_charge_attack_and_1hp_dodge()
	await _test_dash_defeats_enemy_and_spawns_trail()
	await _test_combat_sandbox_scene_loads()

	print("=== COMBAT TEST SUMMARY: %d passed, %d failed ===" % [_passed, _failures.size()])
	for err: String in _failures:
		push_error("TEST FAILURE: " + err)
	if _failures.is_empty():
		print("ALL COMBAT SYSTEM TESTS PASSED!")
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

func _make_player(pos: Vector2) -> CharacterBody2D:
	var player: CharacterBody2D = CharacterBody2D.new()
	player.add_to_group("player")
	player.position = pos
	player.set_script(PLAYER_SCRIPT)
	var col: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(14.0, 14.0)
	col.shape = rect
	player.add_child(col)
	return player

func _make_cover_wall(pos: Vector2, size: Vector2) -> StaticBody2D:
	var wall: StaticBody2D = StaticBody2D.new()
	wall.position = pos
	var col: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	col.shape = rect
	wall.add_child(col)
	return wall

func _reset_state() -> void:
	DialogueManager.close_dialogue()
	GameState.reset_run_state(true)
	QuestManager.reset_all_quests()
	Director.busy = false

func _test_vision_cone_and_cover() -> void:
	_reset_state()
	var arena: Node2D = Node2D.new()
	add_child(arena)

	var player: CharacterBody2D = _make_player(Vector2(80.0, 0.0))
	arena.add_child(player)

	var cone: VisionCone = VisionCone.new()
	cone.view_distance = 120.0
	cone.view_angle_deg = 60.0
	cone.detection_delay = 0.0
	cone.position = Vector2.ZERO
	arena.add_child(cone)

	await get_tree().physics_frame
	_assert_true(cone.is_target_visible(player), "VisionCone sees player directly ahead within range")

	player.position = Vector2(-60.0, 0.0)
	await get_tree().physics_frame
	_assert_true(not cone.is_target_visible(player), "VisionCone ignores player behind enemy")

	player.position = Vector2(180.0, 0.0)
	await get_tree().physics_frame
	_assert_true(not cone.is_target_visible(player), "VisionCone ignores player out of range")

	var wall: StaticBody2D = _make_cover_wall(Vector2(40.0, 0.0), Vector2(16.0, 48.0))
	arena.add_child(wall)
	player.position = Vector2(85.0, 0.0)
	await get_tree().physics_frame
	_assert_true(not cone.is_target_visible(player), "VisionCone line-of-sight is blocked by cover wall")

	arena.queue_free()
	await get_tree().process_frame

func _test_instant_fail_detection() -> void:
	_reset_state()
	var arena: Node2D = Node2D.new()
	add_child(arena)

	var thug: EnemyThug = THUG_SCENE.instantiate() as EnemyThug
	thug.position = Vector2.ZERO
	thug.detection_mode = EnemyThug.DetectionMode.INSTANT_FAIL
	thug.initial_facing = Vector2.RIGHT
	thug.detection_delay = 0.0
	arena.add_child(thug)

	var spotted_count: int = 0
	var caught_count: int = 0
	thug.player_spotted.connect(func(_e: EnemyThug) -> void: spotted_count += 1)
	thug.player_caught.connect(func(_e: EnemyThug) -> void: caught_count += 1)

	var player: CharacterBody2D = _make_player(Vector2(70.0, 0.0))
	arena.add_child(player)

	await get_tree().physics_frame
	await get_tree().physics_frame
	_assert_eq(spotted_count, 1, "INSTANT_FAIL thug emits player_spotted once")
	_assert_eq(caught_count, 1, "INSTANT_FAIL thug emits player_caught immediately")

	arena.queue_free()
	await get_tree().process_frame

func _test_chase_and_lose_sight() -> void:
	_reset_state()
	var arena: Node2D = Node2D.new()
	add_child(arena)

	var thug: EnemyThug = THUG_SCENE.instantiate() as EnemyThug
	thug.position = Vector2.ZERO
	thug.detection_mode = EnemyThug.DetectionMode.CHASE
	thug.initial_facing = Vector2.RIGHT
	thug.detection_delay = 0.0
	thug.notice_duration = 0.05
	thug.chase_duration = 0.15
	thug.search_duration = 0.10
	thug.patrol_speed = 40.0
	thug.chase_speed = 90.0
	arena.add_child(thug)

	var player: CharacterBody2D = _make_player(Vector2(95.0, 0.0))
	arena.add_child(player)

	await get_tree().physics_frame
	await get_tree().physics_frame
	_assert_eq(thug.get_state(), EnemyThug.State.NOTICE, "CHASE thug enters NOTICE when spotting player")

	# Move player out of sight and wait for NOTICE -> CHASE -> SEARCH -> PATROL.
	player.position = Vector2(-200.0, -200.0)
	await get_tree().create_timer(0.12).timeout
	_assert_eq(thug.get_state(), EnemyThug.State.CHASE, "CHASE thug transitions from NOTICE to CHASE")

	await get_tree().create_timer(0.35).timeout
	_assert_eq(thug.get_state(), EnemyThug.State.PATROL, "CHASE thug returns to PATROL after losing sight")

	arena.queue_free()
	await get_tree().process_frame

func _test_dash_defeats_enemy_and_spawns_trail() -> void:
	_reset_state()
	var arena: Node2D = Node2D.new()
	add_child(arena)

	var player: CharacterBody2D = _make_player(Vector2.ZERO)
	arena.add_child(player)

	var thug: EnemyThug = THUG_SCENE.instantiate() as EnemyThug
	thug.position = Vector2(36.0, 0.0)
	thug.detection_mode = EnemyThug.DetectionMode.INSTANT_FAIL
	thug.initial_facing = Vector2.LEFT
	arena.add_child(thug)

	var caught_count: int = 0
	var defeated_count: int = 0
	thug.player_caught.connect(func(_e: EnemyThug) -> void: caught_count += 1)
	thug.defeated.connect(func(_e: EnemyThug) -> void: defeated_count += 1)

	# Locked before unlocking skill.
	_assert_eq(thug.get_hp(), 1, "EnemyThug starts with 1 HP")
	_assert_eq(int(player.call("get_hp")), 1, "Player starts with 1 HP")
	_assert_true(not player.call("can_dash"), "Dash is locked until skill is unlocked")

	GameState.unlock_skill("dash")
	_assert_true(bool(player.call("can_dash")), "Dash is available after unlocking dash skill")

	var child_count_before: int = arena.get_child_count()
	var dashed: bool = bool(player.call("start_dash", Vector2.RIGHT))
	_assert_true(dashed, "Player starts dash successfully")
	_assert_true(bool(player.call("is_dashing")), "Player reports is_dashing() while dashing")
	_assert_true(not bool(player.call("can_dash")), "Dash enters cooldown immediately")
	_assert_true(arena.get_child_count() > child_count_before, "Dash spawns yellow speed trail ghost in parent")

	await get_tree().create_timer(0.22).timeout
	_assert_eq(defeated_count, 0, "Dashing through enemy does NOT kill enemy on contact")
	_assert_eq(thug.get_hp(), 1, "Enemy still has 1 HP after player dashes past")
	_assert_true(not thug.is_defeated(), "Enemy is still alive after dash contact")
	_assert_eq(caught_count, 0, "Dashing past enemy does not trigger player_caught")
	_assert_true(not bool(player.call("is_dashing")), "Player dash ends after dash_duration")

	# Now move within Space attack range and trigger Space attack -> instakill!
	player.position = thug.position + Vector2(-20.0, 0.0)
	await get_tree().physics_frame
	var attacked: bool = bool(player.call("start_attack", Vector2.RIGHT))
	_assert_true(attacked, "Player executes Space attack")
	_assert_eq(defeated_count, 1, "Space attack instakills enemy")
	_assert_eq(thug.get_hp(), 0, "Defeated enemy has 0 HP")
	_assert_true(thug.is_defeated(), "Enemy enters DEFEATED state")

	arena.queue_free()
	await get_tree().process_frame

func _test_charge_attack_and_1hp_dodge() -> void:
	_reset_state()
	var arena: Node2D = Node2D.new()
	add_child(arena)

	var player: CharacterBody2D = _make_player(Vector2(22.0, 0.0))
	arena.add_child(player)
	GameState.unlock_skill("dash")

	var thug: EnemyThug = THUG_SCENE.instantiate() as EnemyThug
	thug.position = Vector2.ZERO
	thug.detection_mode = EnemyThug.DetectionMode.CHASE
	thug.initial_facing = Vector2.RIGHT
	thug.detection_delay = 0.0
	thug.notice_duration = 0.02
	thug.charge_duration = 0.20
	thug.attack_range = 32.0
	thug.attack_hit_radius = 32.0
	arena.add_child(thug)

	var charging_started: bool = false
	thug.attack_charging.connect(func(_e: EnemyThug, _dur: float) -> void: charging_started = true)

	# Let thug enter CHARGING and verify visible telegraph.
	await get_tree().create_timer(0.08).timeout
	_assert_true(charging_started, "Enemy emits attack_charging before hitting")
	_assert_eq(thug.get_state(), EnemyThug.State.CHARGING, "Enemy enters CHARGING telegraph state")
	_assert_true(thug.charge_telegraph != null and thug.charge_telegraph.visible, "ChargeTelegraph is visible while charging")

	# Player dodges out of range during charge -> survives with 1 HP.
	player.position = Vector2(90.0, 0.0)
	await get_tree().create_timer(0.20).timeout
	_assert_eq(int(player.call("get_hp")), 1, "Dodging out of charge radius keeps player at 1 HP")

	# Now let thug charge and hit stationary player -> lethal 1 HP damage.
	player.position = Vector2(18.0, 0.0)
	await get_tree().create_timer(0.75).timeout
	_assert_eq(int(player.call("get_hp")), 0, "Taking an un-dodged charged hit drops player 1 HP to 0")
	_assert_true(not bool(player.call("is_alive")), "Player reports not alive at 0 HP")

	arena.queue_free()
	await get_tree().process_frame

func _test_combat_sandbox_scene_loads() -> void:
	_reset_state()
	var packed: PackedScene = load("res://levels/stage_2/combat_sandbox.tscn") as PackedScene
	_assert_true(packed != null, "combat_sandbox.tscn loads cleanly")
	if packed == null:
		return

	var sandbox: Node2D = packed.instantiate() as Node2D
	add_child(sandbox)
	await get_tree().process_frame
	await get_tree().process_frame

	_assert_true(GameState.has_skill("dash"), "CombatSandbox unlocks dash skill on ready")
	_assert_true(QuestManager.is_quest_active("level_3_gang_sempit"), "CombatSandbox starts level_3_gang_sempit quest")
	_assert_true(sandbox.get_node_or_null("Enemies/PatrolThugChase") != null, "CombatSandbox has chasing patrol thug")
	_assert_true(sandbox.get_node_or_null("Enemies/GuardThugFail") != null, "CombatSandbox has instant-fail guard thug")
	_assert_true(sandbox.get_node_or_null("PakHendra") != null, "CombatSandbox has Pak Hendra rescue target")

	sandbox.queue_free()
	await get_tree().process_frame
