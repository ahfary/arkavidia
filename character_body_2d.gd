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
@export var attack_hit_y_offset: float = -8.0
@export var post_dash_attack_window: float = 0.65
@export var attack_slash_color: Color = Color(1.0, 0.94, 0.45, 0.9)
@export_group("Dash Skill")
@export var dash_speed: float = 360.0
@export var dash_duration: float = 0.38
@export var dash_cooldown: float = 2.0
@export var dash_hit_radius: float = 24.0
@export var dash_hit_forward_offset: float = 8.0
@export var dash_deals_damage: bool = true
@export var require_dash_skill: bool = true
@export var dash_skill_id: String = "dash"
@export var dash_trail_color: Color = Color(0.18, 0.96, 1.0, 0.85)
@export var dash_trail_interval: float = 0.045
@export var dash_trail_fade_duration: float = 0.34

@onready var anim: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D

const CASUAL_OUTFIT_FRAMES: SpriteFrames = preload("res://core/player/player_sprite_frames.tres")
const FORMAL_OUTFIT_FRAMES: SpriteFrames = preload("res://core/player/protagonist_interview_frames.tres")
const CASUAL_MESSY_FRAMES: SpriteFrames = preload("res://core/player/protagonist_casual_messy_frames.tres")
const FORMAL_MESSY_FRAMES: SpriteFrames = preload("res://core/player/protagonist_formal_messy_frames.tres")
const CASUAL_TOPENG_FRAMES: SpriteFrames = preload("res://core/player/protagonist_casual_topeng_frames.tres")
const FORMAL_TOPENG_FRAMES: SpriteFrames = preload("res://core/player/protagonist_formal_topeng_frames.tres")
const DASH_GHOST_PALETTE: Array[Color] = [
	Color(0.18, 0.96, 1.00, 0.85),
	Color(0.24, 1.00, 0.62, 0.85),
	Color(0.96, 1.00, 0.22, 0.85),
	Color(1.00, 0.36, 0.74, 0.85),
	Color(0.68, 0.34, 1.00, 0.85),
	Color(0.25, 0.62, 1.00, 0.85),
]

var _hp: int = 1
var _last_facing_direction: Vector2 = Vector2.RIGHT
var _is_dashing: bool = false
var _dash_direction: Vector2 = Vector2.RIGHT
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _active_dash_cooldown: float = 2.0
var _dash_hit_ids: Array[int] = []
var _attack_cooldown_timer: float = 0.0
var _is_attacking: bool = false
var _attack_anim_timer: float = 0.0
var _post_dash_timer: float = 0.0
var _trail_timer: float = 0.0
var _dash_ghost_index: int = 0
var _hurt_invuln_timer: float = 0.0
var _is_interacting: bool = false
var _interact_timer: float = 0.0
var _cutscene_anim_override: StringName = &""
var _visual_variant: String = ""
var _attack_combo_index: int = 0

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

func _exit_tree() -> void:
	if AudioManager != null:
		AudioManager.set_footsteps_active(false)

func _physics_process(delta: float) -> void:
	if _hp <= 0 or GameState.is_input_locked() or GameState.minigame_active:
		if _is_dashing:
			_end_dash()
		if AudioManager != null:
			AudioManager.set_footsteps_active(false)
		velocity = Vector2.ZERO
		if _hp > 0 and _is_interacting:
			_interact_timer -= delta
			if _interact_timer <= 0.0:
				_is_interacting = false
		if anim != null:
			if not _cutscene_anim_override.is_empty():
				if anim.animation != _cutscene_anim_override:
					anim.play(_cutscene_anim_override)
				elif anim.sprite_frames != null and anim.sprite_frames.get_animation_loop(_cutscene_anim_override) and not anim.is_playing():
					anim.play(_cutscene_anim_override)
				return
			if _hp <= 0:
				if anim.sprite_frames != null and anim.sprite_frames.has_animation(&"fall"):
					if anim.animation != &"fall":
						anim.play(&"fall")
				return
			if _is_interacting and anim.animation == &"interact" and anim.is_playing():
				return
			anim.play("idle")
		return

	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	if _hurt_invuln_timer > 0.0:
		_hurt_invuln_timer = maxf(0.0, _hurt_invuln_timer - delta)
	if _post_dash_timer > 0.0:
		_post_dash_timer = maxf(0.0, _post_dash_timer - delta)
	if _is_attacking:
		_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
		if _attack_anim_timer <= 0.0:
			_is_attacking = false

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
		if AudioManager != null:
			AudioManager.set_footsteps_active(false)
		_process_dash(delta)
		return

	if _is_interacting:
		if AudioManager != null:
			AudioManager.set_footsteps_active(false)
		_interact_timer -= delta
		velocity = Vector2.ZERO
		if _interact_timer <= 0.0 or (anim != null and anim.animation != &"interact"):
			_is_interacting = false
		else:
			return

	var running: bool = can_run() and Input.is_action_pressed("run")
	var speed: float = run_speed if running else walk_speed
	if GameState != null and GameState.has_room_upgrade("jam_weker"):
		speed *= 1.15
	velocity = direction * speed
	move_and_slide()
	if QuestManager != null and direction != Vector2.ZERO:
		QuestManager.notify_control_used("ctrl_move")
		if running:
			QuestManager.notify_control_used("ctrl_run")
	if AudioManager != null:
		AudioManager.set_footsteps_active(direction != Vector2.ZERO, running)
	_update_animation(direction, running)

func can_run() -> bool:
	return GameState != null and GameState.can_run()

func can_attack() -> bool:
	if _hp <= 0 or _attack_cooldown_timer > 0.0:
		return false
	if GameState != null and bool(GameState.get_flag("combat_enabled", false)):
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
	if _is_dashing or _hurt_invuln_timer > 0.0:
		return false
	_hp = maxi(0, _hp - amount)
	if AudioManager != null:
		AudioManager.play_sfx_id("player_hurt", 0.0, 0.05)
	health_changed.emit(_hp, max_hp)
	if _hp <= 0:
		if _is_dashing:
			_end_dash()
		velocity = Vector2.ZERO
		if anim != null:
			anim.modulate = Color(1.0, 0.35, 0.35, 0.85)
			if anim.sprite_frames != null and anim.sprite_frames.has_animation(&"fall"):
				anim.play(&"fall")
			else:
				anim.play("idle")
		died.emit()
	else:
		_hurt_invuln_timer = 0.85
		if anim != null:
			anim.modulate = Color(1.0, 0.55, 0.55, 1.0)
			var hurt_tw: Tween = anim.create_tween()
			hurt_tw.tween_property(anim, "modulate", Color.WHITE, 0.45)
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
	if QuestManager != null:
		QuestManager.notify_control_used("ctrl_interact")
	if AudioManager != null:
		AudioManager.play_sfx_id("interact", -5.0, 0.05)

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
	var is_post_dash: bool = _post_dash_timer > 0.0
	_post_dash_timer = 0.0

	if anim != null:
		if atk_dir.x != 0.0:
			anim.flip_h = atk_dir.x < 0.0
		var atk_anim: StringName = &"attack"
		if anim.sprite_frames != null:
			if _attack_combo_index % 2 == 1 and anim.sprite_frames.has_animation(&"attack_2"):
				atk_anim = &"attack_2"
			_attack_combo_index = (_attack_combo_index + 1) % 2
			if anim.sprite_frames.has_animation(atk_anim):
				_is_attacking = true
				_attack_anim_timer = 0.28
				anim.frame = 0
				anim.play(atk_anim)

	if is_post_dash:
		var prev_vel: Vector2 = velocity
		velocity = atk_dir * 165.0
		move_and_slide()
		velocity = prev_vel

	_spawn_slash_effect(atk_dir)
	if QuestManager != null:
		QuestManager.notify_control_used("ctrl_attack")
	if AudioManager != null:
		AudioManager.play_sfx_id("attack_swing", -2.0, 0.08)
	_hit_enemies_in_attack_area(atk_dir, 8.0 if is_post_dash else 0.0)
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
		if GameState != null and GameState.has_buff("kopi_instan"):
			_active_dash_cooldown *= 0.65
		SkillManager.begin_external_skill(dash_skill_id, active_dur)
	elif GameState != null and GameState.has_buff("kopi_instan"):
		_active_dash_cooldown *= 0.65

	_dash_timer = active_dur
	_trail_timer = 0.0
	_dash_ghost_index = 0
	_dash_hit_ids.clear()

	if anim != null:
		if _dash_direction.x != 0.0:
			anim.flip_h = _dash_direction.x < 0.0
		anim.play("run")
		anim.modulate = Color(0.88, 0.98, 1.0, 1.0)

	_spawn_slash_effect(_dash_direction)
	_spawn_dash_trail_ghost()
	if QuestManager != null:
		QuestManager.notify_control_used("ctrl_dash")
	if AudioManager != null:
		AudioManager.play_sfx_id("dash", -4.0, 0.06)
	if dash_deals_damage:
		_hit_enemies_in_dash_path()
	dash_started.emit(_dash_direction)
	return true

func _process_dash(delta: float) -> void:
	_dash_timer -= delta
	_trail_timer -= delta
	if _trail_timer <= 0.0:
		_spawn_dash_trail_ghost()
		_trail_timer = dash_trail_interval

	if dash_deals_damage:
		_hit_enemies_in_dash_path()
	velocity = _dash_direction * dash_speed
	move_and_slide()
	if dash_deals_damage:
		_hit_enemies_in_dash_path()

	if _dash_timer <= 0.0:
		_end_dash()

func _end_dash() -> void:
	if not _is_dashing:
		return
	_is_dashing = false
	_dash_timer = 0.0
	_post_dash_timer = post_dash_attack_window
	_dash_cooldown_timer = _active_dash_cooldown
	if SkillManager != null:
		SkillManager.end_external_skill(dash_skill_id, _active_dash_cooldown)
	if anim != null:
		anim.modulate = Color(1.0, 1.0, 1.0, 1.0)
	dash_finished.emit()

func _hit_enemies_in_attack_area(atk_dir: Vector2, bonus_radius: float = 0.0) -> void:
	var hit_ids: Array[int] = []
	var center: Vector2 = global_position + Vector2(0.0, attack_hit_y_offset) + atk_dir * (attack_range * 0.65)
	_hit_enemies_in_circle(center, attack_radius + bonus_radius, atk_dir, hit_ids)

func _hit_enemies_in_dash_path() -> void:
	var center: Vector2 = global_position + Vector2(0.0, attack_hit_y_offset) + _dash_direction * dash_hit_forward_offset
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

func set_visual_variant(variant: String) -> void:
	var norm: String = variant.strip_edges().to_lower()
	if norm != "messy" and norm != "topeng":
		norm = ""
	if _visual_variant == norm:
		return
	_visual_variant = norm
	var outfit: String = GameState.get_outfit() if GameState != null else "casual"
	_apply_outfit_frames(outfit)

func get_visual_variant() -> String:
	return _visual_variant

func _on_outfit_changed(outfit_id: String) -> void:
	_apply_outfit_frames(outfit_id)

func _apply_outfit_frames(outfit_id: String) -> void:
	if anim == null or anim.sprite_frames == null:
		return
	var is_formal: bool = outfit_id == "formal"
	var target_frames: SpriteFrames = null
	match _visual_variant:
		"messy":
			target_frames = FORMAL_MESSY_FRAMES if is_formal else CASUAL_MESSY_FRAMES
		"topeng":
			target_frames = FORMAL_TOPENG_FRAMES if is_formal else CASUAL_TOPENG_FRAMES
		_:
			target_frames = FORMAL_OUTFIT_FRAMES if is_formal else CASUAL_OUTFIT_FRAMES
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
	_post_dash_timer = 0.0
	_is_attacking = false
	_attack_anim_timer = 0.0
	_dash_ghost_index = 0
	_dash_hit_ids.clear()
	_hurt_invuln_timer = 0.0
	_is_interacting = false
	_interact_timer = 0.0
	_cutscene_anim_override = &""
	_visual_variant = ""
	_attack_combo_index = 0
	if anim != null:
		anim.modulate = Color.WHITE
	if GameState != null:
		_apply_outfit_frames(GameState.get_outfit())

func _cancel_interact() -> void:
	_is_interacting = false
	_interact_timer = 0.0

func _on_animation_finished() -> void:
	if anim == null:
		return
	if anim.animation == &"interact":
		_is_interacting = false
		_interact_timer = 0.0
		anim.play(&"idle")
	elif anim.animation == &"attack" or anim.animation == &"attack_2":
		_is_attacking = false
		_attack_anim_timer = 0.0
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
	slash.global_position = global_position + Vector2(0.0, attack_hit_y_offset)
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
	var ghost_color: Color = DASH_GHOST_PALETTE[_dash_ghost_index % DASH_GHOST_PALETTE.size()]
	_dash_ghost_index += 1

	var ghost: Node2D = null
	var target_world_pos: Vector2 = global_position
	var target_world_scale: Vector2 = global_scale
	if anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation(anim.animation):
		var tex: Texture2D = anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
		if tex != null:
			var sprite_ghost: Sprite2D = Sprite2D.new()
			sprite_ghost.texture = tex
			sprite_ghost.flip_h = anim.flip_h
			sprite_ghost.centered = anim.centered
			sprite_ghost.offset = anim.offset
			sprite_ghost.modulate = ghost_color
			sprite_ghost.z_index = z_index - 1
			target_world_pos = anim.global_position
			target_world_scale = anim.global_scale
			ghost = sprite_ghost

	if ghost == null:
		var poly: Polygon2D = Polygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2(-6.0, -14.0),
			Vector2(6.0, -14.0),
			Vector2(6.0, 2.0),
			Vector2(-6.0, 2.0),
		])
		poly.color = ghost_color
		poly.z_index = z_index - 1
		target_world_pos = global_position
		target_world_scale = global_scale
		ghost = poly

	host.add_child(ghost)
	ghost.global_position = target_world_pos
	ghost.global_scale = target_world_scale
	var tween: Tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, dash_trail_fade_duration)
	tween.tween_callback(ghost.queue_free)

func _update_animation(direction: Vector2, running: bool) -> void:
	if anim == null:
		return
	if _is_attacking and (anim.animation == &"attack" or anim.animation == &"attack_2"):
		return
	var target_anim: StringName = &"idle"
	if direction != Vector2.ZERO:
		if direction.x != 0.0:
			anim.flip_h = direction.x < 0.0
		target_anim = &"run" if running else &"walk"
	if anim.animation != target_anim or not anim.is_playing():
		anim.play(target_anim)
