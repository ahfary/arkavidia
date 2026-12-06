# Director autoload: handles room fade transitions, blue-flash time-travel transitions, subtle location banners, and letterbox cutscenes.
extends CanvasLayer

var debug_replay_cutscenes: bool = false

const BAR_SIZE: float = 90.0
const EMOTE_FONT: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const EMOTE_HEAD_OFFSET: float = -112.0
const EMOTE_FADE_TIME: float = 0.45
const TUTORIAL_HIGHLIGHT_SCRIPT = preload("res://core/interaction/tutorial_area_highlight.gd")
const TUTORIAL_HIGHLIGHT_NODE_NAME: String = "TutorialAreaHighlight"

@onready var fade: ColorRect = $Fade
@onready var timeskip_label: Label = get_node_or_null("TimeskipLabel") as Label
@onready var time_warp_shader: ColorRect = get_node_or_null("TimeWarpShader") as ColorRect
@onready var time_blue_tint: ColorRect = get_node_or_null("TimeBlueTint") as ColorRect
@onready var time_particles: Control = get_node_or_null("TimeParticles") as Control
@onready var time_flash: ColorRect = get_node_or_null("TimeFlash") as ColorRect
@onready var top_bar: ColorRect = $TopBar
@onready var bottom_bar: ColorRect = $BottomBar
@onready var dialogue: Label = $BottomBar/Dialogue
@onready var location_banner: PanelContainer = get_node_or_null("LocationBanner") as PanelContainer
@onready var location_label: Label = get_node_or_null("LocationBanner/Margin/LocationLabel") as Label

var busy: bool = false
var visited: Dictionary = {}
var next_spawn: String = ""

var _location_tween: Tween = null
var _time_travel_flash_active: bool = false
var _time_travel_going_past: bool = true
var _tutorial_pan_seq: int = 0

func _ready() -> void:
	if location_banner != null:
		location_banner.hide()
		location_banner.modulate.a = 0.0
	_reset_time_travel_overlays()

func change_room(path: String, spawn: String) -> void:
	if busy:
		return
	busy = true
	next_spawn = spawn
	if AudioManager != null:
		AudioManager.stop_looping_sfx()
	hide_location_banner()
	var t: Tween = create_tween()
	t.tween_property(fade, "modulate:a", 1.0, 0.3)
	await t.finished
	get_tree().change_scene_to_file(path)

func play_timeskip_and_change_room(text_key: String, path: String, spawn: String, on_black: Callable = Callable()) -> void:
	if busy:
		return
	busy = true
	next_spawn = spawn
	if AudioManager != null:
		AudioManager.stop_looping_sfx()
	hide_location_banner()
	var t_out: Tween = create_tween()
	t_out.tween_property(fade, "modulate:a", 1.0, 0.45)
	await t_out.finished

	if on_black.is_valid():
		on_black.call()

	if timeskip_label != null:
		timeskip_label.text = GameState.translate_key(text_key, text_key)
		timeskip_label.modulate.a = 0.0
		timeskip_label.show()
		var t_lbl: Tween = create_tween()
		t_lbl.tween_property(timeskip_label, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
		t_lbl.tween_interval(1.25)
		t_lbl.tween_property(timeskip_label, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
		await t_lbl.finished
		timeskip_label.hide()

	get_tree().change_scene_to_file(path)

func change_room_time_travel(
	path: String,
	spawn: String,
	going_to_past: bool = true,
	on_peak: Callable = Callable()
) -> void:
	if busy:
		return
	busy = true
	next_spawn = spawn
	_time_travel_flash_active = true
	_time_travel_going_past = going_to_past
	if AudioManager != null:
		AudioManager.stop_looping_sfx()
	hide_location_banner()

	await play_time_travel_surge(going_to_past)
	if on_peak.is_valid():
		on_peak.call()
	get_tree().change_scene_to_file(path)

func play_time_travel_surge(going_to_past: bool = true) -> void:
	_time_travel_flash_active = true
	_time_travel_going_past = going_to_past
	_ensure_time_overlays()
	_clear_time_particles()

	var active_cam: Camera2D = get_viewport().get_camera_2d()
	if active_cam != null:
		shake_camera(active_cam, 3.2, 0.65)

	if time_warp_shader != null:
		var mat: ShaderMaterial = time_warp_shader.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("direction", 1.0 if going_to_past else -1.0)
			mat.set_shader_parameter("tint_color", Color(0.14, 0.56, 1.0, 1.0) if going_to_past else Color(0.28, 0.78, 1.0, 1.0))
			mat.set_shader_parameter("progress", 0.0)
		time_warp_shader.show()
	if time_blue_tint != null:
		time_blue_tint.color = Color(0.12, 0.48, 1.0, 1.0) if going_to_past else Color(0.24, 0.72, 1.0, 1.0)
		time_blue_tint.modulate.a = 0.0
		time_blue_tint.show()
	if time_particles != null:
		time_particles.show()
		_spawn_time_motes(going_to_past)
	if time_flash != null:
		time_flash.color = Color(0.84, 0.96, 1.0, 1.0)
		time_flash.modulate.a = 0.0
		time_flash.show()

	var t_warp: Tween = create_tween() if time_warp_shader != null and time_warp_shader.material is ShaderMaterial else null
	if t_warp != null:
		t_warp.tween_property(time_warp_shader.material, "shader_parameter/progress", 1.0, 0.78).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var t_blue: Tween = create_tween()
	if time_blue_tint != null:
		t_blue.tween_property(time_blue_tint, "modulate:a", 0.56, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t_blue.tween_property(time_blue_tint, "modulate:a", 0.38, 0.14).set_trans(Tween.TRANS_SINE)
		t_blue.tween_property(time_blue_tint, "modulate:a", 0.68, 0.18).set_trans(Tween.TRANS_SINE)
		await t_blue.finished
	else:
		await get_tree().create_timer(0.75).timeout

	if time_flash != null:
		var t_flash: Tween = create_tween()
		t_flash.tween_property(time_flash, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		await t_flash.finished
	_clear_time_particles()

func fade_out(duration: float = 0.3) -> void:
	if fade == null:
		return
	var t_fade: Tween = create_tween()
	t_fade.tween_property(fade, "modulate:a", 1.0, maxf(0.05, duration))
	await t_fade.finished

func fade_in(duration: float = 0.3) -> void:
	if _time_travel_flash_active:
		_time_travel_flash_active = false
		_ensure_time_overlays()
		fade.modulate.a = 0.0
		var active_cam: Camera2D = get_viewport().get_camera_2d()
		if active_cam != null:
			shake_camera(active_cam, 2.0, 0.25)
		if time_warp_shader != null:
			var mat: ShaderMaterial = time_warp_shader.material as ShaderMaterial
			if mat != null:
				mat.set_shader_parameter("direction", 1.0 if _time_travel_going_past else -1.0)
				mat.set_shader_parameter("progress", 0.85)
			time_warp_shader.show()
		if time_blue_tint != null:
			time_blue_tint.show()
			time_blue_tint.modulate.a = 0.52
		if time_flash != null:
			time_flash.show()
			time_flash.modulate.a = 1.0
		var t: Tween = create_tween().set_parallel()
		if time_warp_shader != null and time_warp_shader.material is ShaderMaterial:
			t.tween_property(time_warp_shader.material, "shader_parameter/progress", 0.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if time_flash != null:
			t.tween_property(time_flash, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if time_blue_tint != null:
			t.tween_property(time_blue_tint, "modulate:a", 0.0, 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		await t.finished
		_reset_time_travel_overlays()
		return

	var t_fade: Tween = create_tween()
	t_fade.tween_property(fade, "modulate:a", 0.0, maxf(0.05, duration))
	await t_fade.finished

func is_time_travel_active() -> bool:
	return _time_travel_flash_active or (time_warp_shader != null and time_warp_shader.visible) or (time_blue_tint != null and time_blue_tint.visible) or (time_flash != null and time_flash.visible)

func get_time_warp_rect() -> ColorRect:
	return time_warp_shader

func get_time_blue_rect() -> ColorRect:
	return time_blue_tint

func get_time_flash_rect() -> ColorRect:
	return time_flash

func show_location_banner(location_key: String) -> void:
	if location_key.is_empty() or location_banner == null or location_label == null:
		return
	var display_name: String = GameState.translate_key(location_key, location_key)
	if display_name.is_empty():
		return
	if _location_tween != null and _location_tween.is_valid():
		_location_tween.kill()
	location_label.text = display_name
	location_banner.reset_size()
	location_banner.show()
	location_banner.modulate.a = 0.0
	_location_tween = create_tween()
	_location_tween.tween_property(location_banner, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_location_tween.tween_interval(1.1)
	_location_tween.tween_property(location_banner, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_location_tween.tween_callback(location_banner.hide)

func hide_location_banner() -> void:
	if _location_tween != null and _location_tween.is_valid():
		_location_tween.kill()
	if location_banner != null:
		location_banner.modulate.a = 0.0
		location_banner.hide()

func get_location_banner() -> PanelContainer:
	return location_banner

func get_location_label() -> Label:
	return location_label

func play_cutscene(lines: Array[String]) -> void:
	busy = true
	var t: Tween = create_tween().set_parallel()
	t.tween_property(top_bar, "offset_bottom", BAR_SIZE, 0.6)
	t.tween_property(bottom_bar, "offset_top", -BAR_SIZE, 0.6)
	await t.finished

	for line: String in lines:
		dialogue.text = GameState.translate_key(line, line)
		dialogue.show()
		await _wait_for_interact()

	dialogue.hide()
	var t2: Tween = create_tween().set_parallel()
	t2.tween_property(top_bar, "offset_bottom", 0.0, 0.6)
	t2.tween_property(bottom_bar, "offset_top", 0.0, 0.6)
	await t2.finished
	busy = false

func get_clamped_camera_pos(camera: Camera2D, desired_pos: Vector2, target_zoom: Vector2) -> Vector2:
	if camera == null:
		return desired_pos
	var vp: Viewport = camera.get_viewport()
	var vp_size: Vector2 = vp.get_visible_rect().size if vp != null else Vector2(640.0, 320.0)
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		vp_size = Vector2(640.0, 320.0)
	var safe_zoom: Vector2 = Vector2(maxf(0.1, target_zoom.x), maxf(0.1, target_zoom.y))
	var half_w: float = (vp_size.x * 0.5) / safe_zoom.x
	var half_h: float = (vp_size.y * 0.5) / safe_zoom.y

	var min_x: float = float(camera.limit_left) + half_w
	var max_x: float = float(camera.limit_right) - half_w
	var min_y: float = float(camera.limit_top) + half_h
	var max_y: float = float(camera.limit_bottom) - half_h

	var out_x: float = clampf(desired_pos.x, min_x, max_x) if min_x <= max_x else (float(camera.limit_left) + float(camera.limit_right)) * 0.5
	var out_y: float = clampf(desired_pos.y, min_y, max_y) if min_y <= max_y else (float(camera.limit_top) + float(camera.limit_bottom)) * 0.5
	return Vector2(out_x, out_y)

func snap_camera_focus(camera: Camera2D, target_global_pos: Vector2, target_zoom: Vector2) -> void:
	if camera == null:
		return
	_kill_camera_tween(camera)
	camera.top_level = true
	camera.zoom = target_zoom
	camera.global_position = get_clamped_camera_pos(camera, target_global_pos, target_zoom)

func start_camera_tween(
	camera: Camera2D,
	target_global_pos: Vector2,
	target_zoom: Vector2,
	duration: float,
	trans: Tween.TransitionType = Tween.TRANS_SINE,
	ease_type: Tween.EaseType = Tween.EASE_IN_OUT
) -> Tween:
	if camera == null:
		return null
	_kill_camera_tween(camera)
	if not camera.top_level:
		var start_pos: Vector2 = get_clamped_camera_pos(camera, camera.global_position, camera.zoom)
		camera.top_level = true
		camera.global_position = start_pos

	var clamped_target: Vector2 = get_clamped_camera_pos(camera, target_global_pos, target_zoom)
	if duration <= 0.0:
		camera.global_position = clamped_target
		camera.zoom = target_zoom
		return null

	var tw: Tween = camera.create_tween().set_parallel()
	tw.tween_property(camera, "global_position", clamped_target, duration).set_trans(trans).set_ease(ease_type)
	tw.tween_property(camera, "zoom", target_zoom, duration).set_trans(trans).set_ease(ease_type)
	camera.set_meta("_cam_tween", tw)
	return tw

func focus_camera(
	camera: Camera2D,
	target_global_pos: Vector2,
	target_zoom: Vector2,
	duration: float,
	trans: Tween.TransitionType = Tween.TRANS_SINE,
	ease_type: Tween.EaseType = Tween.EASE_IN_OUT
) -> void:
	var tw: Tween = start_camera_tween(camera, target_global_pos, target_zoom, duration, trans, ease_type)
	if tw != null:
		await tw.finished

func reset_camera(camera: Camera2D, follow_node: Node2D = null, duration: float = 0.75) -> void:
	if camera == null:
		return
	var target_pos: Vector2 = follow_node.global_position if follow_node != null else Vector2(320.0, 160.0)
	await focus_camera(camera, target_pos, Vector2.ONE, duration, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	if not is_instance_valid(camera):
		return
	camera.top_level = false
	if follow_node != null and camera.get_parent() == follow_node:
		camera.position = Vector2.ZERO
	else:
		camera.global_position = get_clamped_camera_pos(camera, target_pos, Vector2.ONE)
	camera.zoom = Vector2.ONE

func _kill_camera_tween(camera: Camera2D) -> void:
	if camera == null or not camera.has_meta("_cam_tween"):
		return
	var prev_tw: Tween = camera.get_meta("_cam_tween") as Tween
	if prev_tw != null and prev_tw.is_valid():
		prev_tw.kill()
	camera.remove_meta("_cam_tween")

func set_tutorial_highlight(target: Node2D, enabled: bool, options: Dictionary = {}) -> Node2D:
	if target == null or not is_instance_valid(target):
		return null
	var existing: Node2D = target.get_node_or_null(TUTORIAL_HIGHLIGHT_NODE_NAME) as Node2D
	if not enabled:
		if existing != null:
			target.remove_child(existing)
			existing.queue_free()
		return null
	if existing == null:
		existing = TUTORIAL_HIGHLIGHT_SCRIPT.new() as Node2D
		existing.name = TUTORIAL_HIGHLIGHT_NODE_NAME
		target.add_child(existing)
		existing.call("auto_fit_to_parent", target)
	if not options.is_empty():
		existing.call("configure", options)
	return existing

func has_tutorial_highlight(target: Node2D) -> bool:
	return target != null and is_instance_valid(target) and target.get_node_or_null(TUTORIAL_HIGHLIGHT_NODE_NAME) != null

func clear_all_tutorial_highlights(root: Node = null) -> void:
	var search_root: Node = root
	if search_root == null and get_tree() != null:
		search_root = get_tree().current_scene
	if search_root == null:
		return
	var to_free: Array[Node] = []
	_collect_tutorial_highlights(search_root, to_free)
	for node: Node in to_free:
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()

func _collect_tutorial_highlights(node: Node, out: Array[Node]) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.name == TUTORIAL_HIGHLIGHT_NODE_NAME:
		out.append(node)
		return
	for child: Node in node.get_children():
		_collect_tutorial_highlights(child, out)

func cancel_tutorial_camera_pan(camera: Camera2D) -> void:
	_tutorial_pan_seq += 1
	if camera != null and is_instance_valid(camera):
		camera.set_meta("_tut_pan_id", _tutorial_pan_seq)
		_kill_camera_tween(camera)

func pan_camera_to_destination(
	camera: Camera2D,
	destination: Vector2,
	follow_node: Node2D = null,
	zoom: Vector2 = Vector2(1.52, 1.52),
	pan_duration: float = 0.65,
	hold_duration: float = 0.75,
	return_duration: float = 0.60,
	lock_input: bool = false
) -> void:
	if camera == null or not is_instance_valid(camera) or not camera.is_inside_tree():
		return
	_tutorial_pan_seq += 1
	var pan_id: int = _tutorial_pan_seq
	camera.set_meta("_tut_pan_id", pan_id)

	var took_busy: bool = lock_input and not busy
	if took_busy:
		busy = true

	await focus_camera(camera, destination, zoom, pan_duration)
	if not is_instance_valid(camera) or not camera.is_inside_tree() or int(camera.get_meta("_tut_pan_id", -1)) != pan_id:
		if took_busy:
			busy = false
		return

	if hold_duration > 0.0:
		var tree: SceneTree = get_tree()
		if tree != null:
			await tree.create_timer(hold_duration).timeout
		if not is_instance_valid(camera) or not camera.is_inside_tree() or int(camera.get_meta("_tut_pan_id", -1)) != pan_id:
			if took_busy:
				busy = false
			return

	var valid_follow: Node2D = follow_node if (follow_node != null and is_instance_valid(follow_node)) else null
	await reset_camera(camera, valid_follow, return_duration)
	if took_busy:
		busy = false

func show_actor_emote(actor: Node2D, symbol: String, duration: float = 1.6) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	var host: Node = actor.get_parent() if actor.get_parent() != null else actor
	if actor.has_meta("_emote_anchor"):
		var old_anchor: Node = actor.get_meta("_emote_anchor") as Node
		if old_anchor != null and is_instance_valid(old_anchor):
			old_anchor.queue_free()
		actor.remove_meta("_emote_anchor")

	var anchor := Node2D.new()
	anchor.name = "EmoteAnchor"
	anchor.z_index = 20
	anchor.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(anchor)
	anchor.global_position = actor.global_position + Vector2(0.0, EMOTE_HEAD_OFFSET)
	actor.set_meta("_emote_anchor", anchor)

	var accent: Color = Color(0.68, 0.92, 1.0, 1.0) if symbol == "?" else Color(1.0, 0.88, 0.28, 1.0)
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.08, 0.14, 0.92)
	style.border_color = accent
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 5
	style.content_margin_right = 5
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	badge.add_theme_stylebox_override("panel", style)

	var emote := Label.new()
	emote.text = symbol
	emote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	emote.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	emote.add_theme_font_override("font", EMOTE_FONT)
	emote.add_theme_font_size_override("font_size", 13)
	emote.add_theme_color_override("font_color", accent)
	emote.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	emote.add_theme_constant_override("shadow_offset_x", 1)
	emote.add_theme_constant_override("shadow_offset_y", 1)
	badge.add_child(emote)

	anchor.add_child(badge)
	badge.reset_size()
	badge.pivot_offset = badge.size * 0.5
	badge.position = -badge.size * 0.5
	var base_y: float = badge.position.y
	badge.scale = Vector2(0.3, 0.3)
	badge.modulate.a = 0.0

	var hold: float = maxf(duration, 0.2)
	var total: float = 0.26 + hold + EMOTE_FADE_TIME

	var follow_tw: Tween = anchor.create_tween()
	follow_tw.tween_method(_follow_emote_anchor.bind(anchor, actor), 0.0, 1.0, total)

	var tw: Tween = anchor.create_tween()
	tw.tween_property(badge, "modulate:a", 1.0, 0.14)
	tw.parallel().tween_property(badge, "scale", Vector2(1.25, 1.25), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(badge, "position:y", base_y - 6.0, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(badge, "scale", Vector2.ONE, 0.1)
	tw.tween_property(badge, "position:y", base_y - 9.0, hold * 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(badge, "position:y", base_y - 6.0, hold * 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(badge, "modulate:a", 0.0, EMOTE_FADE_TIME)
	tw.parallel().tween_property(badge, "position:y", base_y - 14.0, EMOTE_FADE_TIME)
	tw.tween_callback(_free_emote_anchor.bind(anchor, actor))

func _follow_emote_anchor(_t: float, anchor: Node2D, actor: Node2D) -> void:
	if is_instance_valid(anchor) and is_instance_valid(actor):
		anchor.global_position = actor.global_position + Vector2(0.0, EMOTE_HEAD_OFFSET)

func _free_emote_anchor(anchor: Node2D, actor: Node2D) -> void:
	if is_instance_valid(actor) and actor.has_meta("_emote_anchor") and actor.get_meta("_emote_anchor") == anchor:
		actor.remove_meta("_emote_anchor")
	if is_instance_valid(anchor):
		anchor.queue_free()

func shake_camera(camera: Camera2D, intensity: float = 3.0, duration: float = 0.22) -> void:
	if camera == null or not is_instance_valid(camera):
		return
	if camera.has_meta("_shake_tween"):
		var prev: Tween = camera.get_meta("_shake_tween") as Tween
		if prev != null and prev.is_valid():
			prev.kill()
		camera.remove_meta("_shake_tween")
	camera.offset = Vector2.ZERO
	var steps: int = 6
	var step_dur: float = maxf(0.02, duration / float(steps))
	var tw: Tween = camera.create_tween()
	for i: int in range(steps):
		var decay: float = 1.0 - (float(i) / float(steps))
		var dir_x: float = 1.0 if i % 2 == 0 else -1.0
		var dir_y: float = -0.6 if i % 3 == 0 else 0.6
		var shake_offset := Vector2(dir_x * intensity * decay, dir_y * intensity * decay)
		tw.tween_property(camera, "offset", shake_offset, step_dur)
	tw.tween_property(camera, "offset", Vector2.ZERO, step_dur * 0.5)
	camera.set_meta("_shake_tween", tw)

func _wait_for_interact() -> void:
	await get_tree().process_frame
	while not (
		Input.is_action_just_pressed("interact")
		or Input.is_action_just_pressed("skip_dialogue")
		or Input.is_action_just_pressed("confirm")
	):
		await get_tree().process_frame

func _ensure_time_overlays() -> void:
	if time_warp_shader == null:
		time_warp_shader = get_node_or_null("TimeWarpShader") as ColorRect
	if time_blue_tint == null:
		time_blue_tint = get_node_or_null("TimeBlueTint") as ColorRect
	if time_particles == null:
		time_particles = get_node_or_null("TimeParticles") as Control
	if time_flash == null:
		time_flash = get_node_or_null("TimeFlash") as ColorRect

func _reset_time_travel_overlays() -> void:
	_clear_time_particles()
	if time_warp_shader != null:
		var mat: ShaderMaterial = time_warp_shader.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("progress", 0.0)
		time_warp_shader.hide()
	if time_blue_tint != null:
		time_blue_tint.modulate.a = 0.0
		time_blue_tint.hide()
	if time_particles != null:
		time_particles.hide()
	if time_flash != null:
		time_flash.modulate.a = 0.0
		time_flash.hide()

func _clear_time_particles() -> void:
	if time_particles == null:
		return
	for child: Node in time_particles.get_children():
		child.queue_free()

func _spawn_time_motes(going_to_past: bool) -> void:
	if time_particles == null:
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var center: Vector2 = Vector2(320.0, 160.0)
	for i: int in range(26):
		var mote: ColorRect = ColorRect.new()
		var sz: float = float(rng.randi_range(2, 5))
		mote.size = Vector2(sz, sz)
		mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mote.color = Color(0.65, 0.92, 1.0, 0.92) if (i % 2 == 0) else Color(0.32, 0.72, 1.0, 0.85)
		var angle: float = rng.randf_range(0.0, TAU)
		var outer_r: float = rng.randf_range(120.0, 320.0)
		var inner_r: float = rng.randf_range(8.0, 48.0)
		var start_pos: Vector2 = center + Vector2(cos(angle), sin(angle) * 0.55) * (outer_r if going_to_past else inner_r)
		var end_pos: Vector2 = center + Vector2(cos(angle + (0.65 if going_to_past else -0.65)), sin(angle + (0.65 if going_to_past else -0.65)) * 0.55) * (inner_r if going_to_past else outer_r)
		mote.position = start_pos
		mote.modulate.a = 0.0
		time_particles.add_child(mote)

		var tw: Tween = mote.create_tween().set_parallel()
		tw.tween_property(mote, "position", end_pos, 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(mote, "modulate:a", 1.0, 0.22)
		tw.chain().tween_property(mote, "modulate:a", 0.0, 0.14)
