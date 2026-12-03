# Level1Room: sets up Stage 1-1 quests, spawns random floor trash with Y-sorting, and handles level restart.
extends Node2D

const TRASH_SCENE: PackedScene = preload("res://core/interaction/trash_pile.tscn")

@export var initial_quest_id: String = "level_1_persiapan"
@export var trash_quest_id: String = "side_bersihin_sampah"
@export var location_name_key: String = "LOC_KOST"
@export var intro_lines: Array[String] = []
@export_range(1, 5, 1) var trash_count: int = 3
@export var trash_spawn_rect: Rect2 = Rect2(130.0, 276.0, 390.0, 12.0)
@export var trash_min_spacing: float = 72.0

var _restarting: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	y_sort_enabled = true
	
	_rng.randomize()

	if Director.next_spawn != "":
		var spawn: Node2D = get_node_or_null(Director.next_spawn) as Node2D
		if spawn != null:
			$CharacterBody2D.global_position = spawn.global_position
		Director.next_spawn = ""

	if trash_quest_id.is_empty() or not QuestManager.is_quest_completed(trash_quest_id):
		_spawn_random_trash()

	await Director.fade_in()
	Director.show_location_banner(location_name_key)

	if Director.debug_replay_cutscenes and intro_lines.size() > 0:
		Director.visited[scene_file_path] = true
		await Director.play_cutscene(intro_lines)

	Director.busy = false

	_start_quest_if_needed(initial_quest_id)

func unlock_post_cutscene_room_tasks() -> void:
	GameState.set_flag("stage1_cutscene_done", true)
	_start_quest_if_needed(trash_quest_id)

func _unhandled_input(event: InputEvent) -> void:
	if _restarting or GameState.is_input_locked():
		return
	if event.is_action_pressed("restart"):
		_restarting = true
		get_viewport().set_input_as_handled()
		GameState.reset_run_state()
		QuestManager.reset_all_quests()
		Director.change_room(scene_file_path, "")

func _start_quest_if_needed(quest_id: String) -> void:
	if quest_id.is_empty():
		return
	if QuestManager.get_quest_status(quest_id) == QuestProgress.Status.NOT_STARTED:
		QuestManager.start_quest_by_id(quest_id)

func _spawn_random_trash() -> void:
	if TRASH_SCENE == null or trash_count <= 0:
		return

	var avoid_points: Array[Vector2] = _collect_avoid_points()
	var spawned_points: Array[Vector2] = []

	for i: int in range(trash_count):
		var pos: Vector2 = _pick_random_floor_point(spawned_points, avoid_points, i)
		spawned_points.append(pos)
		var trash: TrashPile = TRASH_SCENE.instantiate() as TrashPile
		if trash == null:
			continue
		trash.name = "Sampah_%d" % (i + 1)
		trash.position = pos
		add_child(trash)

func _collect_avoid_points() -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for node_name: String in ["CharacterBody2D", "KunciKost", "PintuKamar"]:
		var node: Node2D = get_node_or_null(node_name) as Node2D
		if node != null:
			pts.append(node.position)
	return pts

func _pick_random_floor_point(existing: Array[Vector2], avoid: Array[Vector2], fallback_index: int) -> Vector2:
	for _attempt: int in range(40):
		var candidate: Vector2 = Vector2(
			_rng.randf_range(trash_spawn_rect.position.x, trash_spawn_rect.end.x),
			_rng.randf_range(trash_spawn_rect.position.y, trash_spawn_rect.end.y)
		)
		if _is_point_clear(candidate, existing, avoid):
			return candidate

	# Spaced fallback along the floor if random tries fail to find wide spacing.
	var step_x: float = trash_spawn_rect.size.x / float(maxi(1, trash_count))
	var fallback_x: float = clampf(
		trash_spawn_rect.position.x + step_x * (float(fallback_index) + 0.5),
		trash_spawn_rect.position.x,
		trash_spawn_rect.end.x
	)
	var fallback_y: float = trash_spawn_rect.position.y + trash_spawn_rect.size.y * 0.5
	return Vector2(fallback_x, fallback_y)

func _is_point_clear(candidate: Vector2, existing: Array[Vector2], avoid: Array[Vector2]) -> bool:
	for other: Vector2 in existing:
		if candidate.distance_to(other) < trash_min_spacing:
			return false
	for obstacle: Vector2 in avoid:
		if candidate.distance_to(obstacle) < 42.0:
			return false
	return true
