# Level1Room: manages Stage 1 Kos room phases (Step 1 key, Step 3 CV, Step 6 room cleaning, Step 7 sleep glow cutscene, Step 8 past wake-up).
extends Node2D

const TRASH_SCENE: PackedScene = preload("res://core/interaction/trash_pile.tscn")

@export var outfit_quest_id: String = "prolog_0_ganti_baju"
@export var initial_quest_id: String = "level_1_persiapan"
@export var trash_quest_id: String = "side_bersihin_sampah"
@export var location_name_key: String = "LOC_KOST"
@export var intro_lines: Array[String] = []
@export_range(1, 5, 1) var trash_count: int = 3
@export var trash_spawn_rect: Rect2 = Rect2(145.0, 278.0, 350.0, 11.0)
@export var trash_min_spacing: float = 72.0

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var player_anim: AnimatedSprite2D = $CharacterBody2D/AnimatedSprite2D
@onready var extra_anim: AnimatedSprite2D = get_node_or_null("CharacterBody2D/ExtraActionSprite") as AnimatedSprite2D
@onready var hand_glow_light: Polygon2D = get_node_or_null("CharacterBody2D/HandGlowLight") as Polygon2D
@onready var camera: Camera2D = get_node_or_null("CharacterBody2D/Camera2D") as Camera2D
@onready var quest_hud: CanvasLayer = get_node_or_null("QuestHUD") as CanvasLayer
@onready var night_modulate: CanvasModulate = get_node_or_null("NightModulate") as CanvasModulate
@onready var window_sunlight: Polygon2D = get_node_or_null("WindowSunlight") as Polygon2D
@onready var pintu_kamar: RoomExitDoor = $PintuKamar
@onready var kasur: Interactable = get_node_or_null("Kasur") as Interactable
@onready var berkas_lamaran: Interactable = get_node_or_null("BerkasLamaran") as Interactable
@onready var kunci_kost: Interactable = get_node_or_null("KunciKost") as Interactable
@onready var lemari: Interactable = get_node_or_null("Lemari") as Interactable
@onready var ibu_kos_actor: Node2D = get_node_or_null("IbuKosActor") as Node2D
@onready var ibu_kos_anim: AnimatedSprite2D = get_node_or_null("IbuKosActor/AnimatedSprite2D") as AnimatedSprite2D

var _restarting: bool = false
var _sleep_cutscene_running: bool = false
var _ibu_cutscene_running: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	y_sort_enabled = true
	_rng.randomize()

	if Director.next_spawn != "":
		var spawn: Node2D = get_node_or_null(Director.next_spawn) as Node2D
		if spawn != null:
			player.global_position = spawn.global_position
		Director.next_spawn = ""

	_setup_door_gates()
	if pintu_kamar != null and not pintu_kamar.interacted.is_connected(_on_door_interacted):
		pintu_kamar.interacted.connect(_on_door_interacted)
	if kasur != null:
		kasur.interacted.connect(_on_bed_interacted)
	if not QuestManager.quest_completed.is_connected(_on_quest_completed):
		QuestManager.quest_completed.connect(_on_quest_completed)
	if not GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.connect(_on_outfit_changed)

	var is_stage1: bool = GameState.is_stage_1_active()
	if is_stage1:
		_configure_stage1_room_before_fade()
	elif _should_spawn_trash():
		_spawn_random_trash()

	var in_past: bool = bool(GameState.get_flag("in_past", false))
	var park_done: bool = bool(GameState.get_flag("park_cutscene_done", false))
	var past_wakeup_pending: bool = not is_stage1 and in_past and not bool(GameState.get_flag("past_wakeup_done", false))
	var is_first_opening: bool = (
		not is_stage1
		and not bool(GameState.get_flag("intro_camera_done", false))
		and not in_past
		and not park_done
		and not QuestManager.is_quest_completed(outfit_quest_id)
		and not QuestManager.is_quest_active("prolog_3_ambil_dokumen")
	)
	if camera != null:
		if past_wakeup_pending:
			if quest_hud != null:
				quest_hud.visible = false
			Director.snap_camera_focus(camera, Vector2(268.0, 228.0), Vector2(1.75, 1.75))
		elif is_first_opening:
			Director.snap_camera_focus(camera, Vector2(226.0, 224.0), Vector2(1.45, 1.45))

	await Director.fade_in()
	Director.show_location_banner(location_name_key)

	if is_first_opening:
		GameState.set_flag("intro_camera_done", true)
		if camera != null:
			Director.reset_camera(camera, player, 1.15)

	if not is_stage1 and Director.debug_replay_cutscenes and intro_lines.size() > 0:
		Director.visited[scene_file_path] = true
		await Director.play_cutscene(intro_lines)

	Director.busy = false
	await _handle_room_entry_story()
	if pintu_kamar != null:
		pintu_kamar.refresh_door_marker()

func unlock_post_cutscene_room_tasks() -> void:
	GameState.set_flag("street_cutscene_done", true)
	GameState.set_flag("park_cutscene_done", true)
	_start_quest_if_needed(trash_quest_id)

func _unhandled_input(event: InputEvent) -> void:
	if _restarting or _sleep_cutscene_running or _ibu_cutscene_running or GameState.is_input_locked():
		return
	if event.is_action_pressed("restart"):
		_restarting = true
		get_viewport().set_input_as_handled()
		if GameState.is_stage_1_active():
			GameState.start_stage_1(1)
			Director.change_room("res://levels/stage_1/park_scene.tscn", "BenchSpot")
		else:
			GameState.reset_run_state(true)
			QuestManager.reset_all_quests()
			Director.change_room(scene_file_path, "")

func _should_spawn_trash() -> bool:
	if GameState.is_stage_1_active():
		return false
	if bool(GameState.get_flag("in_past", false)):
		return true
	if bool(GameState.get_flag("room_cleaned_done", false)):
		return false
	if not trash_quest_id.is_empty() and QuestManager.is_quest_completed(trash_quest_id):
		return false
	return true

func _handle_room_entry_story() -> void:
	if GameState.is_stage_1_active():
		await _handle_stage1_room_entry()
		return

	var in_past: bool = bool(GameState.get_flag("in_past", false))
	var park_done: bool = bool(GameState.get_flag("park_cutscene_done", false))
	var room_cleaned: bool = bool(GameState.get_flag("room_cleaned_done", false))
	var past_wakeup_done: bool = bool(GameState.get_flag("past_wakeup_done", false))

	if in_past:
		if not past_wakeup_done:
			GameState.set_flag("past_wakeup_done", true)
			Director.busy = true
			if quest_hud != null:
				quest_hud.visible = false
			if camera != null:
				Director.start_camera_tween(camera, Vector2(238.0, 214.0), Vector2(1.34, 1.34), 2.4)
			await _play_dialogue("prolog_kos_past_wakeup")
			if camera != null:
				await Director.reset_camera(camera, player, 0.75)
			if quest_hud != null:
				quest_hud.visible = true
			Director.busy = false
		_start_quest_if_needed("prolog_8_masa_lalu")
		return

	if park_done and not room_cleaned:
		if QuestManager.is_quest_active("prolog_6_pulang_kos"):
			QuestManager.notify_location_reached("kamar_kos_bersih")
		if not bool(GameState.get_flag("kos_clean_intro_done", false)):
			GameState.set_flag("kos_clean_intro_done", true)
			Director.busy = true
			if quest_hud != null:
				quest_hud.visible = false
			if player != null:
				player.call("set_cutscene_animation", &"walk", true)
				var step_in_pos: Vector2 = Vector2(428.0, 290.0)
				var step_tw: Tween = create_tween()
				step_tw.tween_property(player, "global_position", step_in_pos, 0.75).set_trans(Tween.TRANS_LINEAR)
				if camera != null:
					Director.start_camera_tween(camera, Vector2(390.0, 218.0), Vector2(1.48, 1.48), 0.85)
				await step_tw.finished
				player.call("clear_cutscene_animation")
				if player_anim != null:
					player_anim.flip_h = true
			await _play_dialogue("prolog_kos_decide_clean")
			if camera != null:
				await Director.reset_camera(camera, player, 0.65)
			if quest_hud != null:
				quest_hud.visible = true
			Director.busy = false
		_start_quest_if_needed(trash_quest_id)
		return

	if QuestManager.is_quest_active("prolog_3_ambil_dokumen"):
		return

	if not QuestManager.is_quest_completed(outfit_quest_id) and not QuestManager.is_quest_completed(initial_quest_id) and not QuestManager.is_quest_active(initial_quest_id):
		_start_quest_if_needed(outfit_quest_id)
	elif not QuestManager.is_quest_completed(initial_quest_id):
		_start_quest_if_needed(initial_quest_id)

func _setup_door_gates() -> void:
	if pintu_kamar == null:
		return
	pintu_kamar.custom_gate = _evaluate_kos_door_gate
	pintu_kamar.custom_marker_check = _should_highlight_kos_door

func _on_outfit_changed(_outfit_id: String) -> void:
	if pintu_kamar != null:
		pintu_kamar.refresh_door_marker()

func _evaluate_kos_door_gate() -> Dictionary:
	if GameState.is_stage_1_active():
		var phase: int = GameState.get_stage_1_phase()
		if phase == 2:
			if not bool(GameState.get_flag("stage1_kos_knock_done", false)):
				return {"allowed": false, "dialogue_id": "", "notify_id": ""}
			return {"allowed": false, "dialogue_id": "stage1_kos_need_sleep_first", "notify_id": ""}
		if phase == 4:
			return {"allowed": false, "dialogue_id": "stage1_kos_need_sleep_first", "notify_id": ""}
		if phase == 6:
			return {"allowed": true, "dialogue_id": "", "notify_id": "pintu_keluar_minimarket"}
		return {"allowed": true, "dialogue_id": "", "notify_id": ""}

	if QuestManager.is_quest_active(outfit_quest_id):
		return {"allowed": false, "dialogue_id": "prolog_door_need_formal", "notify_id": ""}

	if QuestManager.is_quest_active(initial_quest_id):
		if GameState.get_outfit() != "formal":
			return {"allowed": false, "dialogue_id": "prolog_door_need_formal", "notify_id": ""}
		return {"allowed": true, "dialogue_id": "", "notify_id": ""}

	if QuestManager.is_quest_active("prolog_3_ambil_dokumen"):
		if GameState.get_outfit() != "formal":
			return {"allowed": false, "dialogue_id": "prolog_door_need_formal", "notify_id": ""}
		if not GameState.has_item("berkas_lamaran", 1):
			return {"allowed": false, "dialogue_id": "prolog_door_need_cv", "notify_id": ""}
		return {"allowed": true, "dialogue_id": "", "notify_id": "pintu_keluar_kantor"}

	if QuestManager.is_quest_active("side_bersihin_sampah") or QuestManager.is_quest_active("prolog_7_tidur"):
		return {"allowed": false, "dialogue_id": "prolog_door_clean_first", "notify_id": ""}

	if QuestManager.is_quest_active("prolog_8_masa_lalu"):
		if GameState.get_outfit() != "formal":
			return {"allowed": false, "dialogue_id": "prolog_door_need_formal", "notify_id": ""}
		if not GameState.has_item("kunci_kost", 1) or not GameState.has_item("berkas_lamaran", 1):
			return {"allowed": false, "dialogue_id": "prolog_door_past_need_both", "notify_id": ""}
		return {"allowed": true, "dialogue_id": "", "notify_id": "pintu_keluar_past"}

	return {"allowed": true, "dialogue_id": "", "notify_id": ""}

func _should_highlight_kos_door() -> bool:
	if QuestManager.is_target_objective_active(QuestObjective.ObjectiveType.INTERACT_OBJECT, "pintu_keluar_kantor"):
		return true
	if QuestManager.is_target_objective_active(QuestObjective.ObjectiveType.INTERACT_OBJECT, "pintu_keluar_past"):
		return true
	if QuestManager.is_target_objective_active(QuestObjective.ObjectiveType.INTERACT_OBJECT, "pintu_ibu_kos"):
		return true
	if QuestManager.is_target_objective_active(QuestObjective.ObjectiveType.INTERACT_OBJECT, "pintu_keluar_minimarket"):
		return true
	return false

func _on_quest_completed(quest_id: String, _outcome: int) -> void:
	if quest_id == trash_quest_id and not bool(GameState.get_flag("in_past", false)):
		GameState.set_flag("room_cleaned_done", true)
		_start_quest_if_needed("prolog_7_tidur")

func _on_bed_interacted(_actor: Node2D) -> void:
	if _sleep_cutscene_running or _ibu_cutscene_running:
		return
	if GameState.is_stage_1_active():
		var phase: int = GameState.get_stage_1_phase()
		if phase == 2 and bool(GameState.get_flag("stage1_kos_knock_done", false)):
			_play_sleep_and_rewind_cutscene(
				"stage1_kos_hungry_rewind",
				"",
				"res://levels/stage_1/park_scene.tscn",
				"BenchSpot",
				_prepare_stage1_past_3
			)
		elif phase == 4 and bool(GameState.get_flag("stage1_step4_ready", false)):
			_play_sleep_and_rewind_cutscene(
				"",
				"stage1_kos_step4_glow",
				"res://levels/stage_1/park_scene.tscn",
				"BenchSpot",
				_prepare_stage1_past_5
			)
		return
	if not bool(GameState.get_flag("room_cleaned_done", false)) or bool(GameState.get_flag("in_past", false)):
		return
	_play_sleep_and_rewind_cutscene(
		"prolog_kos_sleep_intro",
		"prolog_kos_hand_glow",
		scene_file_path,
		"BedWakeSpawn",
		_prepare_past_timeline_state
	)

func _play_sleep_and_rewind_cutscene(
	pre_glow_dialogue: String = "prolog_kos_sleep_intro",
	post_glow_dialogue: String = "prolog_kos_hand_glow",
	dest_scene: String = "",
	dest_spawn: String = "BedWakeSpawn",
	on_peak: Callable = Callable()
) -> void:
	if dest_scene.is_empty():
		dest_scene = scene_file_path
	_sleep_cutscene_running = true
	Director.busy = true
	if kasur != null:
		kasur.enabled = false
		kasur.set_highlighted(false)
	if quest_hud != null:
		quest_hud.visible = false

	if window_sunlight != null:
		window_sunlight.hide()
	var bed_target: Vector2 = Vector2(264.0, 290.0)
	var approach_dur: float = 0.75
	if player != null and player.global_position.distance_to(bed_target) > 4.0:
		approach_dur = clampf(player.global_position.distance_to(bed_target) / 110.0, 0.55, 1.15)
	if night_modulate != null:
		var t_night: Tween = create_tween()
		t_night.tween_property(night_modulate, "color", Color(0.32, 0.38, 0.62, 1.0), approach_dur)

	if player != null and player.global_position.distance_to(bed_target) > 4.0:
		player.call("set_cutscene_animation", &"walk", bed_target.x < player.global_position.x)
		var walk_tw: Tween = create_tween()
		walk_tw.tween_property(player, "global_position", bed_target, approach_dur).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(270.0, 222.0), Vector2(1.42, 1.42), approach_dur)
		await walk_tw.finished
		player.call("clear_cutscene_animation")
	elif camera != null:
		await Director.focus_camera(camera, Vector2(270.0, 222.0), Vector2(1.42, 1.42), approach_dur)

	if player != null:
		player.global_position = bed_target
	if player_anim != null:
		player_anim.flip_h = false

	if not pre_glow_dialogue.is_empty():
		await _play_dialogue(pre_glow_dialogue)

	# Dialogue box is now closed! Zoom tightly onto MC so the power appearance is completely unobstructed.
	DialogueManager.close_dialogue()
	if camera != null:
		await Director.focus_camera(camera, Vector2(272.0, 228.0), Vector2(2.0, 2.0), 0.75, Tween.TRANS_SINE, Tween.EASE_OUT)

	# Switch player visual to raise hand and manifest power without any dialogue box on screen.
	if player_anim != null:
		player_anim.hide()
	if extra_anim != null:
		extra_anim.flip_h = false
		extra_anim.show()
		extra_anim.speed_scale = 0.75
		extra_anim.play("hand_action")
	await get_tree().create_timer(0.55).timeout

	if extra_anim != null:
		extra_anim.speed_scale = 1.0
		extra_anim.play("hand_glow")
	if hand_glow_light != null:
		hand_glow_light.modulate.a = 0.0
		hand_glow_light.scale = Vector2(0.5, 0.5)
		hand_glow_light.show()
		var appear_glow: Tween = hand_glow_light.create_tween().set_parallel()
		appear_glow.tween_property(hand_glow_light, "modulate:a", 1.0, 0.45)
		appear_glow.tween_property(hand_glow_light, "scale", Vector2(1.35, 1.35), 0.45)
		await appear_glow.finished

		var pulse_glow: Tween = hand_glow_light.create_tween().set_loops()
		pulse_glow.tween_property(hand_glow_light, "scale", Vector2(0.9, 0.9), 0.5).set_trans(Tween.TRANS_SINE)
		pulse_glow.tween_property(hand_glow_light, "scale", Vector2(1.35, 1.35), 0.5).set_trans(Tween.TRANS_SINE)

	# Let the player clearly see the glowing hand with zero UI blocking it before dialogue reappears.
	await get_tree().create_timer(1.4).timeout

	if not post_glow_dialogue.is_empty():
		if camera != null:
			await Director.focus_camera(camera, Vector2(272.0, 236.0), Vector2(1.85, 1.85), 0.45)
		await _play_dialogue(post_glow_dialogue)

	if camera != null:
		Director.start_camera_tween(camera, Vector2(276.0, 230.0), Vector2(2.12, 2.12), 0.85, Tween.TRANS_SINE, Tween.EASE_IN)

	Director.busy = false
	await Director.change_room_time_travel(
		dest_scene,
		dest_spawn,
		true,
		on_peak
	)

func _configure_stage1_room_before_fade() -> void:
	for item_node: Interactable in [berkas_lamaran, kunci_kost, lemari]:
		if item_node != null:
			item_node.enabled = false
			if item_node != lemari:
				item_node.visible = false
	if ibu_kos_actor != null:
		ibu_kos_actor.hide()

	var phase: int = GameState.get_stage_1_phase()
	if phase == 1:
		GameState.set_flag("stage1_phase", 2)
		phase = 2
		if QuestManager.is_quest_active("stage1_1_pulang_kos"):
			QuestManager.notify_location_reached("kos_stage1")

	if phase == 2:
		var knock_done: bool = bool(GameState.get_flag("stage1_kos_knock_done", false))
		if kasur != null:
			kasur.required_flag = "stage1_kos_knock_done"
			kasur.enabled = true
		if pintu_kamar != null:
			pintu_kamar.prompt_action_key = "PROMPT_OPEN" if knock_done else "PROMPT_KNOCK_DOOR"
			pintu_kamar.refresh_prompt()
		if knock_done:
			if window_sunlight != null:
				window_sunlight.hide()
			if night_modulate != null:
				night_modulate.color = Color(0.32, 0.38, 0.62, 1.0)
	elif phase == 4:
		if window_sunlight != null:
			window_sunlight.hide()
		if night_modulate != null:
			night_modulate.color = Color(0.32, 0.38, 0.62, 1.0)
		if kasur != null:
			kasur.required_flag = "stage1_step4_ready"
			kasur.enabled = true
		if camera != null:
			if quest_hud != null:
				quest_hud.visible = false
			Director.snap_camera_focus(camera, Vector2(268.0, 228.0), Vector2(1.72, 1.72))
	elif phase == 6:
		if window_sunlight != null:
			window_sunlight.hide()
		if night_modulate != null:
			night_modulate.color = Color(0.32, 0.38, 0.62, 1.0)
		if kasur != null:
			kasur.enabled = false
		if pintu_kamar != null:
			pintu_kamar.prompt_action_key = "PROMPT_OPEN"
			pintu_kamar.refresh_prompt()
		if camera != null:
			if quest_hud != null:
				quest_hud.visible = false
			Director.snap_camera_focus(camera, Vector2(268.0, 228.0), Vector2(1.72, 1.72))

func _handle_stage1_room_entry() -> void:
	var phase: int = GameState.get_stage_1_phase()
	if phase == 2:
		if not bool(GameState.get_flag("stage1_kos_knock_intro_done", false)):
			GameState.set_flag("stage1_kos_knock_intro_done", true)
			Director.busy = true
			if quest_hud != null:
				quest_hud.visible = false
			if camera != null:
				await Director.focus_camera(camera, Vector2(436.0, 220.0), Vector2(1.42, 1.42), 0.7)
			await _play_dialogue("stage1_kos_knock")
			if camera != null:
				await Director.reset_camera(camera, player, 0.6)
			if quest_hud != null:
				quest_hud.visible = true
			Director.busy = false
		_start_quest_if_needed("stage1_2_uang_ilang")
	elif phase == 4:
		if not bool(GameState.get_flag("stage1_step4_ready", false)):
			Director.busy = true
			if quest_hud != null:
				quest_hud.visible = false
			if camera != null:
				Director.start_camera_tween(camera, Vector2(252.0, 214.0), Vector2(1.34, 1.34), 2.1)
			await _play_dialogue("stage1_kos_step4_intro")
			if camera != null:
				await Director.reset_camera(camera, player, 0.7)
			if quest_hud != null:
				quest_hud.visible = true
			GameState.set_flag("stage1_step4_ready", true)
			Director.busy = false
		_start_quest_if_needed("stage1_4_rewind_lagi")
	elif phase == 6:
		if not bool(GameState.get_flag("stage1_step6_intro_done", false)):
			GameState.set_flag("stage1_step6_intro_done", true)
			Director.busy = true
			if quest_hud != null:
				quest_hud.visible = false
			if camera != null:
				Director.start_camera_tween(camera, Vector2(256.0, 214.0), Vector2(1.34, 1.34), 1.9)
			await _play_dialogue("stage1_kos_step6_intro")
			if camera != null:
				await Director.reset_camera(camera, player, 0.7)
			if quest_hud != null:
				quest_hud.visible = true
			Director.busy = false
		_start_quest_if_needed("stage1_6_beli_makan")

func _on_door_interacted(_actor: Node2D) -> void:
	if _ibu_cutscene_running or _sleep_cutscene_running:
		return
	if GameState.is_stage_1_active() and GameState.get_stage_1_phase() == 2 and not bool(GameState.get_flag("stage1_kos_knock_done", false)):
		_play_stage1_ibu_kos_cutscene()

func _play_stage1_ibu_kos_cutscene() -> void:
	_ibu_cutscene_running = true
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false

	if player != null:
		player.call("set_cutscene_animation", &"walk", true)
		var step_back: Vector2 = Vector2(408.0, 290.0)
		var p_tw: Tween = create_tween()
		p_tw.tween_property(player, "global_position", step_back, 0.5).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(438.0, 224.0), Vector2(1.58, 1.58), 0.75)
		await p_tw.finished
		player.call("clear_cutscene_animation")
		if player_anim != null:
			player_anim.flip_h = false

	if ibu_kos_actor != null:
		ibu_kos_actor.position = Vector2(488.0, 290.0)
		ibu_kos_actor.modulate.a = 0.0
		ibu_kos_actor.show()
		if ibu_kos_anim != null:
			ibu_kos_anim.play("idle")
		var ibu_in: Tween = create_tween().set_parallel()
		ibu_in.tween_property(ibu_kos_actor, "position:x", 464.0, 0.45).set_trans(Tween.TRANS_SINE)
		ibu_in.tween_property(ibu_kos_actor, "modulate:a", 1.0, 0.35)
		await ibu_in.finished

	var gaji_count: int = GameState.get_item_count("uang_gaji")
	if gaji_count > 0:
		GameState.remove_item("uang_gaji", gaji_count)

	await _play_dialogue("stage1_kos_ibu_nagih")

	if ibu_kos_actor != null:
		var ibu_out: Tween = create_tween().set_parallel()
		ibu_out.tween_property(ibu_kos_actor, "position:x", 494.0, 0.4).set_trans(Tween.TRANS_SINE)
		ibu_out.tween_property(ibu_kos_actor, "modulate:a", 0.0, 0.35)
		await ibu_out.finished
		ibu_kos_actor.hide()

	if window_sunlight != null:
		window_sunlight.hide()
	if night_modulate != null:
		var t_night: Tween = create_tween()
		t_night.tween_property(night_modulate, "color", Color(0.32, 0.38, 0.62, 1.0), 0.65)
		await t_night.finished

	if camera != null:
		await Director.reset_camera(camera, player, 0.65)

	GameState.set_flag("stage1_kos_knock_done", true)
	if pintu_kamar != null:
		pintu_kamar.prompt_action_key = "PROMPT_OPEN"
		pintu_kamar.refresh_prompt()
	QuestManager.notify_object_interacted("pintu_ibu_kos")
	if pintu_kamar != null:
		pintu_kamar.refresh_door_marker()

	if quest_hud != null:
		quest_hud.visible = true
	Director.busy = false
	_ibu_cutscene_running = false

func _prepare_stage1_past_3() -> void:
	GameState.set_flag("stage1_phase", 3)
	GameState.set_flag("stage1_in_past", true)

func _prepare_stage1_past_5() -> void:
	GameState.set_flag("stage1_phase", 5)
	GameState.set_flag("stage1_in_past", true)

func _prepare_past_timeline_state() -> void:
	GameState.set_flag("sleep_cutscene_done", true)
	GameState.set_flag("in_past", true)
	GameState.set_flag("past_wakeup_done", false)
	GameState.set_flag("collected_kunci_kost", false)
	GameState.set_flag("collected_berkas_lamaran", false)
	var key_count: int = GameState.get_item_count("kunci_kost")
	if key_count > 0:
		GameState.remove_item("kunci_kost", key_count)
	var cv_count: int = GameState.get_item_count("berkas_lamaran")
	if cv_count > 0:
		GameState.remove_item("berkas_lamaran", cv_count)

func _play_dialogue(dialogue_id: String) -> void:
	if dialogue_id.is_empty() or not DialogueManager.has_dialogue(dialogue_id):
		return
	if DialogueManager.start_dialogue(dialogue_id):
		while DialogueManager.is_dialogue_open():
			await DialogueManager.dialogue_finished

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
	for node_name: String in ["CharacterBody2D", "KunciKost", "PintuKamar", "Kasur", "Lemari", "BerkasLamaran"]:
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
