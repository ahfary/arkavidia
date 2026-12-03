# StreetScene: Stage 1 street connecting Kos, Boss Office, and Park, hosting Step 2 forgotten-CV cutscene and door/portal gates.
extends StageArea

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var player_anim: AnimatedSprite2D = $CharacterBody2D/AnimatedSprite2D
@onready var camera: Camera2D = get_node_or_null("CharacterBody2D/Camera2D") as Camera2D
@onready var quest_hud: CanvasLayer = get_node_or_null("QuestHUD") as CanvasLayer
@onready var night_modulate: CanvasModulate = get_node_or_null("NightModulate") as CanvasModulate
@onready var passing_npcs: Node2D = get_node_or_null("PassingNPCs") as Node2D
@onready var pintu_kos: RoomExitDoor = $PintuMasukKos
@onready var pintu_kantor: RoomExitDoor = get_node_or_null("PintuKantor") as RoomExitDoor
@onready var pintu_minimarket: RoomExitDoor = get_node_or_null("PintuMinimarket") as RoomExitDoor
@onready var park_portal: EdgePortal = $ParkPortal
@onready var s1_end_panel: PanelContainer = get_node_or_null("Stage1EndOverlay/EndPanel") as PanelContainer
@onready var s1_title_label: Label = get_node_or_null("Stage1EndOverlay/EndPanel/Margin/VBox/TitleLabel") as Label
@onready var s1_desc_label: Label = get_node_or_null("Stage1EndOverlay/EndPanel/Margin/VBox/DescLabel") as Label
@onready var s1_replay_btn: Button = get_node_or_null("Stage1EndOverlay/EndPanel/Margin/VBox/BtnReplayStage1") as Button
@onready var s1_stage2_btn: Button = get_node_or_null("Stage1EndOverlay/EndPanel/Margin/VBox/BtnStage2Preview") as Button
@onready var s1_prolog_btn: Button = get_node_or_null("Stage1EndOverlay/EndPanel/Margin/VBox/BtnBackProlog") as Button

var _blocking_portal_dialogue: bool = false
var _stage1_ending_running: bool = false
var _stage1_end_ready: bool = false
var _transitioning: bool = false

func _ready() -> void:
	if s1_end_panel != null:
		s1_end_panel.hide()
	_configure_stage1_end_panel()
	_configure_doors_and_portals()

	var is_stage1: bool = GameState.is_stage_1_active()
	var s1_phase: int = GameState.get_stage_1_phase() if is_stage1 else 0
	if is_stage1 and s1_phase == 6:
		if night_modulate != null:
			night_modulate.color = Color(0.36, 0.42, 0.66, 1.0)
		if passing_npcs != null:
			passing_npcs.hide()
			passing_npcs.process_mode = Node.PROCESS_MODE_DISABLED

	await super._ready()

	# Step 2 cutscene: plays on first exit to the street after grabbing the key in Prolog.
	if (
		not is_stage1
		and QuestManager.is_quest_completed("level_1_persiapan")
		and not bool(GameState.get_flag("street_cutscene_done", false))
	):
		await _play_street_forgot_cv_cutscene()

	_refresh_door_markers()

func _unhandled_input(event: InputEvent) -> void:
	if _stage1_end_ready and not _transitioning:
		if event.is_action_pressed("choice_1"):
			get_viewport().set_input_as_handled()
			_replay_stage_1()
			return
		if event.is_action_pressed("choice_2"):
			get_viewport().set_input_as_handled()
			_launch_stage_2_preview()
			return
		if event.is_action_pressed("choice_3"):
			get_viewport().set_input_as_handled()
			_replay_from_prolog()
			return
	super._unhandled_input(event)

func _configure_doors_and_portals() -> void:
	if pintu_kos != null:
		pintu_kos.custom_gate = _evaluate_kos_entrance_gate
		pintu_kos.custom_marker_check = _should_highlight_kos_entrance

	if pintu_kantor != null:
		pintu_kantor.custom_gate = _evaluate_office_door_gate
		pintu_kantor.custom_marker_check = _should_highlight_office_door

	if pintu_minimarket != null:
		pintu_minimarket.custom_gate = _evaluate_minimarket_gate
		pintu_minimarket.custom_marker_check = _should_highlight_minimarket
		if not pintu_minimarket.interacted.is_connected(_on_minimarket_interacted):
			pintu_minimarket.interacted.connect(_on_minimarket_interacted)

	if park_portal != null:
		park_portal.block_handler = _should_block_park_portal

func _play_street_forgot_cv_cutscene() -> void:
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false
	if player != null:
		player.call("set_cutscene_animation", &"walk", false)
		var mid_pos: Vector2 = Vector2(maxf(player.global_position.x, 360.0), player.global_position.y)
		var walk_tw: Tween = create_tween()
		walk_tw.tween_property(player, "global_position", mid_pos, 2.15).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(mid_pos.x + 20.0, 224.0), Vector2(1.28, 1.28), 2.15)
		await walk_tw.finished

		player.call("set_cutscene_animation", &"run", false)
		var far_pos: Vector2 = Vector2(maxf(player.global_position.x, 780.0), player.global_position.y)
		var run_tw: Tween = create_tween()
		run_tw.tween_property(player, "global_position", far_pos, 2.05).set_trans(Tween.TRANS_LINEAR)
		if camera != null:
			Director.start_camera_tween(camera, Vector2(far_pos.x + 24.0, 224.0), Vector2(1.48, 1.48), 2.05)
		await run_tw.finished

		player.call("clear_cutscene_animation")
		await get_tree().create_timer(0.15).timeout
		if camera != null:
			await Director.focus_camera(camera, Vector2(player.global_position.x, 232.0), Vector2(1.76, 1.76), 0.55)

	await _play_dialogue("prolog_street_forgot_cv")
	if player_anim != null:
		player_anim.flip_h = true
	if camera != null:
		await Director.reset_camera(camera, player, 0.7)
	if quest_hud != null:
		quest_hud.visible = true

	GameState.set_flag("street_cutscene_done", true)
	if QuestManager.get_quest_status("prolog_2_kembali_kos") == QuestProgress.Status.NOT_STARTED:
		QuestManager.start_quest_by_id("prolog_2_kembali_kos")

	Director.busy = false
	_refresh_door_markers()

func _evaluate_kos_entrance_gate() -> Dictionary:
	if GameState.is_stage_1_active():
		var phase: int = GameState.get_stage_1_phase()
		if phase == 1:
			return {"allowed": true, "dialogue_id": "", "notify_id": "kos_stage1"}
		if phase == 6:
			return {"allowed": false, "dialogue_id": "stage1_street_night_shop", "notify_id": ""}
		return {"allowed": true, "dialogue_id": "", "notify_id": "masuk_kos"}
	if QuestManager.is_quest_active("prolog_4_ke_kantor") or QuestManager.is_quest_active("prolog_9_kantor_past"):
		return {"allowed": false, "dialogue_id": "prolog_street_need_office_block", "notify_id": ""}
	if QuestManager.is_quest_active("prolog_5_ke_taman"):
		return {"allowed": false, "dialogue_id": "prolog_street_go_park", "notify_id": ""}
	return {"allowed": true, "dialogue_id": "", "notify_id": "masuk_kos"}

func _should_highlight_kos_entrance() -> bool:
	if GameState.is_stage_1_active():
		return QuestManager.is_quest_active("stage1_1_pulang_kos")
	return (
		QuestManager.is_quest_active("prolog_2_kembali_kos")
		or QuestManager.is_quest_active("prolog_6_pulang_kos")
	)

func _evaluate_office_door_gate() -> Dictionary:
	if GameState.is_stage_1_active():
		var dlg: String = "stage1_street_night_shop" if GameState.get_stage_1_phase() == 6 else "stage1_street_need_kos"
		return {"allowed": false, "dialogue_id": dlg, "notify_id": ""}
	if QuestManager.is_quest_active("prolog_4_ke_kantor") or QuestManager.is_quest_active("prolog_9_kantor_past"):
		return {"allowed": true, "dialogue_id": "", "notify_id": "pintu_kantor"}
	if bool(GameState.get_flag("office_rejected_done", false)) and not bool(GameState.get_flag("in_past", false)):
		return {"allowed": false, "dialogue_id": "prolog_street_go_park", "notify_id": ""}
	if not GameState.has_item("berkas_lamaran", 1):
		return {"allowed": false, "dialogue_id": "prolog_street_need_cv_block", "notify_id": ""}
	return {"allowed": true, "dialogue_id": "", "notify_id": "pintu_kantor"}

func _should_highlight_office_door() -> bool:
	if GameState.is_stage_1_active():
		return false
	return (
		QuestManager.is_quest_active("prolog_4_ke_kantor")
		or QuestManager.is_quest_active("prolog_9_kantor_past")
	)

func _evaluate_minimarket_gate() -> Dictionary:
	if GameState.is_stage_1_active() and GameState.get_stage_1_phase() == 6:
		return {"allowed": false, "dialogue_id": "", "notify_id": ""}
	return {"allowed": false, "dialogue_id": "stage1_street_shop_later", "notify_id": ""}

func _should_highlight_minimarket() -> bool:
	return GameState.is_stage_1_active() and QuestManager.is_target_objective_active(
		QuestObjective.ObjectiveType.INTERACT_OBJECT,
		"minimarket"
	)

func _on_minimarket_interacted(_actor: Node2D) -> void:
	if _stage1_ending_running or _stage1_end_ready:
		return
	if GameState.is_stage_1_active() and GameState.get_stage_1_phase() == 6 and not bool(GameState.get_flag("stage1_minimarket_done", false)):
		_play_stage1_minimarket_ending()

func _play_stage1_minimarket_ending() -> void:
	_stage1_ending_running = true
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false
	if camera != null and player != null:
		await Director.focus_camera(camera, Vector2(684.0, 224.0), Vector2(1.65, 1.65), 0.75)

	GameState.set_flag("stage1_minimarket_done", true)
	if not GameState.has_item("makanan_hangat", 1):
		GameState.add_item("makanan_hangat", 1)
	QuestManager.notify_object_interacted("minimarket")
	_refresh_door_markers()

	await _play_dialogue("stage1_minimarket_ending")

	if camera != null and player != null:
		await Director.reset_camera(camera, player, 0.75)
	if quest_hud != null:
		quest_hud.visible = true

	Director.busy = false
	_stage1_ending_running = false
	_stage1_end_ready = true
	if s1_end_panel != null:
		s1_end_panel.show()

func _should_block_park_portal(body: Node2D) -> bool:
	if GameState.is_stage_1_active():
		if not _blocking_portal_dialogue:
			_blocking_portal_dialogue = true
			var dlg_s1: String = "stage1_street_night_shop" if GameState.get_stage_1_phase() == 6 else "stage1_street_need_kos"
			_show_block_and_nudge(body, dlg_s1)
		return true

	var rejected: bool = bool(GameState.get_flag("office_rejected_done", false))
	var in_past: bool = bool(GameState.get_flag("in_past", false))
	if rejected and not in_past:
		return false

	if not _blocking_portal_dialogue:
		_blocking_portal_dialogue = true
		var dlg: String = "prolog_street_need_cv_block" if not GameState.has_item("berkas_lamaran", 1) else "prolog_street_need_office_block"
		_show_block_and_nudge(body, dlg)
	return true

func _show_block_and_nudge(body: Node2D, dialogue_id: String) -> void:
	await _play_dialogue(dialogue_id)
	if is_instance_valid(body):
		body.global_position.x = minf(body.global_position.x, 1848.0)
	_blocking_portal_dialogue = false

func _refresh_door_markers() -> void:
	if pintu_kos != null:
		pintu_kos.refresh_door_marker()
	if pintu_kantor != null:
		pintu_kantor.refresh_door_marker()
	if pintu_minimarket != null:
		pintu_minimarket.refresh_door_marker()

func _configure_stage1_end_panel() -> void:
	if s1_title_label != null:
		s1_title_label.text = GameState.translate_key("UI_STAGE1_COMPLETE_TITLE", "Stage 1 Selesai — Copet Tertangkap!")
	if s1_desc_label != null:
		s1_desc_label.text = GameState.translate_key("UI_STAGE1_COMPLETE_DESC", "Raka menyelamatkan uang gajinya sekaligus membantu korban copet, dan membuka skill Lari [Shift].")
	if s1_replay_btn != null:
		s1_replay_btn.text = GameState.translate_key("UI_BTN_REPLAY_STAGE1", "[1] Mainkan Ulang Stage 1")
		if not s1_replay_btn.pressed.is_connected(_replay_stage_1):
			s1_replay_btn.pressed.connect(_replay_stage_1)
	if s1_stage2_btn != null:
		s1_stage2_btn.text = GameState.translate_key("UI_BTN_STAGE2_PREVIEW", "[2] Preview Stage 2: Gang Sempit")
		if not s1_stage2_btn.pressed.is_connected(_launch_stage_2_preview):
			s1_stage2_btn.pressed.connect(_launch_stage_2_preview)
	if s1_prolog_btn != null:
		s1_prolog_btn.text = GameState.translate_key("UI_BTN_BACK_PROLOG", "[3] Mainkan Ulang dari Prolog")
		if not s1_prolog_btn.pressed.is_connected(_replay_from_prolog):
			s1_prolog_btn.pressed.connect(_replay_from_prolog)

func _replay_stage_1() -> void:
	if _transitioning:
		return
	_transitioning = true
	if s1_end_panel != null:
		s1_end_panel.hide()
	GameState.start_stage_1(1)
	Director.change_room("res://levels/stage_1/park_scene.tscn", "BenchSpot")

func _launch_stage_2_preview() -> void:
	if _transitioning:
		return
	_transitioning = true
	if s1_end_panel != null:
		s1_end_panel.hide()
	GameState.reset_run_state(false)
	QuestManager.reset_all_quests()
	Director.change_room("res://levels/stage_2/combat_sandbox.tscn", "")

func _replay_from_prolog() -> void:
	if _transitioning:
		return
	_transitioning = true
	if s1_end_panel != null:
		s1_end_panel.hide()
	GameState.reset_run_state(true)
	QuestManager.reset_all_quests()
	Director.change_room("res://node_2d.tscn", "")

func _play_dialogue(dialogue_id: String) -> void:
	if dialogue_id.is_empty() or not DialogueManager.has_dialogue(dialogue_id):
		return
	if DialogueManager.start_dialogue(dialogue_id):
		while DialogueManager.is_dialogue_open():
			await DialogueManager.dialogue_finished
