# OfficeWorkspaceScene: future epilogue after returning from the past, showing MC hired at the office workspace.
extends Node2D

const FORMAL_SIT_FRAMES: SpriteFrames = preload("res://core/player/protagonist_extra_frames.tres")
const CASUAL_SIT_FRAMES: SpriteFrames = preload("res://core/player/protagonist_casual_extra_frames.tres")

@export var location_name_key: String = "LOC_OFFICE_WORK"

@onready var mc_sit: AnimatedSprite2D = $MCSit
@onready var coworker_1: AnimatedSprite2D = $Coworker1
@onready var coworker_2: AnimatedSprite2D = $Coworker2
@onready var camera: Camera2D = get_node_or_null("Camera2D") as Camera2D
@onready var end_panel: PanelContainer = $EndOverlay/EndPanel
@onready var title_label: Label = $EndOverlay/EndPanel/Margin/VBox/TitleLabel
@onready var desc_label: Label = $EndOverlay/EndPanel/Margin/VBox/DescLabel
@onready var next_stage_btn: Button = get_node_or_null("EndOverlay/EndPanel/Margin/VBox/BtnNextStage") as Button
@onready var replay_btn: Button = $EndOverlay/EndPanel/Margin/VBox/BtnReplay

var _choice_ready: bool = false
var _transitioning: bool = false

func _ready() -> void:
	if end_panel != null:
		end_panel.hide()
	if mc_sit != null:
		mc_sit.sprite_frames = FORMAL_SIT_FRAMES if GameState.get_outfit() == "formal" else CASUAL_SIT_FRAMES
		mc_sit.play("sit")
	if coworker_1 != null:
		coworker_1.play("sit_male")
	if coworker_2 != null:
		coworker_2.play("sit_female")

	if title_label != null:
		title_label.text = GameState.translate_key("UI_PROLOG_COMPLETE_TITLE", "Prolog Selesai — Diterima Kerja!")
	if desc_label != null:
		desc_label.text = GameState.translate_key("UI_PROLOG_COMPLETE_DESC", "Raka berhasil mengubah masa lalunya dan memulai hari pertamanya di kantor.")
	if next_stage_btn != null:
		next_stage_btn.text = GameState.translate_key("UI_BTN_NEXT_STAGE_1", "[1] Lanjut ke Stage 1 — Copet")
		next_stage_btn.pressed.connect(_start_stage_1)
	if replay_btn != null:
		replay_btn.text = GameState.translate_key("UI_BTN_REPLAY_PROLOG", "[2] Mainkan Ulang Prolog")
		replay_btn.pressed.connect(_replay_prolog)

	await Director.fade_in()
	Director.show_location_banner(location_name_key)
	Director.busy = true

	await get_tree().create_timer(0.45).timeout
	if camera != null:
		await Director.focus_camera(camera, Vector2(316.0, 214.0), Vector2(1.62, 1.62), 0.95)

	await DialogueManager.play_and_wait("prolog_ending_future")

	if camera != null:
		await Director.reset_camera(camera, null, 0.85)

	await get_tree().create_timer(0.5).timeout
	Director.busy = false
	await _start_stage_1()

func _unhandled_input(event: InputEvent) -> void:
	if not _choice_ready or _transitioning:
		return
	if event.is_action_pressed("choice_1"):
		get_viewport().set_input_as_handled()
		_start_stage_1()
	elif event.is_action_pressed("choice_2") or event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		_replay_prolog()

func _start_stage_1() -> void:
	if _transitioning:
		return
	_transitioning = true
	if end_panel != null:
		end_panel.hide()
	await Director.play_timeskip_and_change_room(
		"TIMESKIP_2_WEEKS",
		"res://levels/stage_1/street_scene.tscn",
		"SpawnFromOffice",
		func() -> void:
			GameState.start_stage_1(0)
	)

func _replay_prolog() -> void:
	if _transitioning:
		return
	_transitioning = true
	GameState.reset_run_state(true)
	QuestManager.reset_all_quests()
	Director.change_room("res://node_2d.tscn", "")
