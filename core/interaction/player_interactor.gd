# PlayerInteractor: detects nearby Interactable areas, highlights only the closest valid one, and triggers it on interact input.
class_name PlayerInteractor
extends Area2D

var _candidates: Array[Interactable] = []
var _current_target: Interactable = null
var _cooldown_frames: int = 0

func _ready() -> void:
	monitoring = true
	monitorable = false
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)

func _physics_process(_delta: float) -> void:
	if GameState.is_input_locked() or GameState.minigame_active:
		_cooldown_frames = 2
		_set_current_target(null)
		return
	if _cooldown_frames > 0:
		_cooldown_frames -= 1
	_update_nearest_target()

func _unhandled_input(event: InputEvent) -> void:
	if _cooldown_frames > 0 or GameState.is_input_locked() or GameState.minigame_active:
		return
	if event.is_action_pressed("interact") and is_instance_valid(_current_target):
		var actor: Node2D = get_parent() as Node2D
		if _current_target.can_interact(actor):
			get_viewport().set_input_as_handled()
			if actor != null and actor.has_method("play_interact_animation"):
				actor.call("play_interact_animation", _current_target.global_position)
			if QuestManager != null:
				QuestManager.notify_control_used("ctrl_interact")
			_current_target.interact(actor)

func get_current_target() -> Interactable:
	return _current_target

func _on_area_entered(area: Area2D) -> void:
	if area is Interactable and not _candidates.has(area):
		_candidates.append(area as Interactable)

func _on_area_exited(area: Area2D) -> void:
	if area is Interactable:
		var inter: Interactable = area as Interactable
		_candidates.erase(inter)
		if _current_target == inter:
			_set_current_target(null)

func _update_nearest_target() -> void:
	var actor: Node2D = get_parent() as Node2D
	var best: Interactable = null
	var best_priority: int = -999999
	var best_dist_sq: float = INF

	var i: int = _candidates.size() - 1
	while i >= 0:
		var cand: Interactable = _candidates[i]
		if not is_instance_valid(cand):
			_candidates.remove_at(i)
			i -= 1
			continue
		if not cand.can_interact(actor):
			i -= 1
			continue
		var dist_sq: float = global_position.distance_squared_to(cand.global_position)
		if cand.interaction_priority > best_priority or (cand.interaction_priority == best_priority and dist_sq < best_dist_sq):
			best = cand
			best_priority = cand.interaction_priority
			best_dist_sq = dist_sq
		i -= 1

	_set_current_target(best)

func _set_current_target(target: Interactable) -> void:
	if _current_target == target:
		return
	if is_instance_valid(_current_target):
		_current_target.set_highlighted(false)
	_current_target = target
	if is_instance_valid(_current_target):
		_current_target.set_highlighted(true)
