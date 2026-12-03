# PlayerController: 8-direction movement, 1-HP health, Space instakill attack, and Dash dodge with yellow speed trail.
extends CharacterBody2D

signal dash_started(direction: Vector2)
signal dash_finished()
signal attack_started(direction: Vector2)
signal enemy_attacked(enemy: Node2D)
signal health_changed(new_hp: int, max_hp: int)
signal died()

@export var max_hp: int = 1
@export var walk_speed: float = 120.0
@export var run_speed: float = 220.0
@export_group("Attack")
@export var attack_range: float = 28.0
@export var attack_radius: float = 22.0
@export var attack_cooldown: float = 0.32
@export var attack_slash_color: Color = Color(1.0, 0.94, 0.45, 0.9)
@export_group("Dash Skill")
@export var dash_speed: float = 520.0
@export var dash_duration: float = 0.80
@export var dash_cooldown: float = 2.0
@export var dash_hit_radius: float = 24.0
@export var dash_hit_forward_offset: float = 8.0
@export var require_dash_skill: bool = true
@export var dash_skill_id: String = "dash"
@export var dash_trail_color: Color = Color(1.0, 0.9, 0.25, 0.78)
@export var dash_trail_interval: float = 0.03

@onready var anim: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D

const CASUAL_OUTFIT_FRAMES: SpriteFrames = preload("res://core/player/player_sprite_frames.tres")
const FORMAL_OUTFIT_FRAMES: SpriteFrames = preload("res://core/player/protagonist_interview_frames.tres")

var _hp: int = 1
var _last_facing_direction: Vector2 = Vector2.RIGHT
var _is_dashing: bool = false
var _dash_direction: Vector2 = Vector2.RIGHT
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _active_dash_cooldown: float = 2.0
var _dash_hit_ids: Array[int] = []
var _attack_cooldown_timer: float = 0.0
var _trail_timer: float = 0.0
var _is_interacting: bool = false
var _interact_timer: float = 0.0
var _cutscene_anim_override: StringName = &""

func _ready() -> void:
	_hp = max_hp
	if anim != null and not anim.animation_finished.is_connected(_on_animation_finished):
		anim.animation_finished.connect(_on_animation_finished)
	if GameState != null:
		if not GameState.run_state_reset.is_connected(_on_run_state_reset):
			GameState.run_state_reset.connect(_on_run_state_reset)
		if not GameState.outfit_changed.is_connected(_on_outfit_changed):
			GameState.outfit_changed.connect(_on_outfit_changed)
		_apply_outfit_frames(GameState.get_outfit())

func _physics_process(delta: float) -> void:
	if _hp <= 0 or GameState.is_input_locked():
		if _is_dashing:
			_end_dash()
		velocity = Vector2.ZERO
		if _hp > 0 and _is_interacting:
			_interact_timer -= delta
			if _interact_timer <= 0.0:
				_is_interacting = false
		if anim != null:
			if _hp > 0 and not _cutscene_anim_override.is_empty():
				if anim.animation != _cutscene_anim_override or not anim.is_playing():
					anim.play(_cutscene_anim_override)
				return
			if _hp > 0 and _is_interacting and anim.animation == &"interact" and anim.is_playing():
				return
			anim.play("idle")
		return

	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)

	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction == Vector2.ZERO:
		direction = Input.get_vector("left", "right", "up", "down")
	if direction != Vector2.ZERO:
		_last_facing_direction = direction.normalized()

	if Input.is_action_just_pressed("attack") and can_attack():
		_cancel_interact()
		var atk_dir: Vector2 = direction if direction != Vector2.ZERO else _last_facing_direction
		start_attack(atk_dir)

	if not _is_dashing and Input.is_action_just_pressed("skill_1") and can_dash():
		_cancel_interact()
		var dash_dir: Vector2 = direction if direction != Vector2.ZERO else _last_facing_direction
		start_dash(dash_dir)

	if _is_dashing:
		_process_dash(delta)
		return

	if _is_interacting:
		_interact_timer -= delta
		velocity = Vector2.ZERO
		if _interact_timer <= 0.0 or (anim != null and anim.animation != &"interact"):
			_is_interacting = false
		else:
			return

	var running: bool = can_run() and Input.is_action_pressed("run")
	var speed: float = run_speed if running else walk_speed
	velocity = direction * speed
	move_and_slide()
	_update_animation(direction, running)

func can_run() -> bool:
	return GameState != null and GameState.can_run()

func can_attack() -> bool:
	if _hp <= 0 or _attack_cooldown_timer > 0.0:
		return false
	if GameState != null and (GameState.is_dev_mode() or GameState.has_skill("dash") or bool(GameState.get_flag("combat_enabled", false))):
		return true
	return false

func set_cutscene_animation(anim_name: StringName, flip_horizontal: bool = false) -> void:
	_cutscene_anim_override = anim_name
	if anim != null:
		anim.flip_h = flip_horizontal
		if not anim_name.is_empty():
			anim.play(anim_name)

func clear_cutscene_animation() -> void:
	_cutscene_anim_override = &""
	if anim != null:
		anim.play("idle")

func can_dash() -> bool:
	if _hp <= 0 or _is_dashing or get_dash_cooldown_remaining() > 0.0:
		return false
	if require_dash_skill:
		if SkillManager != null:
			return SkillManager.is_skill_unlocked(dash_skill_id)
		return GameState.has_skill(dash_skill_id)
	return true

func get_hp() -> int:
	return _hp

func is_alive() -> bool:
	return _hp > 0

func take_damage(amount: int = 1, _source: Node2D = null) -> bool:
	if _hp <= 0 or amount <= 0:
		return false
	# Active dash acts as a dodge with invulnerability frames.
	if _is_dashing:
		return false
	_hp = maxi(0, _hp - amount)
	health_changed.emit(_hp, max_hp)
	if _hp <= 0:
		if _is_dashing:
			_end_dash()
		velocity = Vector2.ZERO
		if anim != null:
			anim.modulate = Color(1.0, 0.35, 0.35, 0.85)
			anim.play("idle")
		died.emit()
	return true

func reset_health() -> void:
	_hp = max_hp
	if anim != null:
		anim.modulate = Color.WHITE
	health_changed.emit(_hp, max_hp)

func is_dashing() -> bool:
	return _is_dashing

func is_interacting() -> bool:
	return _is_interacting

func play_interact_animation(target_world_pos: Vector2 = Vector2.INF) -> void:
	if _hp <= 0 or _is_dashing or anim == null or anim.sprite_frames == null:
		return
	if not anim.sprite_frames.has_animation(&"interact"):
		return
	if target_world_pos.is_finite():
		var dx: float = target_world_pos.x - global_position.x
		if absf(dx) > 2.0:
			anim.flip_h = dx < 0.0
	_is_interacting = true
	_interact_timer = 0.45
	velocity = Vector2.ZERO
	anim.frame = 0
	anim.play(&"interact")

func get_dash_cooldown_remaining() -> float:
	if SkillManager != null and SkillManager.get_skill_data(dash_skill_id) != null:
		return SkillManager.get_cooldown_remaining(dash_skill_id)
	return _dash_cooldown_timer

func get_facing_direction() -> Vector2:
	return _last_facing_direction

func start_attack(direction: Vector2 = Vector2.ZERO) -> bool:
	if not can_attack():
		return false
	var atk_dir: Vector2 = (direction if direction != Vector2.ZERO else _last_facing_direction).normalized()
	_last_facing_direction = atk_dir
	_attack_cooldown_timer = attack_cooldown

	if anim != null and atk_dir.x != 0.0:
		anim.flip_h = atk_dir.x < 0.0

	_spawn_slash_effect(atk_dir)
	_hit_enemies_in_attack_area(atk_dir)
	attack_started.emit(atk_dir)
	return true

func start_dash(direction: Vector2 = Vector2.ZERO) -> bool:
	if not can_dash():
		return false
	var chosen: Vector2 = direction if direction != Vector2.ZERO else _last_facing_direction
	_dash_direction = chosen.normalized()
	_last_facing_direction = _dash_direction
	_is_dashing = true

	var active_dur: float = dash_duration
	_active_dash_cooldown = dash_cooldown
	if SkillManager != null:
		var skill: SkillData = SkillManager.get_skill_data(dash_skill_id)
		if skill != null:
			active_dur = maxf(0.05, skill.duration)
			_active_dash_cooldown = maxf(0.0, skill.cooldown)
		SkillManager.begin_external_skill(dash_skill_id, active_dur)

	_dash_timer = active_dur
	_trail_timer = 0.0
	_dash_hit_ids.clear()

	if anim != null:
		if _dash_direction.x != 0.0:
			anim.flip_h = _dash_direction.x < 0.0
		anim.play("run")
		anim.modulate = Color(1.0, 0.96, 0.65, 1.0)

	_spawn_slash_effect(_dash_direction)
	_spawn_dash_trail_ghost()
	_hit_enemies_in_dash_path()
	dash_started.emit(_dash_direction)
	return true

func _process_dash(delta: float) -> void:
	_dash_timer -= delta
	_trail_timer -= delta
	if _trail_timer <= 0.0:
		_spawn_dash_trail_ghost()
		_trail_timer = dash_trail_interval

	_hit_enemies_in_dash_path()
	velocity = _dash_direction * dash_speed
	move_and_slide()
	_hit_enemies_in_dash_path()

	if _dash_timer <= 0.0:
		_end_dash()

func _end_dash() -> void:
	if not _is_dashing:
		return
	_is_dashing = false
	_dash_timer = 0.0
	_dash_cooldown_timer = _active_dash_cooldown
	if SkillManager != null:
		SkillManager.end_external_skill(dash_skill_id, _active_dash_cooldown)
	if anim != null:
		anim.modulate = Color(1.0, 1.0, 1.0, 1.0)
	dash_finished.emit()

func _hit_enemies_in_attack_area(atk_dir: Vector2) -> void:
	var hit_ids: Array[int] = []
	var center: Vector2 = global_position + Vector2(0.0, -8.0) + atk_dir * (attack_range * 0.65)
	_hit_enemies_in_circle(center, attack_radius, atk_dir, hit_ids)

func _hit_enemies_in_dash_path() -> void:
	var center: Vector2 = global_position + Vector2(0.0, -8.0) + _dash_direction * dash_hit_forward_offset
	_hit_enemies_in_circle(center, dash_hit_radius, _dash_direction, _dash_hit_ids)

func _hit_enemies_in_circle(world_center: Vector2, radius: float, hit_dir: Vector2, seen_ids: Array[int]) -> void:
	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	if space_state == null:
		return
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = radius
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, world_center)
	query.collision_mask = 4
	query.collide_with_bodies = true
	query.collide_with_areas = true

	for result: Dictionary in space_state.intersect_shape(query, 16):
		var collider: Node = result.get("collider") as Node
		var enemy: Node2D = _resolve_enemy_target(collider)
		if enemy == null:
			continue
		var id: int = enemy.get_instance_id()
		if seen_ids.has(id):
			continue
		seen_ids.append(id)
		enemy.call("take_dash_hit", self, hit_dir)
		enemy_attacked.emit(enemy)

func _on_outfit_changed(outfit_id: String) -> void:
	_apply_outfit_frames(outfit_id)

func _apply_outfit_frames(outfit_id: String) -> void:
	if anim == null or anim.sprite_frames == null:
		return
	var target_frames: SpriteFrames = FORMAL_OUTFIT_FRAMES if outfit_id == "formal" else CASUAL_OUTFIT_FRAMES
	if target_frames == null or anim.sprite_frames == target_frames:
		return
	var prev_anim: StringName = anim.animation
	var prev_flip: bool = anim.flip_h
	anim.sprite_frames = target_frames
	anim.flip_h = prev_flip
	if target_frames.has_animation(prev_anim):
		anim.play(prev_anim)
	else:
		anim.play(&"idle")

func _on_run_state_reset() -> void:
	_is_dashing = false
	_dash_timer = 0.0
	_dash_cooldown_timer = 0.0
	_dash_hit_ids.clear()
	_is_interacting = false
	_interact_timer = 0.0
	_cutscene_anim_override = &""
	if anim != null:
		anim.modulate = Color.WHITE

func _cancel_interact() -> void:
	_is_interacting = false
	_interact_timer = 0.0

func _on_animation_finished() -> void:
	if anim != null and anim.animation == &"interact":
		_is_interacting = false
		_interact_timer = 0.0
		anim.play(&"idle")

func _resolve_enemy_target(target: Node) -> Node2D:
	if target == null:
		return null
	if target.has_method("take_dash_hit"):
		return target as Node2D
	if target.get_parent() != null and target.get_parent().has_method("take_dash_hit"):
		return target.get_parent() as Node2D
	return null

func _spawn_slash_effect(atk_dir: Vector2) -> void:
	var host: Node = get_parent()
	if host == null:
		return
	var slash: Polygon2D = Polygon2D.new()
	slash.polygon = PackedVector2Array([
		Vector2(6.0, -14.0),
		Vector2(attack_range, -6.0),
		Vector2(attack_range + 4.0, 0.0),
		Vector2(attack_range, 6.0),
		Vector2(6.0, 14.0),
		Vector2(14.0, 0.0),
	])
	slash.color = attack_slash_color
	slash.global_position = global_position + Vector2(0.0, -8.0)
	slash.rotation = atk_dir.angle()
	slash.z_index = z_index + 2
	host.add_child(slash)

	var tween: Tween = slash.create_tween().set_parallel()
	tween.tween_property(slash, "scale", Vector2(1.18, 1.18), 0.14)
	tween.tween_property(slash, "modulate:a", 0.0, 0.14)
	tween.chain().tween_callback(slash.queue_free)

func _spawn_dash_trail_ghost() -> void:
	var host: Node = get_parent()
	if host == null:
		return
	var ghost: Node2D = null
	if anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation(anim.animation):
		var tex: Texture2D = anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
		if tex != null:
			var sprite_ghost: Sprite2D = Sprite2D.new()
			sprite_ghost.texture = tex
			sprite_ghost.flip_h = anim.flip_h
			sprite_ghost.global_position = anim.global_position
			sprite_ghost.modulate = dash_trail_color
			sprite_ghost.z_index = z_index - 1
			ghost = sprite_ghost

	if ghost == null:
		var poly: Polygon2D = Polygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2(-6.0, -14.0),
			Vector2(6.0, -14.0),
			Vector2(6.0, 2.0),
			Vector2(-6.0, 2.0),
		])
		poly.color = dash_trail_color
		poly.global_position = global_position
		poly.z_index = z_index - 1
		ghost = poly

	host.add_child(ghost)
	var tween: Tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tween.tween_callback(ghost.queue_free)

func _update_animation(direction: Vector2, running: bool) -> void:
	if anim == null:
		return
	var target_anim: StringName = &"idle"
	if direction != Vector2.ZERO:
		if direction.x != 0.0:
			anim.flip_h = direction.x < 0.0
		target_anim = &"run" if running else &"walk"
	if anim.animation != target_anim or not anim.is_playing():
		anim.play(target_anim)
