# Level1Room: manages Stage 1 Kos room phases (Step 1 key, Step 3 CV, Step 6 room cleaning, Step 7 sleep glow cutscene, Step 8 past wake-up).
extends Node2D

const TRASH_SCENE: PackedScene = preload("res://core/interaction/trash_pile.tscn")
const FORMAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_extra_frames.tres")
const CASUAL_EXTRA_FRAMES: SpriteFrames = preload("res://core/player/protagonist_casual_extra_frames.tres")
const OFFICE_TYPING_RES = preload("res://ui/minigames/office_typing_minigame.gd")
const PANEL_TEX: Texture2D = preload("res://assets/ui/dialogue_panel_9patch.png")
const BTN_NORMAL_TEX: Texture2D = preload("res://assets/ui/choice_button_normal_9patch.png")
const BTN_ACTIVE_TEX: Texture2D = preload("res://assets/ui/choice_button_active_9patch.png")
const FONT_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const FONT_REG: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")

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
var _typing_minigame: OfficeTypingMinigame = null
var _kos_desk_station: Interactable = null
var _kos_hub_board: Interactable = null
var _kos_mess_items: Array[Interactable] = []
var _kos_mess_cleaned: int = 0
var _lampu_studied_visit: bool = false
var _weker_rested_visit: bool = false
var _cermin_prepped_visit: bool = false
var _kos_read_visit: bool = false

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
	if not QuestManager.quests_changed.is_connected(_on_quests_changed_tutorial_guides):
		QuestManager.quests_changed.connect(_on_quests_changed_tutorial_guides)
	if not GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.connect(_on_outfit_changed)
	if not GameState.room_upgrade_purchased.is_connected(_on_room_upgrade_purchased):
		GameState.room_upgrade_purchased.connect(_on_room_upgrade_purchased)
	_sync_extra_outfit()
	_ensure_room_upgrades_node()
	_refresh_room_upgrades()
	_ensure_rent_note_interactable()
	_refresh_rent_note_visibility()
	_ensure_kos_free_roam_stations()
	_refresh_kos_free_roam_stations()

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
		if bool(GameState.get_flag("beta_free_roam", false)):
			for story_item: Interactable in [berkas_lamaran, kunci_kost]:
				if story_item != null:
					story_item.enabled = false
					story_item.visible = false
			if ibu_kos_actor != null:
				ibu_kos_actor.hide()
			if kasur != null:
				kasur.interactable_id = "kasur_freeroam"
				kasur.required_flag = ""
				kasur.enabled = true
				kasur.prompt_action_key = "Istirahat / Ganti Hari"
				kasur.refresh_prompt()
				kasur.call("_refresh_marker")
			if lemari != null:
				lemari.enabled = true
			_apply_free_roam_lighting()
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
		if camera != null and bool(GameState.get_flag("tut_cam_lemari_done", false)):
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
		_refresh_tutorial_guides(true)
		return

	if not QuestManager.is_quest_completed(outfit_quest_id) and not QuestManager.is_quest_completed(initial_quest_id) and not QuestManager.is_quest_active(initial_quest_id):
		QuestManager.start_quest_if_not_started(outfit_quest_id)
		QuestManager.start_tutorial_quest("tut_basic_controls")
	elif not QuestManager.is_quest_completed(initial_quest_id):
		QuestManager.start_quest_if_not_started(initial_quest_id)
	_refresh_tutorial_guides(true)

func _on_quests_changed_tutorial_guides() -> void:
	_refresh_tutorial_guides(true)

func _refresh_tutorial_guides(allow_camera_pan: bool = true) -> void:
	if not is_inside_tree():
		return
	var candidates: Array = [lemari, kunci_kost, pintu_kamar, berkas_lamaran, kasur]
	if (
		GameState.is_stage_1_active()
		or GameState.is_stage_2_active()
		or GameState.is_stage_3_active()
		or GameState.is_stage_4_active()
		or GameState.is_stage_5_active()
		or bool(GameState.get_flag("beta_free_roam", false))
		or bool(GameState.get_flag("in_past", false))
	):
		for cand: Variant in candidates:
			if cand != null and is_instance_valid(cand):
				Director.set_tutorial_highlight(cand as Node2D, false)
		return

	var target: Node2D = null
	var flag_key: String = ""
	var cam_pos: Vector2 = Vector2.ZERO
	var opts: Dictionary = {}

	if QuestManager.is_quest_active(outfit_quest_id) and lemari != null and is_instance_valid(lemari):
		target = lemari
		flag_key = "tut_cam_lemari_done"
		cam_pos = Vector2(lemari.global_position.x, 232.0)
		opts = {
			"box_size": Vector2(54.0, 72.0),
			"box_offset": Vector2(0.0, -34.0),
			"zone_offset": Vector2(0.0, 8.0),
			"radius_x": 34.0,
			"radius_y": 12.0,
		}
	elif (
		QuestManager.is_quest_active(initial_quest_id)
		and QuestManager.is_target_objective_active(QuestObjective.ObjectiveType.COLLECT_ITEM, "kunci_kost")
		and kunci_kost != null
		and is_instance_valid(kunci_kost)
		and kunci_kost.can_interact(null)
	):
		target = kunci_kost
		flag_key = "tut_cam_kunci_done"
		cam_pos = Vector2(kunci_kost.global_position.x, 248.0)
		opts = {
			"box_size": Vector2(34.0, 30.0),
			"box_offset": Vector2(0.0, -4.0),
			"zone_offset": Vector2(0.0, 6.0),
			"radius_x": 24.0,
			"radius_y": 10.0,
		}
	elif QuestManager.is_quest_active(initial_quest_id) and pintu_kamar != null and is_instance_valid(pintu_kamar) and pintu_kamar.is_ready_to_exit():
		target = pintu_kamar
		flag_key = "tut_cam_pintu_done"
		cam_pos = Vector2(pintu_kamar.global_position.x, 230.0)
		opts = {
			"box_size": Vector2(48.0, 76.0),
			"box_offset": Vector2(0.0, -34.0),
			"zone_offset": Vector2(0.0, 12.0),
			"radius_x": 34.0,
			"radius_y": 12.0,
		}
	elif (
		QuestManager.is_quest_active("prolog_3_ambil_dokumen")
		and QuestManager.is_target_objective_active(QuestObjective.ObjectiveType.COLLECT_ITEM, "berkas_lamaran")
		and berkas_lamaran != null
		and is_instance_valid(berkas_lamaran)
		and berkas_lamaran.can_interact(null)
	):
		target = berkas_lamaran
		flag_key = "tut_cam_cv_done"
		cam_pos = Vector2(berkas_lamaran.global_position.x, 234.0)
		opts = {
			"box_size": Vector2(44.0, 38.0),
			"box_offset": Vector2(0.0, 6.0),
			"zone_offset": Vector2(0.0, 22.0),
			"radius_x": 30.0,
			"radius_y": 11.0,
		}
	elif (
		QuestManager.is_quest_active("prolog_3_ambil_dokumen")
		and QuestManager.is_target_objective_active(QuestObjective.ObjectiveType.INTERACT_OBJECT, "pintu_keluar_kantor")
		and pintu_kamar != null
		and is_instance_valid(pintu_kamar)
	):
		target = pintu_kamar
		flag_key = ""
		opts = {
			"box_size": Vector2(48.0, 76.0),
			"box_offset": Vector2(0.0, -34.0),
			"zone_offset": Vector2(0.0, 12.0),
			"radius_x": 34.0,
			"radius_y": 12.0,
		}

	for cand: Variant in candidates:
		if cand != null and is_instance_valid(cand) and cand != target:
			Director.set_tutorial_highlight(cand as Node2D, false)
	if target != null:
		Director.set_tutorial_highlight(target, true, opts)

	if (
		allow_camera_pan
		and target != null
		and not flag_key.is_empty()
		and camera != null
		and is_instance_valid(camera)
		and not _sleep_cutscene_running
		and not _ibu_cutscene_running
		and not Director.busy
	):
		if not bool(GameState.get_flag(flag_key, false)):
			GameState.set_flag(flag_key, true)
			Director.pan_camera_to_destination(camera, cam_pos, player, Vector2(1.55, 1.55), 0.70, 0.75, 0.60, false)

func _setup_door_gates() -> void:
	if pintu_kamar == null:
		return
	pintu_kamar.custom_gate = _evaluate_kos_door_gate
	pintu_kamar.custom_marker_check = _should_highlight_kos_door

func _on_outfit_changed(outfit_id: String) -> void:
	_sync_extra_outfit()
	if GameState.is_stage_3_active() and GameState.get_stage_3_phase() == 1 and outfit_id == "formal":
		QuestManager.notify_object_interacted("lemari")
	elif GameState.is_stage_5_active() and bool(GameState.get_flag("stage5_rewind_need_wardrobe", false)):
		GameState.set_flag("stage5_rewind_need_wardrobe", false)
		GameState.set_flag("stage5_rewind_changed_outfit", true)
		QuestManager.notify_object_interacted("lemari")
		if pintu_kamar != null:
			pintu_kamar.refresh_door_marker()
		DialogueManager.play_and_wait("stage5_e2_kos_outfit_ready")
	if pintu_kamar != null:
		pintu_kamar.refresh_door_marker()

func _evaluate_kos_door_gate() -> Dictionary:
	if bool(GameState.get_flag("beta_free_roam", false)):
		return {"allowed": true, "dialogue_id": "", "notify_id": ""}
	if GameState.is_stage_5_active():
		var s5_p: int = GameState.get_stage_5_phase()
		if s5_p == 2:
			return {"allowed": false, "dialogue_id": "stage5_kos_rest_first", "notify_id": ""}
		if bool(GameState.get_flag("stage5_rewind_need_wardrobe", false)):
			return {"allowed": false, "dialogue_id": "stage5_kos_need_wardrobe", "notify_id": ""}
		if bool(GameState.get_flag("stage5_rewind_changed_outfit", false)):
			return {"allowed": true, "dialogue_id": "", "notify_id": "pintu_keluar_s5_rewind"}
		return {"allowed": true, "dialogue_id": "", "notify_id": ""}
	if GameState.is_stage_4_active():
		var s4_phase: int = GameState.get_stage_4_phase()
		if s4_phase == 0:
			return {"allowed": true, "dialogue_id": "", "notify_id": ""}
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
		var s5_p_h: int = GameState.get_stage_5_phase()
		if bool(GameState.get_flag("stage5_rewind_need_wardrobe", false)):
			return false
		return s5_p_h == 0 or s5_p_h >= 3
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
	if bool(GameState.get_flag("beta_free_roam", false)):
		await _open_freeroam_bed_menu()
		return
	if GameState.is_stage_4_active():
		if GameState.get_stage_4_phase() == 0:
			_sleep_cutscene_running = true
			if kasur != null:
				kasur.enabled = false
				kasur.set_highlighted(false)
			QuestManager.notify_object_interacted("kasur_s4_sleep")
			Director.busy = false
			_sleep_cutscene_running = false
			await Director.play_timeskip_and_change_room(
				"TIMESKIP_NEXT_AFTERNOON",
				scene_file_path,
				"BedWakeSpawn",
				func() -> void:
					GameState.start_stage_4(2)
			)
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
	if phase == 0:
		if kasur != null:
			kasur.enabled = false
		if pintu_kamar != null:
			pintu_kamar.prompt_action_key = "PROMPT_OPEN"
			pintu_kamar.refresh_prompt()
		return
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
			paper_bag_item.interaction_priority = 5
			paper_bag_item.enabled = true
			paper_bag_item.show()
			if not paper_bag_item.collected.is_connected(_on_stage2_prep_item_collected):
				paper_bag_item.collected.connect(_on_stage2_prep_item_collected)
		if baseball_bat_item != null and not bool(GameState.get_flag("collected_baseball_bat", false)):
			baseball_bat_item.interaction_priority = 5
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
		if GameState.get_stage_4_phase() == 0 and kasur != null:
			kasur.interactable_id = "kasur_s4_sleep"
			kasur.required_flag = ""
			kasur.enabled = true
			kasur.prompt_action_key = "Tidur -> Besok Sore"
			kasur.refresh_prompt()
			kasur.call("_refresh_marker")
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
	var s4_p: int = GameState.get_stage_4_phase()
	if s4_p == 0:
		QuestManager.start_quest_if_not_started("stage4_1b_pulang_tidur")
		return
	if s4_p != 2:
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
	if s5_phase == 0:
		if night_modulate != null:
			night_modulate.color = Color.WHITE
		if window_sunlight != null:
			window_sunlight.modulate.a = 1.0
			window_sunlight.show()
		if lemari != null:
			lemari.enabled = true
		if kasur != null:
			kasur.enabled = false
			kasur.set_highlighted(false)
		if pintu_kamar != null:
			pintu_kamar.enabled = true
			pintu_kamar.prompt_action_key = "PROMPT_OPEN"
			pintu_kamar.refresh_prompt()
	elif s5_phase == 2:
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
		var need_wardrobe: bool = bool(GameState.get_flag("stage5_rewind_need_wardrobe", false))
		if need_wardrobe:
			if night_modulate != null:
				night_modulate.color = Color(0.95, 0.80, 0.68, 1.0)
			if window_sunlight != null:
				window_sunlight.modulate.a = 0.55
				window_sunlight.show()
			if lemari != null:
				lemari.enabled = true
		if kasur != null:
			kasur.enabled = false
			kasur.set_highlighted(false)
		if pintu_kamar != null:
			pintu_kamar.enabled = true
			pintu_kamar.prompt_action_key = "PROMPT_OPEN"
			pintu_kamar.refresh_prompt()

func _handle_stage5_room_entry() -> void:
	var s5_phase: int = GameState.get_stage_5_phase()
	if s5_phase == 0:
		if not bool(GameState.get_flag("stage5_morning_free_intro_done", false)):
			GameState.set_flag("stage5_morning_free_intro_done", true)
			Director.busy = true
			await DialogueManager.play_and_wait("stage5_morning_free_intro")
			Director.busy = false
		QuestManager.start_quest_if_not_started("stage5_0_ke_kantor")
	elif s5_phase == 2:
		if not bool(GameState.get_flag("stage5_home_intro_done", false)):
			GameState.set_flag("stage5_home_intro_done", true)
			Director.busy = true
			await DialogueManager.play_and_wait("stage5_home_tired")
			Director.busy = false
		QuestManager.force_start_quest("stage5_2_istirahat_kos", true)
		if kasur != null:
			kasur.call("_refresh_marker")
	elif bool(GameState.get_flag("stage5_rewind_need_wardrobe", false)) or bool(GameState.get_flag("stage5_rewind_changed_outfit", false)):
		QuestManager.force_start_quest("stage5_2c_ganti_baju", true)
		if bool(GameState.get_flag("stage5_rewind_changed_outfit", false)):
			QuestManager.notify_object_interacted("lemari")
		elif not bool(GameState.get_flag("stage5_rewind_kos_intro_done", false)):
			GameState.set_flag("stage5_rewind_kos_intro_done", true)
			Director.busy = true
			await DialogueManager.play_and_wait("stage5_e2_kos_wardrobe_prompt")
			Director.busy = false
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
	GameState.set_outfit_from_wardrobe("casual")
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
	lampu.position = Vector2(128.0, 232.0)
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
	var lamp_inter: Interactable = _make_upgrade_interactable("LampuInteract", "lampu_belajar", "Lampu Belajar", "Belajar & Jurnal", Vector2(0.0, 34.0))
	lampu.add_child(lamp_inter)
	lamp_inter.interacted.connect(_on_lampu_interacted)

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
	var weker_inter: Interactable = _make_upgrade_interactable("WekerInteract", "jam_weker", "Jam Weker Retro", "Atur Waktu / Rehat", Vector2(0.0, 28.0))
	weker.add_child(weker_inter)
	weker_inter.interacted.connect(_on_weker_interacted)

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
	var cermin_inter: Interactable = _make_upgrade_interactable("CerminInteract", "cermin_rapi", "Cermin & Pomade", "Rapikan Diri", Vector2(0.0, 50.0))
	cermin.add_child(cermin_inter)
	cermin_inter.interacted.connect(_on_cermin_interacted)

	# 4. Sudut Kopi & Rak Buku on right side behind desk area.
	var kopirak: Node2D = Node2D.new()
	kopirak.name = "RakBukuKopi"
	kopirak.position = Vector2(396.0, 238.0)
	_room_upgrades_node.add_child(kopirak)
	var shelf_body: Polygon2D = Polygon2D.new()
	shelf_body.color = Color(0.48, 0.30, 0.16, 1.0)
	shelf_body.polygon = PackedVector2Array([-12, -16, 12, -16, 12, 8, -12, 8])
	kopirak.add_child(shelf_body)
	var mug_poly: Polygon2D = Polygon2D.new()
	mug_poly.color = Color(0.95, 0.88, 0.72, 1.0)
	mug_poly.polygon = PackedVector2Array([-7, -4, -1, -4, -1, 2, -7, 2])
	kopirak.add_child(mug_poly)
	var book_poly: Polygon2D = Polygon2D.new()
	book_poly.color = Color(0.26, 0.54, 0.74, 1.0)
	book_poly.polygon = PackedVector2Array([2, -12, 9, -12, 9, -2, 2, -2])
	kopirak.add_child(book_poly)
	var kopi_inter: Interactable = _make_upgrade_interactable("KopiCornerInteract", "rak_buku_kopi", "Sudut Kopi & Rak Buku", "Seduh Kopi / Baca", Vector2(0.0, 32.0))
	kopirak.add_child(kopi_inter)
	kopi_inter.interacted.connect(_on_kopi_corner_interacted)

func _make_upgrade_interactable(node_name: String, iid: String, title_str: String, prompt_str: String, shape_offset: Vector2) -> Interactable:
	var inter: Interactable = Interactable.new()
	inter.name = node_name
	inter.interactable_id = iid
	inter.display_name_key = title_str
	inter.prompt_action_key = prompt_str
	inter.prompt_offset = Vector2(0.0, -24.0)
	var cs: CollisionShape2D = CollisionShape2D.new()
	cs.position = shape_offset
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 30.0
	cs.shape = circle
	inter.add_child(cs)
	return inter

func _is_optional_kos_open() -> bool:
	return GameState != null and (bool(GameState.get_flag("beta_free_roam", false)) or GameState.is_story_explore_window())

func _refresh_room_upgrades() -> void:
	if _room_upgrades_node == null or GameState == null:
		return
	var is_fr: bool = _is_optional_kos_open()
	var lamp: Node2D = _room_upgrades_node.get_node_or_null("LampuBelajar") as Node2D
	var weker: Node2D = _room_upgrades_node.get_node_or_null("JamWeker") as Node2D
	var cermin: Node2D = _room_upgrades_node.get_node_or_null("CerminRapi") as Node2D
	var kopirak: Node2D = _room_upgrades_node.get_node_or_null("RakBukuKopi") as Node2D
	var has_lamp: bool = GameState.has_room_upgrade("lampu_belajar")
	var has_weker: bool = GameState.has_room_upgrade("jam_weker")
	var has_cermin: bool = GameState.has_room_upgrade("cermin_rapi")
	var has_kopirak: bool = GameState.has_room_upgrade("rak_buku_kopi")
	if lamp != null:
		lamp.visible = has_lamp
		var li: Interactable = lamp.get_node_or_null("LampuInteract") as Interactable
		if li != null:
			li.enabled = has_lamp and is_fr
	if weker != null:
		weker.visible = has_weker
		var wi: Interactable = weker.get_node_or_null("WekerInteract") as Interactable
		if wi != null:
			wi.enabled = has_weker and is_fr
	if cermin != null:
		cermin.visible = has_cermin
		var ci: Interactable = cermin.get_node_or_null("CerminInteract") as Interactable
		if ci != null:
			ci.enabled = has_cermin and is_fr
	if kopirak != null:
		kopirak.visible = has_kopirak
		var ki: Interactable = kopirak.get_node_or_null("KopiCornerInteract") as Interactable
		if ki != null:
			ki.enabled = has_kopirak and is_fr

func _on_lampu_interacted(_actor: Node2D) -> void:
	if GameState.is_input_locked() or GameState.minigame_active:
		return
	if not _lampu_studied_visit:
		_lampu_studied_visit = true
		GameState.reduce_work_stress(2)
		if quest_hud != null and quest_hud.has_method("_show_toast"):
			quest_hud.call("_show_toast", "Menulis jurnal di Lampu Belajar! Stres Kerja -2.", Color(0.18, 0.52, 0.36, 1.0))
	else:
		DialogueManager.play_dynamic_line("Raka", "mc", "Catatan hari ini sudah rapi di meja belajar. Lampunya bikin kamar terasa hangat.")

func _on_weker_interacted(_actor: Node2D) -> void:
	if GameState.is_input_locked() or GameState.minigame_active:
		return
	if bool(GameState.get_flag("beta_free_roam", false)):
		var pick: int = await _prompt_kos_choices("Atur Waktu via Jam Weker Retro:", [
			[1, "[1] Atur Pagi Cerah (+Buff Bangun Segar)"],
			[2, "[2] Atur Sore Hangat"],
			[3, "[3] Atur Malam Tenang"],
			[4, "[Batal] Biarkan Saja"],
		])
		if pick >= 1 and pick <= 3:
			GameState.free_roam_time_of_day = "morning" if pick == 1 else ("afternoon" if pick == 2 else "evening")
			GameState.flag_changed.emit("free_roam_time_of_day", GameState.free_roam_time_of_day)
			_apply_free_roam_lighting()
			if pick == 1:
				GameState.activate_buff("bangun_segar")
			if not _weker_rested_visit:
				_weker_rested_visit = true
				GameState.reduce_work_stress(1)
			var tod_label: String = "Pagi" if GameState.free_roam_time_of_day == "morning" else ("Malam" if GameState.free_roam_time_of_day == "evening" else "Sore")
			if quest_hud != null and quest_hud.has_method("_show_toast"):
				quest_hud.call("_show_toast", "Jam weker diatur ke %s." % tod_label, Color(0.24, 0.48, 0.78, 1.0))
	elif not _weker_rested_visit:
		_weker_rested_visit = true
		GameState.reduce_work_stress(1)
		if quest_hud != null and quest_hud.has_method("_show_toast"):
			quest_hud.call("_show_toast", "Istirahat sejenak di kos! Stres Kerja -1.", Color(0.24, 0.48, 0.78, 1.0))
	else:
		DialogueManager.play_dynamic_line("Raka", "mc", "Jam weker retro berdetak pelan. Ritme napasku sudah lebih tenang.")

func _on_kopi_corner_interacted(_actor: Node2D) -> void:
	if GameState.is_input_locked() or GameState.minigame_active:
		return
	var brew_done: bool = bool(GameState.get_flag("kos_coffee_brewed_today", false))
	var brew_label: String = "[1] Seduh Kopi Harian (+30 Energi & Buff)" if not brew_done else "[1] Kopi Harian Sudah Diseduh (Besok Lagi)"
	var pick: int = await _prompt_kos_choices("Sudut Kopi & Rak Buku:", [
		[1, brew_label],
		[2, "[2] Baca Buku Santai (-3 Stres)" if not _kos_read_visit else "[2] Duduk Membaca Sebentar"],
		[3, "[Tutup]"],
	])
	if pick == 1:
		if brew_done:
			DialogueManager.play_dynamic_line("Raka", "mc", "Tadi sudah menyeduh kopi gratis hari ini. Besok pagi seduh lagi setelah tidur!")
			return
		GameState.set_flag("kos_coffee_brewed_today", true)
		GameState.restore_energy(30)
		GameState.activate_buff("kopi_instan")
		if quest_hud != null and quest_hud.has_method("_show_toast"):
			quest_hud.call("_show_toast", "Kopi kos nikmat! +30 Energi & Buff Kopi aktif.", Color(0.18, 0.52, 0.36, 1.0))
	elif pick == 2:
		if not _kos_read_visit:
			_kos_read_visit = true
			GameState.reduce_work_stress(3)
			if quest_hud != null and quest_hud.has_method("_show_toast"):
				quest_hud.call("_show_toast", "Membaca buku santai di kamar! Stres Kerja -3.", Color(0.18, 0.46, 0.68, 1.0))
		else:
			DialogueManager.play_dynamic_line("Raka", "mc", "Rak bukunya penuh catatan ringan. Rasanya pikiran jauh lebih jernih.")

func _on_cermin_interacted(_actor: Node2D) -> void:
	if GameState.is_input_locked() or GameState.minigame_active:
		return
	if not _cermin_prepped_visit:
		_cermin_prepped_visit = true
		GameState.activate_buff("percaya_diri")
		if quest_hud != null and quest_hud.has_method("_show_toast"):
			quest_hud.call("_show_toast", "Tampil rapi! Buff Percaya Diri aktif (+1 Bond obrolan berikutnya).", Color(0.62, 0.42, 0.14, 1.0))
	else:
		DialogueManager.play_dynamic_line("Raka", "mc", "Rambut rapi, ekspresi santai. Siap ketemu orang-orang hari ini!")

func _apply_free_roam_lighting() -> void:
	if GameState == null or not bool(GameState.get_flag("beta_free_roam", false)):
		return
	match GameState.free_roam_time_of_day:
		"morning":
			if window_sunlight != null:
				window_sunlight.modulate.a = 1.0
				window_sunlight.show()
			if night_modulate != null:
				night_modulate.color = Color.WHITE
		"evening":
			_set_night_lighting(0.0)
		_:
			if window_sunlight != null:
				window_sunlight.modulate.a = 0.85
				window_sunlight.show()
			if night_modulate != null:
				night_modulate.color = Color(0.98, 0.92, 0.84, 1.0)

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
	return _is_optional_kos_open()

func _refresh_rent_note_visibility() -> void:
	if _catatan_kos == null or GameState == null:
		return
	var show_note: bool = _is_free_rent_window() and not bool(GameState.get_flag("ibu_kos_paid_early", false))
	var rent_cost: int = GameState.get_kos_rent_cost()
	@warning_ignore("integer_division")
	_catatan_kos.prompt_action_key = "Bayar Rp %dk" % (rent_cost / 1000)
	_catatan_kos.refresh_prompt()
	_catatan_kos.visible = show_note
	_catatan_kos.enabled = show_note

func _on_rent_note_interacted(_actor: Node2D) -> void:
	if GameState == null or bool(GameState.get_flag("ibu_kos_paid_early", false)):
		return
	var rent_cost: int = GameState.get_kos_rent_cost()
	if not GameState.can_afford(rent_cost):
		if quest_hud != null and quest_hud.has_method("_show_toast"):
			quest_hud.call("_show_toast", "Butuh %s untuk melunasi sewa kos di awal." % GameState.format_rupiah(rent_cost), Color(0.65, 0.22, 0.14, 1.0))
		return
	GameState.spend_money(rent_cost)
	GameState.set_flag("ibu_kos_paid_early", true)
	GameState.add_ibu_kos_bond(2)
	GameState.add_item("kopi_instan", 1)
	_refresh_rent_note_visibility()
	if quest_hud != null and quest_hud.has_method("_show_toast"):
		quest_hud.call("_show_toast", "Sewa kos lunas! Ibu Kos memberi +1 Kopi Instan (+2 Bond).", Color(0.14, 0.48, 0.22, 1.0))

# ---------------------------------------------------------------------------
# Kos Bedroom Gameplay Stations, Story Launch Board, Freelance Desk & Tidying
# ---------------------------------------------------------------------------
func _ensure_kos_free_roam_stations() -> void:
	if _kos_desk_station == null:
		_kos_desk_station = Interactable.new()
		_kos_desk_station.name = "KosDeskStation"
		_kos_desk_station.position = Vector2(180.0, 274.0)
		_kos_desk_station.interactable_id = "kos_desk_station"
		_kos_desk_station.display_name_key = "Meja Kerja & Laptop"
		_kos_desk_station.prompt_action_key = "Kerja Freelance"
		_kos_desk_station.prompt_offset = Vector2(0.0, -52.0)
		var d_cs: CollisionShape2D = CollisionShape2D.new()
		var d_cir: CircleShape2D = CircleShape2D.new()
		d_cir.radius = 28.0
		d_cs.shape = d_cir
		_kos_desk_station.add_child(d_cs)
		var laptop_base: Polygon2D = Polygon2D.new()
		laptop_base.color = Color(0.24, 0.28, 0.36, 1.0)
		laptop_base.position = Vector2(0.0, -28.0)
		laptop_base.polygon = PackedVector2Array([-7, -4, 7, -4, 9, 2, -9, 2])
		_kos_desk_station.add_child(laptop_base)
		var laptop_scr: Polygon2D = Polygon2D.new()
		laptop_scr.color = Color(0.56, 0.84, 0.96, 1.0)
		laptop_scr.position = Vector2(0.0, -33.0)
		laptop_scr.polygon = PackedVector2Array([-6, -5, 6, -5, 6, 3, -6, 3])
		_kos_desk_station.add_child(laptop_scr)
		add_child(_kos_desk_station)
		_kos_desk_station.interacted.connect(_on_kos_desk_interacted)

	if _kos_hub_board == null:
		_kos_hub_board = Interactable.new()
		_kos_hub_board.name = "KosHubBoard"
		_kos_hub_board.position = Vector2(336.0, 230.0)
		_kos_hub_board.interactable_id = "kos_hub_board"
		_kos_hub_board.display_name_key = "Papan Jadwal & Cerita"
		_kos_hub_board.prompt_action_key = "Buka Papan"
		_kos_hub_board.prompt_offset = Vector2(0.0, -28.0)
		var b_cs: CollisionShape2D = CollisionShape2D.new()
		b_cs.position = Vector2(0.0, 42.0)
		var b_cir: CircleShape2D = CircleShape2D.new()
		b_cir.radius = 30.0
		b_cs.shape = b_cir
		_kos_hub_board.add_child(b_cs)
		var b_frame: Polygon2D = Polygon2D.new()
		b_frame.color = Color(0.48, 0.28, 0.14, 1.0)
		b_frame.polygon = PackedVector2Array([-16, -12, 16, -12, 16, 10, -16, 10])
		_kos_hub_board.add_child(b_frame)
		var b_cork: Polygon2D = Polygon2D.new()
		b_cork.color = Color(0.84, 0.68, 0.44, 1.0)
		b_cork.polygon = PackedVector2Array([-13, -9, 13, -9, 13, 7, -13, 7])
		_kos_hub_board.add_child(b_cork)
		var pin1: Polygon2D = Polygon2D.new()
		pin1.color = Color(0.92, 0.34, 0.30, 1.0)
		pin1.polygon = PackedVector2Array([-9, -5, -4, -5, -4, 0, -9, 0])
		_kos_hub_board.add_child(pin1)
		var pin2: Polygon2D = Polygon2D.new()
		pin2.color = Color(0.30, 0.62, 0.90, 1.0)
		pin2.polygon = PackedVector2Array([2, -6, 9, -6, 9, 2, 2, 2])
		_kos_hub_board.add_child(pin2)
		add_child(_kos_hub_board)
		_kos_hub_board.interacted.connect(_on_kos_hub_board_interacted)

	if _kos_mess_items.is_empty():
		var mess_positions: Array[Vector2] = [
			Vector2(246.0, 286.0),
			Vector2(362.0, 286.0),
			Vector2(420.0, 288.0),
		]
		for i: int in range(mess_positions.size()):
			var m_node: Interactable = Interactable.new()
			m_node.name = "KosMess_%d" % (i + 1)
			m_node.position = mess_positions[i]
			m_node.interactable_id = "kos_mess_%d" % (i + 1)
			m_node.display_name_key = "Kertas & Baju Berserakan"
			m_node.prompt_action_key = "Rapikan"
			m_node.prompt_offset = Vector2(0.0, -26.0)
			var m_cs: CollisionShape2D = CollisionShape2D.new()
			var m_cir: CircleShape2D = CircleShape2D.new()
			m_cir.radius = 22.0
			m_cs.shape = m_cir
			m_node.add_child(m_cs)
			var p1: Polygon2D = Polygon2D.new()
			p1.color = Color(0.92, 0.88, 0.78, 1.0) if i % 2 == 0 else Color(0.68, 0.74, 0.86, 1.0)
			p1.polygon = PackedVector2Array([-7, -3, 6, -5, 8, 2, -5, 4])
			m_node.add_child(p1)
			add_child(m_node)
			m_node.interacted.connect(_on_kos_mess_interacted.bind(m_node))
			_kos_mess_items.append(m_node)

func _refresh_kos_free_roam_stations() -> void:
	var is_fr: bool = GameState != null and bool(GameState.get_flag("beta_free_roam", false))
	var open_opt: bool = _is_optional_kos_open()
	if _kos_desk_station != null:
		_kos_desk_station.visible = open_opt
		_kos_desk_station.enabled = open_opt
	if _kos_hub_board != null:
		_kos_hub_board.visible = is_fr
		_kos_hub_board.enabled = is_fr
	var show_mess: bool = open_opt and not bool(GameState.get_flag("kos_tidy_done_today", false))
	_kos_mess_cleaned = 0
	for m_node: Interactable in _kos_mess_items:
		if m_node != null:
			m_node.visible = show_mess
			m_node.enabled = show_mess

func _on_kos_mess_interacted(_actor: Node2D, mess_node: Interactable) -> void:
	if GameState.is_input_locked() or GameState.minigame_active or mess_node == null:
		return
	mess_node.enabled = false
	mess_node.visible = false
	_kos_mess_cleaned += 1
	if _kos_mess_cleaned >= _kos_mess_items.size():
		GameState.set_flag("kos_tidy_done_today", true)
		GameState.reduce_work_stress(2)
		GameState.add_ibu_kos_bond(1)
		GameState.add_money(10000, "kos_tidy_bonus")
		if GameState.get_favor_stage("ibu_kos") == 1:
			GameState.set_favor_stage("ibu_kos", 2)
			GameState.add_ibu_kos_bond(1)
		if quest_hud != null and quest_hud.has_method("_show_toast"):
			quest_hud.call("_show_toast", "Kamar kos kinclong! -2 Stres, +1 Bond Ibu Kos & +Rp 10.000.", Color(0.14, 0.50, 0.24, 1.0))
	elif quest_hud != null and quest_hud.has_method("_show_toast"):
		quest_hud.call("_show_toast", "Merapikan sudut kamar (%d/%d)..." % [_kos_mess_cleaned, _kos_mess_items.size()], Color(0.24, 0.44, 0.66, 1.0))

func _on_kos_desk_interacted(_actor: Node2D) -> void:
	if GameState.is_input_locked() or GameState.minigame_active:
		return
	var opts: Array[Array] = [
		[1, "[1] Kerja Freelance Ketik Cepat (-20 Energi, +Rp 18k%s)" % (" [2x Lampu!]" if GameState.has_room_upgrade("lampu_belajar") else "")],
	]
	if GameState.has_room_upgrade("lampu_belajar"):
		opts.append([2, "[2] Tulis Jurnal Refleksi Malam (-2 Stres)"])
	opts.append([3, "[Tutup Meja]"])
	var pick: int = await _prompt_kos_choices("Meja Kerja & Laptop Raka:", opts)
	if pick == 1:
		if bool(GameState.get_flag("beta_free_roam", false)) and GameState.get_energy() < 20:
			DialogueManager.play_dynamic_line("Raka", "mc", "Mataku udah berat (%d/%d Energi). Tidur di kasur atau makan Roti/Kopi dari Tas [I] dulu ya." % [GameState.get_energy(), GameState.get_max_energy()])
			return
		if bool(GameState.get_flag("beta_free_roam", false)):
			GameState.spend_energy(20)
		if _typing_minigame == null:
			_typing_minigame = OFFICE_TYPING_RES.new()
			add_child(_typing_minigame)
		_typing_minigame.open_typing_minigame({
			"title": "Freelance Kos — Ketik Cepat (+Rp)",
			"rounds_target": 3,
			"round_time": 9.5,
			"mode": "freelance",
			"payout_per_round": 6000,
			"is_overtime": false,
		})
	elif pick == 2:
		_on_lampu_interacted(_actor)

func _on_kos_hub_board_interacted(_actor: Node2D) -> void:
	if GameState.is_input_locked() or GameState.minigame_active:
		return
	var tod: String = "Pagi" if GameState.free_roam_time_of_day == "morning" else ("Malam" if GameState.free_roam_time_of_day == "evening" else "Sore")
	var title_txt: String = "Papan Kos — Hari %d (%s) | Energi %d/%d | Favor %d/4" % [
		GameState.day_number,
		tod,
		GameState.get_energy(),
		GameState.get_max_energy(),
		GameState.get_completed_favors_count(),
	]
	var pick: int = await _prompt_kos_choices(title_txt + "\nLanjut Bab Cerita (Semua Uang, Item & Bond Terbawa):", [
		[1, "[1] Mulai Bab 1: Kejar Copet & Gaji"],
		[2, "[2] Mulai Bab 2: Gang Malam & Laura"],
		[3, "[3] Mulai Bab 3: Kantor & Siklus Rewind"],
		[4, "[4] Mulai Bab 4: Kencan Kopi & Chill"],
		[5, "[5] Mulai Bab 5: Badai Kantor & Akhir Cerita"],
		[0, "[Tutup Papan & Lanjut Free Roam]"],
	])
	if pick >= 1 and pick <= 5:
		var dest_scene: String = GameState.launch_story_chapter_preserving_progress(pick)
		Director.change_room(dest_scene, "")

func _open_freeroam_bed_menu() -> void:
	if GameState.is_input_locked() or GameState.minigame_active:
		return
	var pick: int = await _prompt_kos_choices("Kasur Raka (Energi %d/%d, Stres %d):" % [GameState.get_energy(), GameState.get_max_energy(), GameState.work_stress], [
		[1, "[1] Tidur Sampai Pagi (Hari Baru, Energi Penuh, -2/-3 Stres)"],
		[2, "[2] Tidur Siang Sebentar (+40 Energi, -1 Stres, Ganti Waktu)"],
		[3, "[Batal]"],
	])
	if pick == 1:
		_sleep_cutscene_running = true
		Director.busy = true
		await Director.fade_out(0.35)
		GameState.advance_day()
		_lampu_studied_visit = false
		_weker_rested_visit = false
		_cermin_prepped_visit = false
		_kos_read_visit = false
		_apply_free_roam_lighting()
		_refresh_kos_free_roam_stations()
		await Director.fade_in(0.35)
		Director.busy = false
		_sleep_cutscene_running = false
		if quest_hud != null and quest_hud.has_method("_show_toast"):
			quest_hud.call("_show_toast", "Selamat Pagi! Hari %d — Energi penuh %d/%d." % [GameState.day_number, GameState.get_energy(), GameState.get_max_energy()], Color(0.18, 0.50, 0.32, 1.0))
	elif pick == 2:
		_sleep_cutscene_running = true
		Director.busy = true
		await Director.fade_out(0.25)
		GameState.restore_energy(40)
		GameState.reduce_work_stress(1)
		GameState.cycle_free_roam_time_of_day()
		_apply_free_roam_lighting()
		await Director.fade_in(0.25)
		Director.busy = false
		_sleep_cutscene_running = false
		if quest_hud != null and quest_hud.has_method("_show_toast"):
			quest_hud.call("_show_toast", "Istirahat sebentar! +40 Energi, -1 Stres.", Color(0.24, 0.48, 0.78, 1.0))

func _prompt_kos_choices(title_txt: String, options: Array[Array]) -> int:
	GameState.menu_active = true
	var ui_layer: CanvasLayer = CanvasLayer.new()
	ui_layer.layer = 26
	add_child(ui_layer)

	var sb_card: StyleBoxTexture = StyleBoxTexture.new()
	sb_card.texture = PANEL_TEX
	sb_card.texture_margin_left = 6
	sb_card.texture_margin_top = 6
	sb_card.texture_margin_right = 6
	sb_card.texture_margin_bottom = 6
	sb_card.content_margin_left = 10
	sb_card.content_margin_top = 8
	sb_card.content_margin_right = 10
	sb_card.content_margin_bottom = 8

	var sb_n: StyleBoxTexture = StyleBoxTexture.new()
	sb_n.texture = BTN_NORMAL_TEX
	sb_n.texture_margin_left = 8
	sb_n.texture_margin_top = 4
	sb_n.texture_margin_right = 6
	sb_n.texture_margin_bottom = 4
	sb_n.content_margin_left = 8
	sb_n.content_margin_top = 4
	sb_n.content_margin_right = 8
	sb_n.content_margin_bottom = 4

	var sb_a: StyleBoxTexture = StyleBoxTexture.new()
	sb_a.texture = BTN_ACTIVE_TEX
	sb_a.texture_margin_left = 8
	sb_a.texture_margin_top = 4
	sb_a.texture_margin_right = 6
	sb_a.texture_margin_bottom = 4
	sb_a.content_margin_left = 8
	sb_a.content_margin_top = 4
	sb_a.content_margin_right = 8
	sb_a.content_margin_bottom = 4

	var half_h: float = minf(135.0, 30.0 + float(options.size()) * 16.0)
	var pnl: PanelContainer = PanelContainer.new()
	pnl.set_anchors_preset(Control.PRESET_CENTER)
	pnl.offset_left = -220
	pnl.offset_top = -half_h
	pnl.offset_right = 220
	pnl.offset_bottom = half_h
	pnl.add_theme_stylebox_override("panel", sb_card)
	ui_layer.add_child(pnl)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	pnl.add_child(vbox)

	var t_lbl: Label = Label.new()
	t_lbl.text = title_txt
	t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.add_theme_font_override("font", FONT_BOLD)
	t_lbl.add_theme_font_size_override("font_size", 8)
	t_lbl.add_theme_color_override("font_color", Color(0.35, 0.16, 0.06, 1.0))
	vbox.add_child(t_lbl)

	var picked: Array[int] = [-1]
	for pair: Array in options:
		var cid: int = int(pair[0])
		var btn: Button = Button.new()
		btn.text = String(pair[1])
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_override("font", FONT_REG)
		btn.add_theme_font_size_override("font_size", 7)
		btn.add_theme_color_override("font_color", Color(0.16, 0.11, 0.08, 1.0))
		btn.add_theme_stylebox_override("normal", sb_n)
		btn.add_theme_stylebox_override("hover", sb_a)
		btn.add_theme_stylebox_override("pressed", sb_a)
		btn.pressed.connect(func() -> void: picked[0] = cid)
		vbox.add_child(btn)

	while picked[0] == -1 and is_inside_tree():
		if Input.is_action_just_pressed("choice_1") and options.size() >= 1:
			picked[0] = int(options[0][0])
		elif Input.is_action_just_pressed("choice_2") and options.size() >= 2:
			picked[0] = int(options[1][0])
		elif Input.is_action_just_pressed("pause"):
			picked[0] = int(options[-1][0])
		await get_tree().process_frame

	if is_instance_valid(ui_layer):
		ui_layer.queue_free()
	GameState.menu_active = false
	return picked[0]
