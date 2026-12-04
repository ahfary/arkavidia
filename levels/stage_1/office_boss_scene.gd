# OfficeBossScene: plays Step 4 late-rejection cutscene and the Ending accepted cutscene using bg_office_boss and npc_boss_idle_spritesheet.
extends Node2D

const CASUAL_WALK_FRAMES: SpriteFrames = preload("res://core/player/player_sprite_frames.tres")
const FORMAL_WALK_FRAMES: SpriteFrames = preload("res://core/player/protagonist_interview_frames.tres")
const CASUAL_SIT_FRAMES: SpriteFrames = preload("res://core/player/protagonist_casual_extra_frames.tres")
const FORMAL_SIT_FRAMES: SpriteFrames = preload("res://core/player/protagonist_extra_frames.tres")

@export var location_name_key: String = "LOC_OFFICE"

@onready var mc_walk: AnimatedSprite2D = $MCActor/WalkSprite
@onready var mc_sit: AnimatedSprite2D = $MCActor/SitSprite
@onready var mc_actor: Node2D = $MCActor
@onready var boss_sprite: AnimatedSprite2D = $BossSprite
@onready var desk_cv: Sprite2D = $DeskCV
@onready var hand_glow_light: Polygon2D = $MCActor/HandGlowLight
@onready var spawn_door: Marker2D = $SpawnDoor
@onready var chair_spot: Marker2D = $ChairSpot
@onready var camera: Camera2D = get_node_or_null("Camera2D") as Camera2D
@onready var quest_hud: CanvasLayer = get_node_or_null("QuestHUD") as CanvasLayer

func _ready() -> void:
	y_sort_enabled = true
	_sync_mc_outfit()
	if boss_sprite != null:
		boss_sprite.play("idle_sit")
	if desk_cv != null:
		desk_cv.visible = bool(GameState.get_flag("in_past", false))

	await Director.fade_in()
	Director.show_location_banner(location_name_key)

	if bool(GameState.get_flag("in_past", false)):
		await _play_accepted_ending_cutscene()
	else:
		await _play_rejected_cutscene()

func _play_rejected_cutscene() -> void:
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false
	if camera != null:
		Director.start_camera_tween(camera, Vector2(260.0, 214.0), Vector2(1.38, 1.38), 0.85)
	await _walk_mc_to_chair(true)

	if camera != null:
		await Director.focus_camera(camera, Vector2(356.0, 216.0), Vector2(1.52, 1.52), 0.55)

	await DialogueManager.play_and_wait("prolog_office_rejected")

	if camera != null:
		await Director.focus_camera(camera, Vector2(242.0, 226.0), Vector2(1.76, 1.76), 0.45)
		await get_tree().create_timer(0.25).timeout
		Director.start_camera_tween(camera, Vector2(180.0, 195.0), Vector2(1.18, 1.18), 1.15)
	await _walk_mc_to_door()
	await DialogueManager.play_and_wait("prolog_office_rejected_after")
	GameState.set_flag("office_rejected_done", true)
	QuestManager.start_quest_if_not_started("prolog_5_ke_taman")

	Director.busy = false
	Director.change_room("res://levels/stage_1/street_scene.tscn", "SpawnFromOffice")

func _play_accepted_ending_cutscene() -> void:
	Director.busy = true
	if quest_hud != null:
		quest_hud.visible = false
	if camera != null:
		Director.start_camera_tween(camera, Vector2(260.0, 214.0), Vector2(1.38, 1.38), 1.3)
	await _walk_mc_to_chair(false)

	if camera != null:
		await Director.focus_camera(camera, Vector2(356.0, 216.0), Vector2(1.52, 1.52), 0.55)

	await DialogueManager.play_and_wait("prolog_office_accepted")
	GameState.set_flag("ending_accepted_done", true)
	if QuestManager.is_quest_active("prolog_9_kantor_past"):
		QuestManager.notify_object_interacted("pintu_kantor")

	# Returning to the future triggers automatically once the interview succeeds—no second snap needed.
	DialogueManager.close_dialogue()
	if camera != null:
		Director.start_camera_tween(camera, Vector2(246.0, 224.0), Vector2(1.75, 1.75), 0.75, Tween.TRANS_SINE, Tween.EASE_IN)
	await get_tree().create_timer(0.45).timeout

	Director.busy = false
	await Director.change_room_time_travel(
		"res://levels/stage_1/office_workspace_scene.tscn",
		"",
		false,
		func() -> void:
			GameState.set_flag("in_past", false)
			GameState.set_flag("returned_to_future", true)
	)

func _walk_mc_to_chair(hurrying: bool = false) -> void:
	mc_sit.hide()
	mc_walk.flip_h = false
	mc_walk.show()
	mc_walk.play("run" if hurrying else "walk")
	mc_actor.global_position = spawn_door.global_position
	var walk_target: Vector2 = Vector2(chair_spot.global_position.x - 22.0, spawn_door.global_position.y)
	var dur: float = 0.85 if hurrying else 1.3
	var tw: Tween = create_tween()
	tw.tween_property(mc_actor, "global_position", walk_target, dur).set_trans(Tween.TRANS_LINEAR)
	await tw.finished
	mc_walk.hide()
	mc_actor.global_position = chair_spot.global_position
	mc_sit.flip_h = false
	mc_sit.play("sit")
	mc_sit.show()
	await get_tree().create_timer(0.25).timeout

func _walk_mc_to_door() -> void:
	mc_sit.hide()
	mc_actor.global_position = Vector2(chair_spot.global_position.x - 22.0, spawn_door.global_position.y)
	mc_walk.flip_h = true
	mc_walk.play("walk")
	mc_walk.show()
	var tw: Tween = create_tween()
	tw.tween_property(mc_actor, "global_position", spawn_door.global_position, 1.15).set_trans(Tween.TRANS_LINEAR)
	await tw.finished
	mc_walk.play("idle")

func _sync_mc_outfit() -> void:
	var is_formal: bool = GameState.get_outfit() == "formal"
	if mc_walk != null:
		mc_walk.sprite_frames = FORMAL_WALK_FRAMES if is_formal else CASUAL_WALK_FRAMES
	if mc_sit != null:
		mc_sit.sprite_frames = FORMAL_SIT_FRAMES if is_formal else CASUAL_SIT_FRAMES
