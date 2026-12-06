# EnemyThug: patrol/arena enemy with telegraphed charge attack, multi-HP support, animated sprites, and separation steering.
class_name EnemyThug
extends CharacterBody2D

enum State {
	PATROL,
	NOTICE,
	CHASE,
	CHARGING,
	ATTACK_COOLDOWN,
	SEARCH,
	DEFEATED,
}

enum DetectionMode {
	CHASE,
	INSTANT_FAIL,
}

signal state_changed(new_state: int)
signal player_spotted(enemy: EnemyThug)
signal player_caught(enemy: EnemyThug)
signal chase_started(enemy: EnemyThug)
signal chase_ended(enemy: EnemyThug)
signal attack_charging(enemy: EnemyThug, duration: float)
signal attack_executed(enemy: EnemyThug)
signal damaged(enemy: EnemyThug, remaining_hp: int, max_hp: int)
signal defeated(enemy: EnemyThug)

const BASE_SPRITE_COLOR: Color = Color(0.92, 0.4, 0.4, 1.0)

@export var enemy_id: String = "thug"
@export var max_hp: int = 1
@export var detection_mode: DetectionMode = DetectionMode.CHASE
@export var patrol_speed: float = 55.0
@export var chase_speed: float = 115.0
@export var patrol_waypoints: Array[Vector2] = []
@export var wait_at_waypoint: float = 0.7
@export var notice_duration: float = 0.25
@export var chase_duration: float = 3.5
@export var search_duration: float = 1.2
@export_group("Arena Combat")
@export var combat_arena_mode: bool = false
@export var aggro_radius: float = 280.0
@export var separation_radius: float = 72.0
@export var separation_strength: float = 85.0
@export var y_clamp_min: float = 0.0
@export var y_clamp_max: float = 0.0
@export var hurt_invuln_duration: float = 0.45
@export var is_unbeatable: bool = false
@export var attack_damage: int = 1
@export_group("Telegraphed Attack")
@export var attack_range: float = 28.0
@export var attack_hit_radius: float = 30.0
@export var charge_duration: float = 0.65
@export var attack_cooldown: float = 0.45
@export_group("Vision & Visuals")
@export var initial_facing: Vector2 = Vector2.RIGHT
@export var turn_speed_rad: float = 10.0
@export var vision_distance: float = 130.0
@export var vision_angle_deg: float = 60.0
@export var detection_delay: float = 0.08
@export var sprite_texture: Texture2D = null
@export var sprite_frames: SpriteFrames = null
@export var visual_scale: Vector2 = Vector2(2.1, 2.1)
@export var visual_y_offset: float = -45.0
@export var show_hp_bar: bool = false
@export var quest_defeat_objective_id: String = ""

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var body_collider: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
@onready var vision_cone: VisionCone = get_node_or_null("VisionCone") as VisionCone
@onready var contact_area: Area2D = get_node_or_null("ContactArea") as Area2D
@onready var state_label: Label = get_node_or_null("StateLabel") as Label
@onready var charge_telegraph: Node2D = get_node_or_null("ChargeTelegraph") as Node2D
@onready var charge_outer: Polygon2D = get_node_or_null("ChargeTelegraph/OuterRing") as Polygon2D
@onready var charge_fill: Polygon2D = get_node_or_null("ChargeTelegraph/FillCircle") as Polygon2D

var anim_sprite: AnimatedSprite2D = null

var _hp: int = 1
var _state: State = State.PATROL
var _spawn_position: Vector2 = Vector2.ZERO
var _sprite_base_pos: Vector2 = Vector2(0.0, -10.0)
var _world_waypoints: Array[Vector2] = []
var _waypoint_index: int = 0
var _wait_timer: float = 0.0
var _state_timer: float = 0.0
var _charge_elapsed: float = 0.0
var _hurt_timer: float = 0.0
var _charge_direction: Vector2 = Vector2.RIGHT
var _facing_direction: Vector2 = Vector2.RIGHT
var _target_player: Node2D = null
var _last_seen_position: Vector2 = Vector2.ZERO
var _caught_emitted: bool = false
var _hp_bar_root: Node2D = null
var _hp_pips: Array[ColorRect] = []
var _playing_attack_clip: bool = false

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1
	_hp = maxi(1, max_hp)

	_spawn_position = global_position
	_facing_direction = initial_facing.normalized() if initial_facing != Vector2.ZERO else Vector2.RIGHT

	if combat_arena_mode:
		detection_mode = DetectionMode.CHASE

	_setup_visuals()
	_build_waypoints()
	_setup_vision_cone()
	_setup_contact_area()
	_setup_charge_telegraph()
	_build_hp_bar()
	_update_state_label()

func _physics_process(delta: float) -> void:
	if _state == State.DEFEATED:
		return
	if GameState.is_input_locked():
		velocity = Vector2.ZERO
		if anim_sprite != null and not _playing_attack_clip:
			_play_anim(&"idle")
		return

	if _hurt_timer > 0.0:
		_hurt_timer = maxf(0.0, _hurt_timer - delta)

	if _check_player_contact():
		return

	var world_delta: float = TimeManager.get_world_delta(delta)

	match _state:
		State.PATROL:
			_process_patrol(world_delta)
		State.NOTICE:
			_process_notice(world_delta)
		State.CHASE:
			_process_chase(world_delta)
		State.CHARGING:
			_process_charging(world_delta)
		State.ATTACK_COOLDOWN:
			_process_attack_cooldown(world_delta)
		State.SEARCH:
			_process_search(world_delta)

	_clamp_arena_y()
	_update_facing_visuals(world_delta)

func get_hp() -> int:
	return _hp

func get_state() -> State:
	return _state

func is_defeated() -> bool:
	return _state == State.DEFEATED

func distract_to(world_pos: Vector2, duration: float = 4.0) -> void:
	if _state == State.DEFEATED:
		return
	_target_player = null
	_last_seen_position = world_pos
	_state_timer = maxf(1.0, duration)
	var to_target: Vector2 = world_pos - global_position
	if to_target.length() > 0.001:
		_facing_direction = to_target.normalized()
	if vision_cone != null:
		vision_cone.set_alerted(false)
	_hide_charge_telegraph()
	velocity = Vector2.ZERO
	_set_state(State.SEARCH)

func get_facing_direction() -> Vector2:
	return _facing_direction

func get_charge_progress() -> float:
	if _state != State.CHARGING or charge_duration <= 0.0:
		return 0.0
	return clampf(_charge_elapsed / charge_duration, 0.0, 1.0)

func take_dash_hit(_attacker: Node2D, dash_direction: Vector2 = Vector2.ZERO, damage: int = 1) -> bool:
	if _state == State.DEFEATED or _hurt_timer > 0.0:
		return false

	if is_unbeatable:
		_hurt_timer = hurt_invuln_duration
		_play_hit_flash(dash_direction, 10.0)
		if AudioManager != null:
			AudioManager.play_sfx_id("hit_impact", -1.0, 0.10)
		return true

	_hp = maxi(0, _hp - maxi(1, damage))
	_refresh_hp_bar()

	if _hp > 0:
		_hurt_timer = hurt_invuln_duration
		_hide_charge_telegraph()
		_playing_attack_clip = false
		_set_state(State.ATTACK_COOLDOWN)
		_state_timer = maxf(0.35, attack_cooldown * 0.65)
		velocity = Vector2.ZERO
		_play_hit_flash(dash_direction, 16.0)
		if AudioManager != null:
			AudioManager.play_sfx_id("hit_impact", -1.0, 0.10)
		damaged.emit(self, _hp, max_hp)
		return true

	_set_state(State.DEFEATED)
	if AudioManager != null:
		AudioManager.play_sfx_id("hit_impact", -1.0, 0.10)
	velocity = Vector2.ZERO
	_hide_charge_telegraph()
	_hide_hp_bar()

	if vision_cone != null:
		vision_cone.active = false
	if contact_area != null:
		contact_area.set_deferred("monitoring", false)
		contact_area.set_deferred("monitorable", false)
	if body_collider != null:
		body_collider.set_deferred("disabled", true)

	if not quest_defeat_objective_id.is_empty():
		QuestManager.notify_object_interacted(quest_defeat_objective_id)

	defeated.emit(self)
	_play_defeat_effect(dash_direction)
	return true

func reset_enemy() -> void:
	_hp = maxi(1, max_hp)
	global_position = _spawn_position
	velocity = Vector2.ZERO
	_waypoint_index = 0
	_wait_timer = 0.0
	_state_timer = 0.0
	_charge_elapsed = 0.0
	_hurt_timer = 0.0
	_playing_attack_clip = false
	_target_player = null
	_caught_emitted = false
	_facing_direction = initial_facing.normalized() if initial_facing != Vector2.ZERO else Vector2.RIGHT
	_hide_charge_telegraph()

	if body_collider != null:
		body_collider.disabled = false
	if contact_area != null:
		contact_area.monitoring = true
		contact_area.monitorable = true
	if vision_cone != null:
		vision_cone.active = not combat_arena_mode
		vision_cone.visible = not combat_arena_mode
		vision_cone.set_alerted(false)
		vision_cone.reset_detection()
		vision_cone.rotation = _facing_direction.angle()
	if sprite != null:
		sprite.position = _sprite_base_pos
		sprite.modulate = BASE_SPRITE_COLOR
		sprite.scale = Vector2.ONE
		sprite.visible = (anim_sprite == null)
	if anim_sprite != null:
		anim_sprite.position = Vector2(0.0, visual_y_offset)
		anim_sprite.modulate = Color.WHITE
		anim_sprite.scale = visual_scale
		anim_sprite.visible = true
		_play_anim(&"idle")

	_refresh_hp_bar()
	if _hp_bar_root != null:
		_hp_bar_root.visible = show_hp_bar and _hp > 0

	_set_state(State.PATROL)

func _setup_visuals() -> void:
	if sprite_frames != null:
		anim_sprite = AnimatedSprite2D.new()
		anim_sprite.name = "AnimatedSprite2D"
		anim_sprite.position = Vector2(0.0, visual_y_offset)
		anim_sprite.scale = visual_scale
		anim_sprite.sprite_frames = sprite_frames
		anim_sprite.flip_h = _facing_direction.x < 0.0
		anim_sprite.animation_finished.connect(_on_anim_finished)
		add_child(anim_sprite)
		_play_anim(&"idle")
		_sprite_base_pos = anim_sprite.position
		if sprite != null:
			sprite.hide()
		if state_label != null:
			state_label.offset_top = visual_y_offset * 2.0 - 14.0
			state_label.offset_bottom = visual_y_offset * 2.0 + 2.0
		if charge_telegraph != null:
			charge_telegraph.position = Vector2(0.0, -12.0)
	elif sprite != null:
		_sprite_base_pos = sprite.position
		if sprite_texture != null:
			sprite.texture = sprite_texture

func _process_patrol(delta: float) -> void:
	if combat_arena_mode:
		velocity = Vector2.ZERO
		var candidate: Node2D = _find_player_node()
		if candidate != null and is_instance_valid(candidate):
			var dist: float = global_position.distance_to(candidate.global_position)
			if dist <= aggro_radius:
				_target_player = candidate
				_last_seen_position = candidate.global_position
				var to_p: Vector2 = candidate.global_position - global_position
				if to_p.length() > 0.001:
					_facing_direction = to_p.normalized()
				player_spotted.emit(self)
				_set_state(State.NOTICE)
				_state_timer = notice_duration
				return
		_play_anim(&"idle")
		return

	if _world_waypoints.is_empty():
		velocity = Vector2.ZERO
		_play_anim(&"idle")
		return

	if _wait_timer > 0.0:
		_wait_timer -= delta
		velocity = Vector2.ZERO
		_play_anim(&"idle")
		return

	var target_pt: Vector2 = _world_waypoints[_waypoint_index]
	var to_pt: Vector2 = target_pt - global_position
	if to_pt.length() <= 4.0:
		global_position = target_pt
		velocity = Vector2.ZERO
		_waypoint_index = (_waypoint_index + 1) % _world_waypoints.size()
		_wait_timer = wait_at_waypoint
		_play_anim(&"idle")
		return

	var dir: Vector2 = to_pt.normalized()
	_facing_direction = dir
	velocity = dir * patrol_speed * TimeManager.world_time_scale
	move_and_slide()
	_play_anim(&"walk")

func _process_notice(delta: float) -> void:
	velocity = Vector2.ZERO
	_play_anim(&"idle")
	if _target_player != null and is_instance_valid(_target_player):
		var to_player: Vector2 = _target_player.global_position - global_position
		if to_player.length() > 0.001:
			_facing_direction = to_player.normalized()
		_last_seen_position = _target_player.global_position

	_state_timer -= delta
	if _state_timer <= 0.0:
		if not combat_arena_mode and detection_mode == DetectionMode.INSTANT_FAIL:
			_deal_lethal_hit_to_target()
		else:
			_set_state(State.CHASE)
			_state_timer = chase_duration
			chase_started.emit(self)

func _process_chase(delta: float) -> void:
	if combat_arena_mode:
		if _target_player == null or not is_instance_valid(_target_player):
			_target_player = _find_player_node()
		if _target_player != null and is_instance_valid(_target_player):
			_last_seen_position = _target_player.global_position
			_state_timer = chase_duration
			var dist_to_player: float = global_position.distance_to(_target_player.global_position)
			if dist_to_player <= attack_range:
				_start_charge(_target_player)
				return
		else:
			_state_timer -= delta
	else:
		var sees_player: bool = (
			vision_cone != null
			and _target_player != null
			and is_instance_valid(_target_player)
			and vision_cone.is_target_visible(_target_player)
		)
		if sees_player:
			_last_seen_position = _target_player.global_position
			_state_timer = chase_duration
		else:
			_state_timer -= delta

		if _target_player != null and is_instance_valid(_target_player):
			var dist_to_player: float = global_position.distance_to(_target_player.global_position)
			if dist_to_player <= attack_range:
				_start_charge(_target_player)
				return

	var to_dest: Vector2 = _last_seen_position - global_position
	if to_dest.length() > 4.0:
		var dir: Vector2 = to_dest.normalized()
		var sep: Vector2 = _compute_separation_vector() if combat_arena_mode else Vector2.ZERO
		var move_vec: Vector2 = dir * chase_speed + sep * separation_strength
		if move_vec.length() > chase_speed:
			move_vec = move_vec.normalized() * chase_speed
		_facing_direction = dir
		velocity = move_vec * TimeManager.world_time_scale
		move_and_slide()
		_play_anim(&"walk")
	else:
		velocity = Vector2.ZERO
		_play_anim(&"idle")

	if _state_timer <= 0.0:
		_set_state(State.SEARCH)
		_state_timer = search_duration
		if vision_cone != null:
			vision_cone.set_alerted(false)

func _start_charge(target: Node2D) -> void:
	_target_player = target
	_charge_elapsed = 0.0
	velocity = Vector2.ZERO
	if target != null and is_instance_valid(target):
		var to_target: Vector2 = target.global_position - global_position
		if to_target.length() > 0.001:
			_charge_direction = to_target.normalized()
			_facing_direction = _charge_direction
	_set_state(State.CHARGING)
	if charge_telegraph != null:
		charge_telegraph.show()
	if charge_fill != null:
		charge_fill.scale = Vector2(0.05, 0.05)
	if anim_sprite != null and anim_sprite.sprite_frames != null and anim_sprite.sprite_frames.has_animation(&"attack"):
		anim_sprite.animation = &"attack"
		anim_sprite.frame = 1
		anim_sprite.pause()
	attack_charging.emit(self, charge_duration)

func _process_charging(delta: float) -> void:
	velocity = Vector2.ZERO
	_charge_elapsed += delta
	var progress: float = get_charge_progress()

	# Visible wind-up: pull sprite back, squash, and flash warning color while telegraph ring fills.
	if charge_fill != null:
		var fill_scale: float = lerpf(0.08, 1.0, progress)
		charge_fill.scale = Vector2(fill_scale, fill_scale)
	var pulse: float = 0.5 + 0.5 * sin(_charge_elapsed * 26.0)
	if anim_sprite != null:
		anim_sprite.position = _sprite_base_pos - _charge_direction * (5.0 * progress)
		anim_sprite.scale = Vector2(visual_scale.x * lerpf(1.0, 1.12, progress), visual_scale.y * lerpf(1.0, 0.88, progress))
		anim_sprite.modulate = Color(1.0, 0.45 + 0.45 * pulse, 0.35, 1.0)
	elif sprite != null:
		sprite.position = _sprite_base_pos - _charge_direction * (5.0 * progress)
		sprite.scale = Vector2(lerpf(1.0, 1.22, progress), lerpf(1.0, 0.8, progress))
		sprite.modulate = Color(1.0, 0.25 + 0.35 * pulse, 0.2, 1.0)

	if _charge_elapsed >= charge_duration:
		_execute_attack()

func _execute_attack() -> void:
	_hide_charge_telegraph()
	if AudioManager != null:
		AudioManager.play_sfx_id("enemy_attack", -3.0, 0.08)
	attack_executed.emit(self)

	if anim_sprite != null:
		if anim_sprite.sprite_frames != null and anim_sprite.sprite_frames.has_animation(&"attack"):
			_playing_attack_clip = true
			anim_sprite.animation = &"attack"
			anim_sprite.frame = 2
			anim_sprite.play(&"attack")
		anim_sprite.position = _sprite_base_pos + _charge_direction * 9.0
		anim_sprite.scale = Vector2(visual_scale.x * 1.08, visual_scale.y * 0.94)
		anim_sprite.modulate = Color(1.0, 0.94, 0.72, 1.0)
		var lunge_tw: Tween = create_tween().set_parallel()
		lunge_tw.tween_property(anim_sprite, "position", _sprite_base_pos, 0.16)
		lunge_tw.tween_property(anim_sprite, "scale", visual_scale, 0.16)
		lunge_tw.tween_property(anim_sprite, "modulate", Color.WHITE, 0.16)
	elif sprite != null:
		sprite.position = _sprite_base_pos + _charge_direction * 7.0
		sprite.scale = Vector2(1.15, 0.92)
		sprite.modulate = Color(1.0, 0.9, 0.5, 1.0)
		var lunge_tween: Tween = create_tween().set_parallel()
		lunge_tween.tween_property(sprite, "position", _sprite_base_pos, 0.14)
		lunge_tween.tween_property(sprite, "scale", Vector2.ONE, 0.14)
		lunge_tween.tween_property(sprite, "modulate", BASE_SPRITE_COLOR, 0.14)

	if _target_player != null and is_instance_valid(_target_player):
		var dist: float = global_position.distance_to(_target_player.global_position)
		if dist <= attack_hit_radius:
			if _deal_lethal_hit_to_target():
				return

	_set_state(State.ATTACK_COOLDOWN)
	_state_timer = attack_cooldown

func _process_attack_cooldown(delta: float) -> void:
	velocity = Vector2.ZERO
	if not _playing_attack_clip:
		_play_anim(&"idle")
	_state_timer -= delta
	if _state_timer <= 0.0:
		_set_state(State.CHASE)
		_state_timer = chase_duration

func _process_search(delta: float) -> void:
	velocity = Vector2.ZERO
	_play_anim(&"idle")
	_state_timer -= delta
	_facing_direction = _facing_direction.rotated(delta * 2.2).normalized()
	if _state_timer <= 0.0:
		_target_player = null
		_set_state(State.PATROL)
		chase_ended.emit(self)

func _check_player_contact() -> bool:
	if contact_area == null or not contact_area.monitoring:
		return false
	for body: Node2D in contact_area.get_overlapping_bodies():
		if _handle_body_contact(body):
			return true
	return false

func _on_contact_body_entered(body: Node2D) -> void:
	if _state == State.DEFEATED or GameState.is_input_locked():
		return
	_handle_body_contact(body)

func _handle_body_contact(body: Node2D) -> bool:
	if body == null or not body.is_in_group("player"):
		return false
	if body.has_method("is_dashing") and bool(body.call("is_dashing")):
		# Player dashes past safely (dodge frames); attack only triggers via Space.
		return false

	if _state == State.CHARGING or _state == State.ATTACK_COOLDOWN:
		return false

	_target_player = body
	_last_seen_position = body.global_position
	if _state == State.PATROL:
		player_spotted.emit(self)
	if not combat_arena_mode and detection_mode == DetectionMode.INSTANT_FAIL:
		_deal_lethal_hit_to_target()
	else:
		_start_charge(body)
	return true

func _on_vision_target_spotted(target: Node2D) -> void:
	if _state == State.DEFEATED or combat_arena_mode:
		return
	if target.has_method("is_dashing") and bool(target.call("is_dashing")):
		return
	_target_player = target
	_last_seen_position = target.global_position
	if vision_cone != null:
		vision_cone.set_alerted(true)
	player_spotted.emit(self)

	if detection_mode == DetectionMode.INSTANT_FAIL:
		_set_state(State.NOTICE)
		_state_timer = 0.0
		_deal_lethal_hit_to_target()
		return

	if _state == State.PATROL or _state == State.SEARCH:
		_set_state(State.NOTICE)
		_state_timer = notice_duration
	elif _state == State.CHASE:
		_state_timer = chase_duration

func _on_vision_target_lost(_target: Node2D) -> void:
	if _state == State.CHASE and not combat_arena_mode:
		_last_seen_position = _target_player.global_position if is_instance_valid(_target_player) else _last_seen_position

func _deal_lethal_hit_to_target() -> bool:
	if _target_player != null and is_instance_valid(_target_player) and _target_player.has_method("take_damage"):
		var hit: bool = bool(_target_player.call("take_damage", attack_damage, self))
		if not hit:
			return false
	_emit_caught_once()
	return true

func _emit_caught_once() -> void:
	if _caught_emitted:
		return
	_caught_emitted = true
	velocity = Vector2.ZERO
	_hide_charge_telegraph()
	if vision_cone != null:
		vision_cone.set_alerted(true)
	player_caught.emit(self)

func _set_state(new_state: State) -> void:
	if _state == new_state:
		return
	_state = new_state
	_update_state_label()
	state_changed.emit(_state)

func _update_state_label() -> void:
	if state_label == null:
		return
	match _state:
		State.NOTICE, State.CHASE, State.ATTACK_COOLDOWN:
			state_label.text = "!"
			state_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3, 1.0))
			state_label.show()
		State.CHARGING:
			state_label.text = "!!"
			state_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2, 1.0))
			state_label.show()
		State.SEARCH:
			state_label.text = "?"
			state_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
			state_label.show()
		_:
			state_label.hide()

func _update_facing_visuals(delta: float) -> void:
	if vision_cone != null and not combat_arena_mode:
		var target_angle: float = _facing_direction.angle()
		vision_cone.rotation = lerp_angle(vision_cone.rotation, target_angle, clampf(turn_speed_rad * delta, 0.0, 1.0))
	if anim_sprite != null and absf(_facing_direction.x) > 0.05:
		anim_sprite.flip_h = _facing_direction.x < 0.0
	elif sprite != null and absf(_facing_direction.x) > 0.05:
		sprite.flip_h = _facing_direction.x < 0.0

func _compute_separation_vector() -> Vector2:
	var push: Vector2 = Vector2.ZERO
	var peers: Array[Node] = get_tree().get_nodes_in_group("enemies")
	for node: Node in peers:
		var other: EnemyThug = node as EnemyThug
		if other == null or other == self or other.is_defeated():
			continue
		var diff: Vector2 = global_position - other.global_position
		var dist: float = diff.length()
		if dist > 0.001 and dist < separation_radius:
			push += diff.normalized() * ((separation_radius - dist) / separation_radius)
		elif dist <= 0.001:
			push += Vector2(-1.0, 0.0)
	return push

func _clamp_arena_y() -> void:
	if y_clamp_max > y_clamp_min:
		global_position.y = clampf(global_position.y, y_clamp_min, y_clamp_max)

func _find_player_node() -> Node2D:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node2D:
		return players[0] as Node2D
	return null

func _build_waypoints() -> void:
	_world_waypoints.clear()
	if not patrol_waypoints.is_empty():
		for offset: Vector2 in patrol_waypoints:
			_world_waypoints.append(_spawn_position + offset)
		return
	var patrol_node: Node = get_node_or_null("PatrolPoints")
	if patrol_node != null:
		for child: Node in patrol_node.get_children():
			var pt: Node2D = child as Node2D
			if pt != null:
				_world_waypoints.append(pt.global_position)

func _setup_vision_cone() -> void:
	if vision_cone == null:
		return
	if combat_arena_mode:
		vision_cone.active = false
		vision_cone.hide()
		return
	vision_cone.view_distance = vision_distance
	vision_cone.view_angle_deg = vision_angle_deg
	vision_cone.detection_delay = detection_delay
	vision_cone.rotation = _facing_direction.angle()
	if not vision_cone.target_spotted.is_connected(_on_vision_target_spotted):
		vision_cone.target_spotted.connect(_on_vision_target_spotted)
	if not vision_cone.target_lost.is_connected(_on_vision_target_lost):
		vision_cone.target_lost.connect(_on_vision_target_lost)

func _setup_contact_area() -> void:
	if contact_area == null:
		return
	contact_area.collision_layer = 4
	contact_area.collision_mask = 1
	if not contact_area.body_entered.is_connected(_on_contact_body_entered):
		contact_area.body_entered.connect(_on_contact_body_entered)

func _setup_charge_telegraph() -> void:
	if charge_telegraph == null:
		return
	var circle_pts: PackedVector2Array = _make_circle_polygon(attack_hit_radius, 24)
	if charge_outer != null:
		charge_outer.polygon = circle_pts
	if charge_fill != null:
		charge_fill.polygon = circle_pts
		charge_fill.scale = Vector2(0.05, 0.05)
	charge_telegraph.hide()

func _hide_charge_telegraph() -> void:
	if charge_telegraph != null:
		charge_telegraph.hide()
	if anim_sprite != null and _state != State.DEFEATED:
		anim_sprite.position = _sprite_base_pos
		anim_sprite.scale = visual_scale
		anim_sprite.modulate = Color.WHITE
	elif sprite != null and _state != State.DEFEATED:
		sprite.position = _sprite_base_pos
		sprite.scale = Vector2.ONE
		sprite.modulate = BASE_SPRITE_COLOR

func _build_hp_bar() -> void:
	if not show_hp_bar or max_hp <= 1:
		return
	_hp_bar_root = Node2D.new()
	_hp_bar_root.name = "HpBar"
	_hp_bar_root.z_index = 14
	var top_y: float = (visual_y_offset * 2.0 - 10.0) if anim_sprite != null else -32.0
	_hp_bar_root.position = Vector2(0.0, top_y)
	add_child(_hp_bar_root)

	var pip_w: float = 10.0
	var pip_h: float = 4.0
	var gap: float = 2.0
	var total_w: float = float(max_hp) * pip_w + float(max_hp - 1) * gap
	var start_x: float = -total_w * 0.5

	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.06, 0.05, 0.09, 0.85)
	bg.position = Vector2(start_x - 2.0, -2.0)
	bg.size = Vector2(total_w + 4.0, pip_h + 4.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_bar_root.add_child(bg)

	_hp_pips.clear()
	for i: int in range(max_hp):
		var pip: ColorRect = ColorRect.new()
		pip.color = Color(0.95, 0.28, 0.25, 1.0)
		pip.position = Vector2(start_x + float(i) * (pip_w + gap), 0.0)
		pip.size = Vector2(pip_w, pip_h)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hp_bar_root.add_child(pip)
		_hp_pips.append(pip)

func _refresh_hp_bar() -> void:
	for i: int in range(_hp_pips.size()):
		var pip: ColorRect = _hp_pips[i]
		if pip != null:
			pip.color = Color(0.95, 0.28, 0.25, 1.0) if i < _hp else Color(0.24, 0.18, 0.22, 0.85)

func _hide_hp_bar() -> void:
	if _hp_bar_root != null:
		_hp_bar_root.hide()

func _make_circle_polygon(radius: float, segments: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments):
		var angle: float = TAU * float(i) / float(segments)
		pts.append(Vector2(cos(angle), sin(angle)) * radius)
	return pts

func _play_anim(anim_name: StringName) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	if not anim_sprite.sprite_frames.has_animation(anim_name):
		return
	if anim_sprite.animation != anim_name or not anim_sprite.is_playing():
		anim_sprite.play(anim_name)

func _on_anim_finished() -> void:
	if anim_sprite != null and anim_sprite.animation == &"attack":
		_playing_attack_clip = false
		if _state != State.DEFEATED and _state != State.CHARGING:
			_play_anim(&"idle")

func _play_hit_flash(dash_direction: Vector2, knock_dist: float) -> void:
	var knock: Vector2 = dash_direction.normalized() * knock_dist if dash_direction != Vector2.ZERO else Vector2.ZERO
	var visual: CanvasItem = anim_sprite if anim_sprite != null else sprite
	var tween: Tween = create_tween().set_parallel()
	if knock != Vector2.ZERO:
		tween.tween_property(self, "global_position", global_position + knock, 0.10)
	if visual != null:
		visual.modulate = Color(1.0, 0.95, 0.45, 1.0)
		var restore: Color = Color.WHITE if anim_sprite != null else BASE_SPRITE_COLOR
		tween.tween_property(visual, "modulate", restore, 0.22)

func _play_defeat_effect(dash_direction: Vector2) -> void:
	if state_label != null:
		state_label.hide()
	var visual: Node2D = anim_sprite if anim_sprite != null else sprite
	if visual == null:
		return
	var knock: Vector2 = dash_direction.normalized() * 14.0 if dash_direction != Vector2.ZERO else Vector2.ZERO
	var base_scale: Vector2 = visual_scale if anim_sprite != null else Vector2.ONE
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "global_position", global_position + knock, 0.14)
	tween.tween_property(visual, "modulate", Color(1.0, 0.95, 0.4, 0.0), 0.24)
	tween.tween_property(visual, "scale", Vector2(base_scale.x * 1.15, base_scale.y * 0.65), 0.24)
	tween.chain().tween_callback(func() -> void: visual.visible = false)
