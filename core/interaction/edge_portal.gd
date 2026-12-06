# EdgePortal: Area2D boundary trigger that teleports the player to another scene and spawn marker when touched.
class_name EdgePortal
extends Area2D

signal portal_triggered(target_scene_path: String, target_spawn_name: String)

@export_file("*.tscn") var target_scene_path: String = ""
@export var target_spawn_name: String = ""
@export var activation_delay: float = 0.25

var block_handler: Callable = Callable()

var _elapsed: float = 0.0
var _triggered: bool = false

func _ready() -> void:
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _process(delta: float) -> void:
	if _elapsed < activation_delay:
		_elapsed += delta

func _on_body_entered(body: Node2D) -> void:
	if _triggered or _elapsed < activation_delay:
		return
	if Director.busy or GameState.is_input_locked():
		return
	if not body.is_in_group("player"):
		return
	if block_handler.is_valid() and bool(block_handler.call(body)):
		return
	if target_scene_path.is_empty():
		return
	_triggered = true
	portal_triggered.emit(target_scene_path, target_spawn_name)
	Director.change_room(target_scene_path, target_spawn_name)

func _on_body_exited(body: Node2D) -> void:
	if body != null and body.is_in_group("player"):
		_triggered = false
