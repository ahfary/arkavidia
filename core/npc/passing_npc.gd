# PassingNPC: ambient pedestrian supporting multiple civilian and commuter sprite variants with world_time_scale speed.
class_name PassingNPC
extends Node2D

const TEX_CIVILIANS_3ROW: Texture2D = preload("res://assets/sprites/characters/npc_street_pedestrians.png")
const TEX_BEIGE_SHIRT: Texture2D = preload("res://assets/sprites/characters/npc_thug_1.png")
const TEX_SUNGLASSES_RED: Texture2D = preload("res://assets/sprites/characters/npc_thug_3.png")
const TEX_HRD: Texture2D = preload("res://assets/sprites/characters/npc_hrd.png")
const TEX_WORKERS_IDLE: Texture2D = preload("res://assets/sprites/characters/npc_workers_idle.png")

static var _variant_cache: Dictionary = {}

@export var walk_speed: float = 50.0
@export var patrol_offset: Vector2 = Vector2(280.0, 0.0)
@export var pause_duration: float = 0.0
@export_range(0.0, 1.0, 0.05) var start_progress: float = 0.0
@export var sprite_modulate: Color = Color.WHITE
@export_range(-1, 6, 1) var npc_variant: int = -1
@export var default_flip_h: bool = false

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var _start_pos: Vector2 = Vector2.ZERO
var _end_pos: Vector2 = Vector2.ZERO
var _going_to_end: bool = true
var _pause_timer: float = 0.0

static func get_variant_frames(variant_id: int) -> SpriteFrames:
	if _variant_cache.has(variant_id):
		return _variant_cache[variant_id] as SpriteFrames
	var sf: SpriteFrames = SpriteFrames.new()
	sf.remove_animation(&"default")
	match variant_id:
		0, 1, 2:
			var row_y: int = variant_id * 64
			_add_strip_anim(sf, &"idle", TEX_CIVILIANS_3ROW, row_y, [0, 3], 3.0)
			_add_strip_anim(sf, &"walk", TEX_CIVILIANS_3ROW, row_y, [0, 1, 2, 3, 4, 5], 8.0)
		3:
			_add_strip_anim(sf, &"idle", TEX_BEIGE_SHIRT, 0, [0, 1, 2, 3, 4, 5], 4.0)
			_add_strip_anim(sf, &"walk", TEX_BEIGE_SHIRT, 64, [0, 1, 2, 3, 4, 5], 8.0)
		4:
			_add_strip_anim(sf, &"idle", TEX_SUNGLASSES_RED, 0, [0, 1, 2, 3, 4, 5], 4.0)
			_add_strip_anim(sf, &"walk", TEX_SUNGLASSES_RED, 64, [0, 1, 2, 3, 4, 5], 8.0)
		5:
			_add_strip_anim(sf, &"idle", TEX_HRD, 0, [0, 1, 2, 3, 4, 5], 4.0)
			_add_strip_anim(sf, &"walk", TEX_HRD, 0, [0, 1, 2, 3, 4, 5], 4.0)
		6:
			_add_strip_anim(sf, &"idle", TEX_WORKERS_IDLE, 64, [0, 1, 2, 3, 4, 5], 4.0)
			_add_strip_anim(sf, &"walk", TEX_WORKERS_IDLE, 64, [0, 1, 2, 3, 4, 5], 4.0)
		_:
			return null
	_variant_cache[variant_id] = sf
	return sf

static func _add_strip_anim(sf: SpriteFrames, anim_name: StringName, tex: Texture2D, row_y: int, cols: Array[int], speed_fps: float) -> void:
	sf.add_animation(anim_name)
	sf.set_animation_loop(anim_name, true)
	sf.set_animation_speed(anim_name, speed_fps)
	for col: int in cols:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(col * 64, row_y, 64, 64)
		sf.add_frame(anim_name, at)

func apply_variant(variant_id: int) -> void:
	var sf: SpriteFrames = get_variant_frames(variant_id)
	if sf != null and anim != null:
		anim.sprite_frames = sf

func _ready() -> void:
	_start_pos = position
	_end_pos = position + patrol_offset
	if start_progress > 0.0:
		position = _start_pos.lerp(_end_pos, clampf(start_progress, 0.0, 1.0))
	_going_to_end = start_progress < 1.0
	if anim != null:
		if npc_variant >= 0:
			apply_variant(npc_variant)
		anim.modulate = sprite_modulate
		if patrol_offset != Vector2.ZERO:
			var initial_dir: Vector2 = (_end_pos - _start_pos) if _going_to_end else (_start_pos - _end_pos)
			if absf(initial_dir.x) > 0.01:
				anim.flip_h = initial_dir.x < 0.0
			anim.play("walk")
		else:
			anim.flip_h = default_flip_h
			anim.play("idle")

func _process(delta: float) -> void:
	if anim == null:
		return
	if GameState.menu_active:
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
