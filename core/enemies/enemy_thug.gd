# EnemyThug: 1-HP patrol enemy with flashlight vision cone, telegraphed charge attack, and instant dash-defeat.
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
@export_group("Telegraphed Attack")
@export var attack_range: float = 28.0
@export var attack_hit_radius: float = 30.0
@export var charge_duration: float = 0.65
@export var attack_cooldown: float = 0.45
@export_group("Vision")
@export var initial_facing: Vector2 = Vector2.RIGHT
@export var turn_speed_rad: float = 10.0
@export var vision_distance: float = 130.0
@export var vision_angle_deg: float = 60.0
@export var detection_delay: float = 0.08
@export var sprite_texture: Texture2D = null
@export var quest_defeat_objective_id: String = ""

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var body_collider: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
@onready var vision_cone: VisionCone = get_node_or_null("VisionCone") as VisionCone
@onready var contact_area: Area2D = get_node_or_null("ContactArea") as Area2D
@onready var state_label: Label = get_node_or_null("StateLabel") as Label
@onready var charge_telegraph: Node2D = get_node_or_null("ChargeTelegraph") as Node2D
@onready var charge_outer: Polygon2D = get_node_or_null("ChargeTelegraph/OuterRing") as Polygon2D
@onready var charge_fill: Polygon2D = get_node_or_null("ChargeTelegraph/FillCircle") as Polygon2D

var _hp: int = 1
var _state: State = State.PATROL
var _spawn_position: Vector2 = Vector2.ZERO
var _sprite_base_pos: Vector2 = Vector2(0.0, -10.0)
var _world_waypoints: Array[Vector2] = []
var _waypoint_index: int = 0
var _wait_timer: float = 0.0
var _state_timer: float = 0.0
var _charge_elapsed: float = 0.0
var _charge_direction: Vector2 = Vector2.RIGHT
var _facing_direction: Vector2 = Vector2.RIGHT
var _target_player: Node2D = null
var _last_seen_position: Vector2 = Vector2.ZERO
var _caught_emitted: bool = false

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1
	_hp = max_hp

	_spawn_position = global_position
	_facing_direction = initial_facing.normalized() if initial_facing != Vector2.ZERO else Vector2.RIGHT

	if sprite != null:
		_sprite_base_pos = sprite.position
		if sprite_texture != null:
			sprite.texture = sprite_texture

	_build_waypoints()
	_setup_vision_cone()
	_setup_contact_area()
	_setup_charge_telegraph()
	_update_state_label()

func _physics_process(delta: float) -> void:
	if _state == State.DEFEATED:
		return
	if GameState.is_input_locked():
		velocity = Vector2.ZERO
		return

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

	_update_facing_visuals(world_delta)

func get_hp() -> int:
	return _hp

func get_state() -> State:
	return _state

func is_defeated() -> bool:
	return _state == State.DEFEATED

func get_facing_direction() -> Vector2:
	return _facing_direction

func get_charge_progress() -> float:
	if _state != State.CHARGING or charge_duration <= 0.0:
		return 0.0
	return clampf(_charge_elapsed / charge_duration, 0.0, 1.0)

func take_dash_hit(_attacker: Node2D, dash_direction: Vector2 = Vector2.ZERO) -> bool:
	if _state == State.DEFEATED:
		return false
	_hp = 0
	_set_state(State.DEFEATED)
	velocity = Vector2.ZERO
	_hide_charge_telegraph()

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
	_hp = max_hp
	global_position = _spawn_position
	velocity = Vector2.ZERO
	_waypoint_index = 0
	_wait_timer = 0.0
	_state_timer = 0.0
	_charge_elapsed = 0.0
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
		vision_cone.active = true
		vision_cone.set_alerted(false)
		vision_cone.reset_detection()
		vision_cone.rotation = _facing_direction.angle()
	if sprite != null:
		sprite.position = _sprite_base_pos
		sprite.modulate = BASE_SPRITE_COLOR
		sprite.scale = Vector2.ONE
		sprite.visible = true

	_set_state(State.PATROL)

func _process_patrol(delta: float) -> void:
	if _world_waypoints.is_empty():
		velocity = Vector2.ZERO
		return

	if _wait_timer > 0.0:
		_wait_timer -= delta
		velocity = Vector2.ZERO
		return

	var target_pt: Vector2 = _world_waypoints[_waypoint_index]
	var to_pt: Vector2 = target_pt - global_position
	if to_pt.length() <= 4.0:
		global_position = target_pt
		velocity = Vector2.ZERO
		_waypoint_index = (_waypoint_index + 1) % _world_waypoints.size()
		_wait_timer = wait_at_waypoint
		return

	var dir: Vector2 = to_pt.normalized()
	_facing_direction = dir
	velocity = dir * patrol_speed * TimeManager.world_time_scale
	move_and_slide()

func _process_notice(delta: float) -> void:
	velocity = Vector2.ZERO
	if _target_player != null and is_instance_valid(_target_player):
		var to_player: Vector2 = _target_player.global_position - global_position
		if to_player.length() > 0.001:
			_facing_direction = to_player.normalized()
		_last_seen_position = _target_player.global_position

	_state_timer -= delta
	if _state_timer <= 0.0:
		if detection_mode == DetectionMode.INSTANT_FAIL:
			_deal_lethal_hit_to_target()
		else:
			_set_state(State.CHASE)
			_state_timer = chase_duration
			chase_started.emit(self)

func _process_chase(delta: float) -> void:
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
		_facing_direction = dir
		velocity = dir * chase_speed * TimeManager.world_time_scale
		move_and_slide()
	else:
		velocity = Vector2.ZERO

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
	attack_charging.emit(self, charge_duration)

func _process_charging(delta: float) -> void:
	velocity = Vector2.ZERO
	_charge_elapsed += delta
	var progress: float = get_charge_progress()

	# Visible wind-up: pull sprite back, squash, and flash warning color while telegraph ring fills.
	if charge_fill != null:
		var fill_scale: float = lerpf(0.08, 1.0, progress)
		charge_fill.scale = Vector2(fill_scale, fill_scale)
	if sprite != null:
		sprite.position = _sprite_base_pos - _charge_direction * (5.0 * progress)
		sprite.scale = Vector2(lerpf(1.0, 1.22, progress), lerpf(1.0, 0.8, progress))
		var pulse: float = 0.5 + 0.5 * sin(_charge_elapsed * 26.0)
		sprite.modulate = Color(1.0, 0.25 + 0.35 * pulse, 0.2, 1.0)

	if _charge_elapsed >= charge_duration:
		_execute_attack()

func _execute_attack() -> void:
	_hide_charge_telegraph()
	attack_executed.emit(self)

	if sprite != null:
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
	_state_timer -= delta
	if _state_timer <= 0.0:
		_set_state(State.CHASE)
		_state_timer = chase_duration

func _process_search(delta: float) -> void:
	velocity = Vector2.ZERO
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
	if detection_mode == DetectionMode.INSTANT_FAIL:
		_deal_lethal_hit_to_target()
	else:
		_start_charge(body)
	return true

func _on_vision_target_spotted(target: Node2D) -> void:
	if _state == State.DEFEATED:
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
	if _state == State.CHASE:
		_last_seen_position = _target_player.global_position if is_instance_valid(_target_player) else _last_seen_position

func _deal_lethal_hit_to_target() -> bool:
	if _target_player != null and is_instance_valid(_target_player) and _target_player.has_method("take_damage"):
		var hit: bool = bool(_target_player.call("take_damage", 1, self))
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
	if vision_cone != null:
		var target_angle: float = _facing_direction.angle()
		vision_cone.rotation = lerp_angle(vision_cone.rotation, target_angle, clampf(turn_speed_rad * delta, 0.0, 1.0))
	if sprite != null and absf(_facing_direction.x) > 0.05:
		sprite.flip_h = _facing_direction.x < 0.0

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
	if sprite != null and _state != State.DEFEATED:
		sprite.position = _sprite_base_pos
		sprite.scale = Vector2.ONE
		sprite.modulate = BASE_SPRITE_COLOR

func _make_circle_polygon(radius: float, segments: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments):
		var angle: float = TAU * float(i) / float(segments)
		pts.append(Vector2(cos(angle), sin(angle)) * radius)
	return pts

func _play_defeat_effect(dash_direction: Vector2) -> void:
	if state_label != null:
		state_label.hide()
	if sprite == null:
		return
	var knock: Vector2 = dash_direction.normalized() * 14.0 if dash_direction != Vector2.ZERO else Vector2.ZERO
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "global_position", global_position + knock, 0.14)
	tween.tween_property(sprite, "modulate", Color(1.0, 0.95, 0.4, 0.0), 0.22)
	tween.tween_property(sprite, "scale", Vector2(1.25, 0.6), 0.22)
	tween.chain().tween_callback(func() -> void: sprite.visible = false)
