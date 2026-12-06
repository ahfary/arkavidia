# TutorialAreaHighlight: pulsing vector highlight ring, corner brackets, and chevron over tutorial interaction zones.
class_name TutorialAreaHighlight
extends Node2D

var accent_color: Color = Color(0.45, 0.88, 1.0, 1.0)
var secondary_color: Color = Color(1.0, 0.90, 0.38, 1.0)
var zone_offset: Vector2 = Vector2(0.0, 6.0)
var radius_x: float = 28.0
var radius_y: float = 11.0
var box_size: Vector2 = Vector2(44.0, 56.0)
var box_offset: Vector2 = Vector2(0.0, -24.0)
var show_chevron: bool = true

var _time: float = 0.0

func _ready() -> void:
	z_index = 9
	top_level = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	queue_redraw()

func configure(options: Dictionary) -> void:
	if options.has("accent_color"):
		accent_color = options["accent_color"] as Color
	if options.has("secondary_color"):
		secondary_color = options["secondary_color"] as Color
	if options.has("zone_offset"):
		zone_offset = options["zone_offset"] as Vector2
	if options.has("radius_x"):
		radius_x = maxf(8.0, float(options["radius_x"]))
	if options.has("radius_y"):
		radius_y = maxf(4.0, float(options["radius_y"]))
	if options.has("box_size"):
		box_size = options["box_size"] as Vector2
	if options.has("box_offset"):
		box_offset = options["box_offset"] as Vector2
	if options.has("show_chevron"):
		show_chevron = bool(options["show_chevron"])
	queue_redraw()

func auto_fit_to_parent(parent: Node2D) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	if parent is Area2D:
		var col_shape: CollisionShape2D = parent.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if col_shape != null and col_shape.shape != null:
			zone_offset = col_shape.position + Vector2(0.0, 6.0)
			if col_shape.shape is CircleShape2D:
				var rad: float = (col_shape.shape as CircleShape2D).radius
				radius_x = clampf(rad * 0.85, 18.0, 42.0)
				radius_y = clampf(rad * 0.34, 8.0, 16.0)
			elif col_shape.shape is RectangleShape2D:
				var rect_sz: Vector2 = (col_shape.shape as RectangleShape2D).size
				radius_x = clampf(rect_sz.x * 0.55, 18.0, 48.0)
				radius_y = clampf(rect_sz.y * 0.35, 8.0, 18.0)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * 4.2)

	# 1. Ground ellipse fill, outline, and expanding ripple ring.
	var segs: int = 28
	var fill_pts := PackedVector2Array()
	var ring_pts := PackedVector2Array()
	var ripple_pts := PackedVector2Array()
	var ripple: float = fmod(_time * 0.9, 1.0)
	var rip_scale: float = 0.72 + ripple * 0.52

	for i: int in range(segs):
		var ang: float = (float(i) / float(segs)) * TAU
		var pt := Vector2(cos(ang) * radius_x, sin(ang) * radius_y)
		fill_pts.append(zone_offset + pt)
		ring_pts.append(zone_offset + pt)
		ripple_pts.append(zone_offset + pt * rip_scale)
	ring_pts.append(ring_pts[0])
	ripple_pts.append(ripple_pts[0])

	var fill_col := Color(accent_color.r, accent_color.g, accent_color.b, 0.16 + 0.12 * pulse)
	draw_colored_polygon(fill_pts, fill_col)

	var ring_col := Color(accent_color.r, accent_color.g, accent_color.b, 0.72 + 0.25 * pulse)
	draw_polyline(ring_pts, ring_col, 1.6, true)

	var ripple_alpha: float = (1.0 - ripple) * 0.65
	var ripple_col := Color(secondary_color.r, secondary_color.g, secondary_color.b, ripple_alpha)
	draw_polyline(ripple_pts, ripple_col, 1.2, true)

	# 2. Subtle bounding box wash + breathing L-shaped corner brackets.
	var rect := Rect2(box_offset - box_size * 0.5, box_size)
	var box_fill := Color(accent_color.r, accent_color.g, accent_color.b, 0.07 + 0.05 * pulse)
	draw_rect(rect, box_fill, true)

	var pad: float = 2.0 * pulse
	var expanded := rect.grow(pad)
	var corner_len: float = clampf(minf(box_size.x, box_size.y) * 0.28, 6.0, 12.0)
	var tl: Vector2 = expanded.position
	var tr: Vector2 = Vector2(expanded.end.x, expanded.position.y)
	var bl: Vector2 = Vector2(expanded.position.x, expanded.end.y)
	var br: Vector2 = expanded.end

	var dark_bg := Color(0.04, 0.08, 0.14, 0.85)
	var bracket_col := Color(accent_color.r, accent_color.g, accent_color.b, 0.85 + 0.15 * pulse)

	_draw_corner(tl, Vector2(1, 0), Vector2(0, 1), corner_len, dark_bg, bracket_col)
	_draw_corner(tr, Vector2(-1, 0), Vector2(0, 1), corner_len, dark_bg, bracket_col)
	_draw_corner(bl, Vector2(1, 0), Vector2(0, -1), corner_len, dark_bg, bracket_col)
	_draw_corner(br, Vector2(-1, 0), Vector2(0, -1), corner_len, dark_bg, bracket_col)

	# 3. Bouncing downward pointer chevron above the bounding box.
	if show_chevron:
		var tip_y: float = box_offset.y - box_size.y * 0.5 - 10.0 + sin(_time * 5.2) * 3.0
		var tip := Vector2(box_offset.x, tip_y)
		var outer := PackedVector2Array([
			tip + Vector2(-7.0, -8.0),
			tip + Vector2(7.0, -8.0),
			tip + Vector2(0.0, 2.0),
		])
		var inner := PackedVector2Array([
			tip + Vector2(-5.0, -7.0),
			tip + Vector2(5.0, -7.0),
			tip,
		])
		draw_colored_polygon(outer, dark_bg)
		draw_colored_polygon(inner, secondary_color)

func _draw_corner(corner: Vector2, dir_x: Vector2, dir_y: Vector2, length: float, back_col: Color, fore_col: Color) -> void:
	draw_line(corner + dir_x * length, corner, back_col, 3.0, false)
	draw_line(corner, corner + dir_y * length, back_col, 3.0, false)
	draw_line(corner + dir_x * length, corner, fore_col, 1.5, false)
	draw_line(corner, corner + dir_y * length, fore_col, 1.5, false)
