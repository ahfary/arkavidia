# CombatSandbox: Level 3 night-alley vertical slice demonstrating patrol AI, vision cones, cover, dash-kill, and rescue objective.
extends Node2D

@export var initial_quest_id: String = "level_3_gang_sempit"
@export var location_name_key: String = "LOC_ALLEY"

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var dash_label: Label = $CombatOverlay/DashPanel/Margin/DashLabel
@onready var fail_panel: PanelContainer = $CombatOverlay/FailPanel
@onready var fail_label: Label = $CombatOverlay/FailPanel/Margin/FailLabel

var _restarting: bool = false
var _level_failed: bool = false

func _ready() -> void:
	fail_panel.hide()
	GameState.unlock_skill("dash")

	await Director.fade_in()
	Director.busy = false
	Director.show_location_banner(location_name_key)

	_connect_enemies()
	if player != null and player.has_signal("died"):
		player.connect("died", _on_player_died)

	if not initial_quest_id.is_empty():
		if QuestManager.get_quest_status(initial_quest_id) == QuestProgress.Status.NOT_STARTED:
			QuestManager.start_quest_by_id(initial_quest_id)

func _process(_delta: float) -> void:
	_update_dash_indicator()

func _unhandled_input(event: InputEvent) -> void:
	if _restarting or DialogueManager.is_dialogue_open():
		return
	if not _level_failed and GameState.is_input_locked():
		return
	if event.is_action_pressed("restart"):
		_restart_level()

func _restart_level() -> void:
	_restarting = true
	get_viewport().set_input_as_handled()
	GameState.reset_run_state(false)
	QuestManager.reset_all_quests()
	Director.change_room(scene_file_path, "")

func _connect_enemies() -> void:
	var enemies_root: Node = get_node_or_null("Enemies")
	if enemies_root == null:
		return
	for child: Node in enemies_root.get_children():
		var enemy: EnemyThug = child as EnemyThug
		if enemy != null:
			enemy.player_caught.connect(_on_enemy_caught_player)

func _on_player_died() -> void:
	_on_enemy_caught_player(null)

func _on_enemy_caught_player(_enemy: EnemyThug) -> void:
	if _level_failed or _restarting:
		return
	_level_failed = true
	GameState.menu_active = true
	fail_label.text = GameState.translate_key("TOAST_CAUGHT_FAIL", "Ketahuan preman! Tekan [F5] untuk mengulang.")
	fail_panel.show()
	if not initial_quest_id.is_empty() and QuestManager.is_quest_active(initial_quest_id):
		QuestManager.fail_quest(initial_quest_id, false)

func _update_dash_indicator() -> void:
	if dash_label == null or player == null:
		return
	var hp_val: int = int(player.call("get_hp")) if player.has_method("get_hp") else 1
	var max_hp_val: int = int(player.get("max_hp")) if player.get("max_hp") != null else 1
	var cd: float = float(player.call("get_dash_cooldown_remaining"))
	if cd <= 0.01:
		dash_label.text = "HP %d/%d | %s" % [hp_val, max_hp_val, GameState.translate_key("UI_DASH_READY", "Dash [R]: Siap")]
		dash_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35, 1.0))
	else:
		var fmt: String = GameState.translate_key("UI_DASH_COOLDOWN", "Dash [R]: %.1f dtk")
		dash_label.text = "HP %d/%d | %s" % [hp_val, max_hp_val, fmt % cd]
		dash_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.82, 1.0))
