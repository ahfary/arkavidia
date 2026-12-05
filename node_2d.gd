# Level1Room: manages Stage 1 Kos room phases (Step 1 key, Step 3 CV, Step 6 room cleaning, Step 7 sleep glow cutscene, Step 8 past wake-up).
extends Node2D

const TRASH_SCENE: PackedScene = preload("res://core/interaction/trash_pile.tscn")
const FORMAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_extra_frames.tres")
const CASUAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_casual_extra_frames.tres")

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
@onready var paper_bag_item: GroundItem = get_node_or_null("PaperBagItem") as GroundItem
@onready var baseball_bat_item: GroundItem = get_node_or_null("BaseballBatItem") as GroundItem
@onready var dompet_item: GroundItem = get_node_or_null("DompetItem") as GroundItem
@onready var parfum_item: GroundItem = get_node_or_null("ParfumItem") as GroundItem
@onready var lemari: Interactable = get_node_or_null("Lemari") as Interactable
@onready var ibu_kos_actor: Node2D = get_node_or_null("IbuKosActor") as Node2D
@onready var ibu_kos_anim: AnimatedSprite2D = get_node_or_null("IbuKosActor/AnimatedSprite2D") as AnimatedSprite2D

var _restarting: bool = false
var _sleep_cutscene_running: bool = false
var _ibu_cutscene_running: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _room_upgrades_node: Node2D = null
var _catatan_kos: Interactable = null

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
	if not GameState.room_upgrade_purchased.is_connected(_on_room_upgrade_purchased):
		GameState.room_upgrade_purchased.connect(_on_room_upgrade_purchased)
	_sync_extra_outfit()
	_ensure_room_upgrades_node()
	_refresh_room_upgrades()
	_ensure_rent_note_interactable()
	_refresh_rent_note_visibility()

	var is_stage1: bool = GameState.is_stage_1_active()
	var is_stage2: bool = GameState.is_stage_2_active()
	var is_stage3: bool = GameState.is_stage_3_active()
	var is_stage4: bool = GameState.is_stage_4_active()
	var is_stage5: bool = GameState.is_stage_5_active()
	if is_stage1:
		_configure_stage1_room_before_fade()
	elif is_stage2:
		_configure_stage2_room_before_fade()
	elif is_stage3:
		_configure_stage3_room_before_fade()
	elif is_stage4:
		_configure_stage4_room_before_fade()
	elif is_stage5:
		_configure_stage5_room_before_fade()
	else:
		_hide_stage4_prep_items()
		if _should_spawn_trash():
			_spawn_random_trash()

	var in_past: bool = bool(GameState.get_flag("in_past", false))
	var park_done: bool = bool(GameState.get_flag("park_cutscene_done", false))
	var past_wakeup_pending: bool = not is_stage1 and not is_stage2 and not is_stage3 and not is_stage4 and not is_stage5 and in_past and not bool(GameState.get_flag("past_wakeup_done", false))
	var is_first_opening: bool = (
		not is_stage1
		and not is_stage2
		and not is_stage3
		and not is_stage4
		and not is_stage5
		and not bool(GameState.get_flag("intro_camera_done", false))
		and not in_past
		and not park_done
		and not QuestManager.is_quest_completed(outfit_quest_id)
		and not QuestManager.is_quest_active("prolog_3_ambil_dokumen")
	)
	if camera != null:
		if past_wakeup_pending:
			_set_cutscene_hud_visible(false)
			Director.snap_camera_focus(camera, Vector2(268.0, 228.0), Vector2(1.75, 1.75))
		elif is_first_opening:
			Director.snap_camera_focus(camera, Vector2(226.0, 224.0), Vector2(1.45, 1.45))

	await Director.fade_in()
	Director.show_location_banner(location_name_key)

	if is_first_opening:
		GameState.set_flag("intro_camera_done", true)
		if camera != null:
			Director.reset_camera(camera, player, 1.15)

	if not is_stage1 and not is_stage2 and not is_stage3 and not is_stage4 and not is_stage5 and Director.debug_replay_cutscenes and intro_lines.size() > 0:
		Director.visited[scene_file_path] = true
		await Director.play_cutscene(intro_lines)

	Director.busy = false
	await _handle_room_entry_story()
	if pintu_kamar != null:
		pintu_kamar.refresh_door_marker()

func unlock_post_cutscene_room_tasks() -> void:
	GameState.set_flag("street_cutscene_done", true)
	GameState.set_flag("park_cutscene_done", true)
	QuestManager.start_quest_if_not_started(trash_quest_id)

func _unhandled_input(event: InputEvent) -> void:
	if _restarting or _sleep_cutscene_running or _ibu_cutscene_running or GameState.is_input_locked():
		return
	if event.is_action_pressed("restart"):
		_restarting = true
		get_viewport().set_input_as_handled()
		if GameState.is_stage_1_active():
			GameState.start_stage_1(1)
			Director.change_room("res://levels/stage_1/park_scene.tscn", "BenchSpot")
		elif GameState.is_stage_2_active():
			GameState.start_stage_2(1)
			Director.change_room("res://levels/stage_1/street_scene.tscn", "SpawnFromMinimarket")
		elif GameState.is_stage_3_active():
			GameState.start_stage_3(1)
			Director.change_room(scene_file_path, "BedWakeSpawn")
		elif GameState.is_stage_4_active():
			GameState.start_stage_4(1)
			Director.change_room("res://levels/stage_1/park_scene.tscn", "SpawnFromStreet")
		elif GameState.is_stage_5_active():
			GameState.start_stage_5(1)
			Director.change_room("res://levels/stage_5/stage5_storm_scene.tscn", "SpawnEntry")
		else:
			GameState.reset_run_state(true)
			QuestManager.reset_all_quests()
			Director.change_room(scene_file_path, "")

func _should_spawn_trash() -> bool:
	if bool(GameState.get_flag("beta_free_roam", false)):
		return false
	if GameState.is_stage_1_active() or GameState.is_stage_2_active() or GameState.is_stage_3_active() or GameState.is_stage_4_active() or GameState.is_stage_5_active():
		return false
	if bool(GameState.get_flag("in_past", false)):
		return true
	if bool(GameState.get_flag("room_cleaned_done", false)):
		return false
	if not trash_quest_id.is_empty() and QuestManager.is_quest_completed(trash_quest_id):
		return false
	return true

func _handle_room_entry_story() -> void:
	if bool(GameState.get_flag("beta_free_roam", false)):
		return
	if GameState.is_stage_1_active():
		await _handle_stage1_room_entry()
		return
	if GameState.is_stage_2_active():
		await _handle_stage2_room_entry()
		return
	if GameState.is_stage_3_active():
		await _handle_stage3_room_entry()
		return
	if GameState.is_stage_4_active():
		await _handle_stage4_room_entry()
		return
	if GameState.is_stage_5_active():
		await _handle_stage5_room_entry()
		return

	var in_past: bool = bool(GameState.get_flag("in_past", false))
	var park_done: bool = bool(GameState.get_flag("park_cutscene_done", false))
	var room_cleaned: bool = bool(GameState.get_flag("room_cleaned_done", false))
	var past_wakeup_done: bool = bool(GameState.get_flag("past_wakeup_done", false))

	if in_past:
		if not past_wakeup_done:
			GameState.set_flag("past_wakeup_done", true)
			Director.busy = true
			_set_cutscene_hud_visible(false)
			if camera != null:
				Director.start_camera_tween(camera, Vector2(238.0, 214.0), Vector2(1.34, 1.34), 2.4)
			await DialogueManager.play_and_wait("prolog_kos_past_wakeup")
			if camera != null:
				await Director.reset_camera(camera, player, 0.75)
			_set_cutscene_hud_visible(true)
			Director.busy = false
		QuestManager.start_quest_if_not_started("prolog_8_masa_lalu")
		return

	if park_done and not room_cleaned:
		if QuestManager.is_quest_active("prolog_6_pulang_kos"):
			QuestManager.notify_location_reached("kamar_kos_bersih")
		if not bool(GameState.get_flag("kos_clean_intro_done", false)):
			GameState.set_flag("kos_clean_intro_done", true)
			Director.busy = true
			_set_cutscene_hud_visible(false)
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
			await DialogueManager.play_and_wait("prolog_kos_decide_clean")
			if camera != null:
				await Director.reset_camera(camera, player, 0.65)
			_set_cutscene_hud_visible(true)
			Director.busy = false
		QuestManager.start_quest_if_not_started(trash_quest_id)
		return

	if QuestManager.is_quest_active("prolog_3_ambil_dokumen"):
		return

	if not QuestManager.is_quest_completed(outfit_quest_id) and not QuestManager.is_quest_completed(initial_quest_id) and not QuestManager.is_quest_active(initial_quest_id):
		QuestManager.start_quest_if_not_started(outfit_quest_id)
	elif not QuestManager.is_quest_completed(initial_quest_id):
		QuestManager.start_quest_if_not_started(initial_quest_id)

func _setup_door_gates() -> void:
	if pintu_kamar == null:
		return
	pintu_kamar.custom_gate = _evaluate_kos_door_gate
	pintu_kamar.custom_marker_check = _should_highlight_kos_door

func _on_outfit_changed(outfit_id: String) -> void:
	_sync_extra_outfit()
	if pintu_kamar != null:
		pintu_kamar.refresh_door_marker()
	if GameState.is_stage_3_active() and GameState.get_stage_3_phase() == 1 and outfit_id == "formal":
		QuestManager.notify_object_interacted("lemari")

func _evaluate_kos_door_gate() -> Dictionary:
	if bool(GameState.get_flag("beta_free_roam", false)):
		return {"allowed": true, "dialogue_id": "", "notify_id": ""}
	if GameState.is_stage_5_active():
		if GameState.get_stage_5_phase() == 2:
			return {"allowed": false, "dialogue_id": "stage5_kos_rest_first", "notify_id": ""}
		return {"allowed": true, "dialogue_id": "", "notify_id": ""}
	if GameState.is_stage_4_active():
		var s4_phase: int = GameState.get_stage_4_phase()
		if s4_phase == 2:
			var cycle: int = GameState.get_stage_4_prep_cycle()
			if cycle == 1:
				if not GameState.has_item("parfum_raka", 1):
					return {"allowed": false, "dialogue_id": "stage4_c1_kos_need_parfum", "notify_id": ""}
			elif cycle == 2:
				if not GameState.has_item("dompet_raka", 1):
					return {"allowed": false, "dialogue_id": "stage4_c2_kos_need_dompet", "notify_id": ""}
			elif cycle == 3:
				if not GameState.has_item("dompet_raka", 1) or not GameState.has_item("kunci_kost", 1):
					return {"allowed": false, "dialogue_id": "stage4_c3_kos_need_both", "notify_id": ""}
			else:
				GameState.set_flag("stage4_kos_prep_done", true)
			return {"allowed": true, "dialogue_id": "", "notify_id": "pintu_keluar_s4"}
		return {"allowed": false, "dialogue_id": "", "notify_id": ""}
	if GameState.is_stage_3_active():
		var s3_phase: int = GameState.get_stage_3_phase()
		if s3_phase == 1:
			if GameState.get_outfit() != "formal":
				return {"allowed": false, "dialogue_id": "stage3_kos_morning_casual", "notify_id": ""}
			return {"allowed": true, "dialogue_id": "", "notify_id": "pintu_keluar_s3"}
		return {"allowed": false, "dialogue_id": "", "notify_id": ""}
	if GameState.is_stage_2_active():
		var s2_phase: int = GameState.get_stage_2_phase()
		if s2_phase == 3:
			return {"allowed": false, "dialogue_id": "stage2_kos_need_prep", "notify_id": ""}
		return {"allowed": false, "dialogue_id": "", "notify_id": ""}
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
	if GameState.is_stage_5_active():
		return GameState.get_stage_5_phase() >= 3
	if QuestManager.is_target_objective_active(QuestObjective.ObjectiveType.INTERACT_OBJECT, "pintu_keluar_kantor"):
		return true
	if QuestManager.is_target_objective_active(QuestObjective.ObjectiveType.INTERACT_OBJECT, "pintu_keluar_past"):
		return true
	if QuestManager.is_target_objective_active(QuestObjective.ObjectiveType.INTERACT_OBJECT, "pintu_ibu_kos"):
		return true
	if QuestManager.is_target_objective_active(QuestObjective.ObjectiveType.INTERACT_OBJECT, "pintu_keluar_minimarket"):
		return true
	if QuestManager.is_target_objective_active(QuestObjective.ObjectiveType.INTERACT_OBJECT, "pintu_keluar_s3"):
		return true
	if QuestManager.is_target_objective_active(QuestObjective.ObjectiveType.INTERACT_OBJECT, "pintu_keluar_s4"):
		return true
	return false

func _on_quest_completed(quest_id: String, _outcome: int) -> void:
	if quest_id == trash_quest_id and not bool(GameState.get_flag("in_past", false)):
		GameState.set_flag("room_cleaned_done", true)
		QuestManager.start_quest_if_not_started("prolog_7_tidur")

func _on_bed_interacted(_actor: Node2D) -> void:
	if _sleep_cutscene_running or _ibu_cutscene_running:
		return
	if GameState.is_stage_4_active():
		return
	if GameState.is_stage_5_active():
		if GameState.get_stage_5_phase() == 2:
			_play_stage5_bed_text_interrupt()
		return
	if GameState.is_stage_2_active():
		var s2_phase: int = GameState.get_stage_2_phase()
		if s2_phase == 3 and bool(GameState.get_flag("stage2_prep_items_ready", false)):
			_play_sleep_and_rewind_cutscene(
				"stage2_kos_ready_rewind",
				"",
				"res://levels/stage_2/stage2_alley_scene.tscn",
				"SpawnLeft",
				_prepare_stage2_past_4
			)
		elif s2_phase == 5:
			_play_stage2_sleep_finale()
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
	_set_cutscene_hud_visible(false)

	var bed_target: Vector2 = Vector2(264.0, 290.0)
	var approach_dur: float = 0.75
	if player != null and player.global_position.distance_to(bed_target) > 4.0:
		approach_dur = clampf(player.global_position.distance_to(bed_target) / 110.0, 0.55, 1.15)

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
		await DialogueManager.play_and_wait(pre_glow_dialogue)

	# Dialogue box is now closed! Transition gradually to night if still sunlit before zooming onto MC.
	DialogueManager.close_dialogue()
	if window_sunlight != null and window_sunlight.visible:
		await get_tree().create_timer(0.5).timeout
		await _set_night_lighting(2.0)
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
		await DialogueManager.play_and_wait(post_glow_dialogue)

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
	_hide_stage4_prep_items()
	for item_node: Interactable in [berkas_lamaran, kunci_kost]:
		if item_node != null:
			item_node.enabled = false
			item_node.visible = false
	if lemari != null:
		lemari.enabled = true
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
			_set_night_lighting(0.0)
	elif phase == 4:
		_set_night_lighting(0.0)
		if kasur != null:
			kasur.required_flag = "stage1_step4_ready"
			kasur.enabled = true
		if camera != null:
			_set_cutscene_hud_visible(false)
			Director.snap_camera_focus(camera, Vector2(268.0, 228.0), Vector2(1.72, 1.72))
	elif phase == 6:
		_set_night_lighting(0.0)
		if kasur != null:
			kasur.enabled = false
		if pintu_kamar != null:
			pintu_kamar.prompt_action_key = "PROMPT_OPEN"
			pintu_kamar.refresh_prompt()
		if camera != null:
			_set_cutscene_hud_visible(false)
			Director.snap_camera_focus(camera, Vector2(268.0, 228.0), Vector2(1.72, 1.72))

func _handle_stage1_room_entry() -> void:
	var phase: int = GameState.get_stage_1_phase()
	if phase == 2:
		if not bool(GameState.get_flag("stage1_kos_knock_intro_done", false)):
			GameState.set_flag("stage1_kos_knock_intro_done", true)
			Director.busy = true
			_set_cutscene_hud_visible(false)
			if camera != null:
				await Director.focus_camera(camera, Vector2(436.0, 220.0), Vector2(1.42, 1.42), 0.7)
			await DialogueManager.play_and_wait("stage1_kos_knock")
			if camera != null:
				await Director.reset_camera(camera, player, 0.6)
			_set_cutscene_hud_visible(true)
			Director.busy = false
		QuestManager.start_quest_if_not_started("stage1_2_uang_ilang")
	elif phase == 4:
		if not bool(GameState.get_flag("stage1_step4_ready", false)):
			Director.busy = true
			_set_cutscene_hud_visible(false)
			if camera != null:
				Director.start_camera_tween(camera, Vector2(252.0, 214.0), Vector2(1.34, 1.34), 2.1)
			await DialogueManager.play_and_wait("stage1_kos_step4_intro")
			if camera != null:
				await Director.reset_camera(camera, player, 0.7)
			_set_cutscene_hud_visible(true)
			GameState.set_flag("stage1_step4_ready", true)
			Director.busy = false
		QuestManager.start_quest_if_not_started("stage1_4_rewind_lagi")
	elif phase == 6:
		if not bool(GameState.get_flag("stage1_step6_intro_done", false)):
			GameState.set_flag("stage1_step6_intro_done", true)
			Director.busy = true
			_set_cutscene_hud_visible(false)
			if camera != null:
				Director.start_camera_tween(camera, Vector2(256.0, 214.0), Vector2(1.34, 1.34), 1.9)
			await DialogueManager.play_and_wait("stage1_kos_step6_intro")
			if camera != null:
				await Director.reset_camera(camera, player, 0.7)
			_set_cutscene_hud_visible(true)
			Director.busy = false
		QuestManager.start_quest_if_not_started("stage1_6_beli_makan")

func _configure_stage2_room_before_fade() -> void:
	_hide_stage4_prep_items()
	for item_node: Interactable in [berkas_lamaran, kunci_kost]:
		if item_node != null:
			item_node.enabled = false
			item_node.visible = false
	if lemari != null:
		lemari.enabled = true
	if ibu_kos_actor != null:
		ibu_kos_actor.hide()
	_set_night_lighting(0.0)

	var phase: int = GameState.get_stage_2_phase()
	if phase == 3:
		if paper_bag_item != null and not bool(GameState.get_flag("collected_paper_bag", false)):
			paper_bag_item.enabled = true
			paper_bag_item.show()
			if not paper_bag_item.collected.is_connected(_on_stage2_prep_item_collected):
				paper_bag_item.collected.connect(_on_stage2_prep_item_collected)
		if baseball_bat_item != null and not bool(GameState.get_flag("collected_baseball_bat", false)):
			baseball_bat_item.enabled = true
			baseball_bat_item.show()
			if not baseball_bat_item.collected.is_connected(_on_stage2_prep_item_collected):
				baseball_bat_item.collected.connect(_on_stage2_prep_item_collected)
		if GameState.has_item("paper_bag", 1) and GameState.has_item("baseball_bat", 1):
			GameState.set_flag("stage2_prep_items_ready", true)
		if kasur != null:
			kasur.interactable_id = "kasur"
			kasur.required_flag = "stage2_prep_items_ready"
			kasur.enabled = true
		if pintu_kamar != null:
			pintu_kamar.prompt_action_key = "PROMPT_OPEN"
			pintu_kamar.refresh_prompt()
	elif phase == 5:
		for prep_node: GroundItem in [paper_bag_item, baseball_bat_item]:
			if prep_node != null:
				prep_node.enabled = false
				prep_node.hide()
		if kasur != null:
			kasur.interactable_id = "kasur_s2_end"
			kasur.required_flag = ""
			kasur.enabled = true
			kasur.call("_refresh_marker")
		if camera != null:
			_set_cutscene_hud_visible(false)
			Director.snap_camera_focus(camera, Vector2(268.0, 228.0), Vector2(1.65, 1.65))

func _handle_stage2_room_entry() -> void:
	var phase: int = GameState.get_stage_2_phase()
	if phase == 3:
		if not bool(GameState.get_flag("stage2_prep_intro_done", false)):
			GameState.set_flag("stage2_prep_intro_done", true)
			Director.busy = true
			_set_cutscene_hud_visible(false)
			if player != null:
				player.call("set_cutscene_animation", &"walk", true)
				var step_tw: Tween = create_tween()
				step_tw.tween_property(player, "global_position", Vector2(436.0, 290.0), 0.7).set_trans(Tween.TRANS_LINEAR)
				if camera != null:
					Director.start_camera_tween(camera, Vector2(360.0, 220.0), Vector2(1.36, 1.36), 0.85)
				await step_tw.finished
				player.call("clear_cutscene_animation")
				if player_anim != null:
					player_anim.flip_h = true
			await DialogueManager.play_and_wait("stage2_kos_prep_intro")
			if camera != null:
				await Director.reset_camera(camera, player, 0.7)
			_set_cutscene_hud_visible(true)
			Director.busy = false
		QuestManager.start_quest_if_not_started("stage2_3_persiapan")
	elif phase == 5:
		if camera != null and player != null:
			await Director.reset_camera(camera, player, 0.85)
		_set_cutscene_hud_visible(true)
		QuestManager.start_quest_if_not_started("stage2_5_istirahat")

func get_stage2_prep_pickup_dialogue(item_id: String) -> String:
	var both_ready: bool = GameState.has_item("paper_bag", 1) and GameState.has_item("baseball_bat", 1)
	if item_id == "paper_bag":
		return "stage2_kos_got_paperbag_last" if both_ready else "stage2_kos_got_paperbag_first"
	if item_id == "baseball_bat":
		return "stage2_kos_got_bat_last" if both_ready else "stage2_kos_got_bat_first"
	return ""

func _on_stage2_prep_item_collected(item_id: String, _amount: int) -> void:
	if GameState.has_item("paper_bag", 1) and GameState.has_item("baseball_bat", 1):
		GameState.set_flag("stage2_prep_items_ready", true)
		if kasur != null:
			kasur.call("_refresh_marker")

	var dlg_id: String = get_stage2_prep_pickup_dialogue(item_id)
	if not dlg_id.is_empty():
		Director.busy = true
		await DialogueManager.play_and_wait(dlg_id)
		Director.busy = false

func _prepare_stage2_past_4() -> void:
	GameState.set_flag("stage2_phase", 4)
	GameState.set_flag("stage2_in_past", true)
	GameState.set_flag("stage2_prep_done", true)
	GameState.set_flag("combat_enabled", true)
	GameState.unlock_skill("dash")

func _play_stage2_sleep_finale() -> void:
	if _sleep_cutscene_running:
		return
	_sleep_cutscene_running = true
	Director.busy = true
	if kasur != null:
		kasur.enabled = false
		kasur.set_highlighted(false)
	_set_cutscene_hud_visible(false)

	var bed_target: Vector2 = Vector2(264.0, 290.0)
	if player != null and player.global_position.distance_to(bed_target) > 4.0:
		player.call("set_cutscene_animation", &"walk", bed_target.x < player.global_position.x)
		var walk_tw: Tween = create_tween()
		walk_tw.tween_property(player, "global_position", bed_target, 0.65).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(270.0, 222.0), Vector2(1.48, 1.48), 0.7)
		await walk_tw.finished
		player.call("clear_cutscene_animation")
	elif camera != null:
		await Director.focus_camera(camera, Vector2(270.0, 222.0), Vector2(1.48, 1.48), 0.6)

	if player_anim != null:
		player_anim.flip_h = false

	await DialogueManager.play_and_wait("stage2_kos_sleep_outro")
	QuestManager.notify_object_interacted("kasur_s2_end")

	Director.busy = false
	_sleep_cutscene_running = false
	await Director.play_timeskip_and_change_room(
		"TIMESKIP_NEXT_MORNING",
		scene_file_path,
		"BedWakeSpawn",
		func() -> void:
			GameState.start_stage_3(1)
	)

func _sync_extra_outfit() -> void:
	if extra_anim == null:
		return
	var target: SpriteFrames = FORMAL_EXTRA_FRAMES if GameState.get_outfit() == "formal" else CASUAL_EXTRA_FRAMES
	if extra_anim.sprite_frames != target:
		extra_anim.sprite_frames = target

func _configure_stage3_room_before_fade() -> void:
	_hide_stage4_prep_items()
	for item_node: Interactable in [berkas_lamaran, kunci_kost]:
		if item_node != null:
			item_node.enabled = false
			item_node.visible = false
	for prep_node: GroundItem in [paper_bag_item, baseball_bat_item]:
		if prep_node != null:
			prep_node.enabled = false
			prep_node.hide()
	if ibu_kos_actor != null:
		ibu_kos_actor.hide()

	var phase: int = GameState.get_stage_3_phase()
	if phase == 1:
		if lemari != null:
			lemari.enabled = true
		if kasur != null:
			kasur.enabled = false
		if window_sunlight != null:
			window_sunlight.modulate.a = 1.0
			window_sunlight.show()
		if night_modulate != null:
			night_modulate.color = Color.WHITE
		if pintu_kamar != null:
			pintu_kamar.prompt_action_key = "PROMPT_OPEN"
			pintu_kamar.refresh_prompt()

func _handle_stage3_room_entry() -> void:
	var phase: int = GameState.get_stage_3_phase()
	if phase == 1:
		QuestManager.start_quest_if_not_started("stage3_1_hari_kerja")
		if not bool(GameState.get_flag("stage3_kos_morning_done", false)):
			GameState.set_flag("stage3_kos_morning_done", true)
			Director.busy = true
			if GameState.get_outfit() == "formal":
				await DialogueManager.play_and_wait("stage3_kos_morning_formal")
				QuestManager.notify_object_interacted("lemari")
			else:
				await DialogueManager.play_and_wait("stage3_kos_morning_casual")
			Director.busy = false
		elif GameState.get_outfit() == "formal":
			QuestManager.notify_object_interacted("lemari")

func _hide_stage4_prep_items() -> void:
	for prep_node: GroundItem in [dompet_item, parfum_item]:
		if prep_node != null:
			prep_node.enabled = false
			prep_node.hide()

func _configure_stage4_room_before_fade() -> void:
	for item_node: Interactable in [berkas_lamaran]:
		if item_node != null:
			item_node.enabled = false
			item_node.visible = false
	for prep_node: GroundItem in [paper_bag_item, baseball_bat_item]:
		if prep_node != null:
			prep_node.enabled = false
			prep_node.hide()
	if ibu_kos_actor != null:
		ibu_kos_actor.hide()
	if kasur != null:
		kasur.enabled = false
	if lemari != null:
		lemari.enabled = true
	if window_sunlight != null:
		window_sunlight.modulate.a = 0.85
		window_sunlight.show()
	if night_modulate != null:
		night_modulate.color = Color(1.0, 0.94, 0.86, 1.0)
	if pintu_kamar != null:
		pintu_kamar.prompt_action_key = "PROMPT_OPEN"
		pintu_kamar.refresh_prompt()

	if GameState.get_stage_4_phase() != 2:
		_hide_stage4_prep_items()
		if kunci_kost != null:
			kunci_kost.enabled = false
			kunci_kost.visible = false
		return

	var cycle: int = GameState.get_stage_4_prep_cycle()
	var kunci_gi: GroundItem = kunci_kost as GroundItem

	if parfum_item != null:
		if cycle == 1 and not bool(GameState.get_flag("collected_parfum_raka", false)):
			parfum_item.enabled = true
			parfum_item.show()
			if not parfum_item.collected.is_connected(_on_stage4_prep_item_collected):
				parfum_item.collected.connect(_on_stage4_prep_item_collected)
		else:
			# Visible but non-interactable decor in cycles 2-4 (left forgotten on the shelf).
			parfum_item.enabled = false
			parfum_item.show()

	if dompet_item != null:
		if (cycle == 2 or cycle == 3) and not bool(GameState.get_flag("collected_dompet_raka", false)):
			dompet_item.enabled = true
			dompet_item.show()
			if not dompet_item.collected.is_connected(_on_stage4_prep_item_collected):
				dompet_item.collected.connect(_on_stage4_prep_item_collected)
		elif cycle == 1:
			# Visible untouched on desk during cycle 1 so MC realizes later he left it behind.
			dompet_item.enabled = false
			dompet_item.show()
		else:
			dompet_item.enabled = false
			dompet_item.hide()

	if kunci_gi != null:
		if cycle == 3 and not bool(GameState.get_flag("collected_kunci_kost", false)):
			kunci_gi.enabled = true
			kunci_gi.show()
			if not kunci_gi.collected.is_connected(_on_stage4_prep_item_collected):
				kunci_gi.collected.connect(_on_stage4_prep_item_collected)
		elif cycle == 2:
			# Visible on the floor in cycle 2, left behind when MC rushes out with wallet.
			kunci_gi.enabled = false
			kunci_gi.show()
		else:
			kunci_gi.enabled = false
			kunci_gi.hide()

func _handle_stage4_room_entry() -> void:
	if GameState.get_stage_4_phase() != 2:
		return
	var cycle: int = GameState.get_stage_4_prep_cycle()
	if not bool(GameState.get_flag("stage4_kos_cycle_intro_done", false)):
		GameState.set_flag("stage4_kos_cycle_intro_done", true)
		Director.busy = true
		_set_cutscene_hud_visible(false)
		if cycle == 1 and camera != null and player != null:
			await Director.focus_camera(camera, Vector2(280.0, 224.0), Vector2(1.36, 1.36), 0.75)
		var intro_dlg: String = "stage4_c1_kos_intro"
		if cycle == 2:
			intro_dlg = "stage4_c2_kos_intro"
		elif cycle == 3:
			intro_dlg = "stage4_c3_kos_intro"
		elif cycle >= 4:
			intro_dlg = "stage4_c4_kos_intro"
		await DialogueManager.play_and_wait(intro_dlg)
		if cycle == 1 and camera != null and player != null:
			await Director.reset_camera(camera, player, 0.65)
		_set_cutscene_hud_visible(true)
		Director.busy = false

	var quest_id: String = "stage4_2_persiapan_kencan"
	if cycle == 2:
		quest_id = "stage4_2_c2_dompet"
	elif cycle == 3:
		quest_id = "stage4_2_c3_kunci"
	elif cycle >= 4:
		quest_id = "stage4_2_c4_buru"
	QuestManager.force_start_quest(quest_id, true)
	if pintu_kamar != null:
		pintu_kamar.refresh_door_marker()

func get_stage4_prep_pickup_dialogue(item_id: String) -> String:
	var cycle: int = GameState.get_stage_4_prep_cycle()
	if cycle == 1 and item_id == "parfum_raka":
		return "stage4_c1_kos_got_parfum"
	if cycle == 2 and item_id == "dompet_raka":
		return "stage4_c2_kos_got_dompet"
	if cycle == 3:
		var has_both: bool = GameState.has_item("dompet_raka", 1) and GameState.has_item("kunci_kost", 1)
		if has_both:
			return "stage4_c3_kos_got_both"
		if item_id == "kunci_kost":
			return "stage4_c3_kos_got_kunci_first"
		if item_id == "dompet_raka":
			return "stage4_c3_kos_got_dompet_first"
	return ""

func _on_stage4_prep_item_collected(item_id: String, _amount: int) -> void:
	if pintu_kamar != null:
		pintu_kamar.refresh_door_marker()
	var dlg_id: String = get_stage4_prep_pickup_dialogue(item_id)
	if not dlg_id.is_empty():
		Director.busy = true
		await DialogueManager.play_and_wait(dlg_id)
		Director.busy = false

func _configure_stage5_room_before_fade() -> void:
	_hide_stage4_prep_items()
	for item_node: Interactable in [berkas_lamaran, kunci_kost]:
		if item_node != null:
			item_node.enabled = false
			item_node.visible = false
	for prep_node: GroundItem in [paper_bag_item, baseball_bat_item]:
		if prep_node != null:
			prep_node.enabled = false
			prep_node.hide()
	if ibu_kos_actor != null:
		ibu_kos_actor.hide()
	if night_modulate != null:
		night_modulate.color = Color(0.78, 0.72, 0.84, 1.0)
	if window_sunlight != null:
		window_sunlight.modulate.a = 0.35
		window_sunlight.show()
	if lemari != null:
		lemari.enabled = false

	var s5_phase: int = GameState.get_stage_5_phase()
	if s5_phase == 2:
		if kasur != null:
			kasur.interactable_id = "kasur_s5"
			kasur.required_flag = ""
			kasur.enabled = true
			kasur.prompt_action_key = "PROMPT_REST"
			kasur.refresh_prompt()
			kasur.call("_refresh_marker")
			kasur.set_highlighted(true)
		if pintu_kamar != null:
			pintu_kamar.enabled = true
			pintu_kamar.prompt_action_key = "PROMPT_OPEN"
			pintu_kamar.refresh_prompt()
	else:
		if kasur != null:
			kasur.enabled = false
			kasur.set_highlighted(false)
		if pintu_kamar != null:
			pintu_kamar.enabled = true
			pintu_kamar.prompt_action_key = "PROMPT_OPEN"
			pintu_kamar.refresh_prompt()

func _handle_stage5_room_entry() -> void:
	var s5_phase: int = GameState.get_stage_5_phase()
	if s5_phase == 2:
		if not bool(GameState.get_flag("stage5_home_intro_done", false)):
			GameState.set_flag("stage5_home_intro_done", true)
			Director.busy = true
			await DialogueManager.play_and_wait("stage5_home_tired")
			Director.busy = false
		QuestManager.force_start_quest("stage5_2_istirahat_kos", true)
		if kasur != null:
			kasur.call("_refresh_marker")
	else:
		QuestManager.force_start_quest("stage5_2b_ke_kafe", true)
	if pintu_kamar != null:
		pintu_kamar.refresh_door_marker()

func _play_stage5_bed_text_interrupt() -> void:
	if _sleep_cutscene_running:
		return
	_sleep_cutscene_running = true
	Director.busy = true
	if kasur != null:
		kasur.enabled = false
		kasur.set_highlighted(false)
	_set_cutscene_hud_visible(false)

	var bed_target: Vector2 = Vector2(264.0, 290.0)
	if player != null and player.global_position.distance_to(bed_target) > 4.0:
		player.call("set_cutscene_animation", &"walk", bed_target.x < player.global_position.x)
		var walk_tw: Tween = create_tween()
		walk_tw.tween_property(player, "global_position", bed_target, 0.75).set_trans(Tween.TRANS_SINE)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(270.0, 224.0), Vector2(1.45, 1.45), 0.75)
		await walk_tw.finished
		player.call("clear_cutscene_animation")
	elif camera != null:
		await Director.focus_camera(camera, Vector2(270.0, 224.0), Vector2(1.45, 1.45), 0.55)

	if player != null:
		player.global_position = bed_target
	if player_anim != null:
		player_anim.flip_h = false
		player_anim.play(&"idle")

	await get_tree().create_timer(0.65).timeout

	if player != null:
		Director.show_actor_emote(player, "!")
	await get_tree().create_timer(0.40).timeout
	await DialogueManager.play_and_wait("stage5_e1_laura_msg")

	QuestManager.notify_object_interacted("kasur_s5")
	GameState.set_flag("stage5_text_received", true)
	GameState.set_flag("stage5_phase", 3)

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.55)
	_set_cutscene_hud_visible(true)
	QuestManager.force_start_quest("stage5_2b_ke_kafe", true)
	if pintu_kamar != null:
		pintu_kamar.refresh_door_marker()
	Director.busy = false
	_sleep_cutscene_running = false

func _on_door_interacted(_actor: Node2D) -> void:
	if _ibu_cutscene_running or _sleep_cutscene_running:
		return
	if GameState.is_stage_1_active() and GameState.get_stage_1_phase() == 2 and not bool(GameState.get_flag("stage1_kos_knock_done", false)):
		_play_stage1_ibu_kos_cutscene()

func _play_stage1_ibu_kos_cutscene() -> void:
	_ibu_cutscene_running = true
	Director.busy = true
	_set_cutscene_hud_visible(false)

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

	await DialogueManager.play_and_wait("stage1_kos_ibu_nagih")

	if ibu_kos_actor != null:
		var ibu_out: Tween = create_tween().set_parallel()
		ibu_out.tween_property(ibu_kos_actor, "position:x", 494.0, 0.4).set_trans(Tween.TRANS_SINE)
		ibu_out.tween_property(ibu_kos_actor, "modulate:a", 0.0, 0.35)
		await ibu_out.finished
		ibu_kos_actor.hide()

	await get_tree().create_timer(0.55).timeout
	await _set_night_lighting(2.2)

	if camera != null:
		await Director.reset_camera(camera, player, 0.65)

	GameState.set_flag("stage1_kos_knock_done", true)
	if pintu_kamar != null:
		pintu_kamar.prompt_action_key = "PROMPT_OPEN"
		pintu_kamar.refresh_prompt()
	QuestManager.notify_object_interacted("pintu_ibu_kos")
	if pintu_kamar != null:
		pintu_kamar.refresh_door_marker()

	_set_cutscene_hud_visible(true)
	Director.busy = false
	_ibu_cutscene_running = false

func _set_cutscene_hud_visible(hud_visible: bool) -> void:
	if quest_hud != null:
		quest_hud.visible = hud_visible

func _set_night_lighting(duration: float = 0.0) -> void:
	if duration <= 0.0:
		if window_sunlight != null:
			window_sunlight.hide()
		if night_modulate != null:
			night_modulate.color = Color(0.32, 0.38, 0.62, 1.0)
		return

	var target_color: Color = Color(0.32, 0.38, 0.62, 1.0)
	var t_night: Tween = create_tween().set_parallel()
	if window_sunlight != null and window_sunlight.visible:
		t_night.tween_property(window_sunlight, "modulate:a", 0.0, duration * 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if night_modulate != null:
		t_night.tween_property(night_modulate, "color", target_color, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t_night.finished
	if window_sunlight != null:
		window_sunlight.hide()
		window_sunlight.modulate.a = 1.0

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

# ---------------------------------------------------------------------------
# Beta Kos Room Upgrades & CatatanKos Early Rent Payment
# ---------------------------------------------------------------------------
func _on_room_upgrade_purchased(_upgrade_id: String) -> void:
	_refresh_room_upgrades()

func _ensure_room_upgrades_node() -> void:
	if _room_upgrades_node != null:
		return
	_room_upgrades_node = Node2D.new()
	_room_upgrades_node.name = "RoomUpgrades"
	_room_upgrades_node.z_index = -1
	add_child(_room_upgrades_node)

	# 1. Lampu Belajar on the left desk.
	var lampu: Node2D = Node2D.new()
	lampu.name = "LampuBelajar"
	lampu.position = Vector2(148.0, 232.0)
	_room_upgrades_node.add_child(lampu)
	var stand: Polygon2D = Polygon2D.new()
	stand.color = Color(0.76, 0.58, 0.24, 1.0)
	stand.polygon = PackedVector2Array([-2, 0, 2, 0, 2, -10, -2, -10])
	lampu.add_child(stand)
	var shade: Polygon2D = Polygon2D.new()
	shade.color = Color(0.24, 0.56, 0.42, 1.0)
	shade.polygon = PackedVector2Array([-7, -10, 7, -10, 5, -16, -5, -16])
	lampu.add_child(shade)
	var glow: Polygon2D = Polygon2D.new()
	glow.color = Color(1.0, 0.88, 0.48, 0.24)
	glow.polygon = PackedVector2Array([-12, 8, 12, 8, 6, -10, -6, -10])
	lampu.add_child(glow)

	# 2. Jam Weker Retro on bedside nightstand.
	var weker: Node2D = Node2D.new()
	weker.name = "JamWeker"
	weker.position = Vector2(214.0, 246.0)
	_room_upgrades_node.add_child(weker)
	var clock_body: Polygon2D = Polygon2D.new()
	clock_body.color = Color(0.84, 0.24, 0.22, 1.0)
	clock_body.polygon = PackedVector2Array([-5, -5, 5, -5, 5, 4, -5, 4])
	weker.add_child(clock_body)
	var clock_face: Polygon2D = Polygon2D.new()
	clock_face.color = Color(0.96, 0.94, 0.84, 1.0)
	clock_face.polygon = PackedVector2Array([-3, -3, 3, -3, 3, 2, -3, 2])
	weker.add_child(clock_face)

	# 3. Cermin & Pomade beside the wardrobe.
	var cermin: Node2D = Node2D.new()
	cermin.name = "CerminRapi"
	cermin.position = Vector2(452.0, 214.0)
	_room_upgrades_node.add_child(cermin)
	var frame: Polygon2D = Polygon2D.new()
	frame.color = Color(0.45, 0.28, 0.14, 1.0)
	frame.polygon = PackedVector2Array([-8, -14, 8, -14, 8, 14, -8, 14])
	cermin.add_child(frame)
	var glass: Polygon2D = Polygon2D.new()
	glass.color = Color(0.76, 0.90, 0.98, 1.0)
	glass.polygon = PackedVector2Array([-6, -11, 6, -11, 6, 11, -6, 11])
	cermin.add_child(glass)

func _refresh_room_upgrades() -> void:
	if _room_upgrades_node == null or GameState == null:
		return
	var lamp: Node2D = _room_upgrades_node.get_node_or_null("LampuBelajar") as Node2D
	var weker: Node2D = _room_upgrades_node.get_node_or_null("JamWeker") as Node2D
	var cermin: Node2D = _room_upgrades_node.get_node_or_null("CerminRapi") as Node2D
	if lamp != null:
		lamp.visible = GameState.has_room_upgrade("lampu_belajar")
	if weker != null:
		weker.visible = GameState.has_room_upgrade("jam_weker")
	if cermin != null:
		cermin.visible = GameState.has_room_upgrade("cermin_rapi")

func _ensure_rent_note_interactable() -> void:
	if _catatan_kos != null:
		return
	_catatan_kos = Interactable.new()
	_catatan_kos.name = "CatatanKos"
	_catatan_kos.position = Vector2(468.0, 272.0)
	_catatan_kos.interactable_id = "catatan_sewa_kos"
	_catatan_kos.display_name_key = "Catatan Sewa Ibu Kos"
	_catatan_kos.prompt_action_key = "Bayar Rp 100k"
	_catatan_kos.prompt_offset = Vector2(0.0, -48.0)

	var shape: CollisionShape2D = CollisionShape2D.new()
	var cs: CircleShape2D = CircleShape2D.new()
	cs.radius = 28.0
	shape.shape = cs
	_catatan_kos.add_child(shape)

	var note_poly: Polygon2D = Polygon2D.new()
	note_poly.color = Color(1.0, 0.94, 0.62, 1.0)
	note_poly.position = Vector2(0.0, -26.0)
	note_poly.polygon = PackedVector2Array([-5, -6, 5, -6, 5, 6, -5, 6])
	_catatan_kos.add_child(note_poly)

	add_child(_catatan_kos)
	_catatan_kos.interacted.connect(_on_rent_note_interacted)

func _is_free_rent_window() -> bool:
	if GameState == null:
		return false
	if bool(GameState.get_flag("beta_free_roam", false)):
		return true
	if GameState.is_stage_1_active() and GameState.get_stage_1_phase() == 6:
		return true
	if GameState.is_stage_2_active() or GameState.is_stage_3_active() or GameState.is_stage_4_active():
		return true
	if GameState.is_stage_5_active() and GameState.get_stage_5_phase() == 2:
		return true
	return false

func _refresh_rent_note_visibility() -> void:
	if _catatan_kos == null or GameState == null:
		return
	var show_note: bool = _is_free_rent_window() and not bool(GameState.get_flag("ibu_kos_paid_early", false))
	_catatan_kos.visible = show_note
	_catatan_kos.enabled = show_note

func _on_rent_note_interacted(_actor: Node2D) -> void:
	if GameState == null or bool(GameState.get_flag("ibu_kos_paid_early", false)):
		return
	if not GameState.can_afford(100000):
		if quest_hud != null and quest_hud.has_method("_show_toast"):
			quest_hud.call("_show_toast", "Butuh Rp 100.000 untuk melunasi sewa kos di awal.", Color(0.65, 0.22, 0.14, 1.0))
		return
	GameState.spend_money(100000)
	GameState.set_flag("ibu_kos_paid_early", true)
	GameState.add_item("kopi_instan", 1)
	_refresh_rent_note_visibility()
	if quest_hud != null and quest_hud.has_method("_show_toast"):
		quest_hud.call("_show_toast", "Sewa kos lunas! Ibu Kos memberi +1 Kopi Instan.", Color(0.14, 0.48, 0.22, 1.0))
