# PassingNPC: ambient pedestrian reusing MC's sprite that patrols a path and slows down with world_time_scale.
class_name PassingNPC
extends Node2D

@export var walk_speed: float = 50.0
@export var patrol_offset: Vector2 = Vector2(280.0, 0.0)
@export var pause_duration: float = 0.0
@export_range(0.0, 1.0, 0.05) var start_progress: float = 0.0
@export var sprite_modulate: Color = Color.WHITE

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var _start_pos: Vector2 = Vector2.ZERO
var _end_pos: Vector2 = Vector2.ZERO
var _going_to_end: bool = true
var _pause_timer: float = 0.0

func _ready() -> void:
	_start_pos = position
	_end_pos = position + patrol_offset
	if start_progress > 0.0:
		position = _start_pos.lerp(_end_pos, clampf(start_progress, 0.0, 1.0))
	_going_to_end = start_progress < 1.0
	if anim != null:
		anim.modulate = sprite_modulate
		var initial_dir: Vector2 = (_end_pos - _start_pos) if _going_to_end else (_start_pos - _end_pos)
		if absf(initial_dir.x) > 0.01:
			anim.flip_h = initial_dir.x < 0.0
		anim.play("walk" if patrol_offset != Vector2.ZERO else "idle")

func _process(delta: float) -> void:
	if anim == null:
		return
	if GameState.is_input_locked():
		anim.speed_scale = 0.0
		return

	var world_scale: float = TimeManager.world_time_scale
	var world_delta: float = delta * world_scale
	anim.speed_scale = world_scale

	if patrol_offset == Vector2.ZERO:
		_play_anim(&"idle")
		return

	if _pause_timer > 0.0:
		_pause_timer = maxf(0.0, _pause_timer - world_delta)
		_play_anim(&"idle")
		return

	var target: Vector2 = _end_pos if _going_to_end else _start_pos
	var to_target: Vector2 = target - position
	var step: float = walk_speed * world_delta

	if to_target.length() <= maxf(1.5, step):
		position = target
		_going_to_end = not _going_to_end
		_pause_timer = pause_duration
		if pause_duration > 0.0:
			_play_anim(&"idle")
		return

	var dir: Vector2 = to_target.normalized()
	position += dir * step
	if absf(dir.x) > 0.01:
		anim.flip_h = dir.x < 0.0
	_play_anim(&"walk")

func is_moving_forward() -> bool:
	return _going_to_end

func _play_anim(anim_name: StringName) -> void:
	if anim != null and (anim.animation != anim_name or not anim.is_playing()):
		anim.play(anim_name)
