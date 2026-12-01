# QuestZone: trigger area that notifies QuestManager when the player reaches a target location.
class_name QuestZone
extends Area2D

signal zone_reached(zone_id: String)

@export var zone_id: String = ""
@export var one_shot: bool = true

var _triggered: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if _triggered and one_shot:
		return
	if not body.is_in_group("player"):
		return
	_triggered = true
	if not zone_id.is_empty():
		QuestManager.notify_location_reached(zone_id)
	zone_reached.emit(zone_id)
	if one_shot:
		set_deferred("monitoring", false)
