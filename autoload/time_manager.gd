# TimeManager autoload: controls scaled world time for non-MC entities and renders the dark blue Slow-Mo screen tint.
extends Node

signal slow_mo_started(scale: float, duration: float)
signal slow_mo_ended()
signal world_time_scale_changed(new_scale: float)

const DEFAULT_TINT_COLOR: Color = Color(0.06, 0.14, 0.36, 0.38)
const TINT_TRANSITION_SEC: float = 0.18

@export var scale_quest_timer_in_slow_mo: bool = true

var world_time_scale: float = 1.0

var _slow_mo_active: bool = false
var _slow_mo_remaining: float = 0.0
var _tint_layer: CanvasLayer = null
var _tint_rect: ColorRect = null
var _tint_tween: Tween = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_tint_overlay()
	GameState.run_state_reset.connect(_on_run_state_reset)

func _process(delta: float) -> void:
	if not _slow_mo_active or GameState.is_input_locked():
		return
	_slow_mo_remaining = maxf(0.0, _slow_mo_remaining - delta)
	if _slow_mo_remaining <= 0.0:
		deactivate_slow_mo()

func activate_slow_mo(
	scale: float = 0.25,
	duration: float = 4.0,
	tint_color: Color = DEFAULT_TINT_COLOR
) -> void:
	_ensure_tint_overlay()
	var clamped_scale: float = clampf(scale, 0.05, 1.0)
	_slow_mo_active = true
	_slow_mo_remaining = maxf(0.05, duration)
	world_time_scale = clamped_scale
	_tween_tint(tint_color)
	world_time_scale_changed.emit(world_time_scale)
	slow_mo_started.emit(world_time_scale, _slow_mo_remaining)

func deactivate_slow_mo() -> void:
	if not _slow_mo_active and is_equal_approx(world_time_scale, 1.0):
		return
	_slow_mo_active = false
	_slow_mo_remaining = 0.0
	world_time_scale = 1.0
	_tween_tint(Color(DEFAULT_TINT_COLOR.r, DEFAULT_TINT_COLOR.g, DEFAULT_TINT_COLOR.b, 0.0))
	world_time_scale_changed.emit(world_time_scale)
	slow_mo_ended.emit()

func is_slow_mo_active() -> bool:
	return _slow_mo_active

func get_slow_mo_remaining() -> float:
	return _slow_mo_remaining

func get_world_delta(delta: float) -> float:
	return delta * world_time_scale

func get_quest_timer_delta(delta: float) -> float:
	if scale_quest_timer_in_slow_mo:
		return delta * world_time_scale
	return delta

func get_tint_rect() -> ColorRect:
	return _tint_rect

func _ensure_tint_overlay() -> void:
	if _tint_layer != null and is_instance_valid(_tint_layer):
		return
	_tint_layer = CanvasLayer.new()
	_tint_layer.name = "SlowMoTintLayer"
	# Render above world sprites (layer 0) and below QuestHUD (20), DialogueBox (50), and Director (100).
	_tint_layer.layer = 10
	add_child(_tint_layer)

	_tint_rect = ColorRect.new()
	_tint_rect.name = "SlowMoTintRect"
	_tint_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint_rect.color = Color(DEFAULT_TINT_COLOR.r, DEFAULT_TINT_COLOR.g, DEFAULT_TINT_COLOR.b, 0.0)
	_tint_rect.visible = false
	_tint_layer.add_child(_tint_rect)

func _tween_tint(target_color: Color) -> void:
	if _tint_rect == null:
		return
	if _tint_tween != null and _tint_tween.is_valid():
		_tint_tween.kill()
	if target_color.a > 0.0:
		_tint_rect.visible = true
	_tint_tween = create_tween()
	_tint_tween.tween_property(_tint_rect, "color", target_color, TINT_TRANSITION_SEC)
	if target_color.a <= 0.0:
		_tint_tween.tween_callback(func() -> void:
			if _tint_rect != null and not _slow_mo_active:
				_tint_rect.visible = false
		)

func _on_run_state_reset() -> void:
	deactivate_slow_mo()
