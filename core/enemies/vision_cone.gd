# VisionCone: raycast-occluded flashlight cone for enemy detection and line-of-sight checks.
class_name VisionCone
extends Area2D

signal target_spotted(target: Node2D)
signal target_lost(target: Node2D)

@export var view_distance: float = 130.0
@export_range(10.0, 180.0, 1.0) var view_angle_deg: float = 60.0
@export_range(4, 36, 1) var ray_count: int = 14
@export_flags_2d_physics var obstacle_mask: int = 1
@export var target_group: String = "player"
@export var detection_delay: float = 0.08
@export var ignore_while_target_dashing: bool = true
@export var patrol_color: Color = Color(1.0, 0.92, 0.55, 0.24)
@export var alert_color: Color = Color(1.0, 0.36, 0.28, 0.38)
@export var active: bool = true:
	set(value):
		active = value
		_sync_active_state()

@onready var cone_polygon: Polygon2D = get_node_or_null("ConePolygon") as Polygon2D

var _spotted_target: Node2D = null
var _spot_timer: float = 0.0
var _alerted: bool = false

func _ready() -> void:
	monitoring = false
	monitorable = false
	_ensure_polygon()
	_sync_active_state()
	_update_cone_visual()

func _physics_process(delta: float) -> void:
	if not active:
		return
	_update_cone_visual()
	_evaluate_detection(TimeManager.get_world_delta(delta))

func set_alerted(alerted: bool) -> void:
	_alerted = alerted
	if cone_polygon != null:
		cone_polygon.color = alert_color if _alerted else patrol_color

func is_target_visible(target: Node2D) -> bool:
	if not active or target == null or not is_instance_valid(target):
		return false
	if ignore_while_target_dashing and target.has_method("is_dashing") and bool(target.call("is_dashing")):
		return false

	var to_target: Vector2 = target.global_position - global_position
	var dist: float = to_target.length()
	if dist > view_distance:
		return false
	if dist > 0.001:
		var forward: Vector2 = Vector2.RIGHT.rotated(global_rotation)
		var angle_diff: float = absf(forward.angle_to(to_target.normalized()))
		if angle_diff > deg_to_rad(view_angle_deg * 0.5):
			return false

	return _has_clear_line_of_sight(target)

func get_spotted_target() -> Node2D:
	return _spotted_target

func reset_detection() -> void:
	var prev: Node2D = _spotted_target
	_spotted_target = null
	_spot_timer = 0.0
	if prev != null:
		target_lost.emit(prev)

func _evaluate_detection(delta: float) -> void:
	var visible_target: Node2D = _find_visible_target()
	if visible_target != null:
		_spot_timer += delta
		if _spotted_target == null and _spot_timer >= detection_delay:
			_spotted_target = visible_target
			target_spotted.emit(visible_target)
	else:
		_spot_timer = 0.0
		if _spotted_target != null:
			var lost: Node2D = _spotted_target
			_spotted_target = null
			target_lost.emit(lost)

func _find_visible_target() -> Node2D:
	var targets: Array[Node] = get_tree().get_nodes_in_group(target_group)
	var closest: Node2D = null
	var closest_dist_sq: float = INF
	for node: Node in targets:
		var target: Node2D = node as Node2D
		if target == null:
			continue
		if is_target_visible(target):
			var dist_sq: float = global_position.distance_squared_to(target.global_position)
			if dist_sq < closest_dist_sq:
				closest_dist_sq = dist_sq
				closest = target
	return closest

func _has_clear_line_of_sight(target: Node2D) -> bool:
	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	if space_state == null:
		return true
	var exclude: Array[RID] = _build_ray_exclusions(target)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		global_position,
		target.global_position,
		obstacle_mask,
		exclude
	)
	var hit: Dictionary = space_state.intersect_ray(query)
	return hit.is_empty()

func _update_cone_visual() -> void:
	if cone_polygon == null:
		return
	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var exclude: Array[RID] = _build_ray_exclusions(null)
	var half_angle: float = deg_to_rad(view_angle_deg * 0.5)
	var steps: int = maxi(4, ray_count)
	var points: PackedVector2Array = PackedVector2Array()
	points.append(Vector2.ZERO)

	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var local_angle: float = lerpf(-half_angle, half_angle, t)
		var local_end: Vector2 = Vector2.RIGHT.rotated(local_angle) * view_distance
		if space_state != null:
			var world_end: Vector2 = to_global(local_end)
			var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
				global_position,
				world_end,
				obstacle_mask,
				exclude
			)
			var hit: Dictionary = space_state.intersect_ray(query)
			if not hit.is_empty():
				local_end = to_local(hit["position"] as Vector2)
		points.append(local_end)

	cone_polygon.polygon = points
	cone_polygon.color = alert_color if _alerted else patrol_color

func _build_ray_exclusions(extra_target: Node2D) -> Array[RID]:
	var exclude: Array[RID] = []
	var parent_col: CollisionObject2D = get_parent() as CollisionObject2D
	if parent_col != null:
		exclude.append(parent_col.get_rid())
	if extra_target is CollisionObject2D:
		exclude.append((extra_target as CollisionObject2D).get_rid())
	for node: Node in get_tree().get_nodes_in_group(target_group):
		if node is CollisionObject2D:
			var rid: RID = (node as CollisionObject2D).get_rid()
			if not exclude.has(rid):
				exclude.append(rid)
	return exclude

func _ensure_polygon() -> void:
	if cone_polygon == null:
		cone_polygon = Polygon2D.new()
		cone_polygon.name = "ConePolygon"
		cone_polygon.z_index = -1
		add_child(cone_polygon)

func _sync_active_state() -> void:
	if cone_polygon != null:
		cone_polygon.visible = active
	if not active:
		reset_detection()
